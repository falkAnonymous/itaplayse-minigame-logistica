# Itaplayse Minigame Logística — jogo VR para Meta Quest

> 🎮 Jogo VR de logística para Meta Quest — recebimento, conferência de
> nota fiscal e mercadoria, lançamento no sistema e armazenagem. Projeto
> do Senac Itaperuna (Técnico em Logística).

Projeto feito para o **Senac Itaperuna — Técnico em Logística**.
Ideia e liderança: **David Martins Santos, aluno Senac**. Projeto, design,
programação, áudio e produção: **Muse**.

Minijogo completo em português brasileiro: receber a entrega, falar com o
entregador, conferir a nota fiscal, conferir a mercadoria separando
divergências, lançar no sistema e reabastecer a prateleira.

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
- **Menu principal** na doca do mercado, com o técnico de logística
  pixelado animado ao fundo.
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

1. Fale com o entregador (gatilho nele).
2. Confira a nota fiscal na prancheta da mesa.
3. Confira as caixas: certa → mesa de conferência;
   errada/avariada → palete vermelho de divergências.
4. Faça o lançamento no terminal do sistema.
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

## Sobre este repositório

Este repositório guarda o código-fonte e a documentação do projeto
(scripts GDScript, cena, configuração do Godot e textos de design,
programação, áudio e fluxo). Arquivos binários — o APK instalável, os
áudios `.ogg`, o ícone `.png` e as bibliotecas do plugin OpenXR — não
estão versionados aqui; o APK pronto para instalar no Quest pode ser
distribuído separadamente (por exemplo, como Release do GitHub).
