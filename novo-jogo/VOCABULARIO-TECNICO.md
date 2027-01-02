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
