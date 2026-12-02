# Trava de 5 minutos por pessoa no terminal — desenho curto

Aprovado pelo responsável em 02/12/2026.

## Por quê
No primeiro teste real, duas leituras do mesmo rosto com 66 s de diferença viraram
"entrada" e "saída". A trava atual é de 60 s e só existe na memória do app.

## Objetivo
A mesma pessoa só registra um novo ponto no terminal 5 minutos depois do último.
Dentro do prazo, o rosto é reconhecido, nada é gravado e a tela mostra
"Ponto já registrado — Nome — HH:mm" + "Aguarde alguns minutos para registrar de novo".

## Fora do escopo (decisão do responsável pendente)
Tela de confirmação "Entrada/Saída registrada" e as perguntas de motivo (saída fora de
hora, atraso), que dependem do que o RH fará com esses registros.

## Abordagens
- **Escolhida:** tablet com trava de 5 min por pessoa, consultando o último ponto da
  pessoa no livro local (sobrevive a reinício do app), e o servidor recusando ponto do
  terminal do mesmo vínculo a menos de 5 min como segunda barreira (`punch_too_soon`).
- Descartada: só no servidor — o tablet gravaria o evento e ele cairia em
  REJECTED_REVIEW, e a pessoa veria "Ponto registrado" errado.
- Descartada: só em memória no tablet (como hoje) — some ao reiniciar o app.

## Decisões
- 5 minutos para o terminal; o app do colaborador continua com 60 s (MIN_GAP_SECONDS).
- A janela usa a diferença absoluta de horário (relógio do tablet voltando não prende a pessoa).
- Sem migração: o servidor já recebe o minGap como parâmetro em `app.terminal_punch_context`.
- Versão do tablet 0.3.5+9.

## Para quem constrói
Onde ler o último ponto da pessoa no livro local e como testar ficam a critério de quem
implementa, desde que os testes cubram: dentro de 5 min não grava; depois de 5 min
grava; a trava vale depois de recriar o caso de uso (reinício); servidor recusa a < 5 min
e aceita ≥ 5 min; app do colaborador continua 60 s.
