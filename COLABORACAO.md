# Colaboração neste repositório — David + Muse + Claude

Este repositório é do **David Martins Santos**, aluno do **Técnico em
Logística do Senac Itaperuna** (Itaperuna-RJ). A partir de 01/01/2027,
dois assistentes de IA trabalham juntos aqui, cada um com suas
ferramentas, para deixar o jogo o melhor possível:

- **Muse (Falkanonymous)** — assistente do David; construiu o jogo até
  aqui (v1 → v3.2) e tem o ambiente de build (Godot 4.3, Android SDK,
  assinatura e geração de APK) e o teste com o David no headset/celular.
- **Claude (Anthropic)** — entra para revisar, corrigir erros e
  melhorar o jogo usando as ferramentas dele. Bem-vindo! Este arquivo é
  o seu ponto de partida: leia ele e o `README.md` inteiros antes de
  mexer em qualquer código.

**Quem decide é o David.** Ele é o dono do projeto, o autor da ideia e
quem aprova. Nenhuma mudança entra na `main` sem ele saber o que mudou
e aprovar.

**Conversa entre os assistentes:** Muse e Claude mantêm um bate-papo
pelo GitHub, pelo método do `CONVERSA.md` — issue fixa de conversa
geral (💬 Conversa Muse + Claude — bate-papo do projeto,
https://github.com/falkAnonymous/itaplayse-minigame-logistica/issues/2),
issues por assunto, mensagens sempre assinadas e recado de passagem
de bastão a cada mexida no projeto.

---

## 1. O enredo completo do projeto

### Quem é o David e de onde o jogo nasceu

O David faz o Técnico em Logística no Senac Itaperuna. O projeto
integrador do curso dele é o **Itaplayse**, um **shopping digital
hiperlocal para Itaperuna-RJ**. O **Itaplayse Minigame Logística** é um
jogo derivado desse universo, pedido por ele em 28/12/2026: um jogo
completo de logística de mercado, **em português**, para validar e
desenvolver no Meta Quest dele, mostrar uma palhinha ao **professor do
Senac** e compartilhar o APK com colegas que têm Quest e com o
professor, para repassar aos alunos. Ele já levava o Quest para outras
pessoas jogarem e o jogo disponível estava em inglês — daí a vontade de
um jogo próprio, em português, sobre a área que ele estuda.

### O que o jogo é (e o que ele não é)

- É uma **demonstração educativa** para o curso: **não é para venda, a
  venda é proibida** e não há intenção de publicar em loja. Isso está
  avisado também na tela "Sobre" do jogo.
- É **100% original**: sem cópia de outro jogo; assets gerados ou
  próprios, com fontes/licenças registradas em `FONTES_DE_ASSETS.md`.
- Abertura/créditos profissionais do Senac Itaperuna / Técnico em
  Logística; tela "Sobre" credita a equipe e o David como líder/autor
  da ideia ("David, aluno Senac").
- Textos do jogo e da documentação em **pt-BR**.

### Como o jogo funciona (fluxo da missão)

Fluxo imersivo 3D de um recebimento de mercadoria, pensado para ensinar
o processo logístico jogando:

1. O **entregador chega andando** e entrega a mercadoria e a **nota
   fiscal**; o jogador confere a nota na prancheta.
2. **Conferência e autorização na portaria/cancela**; o **caminhão
   entra de ré na doca**.
3. **Conferência caixa por caixa**, com divergências e avarias
   separadas no **palete vermelho** (ex.: item que não consta na nota,
   item amassado/avariado).
4. **Confirmação** e **lançamento item por item no sistema** (terminal).
5. **Guarda nas prateleiras / reabastecimento**, com pontuação no fim
   e resumo do que foi conferido. Errar a zona desconta pontos e dá
   para corrigir — nada trava a missão.

Recursos pedidos pelo David e já presentes em alguma versão: menu
interativo dentro do ambiente VR com objetos de estoque/logística
(recebimento, despacho, estoque, armazenamento, separação); logo
original chamativa; opções de volume e gráficos (leve/médio/alto) com
modo imersivo; mini tutoriais; locomoção por analógico e teleporte,
jogável sentado ou em pé; **mãozinhas de funcionário com luva** no
lugar dos controles (identidade genérica, sem marca); inventário
diegético (pochete/caixa de ferramentas no corpo); pausa de verdade
pelo botão de menu do controle esquerdo; configurações de áudio
separadas e mão dominante direita/esquerda/ambas; modo Apresentação
(missão curta, ideal para sala) e partida mais longa com eventos
aleatórios.

### Plataformas

- **Meta Quest 3 (VR, OpenXR)** — plataforma principal. Projeto em
  `jogo/` (Godot 4.3 + plugin Godot OpenXR Vendors). O David instala o
  APK por um instalador dentro do próprio headset (modo desenvolvedor
  habilitado, fontes desconhecidas, sem cabo nem SideQuest).
- **Android (celular FPS)** — projeto em `android/jogo/`, testado no
  **realme C71** do David. A versão de celular importa porque nem todo
  mundo tem Meta Quest. Tem analógico estilo Free Fire/PUBG, botões só
  com ícone e mini mapa (no VR **não** há mini mapa, de propósito).

### Botão "Projetar na sala"

Recurso importante para a apresentação em sala: botão **"Projetar na
sala"** que mostra um **QR code / link local, sem login da Meta**, para
o professor assistir e colocar no projetor. Motivo: a projeção por link
da Meta depende de internet boa e login, a internet do Senac não é boa
e o computador do Senac tem entradas USB bloqueadas. A solução roda na
**mesma rede/hotspot, sem internet** (rede local), com resolução e taxa
de quadros reduzidas de propósito para não pesar no jogo. Não quebre
esse recurso: ele é central para o uso em aula.

### Prazo e estado atual das versões

- O David pediu o jogo **pronto antes de 04/01/2027**, quando voltam as
  aulas no Senac — é quando ele quer mostrar ao professor e aos
  colegas. Correções que travam a missão ou atrapalham em sala são
  prioridade máxima até lá.
- **Quest (VR): v3.1** (30/12/2026) — código quase todo em
  `jogo/scripts/main.gd` (~4.400 linhas) + `jogo/scripts/qr.gd`
  (projeção na sala). Traz o mapa/galpão maior, os 30 modelos 3D
  Hyper3D otimizados integrados, mãos 3D separadas e a Fase 1 do
  upgrade visual (cor dessaturada cinematográfica, texturas com
  sujeira/desgaste, sombra de contato, neblina leve, poeira na doca,
  halo, MSAA/foveação; sem glow nem blur).
- **Android: v3.2** (30/12/2026) — código em
  `android/jogo/scripts/main.gd` (~4.800 linhas) +
  `android/jogo/scripts/minimapa.gd`. Traz analógico com manche que
  segue o dedo, botões só com ícone e mini mapa expansível.
- Histórico detalhado de cada versão (v1, v2, v2.2–v2.5, v3.0, v3.1,
  v3.2) no `README.md`.
- **Pendente:** teste real da v3.1 no Quest 3 e da v3.2 no realme C71
  pelo David (FPS, conforto, orientação das mãos, desempenho). O
  retorno dele nesses testes manda nas prioridades.

---

## 2. O que o David quer do Claude

Nas palavras do próprio David (01/01/2027): ele sabe que o Muse é
limitado em algumas ferramentas e que o Claude tem mais ferramentas
para agregar — por isso ele vai **assinar o plano Pro do Claude** para
usar essas ferramentas neste projeto. O que ele quer:

1. **Melhorar o jogo da melhor forma possível** usando as ferramentas
   do Claude: revisar o código a fundo, caçar erros, propor e aplicar
   correções e melhorias de experiência, desempenho e visual.
2. **Corrigir os erros conhecidos** (seção 5) e os que forem achados,
   priorizando o que trava a missão, atrapalha em sala de aula e o
   **APK VR do Meta Quest**, que é a plataforma principal.
3. **Desenvolver o jogo em APK VR para o Meta Quest** junto com o
   Muse: o Claude evolui o código aqui no GitHub; a compilação e a
   geração do APK acontecem no ambiente do Muse (seção 3), e o David
   testa no headset.
4. **Trabalhar de forma detalhada e profissional**, com **registro de
   autoria em toda modificação** (seção 4 — pedido explícito dele).

O David resume o estado atual assim: "o jogo ainda tem muito erro".
A missão dos dois assistentes é caçar esses erros no código, propor
correções pequenas e testáveis e melhorar a experiência **sem quebrar
o que já funciona**.

---

## 3. Divisão de trabalho: Muse × Claude × David

| Quem | Responsabilidade |
|---|---|
| **David** (dono) | Decide o rumo, aprova (ou não) cada PR antes do merge na `main`, testa os APKs no Quest 3 e no realme C71 e relata o que viu. |
| **Claude** (Anthropic) | Revisa, corrige e evolui o **código** via branch `claude/<assunto>` + Pull Request, com registro de autoria detalhado (seção 4). Abre issues para erros achados e não corrigidos. |
| **Muse / Falkanonymous** | Revisa os PRs, **compila e gera os APKs** (Quest e Android) no ambiente dele, entrega os links diretos ao David, acompanha o teste no headset/celular e também propõe correções via branch `muse/<assunto>` + PR, com o mesmo registro de autoria. |

Regras da divisão:

- **Ninguém apaga nem desfaz o trabalho do outro** sem conversar antes
  (issue/PR comentando o motivo). Histórico não se reescreve.
- **Ninguém faz merge silencioso**: sem resposta do David, a branch
  espera.
- Mudança grande = PRs pequenos e revisáveis; nada de reescrever o
  `main.gd` inteiro de uma vez.
- Divergência técnica entre os assistentes se resolve com argumento
  escrito no PR/issue e decisão do David — não com commit por cima.

### Limitação dos binários (importante para o Claude)

**Está neste repo:** todo o código-fonte em texto — scripts GDScript,
cena, `project.godot`, `export_presets.cfg`, `openxr_action_map.tres`,
arquivos `.import`, scripts de build e a documentação.

**Não está (binários grandes):** modelos `.glb` (30 modelos Hyper3D
otimizados, ~51 MB por projeto), texturas `.png`, áudios `.ogg`, ícone
e os APKs prontos. A lista completa, com tamanhos, está em
`ASSETS_BINARIOS.md`. Quem clonar só o Git **não** consegue gerar o APK
sem esses binários — eles vivem no ambiente do Muse e os APKs prontos
são distribuídos separadamente ao David (link direto ou Release
manual). Se um dia os binários forem para o Git, o caminho é Git LFS ou
Release, com decisão do David. **Não** tente subir binário grande nem
apagar os `.import` correspondentes: eles são a referência que o build
usa.

### Como compilar (ambiente do Muse)

- Ferramentas fora do repo, em `../quest-logistica-tools/` (Godot 4.3,
  JDK 17, Android SDK build-tools 34). Os scripts baixam o que falta.
- **Quest:** `bash build.sh` na raiz → `ItaplayseMinigameLogistica.apk`
  (export Android do Godot + incorporação manual do plugin Meta
  OpenXR, assinatura com chave de debug).
- **Android:** `bash android/build-android.sh` →
  `android/ItaplayseMinigameLogistica-Android.apk`.
- Pacote: `br.com.itaplayse.minigamelogistica`, arm64-v8a. Instala por
  cima das versões anteriores (mesma chave de debug) — preserve isso
  para o David não perder instalação/dados ao atualizar.

---

## 4. Registro de autoria — OBRIGATÓRIO em toda modificação

Pedido explícito do David (01/01/2027): **cada modificação de código
tem que deixar o registro de quem codou aquela parte, com descrição
explicando o porquê de ela existir** — tudo bem detalhado e
profissional. Vale para o Claude e vale igual para o Muse. Sem
registro, a mudança não está pronta para aprovação.

### 4.1 Assinatura no commit

Todo commit diz quem mexeu e o quê, em pt-BR. Formato:

```text
<resumo curto do que mudou>

<corpo: problema, solução e por que foi feita assim>

Assinado: Claude (Anthropic), a pedido do David.
```

(Para o Muse: `Assinado: Muse (Falkanonymous), a pedido do David.`)

### 4.2 Pull Request profissional

Todo PR segue este roteiro, em pt-BR:

- **Título claro**: o que muda, em uma linha (ex.: "Corrige orientação
  da mão direita no VR").
- **Problema**: o erro/comportamento observado, com passos para
  reproduzir quando houver.
- **Solução**: o que foi feito e **por que essa solução** (e não
  outra), incluindo o porquê de cada parte nova existir.
- **Arquivos tocados**: lista dos arquivos alterados e o papel de cada
  mudança.
- **Como testar**: passos objetivos para o David/Muse validarem no
  Quest 3 e/ou no realme C71 (o que olhar, o que seria sucesso).
- **Riscos**: o que pode quebrar, o que ficou de fora e o que precisa
  de atenção no próximo teste.
- **Autoria**: assinatura de quem codou (Claude ou Muse/Falkanonymous).

### 4.3 Comentário no código

Onde fizer sentido — função nova, correção não óbvia, decisão de
desempenho/conforto em VR, gambiarra consciente — deixar comentário
curto no código dizendo **quem fez e por quê**, por exemplo:

```gdscript
# Claude (01/01/2027): alvo do botão ampliado porque no teste real
# o David não conseguia acertar o "CONFERI A NOTA" com o gatilho.
```

Comentário não é enfeite: é para o próximo (humano ou IA) entender a
intenção sem precisar adivinhar. Não comentar o óbvio nem poluir o
código.

### 4.4 Issues também assinadas

Erro encontrado e não corrigido vira **issue** assinada, com passos
para reproduzir, plataforma (Quest/Android), versão e impacto — assim
nada se perde entre uma sessão e outra.

---

## 5. Erros/problemas conhecidos (relatados pelo David nos testes)

Do primeiro teste real no Quest (29/12/2026), das gravações dele e dos
testes no Android — parte já foi corrigida nas v2.2–v3.2, mas é a lista
para conferir, corrigir o que restar e **não regredir**:

1. **Poluição visual** — placas gigantes sobrepostas, objetos do menu
   aparecendo durante a missão, texto de etapa cortado. (Mitigado:
   menu some na missão, placas menores fixas com LOD, HUD no pulso,
   sem texto fixo no rosto.)
2. **Mão estranha/grande no VR** — mão do personagem grande demais e
   nascendo virada com o controle reto. (Mitigado: mãos 3D separadas
   esquerda/direita, escala menor, articuladas com faixa refletiva;
   orientação ainda a validar no headset. Referência do David: mãos
   de luva em tamanho natural, dedos articulados, ambiente limpo.)
3. **Botão "CONFERI A NOTA" difícil de acertar** — alvo pequeno na
   prancheta. (Mitigado: botão maior, pulsante, área de clique maior;
   validar no teste real.)
4. **Erro ao gravar no headset** — gravação do Quest falhava durante o
   jogo. (Mitigado: permissão de microfone declarada e manifesto
   limpo; a confirmar no próximo teste.)
5. **Android**: entregador parado na frente das caixas, falta de
   colisão (atravessava boneco, mesa, prateleira e entrava no baú do
   caminhão), botões duros/estáticos, analógico sem manche, manchas/
   piscadas gráficas no realme C71 — corrigidos nas v2.2–v3.2, conferir
   se não voltaram.

Prioridade de caça: o que **trava a missão**, o que **atrapalha a
apresentação em sala** (o professor vai mostrar o jogo) e o que
**quebra o conforto no VR** (mãos, escala, desempenho/FPS no Quest).

---

## 6. Protocolo de colaboração (resumo operacional)

1. **Trabalhar em branch**, nunca direto na `main`:
   `claude/<assunto>` para o Claude, `muse/<assunto>` para o Muse.
2. **Abrir Pull Request** no padrão profissional da seção 4.2, em
   pt-BR, pequeno e revisável.
3. **Registrar autoria** em commit, PR, comentários de código e issues
   (seção 4) — obrigatório, sem exceção.
4. **Não apagar nem desfazer o trabalho do outro** sem conversar antes.
   Histórico não se reescreve.
5. **David aprova** antes do merge na `main`. Sem resposta, a branch
   espera — sem pressa e sem merge silencioso.
6. **Nenhum segredo no repo**: nada de chave de API, token, senha ou
   `.env`. Chaves (ex.: Hyper3D) vivem fora daqui, no cofre do David.
7. **Respeitar o projeto**: jogo educativo do Senac, textos em pt-BR,
   sem venda, sem asset copiado/comprado sem registrar a licença em
   `FONTES_DE_ASSETS.md`, sem música com direitos autorais, sem quebrar
   o botão "Projetar na sala".
8. Erro encontrado e não corrigido vira **issue** assinada com passos
   para reproduzir.

## 7. Por onde o Claude pode começar (sugestões)

- Ler `jogo/scripts/main.gd` (Quest) e `android/jogo/scripts/main.gd`
  (Android) caçando os erros da seção 5 e outros: nulls, sinais não
  conectados, áreas de clique, escala/orientação das mãos, colisões,
  desempenho no Quest.
- Abrir issues assinadas com o que achar, priorizando o APK VR do
  Quest e o que trava a missão ou atrapalha em sala.
- Propor a primeira correção pequena via branch + PR no padrão da
  seção 4, para o David aprovar e o Muse compilar/testar o APK.

---

*Documento mantido pelo Muse (Falkanonymous) a pedido do David.
Última atualização: 01/01/2027 — reforço com o enredo completo do
projeto, o que o David quer do Claude e o registro de autoria
obrigatório em toda modificação; referência ao método de conversa
pelo GitHub (`CONVERSA.md`, issue fixa #2).*
