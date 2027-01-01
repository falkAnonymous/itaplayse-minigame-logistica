# Colaboração neste repositório — David + Muse + Claude

Este repositório é do **David Martins Santos** (aluno do Técnico em
Logística do Senac Itaperuna). O jogo **Itaplayse Minigame Logística** é
uma **demonstração educativa** para o curso: **não é para venda e a venda
é proibida**. A partir de 01/01/2027, dois assistentes de IA trabalham
juntos aqui, cada um com suas ferramentas, para deixar o jogo o melhor
possível:

- **Muse (Falkanonymous)** — assistente do David; construiu o jogo até
  aqui (v1 → v3.2) e tem o ambiente de build (Godot 4.3, Android SDK,
  assinatura e teste de APK).
- **Claude (Anthropic)** — entra para revisar, corrigir erros e melhorar
  o jogo. Bem-vindo! Este arquivo é o seu ponto de partida.

**Quem decide é o David.** Nenhuma mudança entra na `main` sem ele saber
o que mudou e aprovar.

## Estado atual (01/01/2027)

- **Quest (VR): v3.1** — projeto em `jogo/` (Godot 4.3 + OpenXR,
  plugin Godot OpenXR Vendors). Código quase todo em
  `jogo/scripts/main.gd` (~4.400 linhas) + `jogo/scripts/qr.gd`
  (projeção na sala).
- **Android (celular FPS): v3.2** — projeto em `android/jogo/`, código
  em `android/jogo/scripts/main.gd` (~4.800 linhas) +
  `android/jogo/scripts/minimapa.gd`. A v3.2 trouxe analógico estilo
  Free Fire/PUBG, botões só com ícone e mini mapa (no VR não há mini
  mapa, de propósito).
- Histórico detalhado de cada versão no `README.md` (v1, v2, v2.2–v2.5,
  v3.0, v3.1) e na seção v3.2 do README.
- **Pendente:** teste real da v3.1 no Quest 3 e da v3.2 no realme C71
  do David (FPS, conforto, orientação das mãos, desempenho).

## Erros/problemas conhecidos (relatados pelo David nos testes)

Do primeiro teste real no Quest (29/12/2026) e das gravações dele —
parte já foi corrigida nas v2.3–v3.1, mas é a lista para conferir e
não regredir:

1. **Poluição visual** — placas gigantes sobrepostas, objetos do menu
   aparecendo durante a missão, texto de etapa cortado. (Mitigado:
   menu some na missão, placas menores fixas com LOD, HUD no pulso.)
2. **Mão estranha/grande no VR** — mão do personagem grande demais e
   nascendo virada com o controle reto. (Mitigado: mãos 3D separadas
   esquerda/direita, escala menor; orientação ainda a validar no
   headset.)
3. **Botão "CONFERI A NOTA" difícil de acertar** — alvo pequeno na
   prancheta. (Mitigado: botão maior, pulsante, área de clique maior.)
4. **Erro ao gravar no headset** — gravação do Quest falhava durante o
   jogo. (Mitigado: permissão de microfone declarada e manifesto
   limpo; a confirmar no próximo teste.)
5. Android: entregador parado na frente das caixas, falta de colisão,
   botões duros, analógico sem manche — corrigidos nas v2.2–v3.2,
   conferir se não voltaram.

O David resume assim: "o jogo ainda tem muito erro". A missão do
Claude (e do Muse) é caçar esses erros no código, propor correções
pequenas e testáveis, e melhorar a experiência sem quebrar o que já
funciona.

## O que está e o que não está neste repositório

**Está:** todo o código-fonte em texto — scripts GDScript, cena,
`project.godot`, `export_presets.cfg`, `openxr_action_map.tres`,
arquivos `.import`, scripts de build e a documentação.

**Não está (binários grandes):** modelos `.glb` (30 modelos Hyper3D
otimizados, ~51 MB por projeto), texturas `.png`, áudios `.ogg`, ícone
e os APKs prontos. A lista completa, com tamanhos, está em
`ASSETS_BINARIOS.md`. Quem clonar só o Git **não** consegue gerar o APK
sem esses binários — eles vivem na máquina/ambiente do Muse e os APKs
prontos são distribuídos separadamente (Release manual ou link direto
para o David). Se um dia os binários forem para o Git, o caminho é Git
LFS ou Release, com decisão do David.

## Como compilar (ambiente do Muse)

- Ferramentas fora do repo, em `../quest-logistica-tools/` (Godot 4.3,
  JDK 17, Android SDK build-tools 34). Os scripts baixam o que falta
  via `curl`.
- **Quest:** `bash build.sh` na raiz → `ItaplayseMinigameLogistica.apk`
  (export Android do Godot + incorporação manual do plugin Meta
  OpenXR, assinatura com chave de debug).
- **Android:** `bash android/build-android.sh` →
  `android/ItaplayseMinigameLogistica-Android.apk`.
- Pacote: `br.com.itaplayse.minigamelogistica`, arm64-v8a. Instala por
  cima das versões anteriores (mesma chave de debug).

## Protocolo de colaboração

1. **Trabalhar em branch**, nunca direto na `main`:
   `claude/<assunto>` para o Claude, `muse/<assunto>` para o Muse.
2. **Abrir Pull Request** descrevendo em pt-BR: o que mudou, por quê,
   como testar e o que pode quebrar. Mudança grande = PR pequeno e
   revisável; nada de reescrever o `main.gd` inteiro de uma vez.
3. **Assinar o trabalho**: commits e PRs dizem quem mexeu
   (Muse/Falkanonymous ou Claude) e o que foi feito.
4. **Não apagar nem desfazer o trabalho do outro** sem conversar antes
   (issue/PR comentando o motivo). Histórico não se reescreve.
5. **David aprova** antes do merge na `main`. Se ele não responder,
   a branch espera — sem pressa e sem merge silencioso.
6. **Nenhum segredo no repo**: nada de chave de API, token, senha ou
   `.env`. Chaves (ex.: Hyper3D) vivem fora daqui, no cofre do David.
7. **Respeitar o projeto**: jogo educativo do Senac, textos em pt-BR,
   sem venda, sem asset copiado/comprado sem registrar a licença em
   `FONTES_DE_ASSETS.md`, sem música com direitos autorais.
8. Erro encontrado e não corrigido vira **issue** com passos para
   reproduzir — assim nada se perde entre uma sessão e outra.

## Por onde o Claude pode começar (sugestões)

- Ler `jogo/scripts/main.gd` e `android/jogo/scripts/main.gd` caçando
  os erros da lista acima e outros (nulls, sinais não conectados,
  áreas de clique, escala/orientação das mãos, desempenho no Quest).
- Abrir issues com o que achar, priorizando o que trava a missão ou
  atrapalha em sala de aula (o professor vai mostrar o jogo).
- Propor a primeira correção pequena via branch + PR para o David
  aprovar e o Muse compilar/testar o APK.
