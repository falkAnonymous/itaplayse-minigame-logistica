# Itaplayse Minigame Logística — versão Android (celular, 3D)

Jogo 3D jogável de verdade no celular, com a mesma missão da versão Meta
Quest v2: o entregador chega a pé, você confere a nota fiscal, autoriza a
cancela, o caminhão entra de ré na doca, você confere caixa por caixa
(certa na mesa de conferência; errada ou avariada no palete vermelho de
divergências), lança item por item no sistema e guarda cada caixa no vão
da prateleira com o nome do produto. Pontuação, resumo no final e jogar
de novo. Errar desconta 50 pontos, mas nada trava.

Substitui a versão `celular/` anterior (rejeitada por parecer jogo de
perguntas): aqui você anda pelo cenário em primeira pessoa.

## Por que paisagem (deitado)?

Jogo 3D com dois polegares pede tela deitada: joystick de um lado,
botões de ação do outro e campo de visão largo para enxergar a doca,
o caminhão e as placas — igual a FPS de celular. Em retrato os botões
brigariam com o cenário.

## Como jogar — controles estilo FPS mobile

- **Joystick virtual analógico (esquerda)**: andar para qualquer direção
  (empurrar pouco anda devagar, empurrar até o fim anda rápido).
- **Arrastar o lado direito da tela**: olhar ao redor (câmera em
  primeira pessoa).
- **Mira no centro da tela**: fica verde e mostra o nome do alvo quando
  há algo interagível por perto e na sua frente.
- **Botões de ação (direita), contextuais** — só aparecem/acendem quando
  fazem sentido:
  - **INTERAGIR** (botão grande): falar com o entregador, ler a nota na
    prancheta, autorizar a entrada no poste, abrir o terminal do sistema.
  - **PEGAR** (botão grande vira PEGAR): perto de uma caixa.
  - **SOLTAR** (botão grande vira SOLTAR): segurando uma caixa, solta
    onde você está.
  - **ENTREGAR / GUARDAR** (azul): só aparece segurando a caixa dentro
    da zona certa (mesa, palete de divergências ou vão da prateleira) —
    confirma a entrega encaixando a caixa no lugar.
  - **CANCELAR** (vermelho): só segurando uma caixa — devolve a caixa
    ao lugar de onde pegou, sem desconto.
  - **NOTA** (roxo): reler a nota fiscal durante a conferência e o
    lançamento.
  - Nos painéis (nota e sistema) também há **CONFIRMAR** e **CANCELAR**
    grandes: confirmar a conferência da nota, lançar cada item e
    confirmar a verificação.
- **MENU** (canto superior esquerdo): pausa, volume, reiniciar a missão
  ou voltar ao menu.
- A **seta amarela flutuante** aponta o objetivo atual; o topo da tela
  mostra a etapa, a dica e os pontos.

Modos no menu: **JOGAR** (missão completa: 5 caixas certas + 2
divergências) e **APRESENTAÇÃO** (missão curta: 3 + 1, para sala de
aula). Os dois passam pelo tutorial curto de controles (dá para pular).
Dublagem e efeitos em pt-BR reaproveitados da versão Quest.

## Instalação

1. Baixe o `ItaplayseMinigameLogistica-Android.apk` (link temporário
   enviado junto, ou o arquivo nesta pasta).
2. Toque no APK baixado e permita "instalar apps de fontes
   desconhecidas" para o navegador/gerenciador de arquivos, se o
   Android pedir.
3. Abra **Itaplayse Minigame Logistica**, vire o celular deitado e jogue.

Pacote: `br.com.itaplayse.minigamelogistica.android` (não conflita com a
versão Quest nem com a celular antiga). Android 5.0+ (minSdk 21),
arquiteturas arm64-v8a e armeabi-v7a, tela travada em paisagem,
assinatura debug (instalação direta, sem Play Store).

## Limitações honestas

- **Não foi testado em celular real.** Foi testado na VM: importação do
  projeto, renderização de menu/tutorial/doca/nota/terminal/final em
  1280×720 e um teste de lógica que joga a missão inteira por código
  (falar → nota → autorizar → errar caixa → cancelar → separar →
  lançar → guardar → resumo). Sensibilidade do joystick/arrastar e
  desempenho podem pedir ajuste depois do primeiro teste no aparelho.
- Assinatura debug: serve para instalar direto; para publicar na Play
  Store precisaria de chave própria e AAB.
- Sem modo projeção/QR (isso é da versão Quest) e sem salvar recorde
  entre sessões.

## Estrutura e rebuild

- `jogo/` — projeto Godot 4.3 (cena única, `scripts/main.gd`), assets e
  dublagem reaproveitados de `../jogo/` (Quest v2) e a logo de
  `../design/logo-itaplayse.png`. Não altera o projeto Quest nem o
  `celular/` antigo.
- `bash build-android.sh` — importa, exporta o APK debug assinado e
  verifica a assinatura (usa as ferramentas de
  `../../quest-logistica-tools`, as mesmas da versão Quest).
- Teste na VM: `godot --path jogo -- --teste-logica` (missão inteira por
  código) e `-- --shot=menu|tutorial|doca|pegando|nota|terminal|final
  --saida=/tmp/x.png` (captura de tela).

## Correção v2.1 (28/12/2026) — menu estilo Minecraft + toque

Retorno do teste real do David: ele ficou preso no menu e os botões não
respondiam ao toque. Causa: `emulate_mouse_from_touch=false` no projeto —
botão do Godot responde a evento de mouse, então no celular o toque não
clicava (na VM, com mouse, funcionava). Correções:

- `emulate_mouse_from_touch=true`; o caminho de toque do joystick/câmera
  ignora o mouse emulado (device -2) para não dobrar o movimento.
- Menu novo estilo Minecraft: logo grande transparente sobre a doca 3D
  animada (câmera passeando, caminhão na doca, técnico se mexendo),
  splash amarelo pulsando e botões semitransparentes JOGAR /
  APRESENTAÇÃO / COMO JOGAR / OPÇÕES / SOBRE — sem bloco/cápsula.
  Painéis (tutorial, nota, terminal etc.) também translúcidos, e o HUD
  de jogo some com painel aberto.
- Teste de regressão `-- --teste-toque`: toque simulado de verdade
  (InputEventScreenTouch) em JOGAR abre o tutorial e em PULAR entra na
  missão. Captura do menu em `menu-novo.png`.


## Evolução v2.2 (29/12/2026) — retorno do teste no realme C71

O David testou no celular, achou intuitivo e atraente, e apontou os
problemas abaixo. Correções desta versão:

- **Entregador dando espaço**: depois de entregar a nota e falar, ele sai
  da frente andando para o lado; guia o caminhão com gestos do canto da
  doca, acompanha a descarga do lado do baú (não mais parado na frente
  das caixas), aponta/observa durante a conferência e comemora no fim.
- **Colisão e limites**: paredes invisíveis na área jogável e sólidos em
  mesa, palete, terminal, prateleira, poste, paletes, caixas decorativas,
  técnico, caminhão, cerca/portaria, cones, caixas da missão e
  entregador — não atravessa boneco/objeto nem passa por cima de caixa.
  Movimento com subpassos para não tunelar correndo. (Refletido também na
  versão Quest: entregador de lado + colisões simples no movimento.)
- **Visual com mais detalhe, 100% original**: nenhum asset baixado —
  ícones de botão e texturas (asfalto, tijolo, metal, grama) gerados
  proceduralmente em pixel-art nesta máquina, sem licença de terceiro.
  Cenário ganhou faixa de travessia, meio-fio listrado, janelas,
  luminárias, porta da doca, placas de segurança, barris, paleteira,
  árvores, nuvens, prateleiras abastecidas, detalhes de cabine do
  caminhão, fita/código de barras/“FRÁGIL” nas caixas e sombras de
  contato falsas (baratas, sem shadow map).
- **Botões vivos**: ícones desenhados (mão, soltar, check, X, nota,
  engrenagem), borda/sombra e feedback de toque (afunda ao apertar).
- **Analógico de verdade**: base com anel e setinhas, manche com miolo
  que arrasta com o dedo e volta suave ao centro, zona morta e
  velocidade proporcional à intensidade.
- **Personalizar controles (estilo PUBG)**: em OPÇÕES ou na pausa,
  arraste analógico/botões para onde o dedo alcança, ajuste tamanho e
  opacidade, SALVAR (fica guardado no aparelho) ou PADRÃO para restaurar.
- **Desempenho/qualidade**: opção QUALIDADE (AUTOMÁTICA/LEVE/MÉDIA/ALTA)
  em OPÇÕES/pausa. Automática ajusta a resolução 3D pelo FPS em degraus
  pequenos (sem piscar); sombras reais só na ALTA; materiais
  compartilhados e marcações de piso elevadas contra flicker/z-fighting.

Testes na VM (Xvfb 1280×720): `-- --teste-toque` (menu→tutorial→missão),
`-- --teste-logica` (missão inteira) e `-- --teste-colisao` (limites,
sólidos, analógico, arrastar/salvar/restaurar controles) — todos OK.
Capturas: `hud-novo.png` e `personalizacao-controles.png`.
Limitação: o teste final de sensação/desempenho é no realme C71 do David;
ele ainda vai mandar gravação para análise fina.

- Análise da gravação do David (40 s, 1280×576): menu novo funcionava
  (OPÇÕES/COMO JOGAR/SOBRE abriam), mas o técnico ficava gigante à
  direita, placas 3D sobrepunham/piscavam e o painel SOBRE cortava em
  tela baixa. Correções: técnico afastado/escala menor e câmera do menu
  contida; LOD de rótulos 3D (pequenos somem de longe e no menu),
  placas afastadas da superfície (anti z-fighting), splash sem sombra/
  duplicação; menu e painéis responsivos para 1280×576 (Sobre largo e
  baixo, tutorial/opções compactos). Capturas conferidas nessa resolução.
- Segunda gravação (gameplay completa, 2080 pontos): colisão/entregador
  já corrigidos acima; extras desta rodada: seta amarela menor, escala
  por distância e some de perto; caixa na mão menor (0,72), de lado e
  mais baixa, sem rótulo gigante; rótulos de caixa/prateleira/terminal
  menores e sem billboard, placas somem coladas na câmera; histerese
  no botão contextual (sem "INPEGARIR"); mensagens do poste por etapa.

## Versão 3.1 (30/12/2026) — Fase 1 do upgrade visual

Espelho da Fase 1 do Quest (ver `../README.md` e
`../analise-road-to-vostok/RELATORIO.md`): grade dessaturado ACES
(saturação 0,82), texturas originais com sujeira assada (parede, piso,
fachada, asfalto, papelão, palete) com mipmaps + filtro linear, sombras
de contato em gradiente + AO em rodapés/racks, fog leve, poeira na doca
(média/alta), halo fake nas luminárias, MSAA 2× na média/alta (leve sem
MSAA para o realme C71). Rótulo "Android v3.1", versionCode 2 — instala
por cima. Capturas antes/depois em `../capturas-fase1/`. Testes lógicos
5/5 OK; desempenho final a confirmar no C71.

## Versão 3.2 (30/12/2026) — HUD estilo shooter mobile + minimapa (só Android)

Pedido do David: analógico quase como Free Fire/PUBG, botões só com
símbolo (sem legenda escrita) e minimapa no canto. **Só no Android** —
o Quest continua sem minimapa e sem essas mudanças. Nenhum asset/arte
desses jogos foi copiado: ícones originais desenhados localmente
(`ferramentas/gerar_icones_hud.py`, PIL) em `jogo/texturas/icone_*.png`.

### Analógico (esquerda)
Base circular translúcida de 240 px com anel de limite e chevrons que
acendem na direção empurrada; manche com anéis de pegada segue o dedo
com limite, zona morta de 14%, intensidade analógica com curva suave e
retorno elástico ao centro ao soltar. **Empurrar até o fim corre**
(boost de +38% a partir de 85% de intensidade, manche esquenta p/
amarelo e o FOV abre um pouquinho). Arrastar o lado direito continua
olhando ao redor, sem conflitar com botões/minimapa.

### Botões do HUD — só ícone, sem legenda (circulares, alvos grandes)
| Botão | Ícone | Função |
|---|---|---|
| Principal (156 px, verde) | mãozinha / caixa c/ seta p/ cima / caixa c/ seta p/ baixo / estilete / rolo de fita | interagir / pegar / soltar / abrir caixa / lacrar avariada (contextual) |
| Check azul (118 px) | ✔ ou prateleira c/ ✔ | entregar na mesa/divergências ou guardar no vão (só na zona certa) |
| Seta vermelha (118 px) | ↩ retorno | devolver a caixa ao lugar, sem desconto (só segurando) |
| Nota roxa (100 px) | nota fiscal c/ carimbo | reler a nota na conferência/lançamento |
| Pochete verde (108 px, esquerda) | bolsinha c/ zíper (+ checkzinho se há item na mão) | inventário/pochete |
| Pausa (76 px, canto sup. direito) | ❚❚ | pausa verdadeira / menu |

Feedback: botão principal e check **pulsam** quando a ação está
disponível, ficam **esmaecidos** sem alvo, afundam ao apertar e a borda
acende. Painéis (menu, nota, terminal, pochete, pausa) continuam com
texto — a regra "sem legenda" é só do HUD de jogo. As dicas do topo e o
tutorial foram reescritos falando dos ícones ("aperte a mãozinha",
"check azul"...).

### Minimapa (canto superior esquerdo)
Desenho 2D leve (`jogo/scripts/minimapa.gd`, sem câmera extra, redraw
a ~10 Hz — barato p/ o realme C71): setores do galpão coloridos
(portaria/rua, recebimento/doca c/ faixa amarela, conferência,
divergências, despacho, escritório, armazenagem, separação), sólidos
apagados (racks/mesa), **seta branca = você** com cone de visão e
**losango amarelo pulsante = objetivo atual** (o mesmo da seta 3D).
**Toque no minimapa amplia** (nomes completos dos setores + legenda);
toque de novo fecha. Com o mapa aberto o andar/olhar congela.

### Personalização e migração
Analógico, todos os botões **e o minimapa** entram na personalização
estilo PUBG (arrastar, tamanho, opacidade, SALVAR/PADRÃO) e no
espelhamento de mão esquerda. Quem já tinha layout salvo: posições são
preservadas, só a pausa muda p/ o canto direito (o canto esquerdo virou
do minimapa) — migração `layout_versao=2` na config. Posições são
limitadas à tela p/ nada vazar com os botões novos.

### Validação
Backup completo da v3.1 em `../backup-android-v3.1-2026-12-30/`
(824 arquivos + `SHA256SUMS.txt`). Import headless sem SCRIPT ERROR;
testes na VM (Xvfb 1280×720): `-- --teste-hud` (novo: sem texto nos
botões, ícones, contextual, minimapa amplia/fecha, correr no fim do
analógico, arrastar/salvar/restaurar minimapa, espelhamento),
`--teste-logica`, `--teste-colisao`, `--teste-pausa`, `--teste-ondas`
e `--teste-toque` — **todos OK**. Capturas reais em
`../capturas-android-hud/` (hud, hud-interagir, mapa ampliado, menu,
pochete, pausa, personalização e hud em 1280×576), conferidas
visualmente: sem legenda nos botões, ícones legíveis, nada cortado.
APK `ItaplayseMinigameLogistica-Android.apk`: v3.2, versionCode 3,
mesmo pacote e mesma chave debug da v3.1 (instala por cima),
99.074.420 bytes, SHA-256
`62115d9a7c06e20db7a6d5aadb6559b4b5ace2824daa595128beae5fd4e8caab`,
assinatura verificada com apksigner.

Limites honestos: sensação do analógico/correr, leitura dos ícones no
sol e desempenho do minimapa só o teste real no realme C71 confirma.
