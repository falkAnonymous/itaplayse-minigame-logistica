# Jogo de Logística VR — Fluxo da Missão (MVP)

**Plataforma:** Meta Quest 3 · **Engine:** Godot 4.3 · **Idioma:** português brasileiro
**Versão do documento:** MVP 0.1 — 28/12/2026
**Missão:** “Recebimento no Mercado — Turno da Manhã”
**Duração-alvo:** 10 a 15 minutos na primeira jogada; 7 a 10 minutos rejogando.

> Regra de ouro da missão (é o que o jogo ensina): **nunca assinar a nota sem conferir a mercadoria.** O jogador confere primeiro, separa o que está errado, lança no sistema só o que foi aceito e registra as ressalvas.

---

## 1. Resumo da missão

Um caminhão da distribuidora chega na doca do mercado. O jogador é o conferente/estoquista do turno. Ele precisa:

1. Falar com o entregador e pegar a nota fiscal (NF).
2. Conferir a NF (o que *deveria* ter vindo).
3. Conferir a mercadoria caixa por caixa (o que *realmente* veio).
4. Encontrar e resolver **4 divergências plantadas**.
5. Lançar no sistema as quantidades **aceitas** (não as da NF) e registrar as ressalvas.
6. Guardar as caixas boas no estoque e reabastecer a gôndola.
7. Liberar o entregador e ver a tela final com a pontuação.

**Não existe “game over” no MVP.** Erros tiram pontos e geram aviso, mas o jogador sempre consegue corrigir e terminar a missão. Isso é proposital: o jogo é de treino/aprendizado, não de punição.

## 2. Cenário e áreas marcadas

Um único ambiente fechado, dividido em áreas com placa grande e cor própria (para funcionar sentado ou em pé, sem precisar andar longe):

| Área | Cor da marcação no chão | Para que serve |
|---|---|---|
| Doca / caminhão | Cinza | Onde o caminhão para e as caixas são descarregadas |
| Mesa de conferência | Azul | NF, prancheta e terminal do sistema |
| Área de divergência | Vermelha | Caixas com problema ficam aqui, separadas das boas |
| Estoque (prateleira industrial) | Verde | Guardar caixas aceitas, cada produto no seu endereço |
| Gôndola do mercado | Amarela | Reabastecer leite e óleo direto na prateleira de venda |

Cada produto tem **cor + nome + desenho** na caixa (não só cor — importante para quem tem daltonismo e para ler de longe). Ex.: caixa de leite é branca/azul com desenho de caixinha de leite e o texto “LEITE INTEGRAL 1 L”.

## 3. Controles (resumo para o fluxo)

| Ação | Controle |
|---|---|
| Andar | Analógico esquerdo (movimento suave) |
| Virar | Analógico direito para os lados (giro em passos de 30°, mais confortável) |
| Teleportar | Segurar o analógico esquerdo para frente / botão de teleporte, mirar o arco no chão e soltar |
| Apontar e clicar (menus, NF, sistema, falar) | Laser da mão + gatilho (trigger) |
| Pegar / soltar caixa | Apertar e segurar o grip (botão lateral) perto da caixa; soltar o grip para largar |
| Abrir/fechar a NF | Botão B (mão direita) ou clicar no ícone da prancheta |
| Pedir dica | Botão Y (mão esquerda) — ver seção 9 |

**Sentado ou em pé:** na tela inicial o jogador escolhe “Jogar sentado” ou “Jogar em pé”. O jogo ajusta a altura dos olhos e o alcance das caixas. Nenhuma caixa fica no chão nem acima da cabeça: tudo entre a altura da cintura e do ombro, para dar para jogar sentado sem levantar da cadeira.

---

## 4. Fluxo completo, etapa por etapa

Para cada etapa: **objetivo na tela** é o texto **exato** que aparece no HUD (canto superior da visão, em português). A etapa só avança quando o gatilho de conclusão acontece. O marcador visual (seta/luz pulsante) sempre aponta para o próximo alvo.

### Etapa 0 — Tela inicial e calibração
- **Objetivo na tela:** `Bem-vindo ao Recebimento! Escolha como vai jogar: sentado ou em pé.`
- O jogador escolhe sentado/em pé, testa andar, teleportar e pegar uma caixa de treino vazia.
- **Conclui quando:** clica em “Começar o turno”.
- **Texto do botão:** `Começar o turno`

### Etapa 1 — O caminhão chega
- **Objetivo na tela:** `O caminhão chegou na doca. Vá até o entregador.`
- Som de caminhão estacionando, porta da doca abre, entregador desce e acena. Marcador sobre a cabeça dele.
- **Conclui quando:** o jogador chega a até 2 m do entregador (andando ou teleportando).

### Etapa 2 — Falar com o entregador
- **Objetivo na tela:** `Aponte para o entregador e aperte o gatilho para falar com ele.`
- **Fala do entregador (legenda + voz):** “Bom dia! Trouxe a entrega do mercado. Aqui está a nota fiscal. Pode conferir com calma, eu espero.”
- **Opções de resposta do jogador:** `Bom dia! Vou conferir tudo antes de assinar.` / `Pode descarregar, por favor.`
- Qualquer opção avança (a primeira é a “correta” no espírito do jogo, mas não há punição). O entregador entrega a NF e descarrega as caixas na doca.
- **Conclui quando:** o jogador pega a NF.

### Etapa 3 — Conferir a nota fiscal
- **Objetivo na tela:** `Confira a nota fiscal. Aperte B para abrir e fechar a nota.`
- A NF abre como uma prancheta grande na frente do jogador (tabela da seção 5). Um botão “Entendi, vou conferir a mercadoria” fica no rodapé.
- **Conclui quando:** o jogador clica em `Entendi, vou conferir a mercadoria`.
- A NF pode ser reaberta a qualquer momento com o botão B — o jogo **não** obriga a decorar.

### Etapa 4 — Conferir a mercadoria caixa por caixa
- **Objetivo na tela:** `Confira as caixas na doca: conte cada produto e compare com a nota.`
- São **14 caixas físicas** na doca. Ao apontar o laser para uma caixa, aparece a etiqueta: nome do produto e “Caixa conferida ✓” depois de conferida.
- Conferir = apontar e apertar o gatilho na caixa (ou pegá-la). Cada produto tem um contador no HUD, ex.: `Leite: 3 de 3 conferidas`.
- **Conclui quando:** todas as caixas foram conferidas **ou** o jogador clica em `Terminei de conferir` na prancheta (se clicar antes da hora, o jogo avisa: “Ainda há caixas sem conferir. Quer continuar mesmo assim?”).

### Etapa 5 — Resolver as divergências
- **Objetivo na tela:** `Achou algo errado? Leve a caixa com problema para a ÁREA DE DIVERGÊNCIA (vermelha).`
- As 4 divergências plantadas estão na seção 6. Ao colocar uma caixa na área vermelha, abre um menu com o motivo:
  - `Veio a mais`
  - `Produto trocado`
  - `Caixa avariada`
  - `Veio a menos` (usado no sistema, para o produto que faltou — não há caixa física)
- **Conclui quando:** as 3 caixas com problema estão na área vermelha com o motivo certo **e** a falta foi registrada, ou o jogador clica em `Não achei mais divergências` (o jogo pergunta: “Tem certeza? Divergência não registrada tira pontos.”).

### Etapa 6 — Lançamento no sistema
- **Objetivo na tela:** `Vá ao terminal e lance no sistema só as quantidades ACEITAS.`
- No terminal (mesa de conferência), uma tela simples por produto: nome, “Na nota: X”, botões `−` e `+` para “Aceito: Y”.
- Depois, a tela de ressalvas: marcar o que aconteceu (a mais / trocado / avariado / a menos) — o jogo já sugere o que foi separado na área vermelha, mas o jogador confirma.
- Botão final: `Confirmar lançamento e assinar com ressalva`.
- Se tentar assinar **sem** ressalva tendo divergência: aviso `Atenção: há divergência sem ressalva. Assinar assim tira pontos. Confirmar mesmo assim?`
- **Conclui quando:** o lançamento é confirmado.

### Etapa 7 — Guardar no estoque
- **Objetivo na tela:** `Guarde as caixas aceitas no ESTOQUE (área verde), cada uma no seu endereço.`
- São **8 caixas** para o estoque (lista na seção 7). Cada endereço da prateleira tem placa com nome e desenho do produto; ao aproximar a caixa certa, o endereço acende verde.
- Caixa no endereço errado: ela não “gruda”, volta para a mão/mesa e aparece `Esse endereço é de outro produto. Confira a placa.`
- **Conclui quando:** as 8 caixas estão nos endereços certos.

### Etapa 8 — Reabastecer a gôndola
- **Objetivo na tela:** `Reabasteça a GÔNDOLA (área amarela): 2 caixas de leite e 1 de óleo.`
- São **3 caixas** direto para a prateleira de venda, nos espaços marcados “LEITE” e “ÓLEO DE SOJA”.
- **Conclui quando:** as 3 caixas estão na gôndola.

### Etapa 9 — Liberar o entregador
- **Objetivo na tela:** `Tudo conferido e guardado! Fale com o entregador para liberar a entrega.`
- **Fala do entregador:** “Conferiu tudo? Então assina aqui, por favor. Obrigado e bom turno!”
- O jogador clica em `Assinar e liberar o entregador`. As caixas da área de divergência são “devolvidas” (o entregador leva de volta no caminhão, que vai embora).
- **Conclui quando:** o caminhão sai da doca.

### Etapa 10 — Tela final
- **Objetivo na tela:** *(sem HUD — abre a tela final da seção 10)*
- Mostra pontuação, tempo, acertos, erros e classificação, com os botões `Jogar de novo` e `Voltar ao início`.

---

## 5. Nota fiscal de exemplo (conteúdo exato)

Dados fictícios, só para o jogo:

```
MERCADO BOM PREÇO — Recebimento de mercadorias
Distribuidora: Vale Alimentos (fictícia)
Nota fiscal nº 000.123 — Entrega do turno da manhã

Produto                              Caixas na nota   Unidades por caixa
Arroz branco tipo 1 — 5 kg                  2                  6 pacotes
Feijão carioca — 1 kg                       2                 10 pacotes
Leite integral UHT — 1 L                    3                 12 unidades
Óleo de soja — 900 ml                       2                 12 unidades
Café torrado e moído — 500 g                2                 10 pacotes
Açúcar cristal — 1 kg                       2                 10 pacotes
Macarrão espaguete — 500 g                  1                 20 pacotes
---------------------------------------------------------------
TOTAL DE VOLUMES NA NOTA: 14 caixas
```

## 6. Divergências plantadas (as 4 do MVP)

| # | Tipo | Na nota | O que realmente veio | Como o jogador percebe | Como resolve |
|---|---|---|---|---|---|
| 1 | **Caixa a mais** | Leite: 3 caixas | **4 caixas** de leite | Contador passa da nota: “Leite: 4 conferidas — na nota são 3!” | Levar 1 caixa de leite para a área vermelha, motivo `Veio a mais`. Aceita só 3. |
| 2 | **Produto trocado** | Café: 2 caixas | 1 de café + **1 de achocolatado 400 g** (produto que nem está na nota) | Etiqueta/desenho da caixa é de achocolatado; ao conferir: “Achocolatado não está na nota!” | Levar a caixa de achocolatado para a área vermelha, motivo `Produto trocado`. Aceita só 1 de café. |
| 3 | **Caixa avariada** | Óleo de soja: 2 caixas | 2 caixas, mas **1 amassada e vazando** (mancha de óleo, garrafa torta) | Visual da caixa amassada + aviso ao conferir: “Caixa avariada, vazando óleo.” | Levar a caixa avariada para a área vermelha, motivo `Caixa avariada`. Aceita só 1 de óleo. Não guardar produto avariado. |
| 4 | **Veio a menos (falta)** | Açúcar: 2 caixas | **1 caixa** só | Contador fecha abaixo da nota: “Açúcar: 1 de 2 — faltou 1 caixa.” | Não há caixa para separar. Registrar no sistema: aceito = 1 e ressalva `Veio a menos`. |

**Resumo dos números (para conferir a lógica):**
- Na nota: **14 caixas** · Chegaram fisicamente: **14 caixas** (3 leite +1 extra, café trocado e açúcar faltando se compensam na contagem total — por isso conferir só o total **não** basta; tem que conferir produto por produto. Esse é o aprendizado central da missão.)
- Aceitas: **11 caixas** · Separadas na área vermelha: **3 caixas** · Falta registrada: **1 caixa de açúcar**.

### Quantidades aceitas corretas (gabarito do lançamento)

| Produto | Na nota | Chegou | **Aceito (lançar no sistema)** |
|---|---:|---:|---:|
| Arroz branco 5 kg | 2 | 2 | **2** |
| Feijão carioca 1 kg | 2 | 2 | **2** |
| Leite integral 1 L | 3 | 4 | **3** |
| Óleo de soja 900 ml | 2 | 2 (1 avariada) | **1** |
| Café 500 g | 2 | 1 (+1 achocolatado) | **1** |
| Açúcar cristal 1 kg | 2 | 1 | **1** |
| Macarrão espaguete 500 g | 1 | 1 | **1** |
| **Total** | **14** | **14** | **11** |

## 7. Destino das 11 caixas aceitas

**Estoque — área verde (8 caixas):** arroz ×2, feijão ×2, açúcar ×1, macarrão ×1, café ×1, leite ×1.
**Gôndola — área amarela (3 caixas):** leite ×2, óleo de soja ×1.

## 8. Pontuação

**Pontuação máxima: 1.500 pontos** (1.300 de acertos + até 200 de bônus de tempo).

### Acertos

| Ação | Pontos |
|---|---:|
| Falar com o entregador e pegar a NF | +50 |
| Conferir cada produto até fechar a contagem (7 produtos × 30) | +210 |
| Identificar cada divergência com o motivo certo (4 × 100) | +400 |
| Separar fisicamente cada caixa divergente na área vermelha (3 × 30) | +90 |
| Lançar a quantidade aceita certa de cada produto (7 × 40) | +280 |
| Assinar **com ressalva** registrando as divergências | +50 |
| Guardar/reabastecer cada caixa no lugar certo (11 × 20) | +220 |
| **Subtotal de acertos** | **1.300** |

### Bônus de tempo (tempo total da missão, da Etapa 1 à Etapa 9)

| Tempo | Bônus |
|---|---:|
| Até 8 minutos | +200 |
| Até 10 minutos | +150 |
| Até 12 minutos | +100 |
| Até 15 minutos | +50 |
| Mais de 15 minutos | 0 (sem punição, só sem bônus) |

### Erros (descontos)

| Erro | Desconto |
|---|---:|
| Aceitar/guardar caixa divergente como se fosse boa (cada uma) | −100 |
| Separar na área vermelha uma caixa boa (cada uma) | −50 |
| Motivo da divergência errado (ex.: marcar “veio a mais” na caixa avariada) | −30 |
| Lançar quantidade aceita errada e confirmar (por produto) | −40 |
| Assinar sem ressalva havendo divergência | −150 |
| Colocar caixa em endereço errado e confirmar/forçar (por caixa) | −20 |
| Derrubar/arremessar caixa no chão (por queda) | −10 |
| Pedir dica (a partir da 2ª dica; a 1ª é grátis) | −25 cada |

Erros corrigidos **antes** de confirmar (ex.: mudar o número no terminal antes de apertar “Confirmar”) **não** descontam. A pontuação nunca fica abaixo de 0.

### Classificação final

| Pontos | Classificação | Frase na tela final |
|---:|---|---|
| 1.400–1.500 | **S — Conferente fera** | “Conferência perfeita! Nem o entregador acreditou.” |
| 1.250–1.399 | **A — Muito bom** | “Ótimo recebimento! Quase nada escapou.” |
| 1.050–1.249 | **B — Bom** | “Bom trabalho! Só conferir com um pouco mais de calma.” |
| 800–1.049 | **C — Regular** | “Deu para o gasto, mas escapou divergência aí.” |
| Abaixo de 800 | **D — Treinar de novo** | “Bora treinar de novo? Nota se confere caixa por caixa!” |

## 9. Dicas e ajuda dentro do jogo

- Botão Y pede dica da etapa atual (texto curto no HUD, ex.: na Etapa 5, “Compare o contador de cada produto com a nota. Achocolatado estava na nota?”).
- Se o jogador ficar **60 segundos** sem progredir, o alvo da etapa pulsa com luz e uma seta aparece — sem desconto.
- A NF pode ser reaberta a qualquer hora (botão B). Contadores por produto ficam visíveis na prancheta.

## 10. Tela final (conteúdo exato)

```
RECEBIMENTO CONCLUÍDO!

Classificação: A — Muito bom
“Ótimo recebimento! Quase nada escapou.”

Pontuação total: 1.320 pontos
  Acertos:        1.240
  Bônus de tempo:   150
  Descontos:        −70

Tempo do turno: 9 min 42 s
Divergências encontradas: 4 de 4
  ✓ Leite veio a mais (1 caixa devolvida)
  ✓ Achocolatado no lugar do café (devolvido)
  ✓ Óleo avariado, vazando (devolvido)
  ✓ Açúcar veio a menos (falta registrada)
Lançamento no sistema: 7 de 7 produtos certos
Caixas guardadas: 11 de 11

[ Jogar de novo ]   [ Voltar ao início ]
```

- Divergência não encontrada aparece com ✗ e a explicação do que era, para o jogador aprender para a próxima.
- “Jogar de novo” reinicia a mesma missão do zero (mesmas divergências no MVP; variar é item de v2).

## 11. Fora do MVP (não entra nesta versão)

Múltiplas missões, divergências aleatórias, validade vencida, leitor de código de barras, paleteira/empilhadeira, inventário, separação de pedidos (picking) e ranking online ficam para a v2 — lista completa em `TESTES.md`.
