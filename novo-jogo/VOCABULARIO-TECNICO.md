# Vocabulário técnico — pedir realismo com a palavra certa (Meta Quest)

> **Autoria:** Muse (Falkanonymous), 02/01/2027, a pedido do David.
> **Por quê:** o David mandou um reel do Douglas Tecilla
> (instagram.com/reel/Dhqt7ZRyYy0) com 24 técnicas para pedir realismo a uma
> IA **nomeando a técnica** em vez de dizer só “deixa realista”, e pediu:
> “precisamos usar as palavras certas para o Claude para deixar o game com
> essas qualidades próximas para o Meta”.
> **Fonte da lista:** reel do Douglas Tecilla citado acima. A tradução para
> Godot 4 + Meta Quest 3 e para o galpão de logística é do Muse.

## Regra de ouro

Nomear a técnica não basta: cada pedido ao Claude deve trazer
**técnica + objeto + escala + orçamento + fallback**.

Exemplo fraco: “deixa o galpão realista”.

Exemplo forte: “prateleira industrial com **chanfro (bevel)** de 5 mm nas
bordas metálicas, **desgaste de borda (edge wear)** assado na textura,
**kit modular** repetido com instancing, dentro do orçamento de
triângulos/draw calls; se pesar, reduz o chanfro antes de tirar o desgaste”.

Metas que continuam valendo (ver `PRODUCAO.md`): 72 FPS estáveis no Quest,
draw calls e triângulos contidos, renderizador leve, MSAA/foveação,
iluminação simples. **Realismo que derruba o FPS não entra** — entra o
truque leve equivalente.

Legenda: ✅ viável no Quest · 🟡 viável com truque leve · ⛔ pesado demais
em tempo real (usar o substituto indicado).

## As 24 técnicas, traduzidas para o galpão

1. **Operação booleana (boolean operation)** ✅ — cortar/fundir formas na
   modelagem (vão da doca na parede, janela da portaria, furo de parafuso).
   Fazer no Blender e **assar/limpar a malha** antes de exportar; boolean
   sujo gera triângulo escondido. Pedir: “vão da doca por boolean, malha
   limpa, sem face interna”.
2. **Chanfro (bevel)** ✅ — borda levemente arredondada que pega luz e tira
   o aspecto “caixa de papelão de jogo”. Essencial em prateleira, palete,
   mesa de conferência e caçamba do caminhão. Poucos segmentos (1–2) +
   weighted normals. Pedir o tamanho em mm.
3. **Kit modular (modular kit)** ✅ — peças repetíveis que montam o cenário
   (módulo de prateleira, trecho de parede, luminária, cone, caixa).
   Combinar com instancing/MultiMesh para não explodir draw call. É a base
   do galpão 24×14 m.
4. **Projeção triplanar (triplanar mapping)** 🟡 — textura projetada dos
   três eixos, sem depender de UV perfeita; ótima para piso de concreto e
   parede. Shader por fragmento custa em VR estéreo: usar só em superfícies
   grandes e poucas, ou assar o resultado em textura com UV.
5. **Deslocamento (displacement mapping)** ⛔ em tempo real — empurrar a
   geometria pela textura exige tessellation pesada. Substituto: assar o
   relevo em **normal map** e, onde a silhueta importa (pilha de caixas
   amassadas, lona do caminhão), modelar o relevo na malha low-poly.
6. **Ambientação (set dressing)** ✅ — os objetos que contam a história do
   lugar: fita adesiva e estilete na mesa, etiqueta rasgada, cone torto,
   garrafa térmica, quadro de avisos. Poucos props bem escolhidos, com LOD
   e instancing; nada de encher a cena de draw call.
7. **Traçado de caminhos (path tracing)** ⛔ em tempo real no Quest — é a
   luz fisicamente correta do reel, mas não roda em headset standalone.
   Substituto: **lightmap/oclusão assados (baked AO)**, sondas de luz e uma
   luz principal bem colocada. O visual chega perto sem custar FPS.
8. **Redução de ruído (denoiser)** ⛔/não se aplica — serve para limpar a
   imagem do path tracing. Sem path tracing, o equivalente é bake limpo +
   MSAA/foveação e textura com mipmap; nada de pós-processo pesado para
   “limpar” o que não devia ter ruído.
9. **Poeira em suspensão (airborne dust)** ✅ — partículas minúsculas
   flutuando no feixe de luz da doca. Poucas centenas de billboards, só na
   área da doca, com fade por distância. Barato e vende muito realismo.
10. **Anisotropia (anisotropy / anisotropic filtering)** ✅ — mantém a
    textura nítida em ângulo rasante: piso do corredor, faixa pintada,
    etiqueta lida de lado. Ligar 4×–8× seletivo (piso e etiquetas), com
    mipmaps; não precisa no cenário inteiro.
11. **Desgaste de borda (edge wear)** ✅ — tinta/metal gasto justamente nas
    quinas, onde o uso bate. Assar na textura (curvatura → máscara) em
    prateleira, palete, garfo da empilhadeira e canto de caixa. Custo zero
    em runtime depois de assado.
12. **Mira holográfica (holographic sight)** 🟡 adaptado — não há arma no
    jogo; o equivalente é o **retículo do laser** de interação e o
    **holograma do terminal** de conferência: emissivo leve, transparência
    com pouco overdraw e leitura clara em VR.
13. **Recuo por mola (spring recoil)** ✅ adaptado — física de mola para
    amortecer: caixa que pousa no palete com leve compressão, suspensão do
    caminhão ao encostar na doca, porta que fecha com balanço. Tween/junta
    elástica simples, sem simulação cara.
14. **Luz dinâmica (dynamic light)** 🟡 limitada — uma luz principal e
    poucas luzes pontuais/spot (farol do caminhão, luminária da doca),
    sombra só onde importa e em baixa resolução. O resto é bake + emissivo
    falso. Luz dinâmica demais é o caminho rápido para perder os 72 FPS.
15. **Corpo rígido (rigid body)** ✅ limitado — caixas e paletes com física
    de verdade, mas só os objetos ativos: colisão simples (caixa/cápsula),
    sleep agressivo, pool de objetos e nada de pilha gigante simulando
    sozinha.
16. **Simulação de fluidos (fluid simulation)** ⛔ em tempo real — líquido
    de verdade não cabe. Substituto: shader de nível/ondulação num galão ou
    vazamento pontual com partículas curtas e decal de mancha no piso.
17. **Distorção de calor (heat haze)** 🟡 opcional — ondulação do ar quente
    no escapamento do caminhão. Shader de distorção pequeno e localizado;
    transparência custa, então é enfeite desligável, nunca estrutural.
18. **Paralaxe (parallax mapping)** 🟡 — relevo falso que se mexe com o
    olhar: grade do piso, chapa metálica, fundo de prateleira. Em VR
    estéreo o custo dobra; preferir normal map e usar paralaxe só num
    material-herói, se sobrar orçamento.
19. **Ricochete (ricochet)** ✅ adaptado — sem projétil: é a **rebatida**
    física da caixa que quica no piso e o **reflexo do feixe do scanner**
    na etiqueta. Cálculo simples de reflexão/amortecimento, custo quase
    zero.
20. **Fratura de Voronoi (Voronoi fracture)** 🟡 pré-feita — quebrar em
    cacos calculados na hora pesa. Substituto: palete/caixa de madeira já
    **pré-fragmentados** em poucos pedaços, trocados no evento de quebra e
    reciclados por pool.
21. **Destruição procedural (procedural destruction)** ⛔ geral — derrubar
    prateleira inteira simulando não cabe. Substituto: eventos roteirizados
    com troca de malha (caixa de papelão amassa via morph/swap, pilha cai
    com rigid bodies contados). A sensação é de destruição; a conta, não.
22. **Exposição automática (auto exposure)** ✅ — o olho se adaptando ao
    sair da doca clara para o fundo do galpão. Ajuste suave de exposição no
    ambiente, lento o bastante para não pulsar nem brigar com os painéis
    (nada que lembre a tremedeira do vídeo de teste).
23. **Flare anamórfico (anamorphic flare)** 🟡 fake — risco de luz
    horizontal no farol do caminhão e na luminária forte. Sprite/shader
    falso, pequeno, com pouco overdraw; em VR, sutil ou desligável para
    não incomodar.
24. **Grão de filme (film grain)** 🟡 bem sutil — textura de cinema por
    cima da imagem. Shader de pós leve, mas em VR grão demais cansa e
    briga com a nitidez das etiquetas: intensidade mínima, opção de
    desligar, padrão desligado se o teste no headset reprovar.

## Prioridade para as próximas entregas

**Primeiro (barato e visível):** chanfro, kit modular com instancing,
set dressing, desgaste de borda assado, poeira na doca, anisotropia no
piso/etiquetas, baked AO no lugar de path tracing.

**Depois (com orçamento medido):** luz dinâmica limitada, rigid bodies
contados, exposição automática suave, retículo/holograma do terminal,
mola nos pousos de caixa.

**Só como truque/fake:** triplanar localizado, paralaxe pontual, heat haze,
flare, grão de filme, fratura pré-feita, destruição roteirizada.

**Não pedir em tempo real no Quest:** path tracing, denoiser de path
tracing, displacement com tessellation, simulação de fluidos,
destruição procedural geral.

## Como registrar o uso

Quem aplicar uma técnica destas registra no PR/commit: técnica nomeada,
objeto, custo estimado (triângulos/draw calls/partículas) e fallback se
pesar no teste do David no Quest. Autoria continua obrigatória, como no
`COLABORACAO.md`.

— Muse (Falkanonymous), 02/01/2027

---

## Parte 2 — estudo ampliado (outros vídeos e fontes)

> **Autoria desta parte:** Muse (Falkanonymous), 02/01/2027, a pedido do
> David: estudar outros vídeos do Douglas Tecilla e de outros canais/fontes
> sobre palavras-chave de realismo, “para que o Claude seja a peça central
> de utilizar os recursos que tem para deixar o jogo mais realista”.
> Esta parte **complementa** as 24 técnicas acima, sem apagar nada.

### Fontes estudadas

**Douglas Tecilla (@douglastecilla), série “só com código”** — a mesma
lição em todos: nomear a técnica em vez de pedir “deixa realista”.

- Tiro (24 técnicas): instagram.com/reel/Dhqt7ZRyYy0 — já traduzido acima.
- Pesca (30): instagram.com/reel/Dhpvpa7SpKl — lofting, subdivisão, ondas
  FFT, Fresnel, ray tracing, refração, absorção de luz, equação de onda,
  terreno procedural, instanciamento, espalhamento atmosférico, nuvens e
  neblina volumétricas, sombras suaves, PBR, dispersão subsuperficial,
  tecido, viga elástica, física de corda, cáusticas, luz volumétrica,
  boids, escultura digital, escamas procedurais, iridescência, nado
  procedural, partículas, profundidade de campo, motion blur, color grading.
- Luta/MMA (25): instagram.com/reel/Dhn0n-YS-Z1 — animação esquelética, IK,
  subdivisão, escultura, sistema muscular, PBR, geometria e multidão
  procedurais, luz de área, sombras suaves, oclusão de ambiente, iluminação
  global, SSS, fios de cabelo, normal map, decalques, superfície molhada,
  tecido, luz volumétrica, profundidade de campo, corpo mole, partículas,
  motion blur, ragdoll, color grading.
- Futebol (20): instagram.com/reel/DhlkWRcyg96 — idem, com grama
  instanciada no lugar de vários itens de cena.
- Avião/voo (12): instagram.com/reel/Dhgay4NSH1X — ruído procedural, erosão
  hidráulica, normal map, instanciamento, oclusão de ambiente, céu
  atmosférico, sombras suaves, reflexo planar, nuvens/luz volumétricas,
  motion blur, correção de cor.

**Outras fontes (web, consultadas em 02/01/2027):**

- Firmiano's AI, “A IA fez um jogo feio? Faltou vocabulário” (28/12/2026):
  firmianos-ai.pages.dev/artigos/vocabulario-grafico-ia-jogos — agrupa o
  vocabulário pelo problema (superfície, luz, personagem, clima) e avisa
  que metade das técnicas custa caro.
- UX Mate, prompt de realismo em 6 passos e guia de 14 correções, com
  valores de partida para Godot 4 e tabela do que funciona no celular:
  uxmate.co.in/3d-game-prompt e uxmate.co.in/blog/make-3d-game-look-realistic
- Varg/Sahil Verma, “jogo de IA com cara barata: onze linhas que
  consertam”: varg.ai/how-to/prompts/x-2138359839491580193 — retopologia +
  baking, PBR com desgaste, rigging + IK, GI/AO/sombras de contato,
  instancing/LOD/culling, áudio espacial, compressão glTF.
- Documentação e guias de Godot 4: otimização 3D (culling, LOD, MultiMesh,
  luz assada), PBR no `StandardMaterial3D`/`ORMMaterial3D`, `SkeletonIK3D`
  (pés no chão, mãos no objeto).
- Guias de orçamento do Meta Quest: 72 FPS = 13,9 ms/quadro; draw calls e
  triângulos contidos; texturas com compressão ASTC/ETC2; luz assada;
  foveação fixa; renderização estéreo em passe único (multiview).
- Conforto em VR: nunca mover a câmera pelo jogador, segurar o FPS alvo,
  teleporte e giro em passos (snap turn), vinheta de conforto no movimento
  suave, sem aceleração forçada nem balanço de câmera.

### Técnicas novas, traduzidas para o galpão

**Materiais e superfície**

25. **Materiais PBR (physically based rendering)** ✅ — descrever o material
    por números: albedo, roughness (0 espelho → 1 fosco), metallic
    (0 ou 1, sem meio-termo), normal map. É o que separa “metal, papelão e
    plástico com a mesma cara”. Pedir: “prateleira PBR: albedo azul
    industrial, roughness 0,45 com variação, metallic 1 só no metal nu,
    normal map OpenGL”.
26. **ORM packing** ✅ — oclusão + roughness + metallic numa textura RGB só
    (`ORMMaterial3D`): menos memória e menos amostras. Pedir junto de todo
    material novo.
27. **Normal map (mapa de normais)** ✅ — relevo falso assado do modelo
    detalhado: amassado da caixa, solda da prateleira, textura do piso.
    Substituto oficial do displacement (item 5).
28. **Retopologia + baking high-to-low** ✅ — modelo gerado/esculpido nasce
    pesado; retopologizar para um orçamento fixo de triângulos, preservar a
    silhueta e assar detalhe em normal + AO. Obrigatório para qualquer
    asset vindo de geração 3D.
29. **Subdivisão de malha / escultura digital** 🟡 só na origem — servem para
    criar a forma (mão com luva, NPC, caminhão), nunca para entregar a
    malha subdividida no Quest. Entregar sempre a versão retopologizada.
30. **Decalques (decals)** ✅ — adesivo colado na cena sem nova geometria:
    faixa de segurança gasta, etiqueta rasgada, marca de pneu, mancha de
    óleo, cartaz de aviso. Quebra a repetição da textura; poucos e com
    fade por distância.
31. **Superfície molhada (wet shading)** 🟡 — roughness baixo + escurecimento
    onde molhou: piso da doca em dia de chuva, poça rasa. Sem reflexo
    planar de verdade (ver item 38).
32. **Efeito Fresnel** ✅ — brilho que aumenta no ângulo rasante: filme
    plástico do palete, vidro da portaria, tela do terminal. Barato no
    material e vende muito.
33. **Refração / iridescência / SSS / cáusticas** ⛔ de verdade — vidro que
    distorce, brilho furta-cor, luz atravessando pele/cera, desenho de luz
    na água. Substitutos: transparência simples com Fresnel (vidro),
    emissivo contido (tela), AO assado e cor quente falsa (mão/NPC),
    decal de luz no piso. Nada de shader caro para isso.
34. **Trim sheet / atlas de texturas** ✅ — uma textura só com faixas de
    metal, borracha, faixa zebrada e etiquetas, reusada pelo kit modular:
    menos draw calls e menos memória. Pedir junto do kit modular.
35. **Compressão de textura (ASTC/ETC2) + mipmaps** ✅ — textura de cenário
    enxuta, prop menor ainda, sempre com mipmap. Textura gigante é custo de
    fill-rate em VR estéreo.

**Luz e sombra**

36. **Oclusão de ambiente assada (baked AO) + sombras de contato** ✅ — a
    sombrinha onde caixa, palete e NPC encostam no chão e nos cantos. Sem
    ela, tudo parece flutuar. SSAO em tempo real: 🟡/⛔ no Quest — preferir
    assado no material/lightmap.
37. **Iluminação global assada (LightmapGI)** ✅ — a luz que rebate, pré-
    calculada para o galpão parado. SDFGI/VoxelGI em tempo real: ⛔ (são do
    Forward+; não combinam com renderizador leve/Quest).
38. **Reflexo planar** ⛔ em tempo real — renderizar a cena de novo para um
    espelho (poça, piso molhado) dobra custo. Substituto: sonda de reflexo
    (reflection probe) assada + roughness baixo.
39. **Céu/ambiente como luz (sky lighting / ambient + reflection probe)** ✅
    — sombra nunca preta chapada: ambiente tingido pela doca aberta e
    reflexo coerente no metal. Pedir: “ambiente da doca, sombra azulada,
    nunca preto puro”.
40. **Luz de área (area light)** 🟡 fake — luminária comprida do galpão com
    brilho retangular. De verdade custa; fake com emissivo + luz pontual/
    spot limitada + bake resolve.
41. **Sombras suaves (soft shadows)** 🟡 contadas — sombra com borda macia
    só da luz principal e em baixa resolução; o resto é contato assado.
    Cascata de sombra dinâmica para tudo: ⛔.
42. **Tone mapping fílmico + correção de cor (color grading)** ✅ — ACES/
    AgX/filmic em vez de linear, contraste e saturação contidos (a v3.1 já
    foi nessa direção). É o “jogo vira filme” sem custo de cena.
43. **Bloom/glow** 🟡 bem contido — só o que passa do branco brilha: farol,
    luminária, tela do terminal. Glow largo em VR lava a etiqueta e cansa;
    emissivo forte com halo fake pequeno costuma bastar.
44. **Neblina/luz volumétrica e god rays** 🟡 fake — feixe de luz da doca
    com poeira (item 9) + cone translúcido de baixíssimo overdraw.
    Volumétrico de verdade é do Forward+ e pesa: ⛔ no Quest.
45. **Profundidade de campo (depth of field) e motion blur** ⛔ em VR —
    em vídeo de reel ficam lindos; no headset brigam com o olho, borram a
    etiqueta e podem enjoar. Não pedir. O substituto é nitidez + foveação.

**Personagem, NPC e animação**

46. **Animação esquelética (skeletal animation)** ✅ — NPC com esqueleto e
    clipes curtos (andar, pegar caixa, conferir prancheta), mistura por
    velocidade. Poucos NPCs, esqueleto enxuto.
47. **Cinemática inversa (IK)** ✅ pontual — dizer onde a mão/pé tem que
    chegar e o sistema calcula cotovelo/joelho: pé plantado no piso, mão
    segurando a caixa, olhar para o jogador (look-at). Só nos NPCs perto;
    longe, desliga.
48. **Animação procedural / movimento secundário** ✅ — regra em vez de
    quadro a quadro: respiração, balanço da prancheta, crachá pendurado,
    antena do scanner, variação de passo. Barato e tira o ar de boneco.
49. **Spring bones / viga elástica / física de corda** 🟡 simplificados —
    cabo da empilhadeira, cinta do palete, mangueira da doca com poucos
    segmentos e mola amortecida. Tecido de verdade (cloth simulation): ⛔;
    substituto é malha com morph/animação curta (lona do caminhão).
50. **Multidão procedural / boids** 🟡 adaptado — não há multidão no galpão;
    o equivalente é **variação procedural dos NPCs** (altura, uniforme, cor
    de capacete, ritmo) e rotas que não colidem. Boids de verdade: fora.
51. **Ragdoll** 🟡 raro e curto — só se um NPC tropeçar num evento
    roteirizado, com poucos corpos e pool. Corpo mole (soft body) e sistema
    muscular/fios de cabelo: ⛔; substituto é normal map + silhueta boa.
52. **Lofting / geometria e ruído procedurais** ✅ na origem — gerar forma
    por regra no Blender/código: perfil da prateleira, pilha de caixas com
    variação, sujeira do piso por ruído assado na textura. Entregar malha
    final enxuta, não o gerador pesado rodando no Quest.

**Performance que protege o realismo**

53. **LOD / HLOD / visibility ranges** ✅ — versão simples do objeto longe,
    detalhe só perto da mão/olho. Prateleira do fundo não precisa do mesmo
    chanfro da mesa de conferência.
54. **Occlusion culling + frustum culling** ✅ — não desenhar o que está
    atrás da prateleira/parede nem fora da vista. Galpão com corredores é
    perfeito para oclusores simples.
55. **Instancing / MultiMesh** ✅ — caixa, cone, luminária e módulo de
    prateleira repetidos desenhados de uma vez. Já citado no kit modular;
    aqui vira regra: repetiu mais de ~10×, instancia.
56. **Alpha scissor em vez de transparência** ✅ — grade, cerca e etiqueta
    recortada sem custo de ordenação/overdraw. Transparência de verdade só
    onde precisa (vidro, holograma), pouca e pequena.
57. **Foveação fixa + MSAA contido + passe estéreo único** ✅ — periferia em
    resolução menor, borda serrilhada tratada sem pós pesado. Confirmar o
    que o plugin do Quest/Godot expõe antes de prometer número.
58. **Orçamento e perfilamento (frame budget / profiling)** ✅ — cada
    entrega declara triângulos visíveis, draw calls, luzes dinâmicas e
    partículas; medir no headset do David, não só no editor. Sem medição,
    “otimizado” é chute.
59. **Compressão e entrega (glTF/GLB enxuto)** ✅ — modelo pequeno, textura
    comprimida, sem dado que o jogo não usa (UV2 só se houver lightmap,
    osso só se animar).

**Som e comportamento (realismo que não é gráfico)**

60. **Áudio espacial (spatial audio)** ✅ — som com posição e distância:
    empilhadeira ao fundo, bip do scanner, caminhão encostando. Reverb
    simples de galpão e oclusão atrás da prateleira, sem exagero.
61. **NavMesh + comportamento dos NPCs** ✅ — rota pelo corredor sem
    atravessar prateleira, pausa para conferir, desvio do jogador. NPC que
    atravessa objeto quebra o realismo mais que textura fraca.
62. **Conforto VR como técnica nomeada** ✅ — teleporte/snap turn, vinheta
    de conforto no movimento suave, câmera sempre do jogador, FPS estável.
    Realismo que enjoa não entra.

### O que NÃO trazer dos vídeos para o Quest

Os reels são vídeo renderizado, não jogo rodando em headset. Ficam de fora
em tempo real: path/ray tracing, denoiser, displacement com tessellation,
fluidos, tecido, corpo mole, cabelo fio a fio, sistema muscular, cáusticas,
refração/SSS de verdade, nuvens/neblina volumétricas de verdade, reflexo
planar, GI em tempo real (SDFGI/VoxelGI), profundidade de campo e motion
blur. Para cada um, o substituto leve está indicado acima e na Parte 1.

### Como o Claude deve usar isto (peça central do realismo)

O David colocou o Claude como peça central de modelagem/realismo. Então,
em cada entrega visual, o Claude registra no PR/commit:

1. **Técnicas nomeadas** aplicadas (desta lista), objeto a objeto.
2. **Orçamento**: triângulos, draw calls, texturas, luzes dinâmicas,
   partículas — antes/depois quando der.
3. **Fallback** se pesar no teste do David no Quest (o que reduz primeiro).
4. O que ficou de fora por custo e qual substituto leve entrou no lugar.

E quem pede (Muse ou David) pede no formato da regra de ouro:
**técnica + objeto + escala + orçamento + fallback**, uma mudança por vez
quando for comparar antes/depois.

— Muse (Falkanonymous), 02/01/2027
