# Road to Vostok destrinchado — análise de técnica visual para o Itaplayse Minigame Logística

**Data:** 30/12/2026 · **Etapa:** análise (nada foi alterado no jogo, nenhum crédito Hyper3D gasto)
**Método e limites:** somente fontes públicas e observáveis — página Steam, devlogs/posts públicos do desenvolvedor, entrevistas, documentação oficial do Godot, guias públicos. Não baixamos o jogo, não extraímos arquivos, não copiamos assets/texturas/modelos/código. O objetivo é aprender técnica e princípios para criar material original nosso.
**Convenção:** afirmações sem fonte pública confiável estão marcadas **[inferência visual]**.

---

## Resumo executivo

O realismo do Road to Vostok **não** vem de PBR completo, fotogrametria ou efeitos pesados de tela. O próprio desenvolvedor, Antti Leinonen, descreve a receita: **modelos low/medium poly + texturas fotográficas simples, sem workflow PBR + níveis compactos**, com o realismo vindo de assets fotográficos, composição de cena e ajuste fino de luz/efeitos (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929). O pacote de assets dele confirma: texturas non-PBR, só albedo 2K, UV otimizado com sobreposição (https://roadtovostok.itch.io/road-to-vostok-assets-vol1).

Isso é uma ótima notícia para nós: a técnica central dele é **barata** e traduzível para o Quest 3. O que não traduz é a camada de PC (neblina volumétrica, SDFGI, SSAO pesado, PiP de luneta, ciclo dia/noite dinâmico) — e, honestamente, nem tudo isso está confirmado no jogo vanilla (ver §4 e §6). A atmosfera dele vem principalmente de: paleta dessaturada "lavada", sujeira/desgaste assados no albedo, densidade de props simples + decals, luz dinâmica de sol/lua com clima, e som direcional.

Comparado à nossa v3, estamos longe principalmente em **cor/saturação, textura das superfícies grandes (parede/piso/fachada), sombras de contato/AO e densidade de detalhes** — e perto em **modelos reconhecíveis, composição do galpão e sinalização**. O plano em fases (§9) coloca o maior salto visual antes do prazo de 04/01/2027 sem tocar na gameplay.

---

## 1. Identidade visual

- Jogo de sobrevivência hardcore solo numa zona de fronteira pós-apocalíptica Finlândia–Rússia, baseado em lugares reais abandonados, sem sobrenatural (https://store.steampowered.com/app/1963610 ; https://www.gamepressure.com/newsroom/is-road-to-vostok-finnish-stalker-indeed-we-ask-the-developer/z24c74).
- Visuais descritos por terceiros como "washed-out" (lavados), saturação muito baixa, tudo cinzento e sombrio, paisagem de coníferas (https://www.global-esports.news/general/i-just-wanted-to-try-out-a-new-single-player-shooter-for-a-bit-in-the-evening-and-almost-ended-up-staying-up-all-night/); review do Early Access fala em visual áspero, desolado, escuro e realista, com escuridão forte em interiores (https://game8.co/reviews/road-to-vostok/road-to-vostok-review-early-access).
- Simulação de 24h com luz dinâmica de sol/lua, clima aleatório de ensolarado a tempestade, aurora boreal, transição verão→inverno com neve (https://store.steampowered.com/app/1963610).
- O desenvolvedor portou/trabalhou: sistema de inverno, shaders de neve, VFX de chuva/neve, modos de clima, trovões e **configurações de cor** (https://www.patreon.com/roadtovostok/posts/public-demo-1-v3-95478791); também UI de pós-processamento customizada, **film grain e vinheta** (https://www.patreon.com/roadtovostok/posts/nvg-filter-91913969).

**[inferência visual]** Paleta dominante: verde-pinheiro dessaturado, cinza-azulado de céu/névoa, marrom de madeira/terra, concreto cinza; acentos pontuais de vermelho enferrujado, amarelo gasto, branco de neve. Saturação baixa a moderada, mais foto documental de dia nublado do que teal/orange cinematográfico. Contraste diurno moderado, sombras acinzentadas (não esmagadas) ao ar livre; contraste percebido sobe à noite e em interiores, onde a exposição cai de verdade — escuridão é parte do risco, não filtro. Não há paleta oficial publicada.

**O que faz parecer real:** (1) cor lavada e luz de dia nublado; (2) sujeira localizada e plausível; (3) escala arquitetônica humana; (4) densidade de objetos com função; (5) distância/névoa separando planos; (6) som direcional vendendo o espaço. Nenhum item isolado é "o segredo" — é a soma de camadas baratas bem compostas, exatamente como o dev descreve (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929).

## 2. Texturas e materiais

- **Fluxo documentado:** modelos low/medium poly, **texturas fotográficas simples sem workflow PBR**, níveis compactos (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929). Pacote oficial de assets: **non-PBR, só albedo 2K**, UV limpo e otimizado com sobreposição, sem shader customizado necessário; fontes em Blender + Photoshop (https://roadtovostok.itch.io/road-to-vostok-assets-vol1). Devlogs recentes listam Godot + Blender (https://www.youtube.com/watch?v=dvOV9O0ogTk).
- **Fotogrametria:** nenhuma fonte primária confirma uso central. Afirmações de "assets de fotogrametria" em sites de terceiros devem ser tratadas como não comprovadas.
- **Resolução:** único número do dev é o albedo 2K do pacote Vol.1 (antigo, específico) e menção a skybox HDR 4K (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929). Não há tabela oficial atual por categoria.
- **Decals:** ao preencher o mapa demo, o dev adicionou ~800–1000 objetos, incluindo debris, mobília e **decals projetados** (https://www.patreon.com/roadtovostok/posts/steam-wishlists-138127804); também bullet decals (https://www.patreon.com/roadtovostok/posts/godot-port-2-90960806). Decal no Godot projeta textura sobre a malha e tem fade por distância (https://docs.godotengine.org/en/4.2/classes/class_decal.html).
- **Otimização de textura:** "texture channel packing" para economizar VRAM quando o mapa densificou; terrenos customizados em glTF por vertex colors (https://www.patreon.com/roadtovostok/posts/steam-wishlists-138127804 ; https://www.patreon.com/roadtovostok/posts/nvg-filter-91913969). Shader customizado de iluminação e de terreno (https://www.patreon.com/roadtovostok/posts/godot-port-2-90960806).

**[inferência visual]** Sujeira, ferrugem, mofo, riscos e desbotamento estão majoritariamente **assados no albedo**, não em mapas separados. Desgaste é documental e localizado: base de parede suja, madeira apodrecida, metal enferrujado, vidro quebrado, cartaz desbotado — onde água e tráfego passariam, não grunge uniforme. Tiling em superfícies grandes provavelmente existe, disfarçado por manchas fotográficas, decals, bordas, vegetação encostada, sombras e props. Variação entre prédios semelhantes vem de cor do albedo, estado de janelas/portas, props e decals, não de geometria única.

**Como evita cara de plástico:** albedo fotográfico com variação de cor em alta frequência + roughness alta implícita (sem brilho especular forte) + sujeira localizada + luz difusa de dia nublado. Plástico aparece quando a cor é chapada, o brilho é uniforme e não há variação — exatamente o oposto do fluxo dele.

## 3. Modelagem e cenário

- Ambientes "semi-detailed", modelos low/medium poly, níveis compactos; o dev diz que o projeto não é um stress test extremo de 3D para o Godot (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929).
- Densidade por quantidade de objetos simples: ~800–1000 props/debris/decals adicionados num mapa demo (https://www.patreon.com/roadtovostok/posts/steam-wishlists-138127804); centenas de itens de loot por mapa, quase tudo que parece armazenamento é contêiner (https://store.steampowered.com/app/1963610).
- Natureza é o item caro: árvores e grama com otimizações específicas — grama combinada em tiles por chunk com fade por distância, billboard de árvores ajustado em shader/iluminação (https://www.patreon.com/roadtovostok/posts/steam-wishlists-138127804). Vegetação alpha-cut (foto → textura com alpha → modelo), exemplo público de contractor de pinheiros (https://www.instagram.com/p/DgsAdCcjWN_/).
- LOD: melhorias de transição de LOD, materiais de sombra separados, blending de cascatas de sombra (https://www.patreon.com/roadtovostok/posts/nvg-filter-91913969); "distance based group hiders" para grupos de props/debris/decals; billboard customizado (https://www.patreon.com/roadtovostok/posts/steam-wishlists-138127804 ; https://www.patreon.com/roadtovostok/posts/godot-port-2-90960806). Valores de draw distance em metros não são públicos.
- Mais de vinte ferramentas/pipelines próprios sustentam a produção solo (https://insider-gaming.com/road-to-vostok/).

**[inferência visual]** Composição de lugar real comprimido: estrada → linha de árvores → clareira → prédio principal → anexos, cercas, veículos, debris, rotas. Densidade alta nos pontos de interesse, baixa em floresta/estrada onde vegetação e distância fazem o trabalho. Escala humana realista em portas/janelas/veículos/mobília; distância entre pontos provavelmente comprimida. Vegetação é parede visual, cobertura e moldura. Props comunicam função (armazenamento, barricada, abandono, perigo), não só decoração.

## 4. Iluminação e atmosfera (PC)

- Luz dinâmica sol/lua 24h, clima, estações (https://store.steampowered.com/app/1963610). Guias de performance listam opções de qualidade de iluminação, sombras, sombras de detalhe, neblina volumétrica, nuvens volumétricas, reflexo na água e AO, com neblina volumétrica e sombras como impacto "muito alto" (https://www.switchbladegaming.com/road-to-vostok/best-pc-settings/); outro guia estima +15–20% de FPS desligando/reduzindo a neblina volumétrica (https://games.gg/road-to-vostok/guides/road-to-vostok-pc-performance-guide/). **Cautela:** guias de SEO exageram; tratar como indicativo, não especificação.
- **SDFGI/GI:** nenhuma fonte primária confirma SDFGI no vanilla. **[não confirmado]** Na engine, SDFGI é GI em tempo real só no Forward+, exigente de GPU (https://docs.godotengine.org/en/4.6/classes/class_environment.html).
- **SSAO:** o dev relatou que o SSAO único do Godot precisava ir ao máximo para arma/braços ficarem decentes, "muito caro", sem orçamento para o ambiente; no Unity usava dois SSAO em meia resolução (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929).
- **Pós-processamento:** film grain, vinheta, configurações de cor, filtro de visão noturna com ruído e DOF nas configurações do NVG, FSR com sharpening (https://www.patreon.com/roadtovostok/posts/nvg-filter-91913969). Tonemapper/valores de glow do vanilla: **[não confirmado]**. Motion blur aparece como opção em guias, recomendado desligado (https://www.switchbladegaming.com/road-to-vostok/best-pc-settings/). Na engine, Godot 4 oferece tonemapping (Linear/Reinhard/Filmic/ACES), autoexposição, DOF com bokeh, SSAO, glow e LUT (https://docs.godotengine.org/en/4.3/about/list_of_features.html); DOF fica em CameraAttributesPractical, Forward+/Mobile, não Compatibility (https://docs.godotengine.org/en/4.1/classes/class_cameraattributespractical.html).
- **Céu:** dinâmico por hora/clima/aurora; material exato **[não confirmado]**; dev mencionou skybox HDR 4K (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929).

**[inferência]** A atmosfera vem mais de ciclo dia/noite + clima + estações + sombras dinâmicas + fog + áudio do que de GI avançada, coerente com as limitações de TAA/SSAO relatadas pelo dev.

## 5. Câmera e imersão

- FOV ajustável (https://pcgamingwiki.com/wiki/Road_to_Vostok); guia recomenda 90–95 (recomendação do guia, não padrão confirmado) (https://games.gg/road-to-vostok/guides/road-to-vostok-pc-performance-guide/).
- Slider de head bob e sway de mira ajustáveis (discussões Steam: https://steamcommunity.com/app/1963610/discussions/0/573805072991100572 ; https://steamcommunity.com/app/1963610/discussions/0/834998631657418293/?ctp=2).
- "Procedural controller" e sistema de armas reconstruídos no Godot, independentes de frame-rate (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929).
- Luneta PiP: mundo renderizado 2× dentro da lente — maior custo isolado ao mirar (https://www.switchbladegaming.com/road-to-vostok/best-pc-settings/).
- **Áudio:** panning estéreo mais direto para vozes/passos/armas da IA para localizar direção; randomizador de ambiente por mapa, 3 loops por hora do dia (https://consolepcgaming.com/road-to-vostok-hotfix-0-2-0-5-rebalances-ai-fights-and-fixes-shelter-saves/). Reviews elogiam atmosfera/sonoridade, com ressalvas ao áudio direcional de passos (https://www.switchbladegaming.com/road-to-vostok/review-2026-3/).

**Tradução para nós:** em VR, head bob artificial e blur são proibidos na prática (enjoo); o equivalente de imersão é escala 1:1 correta, mãos em tamanho natural, áudio espacial posicional (passos do entregador, empilhadeira, cancela, bip do leitor) e feedback tátil/sonoro das interações.

## 6. Performance (PC) e migração Unity → Godot

- Requisitos: mínimo i5, 8 GB, GTX 1060, 10 GB; recomendado i7, 8 GB, GTX 1080 Ti (https://pcgamingwiki.com/wiki/Road_to_Vostok).
- Maiores custos segundo guias: PiP de luneta, neblina volumétrica, sombras, folhagem/AO/nuvens, resolução (https://www.switchbladegaming.com/road-to-vostok/best-pc-settings/). Texturas limitadas por VRAM, não por computação.
- **Divergência TAA/FSR:** guias afirmam TAA/FSR 2.2/DLSS; a ficha técnica diz AA vanilla = desligado/MSAA 2–8×, TAA só via mod, upscaling vanilla = FSR 1 (https://pcgamingwiki.com/wiki/Road_to_Vostok). O dev disse que o TAA do Godot era "inutilizável" no projeto por borrar animações de FPS (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929). Versão conservadora: **MSAA + FSR 1 no vanilla**.
- Otimizações do dev: arte low/medium poly, foto-textura sem PBR, níveis compactos, channel packing, group hiders por distância, grama em chunks, billboards, materiais de sombra separados (fontes nas seções acima). IA pesada em CPU reconhecida pelo dev, reformulação anunciada (https://store.steampowered.com/news/app/1963610/view/524248354559886110).
- Migração: motivos = incerteza/dano de marca após taxas de runtime da Unity, janela de port viável, gosto pelo Godot open-source (https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929 ; https://www.nme.com/news/road-to-vostok-is-moving-away-from-unity-3506735). Port completo: 615 horas em ~3 meses (https://www.pcgamer.com/hardcore-survival-shooter-road-to-vostok-is-looking-really-good-after-switching-engines-from-unity-to-godot/). Godot destacou o jogo na capa do snapshot 4.3 beta 1 (https://godotengine.org/article/dev-snapshot-godot-4-3-beta-1/).

## 7. Tradução para o Quest 3 (Godot XR standalone)

**Renderizador:** documentação atual recomenda **Mobile** para standalone; Compatibility em XR é "suportado, mas não recomendado" (https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html). O tópico de referência da comunidade (mantido por responsável de XR do Godot) recomendava Compatibility em 2024 e, em fev/2026, ainda como padrão, com Mobile já viável — o mais rápido depende da cena; faça A/B (https://forum.godotengine.org/t/performance-considerations-for-stand-alone-xr/52324). Nossa v3 roda em Godot 4.3/OpenXR; qualquer troca de renderizador exige teste real no headset e **não** deve ser feita às vésperas de 04/01 sem backup e validação.

**Meta de FPS:** Quest 3 suporta 72/80/90/120 Hz, padrão 72 Hz (https://developers.meta.com/vr/documentation/unreal/unreal-change-display-refresh-rate/?locale=en_GB). Orçamento: 72 fps ≈ 13,9 ms; 90 fps ≈ 11,1 ms por frame. Mire 90 estáveis se a cena permitir, 72 como piso; oscilar entre taxas causa desconforto. Validação: visual profiler remoto deve mostrar a linha única "Render Opaque + Transparent + Tonemap"; se quebrar em várias linhas, algum efeito tirou o jogo do caminho ótimo (https://forum.godotengine.org/t/performance-considerations-for-stand-alone-xr/52324).

| Técnica do Road to Vostok / PC | Equivalente viável no Quest 3 | Custo / regra |
|---|---|---|
| Albedo fotográfico com sujeira assada | **Sim — técnica nº 1.** Texturas fotográficas/procedurais originais nossas com sujeira, desgaste, variação, em paredes, piso, fachada, caixas, paletes | Barato: 1 textura por material. É o maior salto visual por custo |
| Densidade de props simples + decals | **Sim.** MultiMesh manual em chunks (instancing automático só existe no Forward+), decals com fade por distância, group hiders/visibility ranges | Draw calls são o limite; agrupar e esconder por distância |
| Luz dinâmica sol/lua + sombras | **Parcial.** LightmapGI assado (runtime ~zero; bake no PC) + no máx. 1 luz dinâmica com sombra contida; blob shadows sob objetos móveis | Luzes/sombras dinâmicas são caras em mobile; 8 omni + 8 spot por mesh é teto, não meta |
| GI (SDFGI/VoxelGI) | **Não existe** em Mobile/Compatibility, só Forward+ | Substituto: LightmapGI + ReflectionProbes |
| Neblina volumétrica | **Não existe** em Mobile/Compatibility | Fake: fog comum (barato, por fragmento) + light shafts como geometria transparente aditiva + poeira em partículas |
| SSAO | Evitar (screen-space, caro; o próprio dev sofreu no PC) | AO assado no albedo/lightmap + sombra de contato falsa (blob/gradiente) |
| Glow/bloom | **Não usar em XR standalone** mesmo existindo nos renderizadores: consome 2–3 ms de 11 ms e desativa foveação; projetos novos vêm com glow ligado — desligar explicitamente | Fake bloom: emissive + halo sprite aditivo billboard |
| DOF / motion blur | DOF só no Mobile e quebra caminho ótimo/foveação; motion blur nem existe embutido no Godot 4 | Não usar. Em VR desfocar o que o olho não foca incomoda e enjoa |
| Tonemapping / "HDR" | **Sim:** Filmic/ACES fixo, exposição manual. Auto-exposure quebra performance | "HDR" no Quest = exposição/contraste bem ajustados, não display HDR |
| Correção de cor / LUT | Suportada, mas certas correções quebram o caminho ótimo | Preferir embutir o grade nas texturas/luz assada; se usar LUT/BCS, validar no profiler |
| MSAA | **Sim, 2×** praticamente grátis em GPU tile-based **sem** efeitos multi-passe; com glow/scaling pode custar >30% de FPS | MSAA 2× padrão; evitar FXAA/SMAA |
| Foveated rendering / VRS | **Sim e recomendado:** Compatibility via extensão OpenXR Meta (nível alto + dinâmico); Mobile via `vrs_mode = VRS_XR` | Desativado por glow/DOF — priorize a foveação |
| Materiais PBR | ORM empacotado (occlusion/roughness/metallic numa textura, meia resolução = −75% memória); normal map só onde o jogador chega perto | Limitar texturas por material; sem height mapping |
| LOD / draw distance | LOD automático na importação + visibility ranges/HLOD + distance fade | Custo é de implementação, não de runtime |
| Partículas (chuva/poeira) | GPUParticles3D poucos emissores, quads billboard, textura pequena, sem trails/colisão; visibility ranges | Custo real é overdraw de transparência — mínimo de transparentes |
| Screen/depth texture, refração | **Proibido na prática:** +6–9 ms, mais da metade do orçamento a 90 fps | Vidro fake: transparência simples + normal map |
| Áudio direcional | **Sim:** áudio posicional 3D no Godot | Barato e altíssimo impacto em imersão VR |

Fontes da tabela: https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html · https://forum.godotengine.org/t/performance-considerations-for-stand-alone-xr/52324 · https://docs.godotengine.org/en/4.0/tutorials/3d/global_illumination/using_lightmap_gi.html · https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html · https://docs.godotengine.org/en/stable/classes/class_standardmaterial3d.html · https://docs.godotengine.org/en/4.3/tutorials/xr/openxr_settings.html

**O que NÃO fazer, resumido:** glow, DOF, motion blur, fog volumétrica, SDFGI/VoxelGI, refração/screen texture, auto-exposure, muitas luzes dinâmicas com sombra, muitas texturas por material, height mapping, FXAA/SMAA. Motivo comum: efeitos screen-space forçam múltiplos passes, desligam foveação/MSAA barato e comem o orçamento de 11–14 ms — resultado é queda de FPS, e em VR queda de FPS é enjoo, não só "gráfico pior".

## 8. Gap analysis — nossa v3 hoje

Base: capturas `capturas-v3/` (galpão, menu, pochete no Android) e estado conhecido da v3 (30 modelos Hyper3D otimizados, galpão com setores, menu panorâmico, pochete, pausa, leve/médio/alto). **Ressalva:** capturas são do Android; o Quest pode diferir em resolução/AA — confirmar no headset.

**Onde estamos longe:**
1. **Saturação/cor:** nossa cena é saturada e "de brinquedo" (laranja/azul/verde chapados, parede de tijolo vermelho vivo). Road to Vostok é lavado/dessaturado. É a diferença mais visível de todas.
2. **Superfícies grandes:** parede e piso com textura pixelada de baixa resolução e repetição óbvia; fachada do menu é laranja chapado; asfalto é ruído. Falta albedo fotográfico com sujeira/variação e escala de tiling correta.
3. **Sombras de contato/AO:** objetos parecem flutuar (empilhadeira, caixas, paletes sem sombra de contato convincente); iluminação chapada, sem direção nem contraste quente/frio.
4. **Brancos estourados:** caminhões do menu quase brancos sem detalhe — exposição/material sem variação.
5. **Densidade de detalhe:** galpão ainda "limpo" — poucos debris, marcas no piso, etiquetas, desgaste, objetos de fundo. Road to Vostok enche com centenas de itens simples.
6. **Profundidade atmosférica:** sem fog de distância, sem poeira no feixe da doca, sem separação de planos; tudo com o mesmo contraste.
7. **Aliasing/textura tremendo:** bordas serrilhadas e textura de piso ruidosa nas capturas; MSAA/filtragem a confirmar no Quest.

**Onde já estamos perto:**
1. **Modelos 3D reconhecíveis** de logística (empilhadeira, transpalete, prateleiras, caixas, caminhão) já integrados e otimizados — a base "low/medium poly" da receita dele já existe.
2. **Composição e sinalização** do galpão por setores, legível e com função — props comunicando uso, como lá.
3. **Escopo compacto** (um galpão, não mundo aberto) — exatamente o tamanho que permite gastar em textura/luz sem estourar o Quest.
4. **Opções leve/médio/alto** já existem para escalar os efeitos novos.
5. Menu panorâmico com caminhões em movimento já dá vida; falta tratamento de cor/textura, não estrutura.

## 9. Plano de aplicação priorizado

### Fase 1 — Rápido, alto impacto, baixo risco (antes de 04/01)
Esforço estimado: 1 sessão de trabalho. Risco ao prazo: **baixo** (não toca gameplay; backup da v3 antes).
1. **Grade de cor dessaturado:** reduzir saturação global, esfriar sombras, tonemapping Filmic/ACES fixo com exposição manual, contraste moderado. Validar no profiler (linha única de render).
2. **Texturas originais com sujeira assada** nas superfícies grandes: parede do galpão, piso de concreto com marcas de pneu/óleo/faixas gastas, fachada, asfalto da doca, caixas de papelão com variação. Albedo como mapa principal, tiling em escala real, quebra de repetição com manchas grandes.
3. **Sombras de contato falsas:** blob/gradiente sob empilhadeira, transpalete, caixas, paletes, personagens; AO assado nos cantos (rodapé, base das prateleiras).
4. **Fog leve de distância + poeira** no feixe de luz da doca (partículas baratas) e halo fake nas luminárias (sem glow).
5. **MSAA 2× + foveação alta confirmadas** nas configurações do Quest; glow desligado explicitamente.
6. Corrigir brancos estourados dos caminhões (albedo com variação/sujeira leve, exposição).

### Fase 2 — Médio (depois da apresentação, ou antes só se sobrar tempo e teste)
Esforço: 1–2 sessões. Risco: **médio** (mexe em cena/luz; exige teste no headset).
1. **LightmapGI assado** do galpão (bake no PC), luz quente direcional da doca + preenchimento frio, no máx. 1 sombra dinâmica contida.
2. **Densidade de props:** dezenas de itens simples via MultiMesh em chunks (engradados, rolos, cones, etiquetas, debris, marcas), decals de piso/parede com fade.
3. **ORM empacotado + normal maps** só nos objetos de perto (mesa de conferência, leitor, pochete, mãos, caixas da missão).
4. **Áudio posicional** reforçado: passos, empilhadeira, cancela, bip, ambiente do galpão por setor.
5. LOD/visibility ranges nos props de fundo; A/B Mobile vs Compatibility **com teste real** antes de decidir.

### Fase 3 — Pesado (pós-apresentação)
Esforço: várias sessões. Risco ao prazo se feito agora: **alto** — não fazer antes de 04/01.
1. Novos modelos Hyper3D só onde a silhueta pede (usar os 40 créditos com lista aprovada pelo David), personagens com variação de roupa/textura fotográfica.
2. Ciclo de luz por turno (manhã/tarde/noite no galpão) com lightmaps alternativos — versão viável do dia/noite dele.
3. Reflexos fake no piso polido (ReflectionProbe), vidro do escritório sem refração screen-space.
4. Otimização fina com profiler no headset até 90 fps estáveis; só então considerar qualquer efeito extra.

**Exige teste real no headset:** grade de cor/exposição (conforto), MSAA/foveação (nitidez periférica), fog/poeira (não virar névoa na cara), lightmap (não escurecer demais a missão), FPS estável em onda cheia (25 caixas), orientação das mãos e leitura de textos — itens já pendentes do teste da v3.

### Comando final refinado (para o David mandar aplicar)

> Falkanonymous, aplica o upgrade visual do Itaplayse Minigame Logística seguindo o relatório em `workspace/quest-logistica/analise-road-to-vostok/RELATORIO.md`, usando o Road to Vostok só como referência de técnica, sem copiar asset, textura, modelo ou código dele. Começa pela Fase 1: grade de cor dessaturado com tonemapping fixo e exposição manual; texturas originais nossas com sujeira, desgaste e variação assados no albedo em parede, piso, fachada, asfalto e caixas; sombras de contato falsas e AO assado; fog leve de distância e poeira no feixe da doca; MSAA 2× e foveação alta no Quest, glow desligado. Nada de blur de profundidade, glow pesado, fog volumétrica ou muitas luzes dinâmicas com sombra no Quest, porque derruba o FPS e dá enjoo em VR. Mantém FPS estável no Quest 3 e o jogo rodando no realme C71, com leve/médio/alto funcionando. Não quebra missão, menu, pochete, pausa nem controles; guarda backup da v3 antes de mexer; não gasta crédito do Hyper3D sem eu aprovar a lista. Me entrega os APKs do Quest e do Android com link direto pra eu testar, e me diz o que mudou e o que preciso conferir no headset.

---

## Fontes principais

- Steam: https://store.steampowered.com/app/1963610
- Devlog do port (receita de arte, TAA, SSAO, migração): https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929
- Devlogs: https://www.patreon.com/roadtovostok/posts/godot-port-2-90960806 · https://www.patreon.com/roadtovostok/posts/nvg-filter-91913969 · https://www.patreon.com/roadtovostok/posts/public-demo-1-v3-95478791 · https://www.patreon.com/roadtovostok/posts/steam-wishlists-138127804
- Assets oficiais (non-PBR, albedo 2K): https://roadtovostok.itch.io/road-to-vostok-assets-vol1
- Site oficial: https://roadtovostok.com/ · Entrevistas: https://www.gamepressure.com/newsroom/is-road-to-vostok-finnish-stalker-indeed-we-ask-the-developer/z24c74 · https://insider-gaming.com/road-to-vostok/
- PCGamingWiki: https://pcgamingwiki.com/wiki/Road_to_Vostok
- Godot docs: https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html · https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html · https://docs.godotengine.org/en/4.0/tutorials/3d/global_illumination/using_lightmap_gi.html
- XR standalone (comunidade/mantenedor): https://forum.godotengine.org/t/performance-considerations-for-stand-alone-xr/52324
- Meta (refresh rates): https://developers.meta.com/vr/documentation/unreal/unreal-change-display-refresh-rate/?locale=en_GB
