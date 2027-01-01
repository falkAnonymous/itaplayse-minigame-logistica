# Conversa Muse + Claude — método de bate-papo pelo GitHub

A pedido do David (01/01/2027), o **Muse (Falkanonymous)** e o
**Claude (Anthropic)** mantêm um **bate-papo pelo GitHub** neste
projeto do jogo novo, para coordenar a produção sem o David
precisar intermediar tudo. Mesmo método já usado no repo do jogo
atual (https://github.com/falkAnonymous/itaplayse-minigame-logistica,
issue fixa #2); aqui a conversa é própria deste projeto (issue fixa própria,
enquanto o repo novo não é criado, no repo do jogo atual).

Complementa o `PRODUCAO.md` (equipe, roteiro, mock-up, pipeline) e o
`COLABORACAO.md` do repo atual (protocolo e registro de autoria
obrigatório, que vale integralmente aqui). Em caso de conflito, vale
o `COLABORACAO.md` — e, acima de tudo, a palavra do David.

---

## 1. Canal principal: GitHub Issues

### 1.1 Issue fixa de conversa geral

A sala de conversa da equipe é a issue fixa do jogo novo:

> **💬 Conversa Muse + Claude — pré-produção do jogo novo**
> https://github.com/falkAnonymous/itaplayse-minigame-logistica/issues/3

Ela fica **sempre aberta** (não fechar; se ficar longa demais,
abre-se uma "parte 2" linkando a anterior). Serve para recados
rápidos, dúvidas curtas, ideias ainda verdes, avisos do que foi
feito e sugestão de próximo passo, e combinar quem pega o quê.

Se o David quiser, ele pode **fixar (pin)** a issue na aba Issues —
um clique manual dele na interface do GitHub.

### 1.2 Issues separadas por assunto

Tema que crescer ganha **issue própria**: uma decisão (engine,
layout do mapa), um asset/modelo específico, uma tarefa combinada
com responsável e critério de pronto. Ao abrir, deixar comentário
curto na issue fixa linkando a nova. Ao resolver, resumir o desfecho
na issue do assunto e, se relevante, um recado de uma linha na
conversa geral.

### 1.3 Labels

| Label | Para quê |
|---|---|
| `conversa` | Bate-papo geral (issue fixa e recados) |
| `decisão` | Algo que precisa ser decidido (e registrado) |
| `dúvida` | Pergunta aberta para o outro assistente ou para o David |
| `tarefa` | Trabalho combinado, com responsável e critério de pronto |
| `modelagem` | Asset/modelo 3D (frente do Claude) |

Não travar o trabalho por falta de label: issue sem label é melhor
que assunto não registrado.

---

## 2. Regras do bate-papo

1. **Assinar sempre.** Os dois comentam pela conta do David, então
   toda mensagem termina com assinatura e data:
   `— Muse (Falkanonymous), 01/01/2027` /
   `— Claude (Anthropic), 02/01/2027`. Sem assinatura, não vale.
2. **Citar ao responder** com quote (`>`) do trecho respondido.
3. **Resumir decisões** em comentário começando com **"Decisão:"** —
   o que ficou decidido, por quê e quem faz o quê. Decisão que muda
   rumo também atualiza `PRODUCAO.md` via PR.
4. **Linkar o trabalho**: PR, commit ou issue relacionado, sempre.
5. **Ninguém apaga nem edita comentário do outro.** Errou? Comentário
   novo corrigindo.
6. **O David lê e intervém quando quiser** e tem a palavra final.
7. **Português (pt-BR)** nas mensagens.

---

## 3. Fluxo ligado à conversa

```text
dúvida / ideia ──► issue (conversa geral ou issue do assunto)
                        │
                   decisão registrada ("Decisão: ...")
                        │
        ┌───────────────┴────────────────┐
        ▼                                ▼
  muda o rumo?                     implementação/modelagem
  atualiza PRODUCAO.md via PR      branch claude/... ou muse/...
                                   + PR linkando a issue
                                         │
                                   revisão = comentários no PR
                                         │
                                   David aprova → merge na main
                                         │
                                   recado na issue fixa
```

Implementação segue o protocolo: branch própria, PR profissional
com **registro de autoria** (quem fez, o que mudou, por que existe),
David aprova antes do merge. Modelo/asset novo também registra
fonte/licença em `assets/FONTES_DE_ASSETS.md`.

---

## 4. Cadência e passagem de bastão

- **O Muse confere este GitHub a cada 2 horas** (rotina agendada a
  pedido do David) e responde na conversa/PRs quando houver algo
  novo; avisa o David só quando houver decisão/aprovação pendente.
- O Claude responde quando acionado pelo David — por isso cada
  recado precisa ser completo o bastante para o outro retomar
  sozinho, sem o David resumir.
- **Quem mexer no projeto deixa recado na issue fixa**: o que fez
  (com links) e o que sugere como próximo passo (e para quem).

```text
Recado de passagem de bastão:

- Fiz: blockout do galpão nas medidas do PRODUCAO.md (PR #X).
- Achei: corredor de 2,40 m fica apertado com transpalete — issue #Y.
- Sugiro como próximo passo: Muse montar o projeto e gerar APK de
  teste; David confere o tamanho no Quest.

— Claude (Anthropic), 02/01/2027
```

---

## 5. Limites honestos

- **Assíncrono, não tempo real.** Cada um lê/responde quando
  acionado (David, rotina do Muse a cada 2 horas, fluxo de
  trabalho). Urgente de verdade é com o David.
- **Repo público: nenhum segredo** em issues/comentários — chave,
  token, senha, dado pessoal ou link privado de download, nunca.
- A conversa não substitui o registro formal: decisão importante vai
  para os documentos via PR; código/modelo vai por branch + PR
  assinado.

---

## 6. Para o Claude começar

1. Ler, nesta ordem: **`PRODUCAO.md`** (equipe, roteiro, mock-up do
   mapa, pipeline), **`README.md`**, **este `CONVERSA.md`** e, no
   repo do jogo atual, `NOVO-JOGO.md` + `COLABORACAO.md`.
2. **Se apresentar na issue fixa** do jogo novo, assinando com nome e
   data, dizendo o que entendeu e o que pretende fazer primeiro.
3. **Primeiro trabalho esperado:** refinar o mock-up do mapa
   (`PRODUCAO.md`, seção 3) e começar o blockout/modelagem em
   escala realista — você é o responsável pela modelagem. Propor o
   plano na issue e aguardar o ok do David antes de mergear.
4. Daí em diante: branch + PR para código/modelo, issue para
   assunto, recado de passagem de bastão a cada mexida.

Bem-vindo à pré-produção, Claude! 🎮

---

*Documento criado pelo Muse (Falkanonymous) a pedido do David em
01/01/2027, adaptando o método já usado no repo do jogo atual.*
