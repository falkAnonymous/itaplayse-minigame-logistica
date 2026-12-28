# Design — Jogo de Logística VR (Meta Quest 3)

**Plataforma:** Meta Quest 3 · **Engine:** Godot 4.3 · **Estilo:** low-poly, cores chapadas (flat), sem texturas pesadas · **Meta:** 72 fps estáveis
**Idioma:** português brasileiro · **Locomoção:** analógico (suave, com vinheta de conforto) + teleporte (arco) · **Postura:** sentado ou em pé (ajuste de altura)

> Objetivo do design: o jogador entende o fluxo só de olhar — **caminhão → conferência → terminal → estoque/prateleira**, com um cantinho separado para **divergências**. Tudo perto, tudo legível, nada exige virar 180° toda hora.

---

## 1. Layout da cena (coordenadas em metros)

**Sistema de coordenadas**
- Origem `(0, 0, 0)` = centro da doca, no chão.
- `+X` = direita do jogador ao olhar para o caminhão · `−X` = esquerda
- `+Z` = em direção ao caminhão / rua (frente da doca) · `−Z` = fundo do mercado (estoque)
- `Y` = altura a partir do chão.
- Área jogável: retângulo de **14 m (X: −7 a +7) × 12 m (Z: −6 a +6)**, chão plano, sem degraus (teleporte e analógico sem tropeço).

**Mapa visto de cima** (norte = +Z, rua)

```
                         +Z  (RUA)
        ┌────────────────────────────────────────────┐
        │            [ CAMINHÃO ]                    │  Z = +5,0
        │         baú aberto p/ doca                 │
        │   [ENTREGADOR]                             │  X −1,8 · Z +3,6
        │ ────────── borda da doca ──────────        │  Z = +3,0
        │                                            │
        │  [MESA DE        [SPAWN DO JOGADOR]       │
        │   CONFERÊNCIA]        (0, 0, +1,2)         │
        │   X −2,2 · Z +1,2                          │
        │                                            │
        │  [ÁREA DE            [TERMINAL]            │
        │   DIVERGÊNCIAS]       X +2,2 · Z +0,4      │
        │   X −3,4 · Z −0,8                          │
        │                                            │
        │  [PRATELEIRAS — parede do fundo]           │  Z = −4,8
        │  [ESTOQUE — estantes laterais]             │  X ±5,5
        └────────────────────────────────────────────┘
                         −Z  (FUNDO)
```

**Posições recomendadas**

| Elemento | Posição (X, Y, Z) em m | Orientação | Observação |
|---|---|---|---|
| Spawn do jogador | (0, 0, +1,2) | Olhando para +Z (caminhão) | Vê caminhão, entregador e mesa sem virar |
| Caminhão (centro do baú) | (0, 0, +5,0) | Traseira voltada p/ −Z | Baú aberto na borda da doca; rodas/cabine simplificados |
| Borda da doca / rampa visual | (0, 0, +3,0) | — | Faixa amarela no chão; sem desnível real (conforto) |
| Entregador (NPC) | (−1,8, 0, +3,6) | Olhando p/ −Z (jogador) | Ao lado da traseira do caminhão; entrega a nota fiscal |
| Mesa de conferência | (−2,2, 0, +1,2) | Tampão a 0,90 m | Caixas descarregadas pousam aqui para contar/conferir |
| Terminal (lançamento no sistema) | (+2,2, 0, +0,4) | Tela voltada p/ −X (jogador) | Totem/balcão com monitor inclinado; fica à direita da mesa |
| Área de divergências | (−3,4, 0, −0,8) | — | Palete + gaiola/caixa vermelha no chão, longe do fluxo normal |
| Prateleiras (reabastecer) | (0, 0, −4,8), ao longo de X −3 a +3 | Frente p/ +Z | 3 módulos lado a lado na parede do fundo |
| Estoque (estantes) | (±5,5, 0, −2,0) | Frente p/ centro | Estantes laterais p/ guardar caixas fechadas |
| Placas suspensas | Y = 2,6 m sobre cada zona | Voltadas p/ centro da doca | Ver §5 |

**Fluxo do jogador (loop principal)**
1. Caminhão chega em +Z e para; entregador (−1,8; +3,6) chama e entrega a **nota fiscal**.
2. Caixas saem do baú e vão para a **mesa de conferência** (−2,2; +1,2): contar, abrir, comparar com a nota.
3. Divergência (faltou, sobrou, avariado, item trocado) → caixa vai para a **área de divergências** (−3,4; −0,8) e marca no terminal.
4. No **terminal** (+2,2; +0,4): lançar o que entrou de verdade (quantidades conferidas).
5. Guardar caixa fechada no **estoque** (±5,5; −2,0) ou reabastecer a **prateleira** (0; −4,8) com os itens.
6. Voltar ao centro — próximo caminhão / próxima nota.

Distâncias curtas de propósito: mesa ↔ terminal ≈ 4,5 m; mesa ↔ prateleira ≈ 6,5 m. Dá para fazer tudo com teleporte em 1–2 saltos ou andando poucos segundos.

---

## 2. Paleta de cores (legível em VR)

Regras: fundo escuro dessaturado, objetos de interação saturados, texto sempre claro sobre escuro (ou escuro sobre claro) com contraste alto. Evitar vermelho+verde como único sinal (daltonismo): divergência usa vermelho **+ ícone ⚠ + placa**.

| Uso | Cor | Hex |
|---|---|---|
| Chão da doca (concreto) | Cinza-azulado escuro | `#3A4149` |
| Faixa da doca / segurança | Amarelo sinalização | `#F2C230` |
| Paredes | Azul-petróleo dessaturado | `#2E4A5A` |
| Caminhão — cabine | Azul vivo | `#2470C8` |
| Caminhão — baú | Branco gelo | `#E8EDF2` |
| Caixa de papelão | Marrom claro | `#C89B6A` |
| Caixa — fita/rótulo | Marrom escuro | `#8A6238` |
| Mesa de conferência | Verde-azulado (teal) | `#1F9E8F` |
| Terminal / tela | Fundo `#10222E` · texto `#EAF6FF` · destaque `#35C4FF` | ver ao lado |
| Prateleira | Estrutura `#5B6B7A` · produtos coloridos variados | ver ao lado |
| Estoque (estante) | Laranja queimado | `#E07B2A` |
| Divergências | Vermelho alerta | `#D93A2B` |
| OK / confirmado | Verde | `#2FBF71` |
| Texto de placas | Branco | `#FFFFFF` sobre fundo da zona |
| Entregador — uniforme | Laranja + boné azul | `#F07F13` / `#2470C8` |

Cada zona tem **uma cor-assinatura** repetida no chão (faixa/retângulo pintado), na placa e no móvel principal: conferência = teal, terminal = azul-ciano, estoque = laranja, divergências = vermelho, prateleira = cinza + produtos coloridos. O jogador aprende o mapa pela cor.

---

## 3. Tamanhos recomendados (metros)

Pensado para pegar com as duas mãos, enxergar sem abaixar demais e não bater a cabeça virtual em nada.

| Item | Tamanho (L × A × P) | Notas |
|---|---|---|
| Caixa pequena (pegar com 1 mão) | 0,30 × 0,25 × 0,30 | Itens de prateleira (caixinha, lata grande) |
| Caixa média (padrão da conferência) | 0,45 × 0,35 × 0,45 | A mais comum; cabe 6–12 itens dentro |
| Caixa grande (2 mãos / empurrar) | 0,60 × 0,45 × 0,60 | Poucas por entrega; não bloquear a visão |
| Mesa de conferência | 1,80 × 0,90 (altura) × 0,90 | Tampão a 0,90 m = altura de bancada; borda arredondada |
| Terminal (totem) | 0,70 × 1,25 × 0,50 | Tela 0,60 × 0,40 inclinada ~20° p/ cima |
| Prateleira (módulo) | 1,20 × 1,80 × 0,45 | 4 níveis: 0,45 / 0,90 / 1,35 / 1,75 m — nada acima de 1,80 m |
| Estante de estoque | 1,80 × 2,00 × 0,60 | 3 níveis p/ caixa média/grande |
| Palete de divergências | 1,20 × 0,15 × 1,00 | No chão, com gaiola baixa (0,60 m) atrás |
| Caminhão (baú) | 2,40 × 2,60 × 4,50 | Piso do baú a ~1,10 m (visual); caixas “descem” p/ mesa |
| Porta / vão da doca | 3,00 × 3,00 | Enquadra o caminhão como um “palco” |
| Placa suspensa | 1,60 × 0,40 | Texto ≥ 0,18 m de altura de letra |

Itens dentro da caixa (para contar): 0,10–0,18 m (lata, pacote, garrafa simplificada). Menor que 0,08 m vira difícil de pegar e de contar em VR.

---

## 4. Sinalização em português

Placas suspensas a **2,6 m**, fundo na cor da zona, texto branco em caixa alta, fonte sem serifa grossa. Uma placa por zona + faixa colorida no chão com o mesmo nome pintado (ajuda quem joga sentado e olha mais para baixo).

| Placa | Onde | Cor de fundo | Texto de apoio (menor, opcional) |
|---|---|---|---|
| **RECEBIMENTO** | Sobre o vão da doca (0; 2,6; +3,0) | Azul `#2470C8` | “Caminhão e entregador” |
| **CONFERÊNCIA** | Sobre a mesa (−2,2; 2,6; +1,2) | Teal `#1F9E8F` | “Confira a nota fiscal” |
| **SISTEMA** (terminal) | Sobre o terminal (+2,2; 2,6; +0,4) | Azul-ciano escuro `#14506E` | “Lance o que entrou” |
| **DIVERGÊNCIAS** | Sobre o palete (−3,4; 2,6; −0,8) | Vermelho `#D93A2B` | “Faltou · sobrou · avariado” |
| **PRATELEIRA** | Parede do fundo (0; 2,6; −4,8) | Cinza-azulado `#5B6B7A` | “Reabastecer” |
| **ESTOQUE** | Sobre as estantes laterais (±5,5; 2,6; −2,0) | Laranja `#E07B2A` | “Guardar caixas fechadas” |

Extras úteis:
- **Nota fiscal** em prancheta na mão/mesa: título “NOTA FISCAL”, tabela item × quantidade, letra grande (≥ 0,03 m), alto contraste preto sobre branco.
- **Rótulos das caixas**: nome do produto + quantidade em texto grande na lateral (ex.: “ARROZ 5 kg × 6”), nunca só código de barras.
- **Setas no chão** (chevrons amarelos) ligando mesa → terminal → prateleira nas primeiras fases (tutorial), removíveis depois.
- Feedback de acerto/erro **nunca só por cor**: ✓ verde + som curto; ⚠ vermelho + texto (“Faltam 2 unidades”).

---

## 5. Conforto em VR (sentado ou em pé)

**Alturas de referência**
- Olhos em pé: ~1,60 m · sentado: ~1,20 m. O jogo deve ter **ajuste de altura** (botão “recentrar / altura”) que sobe/desce o mundo ~0,40 m, para a mesa de 0,90 m e o terminal servirem nos dois casos.
- Painéis e telas interativas: centro entre **1,10 m e 1,45 m** (compromisso sentado/em pé), inclinados levemente para cima; nunca exigir olhar para cima além de ~20° nem para baixo além de ~35° por muito tempo.
- Objetos de pegar frequentes: entre **0,70 m e 1,50 m**. Nada essencial no chão nem acima de 1,80 m.
- Texto: mínimo ~0,03 m de altura a 1 m de distância (rótulos), 0,05 m+ em painéis a 2 m. Linhas curtas, poucas palavras.

**Locomoção**
- **Teleporte** como padrão (arco + marcador no chão), analógico como opção.
- Analógico: velocidade máx. ~2,5 m/s, aceleração suave, **vinheta** (escurecer bordas) ao andar e ao girar.
- **Giro suave desligado por padrão**; usar giro por passos (snap turn 30°/45°).
- Chão sempre plano e visível; horizonte estável; nada de câmera balançando, queda ou rampa com desnível real.
- Área livre de obstáculos no centro (raio ~1,5 m em volta do spawn) para o jogador não “bater” em móvel virtual ao se mexer de verdade.

**Desempenho (72 fps no Quest 3)**
- Low-poly de verdade: caixas, cilindros de poucos lados, sem sombras dinâmicas pesadas (1 luz direcional + ambiente; sombras simples ou blob).
- Materiais chapados (unshaded/flat) com a paleta acima; poucas texturas, e pequenas (rótulos e nota fiscal).
- Reaproveitar malhas (caixas, itens, módulos de prateleira) e limitar itens soltos visíveis ao mesmo tempo (~30–40).
- Névoa/fundo simples fora da doca (céu chapado) — o foco é o interior.

---

## 6. Resumo do fluxo para o jogador

**Receber** (caminhão + entregador + nota) → **Conferir** (mesa) → **Separar divergência** (palete vermelho, se houver) → **Lançar no sistema** (terminal) → **Guardar ou reabastecer** (estoque/prateleira). Cinco verbos, cinco cores, cinco placas — é o jogo inteiro num relance.
