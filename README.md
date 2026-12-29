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
