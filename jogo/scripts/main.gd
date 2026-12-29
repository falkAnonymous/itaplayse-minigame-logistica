extends Node3D
## Itaplayse Minigame Logística — jogo VR em português para Meta Quest 3.
## Fluxo: falar com o entregador -> conferir nota fiscal -> conferir mercadoria
## (separar divergências) -> lançamento no sistema -> guardar/reabastecer.
## Locomoção: analógico esquerdo + teleporte (botão A) + giro no analógico direito.
## Sentado/em pé: botão B (direito) ou Y (esquerdo) ajusta a altura.

const COR_CHAO := Color("#3a4149")
const COR_PAREDE := Color("#2e4a5a")
const COR_AMARELO := Color("#f2c230")
const COR_AZUL := Color("#2470c8")
const COR_BAU := Color("#e8edf2")
const COR_PAPELAO := Color("#c89b6a")
const COR_TEAL := Color("#1f9e8f")
const COR_LARANJA := Color("#e07b2a")
const COR_VERMELHO := Color("#d93a2b")
const COR_VERDE := Color("#2fbf71")
const COR_PAINEL := Color("#10222e")
const COR_TEXTO := Color("#eaf6ff")

var origem: XROrigin3D
var camera: XRCamera3D
var mao_esq: XRController3D
var mao_dir: XRController3D
var raio_esq: MeshInstance3D
var raio_dir: MeshInstance3D
var marcador_teleporte: MeshInstance3D
var rotulo_objetivo: Label3D
var rotulo_dica: Label3D
var painel_abertura: Node3D
var painel_menu: Node3D
var painel_opcoes: Node3D
var painel_sobre: Node3D
var painel_tutorial: Node3D
var painel_projecao: Node3D
var rotulo_projecao: Label3D
var sprite_qr: Sprite3D
var rotulo_opcoes: Label3D
var rotulo_tutorial: Label3D
var personagem: Node3D
var braco_esq: Node3D
var braco_dir: Node3D
var tempo_anim := 0.0
var volume_nivel := 1  # 0 baixo, 1 médio, 2 alto
var grafico_nivel := 1  # 0 leve, 1 médio, 2 alto
var passthrough_ligado := false
var tutorial_pagina := 0
var tutorial_apresentacao := false
# Modo projeção/espectador (sala de aula): servidor HTTP local no próprio
# Quest; o computador do projetor abre o endereço no navegador, sem login.
var projecao_ligada := false
var servidor_projecao: TCPServer = null
var clientes_projecao: Array = []  # {peer, tipo: "pagina"|"stream"|"aguardando"}
var tempo_captura := 0.0
const PORTA_PROJECAO := 8080
var painel_nota: Node3D
var painel_terminal: Node3D
var painel_final: Node3D
var rotulo_nota: Label3D
var rotulo_terminal: Label3D
var rotulo_final: Label3D
var rotulo_dialogo: Label3D
# v2: cena viva (entregador anda, cancela, caminhão entra de ré, descarga)
var caminhao: Node3D
var rodas: Array = []
var entregador: Node3D
var ent_braco_esq: Node3D
var ent_braco_dir: Node3D
var ent_perna_esq: Node3D
var ent_perna_dir: Node3D
var cancela: Node3D
var alavanca: Node3D
var caminhando := false
var caminhao_andando := false
var animando := false
var botoes_lancamento := {}
var lancados := {}
var botao_confirmar: Node3D
var dedos := {}  # mão -> lista de pivôs dos dedos (luva de funcionário)

var etapa := 0  # 0 menu, 1 entregador, 2 nota, 7 autorizar, 8 animação, 3 mercadoria, 4 lançamento, 5 guardar, 6 fim
var modo_apresentacao := false
var pontos := 0
var erros := 0
var acertos := 0
var tempo_inicio := 0.0
var sentado := false
var altura_extra := 0.0

var caixas: Array = []        # dicionários com nó, produto, divergente, estado
var caixa_segurada: Dictionary = {}
var mao_segurando: XRController3D = null
var apontado: Area3D = null
var giro_cooldown := 0.0
var jogadores_audio: Array = []
var indice_audio := 0

const PRODUTOS_OK := [
	{"nome": "Arroz 5 kg", "cor": Color("#f5f0e1")},
	{"nome": "Feijão 1 kg", "cor": Color("#8a5a3b")},
	{"nome": "Leite 1 L", "cor": Color("#7ec8f7")},
	{"nome": "Café 500 g", "cor": Color("#5b3a29")},
	{"nome": "Açúcar 1 kg", "cor": Color("#ffd9ec")},
]
const PRODUTOS_DIVERGENTES := [
	{"nome": "Sabão em pó", "cor": Color("#b388ff"), "motivo": "não consta na nota fiscal"},
	{"nome": "Leite 1 L (amassado)", "cor": Color("#4a7a99"), "motivo": "caixa avariada"},
]

# Zonas de entrega (centro e meia-extensão no plano XZ)
const ZONA_CONFERENCIA := {"centro": Vector3(0.0, 0.0, -1.5), "raio": 1.05}
const ZONA_DIVERGENCIA := {"centro": Vector3(-3.1, 0.0, -0.4), "raio": 0.85}
var prateleiras := {}  # nome do produto -> posição do vão


func _ready() -> void:
	_iniciar_xr()
	_montar_jogador()
	_montar_cenario()
	_montar_personagem()
	_montar_paineis()
	_montar_audio()
	_mostrar_abertura()


func _iniciar_xr() -> void:
	var interface_xr := XRServer.find_interface("OpenXR")
	if interface_xr and interface_xr.initialize():
		get_viewport().use_xr = true
		print("OpenXR iniciado.")
	else:
		print("OpenXR não disponível; modo de teste sem headset.")


# ---------------------------------------------------------------- construção
func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.9
	return m


func _material_textura(caminho: String, repeticao := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(caminho):
		m.albedo_texture = load(caminho)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale = repeticao
	m.roughness = 0.92
	return m


func _caixa_mesh(pai: Node, pos: Vector3, tam: Vector3, cor: Color, nome := "CaixaMesh", textura := "", repeticao := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tam
	mesh.material = _material_textura(textura, repeticao) if textura != "" else _material(cor)
	mi.mesh = mesh
	mi.position = pos
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node, pos: Vector3, raio: float, altura: float, cor: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio
	mesh.bottom_radius = raio
	mesh.height = altura
	mesh.radial_segments = 14
	mesh.material = _material(cor)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	pai.add_child(mi)
	return mi


func _esfera(pai: Node, pos: Vector3, raio: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh.material = _material(cor)
	mi.mesh = mesh
	mi.position = pos
	pai.add_child(mi)
	return mi


func _rotulo(pai: Node, texto: String, pos: Vector3, tamanho := 64, cor := COR_TEXTO, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tamanho
	l.pixel_size = 0.0022
	l.modulate = cor
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.position = pos
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	pai.add_child(l)
	return l


func _area_interativa(pai: Node, pos: Vector3, tam: Vector3, tipo: String, id: String) -> Area3D:
	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 2
	area.collision_mask = 0
	area.set_meta("tipo", tipo)
	area.set_meta("id", id)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tam
	forma.shape = caixa
	area.add_child(forma)
	pai.add_child(area)
	return area


func _botao(pai: Node, texto: String, pos: Vector3, id: String, cor := COR_TEAL, largura := 1.15) -> Node3D:
	var no := Node3D.new()
	no.position = pos
	pai.add_child(no)
	_caixa_mesh(no, Vector3.ZERO, Vector3(largura, 0.24, 0.06), cor)
	_rotulo(no, texto, Vector3(0, 0, 0.05), 54, Color.WHITE, false)
	_area_interativa(no, Vector3.ZERO, Vector3(largura, 0.3, 0.22), "botao", id)
	return no


func _montar_jogador() -> void:
	origem = XROrigin3D.new()
	origem.position = Vector3(0, 0, 3.1)
	add_child(origem)
	camera = XRCamera3D.new()
	camera.position = Vector3(0, 1.6, 0)
	origem.add_child(camera)
	mao_esq = _montar_mao("left_hand")
	mao_dir = _montar_mao("right_hand")
	raio_esq = _montar_raio(mao_esq)
	raio_dir = _montar_raio(mao_dir)
	# Objetivo preso à câmera (parte de baixo do campo de visão)
	rotulo_objetivo = _rotulo(camera, "", Vector3(0, -0.34, -1.15), 46, Color("#ffe082"), false)
	rotulo_dica = _rotulo(camera, "", Vector3(0, -0.46, -1.15), 36, COR_TEXTO, false)
	# Marcador de teleporte
	marcador_teleporte = _cilindro(self, Vector3(0, -10, 0), 0.32, 0.03, COR_VERDE)
	marcador_teleporte.visible = false


func _montar_mao(tracker: String) -> XRController3D:
	# Mãozinha de funcionário com luva de trabalho (sem mostrar o controle).
	var mao := XRController3D.new()
	mao.tracker = tracker
	origem.add_child(mao)
	var esquerda := tracker == "left_hand"
	var sinal := -1.0 if esquerda else 1.0
	var luva := Color("#f2c230")       # luva amarela de operação
	var palma_cor := Color("#e0a81e")
	var punho := Color("#1f9e8f")      # punho/manga do uniforme (identidade própria)
	# Manga/punho atrás da mão
	_caixa_mesh(mao, Vector3(0, -0.01, 0.13), Vector3(0.11, 0.11, 0.16), punho)
	_caixa_mesh(mao, Vector3(0, -0.01, 0.045), Vector3(0.105, 0.105, 0.05), Color("#10222e"))
	# Palma
	_caixa_mesh(mao, Vector3(0, 0, -0.03), Vector3(0.095, 0.045, 0.13), palma_cor)
	_caixa_mesh(mao, Vector3(0, 0.028, -0.03), Vector3(0.1, 0.02, 0.13), luva)
	# Dedos articulados (fecham ao apertar o gatilho)
	var lista: Array = []
	for i in range(4):
		var x := -0.036 + float(i) * 0.024
		var dedo := Node3D.new()
		dedo.position = Vector3(x, 0.005, -0.095)
		mao.add_child(dedo)
		_caixa_mesh(dedo, Vector3(0, 0, -0.032), Vector3(0.021, 0.032, 0.07), luva)
		_caixa_mesh(dedo, Vector3(0, -0.004, -0.075), Vector3(0.02, 0.028, 0.035), palma_cor)
		lista.append(dedo)
	# Polegar do lado interno
	var polegar := Node3D.new()
	polegar.position = Vector3(-sinal * 0.055, -0.01, -0.045)
	polegar.rotation_degrees = Vector3(0, sinal * 38, 0)
	mao.add_child(polegar)
	_caixa_mesh(polegar, Vector3(0, 0, -0.035), Vector3(0.024, 0.034, 0.075), luva)
	lista.append(polegar)
	dedos[mao] = lista
	mao.button_pressed.connect(_ao_apertar_botao.bind(mao))
	mao.button_released.connect(_ao_soltar_botao.bind(mao))
	return mao


func _fechar_mao(mao: XRController3D, fechada: bool) -> void:
	if not dedos.has(mao):
		return
	for dedo in dedos[mao]:
		var tw := create_tween()
		tw.tween_property(dedo, "rotation_degrees:x", -72.0 if fechada else 0.0, 0.13)


func _montar_raio(mao: XRController3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.004
	mesh.bottom_radius = 0.004
	mesh.height = 1.0
	mesh.radial_segments = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	mi.mesh = mesh
	mi.rotation_degrees = Vector3(90, 0, 0)
	mi.position = Vector3(0, 0, -0.5)
	mao.add_child(mi)
	return mi


func _montar_cenario() -> void:
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, -30, 0)
	luz.light_energy = 1.1
	luz.shadow_enabled = false
	add_child(luz)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#87b5d6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfd8e3")
	env.ambient_light_energy = 0.85
	ambiente.environment = env
	add_child(ambiente)

	# Chão da doca + faixa de segurança
	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	chao.collision_mask = 0
	add_child(chao)
	var forma_chao := CollisionShape3D.new()
	var caixa_chao := BoxShape3D.new()
	caixa_chao.size = Vector3(12, 0.1, 12)
	forma_chao.shape = caixa_chao
	forma_chao.position = Vector3(0, -0.05, 0)
	chao.add_child(forma_chao)
	_caixa_mesh(self, Vector3(0, -0.05, 0), Vector3(16, 0.1, 22), COR_CHAO, "Chao", "res://texturas/concreto.png", Vector3(6, 6, 6))
	_caixa_mesh(self, Vector3(0, 0.012, -2.6), Vector3(9, 0.025, 0.18), COR_AMARELO)
	_caixa_mesh(self, Vector3(-2.2, 0.012, 0), Vector3(0.18, 0.025, 7), COR_AMARELO)

	# Paredes do fundo e laterais (baixas, para não fechar o ambiente)
	_caixa_mesh(self, Vector3(0, 1.6, 5.2), Vector3(12, 3.2, 0.2), COR_PAREDE, "ParedeFundo", "res://texturas/parede.png", Vector3(4, 1.2, 1))
	_caixa_mesh(self, Vector3(-5.2, 1.6, 0), Vector3(0.2, 3.2, 12), COR_PAREDE, "ParedeE", "res://texturas/parede.png", Vector3(4, 1.2, 1))
	_caixa_mesh(self, Vector3(5.2, 1.6, 0), Vector3(0.2, 3.2, 12), COR_PAREDE, "ParedeD", "res://texturas/parede.png", Vector3(4, 1.2, 1))
	_rotulo(self, "MERCADO BOM PREÇO — DOCA DE RECEBIMENTO", Vector3(0, 2.9, 5.0), 72, Color.WHITE)

	_montar_caminhao()
	_montar_portaria()
	_montar_entregador()
	_montar_mesa_conferencia()
	_montar_zona_divergencia()
	_montar_terminal()
	_montar_prateleiras()
	_montar_menu_objetos()


func _placa(texto: String, pos: Vector3, cor: Color) -> void:
	_caixa_mesh(self, pos + Vector3(0, 0, -0.04), Vector3(1.7, 0.42, 0.05), cor)
	_rotulo(self, texto, pos, 64, Color.WHITE)


func _montar_caminhao() -> void:
	var t := Node3D.new()
	caminhao = t
	t.position = Vector3(-2.9, 0, -10.6)
	add_child(t)
	# Baú aberto virado para a doca
	_caixa_mesh(t, Vector3(0, 1.55, -0.9), Vector3(2.2, 2.1, 0.12), COR_BAU)          # fundo
	_caixa_mesh(t, Vector3(-1.1, 1.55, 0.4), Vector3(0.1, 2.1, 2.7), COR_BAU)        # lateral E
	_caixa_mesh(t, Vector3(1.1, 1.55, 0.4), Vector3(0.1, 2.1, 2.7), COR_BAU)         # lateral D
	_caixa_mesh(t, Vector3(0, 2.65, 0.4), Vector3(2.3, 0.12, 2.8), COR_BAU)          # teto
	_caixa_mesh(t, Vector3(0, 0.55, 0.4), Vector3(2.3, 0.14, 2.8), Color("#9aa7b4")) # piso do baú
	_caixa_mesh(t, Vector3(-1.35, 1.5, 1.75), Vector3(0.08, 2.0, 0.9), COR_AZUL)     # porta aberta E
	_caixa_mesh(t, Vector3(1.35, 1.5, 1.75), Vector3(0.08, 2.0, 0.9), COR_AZUL)      # porta aberta D
	# Cabine
	_caixa_mesh(t, Vector3(0, 1.0, -2.2), Vector3(2.0, 1.5, 1.4), COR_AZUL)
	_caixa_mesh(t, Vector3(0, 1.55, -2.85), Vector3(1.8, 0.6, 0.1), Color("#bfe3ff"))
	# Faixa refletiva, lanternas e para-choque (traseira virada para a doca)
	_caixa_mesh(t, Vector3(0, 0.78, 1.78), Vector3(2.2, 0.16, 0.06), COR_VERMELHO)
	_caixa_mesh(t, Vector3(-0.95, 0.95, 1.8), Vector3(0.28, 0.18, 0.05), Color("#ff5252"))
	_caixa_mesh(t, Vector3(0.95, 0.95, 1.8), Vector3(0.28, 0.18, 0.05), Color("#ff5252"))
	_caixa_mesh(t, Vector3(0, 0.42, 1.82), Vector3(2.3, 0.22, 0.1), Color("#37474f"))
	_caixa_mesh(t, Vector3(0, 2.45, 1.78), Vector3(1.6, 0.22, 0.05), COR_AMARELO)
	_rotulo(t, "CUIDADO: VEÍCULO EM MARCHA À RÉ", Vector3(0, 2.45, 1.86), 36, Color("#10222e"))
	# Rodas (guardadas para girar quando o caminhão anda)
	rodas.clear()
	for p in [Vector3(-1.0, 0.42, 1.2), Vector3(1.0, 0.42, 1.2), Vector3(-1.0, 0.42, -2.3), Vector3(1.0, 0.42, -2.3)]:
		var roda := _cilindro(t, p, 0.42, 0.3, Color("#1c1c1c"), Vector3(0, 0, 90))
		rodas.append(roda)
		_cilindro(roda, Vector3(0, 0.16, 0), 0.16, 0.32, Color("#b0bec5"))
	for lado in [-1.16, 1.16]:
		var plano := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2.6, 1.3)
		quad.material = _material_textura("res://texturas/bau_caminhao.png")
		plano.mesh = quad
		plano.position = Vector3(lado, 1.62, 0.4)
		plano.rotation_degrees = Vector3(0, 90 if lado > 0 else -90, 0)
		t.add_child(plano)
	_placa("RECEBIMENTO", Vector3(-2.9, 3.15, -3.4), COR_AZUL)


func _montar_portaria() -> void:
	# Portão com cancela entre a rua e a doca + poste de autorização
	for x in [-4.7, -1.1]:
		_caixa_mesh(self, Vector3(x, 0.65, -6.4), Vector3(0.28, 1.3, 0.28), Color("#546e7a"))
		_caixa_mesh(self, Vector3(x, 1.38, -6.4), Vector3(0.36, 0.16, 0.36), COR_AMARELO)
	# Cercas laterais do portão
	for i in range(5):
		_caixa_mesh(self, Vector3(-5.0, 0.55, -6.4 + float(i) * 0.0), Vector3(0.08, 1.1, 0.08), Color("#78909c"))
	_caixa_mesh(self, Vector3(-4.95, 0.95, -6.4), Vector3(0.5, 0.07, 0.07), Color("#78909c"))
	_caixa_mesh(self, Vector3(-0.55, 0.95, -6.4), Vector3(1.1, 0.07, 0.07), Color("#78909c"))
	for i in range(3):
		_caixa_mesh(self, Vector3(-0.95 + float(i) * 0.4, 0.55, -6.4), Vector3(0.08, 1.1, 0.08), Color("#78909c"))
	# Braço da cancela (pivot no poste esquerdo, listras vermelho/branco)
	cancela = Node3D.new()
	cancela.position = Vector3(-4.55, 1.15, -6.4)
	add_child(cancela)
	for i in range(7):
		var cor := COR_VERMELHO if i % 2 == 0 else Color.WHITE
		_caixa_mesh(cancela, Vector3(0.25 + float(i) * 0.48, 0, 0), Vector3(0.48, 0.13, 0.07), cor)
	_placa("PORTARIA", Vector3(-2.9, 2.35, -6.35), Color("#37474f"))
	# Cones de sinalização na doca
	for pos in [Vector3(-4.3, 0, -3.1), Vector3(-1.5, 0, -3.1), Vector3(1.9, 0, -3.3), Vector3(-4.4, 0, 0.9)]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.19
		cm.height = 0.52
		cm.radial_segments = 12
		cm.material = _material(COR_LARANJA)
		cone.mesh = cm
		cone.position = pos + Vector3(0, 0.26, 0)
		add_child(cone)
		_caixa_mesh(self, pos + Vector3(0, 0.02, 0), Vector3(0.42, 0.04, 0.42), COR_LARANJA)
	# Pilha de paletes e caixas de estoque decorativas
	for i in range(4):
		_caixa_mesh(self, Vector3(-4.45, 0.09 + float(i) * 0.17, 2.6), Vector3(1.25, 0.14, 1.05), Color("#a67c52"))
	_caixa_mesh(self, Vector3(3.9, 0.3, 3.6), Vector3(0.62, 0.6, 0.62), COR_PAPELAO)
	_caixa_mesh(self, Vector3(3.9, 0.92, 3.6), Vector3(0.55, 0.55, 0.55), COR_PAPELAO)
	_caixa_mesh(self, Vector3(3.2, 0.3, 3.75), Vector3(0.62, 0.6, 0.62), Color("#b98a5e"))
	# Poste de autorização de entrada (alavanca + botão verde)
	var poste := Node3D.new()
	poste.position = Vector3(1.45, 0, -2.95)
	poste.rotation_degrees = Vector3(0, -12, 0)
	add_child(poste)
	_caixa_mesh(poste, Vector3(0, 0.55, 0), Vector3(0.34, 1.1, 0.3), Color("#37474f"))
	_caixa_mesh(poste, Vector3(0, 1.22, 0.02), Vector3(0.62, 0.5, 0.12), COR_PAINEL)
	_rotulo(poste, "AUTORIZAR
ENTRADA", Vector3(0, 1.62, 0.1), 46, Color("#ffe082"))
	alavanca = Node3D.new()
	alavanca.position = Vector3(-0.16, 1.12, 0.12)
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	poste.add_child(alavanca)
	_caixa_mesh(alavanca, Vector3(0, 0.17, 0), Vector3(0.05, 0.36, 0.05), Color("#b0bec5"))
	_esfera(alavanca, Vector3(0, 0.38, 0), 0.075, COR_VERMELHO)
	var botao_verde := _cilindro(poste, Vector3(0.16, 1.18, 0.12), 0.11, 0.07, COR_VERDE, Vector3(90, 0, 0))
	botao_verde.name = "BotaoAutorizar"
	_area_interativa(poste, Vector3(0, 1.22, 0.1), Vector3(0.75, 0.75, 0.45), "autorizar", "autorizar")


func _montar_entregador() -> void:
	# Entregador em blocos pixelados, com braços/pernas articulados p/ andar.
	var e := Node3D.new()
	entregador = e
	e.position = Vector3(-1.7, 0, -7.1)
	add_child(e)
	var pele := Color("#8d5a3b")
	var uniforme := COR_LARANJA
	var calca := Color("#263238")
	ent_perna_esq = Node3D.new()
	ent_perna_esq.position = Vector3(-0.15, 0.88, 0)
	e.add_child(ent_perna_esq)
	_caixa_mesh(ent_perna_esq, Vector3(0, -0.4, 0), Vector3(0.24, 0.8, 0.28), calca)
	_caixa_mesh(ent_perna_esq, Vector3(0, -0.84, 0.05), Vector3(0.26, 0.1, 0.4), Color("#111111"))
	ent_perna_dir = Node3D.new()
	ent_perna_dir.position = Vector3(0.15, 0.88, 0)
	e.add_child(ent_perna_dir)
	_caixa_mesh(ent_perna_dir, Vector3(0, -0.4, 0), Vector3(0.24, 0.8, 0.28), calca)
	_caixa_mesh(ent_perna_dir, Vector3(0, -0.84, 0.05), Vector3(0.26, 0.1, 0.4), Color("#111111"))
	_caixa_mesh(e, Vector3(0, 1.22, 0), Vector3(0.64, 0.7, 0.36), uniforme)
	_caixa_mesh(e, Vector3(0, 1.3, 0.2), Vector3(0.5, 0.34, 0.03), Color.WHITE)
	_rotulo(e, "ENTREGA\nRÁPIDA", Vector3(0, 1.3, 0.24), 34, COR_AZUL, false)
	ent_braco_esq = Node3D.new()
	ent_braco_esq.position = Vector3(-0.44, 1.5, 0)
	e.add_child(ent_braco_esq)
	_caixa_mesh(ent_braco_esq, Vector3(0, -0.3, 0), Vector3(0.22, 0.62, 0.26), uniforme)
	_caixa_mesh(ent_braco_esq, Vector3(0, -0.68, 0), Vector3(0.2, 0.18, 0.24), pele)
	ent_braco_dir = Node3D.new()
	ent_braco_dir.position = Vector3(0.44, 1.5, 0)
	e.add_child(ent_braco_dir)
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.3, 0), Vector3(0.22, 0.62, 0.26), uniforme)
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.68, 0), Vector3(0.2, 0.18, 0.24), pele)
	# Prancheta com a nota fiscal na mão direita
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.72, 0.2), Vector3(0.36, 0.48, 0.04), Color("#8a6238"))
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.72, 0.24), Vector3(0.3, 0.42, 0.02), Color.WHITE)
	_caixa_mesh(e, Vector3(0, 1.86, 0), Vector3(0.52, 0.52, 0.52), pele)
	_caixa_mesh(e, Vector3(-0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(e, Vector3(0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(e, Vector3(0, 1.7, 0.27), Vector3(0.2, 0.05, 0.02), Color("#4a2c17"))
	_caixa_mesh(e, Vector3(0, 2.16, 0), Vector3(0.58, 0.14, 0.58), COR_AZUL)
	_caixa_mesh(e, Vector3(0, 2.08, 0.42), Vector3(0.5, 0.05, 0.3), COR_AZUL)
	_rotulo(e, "Entregador", Vector3(0, 2.42, 0), 46, Color.WHITE)
	_area_interativa(e, Vector3(0, 1.15, 0), Vector3(0.9, 2.1, 0.75), "entregador", "entregador")
	rotulo_dialogo = _rotulo(self, "", Vector3(-1.15, 2.85, -2.3), 50, Color("#fff3b0"))


func _montar_mesa_conferencia() -> void:
	var m := Node3D.new()
	m.position = Vector3(0, 0, -1.5)
	add_child(m)
	_caixa_mesh(m, Vector3(0, 0.88, 0), Vector3(2.3, 0.09, 1.25), COR_TEAL)
	for p in [Vector3(-1.05, 0.44, -0.52), Vector3(1.05, 0.44, -0.52), Vector3(-1.05, 0.44, 0.52), Vector3(1.05, 0.44, 0.52)]:
		_caixa_mesh(m, p, Vector3(0.09, 0.88, 0.09), Color("#5a6b7a"))
	# Prancheta com a nota fiscal
	var prancheta := Node3D.new()
	prancheta.position = Vector3(0.75, 0.98, 0.25)
	prancheta.rotation_degrees = Vector3(-55, -15, 0)
	m.add_child(prancheta)
	_caixa_mesh(prancheta, Vector3.ZERO, Vector3(0.42, 0.56, 0.03), Color.WHITE)
	_rotulo(prancheta, "NOTA FISCAL\n(aperta o gatilho)", Vector3(0, 0, 0.04), 44, Color("#10222e"), false)
	_area_interativa(prancheta, Vector3.ZERO, Vector3(0.6, 0.75, 0.3), "nota", "nota")
	_placa("CONFERÊNCIA", Vector3(0, 2.55, -1.9), COR_TEAL)


func _montar_zona_divergencia() -> void:
	var z := Node3D.new()
	z.position = Vector3(-3.1, 0, -0.4)
	add_child(z)
	_caixa_mesh(z, Vector3(0, 0.09, 0), Vector3(1.5, 0.18, 1.5), Color("#8a6238"), "Palete", "res://texturas/madeira.png")
	_caixa_mesh(z, Vector3(0, 0.02, 0), Vector3(1.7, 0.04, 1.7), COR_VERMELHO)
	_placa("DIVERGÊNCIAS", Vector3(-3.1, 2.2, -0.9), COR_VERMELHO)
	_rotulo(z, "caixa errada ou\navariada vem pra cá", Vector3(0, 0.75, 0.85), 44, Color("#ffb3ab"))


func _montar_terminal() -> void:
	var t := Node3D.new()
	t.position = Vector3(2.5, 0, -1.9)
	t.rotation_degrees = Vector3(0, -18, 0)
	add_child(t)
	_caixa_mesh(t, Vector3(0, 0.55, 0), Vector3(0.85, 1.1, 0.55), Color("#5a6b7a"))
	var tela := Node3D.new()
	tela.position = Vector3(0, 1.45, 0.1)
	tela.rotation_degrees = Vector3(-12, 0, 0)
	t.add_child(tela)
	_caixa_mesh(tela, Vector3.ZERO, Vector3(1.05, 0.72, 0.06), COR_PAINEL)
	_rotulo(tela, "SISTEMA DO MERCADO\nlançamento de entrada\n(aperta o gatilho)", Vector3(0, 0, 0.06), 46, Color("#35c4ff"), false)
	_area_interativa(tela, Vector3.ZERO, Vector3(1.2, 0.9, 0.35), "terminal", "terminal")
	_placa("SISTEMA", Vector3(2.5, 2.55, -2.3), Color("#155e8a"))


func _montar_prateleiras() -> void:
	_placa("PRATELEIRA / ESTOQUE", Vector3(4.55, 2.6, 0.6), COR_LARANJA)
	var base := Node3D.new()
	base.position = Vector3(4.55, 0, 0.6)
	base.rotation_degrees = Vector3(0, -90, 0)
	add_child(base)
	# Estrutura: 5 vãos lado a lado (um por produto)
	for i in range(PRODUTOS_OK.size()):
		var x := -1.9 + float(i) * 0.95
		var produto: Dictionary = PRODUTOS_OK[i]
		_caixa_mesh(base, Vector3(x, 0.75, -0.28), Vector3(0.9, 1.5, 0.06), Color("#7a8896"))
		_caixa_mesh(base, Vector3(x, 0.45, 0), Vector3(0.9, 0.07, 0.62), COR_LARANJA)
		_caixa_mesh(base, Vector3(x, 1.12, 0), Vector3(0.9, 0.07, 0.62), COR_LARANJA)
		_caixa_mesh(base, Vector3(x, 1.52, 0), Vector3(0.9, 0.07, 0.62), COR_LARANJA)
		_rotulo(base, produto["nome"], Vector3(x, 1.78, 0.1), 46, Color.WHITE)
		# Posição mundial do vão (para encaixe da caixa)
		var local := Vector3(x, 0.78, 0.05)
		prateleiras[produto["nome"]] = base.to_global(local)


func _montar_menu_objetos() -> void:
	# Menu interativo no mundo: objetos do estoque para apontar e clicar.
	# Caixa grande JOGAR sobre palete
	var jogar := Node3D.new()
	jogar.position = Vector3(-1.55, 0, 0.55)
	jogar.rotation_degrees = Vector3(0, 14, 0)
	add_child(jogar)
	_caixa_mesh(jogar, Vector3(0, 0.09, 0), Vector3(1.05, 0.18, 1.05), Color("#8a6238"), "PaleteMenu", "res://texturas/madeira.png")
	_caixa_mesh(jogar, Vector3(0, 0.62, 0), Vector3(0.85, 0.85, 0.85), COR_PAPELAO, "CaixaJogar", "res://texturas/papelao.png")
	_rotulo(jogar, "▶ JOGAR\nrecebimento", Vector3(0, 1.32, 0), 58, Color("#ffe082"))
	_area_interativa(jogar, Vector3(0, 0.62, 0), Vector3(1.0, 1.1, 1.0), "botao", "comecar_normal")
	# Prancheta APRESENTAÇÃO
	var apres := Node3D.new()
	apres.position = Vector3(-0.5, 0, 0.35)
	apres.rotation_degrees = Vector3(0, 6, 0)
	add_child(apres)
	_caixa_mesh(apres, Vector3(0, 0.5, 0), Vector3(0.09, 1.0, 0.09), Color("#5a6b7a"))
	_caixa_mesh(apres, Vector3(0, 1.22, 0), Vector3(0.62, 0.82, 0.05), Color("#8a6238"))
	_caixa_mesh(apres, Vector3(0, 1.22, 0.04), Vector3(0.52, 0.72, 0.02), Color.WHITE)
	_rotulo(apres, "🎓\nAPRESENTAÇÃO\nmissão curta", Vector3(0, 1.22, 0.09), 44, Color("#10222e"), false)
	_area_interativa(apres, Vector3(0, 1.22, 0), Vector3(0.75, 0.95, 0.4), "botao", "comecar_apresentacao")
	# Engrenagem OPÇÕES
	var opc := Node3D.new()
	opc.position = Vector3(0.55, 0, 0.35)
	opc.rotation_degrees = Vector3(0, -6, 0)
	add_child(opc)
	_caixa_mesh(opc, Vector3(0, 0.5, 0), Vector3(0.09, 1.0, 0.09), Color("#5a6b7a"))
	_cilindro(opc, Vector3(0, 1.25, 0), 0.34, 0.12, Color("#546e7a"), Vector3(90, 0, 0))
	for i in range(8):
		var ang := float(i) * PI / 4.0
		_caixa_mesh(opc, Vector3(cos(ang) * 0.38, 1.25 + sin(ang) * 0.38, 0), Vector3(0.14, 0.14, 0.12), Color("#546e7a"))
	_cilindro(opc, Vector3(0, 1.25, 0.02), 0.13, 0.14, COR_AMARELO, Vector3(90, 0, 0))
	_rotulo(opc, "⚙ OPÇÕES", Vector3(0, 1.85, 0), 52, Color.WHITE)
	_area_interativa(opc, Vector3(0, 1.25, 0), Vector3(0.95, 0.95, 0.45), "botao", "opcoes")
	# TV/monitor PROJETAR
	var tv := Node3D.new()
	tv.position = Vector3(1.6, 0, 0.55)
	tv.rotation_degrees = Vector3(0, -14, 0)
	add_child(tv)
	_caixa_mesh(tv, Vector3(0, 0.45, 0), Vector3(0.1, 0.9, 0.1), Color("#37474f"))
	_caixa_mesh(tv, Vector3(0, 1.3, 0), Vector3(1.05, 0.68, 0.07), COR_PAINEL)
	_rotulo(tv, "📺 PROJETAR\nNA SALA", Vector3(0, 1.3, 0.07), 48, Color("#ce93d8"), false)
	_area_interativa(tv, Vector3(0, 1.3, 0), Vector3(1.15, 0.8, 0.45), "botao", "projetar")
	# Placas dos setores da operação (clima do armazém)
	_placa("DESPACHO", Vector3(-4.9, 2.5, 2.8), Color("#155e8a"))
	_placa("SEPARAÇÃO", Vector3(4.9, 2.5, 3.4), Color("#2e7d32"))
	_placa("ARMAZENAGEM", Vector3(0, 2.9, 5.0), Color("#6a4c00"))


func _painel(pos: Vector3, largura: float, altura: float) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	add_child(p)
	_caixa_mesh(p, Vector3(0, 0, -0.04), Vector3(largura, altura, 0.06), COR_PAINEL)
	return p


func _montar_personagem() -> void:
	# Técnico de logística em blocos, estilo pixelado/Minecraft (leve de propósito).
	personagem = Node3D.new()
	personagem.position = Vector3(2.75, 0, 0.9)
	personagem.rotation_degrees = Vector3(0, -32, 0)
	add_child(personagem)
	var pele := Color("#c68863")
	var colete := Color("#f2c230")
	var camisa := Color("#2470c8")
	var calca := Color("#37474f")
	# Pernas e botas
	_caixa_mesh(personagem, Vector3(-0.14, 0.42, 0), Vector3(0.24, 0.84, 0.28), calca)
	_caixa_mesh(personagem, Vector3(0.14, 0.42, 0), Vector3(0.24, 0.84, 0.28), calca)
	_caixa_mesh(personagem, Vector3(-0.14, 0.05, 0.04), Vector3(0.26, 0.1, 0.38), Color("#263238"))
	_caixa_mesh(personagem, Vector3(0.14, 0.05, 0.04), Vector3(0.26, 0.1, 0.38), Color("#263238"))
	# Tronco com colete refletivo
	_caixa_mesh(personagem, Vector3(0, 1.18, 0), Vector3(0.62, 0.72, 0.34), camisa)
	_caixa_mesh(personagem, Vector3(0, 1.2, 0.19), Vector3(0.56, 0.62, 0.04), colete)
	_caixa_mesh(personagem, Vector3(0, 1.2, 0.22), Vector3(0.56, 0.09, 0.02), Color("#e8edf2"))
	# Braços (pivot no ombro para balançar)
	braco_esq = Node3D.new()
	braco_esq.position = Vector3(-0.42, 1.48, 0)
	personagem.add_child(braco_esq)
	_caixa_mesh(braco_esq, Vector3(0, -0.32, 0), Vector3(0.22, 0.66, 0.26), camisa)
	_caixa_mesh(braco_esq, Vector3(0, -0.72, 0), Vector3(0.2, 0.18, 0.24), pele)
	braco_dir = Node3D.new()
	braco_dir.position = Vector3(0.42, 1.48, 0)
	personagem.add_child(braco_dir)
	_caixa_mesh(braco_dir, Vector3(0, -0.32, 0), Vector3(0.22, 0.66, 0.26), camisa)
	_caixa_mesh(braco_dir, Vector3(0, -0.72, 0), Vector3(0.2, 0.18, 0.24), pele)
	# Cabeça pixelada com boné e prancheta na mão
	_caixa_mesh(personagem, Vector3(0, 1.86, 0), Vector3(0.52, 0.52, 0.52), pele)
	_caixa_mesh(personagem, Vector3(-0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(personagem, Vector3(0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(personagem, Vector3(0, 1.72, 0.27), Vector3(0.18, 0.05, 0.02), Color("#7a4a2b"))
	_caixa_mesh(personagem, Vector3(0, 2.16, 0), Vector3(0.58, 0.14, 0.58), COR_AZUL)
	_caixa_mesh(personagem, Vector3(0, 2.08, 0.42), Vector3(0.5, 0.05, 0.3), COR_AZUL)
	_caixa_mesh(braco_esq, Vector3(0, -0.78, 0.22), Vector3(0.36, 0.46, 0.04), Color("#8a6238"))
	_caixa_mesh(braco_esq, Vector3(0, -0.78, 0.25), Vector3(0.3, 0.4, 0.02), Color("#ffffff"))
	_rotulo(personagem, "Técnico de Logística", Vector3(0, 2.45, 0), 40, Color.WHITE)


func _logo_no_painel(painel: Node3D, pos: Vector3, largura: float) -> void:
	var plano := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(largura, largura / 2.0)
	var m := _material_textura("res://texturas/logo.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = m
	plano.mesh = quad
	plano.position = pos
	painel.add_child(plano)


func _montar_paineis() -> void:
	# Abertura / créditos
	painel_abertura = _painel(Vector3(0, 1.62, -0.35), 2.5, 1.9)
	_logo_no_painel(painel_abertura, Vector3(0, 0.55, 0.03), 2.1)
	_rotulo(painel_abertura, "Projeto feito para o Senac Itaperuna\nTécnico em Logística", Vector3(0, -0.02, 0.03), 44, Color("#bfe3ff"), false)
	_rotulo(painel_abertura, "Ideia e liderança: David, aluno Senac\nProdução: Muse", Vector3(0, -0.42, 0.03), 38, Color("#9fd8c9"), false)
	_botao(painel_abertura, "▶  ENTRAR", Vector3(0, -0.76, 0.06), "entrar", COR_VERDE, 1.15)

	# Menu principal (fundo: a doca do mercado, com o técnico de logística)
	painel_menu = _painel(Vector3(0, 1.62, -0.35), 2.5, 1.95)
	_logo_no_painel(painel_menu, Vector3(0, 0.68, 0.03), 1.9)
	_rotulo(painel_menu, "O entregador chega, você confere a nota,\nautoriza o caminhão, confere caixa por\ncaixa, lança no sistema e guarda no estoque.", Vector3(0, 0.12, 0.03), 42, COR_TEXTO, false)
	_botao(painel_menu, "▶  INICIAR JOGO", Vector3(-0.6, -0.42, 0.06), "comecar_normal", COR_VERDE, 1.1)
	_botao(painel_menu, "🎓 APRESENTAÇÃO", Vector3(0.6, -0.42, 0.06), "comecar_apresentacao", COR_AZUL, 1.1)
	_botao(painel_menu, "⚙  OPÇÕES", Vector3(-0.6, -0.78, 0.06), "opcoes", Color("#546e7a"), 1.1)
	_botao(painel_menu, "ℹ  SOBRE", Vector3(0.6, -0.78, 0.06), "sobre", Color("#546e7a"), 1.1)
	_botao(painel_menu, "📺 PROJETAR NA SALA", Vector3(0, -1.08, 0.06), "projetar", Color("#7b1fa2"), 1.5)
	painel_menu.visible = false

	# Opções
	painel_opcoes = _painel(Vector3(0, 1.62, -0.35), 2.4, 1.95)
	_rotulo(painel_opcoes, "⚙ OPÇÕES", Vector3(0, 0.8, 0.03), 64, Color("#ffe082"), false)
	rotulo_opcoes = _rotulo(painel_opcoes, "", Vector3(0, 0.28, 0.03), 44, COR_TEXTO, false)
	_botao(painel_opcoes, "🔊 VOLUME", Vector3(-0.78, -0.38, 0.06), "opt_volume", COR_TEAL, 0.72)
	_botao(painel_opcoes, "🎨 GRÁFICOS", Vector3(0, -0.38, 0.06), "opt_graficos", COR_TEAL, 0.72)
	_botao(painel_opcoes, "👁 PASSTHROUGH", Vector3(0.78, -0.38, 0.06), "opt_passthrough", COR_TEAL, 0.72)
	_botao(painel_opcoes, "📺 PROJEÇÃO (SALA DE AULA)", Vector3(0, -0.62, 0.06), "opt_projecao", Color("#7b1fa2"), 1.5)
	_botao(painel_opcoes, "↩ VOLTAR", Vector3(0, -0.86, 0.06), "voltar_menu", COR_VERDE, 1.1)
	painel_opcoes.visible = false

	# Sobre / créditos
	painel_sobre = _painel(Vector3(0, 1.62, -0.35), 2.6, 2.0)
	_rotulo(painel_sobre, "ℹ SOBRE O JOGO", Vector3(0, 0.84, 0.03), 58, Color("#ffe082"), false)
	_rotulo(painel_sobre, "Jogo 3D de recebimento de mercadorias:\nnota fiscal, autorização, conferência\ncaixa por caixa, lançamento e estoque.\n\nLíder de projeto e autor da ideia:\nDavid, aluno Senac (Técnico em Logística)\nProdução Muse — departamentos:\ndireção criativa, design/modelagem,\nambiente, programação, enredo,\náudio e testes. Arte 100% original.", Vector3(0, -0.05, 0.03), 40, COR_TEXTO, false)
	_botao(painel_sobre, "↩ VOLTAR", Vector3(0, -0.84, 0.06), "voltar_menu", COR_VERDE, 1.1)
	painel_sobre.visible = false

	# Mini tutorial
	painel_tutorial = _painel(Vector3(0, 1.62, -0.35), 2.5, 1.95)
	_rotulo(painel_tutorial, "🎓 COMO JOGAR", Vector3(0, 0.8, 0.03), 60, Color("#ffe082"), false)
	rotulo_tutorial = _rotulo(painel_tutorial, "", Vector3(0, 0.12, 0.03), 44, COR_TEXTO, false)
	_botao(painel_tutorial, "PULAR ⏭", Vector3(-0.6, -0.78, 0.06), "tutorial_pular", Color("#546e7a"), 1.1)
	_botao(painel_tutorial, "PRÓXIMO ▶", Vector3(0.6, -0.78, 0.06), "tutorial_proximo", COR_VERDE, 1.1)
	painel_tutorial.visible = false

	# Projeção na sala: QR + endereço local
	painel_projecao = _painel(Vector3(0, 1.62, -0.35), 2.5, 2.3)
	_rotulo(painel_projecao, "📺 PROJETAR NA SALA", Vector3(0, 0.98, 0.03), 56, Color("#ffe082"), false)
	sprite_qr = Sprite3D.new()
	sprite_qr.position = Vector3(-0.62, 0.18, 0.05)
	sprite_qr.pixel_size = 0.0022
	painel_projecao.add_child(sprite_qr)
	rotulo_projecao = _rotulo(painel_projecao, "", Vector3(0.48, 0.18, 0.03), 40, COR_TEXTO, false)
	_botao(painel_projecao, "⏻ LIGAR / DESLIGAR", Vector3(-0.6, -0.92, 0.06), "opt_projecao_painel", Color("#7b1fa2"), 1.1)
	_botao(painel_projecao, "↩ VOLTAR", Vector3(0.6, -0.92, 0.06), "voltar_menu", COR_VERDE, 1.1)
	painel_projecao.visible = false

	# Nota fiscal grande
	painel_nota = _painel(Vector3(0, 1.62, -0.35), 1.9, 1.85)
	rotulo_nota = _rotulo(painel_nota, "", Vector3(0, 0.18, 0.03), 46, COR_TEXTO, false)
	_botao(painel_nota, "✓ CONFERI A NOTA", Vector3(0, -0.72, 0.06), "nota_conferida", COR_VERDE, 1.25)
	painel_nota.visible = false

	# Terminal / lançamento
	painel_terminal = _painel(Vector3(0, 1.62, -0.35), 2.1, 2.05)
	rotulo_terminal = _rotulo(painel_terminal, "", Vector3(0, 0.78, 0.03), 44, COR_TEXTO, false)
	for i in range(PRODUTOS_OK.size()):
		var b := _botao(painel_terminal, "⌨ LANÇAR: " + str(PRODUTOS_OK[i]["nome"]), Vector3(0, 0.42 - float(i) * 0.3, 0.06), "lancar_" + str(i), COR_TEAL, 1.55)
		botoes_lancamento[i] = b
	botao_confirmar = _botao(painel_terminal, "✓ CONFIRMAR VERIFICAÇÃO", Vector3(0, -0.82, 0.06), "confirmar_lancamento", COR_VERDE, 1.65)
	botao_confirmar.visible = false
	painel_terminal.visible = false

	# Tela final
	painel_final = _painel(Vector3(0, 1.62, -0.35), 2.2, 1.85)
	rotulo_final = _rotulo(painel_final, "", Vector3(0, 0.22, 0.03), 50, COR_TEXTO, false)
	_botao(painel_final, "↻ JOGAR DE NOVO", Vector3(0, -0.72, 0.06), "reiniciar", COR_VERDE, 1.3)
	painel_final.visible = false


func _montar_audio() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		jogadores_audio.append(p)
	_tocar("musica_loop", -22.0, true)


func _tocar(nome: String, volume_db := -6.0, loop := false) -> void:
	var caminho := "res://audio/" + nome + ".ogg"
	if not ResourceLoader.exists(caminho):
		caminho = "res://audio/" + nome + ".wav"
		if not ResourceLoader.exists(caminho):
			return
	var stream: AudioStream = load(caminho)
	if stream is AudioStreamOggVorbis and loop:
		(stream as AudioStreamOggVorbis).loop = true
	var p: AudioStreamPlayer = jogadores_audio[indice_audio]
	indice_audio = (indice_audio + 1) % jogadores_audio.size()
	p.stream = stream
	p.volume_db = volume_db
	p.play()


func _criar_caixas() -> void:
	for c in caixas:
		(c["no"] as Node3D).queue_free()
	caixas.clear()
	var lista: Array = []
	var qtd_ok := 3 if modo_apresentacao else 5
	var qtd_div := 1 if modo_apresentacao else 2
	for i in range(qtd_ok):
		lista.append({"produto": PRODUTOS_OK[i], "divergente": false, "motivo": ""})
	for i in range(qtd_div):
		var d: Dictionary = PRODUTOS_DIVERGENTES[i]
		lista.append({"produto": d, "divergente": true, "motivo": d["motivo"]})
	lista.shuffle()
	# Caixas enfileiradas na doca, entre o caminhão e a mesa
	for i in range(lista.size()):
		var item: Dictionary = lista[i]
		var produto: Dictionary = item["produto"]
		var coluna := i % 4
		var fileira := i / 4
		var pos := Vector3(-1.65 + float(coluna) * 0.72, 0.28, -2.35 + float(fileira) * 0.72)
		var no := Node3D.new()
		no.position = Vector3(-2.9, 1.0, -8.6)
		no.visible = false
		add_child(no)
		var cor_produto: Color = produto["cor"]
		_caixa_mesh(no, Vector3.ZERO, Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CaixaProduto", "res://texturas/papelao.png")
		_caixa_mesh(no, Vector3(0, 0.285, 0), Vector3(0.57, 0.03, 0.16), Color("#8a6238"))  # fita
		_caixa_mesh(no, Vector3(0, 0, 0.285), Vector3(0.44, 0.3, 0.02), cor_produto)      # etiqueta colorida
		_rotulo(no, produto["nome"], Vector3(0, 0.02, 0.34), 44, Color("#10222e"))
		if "amassado" in str(produto["nome"]):
			# Avaria visível: caixa torta, mancha de vazamento e fita vermelha
			no.rotation_degrees = Vector3(0, 12, 9)
			_caixa_mesh(no, Vector3(0.1, -0.18, 0.29), Vector3(0.34, 0.26, 0.02), Color("#3d5a73"))
			_caixa_mesh(no, Vector3(0, 0.1, 0.3), Vector3(0.6, 0.07, 0.02), COR_VERMELHO)
			_rotulo(no, "⚠ VAZANDO", Vector3(0, -0.34, 0.34), 40, COR_VERMELHO)
		var area := _area_interativa(no, Vector3.ZERO, Vector3(0.68, 0.68, 0.68), "caixa", str(i))
		caixas.append({
			"no": no, "area": area, "nome": produto["nome"],
			"divergente": item["divergente"], "motivo": item["motivo"],
			"estado": "caminhao", "inspecionada": false, "velocidade_y": 0.0, "pos_fila": pos,
		})


# ---------------------------------------------------------------- fluxo
func _objetivo(texto: String, dica := "") -> void:
	rotulo_objetivo.text = texto
	rotulo_dica.text = dica


func _esconder_paineis() -> void:
	painel_abertura.visible = false
	painel_menu.visible = false
	painel_opcoes.visible = false
	painel_sobre.visible = false
	painel_tutorial.visible = false
	painel_projecao.visible = false
	painel_nota.visible = false
	painel_terminal.visible = false
	painel_final.visible = false


func _mostrar_abertura() -> void:
	etapa = 0
	_esconder_paineis()
	painel_abertura.visible = true
	_objetivo("Itaplayse Minigame Logística", "Aponte para ENTRAR e aperte o gatilho.")


func _mostrar_menu() -> void:
	etapa = 0
	_esconder_paineis()
	painel_menu.visible = true
	_objetivo("Bem-vindo ao centro de distribuição!", "Aponte para a CAIXA para jogar, ou use os botões do painel.")


func _texto_opcoes() -> String:
	var volumes := ["Baixo", "Médio", "Alto"]
	var graficos := ["Leve", "Médio", "Alto"]
	var proj := "desligada"
	if projecao_ligada:
		proj = "LIGADA — abra no navegador do projetor:\n" + _endereco_projecao()
	return "Volume: %s  •  Gráficos: %s\nPassthrough: %s (padrão: imersivo)\nProjeção: %s" % [volumes[volume_nivel], graficos[grafico_nivel], "ligado" if passthrough_ligado else "desligado", proj]


func _aplicar_volume() -> void:
	var dbs := [-18.0, -6.0, 0.0]
	AudioServer.set_bus_volume_db(0, dbs[volume_nivel])


func _aplicar_graficos() -> void:
	# Leve prioriza fluidez; alto capricha no anti-aliasing.
	match grafico_nivel:
		0:
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
			get_viewport().scaling_3d_scale = 0.85
		1:
			get_viewport().msaa_3d = Viewport.MSAA_2X
			get_viewport().scaling_3d_scale = 1.0
		2:
			get_viewport().msaa_3d = Viewport.MSAA_4X
			get_viewport().scaling_3d_scale = 1.0


func _alternar_passthrough() -> void:
	var interface_xr := XRServer.find_interface("OpenXR")
	if interface_xr == null:
		_objetivo("Passthrough indisponível aqui.", "O modo imersivo continua ligado.")
		return
	if passthrough_ligado:
		interface_xr.stop_passthrough()
		passthrough_ligado = false
	elif interface_xr.is_passthrough_supported() and interface_xr.start_passthrough():
		passthrough_ligado = true
	else:
		_objetivo("Passthrough não liberado neste aparelho.", "Sem problema: o modo imersivo é o padrão do jogo.")


const TUTORIAL_PAGINAS := [
	"1) CONTROLES\nAponte com o controle e aperte\no GATILHO para clicar e pegar caixas.\nAndar: analógico esquerdo.\nTeleporte: botão A. Giro: analógico direito.\nSentado/em pé: botão B.",
	"2) A CHEGADA\nO entregador vem andando até você\ne entrega a NOTA FISCAL. Confira a nota\ne aperte a ALAVANCA da portaria para\nautorizar o caminhão entrar na doca.",
	"3) CONFERÊNCIA E ESTOQUE\nConfira caixa por caixa: certa vai para\na MESA; errada ou avariada, para o\npalete vermelho DIVERGÊNCIAS. Depois\nlance cada item no SISTEMA e guarde\ncada caixa no vão da prateleira.",
]


func _mostrar_tutorial(apresentacao: bool) -> void:
	tutorial_apresentacao = apresentacao
	tutorial_pagina = 0
	_esconder_paineis()
	rotulo_tutorial.text = TUTORIAL_PAGINAS[0]
	painel_tutorial.visible = true
	_objetivo("Mini tutorial — rapidinho!", "PRÓXIMO para continuar ou PULAR para jogar direto.")


func _iniciar_jogo(apresentacao: bool) -> void:
	modo_apresentacao = apresentacao
	pontos = 0
	erros = 0
	acertos = 0
	tempo_inicio = Time.get_ticks_msec() / 1000.0
	_esconder_paineis()
	_criar_caixas()
	lancados.clear()
	for i in botoes_lancamento:
		(botoes_lancamento[i] as Node3D).visible = true
	botao_confirmar.visible = false
	# Cena inicial: caminhão na rua, cancela fechada, entregador vindo a pé
	caminhao.position = Vector3(-2.9, 0, -10.6)
	cancela.rotation = Vector3.ZERO
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	entregador.position = Vector3(-1.7, 0, -7.1)
	entregador.rotation = Vector3.ZERO
	rotulo_dialogo.text = ""
	etapa = 1
	animando = true
	caminhando = true
	_objetivo("Etapa 1 de 6 — O entregador está chegando...", "Ele vem andando do caminhão até você.")
	_tocar("clique")
	var tw := create_tween()
	tw.tween_property(entregador, "position", Vector3(-1.15, 0, -2.55), 3.4)
	tw.tween_callback(_entregador_chegou)


func _entregador_chegou() -> void:
	caminhando = false
	animando = false
	if etapa == 1:
		_objetivo("Etapa 1 de 6 — Fale com o entregador.", "Aponte para o entregador e aperte o gatilho.")
		_tocar("bip", -10.0)


func _autorizar_caminhao() -> void:
	etapa = 8
	animando = true
	_pontuar(80, true)
	_objetivo("Etapa 3 de 6 — Caminhão autorizado! 🚚", "Cancela abrindo... o caminhão entra de ré na doca.")
	_tocar("acerto")
	var tw := create_tween()
	tw.tween_property(alavanca, "rotation_degrees:z", -38.0, 0.45)
	tw.parallel().tween_property(cancela, "rotation_degrees:z", 78.0, 1.4)
	tw.tween_callback(func() -> void: caminhao_andando = true)
	tw.tween_property(caminhao, "position:z", -4.6, 4.6)
	for i in range(5):
		tw.parallel().tween_callback(func() -> void: _tocar("bip", -8.0)).set_delay(float(i) * 0.9)
	tw.tween_callback(_descarregar)


func _descarregar() -> void:
	caminhao_andando = false
	_objetivo("Etapa 4 de 6 — Descarregando a mercadoria...", "As caixas saem do baú para a área de conferência.")
	# Entregador vai para o lado do baú acompanhar a descarga
	caminhando = true
	var tw_e := create_tween()
	tw_e.tween_property(entregador, "position", Vector3(-0.55, 0, -3.35), 1.6)
	tw_e.tween_callback(func() -> void: caminhando = false)
	var tw := create_tween()
	for c in caixas:
		var no: Node3D = c["no"]
		var destino: Vector3 = c["pos_fila"]
		tw.tween_callback(func() -> void:
			no.visible = true
			no.global_position = Vector3(-2.9, 1.05, -3.1)
			_tocar("caixa", -10.0))
		tw.tween_property(no, "global_position", destino, 0.65)
		tw.tween_interval(0.1)
	tw.tween_callback(_descarga_pronta)


func _descarga_pronta() -> void:
	animando = false
	for c in caixas:
		c["estado"] = "doca"
	etapa = 3
	_objetivo("Etapa 4 de 6 — Confira a mercadoria caixa por caixa.", "Pegue cada caixa com o gatilho: certa vai para a MESA, errada/avariada vai para DIVERGÊNCIAS.")
	_tocar("instrucao_conferir")


func _texto_nota() -> String:
	var linhas := "NOTA FISCAL nº 1042\nMercado Bom Preço\n———————————————\n"
	var qtd_ok := 3 if modo_apresentacao else 5
	for i in range(qtd_ok):
		linhas += "1 caixa  •  " + str(PRODUTOS_OK[i]["nome"]) + "\n"
	linhas += "———————————————\nTotal: %d caixas\nConfira se chegou tudo certinho!" % qtd_ok
	return linhas


func _ao_clicar(tipo: String, id: String, mao: XRController3D) -> void:
	match tipo:
		"botao":
			_ao_clicar_botao(id)
		"entregador":
			if etapa == 1 and not animando:
				rotulo_dialogo.text = "Entregador: “Bom dia! Chegou a entrega.\nAqui está a nota fiscal, confere aí.”"
				_tocar("entregador_chegada")
				_pontuar(50, true)
				etapa = 2
				rotulo_nota.text = _texto_nota()
				painel_nota.visible = true
				_objetivo("Etapa 2 de 6 — Confira a nota fiscal.", "Leia os itens da nota e aperte CONFERI A NOTA.")
			else:
				rotulo_dialogo.text = "Entregador: “Qualquer divergência,\nsepara ali no palete vermelho.”"
				_tocar("entregador_divergencia")
		"autorizar":
			if etapa == 7 and not animando:
				_autorizar_caminhao()
			elif etapa < 7:
				_objetivo(rotulo_objetivo.text, "Primeiro fale com o entregador e confira a nota.")
		"nota":
			if etapa == 2 or etapa == 3:
				rotulo_nota.text = _texto_nota()
				painel_nota.visible = true
				_tocar("clique")
			else:
				_objetivo(rotulo_objetivo.text, "A nota fiscal fica na mesa de conferência.")
		"terminal":
			if etapa == 4:
				var qtd_ok := 3 if modo_apresentacao else 5
				rotulo_terminal.text = "SISTEMA DO MERCADO — LANÇAMENTO\nNota fiscal nº 1042 • lance item por item"
				for i in botoes_lancamento:
					(botoes_lancamento[i] as Node3D).visible = int(i) < qtd_ok and not lancados.has(int(i))
				botao_confirmar.visible = lancados.size() >= qtd_ok
				painel_terminal.visible = true
				_tocar("clique")
			elif etapa < 4 and etapa > 0:
				_objetivo(rotulo_objetivo.text, "Primeiro confira a mercadoria; o lançamento vem depois.")
		"caixa":
			_pegar_caixa(int(id), mao)


func _ao_clicar_botao(id: String) -> void:
	if etapa != 0 and id in ["comecar_normal", "comecar_apresentacao", "opcoes", "sobre", "projetar", "entrar"]:
		return
	if id.begins_with("lancar_") and etapa == 4:
		var i := int(id.trim_prefix("lancar_"))
		if not lancados.has(i):
			lancados[i] = true
			(botoes_lancamento[i] as Node3D).visible = false
			_tocar("bip")
			_pontuar(30, true)
			var qtd_ok := 3 if modo_apresentacao else 5
			if lancados.size() >= qtd_ok:
				botao_confirmar.visible = true
				rotulo_terminal.text = "Todos os itens lançados! ✓\nConfirme a verificação para liberar o estoque."
		return
	match id:
		"entrar":
			_tocar("clique")
			_mostrar_menu()
		"comecar_normal":
			_mostrar_tutorial(false)
		"comecar_apresentacao":
			_mostrar_tutorial(true)
		"tutorial_proximo":
			tutorial_pagina += 1
			_tocar("clique")
			if tutorial_pagina >= TUTORIAL_PAGINAS.size():
				painel_tutorial.visible = false
				_iniciar_jogo(tutorial_apresentacao)
			else:
				rotulo_tutorial.text = TUTORIAL_PAGINAS[tutorial_pagina]
		"tutorial_pular":
			painel_tutorial.visible = false
			_iniciar_jogo(tutorial_apresentacao)
		"projetar":
			_esconder_paineis()
			_atualizar_painel_projecao()
			painel_projecao.visible = true
			_tocar("clique")
		"opt_projecao_painel":
			_alternar_projecao()
			_atualizar_painel_projecao()
			_tocar("clique")
		"opcoes":
			_esconder_paineis()
			rotulo_opcoes.text = _texto_opcoes()
			painel_opcoes.visible = true
			_tocar("clique")
		"sobre":
			_esconder_paineis()
			painel_sobre.visible = true
			_tocar("clique")
		"voltar_menu":
			_tocar("clique")
			_mostrar_menu()
		"opt_volume":
			volume_nivel = (volume_nivel + 1) % 3
			_aplicar_volume()
			rotulo_opcoes.text = _texto_opcoes()
			_tocar("acerto")
		"opt_graficos":
			grafico_nivel = (grafico_nivel + 1) % 3
			_aplicar_graficos()
			rotulo_opcoes.text = _texto_opcoes()
			_tocar("clique")
		"opt_projecao":
			_alternar_projecao()
			rotulo_opcoes.text = _texto_opcoes()
			_tocar("clique")
		"opt_passthrough":
			_alternar_passthrough()
			rotulo_opcoes.text = _texto_opcoes()
			_tocar("clique")
		"nota_conferida":
			painel_nota.visible = false
			if etapa == 2:
				_pontuar(100, true)
				etapa = 7
				_objetivo("Etapa 3 de 6 — Autorize a entrada do caminhão.", "Vá até o poste AUTORIZAR ENTRADA, perto da portaria, e aperte o gatilho nele.")
				_tocar("bip")
		"confirmar_lancamento":
			painel_terminal.visible = false
			if etapa == 4:
				_tocar("bip")
				_pontuar(150, true)
				etapa = 5
				_objetivo("Etapa 6 de 6 — Guarde no estoque e reabasteça.", "Pegue as caixas da mesa e coloque cada uma no vão com o nome do produto.")
				_tocar("instrucao_guardar")
		"reiniciar":
			_mostrar_menu()


func _pontuar(valor: int, acerto: bool) -> void:
	pontos = maxi(0, pontos + valor)
	if acerto:
		acertos += 1
		_tocar("acerto")
	else:
		erros += 1
		_tocar("erro")


func _pegar_caixa(indice: int, mao: XRController3D) -> void:
	if indice < 0 or indice >= caixas.size():
		return
	var c: Dictionary = caixas[indice]
	if c["estado"] == "prateleira" or c["estado"] == "divergencia_ok":
		return
	if etapa != 3 and etapa != 5:
		_objetivo(rotulo_objetivo.text, "Ainda não é hora de mexer nas caixas.")
		return
	if etapa == 5 and c["estado"] != "conferencia_ok":
		return
	caixa_segurada = c
	mao_segurando = mao
	c["estado"] = "segurada"
	if not c["inspecionada"]:
		c["inspecionada"] = true
		_pontuar(20, true)
	_tocar("caixa")


func _soltar_caixa() -> void:
	if caixa_segurada.is_empty():
		return
	var c := caixa_segurada
	caixa_segurada = {}
	mao_segurando = null
	var no: Node3D = c["no"]
	var pos := no.global_position
	if etapa == 3:
		if _dentro_da_zona(pos, ZONA_CONFERENCIA):
			if not c["divergente"]:
				c["estado"] = "conferencia_ok"
				_encaixar_na_mesa(c)
				_pontuar(100, true)
				_objetivo("Etapa 4 de 6 — Caixa certa na mesa! ✓", _restantes_texto())
			else:
				c["estado"] = "doca"
				_pontuar(-50, false)
				_objetivo("Ops! Essa caixa é divergência: " + str(c["motivo"]) + ".", "Leve para o palete vermelho de DIVERGÊNCIAS.")
		elif _dentro_da_zona(pos, ZONA_DIVERGENCIA):
			if c["divergente"]:
				c["estado"] = "divergencia_ok"
				_encaixar_divergencia(c)
				_pontuar(150, true)
				_objetivo("Etapa 4 de 6 — Divergência separada! ✓", _restantes_texto())
			else:
				c["estado"] = "doca"
				_pontuar(-50, false)
				_objetivo("Ops! Essa caixa está certinha na nota.", "Ela vai para a mesa de CONFERÊNCIA.")
		else:
			c["estado"] = "doca"
			c["velocidade_y"] = 0.0
		_verificar_fim_conferencia()
	elif etapa == 5:
		var alvo: Vector3 = prateleiras.get(c["nome"], Vector3.ZERO)
		if alvo != Vector3.ZERO and pos.distance_to(alvo) < 0.85:
			c["estado"] = "prateleira"
			no.global_position = alvo
			no.rotation = Vector3(0, deg_to_rad(-90), 0)
			_pontuar(120, true)
			_tocar("caixa")
			_verificar_fim_jogo()
		else:
			c["estado"] = "conferencia_ok"
			c["velocidade_y"] = 0.0
			_objetivo("Etapa 6 de 6 — Quase!", "Solte a caixa bem em frente ao vão com o nome “" + str(c["nome"]) + "”.")
	else:
		c["estado"] = "doca"
		c["velocidade_y"] = 0.0


func _dentro_da_zona(pos: Vector3, zona: Dictionary) -> bool:
	var centro: Vector3 = zona["centro"]
	return Vector2(pos.x - centro.x, pos.z - centro.z).length() <= float(zona["raio"])


func _encaixar_na_mesa(c: Dictionary) -> void:
	var indice := 0
	for outra in caixas:
		if outra["estado"] == "conferencia_ok" and outra != c:
			indice += 1
	var no: Node3D = c["no"]
	no.global_position = Vector3(-0.75 + float(indice % 3) * 0.68, 1.21, -1.72 + float(indice / 3) * 0.62)
	no.rotation = Vector3.ZERO
	_tocar("caixa")


func _encaixar_divergencia(c: Dictionary) -> void:
	var indice := 0
	for outra in caixas:
		if outra["estado"] == "divergencia_ok" and outra != c:
			indice += 1
	var no: Node3D = c["no"]
	no.global_position = Vector3(-3.45 + float(indice) * 0.7, 0.46, -0.4)
	no.rotation = Vector3.ZERO
	_tocar("caixa")


func _restantes_texto() -> String:
	var faltam := 0
	for c in caixas:
		if c["estado"] == "doca" or c["estado"] == "segurada":
			faltam += 1
	if faltam == 0:
		return "Tudo conferido!"
	return "Faltam %d caixa(s) para separar." % faltam


func _verificar_fim_conferencia() -> void:
	if etapa != 3:
		return
	for c in caixas:
		if c["estado"] == "doca" or c["estado"] == "segurada":
			return
	etapa = 4
	rotulo_dialogo.text = "Entregador: “Verificação feita!\nAgora lança aí no sistema.”"
	_objetivo("Etapa 5 de 6 — Confirme e lance no sistema.", "Aponte para a tela SISTEMA DO MERCADO e lance item por item.")
	_tocar("instrucao_lancar")


func _verificar_fim_jogo() -> void:
	if etapa != 5:
		return
	for c in caixas:
		if not c["divergente"] and c["estado"] != "prateleira":
			var faltam := 0
			for o in caixas:
				if not o["divergente"] and o["estado"] != "prateleira":
					faltam += 1
			_objetivo("Etapa 6 de 6 — Caixa na prateleira! ✓", "Faltam %d caixa(s)." % faltam)
			return
	etapa = 6
	var segundos := int(Time.get_ticks_msec() / 1000.0 - tempo_inicio)
	var bonus := maxi(0, 300 - segundos) if not modo_apresentacao else maxi(0, 180 - segundos)
	pontos += bonus
	var qtd_ok := 3 if modo_apresentacao else 5
	var qtd_div := 1 if modo_apresentacao else 2
	rotulo_final.text = "🎉 RECEBIMENTO CONCLUÍDO!\n———————————————\nPontuação: %d pontos\nCaixas conferidas: %d\nDivergências encontradas: %d\nErros: %d   •   Tempo: %ds\nBônus de tempo: +%d\n\nTrabalho de conferente nota dez!" % [pontos, qtd_ok, qtd_div, erros, segundos, bonus]
	painel_final.visible = true
	_objetivo("Missão cumprida! 🏆", "Aperte JOGAR DE NOVO para recomeçar.")
	_tocar("parabens")


# ---------------------------------------------------------------- controles
func _ao_apertar_botao(acao: String, mao: XRController3D) -> void:
	match acao:
		"trigger_click", "grip_click":
			_fechar_mao(mao, true)
			var alvo := _mirar(mao)
			if alvo:
				_ao_clicar(str(alvo.get_meta("tipo")), str(alvo.get_meta("id")), mao)
		"ax_button":
			if mao == mao_dir:
				_teleportar()
			else:
				_recentralizar()
		"by_button":
			_alternar_sentado()
		"menu_button":
			if etapa != 0:
				_mostrar_menu()


func _ao_soltar_botao(acao: String, mao: XRController3D) -> void:
	if acao == "trigger_click" or acao == "grip_click":
		_fechar_mao(mao, false)
		if mao == mao_segurando:
			_soltar_caixa()


func _mirar(mao: XRController3D) -> Area3D:
	var de := mao.global_position
	var para := de + (-mao.global_transform.basis.z) * 5.0
	var consulta := PhysicsRayQueryParameters3D.create(de, para, 2)
	consulta.collide_with_areas = true
	consulta.collide_with_bodies = false
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	if resultado.has("collider"):
		return resultado["collider"] as Area3D
	return null


func _ponto_teleporte() -> Vector3:
	var de := mao_dir.global_position
	var direcao := -mao_dir.global_transform.basis.z
	var para := de + direcao * 8.0
	var consulta := PhysicsRayQueryParameters3D.create(de, para, 1)
	consulta.collide_with_areas = false
	consulta.collide_with_bodies = true
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	if resultado.has("position"):
		var p: Vector3 = resultado["position"]
		p.x = clampf(p.x, -4.4, 4.4)
		p.z = clampf(p.z, -3.4, 4.4)
		p.y = 0.0
		return p
	return Vector3.INF


func _teleportar() -> void:
	var destino := _ponto_teleporte()
	if destino == Vector3.INF:
		return
	# Mantém a posição da cabeça dentro do espaço de jogo
	var deslocamento := destino - Vector3(camera.global_position.x, 0, camera.global_position.z)
	origem.global_position += deslocamento
	_tocar("clique")


func _recentralizar() -> void:
	# Volta para a posição inicial olhando para a doca
	origem.global_position = Vector3(0, altura_extra, 3.1)
	origem.rotation = Vector3.ZERO
	_tocar("clique")


func _alternar_sentado() -> void:
	sentado = not sentado
	altura_extra = 0.45 if sentado else 0.0
	origem.position.y = altura_extra
	_objetivo(rotulo_objetivo.text, "Modo " + ("sentado" if sentado else "em pé") + " ativado. Botão B/Y alterna.")
	_tocar("clique")


func _atualizar_painel_projecao() -> void:
	if projecao_ligada:
		var endereco := _endereco_projecao()
		var QR = load("res://scripts/qr.gd")
		sprite_qr.texture = QR.gerar_textura(endereco, 12)
		sprite_qr.visible = true
		rotulo_projecao.text = "Aponte a câmera do celular\npara o QR code ou abra no\nnavegador do projetor:\n\n" + endereco + "\n\n⚠ Só funciona na MESMA rede:\nQuest e computador no mesmo\nWi-Fi ou hotspot do celular.\nSem internet, sem login."
	else:
		sprite_qr.visible = false
		rotulo_projecao.text = "Projeção desligada.\n\nAperte LIGAR e o jogo gera\num link + QR code para abrir\nno navegador do projetor\nda sala, sem login da Meta.\n\n⚠ Quest e computador precisam\nestar na mesma rede/hotspot."

func _endereco_projecao() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return "http://" + ip + ":" + str(PORTA_PROJECAO)
	return "http://(IP do Quest no Wi-Fi):" + str(PORTA_PROJECAO)


func _alternar_projecao() -> void:
	if projecao_ligada:
		projecao_ligada = false
		for c in clientes_projecao:
			(c["peer"] as StreamPeerTCP).disconnect_from_host()
		clientes_projecao.clear()
		if servidor_projecao:
			servidor_projecao.stop()
			servidor_projecao = null
		_objetivo("Projeção desligada.", "")
		return
	servidor_projecao = TCPServer.new()
	if servidor_projecao.listen(PORTA_PROJECAO) == OK:
		projecao_ligada = true
		_objetivo("📺 Projeção ligada!", "No computador do projetor (mesmo Wi-Fi/hotspot), abra: " + _endereco_projecao())
	else:
		servidor_projecao = null
		_objetivo("Não consegui ligar a projeção.", "A porta pode estar ocupada; tente de novo.")


func _atualizar_projecao(delta: float) -> void:
	if not projecao_ligada or servidor_projecao == null:
		return
	while servidor_projecao.is_connection_available():
		var peer := servidor_projecao.take_connection()
		if peer:
			clientes_projecao.append({"peer": peer, "tipo": "aguardando", "buffer": PackedByteArray()})
	# Lê pedidos HTTP e responde página ou stream
	for c in clientes_projecao.duplicate():
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			clientes_projecao.erase(c)
			continue
		if c["tipo"] == "aguardando" and peer.get_available_bytes() > 0:
			var dados: Array = peer.get_data(mini(peer.get_available_bytes(), 4096))
			var pedido := (dados[1] as PackedByteArray).get_string_from_utf8()
			if "/stream" in pedido:
				c["tipo"] = "stream"
				peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: multipart/x-mixed-replace; boundary=quadro\r\nCache-Control: no-cache\r\n\r\n").to_utf8_buffer())
			else:
				var html := "<!DOCTYPE html><html lang='pt-BR'><head><meta charset='utf-8'><title>Itaplayse Minigame Logística — Projeção</title><style>body{background:#10222e;color:#eaf6ff;font-family:sans-serif;text-align:center;margin:0}img{width:100vw;height:auto}h1{font-size:22px;margin:10px}</style></head><body><h1>Itaplayse Minigame Logística — ao vivo do Quest</h1><img src='/stream'></body></html>"
				peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\n\r\n%s" % [html.to_utf8_buffer().size(), html]).to_utf8_buffer())
				peer.disconnect_from_host()
				clientes_projecao.erase(c)
	# Captura ~4 quadros/s só se houver espectador conectado (protege o FPS)
	tempo_captura -= delta
	var espectadores := clientes_projecao.filter(func(c): return c["tipo"] == "stream")
	if espectadores.is_empty() or tempo_captura > 0.0:
		return
	tempo_captura = 0.25
	var imagem := get_viewport().get_texture().get_image()
	if imagem == null or imagem.is_empty():
		return
	if imagem.get_width() > 960:
		imagem.resize(960, int(960.0 * imagem.get_height() / imagem.get_width()))
	var jpg := imagem.save_jpg_to_buffer(0.6)
	if jpg.is_empty():
		return
	var cabecalho := ("--quadro\r\nContent-Type: image/jpeg\r\nContent-Length: %d\r\n\r\n" % jpg.size()).to_utf8_buffer()
	for c in espectadores:
		var peer: StreamPeerTCP = c["peer"]
		peer.put_data(cabecalho)
		peer.put_data(jpg)
		peer.put_data("\r\n".to_utf8_buffer())

func _process(delta: float) -> void:
	tempo_anim += delta
	if personagem:
		# Fundo animado do menu: personagem respirando e balançando os braços.
		personagem.position.y = 0.03 * sin(tempo_anim * 2.0)
		personagem.rotation_degrees.y = -18.0 + 6.0 * sin(tempo_anim * 0.7)
		if braco_esq:
			braco_esq.rotation_degrees.x = 14.0 * sin(tempo_anim * 2.0)
		if braco_dir:
			braco_dir.rotation_degrees.x = -14.0 * sin(tempo_anim * 2.0)
	if caminhando and entregador:
		var balanco := sin(tempo_anim * 7.0) * 26.0
		ent_perna_esq.rotation_degrees.x = balanco
		ent_perna_dir.rotation_degrees.x = -balanco
		ent_braco_esq.rotation_degrees.x = -balanco * 0.7
		ent_braco_dir.rotation_degrees.x = balanco * 0.35
		entregador.position.y = absf(sin(tempo_anim * 7.0)) * 0.045
	elif entregador:
		ent_perna_esq.rotation_degrees.x = lerpf(ent_perna_esq.rotation_degrees.x, 0.0, delta * 8.0)
		ent_perna_dir.rotation_degrees.x = lerpf(ent_perna_dir.rotation_degrees.x, 0.0, delta * 8.0)
		ent_braco_esq.rotation_degrees.x = sin(tempo_anim * 1.8) * 5.0
		entregador.position.y = 0.0
	if caminhao_andando:
		for roda in rodas:
			(roda as MeshInstance3D).rotate_x(delta * 2.4)
	giro_cooldown = maxf(0.0, giro_cooldown - delta)
	_mover_jogador(delta)
	_atualizar_raios()
	_atualizar_caixa_segurada()
	_aplicar_gravidade(delta)
	_atualizar_dica_mira()
	_atualizar_projecao(delta)


func _mover_jogador(delta: float) -> void:
	if mao_esq == null:
		return
	var eixo := mao_esq.get_vector2("primary")
	if eixo.length() > 0.18:
		var frente := -camera.global_transform.basis.z
		frente.y = 0
		frente = frente.normalized()
		var lado := camera.global_transform.basis.x
		lado.y = 0
		lado = lado.normalized()
		var movimento := (lado * eixo.x - frente * eixo.y) * 1.7 * delta
		origem.global_position += movimento
		origem.global_position.x = clampf(origem.global_position.x, -4.4, 4.4)
		origem.global_position.z = clampf(origem.global_position.z, -3.4, 4.4)
	# Giro em passos (snap turn) no analógico direito — confortável e sem enjoo
	var eixo_dir := mao_dir.get_vector2("primary")
	if absf(eixo_dir.x) > 0.65 and giro_cooldown <= 0.0:
		var angulo := deg_to_rad(-30.0 if eixo_dir.x > 0 else 30.0)
		var centro := camera.global_position
		origem.global_position = centro + (origem.global_position - centro).rotated(Vector3.UP, angulo)
		origem.rotate_y(angulo)
		giro_cooldown = 0.32


func _atualizar_raios() -> void:
	for par in [[mao_esq, raio_esq], [mao_dir, raio_dir]]:
		var mao: XRController3D = par[0]
		var raio: MeshInstance3D = par[1]
		var alvo := _mirar(mao)
		var comprimento := 3.2
		if alvo:
			comprimento = mao.global_position.distance_to(alvo.global_position)
		raio.scale = Vector3(1, comprimento, 1)
		raio.position = Vector3(0, 0, -comprimento / 2.0)
	# Marcador de teleporte quando a mão direita aponta para o chão
	var destino := _ponto_teleporte()
	if destino != Vector3.INF and mao_dir.get_vector2("primary").length() < 0.1:
		marcador_teleporte.visible = true
		marcador_teleporte.global_position = destino + Vector3(0, 0.03, 0)
	else:
		marcador_teleporte.visible = false


func _atualizar_caixa_segurada() -> void:
	if caixa_segurada.is_empty() or mao_segurando == null:
		return
	var no: Node3D = caixa_segurada["no"]
	var alvo := mao_segurando.global_transform * Vector3(0, -0.08, -0.55)
	no.global_position = no.global_position.lerp(alvo, 0.35)
	no.rotation.y = mao_segurando.global_rotation.y


func _aplicar_gravidade(delta: float) -> void:
	for c in caixas:
		if c["estado"] != "doca" and c["estado"] != "conferencia_ok":
			continue
		var no: Node3D = c["no"]
		var chao_y := 0.28
		if c["estado"] == "conferencia_ok" and _dentro_da_zona(no.global_position, ZONA_CONFERENCIA):
			chao_y = 1.21
		if no.global_position.y > chao_y + 0.01:
			c["velocidade_y"] = float(c["velocidade_y"]) - 9.8 * delta
			no.global_position.y = maxf(chao_y, no.global_position.y + float(c["velocidade_y"]) * delta)
			if no.global_position.y <= chao_y + 0.01:
				c["velocidade_y"] = 0.0
				_tocar("caixa", -14.0)


func _atualizar_dica_mira() -> void:
	var alvo := _mirar(mao_dir)
	if alvo == null:
		alvo = _mirar(mao_esq)
	if alvo == apontado:
		return
	apontado = alvo
	if alvo == null:
		return
	if str(alvo.get_meta("tipo")) == "caixa" and etapa == 3:
		var indice := int(str(alvo.get_meta("id")))
		if indice >= 0 and indice < caixas.size():
			var c: Dictionary = caixas[indice]
			rotulo_dica.text = "Caixa: " + str(c["nome"]) + " — compare com a nota fiscal."
