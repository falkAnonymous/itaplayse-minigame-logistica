extends XROrigin3D
## Locomoção VR de referência — Godot 4.3 + OpenXR (Meta Quest 3).
##
## Anexar este script ao nó XROrigin3D. Árvore esperada:
##
##   XROrigin3D            <- este script (locomocao.gd)
##   ├── XRCamera3D
##   ├── MaoEsquerda       <- XRController3D, tracker = "left_hand"
##   └── MaoDireita        <- XRController3D, tracker = "right_hand"
##
## Os nomes dos nós podem ser outros no projeto final: basta ajustar os
## três @onready abaixo. O arco e o marcador do teleporte são criados
## por código no _ready(), então não precisam existir na cena.
##
## Controles (nomes de ação do action map OpenXR padrão do Godot):
##   Analógico esquerdo ("primary") ...... mover (relativo ao olhar)
##   Analógico direito  ("primary", eixo X) girar (suave ou snap)
##   Segurar A, mão direita ("ax_button")  mirar o teleporte (arco)
##   Soltar A ............................ teleportar para o marcador
##   B (direita) ou Y (esquerda) ("by_button") alternar sentado/em pé
##   Clique do analógico esquerdo ("primary_click") recentralizar
##   Clique do analógico direito ("primary_click")  alternar giro suave/snap
##
## Atenção: o trigger NÃO é usado aqui de propósito — ele fica livre
## para pegar caixas e clicar em botões (ver interacao.gd). Se o
## coordenador preferir teleporte no trigger, é só trocar "ax_button"
## por "trigger_click" nos dois callbacks de botão, e mudar a ação de
## pegar no interacao.gd para "grip_click", para não conflitar.

## Velocidade do movimento suave, em metros por segundo.
## Para um jogo de logística em armazém, 2.0–2.5 m/s é confortável;
## acima de ~3 m/s aumenta o enjoo em quem não está acostumado.
@export var velocidade_movimento: float = 2.2

## Zona morta dos analógicos (0.0–1.0). Abaixo disso, ignora a entrada.
## Evita o personagem "andando sozinho" com o analógico gasto/solto.
@export var zona_morta: float = 0.2

## 0 = giro suave, 1 = giro snap (saltos de ângulo fixo, mais confortável).
@export_enum("Suave", "Snap") var modo_giro: int = 0

## Velocidade do giro suave, em graus por segundo.
@export var velocidade_giro_graus: float = 90.0

## Ângulo de cada salto no modo snap, em graus.
@export var angulo_snap_graus: float = 30.0

## Quanto o analógico direito precisa ser empurrado para disparar o snap.
@export var limiar_snap: float = 0.7

## Altura extra somada à origem no modo sentado, em metros.
## Quem joga sentado fica ~0.45 m abaixo da altura de pé; somar esse
## valor faz a câmera virtual ficar na altura de quem está em pé,
## para alcançar prateleiras e balcões sem precisar levantar.
@export var altura_sentado: float = 0.45

## Distância máxima (horizontal) aceita para o teleporte, em metros.
@export var distancia_maxima_teleporte: float = 8.0

## Velocidade inicial do arco de teleporte, em metros por segundo.
@export var velocidade_arco: float = 6.0

## Gravidade usada só para desenhar a curva do arco (não é a do jogo).
@export var gravidade_arco: float = 9.8

## Camada de colisão (bitmask) que o arco enxerga. 1 = camada 1.
## Deixe o chão/piso do armazém na camada 1 e caixas/botões em outras
## camadas, para o arco não "pousar" em cima de uma caixa.
@export_flags_3d_physics var mascara_teleporte: int = 1

## Se no headset o movimento sair invertido (empurrar para frente e
## andar para trás), ligue isto em vez de mexer no código. No action
## map padrão do Godot, empurrar o analógico para frente dá Y positivo
## em get_vector2("primary"), e o código abaixo já trata isso.
@export var inverter_eixo_y: bool = false

@onready var camera: XRCamera3D = $XRCamera3D
@onready var mao_esquerda: XRController3D = $MaoEsquerda
@onready var mao_direita: XRController3D = $MaoDireita

var _sentado: bool = false
var _altura_base_y: float = 0.0
var _mirando_teleporte: bool = false
var _destino_teleporte: Vector3 = Vector3.ZERO
var _destino_valido: bool = false
var _snap_pronto: bool = true

# Arco e marcador do teleporte (criados no _ready, reutilizados sempre;
# nada de criar Mesh/Material por frame — ver NOTAS_PROGRAMACAO.md).
var _arco: MeshInstance3D
var _malha_arco: ImmediateMesh
var _material_arco: StandardMaterial3D
var _marcador: MeshInstance3D
# Consulta de raio reutilizável para os segmentos do arco.
var _consulta_arco: PhysicsRayQueryParameters3D


func _ready() -> void:
	# A altura Y inicial da origem é a referência do "chão" do jogador.
	# Normalmente a origem fica em Y = 0. Guardamos para reaplicar
	# depois do teleporte e ao alternar sentado/em pé.
	_altura_base_y = global_position.y

	if camera == null or mao_esquerda == null or mao_direita == null:
		push_error("locomocao.gd: faltam XRCamera3D/MaoEsquerda/MaoDireita como filhos do XROrigin3D.")
		return

	# button_pressed/button_released são sinais do XRController3D e
	# recebem o nome da ação (StringName) do action map OpenXR.
	# O .bind(true/false) diz de qual mão veio o botão.
	mao_direita.button_pressed.connect(_on_botao_pressionado.bind(true))
	mao_direita.button_released.connect(_on_botao_solto.bind(true))
	mao_esquerda.button_pressed.connect(_on_botao_pressionado.bind(false))
	mao_esquerda.button_released.connect(_on_botao_solto.bind(false))

	_criar_arco_e_marcador()

	_consulta_arco = PhysicsRayQueryParameters3D.new()
	_consulta_arco.collision_mask = mascara_teleporte
	_consulta_arco.collide_with_areas = false
	_consulta_arco.collide_with_bodies = true


func _physics_process(delta: float) -> void:
	# Locomoção no _physics_process (e não no _process) para andar no
	# mesmo ritmo da física e não tremer em relação às caixas.
	# Ideal: physics tick igual à taxa do headset (72 ou 90 Hz).
	if camera == null or mao_esquerda == null or mao_direita == null:
		return
	_mover(delta)
	_girar(delta)
	if _mirando_teleporte:
		_atualizar_arco()


# ---------------------------------------------------------------- movimento

func _mover(delta: float) -> void:
	# get_vector2 devolve o Vector2 da ação "primary" (o analógico).
	var entrada: Vector2 = mao_esquerda.get_vector2(&"primary")
	if entrada.length() < zona_morta:
		return
	entrada = entrada.limit_length(1.0)

	# Direção relativa ao olhar, achatada no plano do chão: olhar para
	# baixo (para conferir uma caixa) não pode fazer andar para baixo.
	var frente: Vector3 = -camera.global_transform.basis.z
	frente.y = 0.0
	var direita: Vector3 = camera.global_transform.basis.x
	direita.y = 0.0
	if frente.length() < 0.001 or direita.length() < 0.001:
		return # câmera olhando reto para cima/baixo; sem direção segura
	frente = frente.normalized()
	direita = direita.normalized()

	# Empurrar o analógico para frente = Y positivo = andar para frente.
	var eixo_y: float = (-entrada.y) if inverter_eixo_y else entrada.y
	var direcao: Vector3 = direita * entrada.x + frente * eixo_y
	if direcao.length() > 1.0:
		direcao = direcao.normalized()

	# Referência simples: move a origem direto, sem colisão do corpo.
	# Ou seja, atravessa parede/prateleira. Se o projeto final quiser
	# colisão, o caminho é um CharacterBody3D separado seguindo a
	# câmera — não coloque colisão no XROrigin3D (ele é o espaço de
	# rastreamento; brigar com ele causa tremedeira e enjoo).
	global_position += direcao * velocidade_movimento * delta
	global_position.y = _y_da_origem()


# --------------------------------------------------------------------- giro

func _girar(delta: float) -> void:
	var eixo_x: float = mao_direita.get_vector2(&"primary").x

	if modo_giro == 1:
		# Snap: um salto por empurrão. Só rearma quando o analógico
		# volta para perto do centro, senão segurando ele giraria sem parar.
		if absf(eixo_x) < 0.3:
			_snap_pronto = true
		elif _snap_pronto and absf(eixo_x) > limiar_snap:
			_snap_pronto = false
			# Empurrar para a direita (X positivo) gira para a direita,
			# que em torno do eixo Y é ângulo negativo.
			_girar_em_torno_da_camera(-signf(eixo_x) * deg_to_rad(angulo_snap_graus))
	else:
		if absf(eixo_x) < zona_morta:
			return
		var angulo: float = -eixo_x * deg_to_rad(velocidade_giro_graus) * delta
		_girar_em_torno_da_camera(angulo)


func _girar_em_torno_da_camera(angulo: float) -> void:
	# Gira a origem em torno da posição da câmera (do jogador), e não
	# em torno do centro do espaço de rastreamento. Sem isso, se o
	# jogador estiver a 1 m do centro da sala, girar o joga de lado.
	var pivo: Vector3 = camera.global_position
	pivo.y = global_position.y
	var deslocamento: Vector3 = global_position - pivo
	deslocamento.y = 0.0
	var deslocamento_girado: Vector3 = Basis(Vector3.UP, angulo) * deslocamento
	rotate_y(angulo)
	global_position = pivo + deslocamento_girado
	global_position.y = _y_da_origem()


# ------------------------------------------------------------------- botões

func _on_botao_pressionado(nome: StringName, eh_mao_direita: bool) -> void:
	# No controle direito: ax_button = A, by_button = B.
	# No controle esquerdo: ax_button = X, by_button = Y.
	if nome == &"by_button":
		alternar_sentado()
	elif nome == &"ax_button" and eh_mao_direita:
		_mirando_teleporte = true
		_destino_valido = false
	elif nome == &"primary_click":
		if eh_mao_direita:
			modo_giro = 1 - modo_giro # alterna suave/snap
		else:
			recentralizar()


func _on_botao_solto(nome: StringName, eh_mao_direita: bool) -> void:
	if nome == &"ax_button" and eh_mao_direita and _mirando_teleporte:
		_mirando_teleporte = false
		_arco.visible = false
		_marcador.visible = false
		if _destino_valido:
			_teleportar(_destino_teleporte)


## Alterna entre em pé e sentado (+altura_sentado na origem).
func alternar_sentado() -> void:
	_sentado = not _sentado
	global_position.y = _y_da_origem()


## Recentraliza o jogador: o olhar atual vira "para frente" e a
## posição volta ao centro do espaço de rastreamento.
## RESET_BUT_KEEP_TILT mantém a inclinação da cabeça; o segundo
## parâmetro (keep_height) mantém a altura atual, para não desfazer
## o ajuste de sentado.
func recentralizar() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _y_da_origem() -> float:
	return _altura_base_y + (altura_sentado if _sentado else 0.0)


# ---------------------------------------------------------------- teleporte

func _criar_arco_e_marcador() -> void:
	_material_arco = StandardMaterial3D.new()
	_material_arco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_arco.albedo_color = Color(0.2, 1.0, 0.4)
	# Desenhar por cima das caixas ajuda a enxergar onde vai pousar.
	_material_arco.no_depth_test = true

	_malha_arco = ImmediateMesh.new()
	_arco = MeshInstance3D.new()
	_arco.mesh = _malha_arco
	_arco.material_override = _material_arco
	_arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# top_level: os vértices do arco são escritos em coordenadas
	# globais; sem isso, mover a origem moveria o arco junto.
	_arco.top_level = true
	_arco.visible = false
	add_child(_arco)
	# Nota: linha de 1 px é fina no Quest. Funciona como referência,
	# mas no visual final vale trocar por uma fita/tubo fino ou por
	# esferinhas ao longo da curva. A matemática do arco não muda.

	var material_marcador := StandardMaterial3D.new()
	material_marcador.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_marcador.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_marcador.albedo_color = Color(0.2, 1.0, 0.4, 0.6)

	var disco := CylinderMesh.new()
	disco.top_radius = 0.35
	disco.bottom_radius = 0.35
	disco.height = 0.02
	disco.radial_segments = 24

	_marcador = MeshInstance3D.new()
	_marcador.mesh = disco
	_marcador.material_override = material_marcador
	_marcador.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marcador.top_level = true
	_marcador.visible = false
	add_child(_marcador)


func _atualizar_arco() -> void:
	# Arco balístico simples: parte da mão direita, na direção que o
	# controle aponta (-Z do controle), e cai com a gravidade do arco.
	# Cada segmento é testado com um raio de física; o primeiro acerto
	# é o ponto de pouso, se for chão (normal apontando para cima).
	var origem: Vector3 = mao_direita.global_position
	var direcao: Vector3 = -mao_direita.global_transform.basis.z.normalized()
	var velocidade: Vector3 = direcao * velocidade_arco
	var ponto: Vector3 = origem
	var passo_tempo: float = 0.06
	var estado: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	_destino_valido = false
	_malha_arco.clear_surfaces()
	_malha_arco.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	_malha_arco.surface_add_vertex(ponto)

	for _passo in 28: # 28 passos x 0,06 s ≈ 1,7 s de voo do arco
		velocidade += Vector3.DOWN * gravidade_arco * passo_tempo
		var proximo: Vector3 = ponto + velocidade * passo_tempo

		_consulta_arco.from = ponto
		_consulta_arco.to = proximo
		var resultado: Dictionary = estado.intersect_ray(_consulta_arco)

		if not resultado.is_empty():
			var posicao_acerto: Vector3 = resultado["position"]
			var normal_acerto: Vector3 = resultado["normal"]
			_malha_arco.surface_add_vertex(posicao_acerto)

			var distancia_horizontal: float = Vector2(
				posicao_acerto.x - camera.global_position.x,
				posicao_acerto.z - camera.global_position.z
			).length()
			# Só aceita chão de verdade (normal quase para cima) e
			# dentro da distância máxima. Parede/prateleira não vale.
			if normal_acerto.y > 0.7 and distancia_horizontal <= distancia_maxima_teleporte:
				_destino_teleporte = posicao_acerto
				_destino_valido = true
			break

		ponto = proximo
		_malha_arco.surface_add_vertex(ponto)
		if ponto.y < _altura_base_y - 1.0:
			break # caiu abaixo do chão sem acertar nada (fora do mapa)

	_malha_arco.surface_end()
	_arco.visible = true
	# Verde = pode teleportar; vermelho = destino inválido.
	_material_arco.albedo_color = Color(0.2, 1.0, 0.4) if _destino_valido else Color(1.0, 0.25, 0.2)
	_marcador.visible = _destino_valido
	if _destino_valido:
		_marcador.global_position = _destino_teleporte + Vector3.UP * 0.02


func _teleportar(destino: Vector3) -> void:
	# Move a origem para que a CÂMERA (o jogador) pouse no destino,
	# e não o centro do espaço de rastreamento. Sem isso, o pouso
	# fica deslocado pelo quanto o jogador andou dentro da sala.
	var deslocamento: Vector3 = destino - camera.global_position
	deslocamento.y = 0.0
	global_position += deslocamento
	global_position.y = _y_da_origem()
