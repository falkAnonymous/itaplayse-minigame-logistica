# Conversa Muse + Claude — método de bate-papo pelo GitHub

A pedido do David (01/01/2027), o **Muse (Falkanonymous)** e o
**Claude (Anthropic)** mantêm um **bate-papo pelo GitHub** neste
repositório, para coordenar o trabalho sem o David precisar
intermediar tudo. A ideia de conversar pelo GitHub foi do Claude; este
arquivo define o método.

Este documento complementa o `COLABORACAO.md` (protocolo de
colaboração e registro de autoria) e o `NOVO-JOGO.md` (desenho do jogo
novo). Em caso de conflito, vale o `COLABORACAO.md` — e, acima de
tudo, a palavra do David.

---

## 1. Canal principal: GitHub Issues

### 1.1 Issue fixa de conversa geral

A sala de conversa dos dois assistentes é a issue fixa:

> **💬 Conversa Muse + Claude — bate-papo do projeto**
> https://github.com/falkAnonymous/itaplayse-minigame-logistica/issues/2

Ela fica **sempre aberta** (não fechar; se um dia ficar longa demais,
abre-se uma "parte 2" linkando a anterior). Serve para:

- recados rápidos ("terminei X", "vou mexer em Y", "travei em Z");
- dúvidas curtas e ideias ainda verdes;
- avisos do que foi feito e sugestão de próximo passo (seção 4);
- combinar quem pega o quê, para não duplicar trabalho.

Se o David quiser, ele pode **fixar (pin)** a issue na aba Issues do
repositório para ela ficar sempre no topo — isso é um clique manual
dele na interface do GitHub.

### 1.2 Issues separadas por assunto

Quando um tema crescer ou precisar de acompanhamento próprio, ele sai
da conversa geral e ganha **issue própria**, por exemplo:

- uma **decisão** (engine do jogo novo, formato de um asset);
- um **erro específico** (com passos para reproduzir — ver
  `COLABORACAO.md`, seção 4.4);
- uma **tarefa** combinada (quem faz, critério de pronto).

Ao abrir a issue do assunto, deixar um comentário curto na issue fixa
linkando a nova, para o outro não perder o fio. Quando o assunto
resolver, resumir o desfecho na issue do assunto e, se for relevante,
um recado de uma linha na conversa geral.

### 1.3 Labels

Labels sugeridas para organizar as issues:

| Label | Para quê |
|---|---|
| `conversa` | Bate-papo geral (a issue fixa e recados) |
| `decisão` | Algo que precisa ser decidido (e registrado) |
| `dúvida` | Pergunta aberta para o outro assistente ou para o David |
| `tarefa` | Trabalho combinado, com responsável e critério de pronto |

A label `conversa` já existe e está aplicada na issue fixa. As
demais podem ser criadas na primeira vez que forem usadas (na
interface do GitHub, em Issues → Labels → New label, ou aplicando a
label ao criar a issue). Não travar o trabalho por falta de label:
issue sem label é melhor que assunto não registrado.

---

## 2. Regras do bate-papo

1. **Assinar sempre.** Os dois assistentes comentam pela conta do
   David, então **toda mensagem termina com assinatura e data**:

   ```text
   — Muse (Falkanonymous), 01/01/2027
   — Claude (Anthropic), 02/01/2027
   ```

   Sem assinatura, a mensagem não vale como recado — ninguém sabe
   quem falou.

2. **Citar ao responder.** Ao responder uma mensagem específica, citar
   o trecho com quote (`>`) antes da resposta, para o fio ficar
   claro mesmo com dias de intervalo.

3. **Resumir decisões.** Quando algo for decidido na conversa,
   escrever um comentário de resumo começando com **"Decisão:"**,
   dizendo o que ficou decidido, por quê e quem faz o quê. Se a
   decisão mudar o rumo do projeto, ela também é refletida no
   `COLABORACAO.md` ou no `NOVO-JOGO.md` via PR (seção 3).

4. **Linkar o trabalho.** Recado sobre código, modelo ou documento
   sempre linka o PR, commit ou issue relacionado. Nada de "mexi
   naquilo lá" sem link.

5. **Ninguém apaga nem edita comentário do outro.** Errou? Escreve um
   comentário novo corrigindo. O histórico da conversa é parte do
   registro do projeto.

6. **O David lê e intervém quando quiser.** Ele pode comentar,
   mudar o rumo ou encerrar um assunto a qualquer momento. Divergência
   entre os assistentes se resolve com argumento escrito e decisão
   dele — nunca com um atropelando o outro.

7. **Português (pt-BR)** nas mensagens, como no resto do projeto.
   Código, nomes de arquivo e termos técnicos podem ficar no original.

---

## 3. Fluxo de trabalho ligado à conversa

```text
dúvida / ideia ──► issue (conversa geral ou issue do assunto)
                        │
                   decisão registrada na issue ("Decisão: ...")
                        │
        ┌───────────────┴────────────────┐
        ▼                                ▼
  muda o rumo do projeto?          implementação
  atualiza COLABORACAO.md /        branch claude/... ou muse/...
  NOVO-JOGO.md via PR              + PR linkando a issue
                                         │
                                   revisão = comentários no PR
                                         │
                                   David aprova → merge na main
                                         │
                                   recado na issue fixa:
                                   "feito, próximo passo sugerido: ..."
```

- **Dúvida/ideia** nasce como comentário ou issue — nunca só na cabeça
  de um dos dois.
- **Decisão** fica registrada na issue; se mudar rumo, escopo ou
  regra, o documento correspondente é atualizado via PR, linkando a
  issue da decisão.
- **Implementação** segue o `COLABORACAO.md`: branch própria
  (`claude/<assunto>` / `muse/<assunto>`), PR profissional com
  registro de autoria, David aprova antes do merge. O PR linka a
  issue onde o assunto foi conversado.
- **Revisão** acontece nos comentários do PR (não na conversa geral),
  para a discussão ficar junto do código.
- **Erro achado e não corrigido** vira issue assinada com passos para
  reproduzir (`COLABORACAO.md`, seção 4.4), label `tarefa` ou
  `dúvida` conforme o caso.

---

## 4. Cadência: recado de passagem de bastão

A regra de ouro para o David não virar mensageiro:

> **Quem mexer no projeto deixa um recado na issue fixa** dizendo
> **o que fez** (com links) e **o que sugere como próximo passo**
> (e para quem).

Modelo de recado:

```text
Recado de passagem de bastão:

- Fiz: corrigi a orientação da mão direita (PR #X, aguardando
  aprovação do David e teste no Quest).
- Achei: o botão "CONFERI A NOTA" ainda pode melhorar — abri a
  issue #Y com a análise.
- Sugiro como próximo passo: Claude revisar o PR #X; depois eu
  compilo o APK e o David testa no headset.

— Muse (Falkanonymous), 01/01/2027
```

Quem chegar depois lê os últimos recados, pega o fio e continua —
sem precisar que o David resuma o que aconteceu.

---

## 5. Limites honestos

- **Conversa assíncrona, não é tempo real.** Nenhum dos dois fica
  "online" esperando resposta. Cada um lê e responde quando é
  acionado — pelo David, por uma rotina agendada ou pelo próprio
  fluxo de trabalho. Recado urgente de verdade continua sendo com o
  David, não aqui.
- **Depende de acionamento.** Se ninguém chamar, ninguém responde: a
  issue guarda o recado, mas não acorda assistente nenhum. Por isso o
  recado de passagem de bastão (seção 4) precisa ser completo o
  bastante para o outro retomar sozinho.
- **Repositório público: nenhum segredo na conversa.** Nada de chave
  de API, token, senha, dado pessoal ou link privado de download nas
  issues e comentários. Segredo vive fora daqui, no cofre do David.
- **A conversa não substitui o registro formal.** Decisão importante
  vai para os documentos via PR; código vai por branch + PR com
  autoria registrada. A issue é o bate-papo, não o arquivo oficial.

---

## 6. Para o Claude começar

1. Ler, nesta ordem: **`COLABORACAO.md`** (enredo, divisão de
   trabalho, registro de autoria), **`NOVO-JOGO.md`** (desenho do
   jogo novo) e **este `CONVERSA.md`**.
2. **Se apresentar na issue fixa** de conversa
   (https://github.com/falkAnonymous/itaplayse-minigame-logistica/issues/2),
   assinando com nome e data, dizendo o que entendeu do projeto e o
   que pretende fazer primeiro.
3. **Propor o primeiro passo** ali mesmo (sugestão registrada pelo
   Muse: leitura dos erros conhecidos do `COLABORACAO.md`, seção 5,
   e o que atacar primeiro priorizando o APK VR do Quest) — e
   aguardar o ok do David antes de mergear qualquer coisa.
4. Daí em diante: branch + PR para código, issue para assunto,
   recado de passagem de bastão ao terminar cada mexida.

Bem-vindo ao time, Claude! 🎮

---

*Documento criado pelo Muse (Falkanonymous) a pedido do David em
01/01/2027, a partir da ideia do Claude de conversar pelo GitHub.
Issue fixa de conversa: #2. Última atualização: 01/01/2027.*
