# Ponto por código + foto (quem não tem rosto cadastrado) — desenho

## Por quê
Nem todo colaborador tem foto na ficha, e sem foto não existe rosto para o terminal reconhecer. Essas pessoas precisam bater o ponto no mesmo tablet. O código sozinho permitiria que qualquer um batesse por outro, então **toda batida por código tira uma foto na hora**. O ponto vale imediatamente, e o RH confere depois.

## Regras decididas pelo responsável
- **O rosto vem sempre primeiro.** Código + foto é **só para quem não tem rosto ativo** no estabelecimento do tablet. Quando o RH coloca a foto da pessoa e o rosto fica ativo, o código dela deixa de funcionar no tablet.
  - Consequência aceita: quem tem rosto e não é reconhecido num dia não usa código.
- **O código é definido pelo RH no portal, na ficha:** ele digita 6 dígitos ou usa **"Gerar aleatório"**.
- **Vale na hora:** o ponto entra confirmado, marcado como "por código + foto", e o RH confere depois.
- **Funciona sem internet** (abordagem 1): o tablet recebe os códigos junto com a lista de rostos e envia a foto quando a conexão voltar.

## Objetivos e não objetivos
- **Objetivos:**
  - bater o ponto por código com foto obrigatória;
  - funcionar offline;
  - conferência do RH no portal;
  - código que pode ser trocado e removido.
- **Não objetivos:**
  - comparar automaticamente a foto da batida com outra foto (quem usa código não tem foto na ficha);
  - aprovar antes de valer;
  - código como alternativa para quem tem rosto.
- **Anti-objetivos (seria fracasso mesmo funcionando):**
  - bater por código sem foto;
  - foto ou código aparecendo em log, erro, incidente ou teste;
  - CPF ou outro dado pessoal derivado no tablet.

## Abordagens consideradas
1. **Códigos na lista sincronizada (escolhida).** O tablet confere offline, como faz com o rosto.
2. **Só com internet.** Mais simples, mas quem não tem foto ficaria sem ponto quando a internet cai. Descartada.
3. **Começo do CPF como código.** Descartada pelo responsável depois da conversa: dado pessoal no tablet, código impossível de trocar e possibilidade de repetição.

## Como funciona

### Portal: ficha do colaborador
- Nova seção **"Código para o terminal"**, no vínculo.
- **Campo de 6 dígitos** e botão **"Gerar aleatório"**, mais as ações **Salvar** e **Remover**.
- **O código precisa ser único entre os códigos ativos do tenant.** O portal recusa repetido com a mensagem "Esse código já é de outro colaborador".
  - Motivo: no tablet, só o código identifica a pessoa.
- **O RH pode ver o código salvo**, para repassar a quem esqueceu. *(Decisão do executor.)*
- **Aviso quando o vínculo tem rosto ativo:** "Este colaborador bate pelo rosto; o código só vale enquanto não houver foto".
- **Permissões:** as mesmas de editar a ficha (RH/admin). Gestor não vê o código.
- **Auditoria:** registra quem definiu, trocou ou removeu o código, sem o valor.

### Servidor
- **Tabela `app.terminal_codes`:** uma linha por vínculo, com versão e status.
  - O código é guardado **cifrado** (AES-256-GCM, mesma chave e mesmo padrão de AAD dos templates), para o portal poder mostrá-lo.
  - Também é guardado um **HMAC** do código com chave do servidor, que garante a unicidade por tenant (índice único parcial nos ativos).
- **Lista do tablet** (manifesto e itens, mesma revisão e mesmo lock por estabelecimento):
  - novo item **`UPSERT_CODE`** para cada vínculo **com código ativo e sem rosto ativo** no estabelecimento. Campos: `codeId`, `version`, `revision`, `personId`, `employmentLinkId`, `companyId`, `displayName`, `salt`, `codeHash = sha256(salt ‖ código)`;
  - **`REVOKE_CODE`** quando o código é trocado ou removido, quando o vínculo ganha rosto ativo, quando o vínculo é encerrado ou quando muda de estabelecimento;
  - quando o rosto é revogado e o código continua ativo, volta um `UPSERT_CODE`.
- **Lote de pontos:** aceita **`sourceType: 'CODE_WITH_PHOTO'`** quando:
  - o `authorizationSnapshot` traz `codeId`/`codeVersion` válidos naquela revisão;
  - a `identification` é `{ method: 'CODE', photoSha256 }`.
  - O ponto entra **confirmado**, com `review_status = 'pending'`.
  - Continuam valendo a alternância entrada/saída, a trava de 5 min e o horário do tablet como oficial.
- **Foto da batida:** `PUT /v1/device-events/:eventId/photo` (sessão de terminal, JPEG de no máximo 300 KB).
  - O servidor confere que o sha256 bate com `photoSha256` do evento.
  - Guarda a foto **cifrada** em `app.punch_photos`. Reenvio idempotente.
  - Foto que nunca chega não invalida o ponto; ele fica com a marca "foto não recebida".
- **Conferência:**
  - `GET /v1/companies/:id/punches?method=code&review=pending`;
  - `GET /v1/punches/:id/photo`. Fotos, a tela "Pontos por código" e a conferência ficam com **RH, administradores e gestores** (decisão do responsável). O gestor só vê os pontos dos vínculos que já pode ver hoje. Cada vez que alguém abre uma foto, isso fica na auditoria;
  - `POST /v1/punches/:id/review`, com `{ outcome: 'ok' | 'not_the_person', note? }`, auditado.
  - "Não é a pessoa" só registra a conclusão. O tratamento (ajuste ou anulação) segue o fluxo de ajuste de ponto que já existe.

### Tablet
- **Tela de ponto:** botão **"Bater com código"**, sempre visível, abaixo da câmera.
- **Teclado numérico de 6 dígitos.**
  - O tablet procura o item cujo `sha256(salt ‖ digitado)` bate.
  - Código errado mostra "Código não encontrado".
  - **5 erros seguidos bloqueiam o botão por 2 min.**
- **Confirmação:** "Você é **<Nome>**?", com as opções **Sim** e **Não**.
- **Foto obrigatória:**
  - contagem de 3 s com a câmera frontal, depois uma foto JPEG de cerca de 640 px de lado maior, qualidade 70;
  - antes de gravar, exige um rosto detectado na foto (YuNet já embarcado);
  - sem rosto: "Não deu para ver seu rosto, tente de novo";
  - cancelar não grava nada.
- **Gravação:**
  - a mesma trava de 5 min por pessoa vale aqui;
  - evento `CODE_WITH_PHOTO` no livro local, com hash encadeado como hoje;
  - foto guardada no banco cifrado do tablet (sqlite3mc), em uma tabela de fotos pendentes;
  - depois do envio do evento, a foto sobe e é **apagada do tablet** quando o servidor confirma.
- **Mensagem final:** igual ao ponto pelo rosto (`Entrada registrada — <Nome> — HH:mm`).
- **Item de código revogado:** sai da lista local no próximo sync, e a pessoa passa a ver "Código não encontrado".

### Portal: conferência
- Nova tela **"Pontos por código"**: lista com a foto, o nome, a data/hora, o tablet e o status (pendente, conferido, não é a pessoa, foto não recebida).
- Na lista de pontos, a origem aparece como **"Terminal — código + foto"**.

## Decisões do executor (depois da revisão)
- **Tablets antigos:** a versão atual derruba a sincronização inteira se receber um tipo de item desconhecido. Por isso o servidor só envia `UPSERT_CODE`/`REVOKE_CODE` a tablets que informam `appVersion` 0.5.0 ou maior. A contagem de itens do manifesto é filtrada do mesmo jeito. Ordem: backend primeiro (ele não muda nada para tablets antigos), depois a 0.5.0.
- **Código trocado ou removido depois de um ponto feito offline:** o ponto é **aceito** se o código (`codeId` + `codeVersion` do evento) estava ativo no servidor em `occurredAt`, ou se foi revogado depois da revisão que o tablet tinha (`rosterRevision` do evento é anterior à revisão da revogação). Assim, ponto real não se perde por atraso de sincronização. Para isso o histórico de versões do código é guardado (só se acrescenta, com `revoked_at` e `revoked_revision`). Código de outro tenant, ou versão inexistente, é recusado com `code_unknown`.
- **"Aguardando foto":** é calculado na leitura. Enquanto não existe foto, o status é "aguardando foto". O tablet tenta reenviar a foto sem prazo e só a apaga quando o servidor confirma. O RH pode conferir o ponto mesmo sem a foto.
- **Ponto recusado pelo servidor** (`punch_too_soon`, `code_unknown`, vínculo inativo etc.): o tablet **apaga a foto na hora**. Ponto recusado não precisa de prova, e assim não fica dado pessoal sobrando.

## Limites conhecidos (aceitos)
- **Um código de 6 dígitos é fácil de testar** em quem tem acesso ao banco do tablet: só existe 1 milhão de combinações. A proteção real é a foto obrigatória mais o bloqueio por tentativas. O hash existe para não deixar o código legível, não para torná-lo secreto.
- **A foto não tem prova de vida.** Uma foto de uma foto passa, e o RH é quem confere.
- **Prazo de guarda das fotos e termo de consentimento:** fica para a revisão jurídica do final (LGPD/Portaria 671). Até lá, as fotos ficam guardadas, e só RH, administradores e gestores (no escopo deles) as veem.

## Deixado ao executor
- Nomes exatos de tabelas e campos.
- Formato do `salt`.
- Visual do teclado e da tela de conferência, seguindo o visual novo.
- Migrações numeradas a partir de `0023`.
- Versão do tablet: 0.5.0.
