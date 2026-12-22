# Terminal de ponto também no navegador — desenho

Data: 22/12/2026 · Aprovado pela dona em 22/12/2026 (conversa com o Claude).

## Para que serve

Usar o mesmo terminal de ponto do tablet abrindo um endereço no navegador, sem instalar APK, hospedado na Railway. A dona aceita as limitações do navegador (internet, armazenamento, relógio).

## Regra que não se negocia

**O mesmo código continua gerando o APK do tablet, sem perder nada.** Tudo que é do Android fica como está. O navegador ganha suas próprias versões das peças de plataforma, atrás das portas que já existem (`DeviceKey`, `DeviceCredentialStore`, `DeviceProfileStore`, `ClockSignalSource`, `FaceEngine`, banco, trava de instância). Os testes atuais continuam passando, e o build de release do APK continua idêntico em comportamento.

## Abordagens consideradas

1. **Mesmo app Flutter, com peças de plataforma trocadas por import condicional** (escolhida). Uma base, as mesmas telas e as regras de ponto iguais nos dois ambientes.
2. **Uma página web nova (Vue, como o portal), falando com as mesmas rotas do terminal.** Descartada: duplicaria as regras de ponto, fila, roster e telas, e os dois iriam divergir.
3. **Reaproveitar o "Registro de ponto pelo portal".** Descartada: lá cada pessoa bate o próprio ponto logada. O terminal é um aparelho compartilhado, ativado por código, onde todos batem.

## Primeira entrega

- **Ativação** pelo código do portal, igual ao tablet. A chave EC P-256 é gerada no navegador (WebCrypto, não exportável) e guardada no próprio navegador. O backend recebe `platform.os = "web"` e o modelo do navegador. No portal, em Terminais, o aparelho aparece como "Navegador".
- **Ponto por código + foto**, com as mesmas telas. A foto mantém a regra "exatamente um rosto no quadro". Para isso, a web roda só a detecção (YuNet, ~0,3 MB) no navegador, com onnxruntime-web. *Decisão do Claude, para a regra ser igual nos dois ambientes.*
- **Fila sem internet:** as batidas e as fotos ficam no navegador e são enviadas quando a conexão volta, pelas mesmas rotas e lotes do tablet.
- **PIN das Configurações** e **tela sempre acesa** (Wake Lock do navegador).
- **Uma aba só:** duas abas do mesmo terminal não podem rodar ao mesmo tempo, porque fariam a fila em dobro. É a versão web da trava de instância.
- **Sem atualização por APK:** na web, a faixa "Atualizar" some. Cada publicação já vale para todos (só recarregar a página).
- **Rosto (reconhecimento 1:N) fica desligado na web.** A tela mostra só o código.

## Segunda entrega

Reconhecimento facial no navegador: SFace no onnxruntime-web, roster no armazenamento do navegador e a mesma política (`FacePolicy`). Ela entra depois, com o desenho próprio dessa parte.

## Hospedagem

- Serviço novo na Railway, no mesmo projeto do backend, servindo só os arquivos do site, num endereço próprio (sugestão: `terminal.margemshop.com.br`). Deploy a cada merge na main.
- O backend precisa liberar esse endereço no CORS (lista de origens do portal no env).

## Limitações aceitas (explicar no README e na ajuda)

- Limpar os dados do navegador apaga a ativação e as batidas ainda não enviadas. O terminal precisa ser ativado de novo.
- O banco no navegador não é cifrado como o sqlite3mc do tablet.
- iPad/iPhone (Safari): os dados de um site sem uso por 7 dias são apagados, a menos que o site seja adicionado à tela inicial.
- O navegador não detecta mudança de hora no aparelho. Vale só a hora do servidor, como já acontece na assinatura.
- A chave fica no navegador, não no chip do aparelho.

## Não é objetivo

- Substituir o APK do tablet.
- Modo quiosque do navegador.
- Mudar regras de ponto, fila ou contrato com o backend (só `os = "web"` e o CORS).

## Fica para quem constrói

- Como o Docker da Railway gera o build web (Flutter 3.47.9 fixado) e quais arquivos do drift/sqlite wasm entram em `web/`.
- Como evitar que o build web carregue os modelos de reconhecimento (39 MB), que não são usados na primeira entrega.
- Testes das peças web que rodam em `flutter test --platform chrome`, além dos testes atuais na VM.
