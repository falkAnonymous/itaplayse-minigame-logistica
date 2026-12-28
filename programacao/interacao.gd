extends XRController3D
## Interação VR de referência — Godot 4.3 + OpenXR (Meta Quest 3).
##
## Anexar este script em CADA mão (XRController3D esquerdo e direito).
## Árvore esperada em cada mão:
##
##   MaoDireita            <- XRController3D, tracker = "right_hand",
##   │                        este script (interacao.gd)
##   ├── (modelo da mão/controle, opcional)
##   └── Raio              <- RayCast3D apontando para -Z
##
## Configuração do RayCast3D "Raio" na cena (o _ready também reforça
## os itens marcados com *):
##   enabled = true *
##   target_position = (0, 0, -3)   (3 m para frente; ajustado pelo export)
##   collision_mask = 6 *           (camadas 2 e 3, ver abaixo)
##   collide_with_areas = true *
##   collide_with_bodies = true *
##
## Camadas de física combinadas com o restante do jogo:
##   Camada 1 (valor 1) .... mundo: chão, paredes, prateleiras
##   Camada 2 (valor 2) .... caixas pegáveis (RigidBody3D)
##   Camada 3 (valor 4) .... botões 3D (Area3D)
## O raio da mão só enxerga as camadas 2 e 3 (máscara 2 + 4 = 6), para
## não "apontar" para a parede atrás da caixa. Caixa: collision_layer
## = 2, collision_mask = 1 + 2 = 3 (bate no mundo e em outras caixas).
## Botão: collision_layer = 4, collision_mask = 0, monitoring = false
## (ele não precisa detectar nada; quem detecta é o raio da mão).
##
## Convenções para os objetos interagíveis:
##   Caixa  -> RigidBody3D no grupo "pegavel", com um MeshInstance3D
##             filho (de preferência chamado "Malha") para o destaque.
##   Botão  -> Area3D no grupo "botao_3d", com MeshInstance3D filho e,
##             opcionalmente, um método ao_clicar() no script dele:
##
##                 extends Area3D
##                 signal clicado
##                 func ao_clicar() -> void:
##                     clicado.emit()
##
## Controles:
##   Apontar ................ destaca caixa/botão (contorno amarelo)
##   Apertar o trigger ...... pega a caixa apontada / clica no botão
##   Soltar o trigger ....... solta a caixa, com a velocidade da mão
##                            (dá para arremessar de leve; o fator é
##                            configurável e tem teto de velocidade)

signal pegou(corpo: RigidBody3D)
signal soltou(corpo: RigidBody3D)
signal botao_pressionado(botao: Area3D)

## Ação do action map OpenXR que pega/clica. "trigger_click" é o
## apertar do gatilho. Se o teleporte for para o trigger no projeto
## final, troque aqui para "grip_click" (apertar o grip lateral).
@export var acao_pegar: StringName = &"trigger_click"

## Comprimento do raio de apontar, em metros. Vale para destacar e
## para clicar em botões (botão de conferência pode ficar longe).
@export var alcance_raio: float = 3.0

## Distância máxima para PEGAR uma caixa, em metros. Maior que o
## alcance do braço de propósito: jogando sentado, nem toda caixa da
## prateleira está ao alcance da mão de verdade. A caixa mantém a
## distância/ângulo em que foi pega (não "pula" para a mão), o que
## funciona bem para caixa grande de logística.
@export var alcance_pegar: float = 2.5

## Multiplicador da velocidade da mão ao soltar. 1.0 = solta natural;
## menor deixa o arremesso mais fraco/controlado.
@export var fator_arremesso: float = 1.0

## Teto da velocidade ao soltar, em m/s. Evita a caixa sair voando
## pelo armazém num movimento brusco (e atravessar a prateleira).
@export var velocidade_maxima_soltar: float = 6.0

@onready var raio: RayCast3D = $Raio

var _apontado: Node3D = null
var _malha_destacada: MeshInstance3D = null
var _segurado: RigidBody3D = null
# Posição/rotação da caixa em relação à mão no momento de pegar.
var _deslocamento_pegar: Transform3D = Transform3D.IDENTITY
var _posicao_anterior: Vector3 = Vector3.ZERO
var _velocidade_mao: Vector3 = Vector3.ZERO
var _material_destaque: StandardMaterial3D


func _ready() -> void:
	if raio == null:
		push_error("interacao.gd: falta o RayCast3D filho chamado 'Raio' nesta mão.")
		return

	raio.enabled = true
	raio.target_position = Vector3(0.0, 0.0, -alcance_raio)
	raio.collision_mask = 0b110 # camadas 2 (caixas) e 3 (botões)
	raio.collide_with_areas = true
	raio.collide_with_bodies = true

	# Sinais do XRController3D com o nome da ação do action map.
	button_pressed.connect(_on_botao_pressionado)
	button_released.connect(_on_botao_solto)

	# Material de destaque reutilizado: uma camada por cima da malha
	# (material_overlay), sem tocar no material original da caixa.
	_material_destaque = StandardMaterial3D.new()
	_material_destaque.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_destaque.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material_destaque.albedo_color = Color(1.0, 0.85, 0.2, 0.35)

	_posicao_anterior = global_position


func _physics_process(delta: float) -> void:
	# Velocidade da mão, suavizada, para soltar a caixa com física.
	# Sem suavizar, um único frame ruidoso do rastreamento vira um
	# arremesso maluco.
	if delta > 0.0:
		var velocidade_instantanea: Vector3 = (global_position - _posicao_anterior) / delta
		_velocidade_mao = _velocidade_mao.lerp(velocidade_instantanea, 0.5)
	_posicao_anterior = global_position

	if _segurado != null:
		if not is_instance_valid(_segurado):
			_segurado = null # a caixa foi removida da cena segurando
			return
		# A caixa segue a mão mantendo o deslocamento de quando foi
		# pega. Ela está congelada (freeze), então quem manda na
		# posição é este código, não a física.
		# Limite conhecido: assim a caixa atravessa prateleira/parede
		# se a mão atravessar. Para um jogo de conferência de estoque
		# isso costuma ser aceitável e é muito mais estável do que
		# arrastar por junta física (que treme e enrosca). Se um dia
		# precisar de colisão segurando, o caminho é mover com
		# velocidade (linear_velocity proporcional ao erro) em vez de
		# cravar o transform — testar bem antes de trocar.
		_segurado.global_transform = global_transform * _deslocamento_pegar
		return # segurando: não destaca outra coisa

	_atualizar_apontado()


# ------------------------------------------------------------------ apontar

func _atualizar_apontado() -> void:
	if raio == null or not raio.is_colliding():
		_definir_apontado(null)
		return

	var colisor: Node3D = raio.get_collider() as Node3D
	if colisor == null:
		_definir_apontado(null)
		return
	if not (colisor.is_in_group(&"pegavel") or colisor.is_in_group(&"botao_3d")):
		_definir_apontado(null)
		return
	_definir_apontado(colisor)


func _definir_apontado(novo: Node3D) -> void:
	if novo == _apontado:
		return
	# Apaga o destaque anterior. is_instance_valid protege o caso de o
	# objeto ter sido removido da cena enquanto estava apontado.
	# Ressalva: se as DUAS mãos apontarem para a mesma caixa, uma pode
	# apagar o destaque da outra. É só visual; se incomodar, o jogo
	# final pode contar quantas mãos apontam para cada objeto.
	if _malha_destacada != null and is_instance_valid(_malha_destacada):
		_malha_destacada.material_overlay = null
	_apontado = novo
	_malha_destacada = _procurar_malha(novo)
	if _malha_destacada != null:
		_malha_destacada.material_overlay = _material_destaque


func _procurar_malha(no: Node3D) -> MeshInstance3D:
	if no == null:
		return null
	var nomeada: MeshInstance3D = no.get_node_or_null("Malha") as MeshInstance3D
	if nomeada != null:
		return nomeada
	for filho in no.get_children():
		if filho is MeshInstance3D:
			return filho as MeshInstance3D
	return null


# ------------------------------------------------------------------- botões

func _on_botao_pressionado(nome: StringName) -> void:
	if nome != acao_pegar or _apontado == null or _segurado != null:
		return

	if _apontado.is_in_group(&"botao_3d"):
		_clicar_botao(_apontado as Area3D)
	elif _apontado is RigidBody3D and _apontado.is_in_group(&"pegavel"):
		# Botão clica de longe; caixa só pega dentro do alcance.
		var distancia: float = global_position.distance_to(raio.get_collision_point())
		if raio.is_colliding() and distancia <= alcance_pegar:
			_pegar(_apontado as RigidBody3D)


func _on_botao_solto(nome: StringName) -> void:
	if nome == acao_pegar and _segurado != null:
		_soltar()


func _clicar_botao(botao: Area3D) -> void:
	if botao == null:
		return
	# O botão decide o que faz: se o script dele tiver ao_clicar(),
	# chamamos; além disso emitimos o sinal para quem quiser ouvir
	# (ex.: o sistema de conferência da nota fiscal).
	if botao.has_method(&"ao_clicar"):
		botao.call(&"ao_clicar")
	botao_pressionado.emit(botao)
	_vibrar(0.6, 0.04)


# -------------------------------------------------------------- pegar/soltar

func _pegar(corpo: RigidBody3D) -> void:
	# Impede as duas mãos de pegarem a mesma caixa ao mesmo tempo.
	if corpo.has_meta(&"segurado_por"):
		return
	corpo.set_meta(&"segurado_por", self)

	_segurado = corpo
	_deslocamento_pegar = global_transform.affine_inverse() * corpo.global_transform
	_definir_apontado(null) # tira o destaque enquanto segura

	corpo.freeze = true
	corpo.linear_velocity = Vector3.ZERO
	corpo.angular_velocity = Vector3.ZERO
	# O próprio raio não pode mais acertar a caixa segurada.
	raio.add_exception(corpo)

	pegou.emit(corpo)
	_vibrar(0.5, 0.05)


func _soltar() -> void:
	var corpo: RigidBody3D = _segurado
	_segurado = null
	if corpo == null or not is_instance_valid(corpo):
		return

	raio.remove_exception(corpo)
	corpo.remove_meta(&"segurado_por")
	corpo.freeze = false
	corpo.sleeping = false # garante que a física volta a agir nela

	var velocidade: Vector3 = _velocidade_mao * fator_arremesso
	if velocidade.length() > velocidade_maxima_soltar:
		velocidade = velocidade.normalized() * velocidade_maxima_soltar
	corpo.linear_velocity = velocidade
	# Sem giro ao soltar: caixa de mercadoria não precisa sair rodando,
	# e giro herdado do rastreamento costuma ser ruído.
	corpo.angular_velocity = Vector3.ZERO

	soltou.emit(corpo)


## Para o coordenador: força soltar o que estiver segurando
## (ex.: ao teleportar, abrir menu ou reiniciar a conferência).
func soltar_se_segurando() -> void:
	if _segurado != null:
		_soltar()


## True se esta mão está segurando alguma caixa.
func esta_segurando() -> bool:
	return _segurado != null


func _vibrar(amplitude: float, duracao_segundos: float) -> void:
	# "haptic" é a ação de vibração do action map padrão.
	# trigger_haptic_pulse(ação, frequência Hz, amplitude 0–1,
	# duração em segundos, atraso em segundos).
	trigger_haptic_pulse(&"haptic", 100.0, amplitude, duracao_segundos, 0.0)
