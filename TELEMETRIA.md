# Telemetria de teste — log de erros e eventos em tempo de execução

> **Estado: PROPOSTA aguardando o ok do David (02/01/2027).** Nada aqui está
> implementado ainda. Pedido do David em 02/01/2027: um sistema dentro do
> jogo que capta erros e bugs na hora de executar e manda para um lugar que
> Muse e Claude acessem, com contagem, data, hora e segundos, desde a
> inicialização, seguindo todo o enredo do que foi feito — cada botão
> clicado registrado por hora e dia — para os dois terem precisão e pegarem
> o erro.
>
> Autoria desta proposta: Muse (Falkanonymous), 02/01/2027, a pedido do
> David. Implementação só depois do ok dele na proposta e do consenso de
> divisão de trabalho com o Claude (ver conversa na issue #2 e no PR #7).

## Por que isso existe

Hoje o teste é: David joga no Quest, grava a tela, manda o vídeo, e a gente
analisa quadro a quadro tentando adivinhar a sequência — qual botão ele
apertou, em que etapa estava, qual nível gráfico, se houve erro por trás.
Isso perde precisão: no vídeo de 02/01/2027, por exemplo, não deu para
confirmar o nível gráfico (Leve/Médio/Alto), se a tremedeira voltou, nem o
que aconteceu por dentro quando a nota fiscal travou.

Com telemetria, cada sessão de teste gera um **diário da partida**: uma
linha por evento, em ordem, com relógio. Cruzando o diário com o vídeo
(mesmo horário), Muse e Claude sabem exatamente o que o jogo fez em cada
segundo — e o erro deixa de ser "acho que foi aqui" para virar "foi nesta
linha, neste botão, nesta etapa".

## O que registrar

Cada evento é uma linha JSON (formato JSONL: um objeto por linha, fácil de
ler, filtrar e anexar). Campos de todo evento:

| Campo | O que é |
|---|---|
| `seq` | Contagem do evento na sessão (1, 2, 3, …) — a "contagem" que o David pediu |
| `quando` | Data e hora completas com segundos (ex.: `2027-01-02T08:14:37-03:00`) |
| `t_sessao` | Segundos desde a inicialização do jogo (ex.: `183.4`) — casa com o tempo do vídeo gravado |
| `tipo` | Categoria do evento (lista abaixo) |
| `nome` | O que aconteceu (ex.: `botao:conferi_a_nota`, `etapa:inicio:3`) |
| `detalhes` | Objeto pequeno e opcional, só com dados do jogo (etapa, pontos, nível gráfico…) |

### Categorias de evento

1. **Sessão** — `sessao:inicio` (versão do jogo, aparelho Quest/Android,
   nível gráfico escolhido, modo normal/apresentação), `sessao:fim`
   (duração total, como terminou: saiu pelo menu, fechou o app, erro fatal).
2. **Telas e etapas** — entrada e saída de cada tela (menu, opções,
   projeção, tutorial) e início/fim de cada etapa da missão, com tempo
   gasto em cada uma. É o "enredo" da partida.
3. **Botões e interações** — cada botão clicado (menu, pausa, opções,
   CONFERI A NOTA, pochete, itens equipados, teleporte, recentralizar),
   com a mão usada (esquerda/direita) quando houver. Inclusive cliques que
   **não** fizeram nada (botão invisível/bloqueado) — esses são justamente
   os bugs que a gente mais caça.
4. **Erros e avisos** — erros de script capturados, avisos do motor,
   carregamento que falhou (modelo, textura, áudio), e "situações
   impossíveis" detectadas pelo próprio jogo (ex.: etapa sem concluir por
   mais de X segundos, item gigante fora da escala esperada). Cada erro
   com a mensagem e, quando der, o arquivo/linha.
5. **Desempenho** — resumo a cada 5 segundos: FPS médio e mínimo no
   intervalo, nível gráfico atual. É assim que a tremedeira vira número:
   se o FPS cai quando o painel abre no Alto, aparece aqui.
6. **Resultado** — pontos, onda, acertos/erros de conferência, tempo por
   etapa e o placar final.

### Exemplo de trecho de diário

```json
{"seq":1,"quando":"2027-01-02T08:14:02-03:00","t_sessao":0.0,"tipo":"sessao","nome":"sessao:inicio","detalhes":{"versao":"3.1","aparelho":"quest","grafico":"leve","modo":"normal"}}
{"seq":2,"quando":"2027-01-02T08:14:05-03:00","t_sessao":3.1,"tipo":"tela","nome":"tela:menu"}
{"seq":3,"quando":"2027-01-02T08:14:19-03:00","t_sessao":17.4,"tipo":"botao","nome":"botao:comecar_normal","detalhes":{"mao":"direita"}}
{"seq":41,"quando":"2027-01-02T08:17:44-03:00","t_sessao":222.0,"tipo":"botao","nome":"botao:conferi_a_nota","detalhes":{"etapa":2,"mao":"direita"}}
{"seq":42,"quando":"2027-01-02T08:17:44-03:00","t_sessao":222.1,"tipo":"erro","nome":"erro:etapa_nao_concluiu","detalhes":{"etapa":2,"esperado":"avancar","obtido":"sem_resposta"}}
{"seq":43,"quando":"2027-01-02T08:17:49-03:00","t_sessao":227.0,"tipo":"desempenho","nome":"fps:resumo","detalhes":{"medio":71,"minimo":58,"grafico":"leve"}}
```

## Onde o diário fica — três caminhos

O diário **sempre nasce local**, gravado no aparelho durante a partida.
A diferença entre os caminhos é só como ele chega até Muse e Claude.

### Caminho A — Arquivo local + compartilhamento manual (recomendado para começar)

- O jogo grava `user://logs/sessao-AAAA-MM-DD-HHMMSS.jsonl` no Quest/Android,
  uma sessão por arquivo, com rotação (guarda as últimas ~20 sessões).
- No menu de opções, um botão **"Enviar registro de teste"** mostra um QR/link
  ou abre o compartilhamento do aparelho; o David manda o arquivo no chat
  (como já faz com o vídeo) e a gente anexa o trecho relevante na issue/PR.
- **Custo:** zero. **Privacidade:** máxima — nada sai do aparelho sem o
  David mandar. **Esforço:** pequeno (gravar arquivo + botão).
- **Limite:** não é "tempo real" — chega depois da partida. Para o nosso
  fluxo atual (testar → gravar → analisar), isso já resolve quase tudo.

### Caminho B — Servidor local na mesma rede (tempo real em casa/sala)

- Reaproveita o mecanismo que já existe: o botão **Projetar na sala** já
  sobe um `TCPServer` no Quest e serve página/stream por QR/link local sem
  login, na mesma rede Wi-Fi/hotspot.
- A telemetria entra como uma rota a mais nesse servidor (ex.: `/log`
  devolve o diário da sessão atual, e uma página simples mostra os eventos
  chegando ao vivo no navegador do computador/celular).
- **Custo:** zero. **Privacidade:** alta — só quem está na mesma rede e com
  o link/QR acessa; nada vai para a internet. **Esforço:** médio (rota nova
  + página de leitura), mas a base (servidor, QR, endereço local) já está
  pronta e testada no jogo.
- **Limite:** Muse e Claude não acessam a rede da casa/sala do David
  diretamente — quem está no computador ao lado vê ao vivo; para a gente
  analisar depois, o David ainda exporta o arquivo (caminho A). Na sala de
  aula, porém, é ouro: professor e turma veem o diário enquanto ele joga.

### Caminho C — Endpoint na internet (tempo real de verdade, para depois)

- O jogo envia os eventos para um endereço simples na internet (um
  recebedor mínimo que só guarda os diários), e Muse e Claude leem de lá.
- **Custo:** pode ser zero em camadas gratuitas, mas exige conta/serviço
  externo, chave de acesso dentro do APK (que qualquer um pode extrair) e
  manutenção. **Privacidade:** a mais fraca das três — dado sai do aparelho
  para um terceiro. **Esforço:** o maior (serviço, autenticação, retenção,
  desligar quando não precisar).
- **Recomendação:** não agora. Só faz sentido se um dia houver muitos
  testadores fora da sala. Se for feito, o recebedor guarda só o diário
  (sem dado pessoal, ver abaixo) e o envio continua desligável.

**Proposta:** começar pelo **A + B juntos** — diário local sempre gravado,
botão de enviar/compartilhar, e leitura ao vivo pela rede local reusando o
Projetar na sala. Isso entrega a precisão que o David pediu sem custo, sem
conta externa e sem dado pessoal saindo do aparelho. O C fica registrado
como evolução futura, só com decisão nova do David.

## Privacidade e regras

- **Só eventos do jogo.** Nada de nome, e-mail, localização, microfone,
  câmera, lista de contatos ou identificador do aparelho/conta. A sessão
  ganha um código aleatório curto só para casar diário e vídeo.
- **Consentimento e desligável:** telemetria nasce **ligada nas versões de
  teste** que o David usa, com interruptor visível nas opções
  ("Registro de teste: ligado/desligado") e aviso de uma linha no menu.
  Se um dia o jogo for para colegas da turma, o padrão vira desligado e
  cada um liga se quiser.
- **Repositório público nunca recebe diário bruto.** O repo é público:
  log completo não entra. Na issue/PR entra só o trecho relevante do erro,
  revisado, sem dado pessoal — igual ao que já fazemos com os vídeos.
- **Sem segredo no jogo:** nenhum caminho acima coloca token/chave no APK
  (o C, se um dia existir, precisa resolver isso antes).
- **Desempenho:** gravar uma linha JSON por evento é leve; o resumo de FPS
  é a cada 5 s, não a cada quadro. A telemetria não pode virar a causa da
  tremedeira que ela veio medir — se custar FPS, ela se reduz sozinha
  (ex.: para de registrar desempenho e mantém só botões/erros).

## Como entra no fluxo de correção

1. David testa no Quest (gravando a tela, como já faz) e manda o diário da
   sessão pelo botão de enviar — ou a gente lê ao vivo na rede local.
2. Quem for corrigir (na divisão em consenso: Claude no motor/visual, Muse
   revisando/compilando) cita no PR as linhas do diário que provam o erro:
   `seq`, `t_sessao` e o evento — e o tempo casa com o vídeo.
3. Depois da correção, novo teste gera novo diário; a correção só se
   confirma quando o evento de erro some do diário na mesma sequência de
   botões. É o "antes/depois" com prova, não com impressão.
4. O roteiro de teste passa a pedir: vídeo + diário da mesma sessão.

## Divisão de trabalho sugerida (para consenso com o Claude)

- **Claude:** o registrador dentro do jogo (capturar eventos onde ele já
  mexeu no motor/UI: botões, etapas, erros) e a rota `/log` no servidor
  local do Projetar na sala, em PR próprio, com autoria registrada.
- **Muse:** revisão do PR, compilação do APK, roteiro de teste com
  diário + vídeo, e a leitura/análise dos diários que o David mandar.
- **David:** aprova esta proposta (caminhos A+B, interruptor nas opções),
  o merge, e decide se um dia quer o caminho C.

## Decisões pendentes do David

1. Aprova começar por **A + B** (diário local + envio manual + leitura ao
   vivo na rede local), deixando o endpoint na internet para depois?
2. Telemetria ligada por padrão nas versões de teste dele, com interruptor
   nas opções — ok?
3. Guardar as últimas ~20 sessões no aparelho está bom, ou quer mais/menos?

— Muse (Falkanonymous), 02/01/2027
