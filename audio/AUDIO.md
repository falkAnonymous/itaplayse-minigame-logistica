# Áudio — Jogo de Logística VR (Godot 4.3 / Meta Quest 3)

Todos os arquivos: **OGG Vorbis, mono, 22050 Hz**, leves para não pesar no build.
Total da pasta: ~296 KB de áudio (312 KB em disco).

## Ferramentas usadas

- **Dublagem:** `edge-tts` (instalado via pip na VM) — vozes neurais da Microsoft em
  português brasileiro: **pt-BR-AntonioNeural** (entregador, voz masculina) e
  **pt-BR-FranciscaNeural** (instruções/parabéns, voz feminina, para diferenciar do
  personagem), velocidade `-5%`. Convertido de MP3 para OGG mono 22050 Hz com ffmpeg,
  com corte do silêncio do início/fim (`silenceremove`).
- **Efeitos e música:** sintetizados em Python com `numpy` + `wave` (stdlib) e
  convertidos com ffmpeg (`libvorbis`, qualidade 4; música qualidade 3).
- Script de geração completo e reproduzível: `gerar_audio.py` nesta pasta
  (requer `pip install edge-tts numpy` e ffmpeg; o TTS precisa de internet).

### Sobre a qualidade da voz (honestidade)

As vozes neurais do edge-tts são de boa qualidade e bem naturais em pt-BR — não é
voz robótica tipo espeak. Porém, eu **não ouvi os arquivos**: a validação foi técnica
(duração plausível para cada frase, volume médio entre -21 e -18 dB, picos sem
clipping, pausas detectadas entre frases). Vale o David ouvir uma vez no headset.
Observação: a voz do entregador faz pausas de ~1 s entre frases (ex.:
`entregador_chegada.ogg` dura 6,8 s) — soa como fala pausada de instrução; se achar
lento, é só regenerar com `rate="+10%"` no script.

## Dublagem

| Arquivo | Duração | Tamanho | Fala | Onde entra no jogo |
|---|---|---|---|---|
| `entregador_chegada.ogg` | 6,84 s | 36.396 B | "Bom dia! Chegou a entrega do mercado. Confere a nota fiscal, por favor." | Início da fase: caminhão/entregador chega e entrega a nota fiscal |
| `entregador_divergencia.ogg` | 4,60 s | 27.340 B | "Achou alguma diferença? Separa na área de divergências." | Ao encontrar a primeira divergência na conferência (ou ao falar com o entregador de novo) |
| `instrucao_conferir.ogg` | 2,75 s | 21.238 B | "Confira as caixas e compare com a nota fiscal." | Tutorial/objetivo da etapa de conferência |
| `instrucao_lancar.ogg` | 2,36 s | 18.367 B | "Agora faça o lançamento no terminal." | Ao concluir a conferência, guiando para o terminal/sistema |
| `instrucao_guardar.ogg` | 3,24 s | 24.696 B | "Guarde as caixas no estoque e reabasteça a prateleira." | Etapa de guardar no estoque e reabastecer |
| `parabens.ogg` | 2,61 s | 19.141 B | "Muito bem! Recebimento concluído." | Tela/fim de fase, recebimento concluído (junto com `acerto.ogg`) |

## Efeitos sonoros (sintetizados)

| Arquivo | Duração | Tamanho | Som | Onde entra no jogo |
|---|---|---|---|---|
| `bip.ogg` | 0,14 s | 3.729 B | Bip agudo curto (1568 Hz) estilo leitor de código | Leitura de código de barras / bipar caixa |
| `acerto.ogg` | 0,70 s | 5.115 B | Arpejo ascendente dó-mi-sol-dó | Acerto: caixa conferida certa, lançamento correto |
| `erro.ogg` | 0,45 s | 6.230 B | Buzz grave descendente (220→140 Hz) | Erro: divergência não separada, lançamento errado |
| `clique.ogg` | 0,06 s | 4.138 B | Clique curtíssimo | Botões de UI / terminal / menus |
| `caixa.ogg` | 0,40 s | 5.527 B | Baque grave + ruído filtrado (papelão) | Caixa colocada no chão, na prateleira ou na área de divergências |

## Música

| Arquivo | Duração | Tamanho | Descrição | Onde entra no jogo |
|---|---|---|---|---|
| `musica_loop.ogg` | 30,0 s | 119.490 B | Loop sintetizado discreto: progressão Dó–Lá menor–Fá–Sol a 96 bpm (12 compassos), baixo triangular + pad suave + arpejo leve, pico em -9 dB (volume baixo de propósito) | Fundo durante o jogo inteiro, em loop |

## Dicas de uso no Godot 4.3

- **Música em loop:** selecionar `musica_loop.ogg` no FileSystem → aba Import →
  **Loop Mode: Forward** → Reimport. Tocar num `AudioStreamPlayer` comum (não 3D),
  `volume_db` em torno de -6 a -12 para ficar atrás das falas.
- **Voz do entregador:** `AudioStreamPlayer3D` posicionado no entregador/caminhão,
  para a voz vir da direção dele. Instruções e parabéns: `AudioStreamPlayer` comum
  (voz de tutorial, sem posição).
- **Efeitos:** `bip.ogg`, `clique.ogg`, `acerto.ogg`, `erro.ogg` em
  `AudioStreamPlayer` comum (ou pool de players para bips repetidos rápidos);
  `caixa.ogg` pode ser `AudioStreamPlayer3D` no ponto onde a caixa foi colocada.
- Como é tudo mono 22050 Hz, o Godot importa rápido e o APK não incha
  (pasta inteira < 0,3 MB).
