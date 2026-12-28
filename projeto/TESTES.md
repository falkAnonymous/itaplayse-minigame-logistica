# Jogo de Logística VR — Checklist de Testes no Quest e Critérios do MVP

**Plataforma:** Meta Quest 3 · **Engine:** Godot 4.3 · **Idioma do jogo:** português brasileiro
**Versão do documento:** MVP 0.1 — 28/12/2026
**Quem testa:** David, no próprio Quest 3.
**Documento irmão:** `FLUXO.md` (fluxo da missão, nota fiscal, divergências e pontuação).

> Como usar: marque cada item com ✅ (passou), ❌ (falhou) ou ⚠️ (passou com problema). Se algo falhar, anote no modelo de relato da seção 8: **o que você fez, o que esperava, o que aconteceu**. Print ou vídeo curto do Quest ajuda demais.

---

## 1. Antes de começar (preparação)

- [ ] Quest 3 com bateria acima de 50% (ou ligado no cabo/carregador).
- [ ] Controles com bateria e pareados; pulseiras de segurança nos pulsos.
- [ ] Área livre ao redor: pelo menos 2 m × 2 m sem mesa, parede ou gente no caminho (para testar em pé).
- [ ] Uma cadeira firme, sem rodinha e sem braço alto (para testar sentado).
- [ ] Guardian/limite de área configurado no Quest.
- [ ] Volume audível e brilho confortável.
- [ ] Anotar a versão do APK testada: `versão ______  data ______`

## 2. Instalação do APK

O David já tem o modo desenvolvedor habilitado e instala APK direto pelo navegador/ferramenta no próprio headset, sem cabo. O roteiro abaixo segue esse caminho (os nomes dos menus podem variar um pouco conforme a versão do sistema do Quest):

- [ ] Baixar o arquivo `.apk` do jogo no Quest (link/arquivo enviado pela equipe).
- [ ] Abrir o APK baixado e confirmar a instalação. Se o Quest pedir permissão para instalar de fonte desconhecida, permitir **só para essa instalação**.
- [ ] Instalação termina sem erro e sem pedir login, pagamento ou permissão estranha.
- [ ] Abrir a **Biblioteca** de aplicativos e ir em **Fontes desconhecidas** (Unknown Sources).
- [ ] O jogo aparece na lista com nome reconhecível (ex.: “Logística VR — Recebimento”).
- [ ] Abrir o jogo a partir das Fontes desconhecidas.
- [ ] O jogo abre em menos de ~30 segundos, sem tela preta travada e sem voltar sozinho para o menu do Quest.
- [ ] Fechar o jogo (botão Meta → fechar) e abrir de novo: abre normalmente na segunda vez também.

**Se não instalar/abrir:** anotar a mensagem de erro exata (foto da tela) e parar aqui — isso é bloqueador do MVP.

## 3. Primeira abertura, menu e calibração

- [ ] Tela inicial aparece em português, legível, sem texto cortado ou borrado demais.
- [ ] Dá para escolher **“Jogar sentado”** e **“Jogar em pé”** com o laser + gatilho.
- [ ] **Sentado:** altura dos olhos fica natural (nem flutuando, nem afundado); caixas e terminal alcançáveis sem levantar da cadeira.
- [ ] **Em pé:** altura dos olhos bate com a sua altura real; doca, prateleiras e gôndola em escala normal.
- [ ] Caixa de treino da calibração: dá para pegar, segurar e soltar.
- [ ] Botão **“Começar o turno”** inicia a missão.
- [ ] Objetivo da Etapa 1 aparece no HUD: `O caminhão chegou na doca. Vá até o entregador.`

## 4. Controles e locomoção

Testar **cada item sentado e em pé**:

- [ ] **Andar:** analógico esquerdo move suave, na direção que você está olhando, sem acelerar sozinho.
- [ ] **Virar:** analógico direito vira em passos (snap turn), sem girar a tela de forma contínua que enjoa.
- [ ] **Teleporte:** mirar o arco no chão e soltar teleporta para o ponto marcado; não teleporta para dentro de parede, prateleira ou caminhão.
- [ ] Teleporte funciona para chegar em todas as áreas: doca, mesa de conferência, área vermelha, estoque e gôndola.
- [ ] **Laser + gatilho:** aponta e clica em botões, entregador, caixas e terminal sem “tremer” ou clicar duas vezes.
- [ ] **Pegar caixa (grip):** apertar o grip perto da caixa pega; segurar mantém; soltar o grip larga a caixa onde você soltou.
- [ ] Dá para pegar caixa com a mão esquerda **e** com a direita.
- [ ] Caixa não atravessa o chão, a mesa nem a prateleira; não fica presa na mão.
- [ ] **Botão B:** abre e fecha a nota fiscal a qualquer momento.
- [ ] **Botão Y:** pede dica da etapa atual.
- [ ] Nenhum botão essencial exige tirar o headset ou olhar o controle físico.
- [ ] Jogar 10 minutos seguidos **sem enjoo forte** (enjoo leve ao andar é anotar como ⚠️; enjoo forte é ❌).

## 5. Missão completa (teste de ponta a ponta)

Jogar a missão inteira seguindo o `FLUXO.md`. Marcar etapa por etapa:

- [ ] **Etapa 1–2:** caminhão chega, entregador acena, dá para falar com ele e pegar a NF. Fala e legenda em português.
- [ ] **Etapa 3:** NF abre legível, com os 7 produtos e total de 14 caixas. Botão “Entendi, vou conferir a mercadoria” avança.
- [ ] **Etapa 4:** as 14 caixas estão na doca, cada uma com nome/desenho do produto. Conferir caixa marca “conferida” e o contador por produto atualiza (ex.: `Leite: 3 de 3`).
- [ ] **Divergência 1 (a mais):** a 4ª caixa de leite é percebida (contador passa da nota / aviso).
- [ ] **Divergência 2 (trocado):** a caixa de achocolatado é percebida como fora da nota.
- [ ] **Divergência 3 (avariada):** a caixa de óleo amassada/vazando é percebida visualmente e pelo aviso.
- [ ] **Divergência 4 (a menos):** falta de 1 caixa de açúcar é percebida no contador.
- [ ] **Etapa 5:** levar as 3 caixas com problema para a área vermelha e escolher o motivo certo em cada uma (`Veio a mais`, `Produto trocado`, `Caixa avariada`).
- [ ] **Etapa 6:** terminal permite lançar a quantidade aceita de cada produto com `−`/`+`: arroz 2, feijão 2, leite 3, óleo 1, café 1, açúcar 1, macarrão 1.
- [ ] **Etapa 6:** registrar ressalvas e confirmar com “Confirmar lançamento e assinar com ressalva”.
- [ ] **Etapa 7:** guardar as 8 caixas do estoque nos endereços certos (arroz ×2, feijão ×2, açúcar, macarrão, café, leite). Endereço errado avisa e não aceita a caixa.
- [ ] **Etapa 8:** reabastecer a gôndola com 2 caixas de leite e 1 de óleo.
- [ ] **Etapa 9:** falar com o entregador, assinar, caminhão vai embora levando as caixas divergentes.
- [ ] **Etapa 10:** tela final aparece com pontuação, tempo, divergências 4/4, lançamento 7/7, caixas 11/11 e classificação (S/A/B/C/D).
- [ ] **“Jogar de novo”** reinicia a missão do zero, sem sobrar caixa/ponto da partida anterior.
- [ ] Tempo total da primeira jogada completa: `______ min` (meta: 10–15 min).

### Testes de erro (fazer numa segunda jogada, de propósito)

- [ ] Tentar guardar a caixa de achocolatado no estoque: o jogo percebe/desconta (−100) e avisa.
- [ ] Separar uma caixa boa na área vermelha: o jogo percebe/desconta (−50).
- [ ] Lançar quantidade errada no terminal e confirmar: desconta (−40 por produto).
- [ ] Tentar assinar sem ressalva: aparece o aviso antes de confirmar.
- [ ] Derrubar uma caixa no chão: ela cai de forma normal, dá para pegar de novo (desconto de −10, sem travar o jogo).
- [ ] Ficar 60 segundos parado numa etapa: alvo pulsa/seta aparece como ajuda.
- [ ] Terminar a missão mesmo errando: **nunca** fica preso sem conseguir avançar.

## 6. Desempenho e conforto no Quest 3

- [ ] Imagem fluida, sem travadinhas constantes ao virar a cabeça (meta: taxa estável, sem queda perceptível; referência técnica: 72 fps ou mais).
- [ ] Sem tela preta, sem o jogo fechar sozinho, sem erro de “aplicativo parou”.
- [ ] Áudio: falas, sons de caixa/caminhão e avisos audíveis e sem distorção.
- [ ] Textos do HUD, NF e terminal legíveis à distância normal de uso.
- [ ] Headset não esquenta a ponto de incomodar em 15 minutos de jogo.
- [ ] Bateria: consumo em 15 minutos anotado: `de ____% para ____%` (referência: não drenar de forma anormal).
- [ ] Ao tirar e recolocar o headset no meio da missão, o jogo pausa/retoma sem quebrar.

## 7. Critérios de aceite do MVP

O MVP está **aceito** quando **todos** os itens abaixo forem verdadeiros num teste completo do David:

1. **Instala e abre:** APK instala pelo caminho de fontes desconhecidas e o jogo abre no Quest 3 sem erro, duas vezes seguidas.
2. **Joga sentado e em pé:** as duas posições funcionam do início ao fim, com altura e alcance corretos.
3. **Locomoção dupla:** andar pelo analógico **e** teleportar funcionam em todas as áreas, sem prender o jogador em parede/objeto.
4. **Pega e guarda caixas:** grip pega/solta com as duas mãos; as 11 caixas aceitas podem ser guardadas/reabastecidas nos lugares certos.
5. **Missão completa:** é possível terminar as Etapas 1–10 em uma jogada só, em 10–15 minutos, sem bloqueador (nada que impeça avançar).
6. **4 divergências detectáveis e resolúveis:** caixa a mais, produto trocado, caixa avariada e falta — cada uma percebível pelo jogador e resolvível do jeito descrito no `FLUXO.md`.
7. **Lançamento correto possível:** terminal aceita lançar as quantidades aceitas (2/2/3/1/1/1/1) e assinar com ressalva.
8. **Pontuação e tela final:** tela final mostra pontos, tempo, acertos/erros e classificação coerentes com o que foi feito (conferir uma jogada “perfeita” perto de 1.400–1.500 e uma jogada com erros bem abaixo disso).
9. **Tudo em português:** objetivos, NF, falas/legendas, terminal e tela final em pt-BR, sem texto em inglês visível ao jogador.
10. **Estável e confortável:** sem crash, sem travamento constante, sem enjoo forte em 10 minutos de jogo.

**Bloqueador** = qualquer falha nos itens 1, 3, 5 ou crash repetido. Bloqueador impede aceitar o MVP.
**Não bloqueador** = texto com erro de digitação, caixa com textura feia, som baixo — anota, corrige depois, não trava a entrega.

## 8. Como relatar problema (modelo)

```
Etapa do jogo: (ex.: Etapa 5 — divergências)
Sentado ou em pé:
O que eu fiz:
O que eu esperava:
O que aconteceu:
Aconteceu de novo ao repetir? (sim/não)
Foto/vídeo: (se tiver)
Gravidade: bloqueador / atrapalha / só visual
```

## 9. Lista da v2 (depois do MVP aceito)

Priorizada — não entra no MVP, para não atrasar a primeira versão jogável:

**Conteúdo e variedade**
1. Divergências **aleatórias** a cada jogada (produtos e quantidades mudam) + 3 missões novas (bebidas, limpeza, frios).
2. Novas divergências: produto **vencido/perto do vencimento**, etiqueta trocada, caixa com quantidade interna errada.
3. **Leitor de código de barras** (apontar o laser e “bipar” a caixa) e conferência por bip.
4. Modo **inventário** (contar o estoque e achar diferença) e modo **separação de pedidos/picking** (montar pedido para a loja).
5. Paleteira manual e, depois, empilhadeira simples para mover palete.

**Experiência e acessibilidade**
6. Voz do entregador gravada/gerada com mais falas e respostas diferentes conforme o desempenho.
7. Legendas ajustáveis, tamanho de texto, modo canhoto, vinheta de conforto ao andar e opção de giro suave.
8. Tutorial falado passo a passo para quem nunca usou VR.
9. Salvar recorde pessoal e histórico de turnos no próprio headset.

**Extra / futuro**
10. Ranking online entre amigos e modo cooperativo (duas pessoas conferindo juntas).
11. Editor simples de missão (montar a própria nota fiscal e plantar as próprias divergências).
12. Publicação fora das fontes desconhecidas (loja oficial/App Lab) — só se o David quiser, depois de validar o jogo.

---

**Resumo para o teste:** instalar pelas fontes desconhecidas → escolher sentado/em pé → andar e teleportar → falar com o entregador → conferir NF e as 14 caixas → achar as 4 divergências → lançar no sistema com ressalva → guardar 8 no estoque e 3 na gôndola → liberar o entregador → conferir a tela final. Se isso tudo rodar sem travar, o MVP está aceito.
