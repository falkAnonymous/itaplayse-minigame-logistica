# Notas de programação — Godot 4.3 + OpenXR no Meta Quest 3

Referência para integrar `locomocao.gd` e `interacao.gd` no jogo de
logística em VR do David. São armadilhas conhecidas dessa combinação;
onde algo depende de teste no headset, está marcado como **testar**.

## 1. Renderer: Compatibility, sempre

- No Quest, o Godot roda com o renderer **Compatibility** (o "mobile"
  do Godot 4). **Forward+ não roda no Quest** (é Vulkan de desktop);
  se o projeto for criado com Forward+, ele até abre no PC, mas o
  build Android/Quest quebra ou fica sem os recursos.
- Consequências práticas do Compatibility:
  - Sem vários efeitos do Forward+ (ex.: SDFGI, SSR, volumetria).
    Iluminação é mais simples: planejar o visual do armazém com luz
    assada (LightmapGI funciona) ou poucos DirectionalLight/OmniLight.
  - Sombras: caras. Usar no máximo uma luz com sombra, mapa pequeno,
    ou sombra falsa (blob) embaixo das caixas. **Testar** no aparelho,
    o editor no PC engana.
  - MSAA é o antialiasing que vale no Quest (Project Settings →
    Rendering → Anti Aliasing → MSAA 3D). FXAA/TAA não têm o mesmo
    efeito aqui. MSAA 2x/4x costuma valer o custo em VR.
  - Transparência em excesso (muitos materiais alpha sobrepostos)
    derruba o FPS no Quest (overdraw). Destaque de objeto apontado e
    marcador de teleporte são pequenos, tudo bem; vidro/painel grande
    transparente, evitar.
- Texturas: importar com compressão para Android (ETC2/ASTC) e
  mipmaps ligados. Textura sem mipmap em VR "ferve" e custa banda.
- Meta de desempenho: 72 Hz é o padrão seguro no Quest 3; 90 Hz é
  possível, mas só com cena leve. Frame perdido em VR = enjoo, não
  só "lag". Mirar folga, não o limite.

## 2. Action map OpenXR padrão do Godot

Os scripts usam os nomes do action map que o próprio Godot gera
(`openxr_action_map.tres`, criado ao habilitar o OpenXR no projeto).
**Os nomes precisam bater exatamente** — errar uma letra não dá erro,
só o botão nunca responde (clássico "o trigger não funciona").

| Ação             | Tipo    | O que é no Quest                          |
| ---------------- | ------- | ----------------------------------------- |
| `trigger`        | float   | Quanto o gatilho está apertado (0–1)      |
| `trigger_click`  | bool    | Gatilho apertado até o clique             |
| `trigger_touch`  | bool    | Dedo encostado no gatilho                 |
| `grip`           | float   | Quanto o grip lateral está apertado       |
| `grip_click`     | bool    | Grip lateral apertado                     |
| `primary`        | Vector2 | Analógico (thumbstick)                    |
| `primary_click`  | bool    | Clique do analógico (apertar para baixo)  |
| `primary_touch`  | bool    | Dedo encostado no analógico               |
| `secondary`      | Vector2 | Trackpad (não existe no Quest; ignorar)   |
| `ax_button`      | bool    | A (direita) / X (esquerda)                |
| `by_button`      | bool    | B (direita) / Y (esquerda)                |
| `ax_touch`/`by_touch` | bool | Dedo encostado nos botões A/X, B/Y    |
| `menu_button`    | bool    | Menu — **reservado pelo sistema no Quest** (o botão Meta/menu do controle esquerdo abre o sistema; não conte com ele para o jogo) |
| `haptic`         | saída   | Vibração do controle                      |

Como ler cada tipo no `XRController3D`:

- Bool: sinal `button_pressed(nome)` / `button_released(nome)`, ou
  `is_button_pressed(&"trigger_click")` para consultar na hora.
- Float: `get_float(&"trigger")`.
- Vector2: `get_vector2(&"primary")`.
- Vibração: `trigger_haptic_pulse(&"haptic", frequencia, amplitude, duracao, atraso)`.

Armadilhas:

- Se o projeto foi criado **sem** o action map (arquivo apagado ou
  XR habilitado depois), os controles rastreiam a posição mas nenhum
  botão/analógico responde. Conferir em Project Settings → XR →
  OpenXR se o action map está apontado.
- `tracker` do `XRController3D` precisa ser `"left_hand"` /
  `"right_hand"`. Com tracker errado, a mão fica parada na origem.
- Pose: o `XRController3D` usa `default_pose` (grip). Para apontar
  (raio/teleporte) a direção -Z do controle é a direção natural de
  apontar; se o raio sair "torto" em relação à mão virtual, ajustar a
  rotação do nó `Raio`/modelo, não o código. **Testar** no headset.
- Analógico para frente = **Y positivo** em `get_vector2("primary")`.
  Se inverter no aparelho, usar o export `inverter_eixo_y` do
  `locomocao.gd` em vez de caçar sinal no código.
- Não usar `Input.is_action_pressed()` (Input Map comum) para os
  controles VR: são sistemas separados. Input Map serve para
  teclado/mouse em teste no PC.

## 3. Inicialização do XR (cena principal, fora destes scripts)

Os dois scripts de referência assumem que o XR já foi ligado. Na cena
principal do projeto, o padrão do Godot 4.3 é algo como:

```gdscript
var interface_xr: XRInterface = XRServer.find_interface("OpenXR")
if interface_xr and interface_xr.is_initialized():
    get_viewport().use_xr = true
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
```

(a inicialização da interface em si é feita pelo Godot conforme as
configurações de XR do projeto). Se `use_xr` não for ligado, o jogo
abre como tela plana dentro do headset — sintoma clássico de "abriu,
mas não é VR". Não mexer nisso nos scripts de locomoção/interação.

## 4. Física e ritmo (physics tick)

- **Physics tick igual à taxa do headset**: `Engine.physics_ticks_per_second`
  em 72 (ou 90, se o jogo rodar a 90). Com o padrão de 60, caixa
  segurada e movimento "tremem" em relação à cabeça, porque a física
  atualiza em ritmo diferente do render. Locomoção e interação destes
  scripts rodam no `_physics_process` justamente por isso.
- **Não mover o `XROrigin3D` com física** (CharacterBody etc. grudado
  nele): a origem é o espaço de rastreamento; quem se move dentro
  dele é o jogador de verdade. Girar/teleportar = mudar o transform
  da origem de uma vez (como o `locomocao.gd` faz), nunca empurrar
  com velocidade/colisão, senão briga com o rastreamento e enjoa.
- Caixas: `RigidBody3D` com forma simples (`BoxShape3D`), nunca
  malha de colisão detalhada (trimesh) em corpo dinâmico — lento e
  instável. Deixar `sleeping` habilitado para caixa parada não custar
  física; o `interacao.gd` acorda a caixa ao soltar.
- Caixa arremessada atravessando prateleira: é tunneling. Mitigações:
  teto de velocidade ao soltar (já no script), parede/prateleira com
  espessura de verdade na colisão, e só se precisar,
  `continuous_cd` no RigidBody (custa desempenho; ligar só nas caixas).
- Camadas combinadas (usadas pelos scripts):
  1 = mundo (chão/parede/prateleira), 2 = caixas pegáveis,
  3 = botões 3D. Raio da mão com máscara 6 (2+3), arco do teleporte
  só na camada 1. Se mudar as camadas no projeto, mudar nos scripts
  junto — máscara errada é outra causa clássica de "não pega nada".
- `RayCast3D` precisa de `enabled = true` e, para botão (`Area3D`),
  `collide_with_areas = true` (o padrão é **false** — botão invisível
  para o raio é um bug clássico). O `_ready` do `interacao.gd` reforça.

## 5. Não alocar por frame

No Quest, GC e alocação por frame aparecem como engasgo (frame
perdido). Regras para o código do jogo:

- Nada de `get_node()`/`$No` dentro de `_process`/`_physics_process`:
  guardar referência em `@onready` ou variável no `_ready`.
- Nada de criar `Material`, `Mesh`, `Array` grande ou `String`
  concatenada por frame. Os scripts reutilizam material de destaque,
  malha do arco e a consulta de raio do teleporte.
- `intersect_ray` devolve `Dictionary` novo a cada chamada — o arco
  faz até 28 chamadas por physics frame enquanto mira. É aceitável
  (só enquanto segura o botão), mas não aumentar os passos sem
  necessidade nem usar isso para outras coisas por frame.
- Evitar `print()` em loop de jogo no build final (custa e enche log).
- Texto que muda (placar, quantidade conferida): atualizar o
  `Label3D` só quando o valor muda, não todo frame.

## 6. Conforto e jogabilidade (sentado/em pé)

- O ajuste sentado (+0,45 m no botão B/Y) soma na origem; o teleporte
  e o giro preservam esse Y. Se o coordenador mudar a altura, testar
  alcançar prateleira alta e baixa sentado de verdade.
- Giro snap é o padrão confortável; giro suave enjoa parte dos
  jogadores. O script permite alternar no clique do analógico direito
  — considerar começar em snap no jogo final.
- Movimento suave + teleporte juntos é o ideal (cada um usa o que
  aguenta). Velocidade de andar baixa (2,2 m/s) ajuda no conforto.
- Recentralizar: `XRServer.center_on_hmd(...)`. Lembrar que o jogador
  também pode recentralizar pelo sistema (segurar o botão Meta);
  o jogo não deve quebrar quando isso acontece — como a locomoção é
  toda relativa à câmera, não quebra.

## 7. Teste sem headset e no headset

- Sem Quest, dá para testar a lógica (grupos, camadas, sinais) com
  uma cena de teste no PC, mas **não** o conforto, a direção do raio
  nem o sinal do analógico. Esses três só no aparelho.
- Ao testar no Quest: conferir (1) empurrar analógico esquerdo para
  frente anda para onde se olha; (2) raio da mão aponta para onde a
  mão aponta; (3) trigger pega/solta e A mira/solta o teleporte sem
  um roubar o outro; (4) B/Y sobe/desce 0,45 m; (5) FPS estável na
  cena do armazém cheia de caixas.
- Build: export Android com o preset de Quest/OpenXR do Godot 4.3;
  o modo desenvolvedor do headset do David já está habilitado e ele
  instala APK direto no aparelho (sem cabo/SideQuest), então o ciclo
  de teste é: exportar APK → instalar → testar os 5 itens acima.

## 8. Decisões dos scripts de referência (resumo p/ integração)

- Trigger livre para pegar/clicar; teleporte no A (segurar mira,
  soltar teleporta). Troca documentada no topo do `locomocao.gd`.
- Pegar caixa = `freeze` + seguir a mão com deslocamento; soltar =
  descongelar com a velocidade suavizada da mão. Estável e simples;
  a caixa segurada atravessa prateleira (limite documentado no código).
- Destaque = `material_overlay` amarelo translúcido na malha filha
  (`Malha` ou primeiro `MeshInstance3D` filho).
- Botão 3D = `Area3D` no grupo `botao_3d` com método opcional
  `ao_clicar()`; a mão também emite o sinal `botao_pressionado`.
- Nenhum `class_name` nos scripts, para não colidir com classes do
  projeto ao copiar os arquivos.
