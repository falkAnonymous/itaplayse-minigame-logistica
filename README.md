# Itaplayse Minigame Logística — jogo VR para Meta Quest

> 🎮 Jogo VR de logística para Meta Quest — recebimento, conferência de
> nota fiscal e mercadoria, lançamento no sistema e armazenagem. Projeto
> do Senac Itaperuna (Técnico em Logística).

Projeto feito para o **Senac Itaperuna — Técnico em Logística**.
Ideia e liderança: **David Martins Santos, aluno Senac**. Produção:
**Muse e suas equipes/departamentos** (direção criativa, design visual,
modelagem do ambiente, programação, enredo, áudio e testes — ver
`design/EQUIPE_E_ASSETS.md`).

**Versão 2.0 (28/12/2026) — jogo 3D imersivo, arte 100% original** (nenhum
asset comprado ou copiado; ver `design/EQUIPE_E_ASSETS.md`). O entregador
chega andando e entrega a nota fiscal; você confere a nota, autoriza a
entrada na portaria, a cancela abre e o caminhão entra de ré na doca com
sinal sonoro; as caixas são descarregadas e você confere caixa por caixa
(certa na mesa, divergência/avaria no palete vermelho), lança item por
item no sistema, confirma a verificação e guarda cada caixa no vão certo
da prateleira. A v1 ficou guardada em `ItaplayseMinigameLogistica-v1.apk`.

O APK é compartilhável: pode enviar para outras pessoas com Quest e para o
professor repassar aos alunos. Não há dados pessoais dentro do jogo.

## Como instalar no Quest

Pré-requisito: modo desenvolvedor habilitado no headset.

1. Baixe o arquivo **`ItaplayseMinigameLogistica.apk`** pelo navegador do
   próprio Quest.
2. Instale com a ferramenta de instalação de APK que você já usa
   (sem cabo, sem computador, sem conta de loja).
3. Abra em **Biblioteca → Fontes desconhecidas → Itaplayse Minigame Logistica**.

## Telas e modos

- **Abertura** com créditos do projeto (Senac Itaperuna).
- **Menu principal interativo** na doca do mercado, com objetos do
  cenário e suas **mãozinhas de funcionário** (luvas) nos controles.
- **Iniciar jogo:** missão completa — 5 caixas certas e 2 divergências
  (sabão que não consta na nota e leite amassado/avariado).
- **Apresentação:** missão curta — 3 caixas certas e 1 divergência.
  Ideal para mostrar em sala.
- **Opções:** volume (baixo/médio/alto), gráficos (leve/médio/alto) e
  passthrough (o padrão é o modo imersivo; passthrough só se o aparelho
  liberar).
- **Sobre:** descrição e créditos.
- Antes da missão, um **mini tutorial** de 3 telas ensina os controles e
  o trabalho (dá para pular).

## Como jogar

- **Escolher/apertar botões e pegar caixas:** aponte com o controle e aperte
  (e segure) o **gatilho**. Solte o gatilho para largar a caixa.
- **Andar:** analógico **esquerdo**.
- **Teleporte:** aponte para o chão (círculo verde) e aperte o botão **A**.
- **Girar:** analógico **direito** para o lado (giro em passos, sem enjoo).
- **Sentado / em pé:** botão **B** (direito) ou **Y** (esquerdo).
- **Voltar ao centro:** botão **X** (esquerdo).
- **Voltar ao menu:** botão de menu do controle esquerdo.

## Fluxo da missão

1. O entregador chega andando e entrega a nota fiscal; confira a nota
   na prancheta da mesa.
2. Autorize a entrada na portaria: a cancela abre e o caminhão entra
   de ré na doca, com sinal sonoro.
3. As caixas são descarregadas; confira caixa por caixa: certa → mesa
   de conferência; errada/avariada (divergência) → palete vermelho.
4. Faça o lançamento item por item no terminal do sistema e confirme
   a verificação.
5. Guarde cada caixa no vão da prateleira com o nome do produto.

No fim aparece a pontuação, o resumo do que foi conferido e o botão
**Jogar de novo**. Errar a zona só desconta pontos e dá para corrigir —
nada trava a missão.

## O que testar primeiro

- Se o jogo abre em VR imersivo e os controles respondem.
- Andar no analógico, teleportar com o A e alternar sentado/em pé com o B.
- Completar o modo Apresentação inteiro uma vez antes de mostrar em sala.
- Se o passthrough não liberar no aparelho, o jogo continua imersivo.

## Estrutura do projeto

- `jogo/` — projeto Godot 4.3 (código em `jogo/scripts/main.gd`,
  plugin Godot OpenXR Vendors em `jogo/addons/`).
- `design/`, `programacao/`, `audio/`, `projeto/` — entregas de cada
  frente da equipe.
- `build.sh` — script de build reproduzível (ver nota abaixo).

## Nota técnica do build

O build Gradle padrão do Godot não conseguiu baixar dependências nesta VM
(o Java não atravessa o proxy do ambiente). O APK foi montado por rota
alternativa verificada: export Android do Godot + incorporação manual do
plugin Meta (bibliotecas OpenXR, manifesto VR, classes do plugin) +
alinhamento e assinatura com chave de debug. Pacote:
`br.com.itaplayse.minigamelogistica`, arm64-v8a, sem permissões Android.

## Modo projeção / espectador (sala de aula)

Para projetar o que o aluno vê no Quest no projetor da sala, sem login da
Meta e sem cabo:

1. Conecte o Quest e o computador do projetor **na mesma rede** — o Wi-Fi
   da escola ou, melhor ainda com internet ruim, o **hotspot do celular**
   (não gasta dados: é só rede local).
2. No jogo: botão **📺 Projetar na sala** no menu principal (ou em
   Opções) e **Ligar**. O jogo mostra um **QR code** e o endereço, algo
   como `http://192.168.0.15:8080`, com o aviso na tela de que só
   funciona na mesma rede.
3. Aponte a câmera do celular para o QR code ou abra o endereço no
   navegador do computador do projetor (dá para mandar o link pelo
   WhatsApp e só clicar). A página abre sem login e mostra a visão do
   jogador ao vivo (~4 quadros por segundo, resolução reduzida de
   propósito para não pesar no jogo).

Por que dentro do jogo e não um app separado? Um aplicativo separado
capturando a tela de outro app no Quest esbarra em permissão/restrição do
sistema e pesaria no desempenho. Integrado ao jogo, o botão Projetar gera
o link/QR na hora, sem internet e sem o sistema de transmissão da Meta.

Limites honestos: é uma projeção simples para a turma acompanhar, não é
vídeo fluido de 60 fps; depende de Quest e PC estarem na mesma rede local
(algumas redes de escola bloqueiam aparelho enxergar aparelho — nesse caso
o hotspot do celular resolve). O recurso só captura imagem quando há
espectador conectado, para proteger o desempenho do jogo.

## Créditos

Produção organizada como estúdio, com equipes por departamento (detalhes do
que cada uma fez na v2 em `design/EQUIPE_E_ASSETS.md`):

- **Ideia e liderança:** David Martins Santos, aluno do Senac Itaperuna
  (Técnico em Logística).
- **Referência / direção criativa:** consistência da identidade Itaplayse,
  orientando todas as equipes.
- **Design visual (PNGs/texturas/modelagem):** arte, texturas e logo 100%
  originais gerados pela equipe; mãos de funcionário com luva e menu
  interativo com objetos do cenário.
- **Modelagem do ambiente:** cena 3D da doca/estoque em escala real,
  montada pela equipe — nenhum modelo externo.
- **Programação:** missão imersiva completa (entregador, cancela, caminhão
  de ré, descarga, conferência caixa por caixa, lançamento item a item e
  estoque) em Godot/OpenXR.
- **Enredo/história:** o turno de recebimento de mercadoria, com
  divergências como no trabalho real, textos em pt-BR.
- **Trilha sonora/som/áudio:** dublagem e efeitos em pt-BR gerados pela
  equipe.
- **Equipe de teste:** testes na VM (capturas e fluxo simulado até a
  conferência) e o retorno do David jogando no Quest, com vídeo — a v2
  ainda aguarda esse teste no headset real.

Nenhum asset externo foi comprado ou baixado nesta v2.

## Sobre este repositório

Este repositório guarda o código-fonte e a documentação do projeto
(scripts GDScript, cena, configuração do Godot e textos de design,
programação, áudio e fluxo). Arquivos binários — o APK instalável, os
áudios `.ogg`, as imagens `.png` (ícone, logo e texturas) e as
bibliotecas do plugin OpenXR — não estão versionados aqui; o APK
pronto para instalar no Quest vai como **Release manual** do GitHub
(ou distribuído separadamente).


> Atualização 28/12/2026: menu/abertura do Quest com painéis translúcidos (alfa 0,42), logo transparente maior e botões semitransparentes — a doca animada aparece atrás, sem bloco opaco. APK Quest regerado e assinado.

> Atualização 29/12/2026 (v2.2 Quest): APK regerado com entregador dando
> espaço após a nota e na descarga, colisões simples no analógico/teleporte,
> menu translúcido na frente dos objetos interativos, fila de caixas fora
> da mesa e correção da direção do analógico. Assinado debug, versionCode 3.

> Atualização 29/12/2026 (v2.3 Quest, versionCode 4): após o primeiro teste
> real no Quest 3 do David (menu, gatilho, mãozinhas e Apresentação até a
> etapa 5/6 funcionando), limpeza da poluição visual: objetos interativos
> do menu e técnico somem durante a missão; placas menores, fixas em
> parede/estrutura com postes (sem billboard flutuando) e LOD por
> distância; HUD de etapa menor, mais longe e com quebra de linha; painéis
> de nota/terminal/final menores e um de cada vez; técnico afastado.
> APK assinado debug, instala por cima.

> Atualização 29/12/2026 (v2.4 Quest, versionCode 5): após a segunda
> gravação real (etapas 2→3→4 concluídas, ~3 min preso na etapa 2),
> mãos/braços bem menores (escala 0,52, antebraço curto, mais baixas);
> nota fiscal menor tipo prancheta com botão CONFERI A NOTA verde grande,
> pulsante e área de clique maior em todos os botões; guia visual da
> etapa (anel+seta amarelos pulsantes sobre o objeto a acionar:
> entregador, botão da nota, poste, caixa, terminal, vão da prateleira);
> diálogo do entregador menor, uma vez só e some em 6 s; aviso de
> passthrough só dentro de Opções, quando ele pede; placas menores
> (0,85×0,22) com LOD mais agressivo de perto (some a menos de 2,2 m,
> placa inteira). APK assinado debug, instala por cima.

> Atualização 29/12/2026 (v2.5 Quest, versionCode 6): a partir das FALAS
> do David nos dois vídeos de teste (transcrição em
> `transcricoes-teste-quest.md`): sem texto fixo no rosto (objetivo no
> quadro de etapas do galpão + HUD no pulso esquerdo); mão natural de
> luva escura com faixa refletiva, dedos de 3 falanges e orientação de
> pegada com o controle reto (render `maos-v25-preview.png`); entregador
> entrega a prancheta e a nota abre fixa nela; lançamento na tela do
> computador fixo; galpão grande com racks, empilhadeira e funcionário
> trabalhando; haste externa com placa RECEBIMENTO; portas do baú
> fechadas no início e caminhão sai da doca após descarregar; permissão
> RECORD_AUDIO declarada e manifesto limpo para a gravação do Quest
> funcionar (gráfico padrão leve). APK assinado debug, instala por cima.

## Versão 3.0 (29/12/2026) — mapa maior, 3D de verdade, inventário e partida procedural

- **Mapa expandido**: Quest com galpão x=±11, fundo z=10,5, altura 6 m (8 racks com corredores, separação, escritório de vidro, despacho, doca larga); Android x=±8,6, fundo z=7,6, altura 5,2 m. Placas de setor fixas no mundo (RECEBIMENTO, CONFERÊNCIA, ARMAZENAGEM, SEPARAÇÃO, DESPACHO, ESCRITÓRIO).
- **Modelos 3D Hyper3D** (30 itens gerados com créditos do David, otimizados de 482 MB para ~31 MB: decimados, texturas 512–1024 px, sem quantização KHR porque o Godot 4.3 não lê) por cima do molde pixelado: empilhadeira e transpalete animados, caminhões, entregador, funcionário, caixas, palete, esteira, terminal, mesa, cancela, cone, engradado, extintor, escada, filme stretch, impressora de etiquetas, grade de doca, carrinho de carga e itens de inventário. Originais em `assets-hyper3d/` (com `MANIFESTO.md`), otimizados em `modelos-otimizados/` e copiados para `jogo/modelos/` e `android/jogo/modelos/`.
- **Mãos do funcionário** em 3D (esquerda/direita separadas do par gerado) no Quest e no FPS Android, com punho/manga/HUD de pulso mantidos.
- **Iluminação**: sol quente entrando pela doca (sombra suave só no gráfico alto), 3 luzes quentes sem sombra (doca/conferência/estoque), luminárias emissivas, contraste/saturação leves. Qualidade leve/média/alta e automática respeitadas.
- **Menu principal panorâmico 3D**: vista de drone da fachada laranja Itaplayse, docas com caminhões alinhados entrando/saindo/dando ré; Jogar, Apresentação (curta), Opções, Sobre, Sair.
- **Tutorial**: ao clicar Jogar, painel futurístico pergunta se quer tutorial (NÃO amarelo / SIM branco); tutorial jogável guiado (andar, pochete, nota) ou direto pra partida.
- **Partida procedural ~25 min**: 5 ondas com caixas subindo de 5 em 5 até 25, entregadores com roupas sem repetir, diálogos variados, eventos aleatórios (divergência, avaria, falta, troca), semente nova a cada Jogar, tela de resultado no fim.
- **Inventário pochete diegético**: pochete lateral com zíper (Quest: mão perto/palma pra cima/botão; Android: botão POCHETE), 6 itens (estilete, caneta, prancheta, nota fiscal, leitor, fita) com bônus de uso, sem bloquear a missão.
- **Pausa e configurações**: botão de menu do controle esquerdo (Quest) / botão PAUSA (Android) pausa de verdade; sliders de áudio (geral/música/efeitos/vozes) salvos, mão dominante direita/esquerda/ambas, teleporte/analógico, vinheta de conforto, sentado/em pé, gráficos. Menu ancorado no mundo, não gruda na cabeça.
- **Sobre/créditos**: aviso de intenção educativa para o curso de Logística do Senac, não é para venda e a venda é proibida.
- APKs: Quest `ItaplayseMinigameLogistica.apk` (~73 MB) e Android `android/ItaplayseMinigameLogistica-Android.apk` (~87 MB), assinados e verificados. Capturas em `capturas-v3/`.

## Versão 3.1 (30/12/2026) — Fase 1 do upgrade visual (referência de técnica: Road to Vostok)

Análise completa em `analise-road-to-vostok/RELATORIO.md`. Nada copiado do
jogo de referência; texturas 100% originais procedurais nossas
(`texturas-fase1/`, script gerador com seed fixa). Backup da v3 em
`backup-v3-2026-12-30/` (projetos + APKs, rollback).

- **Grade dessaturado**: céu/ambient azul-acinzentados, tonemapping ACES
  com exposição manual, saturação 0,82 (era 1,12 no Quest), contraste
  1,04, cores da cena dessaturadas mantendo legibilidade da sinalização.
  Glow desligado explicitamente; nada de DOF/blur/fog volumétrica no Quest.
- **Texturas com sujeira/desgaste assados no albedo**: parede do galpão
  (rodapé sujo na base), piso de concreto com juntas/óleo/marcas, fachada,
  asfalto do pátio/rua, papelão sujo com etiqueta genérica, madeira de
  palete gasta. Mipmaps ligados + filtro linear (antes: nearest sem
  mipmaps, textura tremia ao longe). Caminhões GLB dessaturados
  (material duplicado por instância) — fim do branco estourado.
- **Sombras de contato falsas** (blob gradiente) sob empilhadeira,
  transpalete, entregador, caminhões, racks, mesas, paletes, caixas da
  fila e personagens; AO assado em rodapés e base dos racks.
- **Atmosfera barata**: fog leve de distância (density 0,004), poeira
  flutuando no feixe da doca (90 partículas, desligada no gráfico leve),
  halo fake aditivo nas luminárias.
- **Quest**: MSAA 2× também no leve (escala 0,85), foveated rendering
  nível alto + dinâmico no `project.godot`. **Android**: MSAA 2× na
  média/alta, poeira ligada média/alta.
- Versões internas: Quest versionCode 7 / "3.1", Android versionCode 2 /
  "3.1" — instalam por cima da v3 (mesma chave). APKs ~80 MB (Quest) e
  ~94 MB (Android), assinados e verificados com apksigner.
- Capturas antes/depois (Android, mesmos ângulos) em `capturas-fase1/`
  (menu, galpão, doca, pochete + comparativos).
- Validação: import headless dos dois projetos sem SCRIPT ERROR, 5 testes
  lógicos do Android OK. **Pendente teste real**: FPS/conforto no Quest 3
  (grade, fog, poeira, foveação, profiler) e desempenho no realme C71.

## Versão 3.2 (30/12/2026) — só Android: controles estilo Free Fire/PUBG e mini mapa

- **Analógico de andar** estilo Free Fire/PUBG: manche que segue o dedo
  e correr ao empurrar até o fim.
- **Botões só com ícone**, sem legenda escrita (interagir, pegar/soltar,
  abrir, lacrar, entregar/guardar, devolver, reler nota, pochete,
  pausa) — ícones originais gerados por
  `android/ferramentas/gerar_icones_hud.py`.
- **Mini mapa** com setores, posição/cone de visão e marcador de
  objetivo; expansível ao tocar e customizável. No VR/Quest não há mini
  mapa, de propósito.
- Posições salvas de controle mantidas; instala por cima da v3.1.
  **Pendente:** teste real no realme C71 do David.

## Colaboração (a partir de 01/01/2027)

Este repositório passou a ser o ponto de trabalho conjunto do David com
dois assistentes: **Muse (Falkanonymous)**, que construiu o jogo até a
v3.2, e o **Claude (Anthropic)**, que entra para revisar e corrigir
erros. Protocolo, estado atual, erros conhecidos e como compilar:
**`COLABORACAO.md`**. Resumo: trabalhar em branch, abrir PR em pt-BR
descrevendo a mudança, não apagar o trabalho do outro e o David aprova
antes de qualquer merge na `main`.

O código-fonte em texto está todo aqui (Quest em `jogo/`, Android em
`android/jogo/`). Os binários grandes (modelos `.glb`, texturas, áudios
e APKs) ficam fora do Git — lista completa em `ASSETS_BINARIOS.md`.
