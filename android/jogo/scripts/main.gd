extends Node3D
## Itaplayse Minigame Logística — versão Android (celular), jogo 3D jogável.
## Mesma missão da versão Quest v2: falar com o entregador -> conferir a nota
## fiscal -> autorizar a cancela -> caminhão entra de ré -> conferir caixa por
## caixa (certa na mesa, divergência/avaria no palete vermelho) -> lançamento
## no sistema -> guardar no estoque -> pontuação e resumo.
## Controles: joystick virtual analógico (esquerda) para andar, arrastar o
## lado direito da tela para olhar, botão grande de ação contextual.
## Paisagem (landscape): dois polegares, como jogo 3D de celular de verdade.

# Fase 1 visual: paleta lavada/dessaturada (tecnica, sem copiar asset).
const COR_CHAO := Color("#454b50")
const COR_PAREDE := Color("#3d545e")
const COR_AMARELO := Color("#d9b23c")
const COR_AZUL := Color("#3a6ea8")
const COR_BAU := Color("#c9cfd2")
const COR_PAPELAO := Color("#b08d64")
const COR_TEAL := Color("#3d9184")
const COR_LARANJA := Color("#c4743a")
const COR_VERMELHO := Color("#bf4638")
const COR_VERDE := Color("#4da873")
const COR_PAINEL := Color("#16262f")
const COR_TEXTO := Color("#eaf6ff")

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

# Zonas de entrega (centro e raio no plano XZ; raio generoso p/ toque)
const ZONA_CONFERENCIA := {"centro": Vector3(0.0, 0.0, -1.5), "raio": 1.45}
const ZONA_DIVERGENCIA := {"centro": Vector3(-3.1, 0.0, -0.4), "raio": 1.35}
const POS_NOTA := Vector3(0.75, 0.0, -1.25)
const POS_AUTORIZAR := Vector3(1.45, 0.0, -2.95)
const POS_TERMINAL := Vector3(2.5, 0.0, -1.9)

var jogador: Node3D
var cabeca: Node3D
var camera: Camera3D
var guinada := 0.0   # yaw
var inclinacao := 0.0  # pitch
var vetor_joy := Vector2.ZERO
var vetor_joy_alvo := Vector2.ZERO
var toques := {}  # index -> "joy" | "olhar"
var arrastando_mouse := false

var caminhao: Node3D
var rodas: Array = []
var entregador: Node3D
var ent_braco_esq: Node3D
var ent_braco_dir: Node3D
var ent_perna_esq: Node3D
var ent_perna_dir: Node3D
var cancela: Node3D
var alavanca: Node3D
var personagem: Node3D
var braco_esq: Node3D
var braco_dir: Node3D
var marcador: Node3D
var tempo_anim := 0.0
var caminhando := false
var ent_modo := "esperando"  # esperando|falando|dando_espaco|guiando|observando|comemorando
var tween_entregador: Tween = null
var caminhao_andando := false
var animando := false

var etapa := 0  # 0 menu, 1 entregador, 2 nota, 7 autorizar, 8 animação, 3 mercadoria, 4 lançamento, 5 guardar, 6 fim
var modo_apresentacao := false
var pontos := 0
var erros := 0
var acertos := 0
var tempo_inicio := 0.0
var volume_nivel := 1

var caixas: Array = []
var caixa_segurada: Dictionary = {}
var prateleiras := {}  # nome do produto -> posição mundial do vão
var lancados := {}

var jogadores_audio: Array = []
var indice_audio := 0

# UI 2D
var hud: CanvasLayer
var rotulo_objetivo: Label
var rotulo_dica: Label
var rotulo_pontos: Label
var rotulo_dialogo: Label
var botao_acao: Button
var botao_confirmar: Button
var botao_cancelar: Button
var botao_nota: Button
var botao_menu_ref: Button
var base_joy: Panel
var botao_joy: Panel
var luz_sol: DirectionalLight3D
var luzes_omni: Array = []  # OmniLight3D quentes (doca/conferência/estoque)
var poeira_doca: GPUParticles3D  # poeira no feixe da doca (toggle por qualidade)
var mao_fps: Node3D
var modelo_maos_fps: Node3D
var mao_item: Node3D  # item da pochete equipado, preso à câmera
var empilhadeira: Node3D
var rodas_empilhadeira: Array = []
var giroflex: MeshInstance3D
var funcionario_transpalete: Node3D
var ft_perna_esq: Node3D
var ft_perna_dir: Node3D
var botao_pochete: Button
# HUD v3.2: botões circulares só com ícone + minimapa (só Android)
var minimapa: Control
var minimapa_grande: Control
var painel_mapa: Control
var mapa_aberto := false
var tempo_mapa := 0.0
var setas_joy: Array = []  # [Label, Vector2 direcao] chevrons do analógico
var badge_pochete: TextureRect  # checkzinho quando há item equipado
var acao_disponivel := false  # p/ pulso do botão principal
var confirmar_disponivel := false
var painel_pochete: Control
var caixa_pochete: PanelContainer
var ziper_cursor: Panel
var botoes_itens := {}
var item_equipado := ""  # id do item da pochete na mão ("" = nenhum)
var bonus_nota_pochete := false
# Pausa de verdade + configurações salvas
var pausado := false
var vol_geral := 0.8
var vol_musica := 0.7
var vol_efeitos := 0.9
var vol_vozes := 1.0
var mao_dominante := "ambas"  # ambas|direita (layout atual) | esquerda (espelhado)
var sensibilidade := 1.0
var sliders_audio := {}
var rotulos_audio := {}
var slider_sens: HSlider
var rotulo_sens: Label
var origem_configuracoes := "menu"  # menu|pausa
var sobre_volta_pausa := false
var tutorial_volta_pausa := false
# Menu panorâmico + partida em ondas + tutorial jogável
var caminhoes_rua: Array = []  # {no, tipo, fase} animados na frente da empresa
var ent_camisa: Array = []  # malhas do uniforme do entregador (cor por onda)
var onda_atual := 1
var total_ondas := 5
var onda_qtd_ok := 5
var qtd_produtos_nota := 5
var evento_onda := ""
var rng := RandomNumberGenerator.new()
var cores_entregador_usadas: Array = []
var modo_tutorial := false
var tutorial_feito := false
var fala_chegada := ""
const CORES_ENTREGADOR := [Color("#e07b2a"), Color("#2470c8"), Color("#2fbf71"), Color("#d93a2b"), Color("#8e44ad"), Color("#f2c230"), Color("#1f9e8f"), Color("#e84393")]
const FALAS_CHEGADA := [
	"Bom dia! Chegou a entrega. Aqui está a nota fiscal, confere aí.",
	"Opa, cheguei! Nota na mão — confere pra eu encostar o caminhão.",
	"Salve! Mercadoria fresquinha na doca. Dá uma olhada na nota.",
	"Bom dia, conferente! Hoje o baú veio cheio, hein? Nota aqui.",
	"E aí! Entrega da Itaplayse na área. Confere a nota com calma.",
	"Cheguei, cheguei! Assina a conferência que eu já manobro de ré.",
]
const FALAS_DIVERGENCIA := [
	"Qualquer divergência, separa ali no palete vermelho.",
	"Se vier item trocado ou avariado, palete vermelho nele.",
	"Olho vivo: o que não bate com a nota vai pra divergências.",
	"Achou avaria? Separa e lacra, que eu levo de volta.",
]
# Personalização de controles (estilo PUBG) + qualidade/desempenho
var layout_padrao := {
	"joy": Vector2(0.030, 0.618), "acao": Vector2(0.842, 0.697),
	"confirmar": Vector2(0.724, 0.556), "cancelar": Vector2(0.724, 0.742),
	"nota": Vector2(0.860, 0.515), "menu": Vector2(0.928, 0.017),
	"pochete": Vector2(0.052, 0.442), "minimapa": Vector2(0.011, 0.017),
}
var layout_controles := {}
var escala_controles := 1.0
var opacidade_controles := 0.95
var editando_controles := false
var origem_personalizacao := "opcoes"
var arrastando_controle := ""
var desloc_arrasto := Vector2.ZERO
var painel_personalizacao: Control
var slider_tamanho: HSlider
var slider_opacidade: HSlider
var rotulo_tamanho: Label
var rotulo_opacidade: Label
var qualidade := "automatica"  # automatica|leve|media|alta
var escala_render := 0.85
var tempo_fps := 0.0
var cache_materiais := {}
var cache_modelos := {}  # nome -> PackedScene (ou null se falhou): carrega 1x
var paineis := {}  # nome -> raiz (Control)
var elementos_hud: Array = []  # HUD de jogo, escondido com painel/menu aberto
var rotulo_splash: Label
var coluna_menu: VBoxContainer
var rotulos_3d: Array = []
var tempo_rotulos := 0.0
var ui_aberta := true
var tutorial_pagina := 0
var tutorial_apresentacao := false
var tutorial_volta_menu := false
var acao_atual := {}  # {tipo, id, rotulo}

const TUTORIAL_PAGINAS := [
	"CONTROLES (estilo FPS de celular)\n\nAnalógico da esquerda: andar (empurrar\naté o fim = correr). Arrastar o lado\ndireito da tela: olhar. Mira no centro\nacende verde no alvo.\n\nBotões são só ícones, sem legenda:\n✋ mãozinha = interagir/pegar/soltar\n✔ check azul = entregar/guardar na zona\n↩ seta vermelha = devolver a caixa\n🧾 nota = reler a nota fiscal\n👝 pochete = seus itens (bônus, nunca trava)\n❚❚ pausa no canto. Minimapa no canto\nsuperior: toque para ampliar.\nA seta amarela mostra onde ir.",
	"A CHEGADA\n\nO entregador vem andando até você\ne entrega a NOTA FISCAL. Confira a\nnota e aperte o botão do poste\nAUTORIZAR ENTRADA para o caminhão\nentrar de ré na doca.",
	"CONFERÊNCIA E ESTOQUE\n\nConfira caixa por caixa: a certa vai\npara a MESA; a errada ou avariada,\npara o palete vermelho DIVERGÊNCIAS.\nDepois lance cada item no SISTEMA\ne guarde cada caixa no vão da\nprateleira com o nome do produto.\n\nErrar desconta ponto, mas nada trava.",
]


# Pochete diegética: 6 itens, bônus nas interações certas, nunca trava.
const ITENS_POCHETE := [
	{"id": "estilete", "nome": "Estilete", "arquivo": "estilete", "uso": "abre caixa na mesa", "cor": Color("#f2c230")},
	{"id": "caneta", "nome": "Caneta", "arquivo": "caneta", "uso": "assina a nota", "cor": Color("#2470c8")},
	{"id": "prancheta", "nome": "Prancheta", "arquivo": "prancheta", "uso": "confere a nota", "cor": Color("#8a6238")},
	{"id": "nota", "nome": "Nota fiscal", "arquivo": "nota-fiscal", "uso": "consulta rápida", "cor": Color("#e8edf2")},
	{"id": "leitor", "nome": "Leitor de código", "arquivo": "leitor-codigo-barras", "uso": "bipa a caixa (+2)", "cor": Color("#263238")},
	{"id": "fita", "nome": "Fita adesiva", "arquivo": "fita-adesiva", "uso": "lacra caixa avariada", "cor": Color("#d9c9a3")},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_carregar_config()
	_montar_jogador()
	_montar_cenario()
	_montar_personagem()
	_montar_marcador()
	_montar_audio()
	_montar_ui()
	_aplicar_qualidade()
	_mostrar_menu()
	_modo_teste()


# ---------------------------------------------------------------- construção 3D
func _material(cor: Color) -> StandardMaterial3D:
	var chave := cor.to_html()
	if cache_materiais.has(chave):
		return cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.9
	cache_materiais[chave] = m
	return m


func _sombra_falsa(pai: Node, raio: float, opacidade := 0.28, escala_z := 1.0, deslocamento := Vector3.ZERO) -> MeshInstance3D:
	# Sombra de contato barata (sem shadow map): quad horizontal com
	# gradiente suave (blob_sombra.png) ancora o objeto no chão sem a
	# borda dura do cilindro antigo. escala_z alonga p/ objetos compridos
	# (caminhão, rack, mesa); deslocamento posiciona fora da origem do pai.
	var mi := MeshInstance3D.new()
	mi.name = "SombraContato"
	var quad := QuadMesh.new()
	quad.size = Vector2(raio * 2.0, raio * 2.0 * escala_z)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://texturas/blob_sombra.png"):
		m.albedo_texture = load("res://texturas/blob_sombra.png")
	# O gradiente já cai p/ zero na borda; o pico precisa ser mais forte
	# que o alfa uniforme antigo p/ ancorar igual (teto 0.55).
	m.albedo_color = Color(0, 0, 0, clampf(opacidade * 1.8, 0.0, 0.55))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material = m
	mi.mesh = quad
	mi.rotation_degrees = Vector3(-90, 0, 0)
	mi.position = Vector3(0, 0.018, 0) + deslocamento
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _ao_canto(pai: Node, pos: Vector3, tam: Vector2, rot_y := 0.0, opacidade := 0.4) -> void:
	# AO assado barato: quad vertical com gradiente escuro na base
	# (ao_canto.png), encostado em rodapé/base de rack. Substitui SSAO.
	var mi := MeshInstance3D.new()
	mi.name = "AOCanto"
	var quad := QuadMesh.new()
	quad.size = tam
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://texturas/ao_canto.png"):
		m.albedo_texture = load("res://texturas/ao_canto.png")
	m.albedo_color = Color(0, 0, 0, opacidade)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material = m
	mi.mesh = quad
	mi.position = pos
	mi.rotation_degrees = Vector3(0, rot_y, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


func _halo_luminaria(pai: Node, pos: Vector3) -> void:
	# Halo fake (substituto de glow, que fica desligado): billboard
	# aditivo quente no ponto da luminária emissiva.
	var mi := MeshInstance3D.new()
	mi.name = "HaloLuminaria"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 1.5)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://texturas/halo_luminaria.png"):
		m.albedo_texture = load("res://texturas/halo_luminaria.png")
	m.albedo_color = Color(1.0, 0.86, 0.62, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material = m
	mi.mesh = quad
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


func _montar_poeira_doca() -> void:
	# Poeira no feixe de luz da doca: 1 emissor GPUParticles3D barato,
	# quads billboard pequenos, alfa baixo. Liga/desliga por qualidade
	# (ver _aplicar_qualidade): fora no leve e na automática-baixa.
	poeira_doca = GPUParticles3D.new()
	poeira_doca.name = "PoeiraDoca"
	poeira_doca.position = Vector3(-2.9, 2.0, -3.6)
	poeira_doca.amount = 90
	poeira_doca.lifetime = 6.0
	poeira_doca.preprocess = 6.0
	poeira_doca.randomness = 1.0
	poeira_doca.visibility_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 6, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.6, 1.4, 1.2)
	pm.direction = Vector3(0.15, -0.2, 0.35)
	pm.spread = 35.0
	pm.gravity = Vector3(0, -0.03, 0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.16
	pm.damping_min = 0.02
	pm.damping_max = 0.06
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.color = Color(1.0, 0.93, 0.80, 0.16)
	poeira_doca.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://texturas/poeira_particula.png"):
		m.albedo_texture = load("res://texturas/poeira_particula.png")
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material = m
	poeira_doca.draw_pass_1 = quad
	poeira_doca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(poeira_doca)


func _material_textura(caminho: String, repeticao := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(caminho):
		m.albedo_texture = load(caminho)
		m.albedo_color = Color(0.94, 0.93, 0.92)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_scale = repeticao
	m.roughness = 0.92
	return m


func _material_emissivo(cor: Color, energia := 1.6) -> StandardMaterial3D:
	# Emissivo barato p/ luminárias/janelas: brilha sem luz de verdade.
	var chave := "emissivo_" + cor.to_html() + "_" + str(energia)
	if cache_materiais.has(chave):
		return cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	m.roughness = 0.6
	cache_materiais[chave] = m
	return m


func _aabb_local(raiz: Node3D, no: Node) -> AABB:
	# Caixa envolvente de todos os MeshInstance3D, no espaço local de `raiz`.
	var resultado := AABB()
	var primeiro := true
	var pilha: Array = [no]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		for filho in atual.get_children():
			pilha.append(filho)
		if atual is MeshInstance3D:
			var mi := atual as MeshInstance3D
			if mi.mesh == null:
				continue
			var rel := raiz.global_transform.affine_inverse() * mi.global_transform
			var caixa: AABB = rel * mi.get_aabb()
			if primeiro:
				resultado = caixa
				primeiro = false
			else:
				resultado = resultado.merge(caixa)
	return resultado


func _carregar_modelo(nome: String, pai: Node, pos: Vector3, altura_alvo: float, rot_y := 0.0) -> Node3D:
	# Slot de modelo 3D: se res://modelos/<nome>.glb existir, instancia,
	# auto-escala pela AABB p/ a altura alvo, centra em XZ e apoia a base
	# em pos.y. Se não existir, retorna null e o molde procedural continua.
	var caminho := "res://modelos/" + nome + ".glb"
	if not ResourceLoader.exists(caminho):
		return null
	if cache_modelos.has(nome):
		var guardado = cache_modelos[nome]
		if guardado == null:
			return null
		var instancia_cache: Node = (guardado as PackedScene).instantiate()
		return _instanciar_modelo(nome, instancia_cache, pai, pos, altura_alvo, rot_y)
	var recurso: Resource = load(caminho)
	if recurso is PackedScene:
		cache_modelos[nome] = recurso
	elif recurso == null:
		cache_modelos[nome] = null
		return null
	var instancia: Node = null
	if recurso is PackedScene:
		instancia = (recurso as PackedScene).instantiate()
	elif recurso is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = recurso as Mesh
		instancia = mi
	if instancia == null or not (instancia is Node3D):
		return null
	return _instanciar_modelo(nome, instancia, pai, pos, altura_alvo, rot_y)


func _instanciar_modelo(nome: String, instancia: Node, pai: Node, pos: Vector3, altura_alvo: float, rot_y: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Modelo_" + nome
	raiz.position = pos
	raiz.rotation_degrees.y = rot_y
	pai.add_child(raiz)
	raiz.add_child(instancia)
	var no3d := instancia as Node3D
	var caixa := _aabb_local(raiz, no3d)
	var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	if maior > 0.001 and altura_alvo > 0.0:
		var referencia := caixa.size.y if caixa.size.y > 0.01 else maior
		no3d.scale = no3d.scale * (altura_alvo / referencia)
		caixa = _aabb_local(raiz, no3d)
		no3d.position += Vector3(-caixa.get_center().x, -caixa.position.y, -caixa.get_center().z)
	# Sem sombra projetada nos modelos decorativos: barato no C71 e a
	# sombra falsa de contato já ancora o objeto no chão.
	var pilha: Array = [no3d]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		for filho in atual.get_children():
			pilha.append(filho)
		if atual is MeshInstance3D:
			(atual as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if nome == "caminhao-bau":
		_dessaturar_modelo(raiz)
	return raiz


func _dessaturar_modelo(raiz: Node, forca := 0.45) -> void:
	# Baú branco estourado -> cinza lavado. Duplica o material por
	# instância (override de superfície) p/ não mutar o recurso
	# compartilhado do GLB/cache.
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		for filho in atual.get_children():
			pilha.append(filho)
		if atual is MeshInstance3D:
			var mi := atual as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in range(mi.mesh.get_surface_count()):
				var mat := mi.get_surface_override_material(i)
				if mat == null:
					mat = mi.mesh.surface_get_material(i)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.albedo_color = dup.albedo_color.lerp(Color(0.76, 0.78, 0.79, dup.albedo_color.a), forca)
					dup.roughness = maxf(dup.roughness, 0.85)
					mi.set_surface_override_material(i, dup)


func _slot_modelo(nome: String, pai: Node, pos: Vector3, altura_alvo: float, rot_y: float, molde: Node3D) -> Node3D:
	# Tenta o GLB sobre o molde procedural: se carregar, esconde o molde.
	var modelo := _carregar_modelo(nome, pai, pos, altura_alvo, rot_y)
	if modelo != null and molde != null:
		molde.visible = false
	return modelo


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
	mesh.radial_segments = 10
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


func _rotulo(pai: Node, texto: String, pos: Vector3, tamanho := 64, cor := COR_TEXTO, billboard := true, escala := 0.0022) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tamanho
	l.pixel_size = escala
	l.modulate = cor
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.no_depth_test = false
	l.render_priority = 2
	l.outline_render_priority = 1
	l.alpha_scissor_threshold = 0.08
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.position = pos
	l.set_meta("fonte", tamanho)
	rotulos_3d.append(l)
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pai.add_child(l)
	return l


func _placa(texto: String, pos: Vector3, cor: Color) -> void:
	_caixa_mesh(self, pos + Vector3(0, 0, -0.04), Vector3(2.0, 0.42, 0.05), cor)
	_rotulo(self, texto, pos + Vector3(0, 0, 0.10), 54 if texto.length() <= 12 else 40, Color.WHITE, false)


func _montar_jogador() -> void:
	jogador = Node3D.new()
	jogador.position = Vector3(0, 0, 3.3)
	add_child(jogador)
	cabeca = Node3D.new()
	cabeca.position = Vector3(0, 1.62, 0)
	jogador.add_child(cabeca)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.08
	camera.far = 70.0
	cabeca.add_child(camera)
	# Mãozinha com luva amarela no canto inferior direito (clima de funcionário)
	var mao := Node3D.new()
	mao_fps = mao
	mao.position = Vector3(0.37, -0.39, -0.68)
	mao.scale = Vector3.ONE * 0.68
	mao.rotation_degrees = Vector3(18, -12, 0)
	camera.add_child(mao)
	_caixa_mesh(mao, Vector3(0, -0.02, 0.16), Vector3(0.13, 0.13, 0.2), COR_TEAL)
	_caixa_mesh(mao, Vector3(0, 0, -0.03), Vector3(0.115, 0.055, 0.16), Color("#e0a81e"))
	_caixa_mesh(mao, Vector3(0, 0.035, -0.03), Vector3(0.12, 0.025, 0.16), COR_AMARELO)
	for i in range(4):
		_caixa_mesh(mao, Vector3(-0.045 + float(i) * 0.03, -0.01, -0.14), Vector3(0.026, 0.04, 0.09), COR_AMARELO)
	# Slot GLB das mãos (se existir, substitui a mãozinha procedural)
	modelo_maos_fps = _slot_modelo("maos-funcionario", camera, Vector3(0.37, -0.58, -0.68), 0.34, 180.0, mao)
	if modelo_maos_fps == null:
		modelo_maos_fps = _slot_modelo("mao-direita", camera, Vector3(0.37, -0.58, -0.68), 0.34, 180.0, mao)
	# Item da pochete equipado aparece aqui, na mãozinha FPS
	mao_item = Node3D.new()
	mao_item.position = Vector3(0.335, -0.315, -0.60)
	mao_item.rotation_degrees = Vector3(12, -18, 0)
	camera.add_child(mao_item)


func _montar_cenario() -> void:
	# Galpão de verdade (mapa maior): paredes x=±8.6, fundo z=7.6, altura
	# 5.2. Os objetos da missão ficam onde estavam; o espaço novo é
	# ambientação viva (racks, separação, escritório, corredores laterais).
	# Sol quente inclinado entrando pela doca (frente aberta, z negativo);
	# sombra projetada só na qualidade alta (ver _aplicar_qualidade).
	var luz := DirectionalLight3D.new()
	luz_sol = luz
	luz.rotation_degrees = Vector3(-42, 168, 0)
	luz.light_color = Color("#f2d7b4")
	luz.light_energy = 1.15
	luz.shadow_enabled = false
	luz.directional_shadow_max_distance = 32.0
	add_child(luz)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# Fase 1: grade lavado — fundo/ambiente dessaturados, ACES com
	# exposição manual, glow explicitamente desligado (halo fake no
	# lugar), fog leve casando com o fundo, saturação baixa.
	env.background_color = Color("#93a7b4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c3ccd2")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = false
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.82
	env.fog_enabled = true
	env.fog_light_color = Color("#9db0ba")
	env.fog_light_energy = 0.9
	env.fog_density = 0.004
	ambiente.environment = env
	add_child(ambiente)
	# 3 OmniLights quentes sem sombra, alcance curto: doca, conferência
	# e estoque/separação. Na qualidade leve as extras desligam.
	luzes_omni.clear()
	for dados in [[Vector3(-2.9, 3.3, -2.6), 0.75, 7.5], [Vector3(0, 3.6, -0.4), 0.55, 6.5], [Vector3(5.6, 3.8, 2.8), 0.5, 7.5]]:
		var omni := OmniLight3D.new()
		omni.position = dados[0]
		omni.light_color = Color("#f0d2ac")
		omni.light_energy = dados[1]
		omni.omni_range = dados[2]
		omni.omni_attenuation = 1.4
		omni.shadow_enabled = false
		omni.set_meta("energia_base", dados[1])
		add_child(omni)
		luzes_omni.append(omni)

	_caixa_mesh(self, Vector3(0, -0.05, 0.6), Vector3(18.5, 0.1, 25), COR_CHAO, "Chao", "res://texturas/piso_concreto.png", Vector3(3, 4, 1))  # tile ~6 m, junta a cada ~3 m
	_caixa_mesh(self, Vector3(0, -0.04, -9.5), Vector3(18.5, 0.08, 7), Color("#2c3138"), "Rua", "res://texturas/asfalto.png", Vector3(3, 1, 1))  # tile ~6-7 m
	_caixa_mesh(self, Vector3(0, 0.012, -2.6), Vector3(15, 0.025, 0.18), COR_AMARELO)
	_caixa_mesh(self, Vector3(-2.2, 0.012, 0.6), Vector3(0.18, 0.025, 8.5), COR_AMARELO)
	# Guias do caminhão na doca (linhas no piso, elevadas p/ não piscar)
	for x in [-4.25, -1.55]:
		_caixa_mesh(self, Vector3(x, 0.02, -4.6), Vector3(0.16, 0.02, 4.4), COR_AMARELO)
	_caixa_mesh(self, Vector3(-2.9, 0.02, -2.45), Vector3(2.9, 0.02, 0.16), Color.WHITE)
	# Paredes do galpão (altura 5.2) — frente aberta p/ a doca/pátio
	_caixa_mesh(self, Vector3(0, 2.6, 7.6), Vector3(17.6, 5.2, 0.2), COR_PAREDE, "ParedeFundo", "res://texturas/parede_galpao.png", Vector3(3.5, 1, 1))  # repete so em U, base suja no chao
	_caixa_mesh(self, Vector3(-8.6, 2.6, 1.9), Vector3(0.2, 5.2, 11.6), COR_PAREDE, "ParedeE", "res://texturas/parede_galpao.png", Vector3(2.5, 1, 1))
	_caixa_mesh(self, Vector3(8.6, 2.6, 1.9), Vector3(0.2, 5.2, 11.6), COR_PAREDE, "ParedeD", "res://texturas/parede_galpao.png", Vector3(2.5, 1, 1))
	# Faixa de cor na base das paredes (leitura de galpão industrial)
	_caixa_mesh(self, Vector3(0, 0.55, 7.48), Vector3(17.4, 1.1, 0.06), Color("#2c5a4e"))
	_caixa_mesh(self, Vector3(-8.48, 0.55, 1.9), Vector3(0.06, 1.1, 11.5), Color("#2c5a4e"))
	_caixa_mesh(self, Vector3(8.48, 0.55, 1.9), Vector3(0.06, 1.1, 11.5), Color("#2c5a4e"))
	# AO assado no rodapé das paredes (gradiente, sem SSAO)
	_ao_canto(self, Vector3(0, 0.3, 7.44), Vector2(17.4, 0.6), 180.0, 0.38)
	_ao_canto(self, Vector3(-8.44, 0.3, 1.9), Vector2(11.5, 0.6), 90.0, 0.38)
	_ao_canto(self, Vector3(8.44, 0.3, 1.9), Vector2(11.5, 0.6), -90.0, 0.38)
	_rotulo(self, "MERCADO BOM PREÇO — DOCA DE RECEBIMENTO", Vector3(0, 4.55, 7.35), 72, Color.WHITE)
	# Vigas do teto + terças (sem laje sólida: o sol da doca continua entrando)
	for z in [-2.6, 0.4, 3.4, 6.4]:
		_caixa_mesh(self, Vector3(0, 5.05, z), Vector3(17.2, 0.28, 0.22), Color("#37474f"))
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_caixa_mesh(self, Vector3(x, 5.28, 1.9), Vector3(0.18, 0.18, 11.4), Color("#546e7a"))
	# Colunas com base amarela de proteção
	for pos in [Vector3(-8.25, 0, -2.6), Vector3(-8.25, 0, 1.9), Vector3(-8.25, 0, 6.2), Vector3(8.25, 0, -2.6), Vector3(8.25, 0, 1.9), Vector3(8.25, 0, 6.2), Vector3(-5.5, 0, 7.25), Vector3(5.5, 0, 7.25)]:
		_caixa_mesh(self, pos + Vector3(0, 2.6, 0), Vector3(0.34, 5.2, 0.34), Color("#546e7a"))
		_caixa_mesh(self, pos + Vector3(0, 0.5, 0), Vector3(0.44, 1.0, 0.44), COR_AMARELO)
	# Portal da doca: pilares + viga + placa (a "porta" por onde o baú entra de ré)
	for x in [-4.55, -1.25]:
		_caixa_mesh(self, Vector3(x, 1.9, -3.85), Vector3(0.4, 3.8, 0.4), Color("#546e7a"))
		_caixa_mesh(self, Vector3(x, 0.5, -3.85), Vector3(0.5, 1.0, 0.5), COR_AMARELO)
	_caixa_mesh(self, Vector3(-2.9, 3.95, -3.85), Vector3(3.9, 0.42, 0.4), Color("#37474f"))
	_placa("DOCA 01", Vector3(-2.9, 3.95, -3.58), COR_AZUL)
	# Prédios vizinhos nas laterais da rua (profundidade barata)
	for dados in [[-15.5, -14.0, 4.5], [15.5, -14.5, 5.2], [-16.0, -8.0, 3.4], [16.0, -8.5, 4.0]]:
		_caixa_mesh(self, Vector3(dados[0], dados[2] / 2.0, dados[1]), Vector3(4.2, dados[2], 3.0), Color("#66798a"), "PredioVizinho", "res://texturas/parede_galpao.png", Vector3(1, 1, 1))
	_montar_fachada()

	_montar_caminhao()
	_montar_portaria()
	_montar_entregador()
	_montar_mesa_conferencia()
	_montar_zona_divergencia()
	_montar_terminal()
	_montar_prateleiras()
	_montar_galpao()
	_placa("DESPACHO", Vector3(-8.3, 3.6, 2.8), Color("#155e8a"))
	_placa("SEPARAÇÃO", Vector3(6.1, 3.1, 7.35), Color("#2e7d32"))
	_placa("ARMAZENAGEM", Vector3(0.6, 4.05, 7.35), Color("#6a4c00"))
	_montar_detalhes_cenario()
	_montar_ambiente_vivo()
	_montar_poeira_doca()


func _rack_porta_paletes(centro: Vector3, rot_y: float, comprimento: float, com_slot := false) -> void:
	# Rack alto porta-paletes (molde pixelado): montantes azuis, longarinas
	# laranjas e caixas/paletes nos níveis. Slot GLB prateleira-industrial
	# substitui o molde de UM rack (o da lateral direita).
	var suporte := Node3D.new()
	suporte.position = centro
	suporte.rotation_degrees.y = rot_y
	add_child(suporte)
	var molde := Node3D.new()
	suporte.add_child(molde)
	var cores := [COR_PAPELAO, Color("#a98a68"), Color("#7d9db3"), Color("#ddd6c4"), Color("#7d5f45")]
	var vaos := int(comprimento / 1.5)
	for i in range(vaos + 1):
		var x := -comprimento / 2.0 + float(i) * 1.5
		_caixa_mesh(molde, Vector3(x, 1.9, -0.42), Vector3(0.12, 3.8, 0.12), COR_AZUL)
		_caixa_mesh(molde, Vector3(x, 1.9, 0.42), Vector3(0.12, 3.8, 0.12), COR_AZUL)
	for nivel in range(3):
		var y := 0.55 + float(nivel) * 1.25
		_caixa_mesh(molde, Vector3(0, y, 0.44), Vector3(comprimento, 0.14, 0.08), COR_LARANJA)
		_caixa_mesh(molde, Vector3(0, y, -0.44), Vector3(comprimento, 0.14, 0.08), COR_LARANJA)
		for i in range(vaos):
			var x := -comprimento / 2.0 + 0.75 + float(i) * 1.5
			_caixa_mesh(molde, Vector3(x, y + 0.12, 0), Vector3(1.25, 0.1, 0.95), Color("#a67c52"), "PaleteRack", "res://texturas/madeira_palete.png")
			if (i + nivel) % 4 != 3:  # alguns vaos vazios, como estoque real
				_caixa_mesh(molde, Vector3(x - 0.3, y + 0.48, 0), Vector3(0.55, 0.62, 0.7), cores[(i + nivel) % cores.size()])
				_caixa_mesh(molde, Vector3(x + 0.32, y + 0.44, 0.05), Vector3(0.5, 0.54, 0.65), cores[(i + nivel + 2) % cores.size()])
	_sombra_falsa(suporte, comprimento * 0.49, 0.20, 1.5 / comprimento)
	_ao_canto(suporte, Vector3(0, 0.28, 0.50), Vector2(comprimento, 0.55), 0.0, 0.42)
	_ao_canto(suporte, Vector3(0, 0.28, -0.50), Vector2(comprimento, 0.55), 180.0, 0.42)
	if com_slot:
		_slot_modelo("prateleira-industrial", suporte, Vector3.ZERO, 3.8, 0.0, molde)


func _pessoa_procedural(pai: Node, camisa: Color, calca: Color, pele: Color, colete := false, com_sombra := true) -> Dictionary:
	# Boneco ambiente simples (molde), com pernas/braços articuláveis.
	var corpo := Node3D.new()
	pai.add_child(corpo)
	var pernas: Array = []
	for lado in [-0.14, 0.14]:
		var perna := Node3D.new()
		perna.position = Vector3(lado, 0.88, 0)
		corpo.add_child(perna)
		_caixa_mesh(perna, Vector3(0, -0.4, 0), Vector3(0.24, 0.8, 0.28), calca)
		_caixa_mesh(perna, Vector3(0, -0.84, 0.05), Vector3(0.26, 0.1, 0.4), Color("#263238"))
		pernas.append(perna)
	_caixa_mesh(corpo, Vector3(0, 1.22, 0), Vector3(0.62, 0.7, 0.35), camisa)
	if colete:
		_caixa_mesh(corpo, Vector3(0, 1.22, 0.19), Vector3(0.56, 0.62, 0.04), COR_AMARELO)
		_caixa_mesh(corpo, Vector3(0, 1.22, 0.22), Vector3(0.56, 0.09, 0.02), Color("#e8edf2"))
	var bracos: Array = []
	for lado in [-0.43, 0.43]:
		var braco := Node3D.new()
		braco.position = Vector3(lado, 1.5, 0)
		corpo.add_child(braco)
		_caixa_mesh(braco, Vector3(0, -0.3, 0), Vector3(0.21, 0.6, 0.25), camisa)
		_caixa_mesh(braco, Vector3(0, -0.66, 0), Vector3(0.19, 0.17, 0.23), pele)
		bracos.append(braco)
	_caixa_mesh(corpo, Vector3(0, 1.86, 0), Vector3(0.5, 0.5, 0.5), pele)
	_caixa_mesh(corpo, Vector3(-0.11, 1.9, 0.26), Vector3(0.08, 0.11, 0.02), Color("#10222e"))
	_caixa_mesh(corpo, Vector3(0.11, 1.9, 0.26), Vector3(0.08, 0.11, 0.02), Color("#10222e"))
	_caixa_mesh(corpo, Vector3(0, 2.15, 0), Vector3(0.56, 0.13, 0.56), COR_AZUL)
	_caixa_mesh(corpo, Vector3(0, 2.07, 0.4), Vector3(0.48, 0.05, 0.28), COR_AZUL)
	# Blob no pai, NAO no corpo/molde: quando o GLB entra e esconde o
	# molde, a sombra de contato continua visivel.
	if com_sombra:
		_sombra_falsa(pai, 0.46)
	return {"corpo": corpo, "perna_esq": pernas[0], "perna_dir": pernas[1], "braco_esq": bracos[0], "braco_dir": bracos[1]}


func _montar_galpao() -> void:
	# Racks altos nas laterais e no fundo (corredores livres p/ o ambiente
	# vivo e p/ o jogador passear sem bloquear o fluxo da missão).
	_rack_porta_paletes(Vector3(-7.95, 0, 1.2), 90.0, 7.5)
	_rack_porta_paletes(Vector3(7.95, 0, 1.8), -90.0, 6.0, true)
	_rack_porta_paletes(Vector3(0.6, 0, 6.95), 180.0, 4.5)
	# --- Escritório / terminal ampliado (canto esquerdo do fundo)
	var escritorio := Node3D.new()
	escritorio.position = Vector3(-5.9, 0, 6.55)
	add_child(escritorio)
	_caixa_mesh(escritorio, Vector3(0, 0.78, 0), Vector3(2.3, 0.09, 0.95), Color("#8a6238"))
	for p in [Vector3(-1.05, 0.39, -0.4), Vector3(1.05, 0.39, -0.4), Vector3(-1.05, 0.39, 0.4), Vector3(1.05, 0.39, 0.4)]:
		_caixa_mesh(escritorio, p, Vector3(0.09, 0.78, 0.09), Color("#37474f"))
	var molde_pc := Node3D.new()
	molde_pc.position = Vector3(-0.45, 0.83, -0.1)
	escritorio.add_child(molde_pc)
	_caixa_mesh(molde_pc, Vector3(0, 0.3, 0), Vector3(0.72, 0.48, 0.05), COR_PAINEL)
	var tela_pc := _caixa_mesh(molde_pc, Vector3(0, 0.3, -0.035), Vector3(0.64, 0.4, 0.02), Color("#35c4ff"))
	tela_pc.mesh.material = _material_emissivo(Color("#1d7ea8"), 0.9)
	_caixa_mesh(molde_pc, Vector3(0, 0.03, 0), Vector3(0.3, 0.05, 0.22), Color("#37474f"))
	_caixa_mesh(molde_pc, Vector3(0, 0.02, -0.32), Vector3(0.55, 0.03, 0.2), Color("#263238"))
	_slot_modelo("terminal-computador", escritorio, Vector3(-0.45, 0.83, -0.1), 0.58, 180.0, molde_pc)
	# Impressora de etiquetas + rolo de filme stretch sobre a mesa
	var molde_imp := Node3D.new()
	molde_imp.position = Vector3(0.65, 0.83, 0.05)
	escritorio.add_child(molde_imp)
	_caixa_mesh(molde_imp, Vector3(0, 0.14, 0), Vector3(0.42, 0.28, 0.36), Color("#e8edf2"))
	_caixa_mesh(molde_imp, Vector3(0, 0.3, -0.1), Vector3(0.3, 0.04, 0.2), Color.WHITE)
	_slot_modelo("impressora-etiquetas", escritorio, Vector3(0.65, 0.83, 0.05), 0.34, 180.0, molde_imp)
	_sombra_falsa(escritorio, 1.25, 0.22, 0.55)
	_caixa_mesh(escritorio, Vector3(0.35, 0.45, -0.85), Vector3(0.52, 0.08, 0.5), COR_AZUL)  # cadeira
	_caixa_mesh(escritorio, Vector3(0.35, 0.85, -1.08), Vector3(0.52, 0.72, 0.08), COR_AZUL)
	_placa("ESCRITÓRIO", Vector3(-5.9, 2.9, 7.35), Color("#155e8a"))
	# Vidro do escritório (translúcido barato, sem reflexo)
	var vidro := _caixa_mesh(self, Vector3(-5.9, 1.75, 5.55), Vector3(3.1, 1.7, 0.05), Color("#bfe9ff"))
	var mat_vidro := StandardMaterial3D.new()
	mat_vidro.albedo_color = Color(0.62, 0.85, 1.0, 0.28)
	mat_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vidro.mesh.material = mat_vidro
	_caixa_mesh(self, Vector3(-5.9, 0.45, 5.55), Vector3(3.1, 0.9, 0.08), COR_PAREDE)
	_caixa_mesh(self, Vector3(-5.9, 2.65, 5.55), Vector3(3.1, 0.1, 0.08), Color("#37474f"))
	# --- Área de separação (canto direito do fundo): mesa + caixas + placa
	var separacao := Node3D.new()
	separacao.position = Vector3(6.0, 0, 5.9)
	add_child(separacao)
	var molde_mesa := Node3D.new()
	separacao.add_child(molde_mesa)
	_caixa_mesh(molde_mesa, Vector3(0, 0.88, 0), Vector3(2.2, 0.09, 1.1), Color("#2e7d32"))
	for p in [Vector3(-1.0, 0.44, -0.46), Vector3(1.0, 0.44, -0.46), Vector3(-1.0, 0.44, 0.46), Vector3(1.0, 0.44, 0.46)]:
		_caixa_mesh(molde_mesa, p, Vector3(0.09, 0.88, 0.09), Color("#5a6b7a"))
	_slot_modelo("mesa-conferencia", separacao, Vector3.ZERO, 0.95, 0.0, molde_mesa)
	_sombra_falsa(separacao, 1.2, 0.22, 0.6)
	# Caixas decorativas na separação: lacrada / aberta / avariada (slots GLB)
	var molde_c1 := Node3D.new()
	molde_c1.position = Vector3(-0.65, 0.93, 0)
	separacao.add_child(molde_c1)
	_caixa_mesh(molde_c1, Vector3(0, 0.27, 0), Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CxLacrada", "res://texturas/papelao_sujo.png")
	_caixa_mesh(molde_c1, Vector3(0, 0.56, 0), Vector3(0.57, 0.03, 0.16), Color("#8a6238"))
	_slot_modelo("caixa-papelao-lacrada", separacao, Vector3(-0.65, 0.93, 0), 0.58, 12.0, molde_c1)
	var molde_c2 := Node3D.new()
	molde_c2.position = Vector3(0.15, 0.93, 0.08)
	separacao.add_child(molde_c2)
	_caixa_mesh(molde_c2, Vector3(0, 0.24, 0), Vector3(0.52, 0.48, 0.52), COR_PAPELAO, "CxAberta", "res://texturas/papelao_sujo.png")
	for lado in [-1.0, 1.0]:
		var aba := _caixa_mesh(molde_c2, Vector3(lado * 0.38, 0.56, 0), Vector3(0.26, 0.03, 0.5), Color("#b98a5e"))
		aba.rotation_degrees.z = lado * 38.0
	_slot_modelo("caixa-papelao-aberta", separacao, Vector3(0.15, 0.93, 0.08), 0.55, -8.0, molde_c2)
	var molde_c3 := Node3D.new()
	molde_c3.position = Vector3(0.85, 0.93, -0.05)
	molde_c3.rotation_degrees.z = 7.0
	separacao.add_child(molde_c3)
	_caixa_mesh(molde_c3, Vector3(0, 0.25, 0), Vector3(0.52, 0.5, 0.52), Color("#a87f57"), "CxAvariada", "res://texturas/papelao_sujo.png")
	_caixa_mesh(molde_c3, Vector3(0, 0.3, 0.27), Vector3(0.54, 0.08, 0.02), COR_VERMELHO)
	_slot_modelo("caixa-avariada", separacao, Vector3(0.85, 0.93, -0.05), 0.55, 20.0, molde_c3)
	# Leitor + prancheta decorativos sobre a mesa de separação (slots)
	var molde_leitor := Node3D.new()
	molde_leitor.position = Vector3(-0.15, 0.93, -0.38)
	separacao.add_child(molde_leitor)
	_caixa_mesh(molde_leitor, Vector3(0, 0.07, 0), Vector3(0.09, 0.14, 0.2), Color("#263238"))
	_slot_modelo("leitor-codigo-barras", separacao, Vector3(-0.15, 0.93, -0.38), 0.2, 30.0, molde_leitor)
	var molde_pran := Node3D.new()
	molde_pran.position = Vector3(0.55, 0.94, 0.38)
	molde_pran.rotation_degrees = Vector3(-78, 15, 0)
	separacao.add_child(molde_pran)
	_caixa_mesh(molde_pran, Vector3.ZERO, Vector3(0.34, 0.46, 0.03), Color("#8a6238"))
	_caixa_mesh(molde_pran, Vector3(0, 0, 0.025), Vector3(0.29, 0.4, 0.015), Color.WHITE)
	_slot_modelo("prancheta", separacao, Vector3(0.55, 0.93, 0.38), 0.46, 15.0, molde_pran)
	# Palete de madeira decorativo ao lado da separação (slot) + engradado
	var molde_palete := Node3D.new()
	molde_palete.position = Vector3(-1.75, 0, 0.35)
	separacao.add_child(molde_palete)
	for i in range(5):
		_caixa_mesh(molde_palete, Vector3(0, 0.13, -0.48 + float(i) * 0.24), Vector3(1.2, 0.04, 0.16), Color("#a67c52"))
	for x in [-0.5, 0.0, 0.5]:
		_caixa_mesh(molde_palete, Vector3(x, 0.06, 0), Vector3(0.14, 0.1, 1.1), Color("#8a6238"))
	_slot_modelo("palete-madeira", separacao, Vector3(-1.75, 0, 0.35), 0.16, 6.0, molde_palete)
	_sombra_falsa(separacao, 0.72, 0.24, 1.0, Vector3(-1.75, 0, 0.35))
	var molde_eng := Node3D.new()
	molde_eng.position = Vector3(-1.75, 0.16, 0.35)
	separacao.add_child(molde_eng)
	_caixa_mesh(molde_eng, Vector3(0, 0.17, 0), Vector3(0.62, 0.34, 0.45), COR_AZUL)
	_caixa_mesh(molde_eng, Vector3(0, 0.3, 0), Vector3(0.66, 0.06, 0.49), Color("#155e8a"))
	_slot_modelo("engradado-plastico", separacao, Vector3(-1.75, 0.16, 0.35), 0.36, 6.0, molde_eng)
	# --- Esteira transportadora decorativa em frente ao rack do fundo
	var esteira := Node3D.new()
	esteira.position = Vector3(0.6, 0, 5.75)
	add_child(esteira)
	var molde_est := Node3D.new()
	esteira.add_child(molde_est)
	_caixa_mesh(molde_est, Vector3(0, 0.82, 0), Vector3(3.1, 0.1, 0.72), Color("#263238"))
	for i in range(7):
		_cilindro(molde_est, Vector3(-1.35 + float(i) * 0.45, 0.8, 0), 0.09, 0.66, Color("#90a4ae"), Vector3(90, 0, 0))
	for p in [Vector3(-1.45, 0.4, -0.3), Vector3(1.45, 0.4, -0.3), Vector3(-1.45, 0.4, 0.3), Vector3(1.45, 0.4, 0.3)]:
		_caixa_mesh(molde_est, p, Vector3(0.09, 0.8, 0.09), Color("#546e7a"))
	_caixa_mesh(molde_est, Vector3(-0.8, 1.14, 0), Vector3(0.52, 0.52, 0.52), COR_PAPELAO, "CxEsteira", "res://texturas/papelao_sujo.png")
	_caixa_mesh(molde_est, Vector3(0.55, 1.08, 0.02), Vector3(0.44, 0.4, 0.44), Color("#b98a5e"), "CxEsteira2", "res://texturas/papelao_sujo.png")
	_slot_modelo("esteira-transportadora", esteira, Vector3.ZERO, 0.95, 0.0, molde_est)
	_sombra_falsa(esteira, 1.65, 0.20, 0.32)
	# --- Extintor, escada de estoque e rolo de filme (slots decorativos)
	var molde_ext := Node3D.new()
	molde_ext.position = Vector3(4.35, 0, 7.15)
	add_child(molde_ext)
	_cilindro(molde_ext, Vector3(0, 0.3, 0), 0.11, 0.55, COR_VERMELHO)
	_cilindro(molde_ext, Vector3(0, 0.62, 0), 0.035, 0.12, Color("#263238"))
	_slot_modelo("extintor", self, Vector3(4.35, 0, 7.15), 0.68, 0.0, molde_ext)
	var molde_esc := Node3D.new()
	molde_esc.position = Vector3(-3.6, 0, 6.9)
	molde_esc.rotation_degrees.x = -10.0
	add_child(molde_esc)
	for lado in [-0.26, 0.26]:
		_caixa_mesh(molde_esc, Vector3(lado, 1.05, 0), Vector3(0.07, 2.1, 0.07), COR_AMARELO)
	for i in range(5):
		_caixa_mesh(molde_esc, Vector3(0, 0.3 + float(i) * 0.42, 0), Vector3(0.56, 0.05, 0.2), Color("#90a4ae"))
	_slot_modelo("escada-estoque", self, Vector3(-3.6, 0, 6.9), 2.1, 0.0, molde_esc)
	var molde_rolo := Node3D.new()
	molde_rolo.position = Vector3(3.55, 0, 6.55)
	add_child(molde_rolo)
	_cilindro(molde_rolo, Vector3(0, 0.55, 0), 0.24, 1.05, Color("#d7eef7"))
	_cilindro(molde_rolo, Vector3(0, 1.1, 0), 0.09, 0.06, Color("#8a6238"))
	_slot_modelo("rolo-filme-stretch", self, Vector3(3.55, 0, 6.55), 1.12, 0.0, molde_rolo)
	# Porta interna no fundo + placa de segurança
	_caixa_mesh(self, Vector3(-3.2, 1.45, 7.47), Vector3(1.15, 2.9, 0.08), Color("#7d8b96"), "PortaFundo", "res://texturas/metal.png", Vector3(1.5, 2, 1))
	_placa("USE LUVAS", Vector3(3.4, 3.3, 7.35), COR_VERDE)
	_placa("ÁREA DE CARGA", Vector3(-8.3, 3.6, -1.2), COR_LARANJA)
	# Personagens ambientes parados (slots GLB; NÃO substituem os da missão)
	var amb1 := Node3D.new()
	amb1.position = Vector3(-3.2, 0, 6.35)
	amb1.rotation_degrees.y = 180.0
	add_child(amb1)
	var molde_amb1: Node3D = _pessoa_procedural(amb1, COR_LARANJA, Color("#263238"), Color("#8d5a3b"))["corpo"]
	_rotulo(amb1, "Entregador", Vector3(0, 2.42, 0), 40, Color.WHITE)
	_slot_modelo("entregador", amb1, Vector3.ZERO, 1.85, 0.0, molde_amb1)
	var amb2 := Node3D.new()
	amb2.position = Vector3(4.35, 0, 4.75)
	amb2.rotation_degrees.y = -35.0
	add_child(amb2)
	var molde_amb2: Node3D = _pessoa_procedural(amb2, COR_TEAL, Color("#37474f"), Color("#c68863"), true)["corpo"]
	_rotulo(amb2, "Estoquista", Vector3(0, 2.42, 0), 40, Color.WHITE)
	_slot_modelo("funcionario-estoque", amb2, Vector3.ZERO, 1.85, 0.0, molde_amb2)
	# NOTA: "caminhao-bau" entra nos caminhões da fachada/rua (menu), mas
	# NÃO substitui o caminhão da missão que anima/abre na doca;
	# "cancela-portaria" idem p/ a cancela animada.


func _montar_ambiente_vivo() -> void:
	# Empilhadeira procedural animada no corredor esquerdo (x=-6.6) e
	# funcionário com transpalete no corredor direito (x=6.6): galpão vivo
	# igual à versão Quest, sem bloquear o fluxo da missão no centro.
	empilhadeira = Node3D.new()
	empilhadeira.position = Vector3(-6.6, 0, 2.0)
	add_child(empilhadeira)
	var molde := Node3D.new()
	empilhadeira.add_child(molde)
	_caixa_mesh(molde, Vector3(0, 0.55, -0.25), Vector3(0.95, 0.7, 1.55), COR_AMARELO)  # corpo
	_caixa_mesh(molde, Vector3(0, 0.95, -0.95), Vector3(0.9, 0.55, 0.35), Color("#d9a514"))  # contrapeso
	_caixa_mesh(molde, Vector3(0, 0.62, 0.62), Vector3(0.8, 0.5, 0.3), Color("#37474f"))  # frente
	for lado in [-0.42, 0.42]:  # mastro
		_caixa_mesh(molde, Vector3(lado, 1.35, 0.82), Vector3(0.1, 2.5, 0.1), Color("#263238"))
	_caixa_mesh(molde, Vector3(0, 2.55, 0.82), Vector3(0.94, 0.1, 0.1), Color("#263238"))
	_caixa_mesh(molde, Vector3(0, 0.78, 0.86), Vector3(0.85, 0.42, 0.06), Color("#546e7a"))  # grade
	for lado in [-0.27, 0.27]:  # garfos + palete com caixas levantado
		_caixa_mesh(molde, Vector3(lado, 0.62, 1.45), Vector3(0.13, 0.05, 1.15), Color("#90a4ae"))
	_caixa_mesh(molde, Vector3(0, 0.72, 1.45), Vector3(1.05, 0.12, 1.0), Color("#a67c52"), "PaleteEmpilhadeira", "res://texturas/madeira_palete.png")
	_caixa_mesh(molde, Vector3(-0.26, 1.08, 1.45), Vector3(0.48, 0.6, 0.8), COR_PAPELAO, "CxEmpilhadeira", "res://texturas/papelao_sujo.png")
	_caixa_mesh(molde, Vector3(0.27, 1.02, 1.45), Vector3(0.46, 0.48, 0.75), Color("#b98a5e"), "CxEmpilhadeira2", "res://texturas/papelao_sujo.png")
	for lado in [-0.46, 0.46]:  # gaiola do operador
		_caixa_mesh(molde, Vector3(lado, 1.55, -0.75), Vector3(0.08, 1.25, 0.08), Color("#37474f"))
		_caixa_mesh(molde, Vector3(lado, 1.55, 0.25), Vector3(0.08, 1.25, 0.08), Color("#37474f"))
	_caixa_mesh(molde, Vector3(0, 2.2, -0.25), Vector3(1.0, 0.08, 1.15), Color("#37474f"))
	_caixa_mesh(molde, Vector3(0, 1.05, -0.45), Vector3(0.55, 0.35, 0.5), Color("#263238"))  # banco
	var operador: Dictionary = _pessoa_procedural(molde, COR_TEAL, Color("#37474f"), Color("#c68863"), true, false)  # sentado: sem blob proprio
	(operador["corpo"] as Node3D).position = Vector3(0, 0.32, -0.45)
	(operador["corpo"] as Node3D).scale = Vector3.ONE * 0.82
	rodas_empilhadeira.clear()
	for p in [Vector3(-0.5, 0.34, 0.45), Vector3(0.5, 0.34, 0.45), Vector3(-0.48, 0.27, -0.85), Vector3(0.48, 0.27, -0.85)]:
		var roda := _cilindro(molde, p, p.y, 0.22, Color("#1c1c1c"), Vector3(0, 0, 90))
		rodas_empilhadeira.append(roda)
	giroflex = _cilindro(molde, Vector3(0, 2.34, -0.25), 0.09, 0.16, COR_LARANJA)
	giroflex.mesh.material = _material_emissivo(Color("#ff8c1a"), 1.8)
	_sombra_falsa(empilhadeira, 0.78, 0.30, 2.0, Vector3(0, 0, 0.35))
	# Slot GLB: se empilhadeira.glb existir, esconde o molde e o modelo
	# anda junto no nó animado.
	_slot_modelo("empilhadeira", empilhadeira, Vector3.ZERO, 2.35, 0.0, molde)
	# Funcionário com transpalete no corredor direito
	funcionario_transpalete = Node3D.new()
	funcionario_transpalete.position = Vector3(6.6, 0, 2.2)
	add_child(funcionario_transpalete)
	var func_dados: Dictionary = _pessoa_procedural(funcionario_transpalete, COR_AZUL, Color("#37474f"), Color("#8d5a3b"), true)
	ft_perna_esq = func_dados["perna_esq"]
	ft_perna_dir = func_dados["perna_dir"]
	(func_dados["braco_esq"] as Node3D).rotation_degrees.x = -52.0
	(func_dados["braco_dir"] as Node3D).rotation_degrees.x = -52.0
	_rotulo(funcionario_transpalete, "Estoquista", Vector3(0, 2.42, 0), 40, Color.WHITE)
	var molde_tp := Node3D.new()
	funcionario_transpalete.add_child(molde_tp)
	_caixa_mesh(molde_tp, Vector3(-0.2, 0.1, 1.05), Vector3(0.15, 0.08, 1.25), COR_VERMELHO)
	_caixa_mesh(molde_tp, Vector3(0.2, 0.1, 1.05), Vector3(0.15, 0.08, 1.25), COR_VERMELHO)
	_caixa_mesh(molde_tp, Vector3(0, 0.3, 0.45), Vector3(0.44, 0.36, 0.34), COR_VERMELHO)
	_caixa_mesh(molde_tp, Vector3(0, 0.72, 0.28), Vector3(0.07, 0.8, 0.07), Color("#37474f"))
	_caixa_mesh(funcionario_transpalete, Vector3(0, 0.24, 1.1), Vector3(1.05, 0.12, 1.0), Color("#a67c52"), "PaleteTranspalete", "res://texturas/madeira_palete.png")
	_caixa_mesh(funcionario_transpalete, Vector3(0, 0.62, 1.1), Vector3(0.8, 0.64, 0.8), COR_PAPELAO, "CxTranspalete", "res://texturas/papelao_sujo.png")
	_slot_modelo("transpalete-manual", funcionario_transpalete, Vector3(0, 0, 0.95), 1.15, 0.0, molde_tp)
	# Sombra da carga/paleteira (a do funcionario ja vem do _pessoa_procedural)
	_sombra_falsa(funcionario_transpalete, 0.72, 0.26, 1.15, Vector3(0, 0, 1.05))


func _montar_detalhes_cenario() -> void:
	# Detalhes originais procedurais (pixel-art): leitura de doca de verdade
	# sem baixar asset nenhum e sem custar desempenho no realme C71.
	# Faixa de segurança / travessia e marcações no piso (elevadas p/ não piscar)
	for i in range(6):
		_caixa_mesh(self, Vector3(-0.75 + float(i) * 0.3, 0.028, -5.55), Vector3(0.18, 0.02, 1.15), Color.WHITE)
	for i in range(16):
		var cor := COR_AMARELO if i % 2 == 0 else Color("#20262c")
		_caixa_mesh(self, Vector3(-8.25 + float(i) * 1.1, 0.09, -3.78), Vector3(1.1, 0.18, 0.16), cor)
	for i in range(12):
		var cor := COR_AMARELO if i % 2 == 0 else Color("#20262c")
		_caixa_mesh(self, Vector3(-8.3, 0.09, -3.4 + float(i) * 0.95), Vector3(0.16, 0.18, 0.95), cor)
		_caixa_mesh(self, Vector3(8.3, 0.09, -3.4 + float(i) * 0.95), Vector3(0.16, 0.18, 0.95), cor)
	# Janelas e luminárias falsas nas paredes (emissivo barato, sem luz extra)
	for x in [-6.4, -3.9, 3.9, 6.4]:
		var jan := _caixa_mesh(self, Vector3(x, 3.85, 7.47), Vector3(1.6, 0.85, 0.05), Color("#bfe9ff"))
		jan.mesh.material = _material_emissivo(Color("#9fd4f2"), 0.75)
		_caixa_mesh(self, Vector3(x, 3.85, 7.43), Vector3(0.06, 0.85, 0.04), Color("#31566b"))
		_caixa_mesh(self, Vector3(x, 3.85, 7.43), Vector3(1.6, 0.06, 0.04), Color("#31566b"))
	for z in [-1.0, 2.2, 5.4]:
		for lado in [-8.47, 8.47]:
			var jan2 := _caixa_mesh(self, Vector3(lado, 3.9, z), Vector3(0.05, 0.8, 1.7), Color("#bfe9ff"))
			jan2.mesh.material = _material_emissivo(Color("#9fd4f2"), 0.7)
	# Luminárias emissivas penduradas nas vigas (brilho sem luz extra)
	for z in [-1.1, 1.9, 4.9]:
		for x in [-4.5, 0.0, 4.5]:
			var lum := _caixa_mesh(self, Vector3(x, 4.72, z), Vector3(1.5, 0.09, 0.4), Color("#fff6cf"))
			lum.mesh.material = _material_emissivo(Color("#fff2c4"), 1.7)
			_caixa_mesh(self, Vector3(x, 4.9, z), Vector3(0.08, 0.3, 0.08), Color("#546e7a"))
			_halo_luminaria(self, Vector3(x, 4.66, z))
	# Barris, paleteira e plantas simples
	for dados in [[-7.6, -3.0, COR_AZUL], [-6.95, -3.05, COR_TEAL], [7.6, -3.0, COR_LARANJA], [4.35, -3.0, COR_AZUL]]:
		_cilindro(self, Vector3(dados[0], 0.45, dados[1]), 0.31, 0.9, dados[2])
		_cilindro(self, Vector3(dados[0], 0.92, dados[1]), 0.33, 0.06, Color("#37474f"))
		_sombra_falsa(self, 0.44, 0.24, 1.0, Vector3(dados[0], 0, dados[1]))
	var paleteira := Node3D.new()
	paleteira.position = Vector3(2.15, 0, 2.85)
	paleteira.rotation_degrees.y = -24
	add_child(paleteira)
	var molde_pal := Node3D.new()
	paleteira.add_child(molde_pal)
	_caixa_mesh(molde_pal, Vector3(-0.18, 0.09, 0.25), Vector3(0.14, 0.07, 1.05), COR_VERMELHO)
	_caixa_mesh(molde_pal, Vector3(0.18, 0.09, 0.25), Vector3(0.14, 0.07, 1.05), COR_VERMELHO)
	_caixa_mesh(molde_pal, Vector3(0, 0.28, -0.35), Vector3(0.42, 0.34, 0.32), COR_VERMELHO)
	_caixa_mesh(molde_pal, Vector3(0, 0.75, -0.62), Vector3(0.07, 0.85, 0.07), Color("#37474f"))
	_slot_modelo("transpalete-manual", paleteira, Vector3(0, 0, 0.1), 1.15, 0.0, molde_pal)
	_sombra_falsa(paleteira, 0.55, 0.26, 1.6, Vector3(0, 0, 0.05))
	# Árvores e nuvens pixeladas fora da cerca
	for pos in [Vector3(-9.8, 0, -5.5), Vector3(9.6, 0, -4.8), Vector3(9.8, 0, 1.5), Vector3(-9.8, 0, 3.5)]:
		_caixa_mesh(self, pos + Vector3(0, 0.75, 0), Vector3(0.34, 1.5, 0.34), Color("#6d4c2f"))
		_caixa_mesh(self, pos + Vector3(0, 1.95, 0), Vector3(1.35, 1.25, 1.35), Color("#4a7a5c"))
		_caixa_mesh(self, pos + Vector3(0.35, 2.55, 0.1), Vector3(0.9, 0.8, 0.9), Color("#55866a"))
		_sombra_falsa(self, 0.95, 0.20, 1.0, pos)
	for pos in [Vector3(-5.5, 6.2, -13), Vector3(1.5, 7.0, -14), Vector3(6.5, 6.0, -12)]:
		_caixa_mesh(self, pos, Vector3(2.4, 0.55, 0.8), Color("#e3e8ea"))
		_caixa_mesh(self, pos + Vector3(0.7, 0.38, 0), Vector3(1.5, 0.55, 0.8), Color("#e3e8ea"))
	_caixa_mesh(self, Vector3(0, 0.01, -15.35), Vector3(27, 0.05, 0.9), Color("#8d979c"))  # calçada da fachada
	_sombra_falsa(entregador, 0.48)

func _caminhao_procedural(pai: Node, cor_cabine: Color) -> Node3D:
	# Molde de caminhão baú p/ a frente da empresa (slot GLB por cima).
	var t := Node3D.new()
	pai.add_child(t)
	_caixa_mesh(t, Vector3(0, 1.55, 0.35), Vector3(2.25, 2.15, 2.9), COR_BAU)
	_caixa_mesh(t, Vector3(0, 0.95, 0.35), Vector3(2.32, 0.2, 2.95), COR_LARANJA)
	_caixa_mesh(t, Vector3(0, 1.0, -1.95), Vector3(2.05, 1.55, 1.35), cor_cabine)
	_caixa_mesh(t, Vector3(0, 1.58, -2.6), Vector3(1.85, 0.62, 0.1), Color("#bfe3ff"))
	_caixa_mesh(t, Vector3(0, 0.55, -2.62), Vector3(1.5, 0.4, 0.06), Color("#263238"))
	for x in [-0.75, 0.75]:
		_caixa_mesh(t, Vector3(x, 0.72, -2.64), Vector3(0.36, 0.2, 0.05), Color("#fff2a8"))
	for p in [Vector3(-1.02, 0.44, 1.15), Vector3(1.02, 0.44, 1.15), Vector3(-1.02, 0.44, -2.05), Vector3(1.02, 0.44, -2.05)]:
		_cilindro(t, p, 0.44, 0.3, Color("#1c1c1c"), Vector3(0, 0, 90))
	_sombra_falsa(pai, 1.35, 0.30, 1.85, Vector3(0, 0, -0.35))  # no pai: sobrevive ao GLB esconder o molde
	return t


func _montar_fachada() -> void:
	# Frente da empresa Itaplayse do outro lado da rua: fachada laranja
	# vibrante (clima marketplace, arte original), docas e caminhões
	# alinhados — é o fundo panorâmico "drone" do menu principal.
	var f := Node3D.new()
	f.position = Vector3(0, 0, -16.4)
	add_child(f)
	_caixa_mesh(f, Vector3(0, 3.6, 0), Vector3(27, 7.2, 1.2), Color("#8b9aa4"), "Fachada", "res://texturas/fachada.png", Vector3(5, 1, 1))  # painel nervurado, repete so em U
	_caixa_mesh(f, Vector3(0, 6.55, 0.65), Vector3(27, 1.5, 0.15), Color("#a85f36"))
	_caixa_mesh(f, Vector3(0, 0.7, 0.65), Vector3(27, 1.4, 0.15), COR_PAREDE)
	_caixa_mesh(f, Vector3(-7.6, 6.55, 0.78), Vector3(1.25, 1.25, 0.12), Color("#d8dcda"))
	_rotulo(f, "▶", Vector3(-7.6, 6.55, 0.95), 110, COR_LARANJA, false, 0.004)
	_rotulo(f, "ITAPLAYSE", Vector3(0.6, 6.62, 0.95), 150, Color.WHITE, false, 0.005)
	_rotulo(f, "LOGÍSTICA • CENTRO DE DISTRIBUIÇÃO DE ITAPERUNA", Vector3(0.6, 5.62, 0.95), 44, Color("#ffe9d6"), false, 0.003)
	for x in [-11.5, -8.6, 8.6, 11.5]:  # janelas acesas
		var jan := _caixa_mesh(f, Vector3(x, 4.6, 0.65), Vector3(1.9, 1.15, 0.1), Color("#bfe9ff"))
		jan.mesh.material = _material_emissivo(Color("#ffd9a8"), 0.9)
	_caixa_mesh(f, Vector3(0, 4.35, 1.15), Vector3(24, 0.18, 1.6), Color("#37474f"))  # marquise das docas
	for x in [-9.0, -3.0, 3.0, 9.0]:  # portas de doca numeradas
		_caixa_mesh(f, Vector3(x, 1.85, 0.66), Vector3(3.1, 3.7, 0.12), Color("#263238"))
		for i in range(6):
			_caixa_mesh(f, Vector3(x, 0.45 + float(i) * 0.58, 0.74), Vector3(2.9, 0.05, 0.04), Color("#546e7a"))
		_placa("DOCA 0" + str(int((x + 12.0) / 6.0)), Vector3(x, 4.02, 0.8), COR_AZUL)
	# Caminhões alinhados nas docas (GLB caminhao-bau se existir)
	caminhoes_rua.clear()
	for dados in [[-9.0, COR_AZUL], [-3.0, COR_TEAL], [9.0, COR_VERMELHO]]:
		var suporte := Node3D.new()
		suporte.position = Vector3(dados[0], 0, -13.55)
		suporte.rotation_degrees.y = 180.0
		add_child(suporte)
		var molde := _caminhao_procedural(suporte, dados[1])
		_slot_modelo("caminhao-bau", suporte, Vector3.ZERO, 3.05, 0.0, molde)
	# Animados: um atravessa a rua, outro dá ré pra doca 03
	var atravessa := Node3D.new()
	atravessa.position = Vector3(-14, 0, -10.6)
	add_child(atravessa)
	var molde_a := _caminhao_procedural(atravessa, COR_LARANJA)
	_slot_modelo("caminhao-bau", atravessa, Vector3.ZERO, 3.05, 0.0, molde_a)
	caminhoes_rua.append({"no": atravessa, "tipo": "atravessa", "fase": 0.0})
	var re := Node3D.new()
	re.position = Vector3(3.0, 0, -10.9)
	re.rotation_degrees.y = 180.0
	add_child(re)
	var molde_r := _caminhao_procedural(re, Color("#8e44ad"))
	_slot_modelo("caminhao-bau", re, Vector3.ZERO, 3.05, 0.0, molde_r)
	caminhoes_rua.append({"no": re, "tipo": "re", "fase": 2.4})
	var sai := Node3D.new()
	sai.position = Vector3(14, 0, -8.3)
	add_child(sai)
	var molde_s := _caminhao_procedural(sai, COR_VERDE)
	_slot_modelo("caminhao-bau", sai, Vector3.ZERO, 3.05, 0.0, molde_s)
	caminhoes_rua.append({"no": sai, "tipo": "sai", "fase": 5.0})


func _montar_caminhao() -> void:
	var t := Node3D.new()
	caminhao = t
	t.position = Vector3(-2.9, 0, -10.6)
	add_child(t)
	_caixa_mesh(t, Vector3(0, 1.55, -0.9), Vector3(2.2, 2.1, 0.12), COR_BAU)
	_caixa_mesh(t, Vector3(-1.1, 1.55, 0.4), Vector3(0.1, 2.1, 2.7), COR_BAU)
	_caixa_mesh(t, Vector3(1.1, 1.55, 0.4), Vector3(0.1, 2.1, 2.7), COR_BAU)
	_caixa_mesh(t, Vector3(0, 2.65, 0.4), Vector3(2.3, 0.12, 2.8), COR_BAU)
	_caixa_mesh(t, Vector3(0, 0.55, 0.4), Vector3(2.3, 0.14, 2.8), Color("#9aa7b4"))
	_caixa_mesh(t, Vector3(-1.35, 1.5, 1.75), Vector3(0.08, 2.0, 0.9), COR_AZUL)
	_caixa_mesh(t, Vector3(1.35, 1.5, 1.75), Vector3(0.08, 2.0, 0.9), COR_AZUL)
	_caixa_mesh(t, Vector3(0, 1.0, -2.2), Vector3(2.0, 1.5, 1.4), COR_AZUL)
	_caixa_mesh(t, Vector3(0, 1.55, -2.85), Vector3(1.8, 0.6, 0.1), Color("#bfe3ff"))
	_caixa_mesh(t, Vector3(0, 0.78, 1.78), Vector3(2.2, 0.16, 0.06), COR_VERMELHO)
	_caixa_mesh(t, Vector3(-0.95, 0.95, 1.8), Vector3(0.28, 0.18, 0.05), Color("#ff5252"))
	_caixa_mesh(t, Vector3(0.95, 0.95, 1.8), Vector3(0.28, 0.18, 0.05), Color("#ff5252"))
	_caixa_mesh(t, Vector3(0, 0.42, 1.82), Vector3(2.3, 0.22, 0.1), Color("#37474f"))
	_caixa_mesh(t, Vector3(0, 2.45, 1.78), Vector3(1.6, 0.22, 0.05), COR_AMARELO)
	_rotulo(t, "CUIDADO: VEÍCULO EM MARCHA À RÉ", Vector3(0, 2.45, 1.84), 30, Color("#10222e"), false)
	# Detalhes da cabine/baú: grade, faróis, espelhos, faixa e para-lamas
	_caixa_mesh(t, Vector3(0, 0.72, -2.94), Vector3(1.35, 0.42, 0.06), Color("#263238"))
	for x in [-0.72, 0.72]:
		_caixa_mesh(t, Vector3(x, 0.78, -2.96), Vector3(0.34, 0.2, 0.05), Color("#fff2a8"))
		_caixa_mesh(t, Vector3(x * 1.48, 1.72, -2.55), Vector3(0.08, 0.42, 0.24), Color("#263238"))
		_caixa_mesh(t, Vector3(x, 0.28, 1.55), Vector3(0.62, 0.48, 0.06), Color("#263238"))
	_caixa_mesh(t, Vector3(-1.16, 0.95, 0.4), Vector3(0.04, 0.18, 2.65), COR_AMARELO)
	_caixa_mesh(t, Vector3(1.16, 0.95, 0.4), Vector3(0.04, 0.18, 2.65), COR_AMARELO)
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
	_sombra_falsa(t, 1.38, 0.32, 1.85, Vector3(0, 0, -0.4))
	_placa("RECEBIMENTO", Vector3(-2.9, 3.15, -3.4), COR_AZUL)


func _montar_portaria() -> void:
	for x in [-4.7, -1.1]:
		_caixa_mesh(self, Vector3(x, 0.65, -6.4), Vector3(0.28, 1.3, 0.28), Color("#546e7a"))
		_caixa_mesh(self, Vector3(x, 1.38, -6.4), Vector3(0.36, 0.16, 0.36), COR_AMARELO)
	_caixa_mesh(self, Vector3(-4.95, 0.95, -6.4), Vector3(0.5, 0.07, 0.07), Color("#78909c"))
	# Cerca à direita deixando passagem de pedestre entre x=-1.1 e x=0.1
	_caixa_mesh(self, Vector3(0.85, 0.95, -6.4), Vector3(1.5, 0.07, 0.07), Color("#78909c"))
	for i in range(4):
		_caixa_mesh(self, Vector3(0.25 + float(i) * 0.4, 0.55, -6.4), Vector3(0.08, 1.1, 0.08), Color("#78909c"))
	cancela = Node3D.new()
	cancela.position = Vector3(-4.55, 1.15, -6.4)
	add_child(cancela)
	for i in range(7):
		var cor := COR_VERMELHO if i % 2 == 0 else Color.WHITE
		_caixa_mesh(cancela, Vector3(0.25 + float(i) * 0.48, 0, 0), Vector3(0.48, 0.13, 0.07), cor)
	_placa("PORTARIA", Vector3(-2.9, 2.35, -6.35), Color("#37474f"))
	var primeiro_cone := true
	for pos in [Vector3(-4.3, 0, -3.1), Vector3(-1.5, 0, -3.1), Vector3(1.9, 0, -3.3), Vector3(-4.4, 0, 0.9), Vector3(-5.6, 0, -3.15), Vector3(5.9, 0, -3.15)]:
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
		var base_cone := _caixa_mesh(self, pos + Vector3(0, 0.02, 0), Vector3(0.42, 0.04, 0.42), COR_LARANJA)
		if primeiro_cone:
			primeiro_cone = false
			var molde_cone := Node3D.new()
			add_child(molde_cone)
			cone.reparent(molde_cone)
			base_cone.reparent(molde_cone)
			_slot_modelo("cone-seguranca", self, pos, 0.55, 0.0, molde_cone)
	for i in range(4):
		_caixa_mesh(self, Vector3(-4.45, 0.09 + float(i) * 0.17, 2.6), Vector3(1.25, 0.14, 1.05), Color("#a67c52"), "PaletePilha", "res://texturas/madeira_palete.png")
	_sombra_falsa(self, 0.8, 0.24, 0.9, Vector3(-4.45, 0, 2.6))
	_caixa_mesh(self, Vector3(3.9, 0.3, 3.6), Vector3(0.62, 0.6, 0.62), COR_PAPELAO, "CxPilha", "res://texturas/papelao_sujo.png")
	_caixa_mesh(self, Vector3(3.9, 0.92, 3.6), Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CxPilha2", "res://texturas/papelao_sujo.png")
	_caixa_mesh(self, Vector3(3.2, 0.3, 3.75), Vector3(0.62, 0.6, 0.62), Color("#b98a5e"), "CxPilha3", "res://texturas/papelao_sujo.png")
	_sombra_falsa(self, 0.85, 0.24, 0.85, Vector3(3.6, 0, 3.65))
	# Poste de autorização de entrada (alavanca + botão verde)
	var poste := Node3D.new()
	poste.position = POS_AUTORIZAR
	poste.rotation_degrees = Vector3(0, -12, 0)
	add_child(poste)
	_caixa_mesh(poste, Vector3(0, 0.55, 0), Vector3(0.34, 1.1, 0.3), Color("#37474f"))
	_caixa_mesh(poste, Vector3(0, 1.22, 0.02), Vector3(0.62, 0.5, 0.12), COR_PAINEL)
	_rotulo(poste, "AUTORIZAR\nENTRADA", Vector3(0, 1.62, 0.12), 40, Color("#ffe082"), false, 0.0018)
	alavanca = Node3D.new()
	alavanca.position = Vector3(-0.16, 1.12, 0.12)
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	poste.add_child(alavanca)
	_caixa_mesh(alavanca, Vector3(0, 0.17, 0), Vector3(0.05, 0.36, 0.05), Color("#b0bec5"))
	_esfera(alavanca, Vector3(0, 0.38, 0), 0.075, COR_VERMELHO)
	_cilindro(poste, Vector3(0.16, 1.18, 0.12), 0.11, 0.07, COR_VERDE, Vector3(90, 0, 0))


func _montar_entregador() -> void:
	var e := Node3D.new()
	entregador = e
	e.position = Vector3(-0.5, 0, -7.2)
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
	ent_camisa.append(_caixa_mesh(e, Vector3(0, 1.22, 0), Vector3(0.64, 0.7, 0.36), uniforme))
	_caixa_mesh(e, Vector3(0, 1.3, 0.2), Vector3(0.5, 0.34, 0.03), Color.WHITE)
	_rotulo(e, "ENTREGA\nRÁPIDA", Vector3(0, 1.3, 0.24), 34, COR_AZUL, false)
	_caixa_mesh(e, Vector3(0, 0.92, 0.2), Vector3(0.66, 0.09, 0.03), Color("#e8edf2"))
	_caixa_mesh(e, Vector3(0, 1.02, 0), Vector3(0.66, 0.1, 0.38), Color("#263238"))
	ent_braco_esq = Node3D.new()
	ent_braco_esq.position = Vector3(-0.44, 1.5, 0)
	e.add_child(ent_braco_esq)
	ent_camisa.append(_caixa_mesh(ent_braco_esq, Vector3(0, -0.3, 0), Vector3(0.22, 0.62, 0.26), uniforme))
	_caixa_mesh(ent_braco_esq, Vector3(0, -0.68, 0), Vector3(0.2, 0.18, 0.24), pele)
	ent_braco_dir = Node3D.new()
	ent_braco_dir.position = Vector3(0.44, 1.5, 0)
	e.add_child(ent_braco_dir)
	ent_camisa.append(_caixa_mesh(ent_braco_dir, Vector3(0, -0.3, 0), Vector3(0.22, 0.62, 0.26), uniforme))
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.68, 0), Vector3(0.2, 0.18, 0.24), pele)
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.72, 0.2), Vector3(0.36, 0.48, 0.04), Color("#8a6238"))
	_caixa_mesh(ent_braco_dir, Vector3(0, -0.72, 0.24), Vector3(0.3, 0.42, 0.02), Color.WHITE)
	_caixa_mesh(e, Vector3(0, 1.86, 0), Vector3(0.52, 0.52, 0.52), pele)
	_caixa_mesh(e, Vector3(-0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(e, Vector3(0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(e, Vector3(0, 1.7, 0.27), Vector3(0.2, 0.05, 0.02), Color("#4a2c17"))
	_caixa_mesh(e, Vector3(0, 2.16, 0), Vector3(0.58, 0.14, 0.58), COR_AZUL)
	_caixa_mesh(e, Vector3(0, 2.08, 0.42), Vector3(0.5, 0.05, 0.3), COR_AZUL)
	_rotulo(e, "Entregador", Vector3(0, 2.42, 0), 46, Color.WHITE)


func _montar_mesa_conferencia() -> void:
	var m := Node3D.new()
	m.position = Vector3(0, 0, -1.5)
	add_child(m)
	_caixa_mesh(m, Vector3(0, 0.88, 0), Vector3(2.3, 0.09, 1.25), COR_TEAL)
	for p in [Vector3(-1.05, 0.44, -0.52), Vector3(1.05, 0.44, -0.52), Vector3(-1.05, 0.44, 0.52), Vector3(1.05, 0.44, 0.52)]:
		_caixa_mesh(m, p, Vector3(0.09, 0.88, 0.09), Color("#5a6b7a"))
	var prancheta := Node3D.new()
	prancheta.position = Vector3(0.75, 0.98, 0.25)
	prancheta.rotation_degrees = Vector3(-55, -15, 0)
	m.add_child(prancheta)
	_caixa_mesh(prancheta, Vector3.ZERO, Vector3(0.42, 0.56, 0.03), Color.WHITE)
	_rotulo(prancheta, "NOTA FISCAL", Vector3(0, 0, 0.04), 44, Color("#10222e"), false)
	_sombra_falsa(m, 1.3, 0.24, 0.62)
	_placa("CONFERÊNCIA", Vector3(0, 2.55, -1.9), COR_TEAL)


func _montar_zona_divergencia() -> void:
	var z := Node3D.new()
	z.position = Vector3(-3.1, 0, -0.4)
	add_child(z)
	_caixa_mesh(z, Vector3(0, 0.09, 0), Vector3(1.5, 0.18, 1.5), Color("#8a6238"), "Palete", "res://texturas/madeira_palete.png")
	_caixa_mesh(z, Vector3(0, 0.02, 0), Vector3(1.7, 0.04, 1.7), COR_VERMELHO)
	_sombra_falsa(z, 0.95, 0.24, 1.0, Vector3(0, 0.03, 0))
	_placa("DIVERGÊNCIAS", Vector3(-3.1, 2.2, -0.9), COR_VERMELHO)
	_rotulo(z, "caixa errada ou\navariada vem pra cá", Vector3(0, 1.02, 0.95), 40, Color("#ffb3ab"))


func _montar_terminal() -> void:
	var t := Node3D.new()
	t.position = POS_TERMINAL
	t.rotation_degrees = Vector3(0, -18, 0)
	add_child(t)
	_caixa_mesh(t, Vector3(0, 0.55, 0), Vector3(0.85, 1.1, 0.55), Color("#5a6b7a"))
	var tela := Node3D.new()
	tela.position = Vector3(0, 1.45, 0.1)
	tela.rotation_degrees = Vector3(-12, 0, 0)
	t.add_child(tela)
	_caixa_mesh(tela, Vector3.ZERO, Vector3(1.05, 0.72, 0.06), COR_PAINEL)
	_rotulo(tela, "SISTEMA DO MERCADO\nlançamento de entrada", Vector3(0, 0, 0.08), 38, Color("#35c4ff"), false, 0.0017)
	_sombra_falsa(t, 0.62, 0.24, 0.8)
	_placa("SISTEMA", Vector3(2.5, 2.55, -2.3), Color("#155e8a"))


func _montar_prateleiras() -> void:
	_placa("PRATELEIRA / ESTOQUE", Vector3(4.55, 2.6, 0.6), COR_LARANJA)
	var base := Node3D.new()
	base.position = Vector3(4.55, 0, 0.6)
	base.rotation_degrees = Vector3(0, -90, 0)
	add_child(base)
	for i in range(PRODUTOS_OK.size()):
		var x := -1.9 + float(i) * 0.95
		var produto: Dictionary = PRODUTOS_OK[i]
		_caixa_mesh(base, Vector3(x, 0.75, -0.28), Vector3(0.9, 1.5, 0.06), Color("#7a8896"))
		_caixa_mesh(base, Vector3(x, 0.45, 0), Vector3(0.9, 0.07, 0.62), COR_LARANJA)
		_caixa_mesh(base, Vector3(x, 1.12, 0), Vector3(0.9, 0.07, 0.62), COR_LARANJA)
		_caixa_mesh(base, Vector3(x, 1.52, 0), Vector3(0.9, 0.07, 0.62), COR_LARANJA)
		_rotulo(base, produto["nome"], Vector3(x, 1.72, 0.16), 42, Color.WHITE, false, 0.0016)
		# Estoque já guardado nos vaos de cima (detalhe, sem bloquear o vão da missão)
		for j in range(2):
			_caixa_mesh(base, Vector3(x - 0.2 + float(j) * 0.4, 1.34, -0.05), Vector3(0.34, 0.36, 0.42), produto["cor"])
			_caixa_mesh(base, Vector3(x - 0.2 + float(j) * 0.4, 1.34, 0.17), Vector3(0.26, 0.2, 0.02), Color.WHITE)
		prateleiras[produto["nome"]] = base.to_global(Vector3(x, 0.78, 0.05))
	_sombra_falsa(base, 2.45, 0.22, 0.34)


func _montar_personagem() -> void:
	personagem = Node3D.new()
	personagem.position = Vector3(3.75, 0, 1.75)
	personagem.scale = Vector3.ONE * 0.94
	personagem.rotation_degrees = Vector3(0, -28, 0)
	add_child(personagem)
	var pele := Color("#c68863")
	var camisa := Color("#2470c8")
	var calca := Color("#37474f")
	_caixa_mesh(personagem, Vector3(-0.14, 0.42, 0), Vector3(0.24, 0.84, 0.28), calca)
	_caixa_mesh(personagem, Vector3(0.14, 0.42, 0), Vector3(0.24, 0.84, 0.28), calca)
	_caixa_mesh(personagem, Vector3(-0.14, 0.05, 0.04), Vector3(0.26, 0.1, 0.38), Color("#263238"))
	_caixa_mesh(personagem, Vector3(0.14, 0.05, 0.04), Vector3(0.26, 0.1, 0.38), Color("#263238"))
	_caixa_mesh(personagem, Vector3(0, 1.18, 0), Vector3(0.62, 0.72, 0.34), camisa)
	_caixa_mesh(personagem, Vector3(0, 1.2, 0.19), Vector3(0.56, 0.62, 0.04), COR_AMARELO)
	_caixa_mesh(personagem, Vector3(0, 1.2, 0.22), Vector3(0.56, 0.09, 0.02), Color("#e8edf2"))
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
	_caixa_mesh(personagem, Vector3(0, 1.86, 0), Vector3(0.52, 0.52, 0.52), pele)
	_caixa_mesh(personagem, Vector3(-0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(personagem, Vector3(0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(personagem, Vector3(0, 1.72, 0.27), Vector3(0.18, 0.05, 0.02), Color("#7a4a2b"))
	_caixa_mesh(personagem, Vector3(0, 2.16, 0), Vector3(0.58, 0.14, 0.58), COR_AZUL)
	_caixa_mesh(personagem, Vector3(0, 2.08, 0.42), Vector3(0.5, 0.05, 0.3), COR_AZUL)
	_caixa_mesh(braco_esq, Vector3(0, -0.78, 0.22), Vector3(0.36, 0.46, 0.04), Color("#8a6238"))
	_caixa_mesh(braco_esq, Vector3(0, -0.78, 0.25), Vector3(0.3, 0.4, 0.02), Color("#ffffff"))
	_sombra_falsa(personagem, 0.48)
	_rotulo(personagem, "Técnico de Logística", Vector3(0, 2.45, 0), 40, Color.WHITE)


func _montar_marcador() -> void:
	# Seta amarela flutuante sobre o objetivo atual (ajuda muito no celular)
	marcador = Node3D.new()
	add_child(marcador)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.11
	cm.bottom_radius = 0.0
	cm.height = 0.3
	cm.radial_segments = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = COR_AMARELO
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.material = m
	cone.mesh = cm
	marcador.add_child(cone)
	marcador.visible = false


func _montar_audio() -> void:
	# Buses separados p/ os sliders: Música, Efeitos/máquinas e Vozes
	# (o slider geral mexe no Master). Criados uma vez, em código.
	for nome_bus in ["Musica", "Efeitos", "Vozes"]:
		if AudioServer.get_bus_index(nome_bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome_bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_aplicar_audio()
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		jogadores_audio.append(p)
	_tocar("musica_loop", -22.0, true)


func _aplicar_audio() -> void:
	var valores := {"Master": vol_geral, "Musica": vol_musica, "Efeitos": vol_efeitos, "Vozes": vol_vozes}
	for nome_bus in valores:
		var idx := AudioServer.get_bus_index(nome_bus)
		if idx < 0:
			continue
		var v := clampf(float(valores[nome_bus]), 0.0, 1.0)
		AudioServer.set_bus_mute(idx, v < 0.02)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func _tocar(nome: String, volume_db := -6.0, loop := false) -> void:
	if pausado:
		return  # pausa de verdade: nenhum som novo enquanto pausado
	var caminho := "res://audio/" + nome + ".ogg"
	if not ResourceLoader.exists(caminho):
		return
	var stream: AudioStream = load(caminho)
	if stream is AudioStreamOggVorbis and loop:
		(stream as AudioStreamOggVorbis).loop = true
	var p: AudioStreamPlayer = jogadores_audio[indice_audio]
	indice_audio = (indice_audio + 1) % jogadores_audio.size()
	if nome.begins_with("musica"):
		p.bus = "Musica"
	elif nome.begins_with("entregador_") or nome.begins_with("instrucao_") or nome == "parabens":
		p.bus = "Vozes"
	else:
		p.bus = "Efeitos"
	p.stream = stream
	p.volume_db = volume_db
	p.play()


# ---------------------------------------------------------------- UI 2D (HUD FPS mobile)
func _estilo(cor: Color, raio := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.corner_radius_top_left = raio
	s.corner_radius_top_right = raio
	s.corner_radius_bottom_left = raio
	s.corner_radius_bottom_right = raio
	s.border_color = Color(1, 1, 1, 0.55)
	s.set_border_width_all(3)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _botao_ui(texto: String, cor: Color, id: String, fonte := 30) -> Button:
	var b := Button.new()
	b.name = "Botao_" + id
	b.text = texto
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.focus_mode = Control.FOCUS_NONE
	cor.a = minf(cor.a, 0.88)  # semitransparente: o cenário aparece atrás
	b.add_theme_font_size_override("font_size", fonte)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _estilo(cor))
	b.add_theme_stylebox_override("hover", _estilo(cor.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", _estilo(cor.darkened(0.15)))
	b.custom_minimum_size = Vector2(300, 68)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("icon_max_width", 38)
	b.pressed.connect(_ao_botao_ui.bind(id))
	b.button_down.connect(_feedback_botao.bind(b, true))
	b.button_up.connect(_feedback_botao.bind(b, false))
	b.resized.connect(func() -> void: b.pivot_offset = b.size / 2.0)
	return b


func _feedback_botao(b: Button, apertado: bool) -> void:
	# Botão vivo: afunda um pouquinho ao apertar e volta ao soltar.
	if editando_controles:
		return
	b.pivot_offset = b.size / 2.0
	var alvo := Vector2.ONE * escala_controles * (0.93 if apertado else 1.0)
	# Botões de painel não usam a escala dos controles de jogo.
	if not _eh_controle_jogo(b):
		alvo = Vector2.ONE * (0.95 if apertado else 1.0)
	var tw := create_tween()
	tw.tween_property(b, "scale", alvo, 0.07)


func _eh_controle_jogo(c: Control) -> bool:
	return c == botao_acao or c == botao_confirmar or c == botao_cancelar or c == botao_nota or c == botao_menu_ref or c == botao_pochete


func _icone_botao(b: Button, arquivo: String) -> void:
	# Ícone desenhado como overlay (tamanho garantido no celular).
	# Botão circular do HUD: ícone grande e centrado, sem texto.
	var caminho := "res://texturas/" + arquivo
	if not ResourceLoader.exists(caminho):
		return
	var tex := b.get_node_or_null("IconeOverlay") as TextureRect
	if tex == null:
		tex = TextureRect.new()
		tex.name = "IconeOverlay"
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_child(tex)
		if b.has_meta("hud_circular"):
			var lado := b.size.x * 0.72
			tex.set_anchors_preset(Control.PRESET_TOP_LEFT)
			tex.position = (b.size - Vector2(lado, lado)) / 2.0
			tex.size = Vector2(lado, lado)
		else:
			tex.set_anchors_preset(Control.PRESET_CENTER_LEFT)
			tex.position = Vector2(10, -21)
			tex.size = Vector2(42, 42)
			# Texto deslocado para a direita, sem o ícone cobrir a 1ª letra
			for nome_estilo in ["normal", "hover", "pressed"]:
				var estilo := b.get_theme_stylebox(nome_estilo) as StyleBoxFlat
				if estilo:
					estilo.content_margin_left = 58
	tex.texture = load(caminho)


func _botao_hud(cor: Color, id: String, diametro: float, icone: String, dica: String) -> Button:
	# Botão circular do HUD de jogo: SÓ ícone, sem legenda escrita.
	# A dica vai no tooltip (acessibilidade), nunca desenhada na tela.
	var b := _botao_ui("", cor, id, 24)
	b.set_meta("hud_circular", true)
	b.tooltip_text = dica
	b.custom_minimum_size = Vector2(diametro, diametro)
	b.size = Vector2(diametro, diametro)
	for nome_estilo in ["normal", "hover", "pressed", "disabled"]:
		var estilo := _estilo(cor, int(diametro / 2.0))
		estilo.content_margin_left = 0
		estilo.content_margin_right = 0
		estilo.content_margin_top = 0
		estilo.content_margin_bottom = 0
		estilo.border_color = Color(1, 1, 1, 0.75)
		estilo.set_border_width_all(4)
		if nome_estilo == "hover":
			estilo.bg_color = cor.lightened(0.14)
		elif nome_estilo == "pressed":
			estilo.bg_color = cor.darkened(0.18)
			estilo.border_color = Color(1, 0.9, 0.4, 1)
		elif nome_estilo == "disabled":
			estilo.bg_color = Color(cor, 0.35)
		b.add_theme_stylebox_override(nome_estilo, estilo)
	_icone_botao(b, icone)
	return b


func _rotulo_ui(texto: String, fonte := 28, cor := COR_TEXTO, alinhamento := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", fonte)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = alinhamento
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _criar_painel(nome: String) -> VBoxContainer:
	var raiz := ColorRect.new()
	raiz.color = Color(0.02, 0.07, 0.11, 0.38)
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(raiz)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(centro)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(Color(0.06, 0.13, 0.18, 0.80), 24))
	centro.add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 36)
	margem.add_theme_constant_override("margin_right", 36)
	margem.add_theme_constant_override("margin_top", 18)
	margem.add_theme_constant_override("margin_bottom", 18)
	painel.add_child(margem)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 11)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margem.add_child(vbox)
	raiz.visible = false
	paineis[nome] = raiz
	return vbox


func _montar_ui() -> void:
	hud = CanvasLayer.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS  # UI viva com o jogo pausado
	add_child(hud)

	# Objetivo (topo, centro) + pontos (topo, direita) + menu (topo, esquerda)
	var fundo_obj := Panel.new()
	fundo_obj.add_theme_stylebox_override("panel", _estilo(Color(0.04, 0.1, 0.15, 0.78), 16))
	fundo_obj.set_anchors_preset(Control.PRESET_CENTER_TOP)
	fundo_obj.position = Vector2(-330, 12)
	fundo_obj.size = Vector2(660, 116)
	fundo_obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fundo_obj)
	rotulo_objetivo = _rotulo_ui("", 25, Color("#ffe082"))
	rotulo_objetivo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rotulo_objetivo.position = Vector2(-320, 16)
	rotulo_objetivo.size = Vector2(640, 52)
	hud.add_child(rotulo_objetivo)
	rotulo_dica = _rotulo_ui("", 21, COR_TEXTO)
	rotulo_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rotulo_dica.position = Vector2(-320, 66)
	rotulo_dica.size = Vector2(640, 54)
	hud.add_child(rotulo_dica)
	rotulo_pontos = _rotulo_ui("Pontos: 0", 32, Color("#ffe082"), HORIZONTAL_ALIGNMENT_RIGHT)
	rotulo_pontos.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rotulo_pontos.position = Vector2(-330, 96)
	rotulo_pontos.size = Vector2(310, 44)
	hud.add_child(rotulo_pontos)
	var botao_menu := _botao_hud(Color(0.13, 0.22, 0.29, 0.92), "pausa", 76, "icone_pausa.png", "Pausa / menu")
	botao_menu_ref = botao_menu
	botao_menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	botao_menu.position = Vector2(1188, 12)
	hud.add_child(botao_menu)

	# Diálogo do entregador (acima dos controles)
	rotulo_dialogo = _rotulo_ui("", 27, Color("#fff3b0"))
	rotulo_dialogo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rotulo_dialogo.position = Vector2(-460, -196)
	rotulo_dialogo.size = Vector2(920, 72)
	hud.add_child(rotulo_dialogo)

	# Mira central estilo FPS (ponto + nome do alvo); acende verde com alvo
	var mira := _rotulo_ui("+", 44, Color(1, 1, 1, 0.9))
	mira.name = "Mira"
	mira.set_anchors_preset(Control.PRESET_CENTER)
	mira.position = Vector2(-30, -34)
	mira.size = Vector2(60, 60)
	hud.add_child(mira)
	var alvo_txt := _rotulo_ui("", 25, Color("#ffe082"))
	alvo_txt.name = "AlvoTexto"
	alvo_txt.set_anchors_preset(Control.PRESET_CENTER)
	alvo_txt.position = Vector2(-300, 26)
	alvo_txt.size = Vector2(600, 38)
	hud.add_child(alvo_txt)

	# Analógico virtual estilo shooter mobile (esquerda): base circular
	# translúcida, manche que segue o dedo com limite e volta suave,
	# chevrons que acendem na direção empurrada. Desenho original.
	base_joy = Panel.new()
	base_joy.name = "BaseJoy"
	var estilo_base := _estilo(Color(0.03, 0.10, 0.14, 0.40), 120)
	estilo_base.border_color = Color(1, 1, 1, 0.55)
	estilo_base.set_border_width_all(4)
	base_joy.add_theme_stylebox_override("panel", estilo_base)
	base_joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	base_joy.position = Vector2(38, -275)
	base_joy.size = Vector2(240, 240)
	base_joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(base_joy)
	# Anel do limite do manche
	var anel := Panel.new()
	var estilo_anel := _estilo(Color(1, 1, 1, 0.06), 84)
	estilo_anel.border_color = Color(1, 1, 1, 0.35)
	estilo_anel.set_border_width_all(3)
	anel.add_theme_stylebox_override("panel", estilo_anel)
	anel.position = Vector2(36, 36)
	anel.size = Vector2(168, 168)
	anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_joy.add_child(anel)
	setas_joy.clear()
	for dados in [["▲", Vector2(100, 4), Vector2(0, -1)], ["▼", Vector2(100, 196), Vector2(0, 1)],
			["◀", Vector2(8, 100), Vector2(-1, 0)], ["▶", Vector2(192, 100), Vector2(1, 0)]]:
		var seta := _rotulo_ui(dados[0], 28, Color(1, 1, 1, 0.55))
		seta.position = dados[1]
		seta.size = Vector2(40, 36)
		base_joy.add_child(seta)
		setas_joy.append([seta, dados[2]])
	botao_joy = Panel.new()
	botao_joy.name = "MancheJoy"
	var estilo_manche := _estilo(Color(0.10, 0.62, 0.52, 0.92), 52)
	estilo_manche.border_color = Color(1, 1, 1, 0.85)
	estilo_manche.set_border_width_all(4)
	botao_joy.add_theme_stylebox_override("panel", estilo_manche)
	botao_joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	botao_joy.position = Vector2(106, -207)
	botao_joy.size = Vector2(104, 104)
	botao_joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(botao_joy)
	# Grip: anéis concêntricos (pegada de manche, sem símbolo de outro jogo)
	for dados_anel in [[20.0, 64.0, 0.30], [34.0, 36.0, 0.45]]:
		var miolo := Panel.new()
		var estilo_miolo := _estilo(Color(1, 1, 1, dados_anel[2] * 0.4), int(dados_anel[1] / 2.0))
		estilo_miolo.border_color = Color(1, 1, 1, dados_anel[2])
		estilo_miolo.set_border_width_all(3)
		miolo.add_theme_stylebox_override("panel", estilo_miolo)
		miolo.position = Vector2(dados_anel[0], dados_anel[0])
		miolo.size = Vector2(dados_anel[1], dados_anel[1])
		miolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		botao_joy.add_child(miolo)

	# Cluster de botões de ação (direita), estilo shooter mobile:
	# circulares, SÓ ícone (sem legenda), alvos grandes p/ o polegar.
	# Principal grande: mãozinha (interagir) / caixa c/ seta (pegar/soltar)
	# / estilete / fita, conforme o contexto.
	botao_acao = _botao_hud(Color(0.10, 0.58, 0.34, 0.94), "acao_principal", 156, "icone_mao.png", "Interagir / pegar / soltar")
	botao_acao.set_anchors_preset(Control.PRESET_TOP_LEFT)
	botao_acao.position = Vector2(1078, 502)
	hud.add_child(botao_acao)
	# Check azul: entregar/guardar, só segurando caixa na zona certa
	var b_confirmar := _botao_hud(Color(0.12, 0.42, 0.78, 0.94), "acao_confirmar", 118, "icone_confirmar.png", "Entregar / guardar na zona")
	botao_confirmar = b_confirmar
	b_confirmar.name = "BotaoConfirmar"
	b_confirmar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b_confirmar.position = Vector2(927, 400)
	b_confirmar.visible = false
	hud.add_child(b_confirmar)
	# Seta de retorno vermelha: devolver a caixa (só segurando, sem desconto)
	var b_cancelar := _botao_hud(Color(0.62, 0.20, 0.16, 0.94), "acao_cancelar", 118, "icone_cancelar.png", "Devolver a caixa ao lugar")
	botao_cancelar = b_cancelar
	b_cancelar.name = "BotaoCancelar"
	b_cancelar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b_cancelar.position = Vector2(927, 534)
	b_cancelar.visible = false
	hud.add_child(b_cancelar)
	# Nota fiscal: reler durante a conferência/lançamento
	var b_nota := _botao_hud(Color(0.35, 0.30, 0.58, 0.94), "acao_nota", 100, "icone_nota.png", "Reler a nota fiscal")
	botao_nota = b_nota
	b_nota.name = "BotaoNota"
	b_nota.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b_nota.position = Vector2(1101, 371)
	b_nota.visible = false
	hud.add_child(b_nota)

	# Pochete (inventário): ícone da bolsa + checkzinho se há item na mão
	botao_pochete = _botao_hud(Color(0.13, 0.42, 0.34, 0.94), "pochete", 108, "icone_pochete.png", "Pochete / inventário")
	botao_pochete.name = "BotaoPochete"
	botao_pochete.set_anchors_preset(Control.PRESET_TOP_LEFT)
	botao_pochete.position = Vector2(67, 318)
	hud.add_child(botao_pochete)
	badge_pochete = TextureRect.new()
	badge_pochete.name = "BadgeEquipado"
	if ResourceLoader.exists("res://texturas/icone_confirmar.png"):
		badge_pochete.texture = load("res://texturas/icone_confirmar.png")
	badge_pochete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_pochete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_pochete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_pochete.position = Vector2(72, 66)
	badge_pochete.size = Vector2(34, 34)
	badge_pochete.visible = false
	botao_pochete.add_child(badge_pochete)

	# Minimapa do galpão (canto superior esquerdo, só Android):
	# setores, jogador c/ direção e objetivo. Toque amplia.
	minimapa = preload("res://scripts/minimapa.gd").new()
	minimapa.name = "Minimapa"
	minimapa.size = Vector2(236, 208)
	minimapa.position = Vector2(14, 12)
	minimapa.tooltip_text = "Minimapa — toque para ampliar"
	minimapa.tocado.connect(_alternar_mapa)
	hud.add_child(minimapa)

	elementos_hud = hud.get_children()
	_montar_paineis_ui()
	_montar_personalizacao()
	_montar_mapa_ampliado()
	_aplicar_layout_controles()
	get_viewport().size_changed.connect(_aplicar_layout_controles)


func _montar_mapa_ampliado() -> void:
	# Overlay do minimapa ampliado: mesmo desenho 2D, maior e com os
	# nomes completos dos setores. Toque em qualquer lugar fecha.
	painel_mapa = ColorRect.new()
	painel_mapa.name = "PainelMapa"
	(painel_mapa as ColorRect).color = Color(0.01, 0.05, 0.08, 0.72)
	painel_mapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(painel_mapa)
	var titulo := _rotulo_ui("MAPA DO GALPÃO — toque para fechar", 28, Color("#ffe082"))
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-400, 14)
	titulo.size = Vector2(800, 40)
	painel_mapa.add_child(titulo)
	minimapa_grande = preload("res://scripts/minimapa.gd").new()
	minimapa_grande.name = "MinimapaGrande"
	minimapa_grande.ampliado = true
	minimapa_grande.set_anchors_preset(Control.PRESET_CENTER)
	minimapa_grande.position = Vector2(-360, -272)
	minimapa_grande.size = Vector2(720, 544)
	minimapa_grande.tocado.connect(_alternar_mapa)
	painel_mapa.add_child(minimapa_grande)
	var legenda := _rotulo_ui("▲ você (cone = para onde olha)   ◆ objetivo atual   faixa amarela = doca", 23, COR_TEXTO)
	legenda.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	legenda.position = Vector2(-500, -52)
	legenda.size = Vector2(1000, 36)
	painel_mapa.add_child(legenda)
	painel_mapa.visible = false


func _alternar_mapa() -> void:
	if editando_controles or etapa == 0:
		return
	mapa_aberto = not mapa_aberto
	painel_mapa.visible = mapa_aberto
	vetor_joy = Vector2.ZERO
	vetor_joy_alvo = Vector2.ZERO
	toques.clear()
	_tocar("clique")
	_atualizar_minimapa(true)


func _atualizar_minimapa(forcar := false) -> void:
	# Atualização barata (~10x/s): só passa números e pede redraw 2D.
	if minimapa == null:
		return
	var alvo := _alvo_marcador()
	for mapa in [minimapa, minimapa_grande]:
		if mapa == null:
			continue
		mapa.jogador_pos = jogador.global_position
		mapa.guinada = guinada
		mapa.objetivo_pos = alvo
		mapa.tempo = tempo_anim
		if forcar or mapa.visible:
			mapa.queue_redraw()


func _botao_menu(texto: String, cor: Color, id: String, fonte := 34) -> Button:
	var b := _botao_ui(texto, cor, id, fonte)
	b.custom_minimum_size = Vector2(470, 66)
	return b



func _compactar_painel(vbox: VBoxContainer, largura_texto := 760.0) -> void:
	# Painel largo e baixo: cabe em 1280x576 sem cortar texto/botões.
	for filho in vbox.get_children():
		if filho is Button:
			(filho as Button).custom_minimum_size = Vector2(430, 54)
		elif filho is Label:
			var l := filho as Label
			if l.text.length() > 60:
				l.custom_minimum_size = Vector2(largura_texto, 0)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elif filho is HBoxContainer:
			for neto in filho.get_children():
				if neto is Button:
					(neto as Button).custom_minimum_size.y = 54

func _montar_menu_principal() -> void:
	# Menu estilo Minecraft: logo grande sobre a doca 3D animada ao fundo,
	# botões semitransparentes flutuando — sem bloco/cápsula tapando o jogo.
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(raiz)
	# Véu leve só para leitura (transparente, cenário visível e se mexendo)
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.08, 0.12, 0.22)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(veu)
	var coluna := VBoxContainer.new()
	coluna_menu = coluna
	coluna.set_anchors_preset(Control.PRESET_CENTER)
	coluna.position = Vector2(-235, -348)
	coluna.size = Vector2(470, 696)
	coluna.add_theme_constant_override("separation", 13)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(coluna)
	var logo := TextureRect.new()
	if ResourceLoader.exists("res://texturas/logo-transparente.png"):
		logo.texture = load("res://texturas/logo-transparente.png")
	logo.custom_minimum_size = Vector2(470, 168)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(logo)
	rotulo_splash = _rotulo_ui("Confira a nota fiscal!", 27, Color("#ffe94a"))
	rotulo_splash.rotation_degrees = -3.0
	rotulo_splash.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	rotulo_splash.pivot_offset = Vector2(235, 18)
	coluna.add_child(rotulo_splash)
	coluna.add_child(_botao_menu("▶  JOGAR", Color(0.10, 0.55, 0.30, 0.88), "comecar_normal", 38))
	coluna.add_child(_botao_menu("🎓  APRESENTAÇÃO (CURTA)", Color(0.10, 0.38, 0.68, 0.88), "comecar_apresentacao", 29))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 13)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for item in [["OPÇÕES", "opcoes"], ["SOBRE", "sobre"], ["SAIR", "sair_jogo"]]:
		var b := _botao_ui(item[0], Color(0.16, 0.26, 0.32, 0.88), item[1], 24)
		b.custom_minimum_size = Vector2(148, 58)
		if item[1] == "sair_jogo":
			for nome_estilo in ["normal", "hover", "pressed"]:
				(b.get_theme_stylebox(nome_estilo) as StyleBoxFlat).bg_color = Color(0.5, 0.18, 0.15, 0.9)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(b)
	coluna.add_child(linha)
	var creditos := _rotulo_ui("Senac Itaperuna — Técnico em Logística  •  Ideia: David, aluno Senac  •  Produção: Muse", 19, Color("#c8f2e2"))
	creditos.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	creditos.position = Vector2(18, -38)
	creditos.size = Vector2(900, 28)
	creditos.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	raiz.add_child(creditos)
	var versao := _rotulo_ui("Android v3.2", 19, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	versao.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	versao.position = Vector2(-218, -38)
	versao.size = Vector2(200, 28)
	raiz.add_child(versao)
	raiz.visible = false
	paineis["menu"] = raiz


func _linha_slider_audio(chave: String, titulo: String) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	var rotulo := _rotulo_ui(titulo, 24, COR_TEXTO, HORIZONTAL_ALIGNMENT_LEFT)
	rotulo.custom_minimum_size = Vector2(330, 42)
	linha.add_child(rotulo)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.custom_minimum_size = Vector2(320, 42)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_ao_slider_audio.bind(chave))
	linha.add_child(slider)
	var valor := _rotulo_ui("80%", 24)
	valor.custom_minimum_size = Vector2(84, 42)
	linha.add_child(valor)
	sliders_audio[chave] = slider
	rotulos_audio[chave] = valor
	return linha


func _ao_slider_audio(v: float, chave: String) -> void:
	match chave:
		"geral":
			vol_geral = v
		"musica":
			vol_musica = v
		"efeitos":
			vol_efeitos = v
		"vozes":
			vol_vozes = v
	(rotulos_audio[chave] as Label).text = "%d%%" % int(v * 100.0)
	_aplicar_audio()
	_salvar_config()


func _sincronizar_configuracoes() -> void:
	# Sliders/botões refletem os valores salvos ao abrir as configurações
	var valores := {"geral": vol_geral, "musica": vol_musica, "efeitos": vol_efeitos, "vozes": vol_vozes}
	for chave in valores:
		if sliders_audio.has(chave):
			(sliders_audio[chave] as HSlider).set_value_no_signal(float(valores[chave]))
			(rotulos_audio[chave] as Label).text = "%d%%" % int(float(valores[chave]) * 100.0)
	if slider_sens:
		slider_sens.set_value_no_signal(sensibilidade)
		rotulo_sens.text = "%d%%" % int(sensibilidade * 100.0)
	var nomes_mao := {"ambas": "AMBAS", "direita": "DIREITA", "esquerda": "ESQUERDA"}
	for no in hud.find_children("*", "Button", true, false):
		var b := no as Button
		if b.text.begins_with("MÃO DOMINANTE:"):
			b.text = "MÃO DOMINANTE: " + str(nomes_mao.get(mao_dominante, "AMBAS"))


func _montar_paineis_ui() -> void:
	_montar_menu_principal()

	# Configurações (áudio, conforto, qualidade) — salvas no aparelho
	var opcoes := _criar_painel("opcoes")
	opcoes.add_child(_rotulo_ui("CONFIGURAÇÕES", 36, Color("#ffe082")))
	opcoes.add_child(_rotulo_ui("ÁUDIO", 23, Color("#8fd8c8"), HORIZONTAL_ALIGNMENT_LEFT))
	for dados in [["geral", "Geral"], ["musica", "Música de fundo"], ["efeitos", "Efeitos / máquinas"], ["vozes", "Vozes"]]:
		opcoes.add_child(_linha_slider_audio(dados[0], dados[1]))
	opcoes.add_child(_rotulo_ui("CONFORTO", 23, Color("#8fd8c8"), HORIZONTAL_ALIGNMENT_LEFT))
	var linha_sens := HBoxContainer.new()
	linha_sens.add_theme_constant_override("separation", 14)
	var rot_sens_titulo := _rotulo_ui("Sensibilidade de olhar", 24, COR_TEXTO, HORIZONTAL_ALIGNMENT_LEFT)
	rot_sens_titulo.custom_minimum_size = Vector2(330, 42)
	linha_sens.add_child(rot_sens_titulo)
	slider_sens = HSlider.new()
	slider_sens.min_value = 0.5
	slider_sens.max_value = 2.0
	slider_sens.step = 0.05
	slider_sens.custom_minimum_size = Vector2(320, 42)
	slider_sens.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider_sens.value_changed.connect(func(v: float) -> void:
		sensibilidade = v
		rotulo_sens.text = "%d%%" % int(v * 100.0)
		_salvar_config())
	linha_sens.add_child(slider_sens)
	rotulo_sens = _rotulo_ui("100%", 24)
	rotulo_sens.custom_minimum_size = Vector2(84, 42)
	linha_sens.add_child(rotulo_sens)
	opcoes.add_child(linha_sens)
	var linha_botoes := HBoxContainer.new()
	linha_botoes.add_theme_constant_override("separation", 14)
	linha_botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	var b_mao := _botao_ui("MÃO DOMINANTE: AMBAS", COR_TEAL.darkened(0.1), "opt_mao", 24)
	b_mao.custom_minimum_size = Vector2(392, 54)
	linha_botoes.add_child(b_mao)
	var b_qual := _botao_ui("QUALIDADE: AUTOMÁTICA", COR_AZUL.darkened(0.1), "opt_qualidade", 24)
	b_qual.custom_minimum_size = Vector2(392, 54)
	linha_botoes.add_child(b_qual)
	opcoes.add_child(linha_botoes)
	var linha_botoes2 := HBoxContainer.new()
	linha_botoes2.add_theme_constant_override("separation", 14)
	linha_botoes2.alignment = BoxContainer.ALIGNMENT_CENTER
	var b_pers := _botao_ui("PERSONALIZAR CONTROLES", COR_LARANJA.darkened(0.05), "personalizar_opcoes", 24)
	b_pers.custom_minimum_size = Vector2(392, 54)
	linha_botoes2.add_child(b_pers)
	var b_voltar_cfg := _botao_ui("VOLTAR", COR_VERDE.darkened(0.1), "voltar_configuracoes", 26)
	b_voltar_cfg.custom_minimum_size = Vector2(392, 54)
	linha_botoes2.add_child(b_voltar_cfg)
	opcoes.add_child(linha_botoes2)
	_sincronizar_configuracoes()

	# Tutorial curto dos controles
	var tut := _criar_painel("tutorial")
	tut.add_child(_rotulo_ui("COMO JOGAR", 40, Color("#ffe082")))
	var tut_txt := _rotulo_ui("", 26)
	tut_txt.name = "TextoTutorial"
	tut_txt.custom_minimum_size = Vector2(780, 248)
	tut.add_child(tut_txt)
	var linha_t := HBoxContainer.new()
	linha_t.add_theme_constant_override("separation", 18)
	linha_t.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_t.add_child(_botao_ui("PULAR", Color("#546e7a"), "tutorial_pular", 30))
	linha_t.add_child(_botao_ui("PRÓXIMO", COR_VERDE.darkened(0.1), "tutorial_proximo", 30))
	tut.add_child(linha_t)
	_compactar_painel(tut, 780.0)

	# Sobre
	var sobre := _criar_painel("sobre")
	sobre.add_child(_rotulo_ui("SOBRE O JOGO", 38, Color("#ffe082")))
	sobre.add_child(_rotulo_ui("Jogo 3D de recebimento de mercadorias: nota fiscal, autorização, conferência caixa por caixa, lançamento no sistema e guarda no estoque.\n\nAVISO: jogo desenvolvido com intenção educativa para o curso de Logística do Senac. Não é para venda — a venda é proibida. Foi feito por uma equipe pequena, para contribuir com o curso e com os colegas de turma.\n\nLíder de projeto e autor da ideia: David, aluno Senac (Técnico em Logística). Produção Muse. Arte 100% original. Versão Android com joystick virtual; também existe a versão Meta Quest.", 24))
	_compactar_painel(sobre, 780.0)
	sobre.add_child(_botao_ui("VOLTAR", COR_VERDE.darkened(0.1), "voltar_sobre", 30))

	# Nota fiscal
	var nota := _criar_painel("nota")
	var nota_txt := _rotulo_ui("", 30)
	nota_txt.name = "TextoNota"
	nota_txt.custom_minimum_size = Vector2(660, 300)
	nota.add_child(nota_txt)
	var linha_n := HBoxContainer.new()
	linha_n.add_theme_constant_override("separation", 18)
	linha_n.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_n.add_child(_botao_ui("CANCELAR", Color("#546e7a"), "fechar_nota", 28))
	linha_n.add_child(_botao_ui("CONFIRMAR: CONFERI A NOTA", COR_VERDE.darkened(0.1), "nota_conferida", 28))
	nota.add_child(linha_n)

	# Terminal / lançamento (botões gerados ao abrir)
	var term := _criar_painel("terminal")
	var term_txt := _rotulo_ui("", 29, Color("#35c4ff"))
	term_txt.name = "TextoTerminal"
	term.add_child(term_txt)
	var lista := VBoxContainer.new()
	lista.name = "ListaLancamento"
	lista.add_theme_constant_override("separation", 10)
	term.add_child(lista)
	var linha_s := HBoxContainer.new()
	linha_s.add_theme_constant_override("separation", 18)
	linha_s.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_s.add_child(_botao_ui("CANCELAR", Color("#546e7a"), "fechar_terminal", 28))
	var b_conf := _botao_ui("CONFIRMAR VERIFICAÇÃO", COR_VERDE.darkened(0.1), "confirmar_lancamento", 28)
	b_conf.name = "BotaoConfirmarLancamento"
	b_conf.visible = false
	linha_s.add_child(b_conf)
	term.add_child(linha_s)

	# Pausa (congela a missão de verdade — ver _pausar_jogo)
	var pausa := _criar_painel("pausa")
	pausa.add_child(_rotulo_ui("❚❚ PAUSA", 38, Color("#ffe082")))
	pausa.add_child(_botao_ui("▶ CONTINUAR", COR_VERDE.darkened(0.1), "continuar", 30))
	pausa.add_child(_botao_ui("CONFIGURAÇÕES", COR_TEAL.darkened(0.1), "configuracoes_pausa", 28))
	pausa.add_child(_botao_ui("REINICIAR MISSÃO", COR_LARANJA.darkened(0.1), "reiniciar_missao", 28))
	pausa.add_child(_botao_ui("COMO JOGAR", Color("#546e7a"), "como_jogar_pausa", 28))
	pausa.add_child(_botao_ui("SOBRE / CRÉDITOS", Color("#546e7a"), "sobre_pausa", 28))
	pausa.add_child(_botao_ui("SAIR PRO MENU PRINCIPAL", Color(0.45, 0.22, 0.2, 0.92), "voltar_menu", 27))
	_compactar_painel(pausa)

	_montar_painel_pochete()
	_montar_pergunta_tutorial()

	# Final / resumo
	var fim := _criar_painel("final")
	var fim_txt := _rotulo_ui("", 32)
	fim_txt.name = "TextoFinal"
	fim_txt.custom_minimum_size = Vector2(700, 300)
	fim.add_child(fim_txt)
	var linha_f := HBoxContainer.new()
	linha_f.add_theme_constant_override("separation", 18)
	linha_f.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_f.add_child(_botao_ui("MENU", Color("#546e7a"), "voltar_menu", 30))
	var b_denovo := _botao_ui("JOGAR DE NOVO", COR_VERDE.darkened(0.1), "jogar_de_novo", 30)
	b_denovo.name = "BotaoJogarDeNovo"
	linha_f.add_child(b_denovo)
	var b_partida := _botao_ui("▶ COMEÇAR PARTIDA", Color("#f26a1b"), "comecar_partida", 30)
	b_partida.name = "BotaoComecarPartida"
	b_partida.visible = false
	linha_f.add_child(b_partida)
	fim.add_child(linha_f)




func _montar_painel_pochete() -> void:
	# Pochete visual: bolsa arredondada com zíper que desliza ao abrir e
	# 6 bolsos/slots. Tocar num item equipa na mãozinha FPS e fecha.
	var raiz := Control.new()
	raiz.name = "PainelPochete"
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(raiz)
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.07, 0.11, 0.45)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(veu)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(centro)
	caixa_pochete = PanelContainer.new()
	caixa_pochete.add_theme_stylebox_override("panel", _estilo(Color(0.10, 0.30, 0.26, 0.96), 42))
	centro.add_child(caixa_pochete)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 34)
	margem.add_theme_constant_override("margin_right", 34)
	margem.add_theme_constant_override("margin_top", 16)
	margem.add_theme_constant_override("margin_bottom", 16)
	caixa_pochete.add_child(margem)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margem.add_child(vbox)
	vbox.add_child(_rotulo_ui("POCHETE DO CONFERENTE", 34, Color("#ffe082")))
	# Zíper: trilho com dentinhos + cursor que desliza na abertura
	var trilho := Panel.new()
	trilho.custom_minimum_size = Vector2(780, 26)
	trilho.add_theme_stylebox_override("panel", _estilo(Color(0.05, 0.16, 0.14, 0.95), 12))
	trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(trilho)
	var dentes := _rotulo_ui("▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦ ▦", 17, Color(1, 1, 1, 0.55))
	dentes.position = Vector2(8, 1)
	dentes.size = Vector2(764, 24)
	trilho.add_child(dentes)
	ziper_cursor = Panel.new()
	ziper_cursor.add_theme_stylebox_override("panel", _estilo(COR_AMARELO, 9))
	ziper_cursor.position = Vector2(6, 2)
	ziper_cursor.size = Vector2(34, 22)
	ziper_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trilho.add_child(ziper_cursor)
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 14)
	grade.add_theme_constant_override("v_separation", 12)
	vbox.add_child(grade)
	for item in ITENS_POCHETE:
		var b := _botao_ui("", (item["cor"] as Color).darkened(0.25), "item_" + str(item["id"]), 23)
		b.custom_minimum_size = Vector2(252, 104)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grade.add_child(b)
		botoes_itens[item["id"]] = b
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(linha)
	var dica := _rotulo_ui("Toque p/ equipar na mão • toque de novo p/ guardar • bônus, nunca trava", 20, Color("#c8f2e2"))
	dica.custom_minimum_size = Vector2(560, 44)
	linha.add_child(dica)
	var fechar := _botao_ui("FECHAR", Color("#546e7a"), "fechar_pochete", 26)
	fechar.custom_minimum_size = Vector2(190, 56)
	linha.add_child(fechar)
	raiz.visible = false
	painel_pochete = raiz
	_atualizar_botoes_pochete()


func _atualizar_botoes_pochete() -> void:
	for item in ITENS_POCHETE:
		var b: Button = botoes_itens.get(item["id"], null)
		if b == null:
			continue
		var equipado: bool = item_equipado == str(item["id"])
		b.text = ("✓ " if equipado else "") + str(item["nome"]).to_upper() + "\n" + str(item["uso"]) + ("\nNA MÃO" if equipado else "")
		b.modulate = Color(1.25, 1.2, 0.9) if equipado else Color.WHITE
	if botao_pochete:
		botao_pochete.text = ""  # HUD sem legenda: só o ícone da pochete
		if badge_pochete:
			badge_pochete.visible = item_equipado != ""


func _abrir_pochete() -> void:
	if etapa == 0 or editando_controles:
		return
	ui_aberta = true
	vetor_joy = Vector2.ZERO
	vetor_joy_alvo = Vector2.ZERO
	toques.clear()
	painel_pochete.visible = true
	_atualizar_botoes_pochete()
	_tocar("clique")
	# Animação de abrir: bolsa sobe/escala e o cursor do zíper desliza
	caixa_pochete.pivot_offset = caixa_pochete.size / 2.0
	caixa_pochete.scale = Vector2(0.82, 0.82)
	ziper_cursor.position.x = 6.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(caixa_pochete, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ziper_cursor, "position:x", 738.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _fechar_pochete() -> void:
	if painel_pochete:
		painel_pochete.visible = false
	if etapa != 0:
		ui_aberta = false
	_tocar("clique")


func _equipar_item(id: String) -> void:
	# Tocar no item já equipado guarda de volta na pochete.
	item_equipado = "" if item_equipado == id else id
	_atualizar_mao_item()
	_atualizar_botoes_pochete()
	_tocar("acerto" if item_equipado != "" else "clique")
	for item in ITENS_POCHETE:
		if item_equipado == str(item["id"]):
			_dialogo("Equipado: " + str(item["nome"]) + " — " + str(item["uso"]) + ".")
	if item_equipado == "":
		_dialogo("Item guardado na pochete.")
	_fechar_pochete()
	if etapa == 10 and item_equipado == "leitor":
		# Tutorial 3/3: entregador chega e o fluxo de verdade começa
		etapa = 1
		animando = true
		caminhando = true
		_objetivo("Tutorial 3/3 — O entregador está chegando...", "Fale com ele, confira a nota e autorize a entrada do caminhão.")
		tween_cena = create_tween()
		tween_cena.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		tween_cena.tween_property(entregador, "position", Vector3(-0.5, 0, -2.6), 3.0)
		tween_cena.tween_callback(_entregador_chegou)


func _atualizar_mao_item() -> void:
	# Mostra o item equipado na mãozinha FPS: GLB de modelos/ se existir,
	# senão modelo procedural simples e original.
	for filho in mao_item.get_children():
		filho.queue_free()
	mao_item.visible = item_equipado != ""
	if item_equipado == "":
		return
	var arquivo := ""
	for item in ITENS_POCHETE:
		if item_equipado == str(item["id"]):
			arquivo = str(item["arquivo"])
	if _carregar_modelo(arquivo, mao_item, Vector3(0, -0.13, 0), 0.27, 0.0) != null:
		return
	match item_equipado:
		"estilete":
			_caixa_mesh(mao_item, Vector3(0, 0, 0.03), Vector3(0.045, 0.06, 0.2), COR_AMARELO)
			_caixa_mesh(mao_item, Vector3(0, 0.012, -0.12), Vector3(0.012, 0.035, 0.1), Color("#cfd8dc"))
		"caneta":
			_cilindro(mao_item, Vector3(0, 0, 0), 0.02, 0.24, COR_AZUL, Vector3(90, 0, 0))
			_cilindro(mao_item, Vector3(0, 0, -0.14), 0.012, 0.05, Color("#263238"), Vector3(90, 0, 0))
			_caixa_mesh(mao_item, Vector3(0.025, 0.02, 0.06), Vector3(0.012, 0.03, 0.1), Color("#b0bec5"))
		"prancheta":
			_caixa_mesh(mao_item, Vector3(0, 0.02, 0), Vector3(0.24, 0.32, 0.025), Color("#8a6238"))
			_caixa_mesh(mao_item, Vector3(0, 0.02, -0.02), Vector3(0.2, 0.27, 0.012), Color.WHITE)
			_caixa_mesh(mao_item, Vector3(0, 0.17, -0.025), Vector3(0.09, 0.045, 0.02), Color("#90a4ae"))
			for i in range(4):
				_caixa_mesh(mao_item, Vector3(0, 0.09 - float(i) * 0.055, -0.028), Vector3(0.15, 0.014, 0.006), Color("#90a4ae"))
		"nota":
			var papel := _caixa_mesh(mao_item, Vector3(0, 0.02, 0), Vector3(0.2, 0.29, 0.008), Color.WHITE)
			papel.rotation_degrees.x = -8.0
			for i in range(5):
				_caixa_mesh(mao_item, Vector3(0, 0.11 - float(i) * 0.05, -0.012), Vector3(0.15, 0.013, 0.005), Color("#78909c"))
			_caixa_mesh(mao_item, Vector3(0, 0.145, -0.012), Vector3(0.16, 0.03, 0.005), COR_TEAL)
		"leitor":
			_caixa_mesh(mao_item, Vector3(0, 0.05, -0.02), Vector3(0.075, 0.09, 0.19), Color("#263238"))
			_caixa_mesh(mao_item, Vector3(0, -0.05, 0.03), Vector3(0.06, 0.14, 0.07), Color("#37474f"))
			var visor := _caixa_mesh(mao_item, Vector3(0, 0.075, -0.12), Vector3(0.055, 0.045, 0.012), Color("#2fbf71"))
			visor.mesh.material = _material_emissivo(Color("#2fbf71"), 1.6)
			_caixa_mesh(mao_item, Vector3(0, 0.0, -0.12), Vector3(0.05, 0.02, 0.012), COR_VERMELHO)
		"fita":
			_cilindro(mao_item, Vector3(0, 0, 0), 0.085, 0.055, Color("#d9c9a3"), Vector3(90, 0, 0))
			_cilindro(mao_item, Vector3(0, 0, -0.005), 0.042, 0.06, Color("#8a6238"), Vector3(90, 0, 0))
			_caixa_mesh(mao_item, Vector3(0.07, -0.07, 0), Vector3(0.09, 0.1, 0.008), Color("#e8dcc0"))


func _bonus_pochete(valor: int, texto: String) -> void:
	# Bônus da pochete: ponto extra + feedback, sem contar como acerto/erro.
	pontos = maxi(0, pontos + valor)
	_atualizar_pontos()
	_dialogo(texto + " (+" + str(valor) + ")")


func _montar_pergunta_tutorial() -> void:
	# Ao apertar JOGAR: tela escura + painel sci-fi limpo, NÃO amarelo de
	# um lado e SIM branco (texto preto) do outro. Pergunta sempre.
	var raiz := ColorRect.new()
	raiz.name = "PainelPerguntaTutorial"
	raiz.color = Color(0.01, 0.03, 0.06, 0.86)
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(raiz)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(centro)
	var painel := PanelContainer.new()
	var estilo := _estilo(Color(0.03, 0.10, 0.16, 0.97), 26)
	estilo.border_color = Color("#35c4ff")
	estilo.set_border_width_all(3)
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 48)
	margem.add_theme_constant_override("margin_right", 48)
	margem.add_theme_constant_override("margin_top", 30)
	margem.add_theme_constant_override("margin_bottom", 30)
	painel.add_child(margem)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margem.add_child(vbox)
	vbox.add_child(_rotulo_ui("FAZER O TUTORIAL?", 44, Color("#bfe9ff")))
	vbox.add_child(_rotulo_ui("Um treino rápido e guiado: andar, usar a pochete\ne receber/conferir a nota. Depois começa a partida.", 25, Color("#c8f2e2")))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 22)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(linha)
	var b_nao := _botao_ui("NÃO", Color("#f2c230"), "tutorial_nao", 34)
	b_nao.custom_minimum_size = Vector2(250, 84)
	for cor_nome in ["font_color", "font_hover_color", "font_pressed_color"]:
		b_nao.add_theme_color_override(cor_nome, Color("#10222e"))
	linha.add_child(b_nao)
	var b_sim := _botao_ui("SIM", Color.WHITE, "tutorial_sim", 34)
	b_sim.custom_minimum_size = Vector2(250, 84)
	for cor_nome in ["font_color", "font_hover_color", "font_pressed_color"]:
		b_sim.add_theme_color_override(cor_nome, Color.BLACK)
	linha.add_child(b_sim)
	raiz.visible = false
	paineis["pergunta_tutorial"] = raiz


func _ajustar_menu_responsivo() -> void:
	# Menu cabe em tela baixa (ex.: 1280x576 do realme C71) sem cortar.
	if coluna_menu == null:
		return
	var tela := get_viewport().get_visible_rect().size
	var fator := clampf(tela.y / 720.0, 0.68, 1.0)
	coluna_menu.scale = Vector2(fator, fator)
	coluna_menu.pivot_offset = coluna_menu.size / 2.0
	coluna_menu.position = tela / 2.0 - coluna_menu.size / 2.0


func _atualizar_rotulos_3d(delta: float) -> void:
	# LOD de placas: rótulo pequeno some de longe e no menu (anti-flicker
	# e menos sobreposição); placa grande continua legível.
	tempo_rotulos += delta
	if tempo_rotulos < 0.25:
		return
	tempo_rotulos = 0.0
	for l in rotulos_3d:
		var rotulo := l as Label3D
		if not is_instance_valid(rotulo):
			continue
		var fonte := int(rotulo.get_meta("fonte", 64))
		var dist_max := 7.5 if fonte <= 46 else 16.0
		var dist := camera.global_position.distance_to(rotulo.global_position) if camera else 0.0
		rotulo.visible = dist <= dist_max and dist >= 0.55 and (etapa != 0 or fonte >= 54)


# ------------------------------------------------- layout, config e qualidade
func _controles_jogo() -> Dictionary:
	return {"joy": base_joy, "acao": botao_acao, "confirmar": botao_confirmar,
		"cancelar": botao_cancelar, "nota": botao_nota, "menu": botao_menu_ref,
		"pochete": botao_pochete, "minimapa": minimapa}


func _aplicar_layout_controles() -> void:
	if layout_controles.is_empty():
		layout_controles = layout_padrao.duplicate()
	var tela := get_viewport().get_visible_rect().size
	if tela.x < 10.0:
		tela = Vector2(1280, 720)
	for chave in _controles_jogo():
		var c: Control = _controles_jogo()[chave]
		if c == null:
			continue
		c.set_anchors_preset(Control.PRESET_TOP_LEFT)
		c.position = Vector2(layout_controles.get(chave, layout_padrao[chave])) * tela
		if mao_dominante == "esquerda":
			# Espelhado: joystick vai p/ direita, botões p/ esquerda.
			# O layout salvo NÃO muda — só a exibição inverte.
			c.position.x = tela.x - c.position.x - c.size.x * escala_controles
		c.position.x = clampf(c.position.x, 0.0, maxf(0.0, tela.x - c.size.x * escala_controles))
		c.position.y = clampf(c.position.y, 0.0, maxf(0.0, tela.y - c.size.y * escala_controles))
		c.scale = Vector2.ONE * escala_controles
		c.pivot_offset = c.size / 2.0
		if c != botao_acao:
			c.modulate = Color(1, 1, 1, opacidade_controles)
	_atualizar_posicao_manche()


func _atualizar_posicao_manche() -> void:
	if base_joy == null or botao_joy == null:
		return
	botao_joy.set_anchors_preset(Control.PRESET_TOP_LEFT)
	botao_joy.scale = Vector2.ONE * escala_controles
	botao_joy.pivot_offset = botao_joy.size / 2.0
	botao_joy.modulate = Color(1, 1, 1, opacidade_controles)
	var centro := base_joy.position + base_joy.size * escala_controles / 2.0
	# Manche segue o dedo até o limite do anel (64 px na escala 1)
	botao_joy.position = centro - botao_joy.size * escala_controles / 2.0 + vetor_joy * 64.0 * escala_controles
	var intensidade := vetor_joy.length()
	base_joy.modulate = Color(1, 1, 1, opacidade_controles * (1.0 if intensidade > 0.05 else 0.82))
	# Correndo (empurrado até o fim) o manche esquenta p/ amarelo
	botao_joy.modulate = Color(1.25, 1.12, 0.72, opacidade_controles) if intensidade > 0.88 \
		else Color(1, 1, 1, opacidade_controles)
	for dados in setas_joy:
		var seta := dados[0] as Label
		var dir: Vector2 = dados[1]
		var forca := clampf(vetor_joy.dot(dir), 0.0, 1.0) if intensidade > 0.05 else 0.0
		seta.modulate = Color(1.3, 1.2, 0.6, 0.45 + 0.55 * forca) if forca > 0.25 \
			else Color(1, 1, 1, 0.55)


func _salvar_config() -> void:
	var cfg := ConfigFile.new()
	for chave in layout_controles:
		cfg.set_value("controles", chave, layout_controles[chave])
	cfg.set_value("controles", "layout_versao", 2)
	cfg.set_value("controles", "escala", escala_controles)
	cfg.set_value("controles", "opacidade", opacidade_controles)
	cfg.set_value("geral", "qualidade", qualidade)
	cfg.set_value("geral", "volume", volume_nivel)
	cfg.set_value("audio", "geral", vol_geral)
	cfg.set_value("audio", "musica", vol_musica)
	cfg.set_value("audio", "efeitos", vol_efeitos)
	cfg.set_value("audio", "vozes", vol_vozes)
	cfg.set_value("conforto", "mao_dominante", mao_dominante)
	cfg.set_value("conforto", "sensibilidade", sensibilidade)
	cfg.set_value("geral", "tutorial_feito", tutorial_feito)
	cfg.save("user://config_android.cfg")


func _carregar_config() -> void:
	layout_controles = layout_padrao.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load("user://config_android.cfg") != OK:
		return
	for chave in layout_padrao:
		layout_controles[chave] = cfg.get_value("controles", chave, layout_padrao[chave])
	if int(cfg.get_value("controles", "layout_versao", 1)) < 2:
		# Migração v3.2: botões viraram circulares e o minimapa ocupa o
		# canto esquerdo — a pausa (que morava lá) vai p/ o canto direito.
		# As outras posições personalizadas do jogador são preservadas.
		layout_controles["menu"] = layout_padrao["menu"]
		layout_controles["minimapa"] = layout_padrao["minimapa"]
	escala_controles = clampf(float(cfg.get_value("controles", "escala", 1.0)), 0.75, 1.35)
	opacidade_controles = clampf(float(cfg.get_value("controles", "opacidade", 0.95)), 0.45, 1.0)
	qualidade = str(cfg.get_value("geral", "qualidade", "automatica"))
	volume_nivel = clampi(int(cfg.get_value("geral", "volume", 1)), 0, 2)
	# Migração: sem sliders salvos, o geral nasce do volume antigo
	vol_geral = clampf(float(cfg.get_value("audio", "geral", [0.35, 0.7, 1.0][volume_nivel])), 0.0, 1.0)
	vol_musica = clampf(float(cfg.get_value("audio", "musica", 0.7)), 0.0, 1.0)
	vol_efeitos = clampf(float(cfg.get_value("audio", "efeitos", 0.9)), 0.0, 1.0)
	vol_vozes = clampf(float(cfg.get_value("audio", "vozes", 1.0)), 0.0, 1.0)
	mao_dominante = str(cfg.get_value("conforto", "mao_dominante", "ambas"))
	if mao_dominante not in ["ambas", "direita", "esquerda"]:
		mao_dominante = "ambas"
	sensibilidade = clampf(float(cfg.get_value("conforto", "sensibilidade", 1.0)), 0.5, 2.0)
	tutorial_feito = bool(cfg.get_value("geral", "tutorial_feito", false))


func _poeira_ligada() -> bool:
	# Poeira da doca: ligada em média/alta; na automática só quando a
	# escala de render está alta (>= 0.85); desligada no leve.
	if qualidade == "media" or qualidade == "alta":
		return true
	if qualidade == "automatica":
		return escala_render >= 0.85
	return false


func _atualizar_efeitos_visuais() -> void:
	# MSAA 2x em média/alta (alta já era 2x; 4x pesaria no C71 sem
	# ganho proporcional) e na automática com escala alta; leve sem
	# MSAA p/ proteger o realme C71. Poeira segue a mesma régua.
	var rid := get_viewport().get_viewport_rid()
	var msaa := qualidade == "media" or qualidade == "alta" or (qualidade == "automatica" and escala_render >= 0.85)
	RenderingServer.viewport_set_msaa_3d(rid, RenderingServer.VIEWPORT_MSAA_2X if msaa else RenderingServer.VIEWPORT_MSAA_DISABLED)
	if poeira_doca:
		poeira_doca.emitting = _poeira_ligada()
		poeira_doca.visible = _poeira_ligada()


func _aplicar_qualidade() -> void:
	match qualidade:
		"leve":
			escala_render = 0.68
		"media":
			escala_render = 0.85
		"alta":
			escala_render = 1.0
		_:
			escala_render = clampf(escala_render, 0.68, 1.0)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_scaling_3d_mode(rid, RenderingServer.VIEWPORT_SCALING_3D_MODE_BILINEAR)
	RenderingServer.viewport_set_scaling_3d_scale(rid, escala_render)
	_atualizar_efeitos_visuais()
	if luz_sol:
		luz_sol.shadow_enabled = qualidade == "alta"
	# OmniLights: leve mantém só a da doca (reduzida); o resto acende
	# em média/alta/automática. Nada de luz piscando em nenhum nível.
	for i in range(luzes_omni.size()):
		var omni := luzes_omni[i] as OmniLight3D
		var base := float(omni.get_meta("energia_base", 0.6))
		if qualidade == "leve":
			omni.visible = i == 0
			omni.light_energy = base * 0.8
		elif qualidade == "media":
			omni.visible = true
			omni.light_energy = base * 0.85
		else:
			omni.visible = true
			omni.light_energy = base
	var nomes := {"automatica": "AUTOMÁTICA", "leve": "LEVE", "media": "MÉDIA", "alta": "ALTA"}
	for no in hud.find_children("*", "Button", true, false):
		var b := no as Button
		if b.text.begins_with("QUALIDADE:"):
			b.text = "QUALIDADE: " + str(nomes.get(qualidade, "AUTOMÁTICA"))


func _montar_personalizacao() -> void:
	# Aba estilo PUBG: arrastar cada botão/analógico para onde o dedo alcança.
	var raiz := PanelContainer.new()
	raiz.name = "PainelPersonalizacao"
	raiz.add_theme_stylebox_override("panel", _estilo(Color(0.04, 0.10, 0.15, 0.88), 20))
	raiz.set_anchors_preset(Control.PRESET_CENTER_TOP)
	raiz.position = Vector2(-390, 8)
	raiz.size = Vector2(780, 150)
	hud.add_child(raiz)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 22)
	margem.add_theme_constant_override("margin_right", 22)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	raiz.add_child(margem)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margem.add_child(vbox)
	var titulo_pers := _rotulo_ui("PERSONALIZAR — arraste analógico, botões e minimapa", 23, Color("#ffe082"))
	titulo_pers.autowrap_mode = TextServer.AUTOWRAP_OFF
	vbox.add_child(titulo_pers)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(linha)
	rotulo_tamanho = _rotulo_ui("Tamanho", 22)
	rotulo_tamanho.autowrap_mode = TextServer.AUTOWRAP_OFF
	rotulo_tamanho.custom_minimum_size = Vector2(105, 44)
	linha.add_child(rotulo_tamanho)
	slider_tamanho = HSlider.new()
	slider_tamanho.min_value = 0.75
	slider_tamanho.max_value = 1.35
	slider_tamanho.step = 0.01
	slider_tamanho.custom_minimum_size = Vector2(80, 44)
	slider_tamanho.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider_tamanho.value_changed.connect(func(v: float) -> void:
		escala_controles = v
		rotulo_tamanho.text = "Tamanho %d%%" % int(v * 100.0)
		_aplicar_layout_controles())
	linha.add_child(slider_tamanho)
	rotulo_opacidade = _rotulo_ui("Opacidade", 22)
	rotulo_opacidade.autowrap_mode = TextServer.AUTOWRAP_OFF
	rotulo_opacidade.custom_minimum_size = Vector2(120, 44)
	linha.add_child(rotulo_opacidade)
	slider_opacidade = HSlider.new()
	slider_opacidade.min_value = 0.45
	slider_opacidade.max_value = 1.0
	slider_opacidade.step = 0.01
	slider_opacidade.custom_minimum_size = Vector2(75, 44)
	slider_opacidade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider_opacidade.value_changed.connect(func(v: float) -> void:
		opacidade_controles = v
		rotulo_opacidade.text = "Opacidade %d%%" % int(v * 100.0)
		_aplicar_layout_controles())
	linha.add_child(slider_opacidade)
	for item in [["SALVAR", "pers_salvar", COR_VERDE], ["PADRÃO", "pers_padrao", Color("#546e7a")], ["CONCLUIR", "pers_concluir", COR_AZUL]]:
		var b := _botao_ui(item[0], (item[2] as Color).darkened(0.08), item[1], 23)
		b.custom_minimum_size = Vector2(96, 52)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(b)
	raiz.visible = false
	painel_personalizacao = raiz


func _abrir_personalizacao(origem: String) -> void:
	origem_personalizacao = origem
	editando_controles = true
	ui_aberta = true
	vetor_joy = Vector2.ZERO
	vetor_joy_alvo = Vector2.ZERO
	for chave in paineis:
		(paineis[chave] as Control).visible = false
	for elemento in elementos_hud:
		(elemento as Control).visible = true
	# Mostra todos os botões para posicionar, mesmo os contextuais
	botao_confirmar.visible = true
	botao_cancelar.visible = true
	botao_nota.visible = true
	botao_pochete.visible = true
	if minimapa:
		minimapa.visible = true
	mapa_aberto = false
	if painel_mapa:
		painel_mapa.visible = false
	if painel_pochete:
		painel_pochete.visible = false
	botao_acao.text = ""
	_icone_botao(botao_acao, "icone_mao.png")
	botao_acao.modulate = Color(1, 1, 1, opacidade_controles)
	for chave in _controles_jogo():
		(_controles_jogo()[chave] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	slider_tamanho.value = escala_controles
	slider_opacidade.value = opacidade_controles
	rotulo_tamanho.text = "Tamanho %d%%" % int(escala_controles * 100.0)
	rotulo_opacidade.text = "Opacidade %d%%" % int(opacidade_controles * 100.0)
	painel_personalizacao.visible = true
	rotulo_objetivo.visible = false
	rotulo_dica.visible = false
	rotulo_pontos.visible = false
	_aplicar_layout_controles()
	_tocar("clique")


func _fechar_personalizacao(salvar: bool) -> void:
	if salvar:
		_salvar_config()
	editando_controles = false
	arrastando_controle = ""
	painel_personalizacao.visible = false
	for chave in _controles_jogo():
		var c: Control = _controles_jogo()[chave]
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE if chave == "joy" else Control.MOUSE_FILTER_STOP
	_tocar("clique")
	if origem_personalizacao == "pausa" and etapa != 0:
		_mostrar_painel("pausa")
	elif origem_personalizacao == "configuracoes":
		_mostrar_painel("opcoes")
	elif etapa == 0:
		_mostrar_menu()
	else:
		_fechar_paineis()
	_aplicar_layout_controles()


func _pausar_jogo(valor: bool) -> void:
	# Pausa de verdade: árvore pausada (personagens/tweens do mundo param),
	# _process congela e os sons em andamento seguram (stream_paused).
	pausado = valor
	get_tree().paused = valor
	for p in jogadores_audio:
		(p as AudioStreamPlayer).stream_paused = valor
	if valor:
		vetor_joy = Vector2.ZERO
		vetor_joy_alvo = Vector2.ZERO
		toques.clear()


func _abrir_pausa() -> void:
	if etapa == 0 or editando_controles:
		return
	_pausar_jogo(true)
	_mostrar_painel("pausa")


func _continuar_jogo() -> void:
	_pausar_jogo(false)
	_fechar_paineis()


func _mostrar_painel(nome: String) -> void:
	mapa_aberto = false
	if painel_mapa:
		painel_mapa.visible = false
	if painel_pochete:
		painel_pochete.visible = false
	for chave in paineis:
		(paineis[chave] as Control).visible = chave == nome
	ui_aberta = nome != ""
	for elemento in elementos_hud:
		(elemento as Control).visible = nome == ""
	vetor_joy = Vector2.ZERO
	vetor_joy_alvo = Vector2.ZERO
	toques.clear()


func _fechar_paineis() -> void:
	_mostrar_painel("")


# ---------------------------------------------------------------- fluxo da missão
var tween_cena: Tween = null


func _objetivo(texto: String, dica := "") -> void:
	rotulo_objetivo.text = texto
	rotulo_dica.text = dica


func _dialogo(texto: String) -> void:
	rotulo_dialogo.text = texto


func _atualizar_pontos() -> void:
	rotulo_pontos.text = "Pontos: %d" % pontos


func _pontuar(valor: int, acerto: bool) -> void:
	pontos = maxi(0, pontos + valor)
	if acerto:
		acertos += 1
		_tocar("acerto")
	else:
		erros += 1
		_tocar("erro")
	_atualizar_pontos()


func _matar_tween() -> void:
	if tween_cena and tween_cena.is_valid():
		tween_cena.kill()
	tween_cena = null


func _entregador_ir_para(destino: Vector3, duracao: float, modo_final: String) -> void:
	# Entregador sai da frente andando (com balanço de pernas/braços),
	# em vez de ficar parado bugando na frente das caixas.
	if tween_entregador and tween_entregador.is_valid():
		tween_entregador.kill()
	ent_modo = "dando_espaco"
	caminhando = true
	var direcao := destino - entregador.position
	direcao.y = 0
	if direcao.length() > 0.05:
		entregador.rotation.y = atan2(direcao.x, direcao.z)
	tween_entregador = create_tween()
	tween_entregador.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tween_entregador.tween_property(entregador, "position", destino, duracao)
	tween_entregador.tween_callback(func() -> void:
		caminhando = false
		ent_modo = modo_final
		entregador.position.y = 0.0)


func _resetar_cena() -> void:
	_matar_tween()
	if tween_entregador and tween_entregador.is_valid():
		tween_entregador.kill()
	ent_modo = "esperando"
	caminhao.position = Vector3(-2.9, 0, -10.6)
	cancela.rotation = Vector3.ZERO
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	entregador.position = Vector3(-0.5, 0, -7.2)
	entregador.rotation = Vector3.ZERO
	caminhando = false
	caminhao_andando = false
	animando = false
	caixa_segurada = {}
	_dialogo("")


func _mostrar_menu() -> void:
	_pausar_jogo(false)
	etapa = 0
	_resetar_cena()
	for c in caixas:
		(c["no"] as Node3D).visible = false
	jogador.position = Vector3(0, 0, 3.3)
	guinada = 0.0
	inclinacao = 0.0
	# Doca viva atrás do menu (estilo Minecraft): caminhão na doca,
	# cancela aberta e entregador esperando — a câmera passeia em _process.
	caminhao.position = Vector3(-2.9, 0, -5.4)
	cancela.rotation_degrees.z = 78.0
	entregador.position = Vector3(-0.5, 0, -2.6)
	_objetivo("Itaplayse Minigame Logística", "Analógico para andar, arraste para olhar, mãozinha para interagir.")
	_mostrar_painel("menu")


func _mostrar_tutorial(apresentacao: bool, volta_menu: bool) -> void:
	tutorial_apresentacao = apresentacao
	tutorial_volta_menu = volta_menu
	tutorial_pagina = 0
	var txt := hud.find_child("TextoTutorial", true, false) as Label
	txt.text = TUTORIAL_PAGINAS[0]
	_mostrar_painel("tutorial")


func _iniciar_jogo(apresentacao: bool, tutorial := false) -> void:
	# Partida procedural em ondas (~25 min): 5, 10, 15, 20, 25 caixas,
	# entregador/cor/falas/eventos novos por onda, semente nova a cada
	# Jogar. Apresentação e tutorial são a versão curta (1 onda, 3+1).
	_pausar_jogo(false)
	modo_apresentacao = apresentacao
	modo_tutorial = tutorial
	onda_atual = 1
	total_ondas = 1 if (apresentacao or tutorial) else 5
	pontos = 0
	erros = 0
	acertos = 0
	tempo_inicio = Time.get_ticks_msec() / 1000.0
	rng.seed = randi()
	cores_entregador_usadas.clear()
	_atualizar_pontos()
	_fechar_paineis()
	jogador.position = Vector3(0, 0, 3.3)
	guinada = 0.0
	inclinacao = 0.0
	_tocar("clique")
	_preparar_onda()


func _preparar_onda() -> void:
	_resetar_cena()
	lancados.clear()
	bonus_nota_pochete = false
	# Quantidade da onda + evento aleatório (divergência/avaria/falta/troca)
	var curta := modo_apresentacao or modo_tutorial
	onda_qtd_ok = 3 if curta else mini(5 * onda_atual, 25)
	qtd_produtos_nota = 3 if curta else 5
	evento_onda = "" if curta else ["divergencia", "avaria", "falta", "troca", ""][rng.randi_range(0, 4)]
	# Entregador novo por onda: cor de roupa sem repetir na partida
	var disponiveis: Array = []
	for cor in CORES_ENTREGADOR:
		if cor not in cores_entregador_usadas:
			disponiveis.append(cor)
	var cor_onda: Color = disponiveis[rng.randi_range(0, disponiveis.size() - 1)] if not disponiveis.is_empty() else COR_LARANJA
	cores_entregador_usadas.append(cor_onda)
	for malha in ent_camisa:
		(malha as MeshInstance3D).mesh.material = _material(cor_onda)
	fala_chegada = FALAS_CHEGADA[rng.randi_range(0, FALAS_CHEGADA.size() - 1)]
	_criar_caixas()
	if modo_tutorial:
		# Tutorial jogável guiado: 1) andar até a seta, 2) pochete/leitor,
		# 3) aí sim o entregador chega e o fluxo normal acontece.
		etapa = 9
		animando = false
		caminhando = false
		_objetivo("Tutorial 1/3 — Ande até a seta amarela.", "Analógico da esquerda anda; arraste o lado direito da tela para olhar.")
		return
	etapa = 1
	animando = true
	caminhando = true
	var rotulo_onda := "Apresentação" if modo_apresentacao else "Onda %d de %d" % [onda_atual, total_ondas]
	_objetivo("%s — O entregador está chegando..." % rotulo_onda, "Ande com o analógico (empurrar até o fim corre) e arraste a tela para olhar. %d caixas na nota." % onda_qtd_ok)
	tween_cena = create_tween()
	tween_cena.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tween_cena.tween_property(entregador, "position", Vector3(-0.5, 0, -2.6), 3.4)
	tween_cena.tween_callback(_entregador_chegou)


func _proxima_onda() -> void:
	onda_atual += 1
	_preparar_onda()


func _entregador_chegou() -> void:
	caminhando = false
	animando = false
	ent_modo = "falando"
	if etapa == 1:
		_objetivo("Fale com o entregador (onda %d/%d)." % [onda_atual, total_ondas], "Chegue perto dele: o botão da mãozinha acende. O minimapa e a seta amarela mostram o caminho.")
		_tocar("bip", -10.0)


func _criar_caixas() -> void:
	for c in caixas:
		(c["no"] as Node3D).queue_free()
	caixas.clear()
	var lista: Array = []
	var qtd_ok := onda_qtd_ok
	if evento_onda == "falta":
		qtd_ok = maxi(1, qtd_ok - 1)  # uma caixa da nota não veio
	var deslocamento := rng.randi_range(0, qtd_produtos_nota - 1)
	for i in range(qtd_ok):
		lista.append({"produto": PRODUTOS_OK[(i + deslocamento) % qtd_produtos_nota], "divergente": false, "motivo": ""})
	if evento_onda == "troca" and lista.size() > 1:
		var trocado: Dictionary = lista[lista.size() - 1]
		var prod_trocado: Dictionary = (trocado["produto"] as Dictionary).duplicate()
		prod_trocado["nome"] = str(prod_trocado["nome"]) + " (trocado)"
		trocado["produto"] = prod_trocado
		trocado["divergente"] = true
		trocado["motivo"] = "item trocado, não é o da nota"
	var qtd_div := 1 if (modo_apresentacao or modo_tutorial) else (1 if onda_atual >= 2 else 0)
	if evento_onda == "divergencia" or evento_onda == "avaria":
		qtd_div += 1
	for i in range(qtd_div):
		var d: Dictionary = PRODUTOS_DIVERGENTES[1] if (evento_onda == "avaria" and i == qtd_div - 1) else PRODUTOS_DIVERGENTES[i % PRODUTOS_DIVERGENTES.size()]
		lista.append({"produto": d, "divergente": true, "motivo": d["motivo"]})
	# Embaralha com a semente da partida (ordem muda a cada Jogar)
	for i in range(lista.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp
	# Grade de descarga ao redor da mesa/terminal, sem invadir os sólidos
	var posicoes: Array = []
	var gz := -2.82
	while gz < 1.9 and posicoes.size() < lista.size():
		var gx := -4.35
		while gx < 4.4 and posicoes.size() < lista.size():
			var candidato := Vector3(gx, 0.28, gz)
			var livre := true
			for ret in [Rect2(-1.45, -2.4, 2.9, 1.8), Rect2(-4.1, -1.4, 2.0, 2.0), Rect2(1.85, -2.5, 1.3, 1.2), Rect2(4.0, -1.85, 1.2, 4.9), Rect2(1.05, -3.35, 0.8, 0.8)]:
				if (ret as Rect2).has_point(Vector2(gx, gz)):
					livre = false
			if livre:
				posicoes.append(candidato)
			gx += 0.66
		gz += 0.66
	for i in range(lista.size()):
		var item: Dictionary = lista[i]
		var produto: Dictionary = item["produto"]
		var pos: Vector3 = posicoes[i % posicoes.size()] + Vector3(0, 0.57 * float(i / maxi(1, posicoes.size())), 0)
		var no := Node3D.new()
		no.position = Vector3(-2.9, 1.0, -8.6)
		no.visible = false
		add_child(no)
		var cor_produto: Color = produto["cor"]
		_caixa_mesh(no, Vector3.ZERO, Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CaixaProduto", "res://texturas/papelao_sujo.png")
		# Tampa com dobradiça atrás: o estilete da pochete abre visualmente
		var tampa := Node3D.new()
		tampa.position = Vector3(0, 0.28, -0.275)
		no.add_child(tampa)
		_caixa_mesh(tampa, Vector3(0, 0.015, 0.275), Vector3(0.57, 0.03, 0.57), Color("#b98a5e"))
		_caixa_mesh(tampa, Vector3(0, 0.035, 0.275), Vector3(0.57, 0.015, 0.16), Color("#8a6238"))
		_caixa_mesh(no, Vector3(0, 0, 0.285), Vector3(0.44, 0.3, 0.02), cor_produto)
		_caixa_mesh(no, Vector3(0, 0.285, 0), Vector3(0.16, 0.03, 0.57), Color("#8a6238"))
		for bx in range(5):
			_caixa_mesh(no, Vector3(-0.16 + float(bx) * 0.07, -0.19, 0.29), Vector3(0.025 + float(bx % 2) * 0.025, 0.11, 0.015), Color("#263238"))
		_rotulo(no, "↑↑ FRÁGIL", Vector3(0.13, 0.17, 0.36), 30, COR_VERMELHO, false)
		var rotulo_caixa := _rotulo(no, produto["nome"], Vector3(0, 0.02, 0.40), 40, Color("#10222e"), false, 0.0017)
		if "amassado" in str(produto["nome"]):
			no.rotation_degrees = Vector3(0, 12, 9)
			_caixa_mesh(no, Vector3(0.1, -0.18, 0.29), Vector3(0.34, 0.26, 0.02), Color("#3d5a73"))
			_caixa_mesh(no, Vector3(0, 0.1, 0.3), Vector3(0.6, 0.07, 0.02), COR_VERMELHO)
			_rotulo(no, "VAZANDO!", Vector3(0, -0.36, 0.40), 40, COR_VERMELHO)
		# Sombra de contato da caixa: visível só perto do chão/palete
		# (toggle visual no _process; estados da missão intactos).
		var sombra_caixa := _sombra_falsa(no, 0.42, 0.26, 1.0, Vector3(0, -0.26, 0))
		sombra_caixa.visible = false
		caixas.append({
			"no": no, "nome": produto["nome"], "sombra": sombra_caixa,
			"divergente": item["divergente"], "motivo": item["motivo"],
			"estado": "caminhao", "inspecionada": false,
			"velocidade_y": 0.0, "pos_fila": pos,
			"pos_origem": pos, "estado_origem": "doca", "rotulo": rotulo_caixa, "tampa": tampa,
		})


func _texto_nota() -> String:
	var linhas := "NOTA FISCAL nº %d\nMercado Bom Preço — onda %d de %d\n------------------------\n" % [1041 + onda_atual, onda_atual, total_ondas]
	var contagem := {}
	for i in range(onda_qtd_ok):
		var nome := str(PRODUTOS_OK[i % qtd_produtos_nota]["nome"])
		contagem[nome] = int(contagem.get(nome, 0)) + 1
	for i in range(qtd_produtos_nota):
		var nome := str(PRODUTOS_OK[i]["nome"])
		if contagem.has(nome):
			linhas += "%d caixa(s) - %s\n" % [int(contagem[nome]), nome]
	linhas += "------------------------\nTotal: %d caixas\nConfira se chegou tudo certinho!\nO que não estiver aqui, ou estiver\navariado, vai para DIVERGÊNCIAS." % onda_qtd_ok
	return linhas


func _abrir_nota() -> void:
	var txt := hud.find_child("TextoNota", true, false) as Label
	txt.text = _texto_nota()
	_mostrar_painel("nota")
	_tocar("clique")


func _abrir_terminal() -> void:
	var qtd_ok := qtd_produtos_nota
	var txt := hud.find_child("TextoTerminal", true, false) as Label
	txt.text = "SISTEMA DO MERCADO — LANÇAMENTO\nNota fiscal nº 1042: lance item por item"
	var lista := hud.find_child("ListaLancamento", true, false) as VBoxContainer
	for filho in lista.get_children():
		filho.queue_free()
	for i in range(qtd_ok):
		if lancados.has(i):
			continue
		var b := _botao_ui("LANÇAR: " + str(PRODUTOS_OK[i]["nome"]), COR_TEAL.darkened(0.1), "lancar_" + str(i), 27)
		b.custom_minimum_size = Vector2(560, 60)
		lista.add_child(b)
	var b_conf := hud.find_child("BotaoConfirmarLancamento", true, false) as Button
	b_conf.visible = lancados.size() >= qtd_ok
	if b_conf.visible:
		txt.text = "Todos os itens lançados!\nConfirme a verificação para liberar o estoque."
	_mostrar_painel("terminal")
	_tocar("clique")


func _autorizar_caminhao() -> void:
	etapa = 8
	animando = true
	_pontuar(80, true)
	_objetivo("Etapa 3 de 6 — Caminhão autorizado!", "Cancela abrindo... o caminhão entra de ré na doca. Fique de olho!")
	_dialogo("Entregador: \"Pode entrar! Vou ficar aqui do lado guiando.\"")
	_tocar("acerto")
	_entregador_ir_para(Vector3(-4.3, 0, -1.55), 1.8, "guiando")
	tween_cena = create_tween()
	tween_cena.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tween_cena.tween_property(alavanca, "rotation_degrees:z", -38.0, 0.45)
	tween_cena.parallel().tween_property(cancela, "rotation_degrees:z", 78.0, 1.4)
	tween_cena.tween_callback(func() -> void: caminhao_andando = true)
	tween_cena.tween_property(caminhao, "position:z", -4.6, 4.6)
	for i in range(5):
		tween_cena.parallel().tween_callback(func() -> void: _tocar("bip", -8.0)).set_delay(float(i) * 0.9)
	tween_cena.tween_callback(_descarregar)


func _mostrar_caixa_descarga(no: Node3D) -> void:
	no.visible = true
	no.global_position = Vector3(-2.9, 1.05, -2.85)
	_tocar("caixa", -10.0)


func _descarregar() -> void:
	caminhao_andando = false
	_objetivo("Etapa 4 de 6 — Descarregando a mercadoria...", "As caixas saem do baú para a área de conferência.")
	# Do lado do baú, fora da frente das caixas, acompanhando a descarga
	_entregador_ir_para(Vector3(-4.3, 0, -2.35), 1.2, "observando")
	tween_cena = create_tween()
	tween_cena.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	var duracao_caixa := clampf(4.2 / float(maxi(1, caixas.size())), 0.12, 0.6)
	for c in caixas:
		var no: Node3D = c["no"]
		var destino: Vector3 = c["pos_fila"]
		tween_cena.tween_callback(_mostrar_caixa_descarga.bind(no))
		tween_cena.tween_property(no, "global_position", destino, duracao_caixa)
		tween_cena.tween_interval(0.02)
	tween_cena.tween_callback(_descarga_pronta)


func _descarga_pronta() -> void:
	animando = false
	for c in caixas:
		c["estado"] = "doca"
	etapa = 3
	_objetivo("Etapa 4 de 6 — Confira a mercadoria caixa por caixa.", "Perto da caixa, o botão vira caixa subindo (pegar). Certa vai para a MESA; errada/avariada, para DIVERGÊNCIAS.")
	var aviso_evento := ""
	match evento_onda:
		"falta":
			aviso_evento = " Ops: veio uma caixa a menos que a nota — registra a falta!"
		"troca":
			aviso_evento = " Desconfio que trocaram um item no carregamento..."
		"avaria":
			aviso_evento = " Uma caixa amassou no caminho, cuidado com ela."
		"divergencia":
			aviso_evento = " Pode ter item fora da nota aí no meio."
	_dialogo("Entregador: \"Pronto, espaço livre pra você conferir." + aviso_evento + "\"")
	ent_modo = "observando"
	_tocar("instrucao_conferir")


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
	_dialogo("Entregador: \"Verificação feita! Agora lança aí no sistema.\"")
	_objetivo("Etapa 5 de 6 — Lance no sistema.", "Vá até o terminal SISTEMA e aperte a mãozinha. Lance item por item e confirme.")
	_tocar("instrucao_lancar")


func _verificar_fim_jogo() -> void:
	if etapa != 5:
		return
	var faltam := 0
	for c in caixas:
		if not c["divergente"] and c["estado"] != "prateleira":
			faltam += 1
	if faltam > 0:
		_objetivo("Etapa 6 de 6 — Caixa guardada!", "Faltam %d caixa(s) na prateleira." % faltam)
		return
	if onda_atual < total_ondas:
		# Onda concluída: bônus, respiro e próximo entregador já vem aí
		etapa = 8
		animando = true
		var bonus_onda := 100 * onda_atual
		pontos += bonus_onda
		_atualizar_pontos()
		ent_modo = "comemorando"
		_dialogo("Entregador: \"Onda %d fechada! Já vem o próximo caminhão...\"" % onda_atual)
		_objetivo("Onda %d de %d concluída! Bônus +%d" % [onda_atual, total_ondas, bonus_onda], "Próxima onda: %d caixas. Pontuação acumulada: %d." % [mini(5 * (onda_atual + 1), 25), pontos])
		_tocar("parabens")
		tween_cena = create_tween()
		tween_cena.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		tween_cena.tween_interval(3.0)
		tween_cena.tween_callback(_proxima_onda)
		return
	etapa = 6
	var segundos := int(Time.get_ticks_msec() / 1000.0 - tempo_inicio)
	var bonus := maxi(0, 900 - segundos) if total_ondas > 1 else maxi(0, 180 - segundos)
	pontos += bonus
	_atualizar_pontos()
	var txt := hud.find_child("TextoFinal", true, false) as Label
	var b_denovo := hud.find_child("BotaoJogarDeNovo", true, false) as Button
	var b_partida := hud.find_child("BotaoComecarPartida", true, false) as Button
	if modo_tutorial:
		tutorial_feito = true
		_salvar_config()
		txt.text = "TUTORIAL CONCLUÍDO!\n------------------------\nVocê andou, usou a pochete, conferiu a nota,\nseparou a mercadoria e guardou no estoque.\n\nPontuação do treino: %d pontos\nAgora sim: a partida de verdade tem\n5 ondas, de 5 até 25 caixas por onda!"
		b_denovo.visible = false
		b_partida.visible = true
		_objetivo("Tutorial concluído!", "Aperte COMEÇAR PARTIDA quando estiver pronto.")
	else:
		txt.text = "PARTIDA CONCLUÍDA!\n------------------------\nOndas vencidas: %d de %d\nPontuação: %d pontos\nErros: %d   •   Tempo: %ds\nBônus de tempo: +%d\n\nTrabalho de conferente nota dez!" % [total_ondas, total_ondas, pontos, erros, segundos, bonus]
		b_denovo.visible = true
		b_partida.visible = false
		_objetivo("Missão cumprida!", "Jogue de novo: a semente muda e a partida é outra.")
	ent_modo = "comemorando"
	_dialogo("")
	_mostrar_painel("final")
	_tocar("parabens")


# ---------------------------------------------------------------- interação FPS
func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _na_frente(alvo: Vector3, distancia: float) -> bool:
	if distancia < 1.15:
		return true
	var frente := -jogador.global_transform.basis.z
	var direcao := alvo - jogador.global_position
	direcao.y = 0
	if direcao.length() < 0.01:
		return true
	return frente.dot(direcao.normalized()) > 0.1


func _dentro_da_zona(pos: Vector3, zona: Dictionary) -> bool:
	return _dist_xz(pos, zona["centro"]) <= float(zona["raio"])


func _zona_entrega_atual() -> String:
	# Segurando caixa e dentro de uma zona: ENTREGAR/GUARDAR aparece.
	if caixa_segurada.is_empty():
		return ""
	var pos: Vector3 = (caixa_segurada["no"] as Node3D).global_position
	if etapa == 3:
		if _dentro_da_zona(pos, ZONA_CONFERENCIA):
			return "mesa"
		if _dentro_da_zona(pos, ZONA_DIVERGENCIA):
			return "divergencia"
	elif etapa == 5:
		var alvo: Vector3 = prateleiras.get(caixa_segurada["nome"], Vector3.ZERO)
		if alvo != Vector3.ZERO and _dist_xz(pos, alvo) < 1.3:
			return "prateleira"
	return ""


func _atualizar_acao() -> void:
	if editando_controles:
		return
	# Decide o alvo contextual: qual botão principal aparece e o que a mira diz.
	acao_atual = {}
	var b_confirmar := hud.find_child("BotaoConfirmar", true, false) as Button
	var b_cancelar := hud.find_child("BotaoCancelar", true, false) as Button
	var b_nota := hud.find_child("BotaoNota", true, false) as Button
	var mira := hud.find_child("Mira", true, false) as Label
	var alvo_txt := hud.find_child("AlvoTexto", true, false) as Label
	b_nota.visible = etapa >= 2 and etapa <= 5 and caixa_segurada.is_empty() and not ui_aberta
	if not caixa_segurada.is_empty():
		acao_atual = {"tipo": "soltar", "rotulo": "SOLTAR", "alvo": str(caixa_segurada["nome"])}
		b_cancelar.visible = not ui_aberta
		var zona := _zona_entrega_atual()
		b_confirmar.visible = zona != "" and not ui_aberta
		confirmar_disponivel = b_confirmar.visible
		b_confirmar.text = ""
		_icone_botao(b_confirmar, "icone_guardar.png" if zona == "prateleira" else "icone_confirmar.png")
		b_confirmar.tooltip_text = "Guardar no vão da prateleira" if zona == "prateleira" else "Entregar na zona"
	elif etapa != 0 and etapa != 6 and not animando:
		b_cancelar.visible = false
		b_confirmar.visible = false
		var candidatos: Array = []
		var pos_j := jogador.global_position
		if etapa >= 1:
			var d := _dist_xz(pos_j, entregador.global_position)
			if d < 2.6 and _na_frente(entregador.global_position, d):
				candidatos.append({"tipo": "entregador", "rotulo": "INTERAGIR", "alvo": "Entregador", "d": d})
		if etapa == 2 or etapa == 3:
			var d := _dist_xz(pos_j, POS_NOTA)
			if d < 2.2 and _na_frente(POS_NOTA, d):
				candidatos.append({"tipo": "nota", "rotulo": "INTERAGIR", "alvo": "Nota fiscal", "d": d})
		if etapa >= 1 and etapa <= 7:
			var d := _dist_xz(pos_j, POS_AUTORIZAR)
			if d < 2.4 and _na_frente(POS_AUTORIZAR, d):
				candidatos.append({"tipo": "autorizar", "rotulo": "INTERAGIR", "alvo": "Autorizar entrada", "d": d})
		if etapa >= 3 and etapa <= 5:
			var d := _dist_xz(pos_j, POS_TERMINAL)
			if d < 2.4 and _na_frente(POS_TERMINAL, d):
				candidatos.append({"tipo": "terminal", "rotulo": "INTERAGIR", "alvo": "Sistema do mercado", "d": d})
		# Pochete: estilete abre caixa na mesa; fita lacra avariada nas
		# divergências. Prioridade sobre PEGAR (d menor), uma vez por caixa.
		if item_equipado == "estilete" or item_equipado == "fita":
			for i in range(caixas.size()):
				var c: Dictionary = caixas[i]
				var pos_c: Vector3 = (c["no"] as Node3D).global_position
				var d := _dist_xz(pos_j, pos_c)
				if d >= 2.35 or not _na_frente(pos_c, d):
					continue
				if item_equipado == "estilete" and c["estado"] == "conferencia_ok" and not bool(c.get("aberta", false)):
					candidatos.append({"tipo": "abrir_caixa", "id": i, "rotulo": "ABRIR CAIXA", "alvo": "Estilete: " + str(c["nome"]), "d": d - 1.0})
				elif item_equipado == "fita" and c["estado"] == "divergencia_ok" and "amassado" in str(c["nome"]) and not bool(c.get("lacrada", false)):
					candidatos.append({"tipo": "lacrar_caixa", "id": i, "rotulo": "LACRAR CAIXA", "alvo": "Fita: " + str(c["nome"]), "d": d - 1.0})
		if etapa == 3 or etapa == 5:
			for i in range(caixas.size()):
				var c: Dictionary = caixas[i]
				var estado_ok: bool = (etapa == 3 and c["estado"] == "doca") or (etapa == 5 and c["estado"] == "conferencia_ok")
				if not estado_ok:
					continue
				var pos_c: Vector3 = (c["no"] as Node3D).global_position
				var d := _dist_xz(pos_j, pos_c)
				if d < 2.35 and _na_frente(pos_c, d):
					candidatos.append({"tipo": "caixa", "id": i, "rotulo": "PEGAR", "alvo": "Caixa: " + str(c["nome"]), "d": d})
		candidatos.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))
		if not candidatos.is_empty():
			# Histerese: não fica trocando PEGAR/INTERAGIR a cada quadro
			# quando dois alvos estão perto (texto sobreposto no vídeo).
			var escolhido: Dictionary = candidatos[0]
			if not acao_atual.is_empty():
				for cand in candidatos:
					if str(cand["tipo"]) == str(acao_atual.get("tipo", "")) and int(cand.get("id", -1)) == int(acao_atual.get("id", -1)):
						if float(escolhido["d"]) > float(cand["d"]) - 0.4:
							escolhido = cand
						break
			acao_atual = escolhido
	else:
		b_cancelar.visible = false
		b_confirmar.visible = false
	# Botão principal (só ícone) + mira. Ícone conta a ação:
	# mãozinha=interagir, caixa subindo=pegar, caixa descendo=soltar,
	# estilete=abrir, fita=lacrar. Sem ação: esmaecido e sem pulso.
	botao_acao.text = ""
	if acao_atual.is_empty():
		acao_disponivel = false
		confirmar_disponivel = false
		_icone_botao(botao_acao, "icone_mao.png")
		botao_acao.tooltip_text = "Interagir (chegue perto do alvo)"
		botao_acao.modulate = Color(0.72, 0.78, 0.80, opacidade_controles * 0.45)
		mira.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
		alvo_txt.text = ""
	else:
		acao_disponivel = true
		var icones := {"soltar": "icone_soltar.png", "caixa": "icone_pegar.png",
			"abrir_caixa": "icone_abrir.png", "lacrar_caixa": "icone_lacrar.png"}
		_icone_botao(botao_acao, str(icones.get(str(acao_atual["tipo"]), "icone_mao.png")))
		botao_acao.tooltip_text = str(acao_atual["rotulo"]).capitalize()
		botao_acao.modulate = Color(1, 1, 1, opacidade_controles)
		mira.add_theme_color_override("font_color", Color("#2fbf71"))
		alvo_txt.text = str(acao_atual.get("alvo", ""))


func _executar_acao_principal() -> void:
	if ui_aberta or acao_atual.is_empty():
		if not ui_aberta and etapa > 0 and etapa < 6:
			_objetivo(rotulo_objetivo.text, "Chegue perto do alvo (seta amarela) para o botão acender.")
		return
	match str(acao_atual["tipo"]):
		"abrir_caixa":
			var i := int(acao_atual["id"])
			if i >= 0 and i < caixas.size() and not bool(caixas[i].get("aberta", false)):
				caixas[i]["aberta"] = true
				var tampa: Node3D = caixas[i].get("tampa", null)
				if tampa:
					var tw := create_tween()
					tw.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
					tw.tween_property(tampa, "rotation_degrees:x", -108.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_tocar("caixa")
				_bonus_pochete(15, "Estilete: caixa aberta e conferida por dentro!")
		"lacrar_caixa":
			var i := int(acao_atual["id"])
			if i >= 0 and i < caixas.size() and not bool(caixas[i].get("lacrada", false)):
				caixas[i]["lacrada"] = true
				var no_c: Node3D = caixas[i]["no"]
				_caixa_mesh(no_c, Vector3(0, 0.30, 0), Vector3(0.59, 0.035, 0.18), Color("#d9c9a3"))
				_caixa_mesh(no_c, Vector3(0, 0.30, 0), Vector3(0.18, 0.035, 0.59), Color("#d9c9a3"))
				_tocar("acerto")
				_bonus_pochete(15, "Fita adesiva: caixa avariada lacrada p/ devolução!")
		"soltar":
			_soltar_caixa()
		"caixa":
			_pegar_caixa(int(acao_atual["id"]))
		"entregador":
			if etapa == 1 and not animando:
				_dialogo("Entregador: \"" + fala_chegada + "\"")
				_tocar("entregador_chegada")
				_pontuar(50, true)
				etapa = 2
				_objetivo("Etapa 2 de 6 — Confira a nota fiscal.", "Leia os itens e aperte CONFIRMAR: CONFERI A NOTA.")
				_abrir_nota()
				# Entregou a nota e falou: sai da frente, para o lado do poste
				_entregador_ir_para(Vector3(2.15, 0, -3.05), 1.7, "observando")
			else:
				_dialogo("Entregador: \"" + FALAS_DIVERGENCIA[rng.randi_range(0, FALAS_DIVERGENCIA.size() - 1)] + "\"")
				_tocar("entregador_divergencia")
		"nota":
			_abrir_nota()
		"autorizar":
			if etapa == 7 and not animando:
				_autorizar_caminhao()
			elif etapa == 2:
				_objetivo(rotulo_objetivo.text, "Confira a nota fiscal primeiro (botão NOTA).")
				_tocar("erro", -12.0)
			elif etapa >= 3:
				_objetivo(rotulo_objetivo.text, "O caminhão já foi autorizado e está na doca.")
			else:
				_objetivo(rotulo_objetivo.text, "Primeiro fale com o entregador e confira a nota.")
				_tocar("erro", -12.0)
		"terminal":
			if etapa == 4:
				_abrir_terminal()
			elif etapa < 4:
				_objetivo(rotulo_objetivo.text, "Primeiro confira a mercadoria; o lançamento vem depois.")
			else:
				_objetivo(rotulo_objetivo.text, "Lançamento já feito. Agora é guardar no estoque.")


func _pegar_caixa(indice: int) -> void:
	if indice < 0 or indice >= caixas.size() or not caixa_segurada.is_empty():
		return
	var c: Dictionary = caixas[indice]
	c["pos_origem"] = (c["no"] as Node3D).global_position
	c["estado_origem"] = c["estado"]
	caixa_segurada = c
	c["estado"] = "segurada"
	(c["no"] as Node3D).scale = Vector3.ONE * 0.72
	if c.has("rotulo"):
		(c["rotulo"] as Label3D).visible = false
	if not c["inspecionada"]:
		c["inspecionada"] = true
		_pontuar(20, true)
	_tocar("caixa")
	_bip_leitor(c)
	if etapa == 3:
		_objetivo("Etapa 4 de 6 — Caixa na mão: " + str(c["nome"]), "Certa vai para a MESA; errada/avariada, para DIVERGÊNCIAS. Na zona, aperte o check azul.")
	elif etapa == 5:
		_objetivo("Etapa 6 de 6 — Guardando: " + str(c["nome"]), "Leve até o vão da prateleira com esse nome e aperte o botão da prateleira com check.")


func _bip_leitor(c: Dictionary) -> void:
	# Leitor equipado: bipa ao pegar/conferir a caixa, +2 uma vez por caixa.
	if item_equipado == "leitor" and not bool(c.get("lida", false)):
		c["lida"] = true
		_tocar("bip")
		_bonus_pochete(2, "Leitor: bip! Código lido: " + str(c["nome"]))


func _cancelar_caixa() -> void:
	# CANCELAR segurando: devolve a caixa ao lugar, sem desconto.
	if caixa_segurada.is_empty():
		return
	var c := caixa_segurada
	caixa_segurada = {}
	var no: Node3D = c["no"]
	no.scale = Vector3.ONE
	if c.has("rotulo"):
		(c["rotulo"] as Label3D).visible = true
	no.global_position = c["pos_origem"]
	c["estado"] = c["estado_origem"]
	_tocar("clique")
	_objetivo(rotulo_objetivo.text, "Caixa devolvida ao lugar. Sem desconto.")


func _soltar_caixa() -> void:
	if caixa_segurada.is_empty():
		return
	var c := caixa_segurada
	caixa_segurada = {}
	var no: Node3D = c["no"]
	no.scale = Vector3.ONE
	if c.has("rotulo"):
		(c["rotulo"] as Label3D).visible = true
	var pos := no.global_position
	if etapa == 3:
		if _dentro_da_zona(pos, ZONA_CONFERENCIA):
			if not c["divergente"]:
				c["estado"] = "conferencia_ok"
				_encaixar_na_mesa(c)
				_pontuar(100, true)
				_bip_leitor(c)
				_objetivo("Etapa 4 de 6 — Caixa certa na mesa!", _restantes_texto())
			else:
				c["estado"] = "doca"
				no.global_position = Vector3(pos.x, 0.28, pos.z)
				_pontuar(-50, false)
				_objetivo("Ops! Essa caixa é divergência: " + str(c["motivo"]) + ".", "Pegue de novo e leve para o palete vermelho DIVERGÊNCIAS. (-50)")
		elif _dentro_da_zona(pos, ZONA_DIVERGENCIA):
			if c["divergente"]:
				c["estado"] = "divergencia_ok"
				_encaixar_divergencia(c)
				_pontuar(150, true)
				_bip_leitor(c)
				_objetivo("Etapa 4 de 6 — Divergência separada!", _restantes_texto())
			else:
				c["estado"] = "doca"
				no.global_position = Vector3(pos.x, 0.28, pos.z)
				_pontuar(-50, false)
				_objetivo("Ops! Essa caixa está certinha na nota.", "Pegue de novo e leve para a mesa de CONFERÊNCIA. (-50)")
		else:
			c["estado"] = "doca"
			c["velocidade_y"] = 0.0
			_objetivo("Etapa 4 de 6 — Caixa solta no chão.", _restantes_texto() + " Pegue de novo quando quiser.")
		_verificar_fim_conferencia()
	elif etapa == 5:
		var alvo: Vector3 = prateleiras.get(c["nome"], Vector3.ZERO)
		if alvo != Vector3.ZERO and _dist_xz(pos, alvo) < 1.3:
			c["estado"] = "prateleira"
			var ja_guardadas := 0
			for outra in caixas:
				if outra != c and outra["estado"] == "prateleira" and outra["nome"] == c["nome"]:
					ja_guardadas += 1
			no.global_position = alvo + Vector3(0, float(ja_guardadas / 2) * 0.57, (0.16 if ja_guardadas % 2 == 1 else -0.16))
			no.rotation = Vector3(0, deg_to_rad(-90), 0)
			_pontuar(120, true)
			_tocar("caixa")
			_verificar_fim_jogo()
		else:
			c["estado"] = "conferencia_ok"
			c["velocidade_y"] = 0.0
			_objetivo("Etapa 6 de 6 — Quase!", "Solte bem em frente ao vão com o nome \"" + str(c["nome"]) + "\" (o botão da prateleira acende).")
	else:
		c["estado"] = "doca"
		c["velocidade_y"] = 0.0


func _encaixar_na_mesa(c: Dictionary) -> void:
	var indice := 0
	for outra in caixas:
		if outra["estado"] == "conferencia_ok" and outra != c:
			indice += 1
	var no: Node3D = c["no"]
	no.global_position = Vector3(-0.96 + float(indice % 5) * 0.48, 1.21 + float(indice / 10) * 0.57, -1.78 + float((indice / 5) % 2) * 0.56)
	no.rotation = Vector3.ZERO
	_tocar("caixa")


func _encaixar_divergencia(c: Dictionary) -> void:
	var indice := 0
	for outra in caixas:
		if outra["estado"] == "divergencia_ok" and outra != c:
			indice += 1
	var no: Node3D = c["no"]
	no.global_position = Vector3(-3.62 + float(indice % 3) * 0.52, 0.46 + float(indice / 6) * 0.57, -0.68 + float((indice / 3) % 2) * 0.56)
	no.rotation = Vector3.ZERO
	_tocar("caixa")


# ---------------------------------------------------------------- botões da UI
func _ao_botao_ui(id: String) -> void:
	if id.begins_with("lancar_"):
		if etapa != 4:
			return
		var i := int(id.trim_prefix("lancar_"))
		if not lancados.has(i):
			lancados[i] = true
			_tocar("bip")
			_pontuar(30, true)
			_abrir_terminal()  # redesenha a lista sem o item lançado
		return
	if id.begins_with("item_"):
		_equipar_item(id.trim_prefix("item_"))
		return
	match id:
		"pochete":
			if not ui_aberta and etapa != 0:
				_abrir_pochete()
		"fechar_pochete":
			_fechar_pochete()
		"acao_principal":
			_executar_acao_principal()
		"acao_confirmar":
			_soltar_caixa()  # ENTREGAR/GUARDAR dentro da zona
		"acao_cancelar":
			_cancelar_caixa()
		"acao_nota":
			_abrir_nota()
		"comecar_normal":
			_tocar("clique")
			_mostrar_painel("pergunta_tutorial")
		"tutorial_sim":
			_tocar("acerto")
			_iniciar_jogo(false, true)
		"tutorial_nao":
			_tocar("clique")
			_iniciar_jogo(false)
		"comecar_partida":
			_tocar("acerto")
			_iniciar_jogo(false)
		"comecar_apresentacao":
			_tocar("clique")
			_iniciar_jogo(true)
		"sair_jogo":
			_tocar("clique")
			get_tree().quit()
		"como_jogar":
			tutorial_volta_pausa = false
			_tocar("clique")
			_mostrar_tutorial(false, true)
		"como_jogar_pausa":
			tutorial_volta_pausa = true
			_mostrar_tutorial(false, true)
		"sobre":
			sobre_volta_pausa = false
			_tocar("clique")
			_mostrar_painel("sobre")
		"sobre_pausa":
			sobre_volta_pausa = true
			_mostrar_painel("sobre")
		"voltar_sobre":
			if sobre_volta_pausa and etapa != 0:
				_mostrar_painel("pausa")
			else:
				_tocar("clique")
				_mostrar_menu()
		"opcoes":
			origem_configuracoes = "menu"
			_sincronizar_configuracoes()
			_tocar("clique")
			_mostrar_painel("opcoes")
		"configuracoes_pausa":
			origem_configuracoes = "pausa"
			_sincronizar_configuracoes()
			_mostrar_painel("opcoes")
		"voltar_configuracoes":
			if origem_configuracoes == "pausa" and etapa != 0:
				_mostrar_painel("pausa")
			else:
				_tocar("clique")
				_mostrar_menu()
		"opt_mao":
			var ordem_mao := ["ambas", "direita", "esquerda"]
			mao_dominante = ordem_mao[(ordem_mao.find(mao_dominante) + 1) % ordem_mao.size()]
			_aplicar_layout_controles()
			_sincronizar_configuracoes()
			_salvar_config()
			_tocar("acerto")
		"personalizar_opcoes":
			_abrir_personalizacao("configuracoes")
		"personalizar_pausa":
			_abrir_personalizacao("pausa")
		"pers_salvar":
			_salvar_config()
			_tocar("acerto")
			_objetivo("Controles salvos!", "Posições, tamanho e opacidade ficam guardados neste aparelho.")
		"pers_padrao":
			layout_controles = layout_padrao.duplicate()
			escala_controles = 1.0
			opacidade_controles = 0.95
			slider_tamanho.value = 1.0
			slider_opacidade.value = 0.95
			_aplicar_layout_controles()
			_tocar("clique")
		"pers_concluir":
			_fechar_personalizacao(true)
		"opt_qualidade":
			var ordem := ["automatica", "leve", "media", "alta"]
			qualidade = ordem[(ordem.find(qualidade) + 1) % ordem.size()]
			_aplicar_qualidade()
			_salvar_config()
			_tocar("acerto")
		"voltar_menu":
			_pausar_jogo(false)
			_tocar("clique")
			_mostrar_menu()
		"tutorial_proximo":
			tutorial_pagina += 1
			_tocar("clique")
			if tutorial_pagina >= TUTORIAL_PAGINAS.size():
				if tutorial_volta_pausa and etapa != 0:
					_mostrar_painel("pausa")
				elif tutorial_volta_menu:
					_mostrar_menu()
				else:
					_iniciar_jogo(tutorial_apresentacao)
			else:
				var txt := hud.find_child("TextoTutorial", true, false) as Label
				txt.text = TUTORIAL_PAGINAS[tutorial_pagina]
		"tutorial_pular":
			_tocar("clique")
			if tutorial_volta_pausa and etapa != 0:
				_mostrar_painel("pausa")
			elif tutorial_volta_menu:
				_mostrar_menu()
			else:
				_iniciar_jogo(tutorial_apresentacao)
		"fechar_nota":
			_tocar("clique")
			_fechar_paineis()
			if etapa == 2:
				_objetivo("Etapa 2 de 6 — Confira a nota fiscal.", "Aperte o botão da nota para reler, ou a mãozinha na prancheta da mesa.")
		"nota_conferida":
			_fechar_paineis()
			if etapa == 2:
				_pontuar(100, true)
				if (item_equipado == "caneta" or item_equipado == "prancheta") and not bonus_nota_pochete:
					bonus_nota_pochete = true
					_bonus_pochete(10, ("Caneta: nota assinada" if item_equipado == "caneta" else "Prancheta: nota conferida e anotada") + "!")
				etapa = 7
				_dialogo("")
				_objetivo("Etapa 3 de 6 — Autorize a entrada do caminhão.", "Vá até o poste AUTORIZAR ENTRADA e aperte a mãozinha.")
				_tocar("bip")
			else:
				_tocar("clique")
		"fechar_terminal":
			_tocar("clique")
			_fechar_paineis()
			if etapa == 4:
				_objetivo("Etapa 5 de 6 — Lance no sistema.", "Mãozinha no terminal para continuar lançando.")
		"confirmar_lancamento":
			_fechar_paineis()
			if etapa == 4:
				_tocar("bip")
				_pontuar(150, true)
				etapa = 5
				_dialogo("")
				_objetivo("Etapa 6 de 6 — Guarde no estoque.", "Pegue as caixas da mesa e guarde no vão com o nome do produto (botão da prateleira).")
				_tocar("instrucao_guardar")
		"pausa":
			if etapa != 0 and not ui_aberta:
				_abrir_pausa()
		"continuar":
			_continuar_jogo()
		"reiniciar_missao", "jogar_de_novo":
			_pausar_jogo(false)
			_tocar("clique")
			_iniciar_jogo(modo_apresentacao)


# ---------------------------------------------------------------- entrada (toque/mouse/teclado)
func _centro_joy() -> Vector2:
	return base_joy.global_position + base_joy.size * escala_controles / 2.0


func _input(evento: InputEvent) -> void:
	# Arrastar controles na aba de personalização (antes dos botões).
	if not editando_controles:
		return
	var tela := get_viewport().get_visible_rect().size
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed:
			_comecar_arrasto_controle(toque.position)
		else:
			arrastando_controle = ""
	elif evento is InputEventScreenDrag and arrastando_controle != "":
		var arrasto := evento as InputEventScreenDrag
		_mover_controle(arrasto.position, tela)
	elif evento is InputEventMouseButton:
		var clique := evento as InputEventMouseButton
		if clique.device != -2 and clique.button_index == MOUSE_BUTTON_LEFT:
			if clique.pressed:
				_comecar_arrasto_controle(clique.position)
			else:
				arrastando_controle = ""
	elif evento is InputEventMouseMotion and arrastando_controle != "":
		var mov := evento as InputEventMouseMotion
		if mov.device != -2:
			_mover_controle(mov.position, tela)


func _comecar_arrasto_controle(pos: Vector2) -> void:
	# Não arrasta quando o toque é no painel de cima (sliders/botões).
	if painel_personalizacao and painel_personalizacao.get_global_rect().has_point(pos):
		return
	for chave in _controles_jogo():
		var c: Control = _controles_jogo()[chave]
		if c.get_global_rect().grow(14).has_point(pos):
			arrastando_controle = chave
			desloc_arrasto = pos - c.global_position
			return


func _mover_controle(pos: Vector2, tela: Vector2) -> void:
	if arrastando_controle == "" or not _controles_jogo().has(arrastando_controle):
		return
	var c: Control = _controles_jogo()[arrastando_controle]
	var nova := pos - desloc_arrasto
	nova.x = clampf(nova.x, 0.0, tela.x - c.size.x * escala_controles)
	nova.y = clampf(nova.y, 0.0, tela.y - c.size.y * escala_controles)
	var layout_x := nova.x / tela.x
	if mao_dominante == "esquerda":
		# Arrastando espelhado: grava de volta no layout base (sem espelho)
		layout_x = 1.0 - (nova.x + c.size.x * escala_controles) / tela.x
	layout_controles[arrastando_controle] = Vector2(layout_x, nova.y / tela.y)
	_aplicar_layout_controles()


func _unhandled_input(evento: InputEvent) -> void:
	if pausado:
		if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode in [KEY_ESCAPE, KEY_P]:
			if painel_pochete and painel_pochete.visible:
				_fechar_pochete()
			elif (paineis["pausa"] as Control).visible:
				_continuar_jogo()
		return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_E, KEY_SPACE:
				_executar_acao_principal()
			KEY_F:
				if not caixa_segurada.is_empty():
					_soltar_caixa()
			KEY_Q:
				_cancelar_caixa()
			KEY_N:
				if etapa >= 2 and etapa <= 5 and not ui_aberta:
					_abrir_nota()
			KEY_B, KEY_I:
				if etapa != 0 and not ui_aberta:
					_abrir_pochete()
				elif painel_pochete and painel_pochete.visible:
					_fechar_pochete()
			KEY_ESCAPE, KEY_P:
				if painel_pochete and painel_pochete.visible:
					_fechar_pochete()
				elif ui_aberta and etapa != 0:
					_fechar_paineis()
				elif etapa != 0:
					_abrir_pausa()
		return
	if ui_aberta or mapa_aberto:
		return
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed:
			if toque.position.distance_to(_centro_joy()) < 185.0 * escala_controles:
				toques[toque.index] = "joy"
				_atualizar_joy(toque.position)
			elif toque.position.x > get_viewport().get_visible_rect().size.x * 0.36:
				toques[toque.index] = "olhar"
		else:
			if toques.get(toque.index, "") == "joy":
				vetor_joy_alvo = Vector2.ZERO
			toques.erase(toque.index)
	elif evento is InputEventScreenDrag:
		var arrasto := evento as InputEventScreenDrag
		match str(toques.get(arrasto.index, "")):
			"joy":
				_atualizar_joy(arrasto.position)
			"olhar":
				_olhar(arrasto.relative)
	elif evento is InputEventMouseButton:
		var clique := evento as InputEventMouseButton
		if clique.device == -2:
			return  # mouse emulado do toque: quem trata é o caminho de toque
		if clique.button_index == MOUSE_BUTTON_LEFT:
			if clique.pressed and clique.position.distance_to(_centro_joy()) < 185.0 * escala_controles:
				toques[-1] = "joy"
				_atualizar_joy(clique.position)
			elif clique.pressed:
				arrastando_mouse = true
			else:
				arrastando_mouse = false
				if toques.get(-1, "") == "joy":
					vetor_joy_alvo = Vector2.ZERO
				toques.erase(-1)
	elif evento is InputEventMouseMotion:
		var mov := evento as InputEventMouseMotion
		if mov.device == -2:
			return
		if toques.get(-1, "") == "joy":
			_atualizar_joy(mov.position)
		elif arrastando_mouse:
			_olhar(mov.relative)


func _atualizar_joy(pos: Vector2) -> void:
	# Analógico de verdade: zona morta + intensidade proporcional (curva
	# suave: empurrar pouco anda devagar, até o fim anda rápido).
	var vetor := (pos - _centro_joy()) / (100.0 * escala_controles)
	if vetor.length() > 1.0:
		vetor = vetor.normalized()  # manche segue o dedo até o limite
	var intensidade := vetor.length()
	if intensidade < 0.14:
		vetor_joy_alvo = Vector2.ZERO
	else:
		var ajustada := (intensidade - 0.14) / 0.86
		vetor_joy_alvo = vetor.normalized() * pow(ajustada, 1.25)


func _olhar(relativo: Vector2) -> void:
	guinada -= relativo.x * 0.0045 * sensibilidade
	inclinacao = clampf(inclinacao - relativo.y * 0.0045 * sensibilidade, -1.15, 1.15)


# ---------------------------------------------------------------- movimento e mundo
const OBSTACULOS := [
	Rect2(-1.25, -2.2, 2.5, 1.4),    # mesa de conferência
	Rect2(-3.9, -1.2, 1.6, 1.6),     # palete de divergências
	Rect2(2.0, -2.35, 1.0, 0.9),     # terminal
	Rect2(4.15, -1.7, 0.95, 4.6),    # prateleira da missão
	Rect2(1.2, -3.2, 0.5, 0.5),      # poste de autorização
	Rect2(-5.1, 2.0, 1.3, 1.2),      # pilha de paletes
	Rect2(2.85, 3.15, 1.6, 1.1),     # caixas decorativas
	Rect2(3.4, 1.4, 0.7, 0.7),       # técnico de logística
	Rect2(-8.5, -2.6, 1.05, 7.6),    # rack porta-paletes esquerdo
	Rect2(7.45, -1.2, 1.05, 6.0),    # rack porta-paletes direito
	Rect2(-1.7, 6.4, 4.6, 1.1),      # rack do fundo
	Rect2(-7.1, 5.45, 3.3, 2.05),    # escritório (vidro + mesa)
	Rect2(4.85, 5.3, 2.3, 1.2),      # mesa de separação
	Rect2(3.55, 5.75, 1.25, 1.15),   # palete + engradado da separação
	Rect2(-1.05, 5.3, 3.3, 0.9),     # esteira transportadora
	Rect2(-4.0, 6.45, 0.8, 0.8),     # escada de estoque
	Rect2(3.15, 6.15, 0.8, 0.8),     # rolo de filme stretch
	Rect2(-8.0, -3.45, 1.5, 0.85),   # barris canto esquerdo
	Rect2(7.2, -3.45, 0.85, 0.85),   # barril canto direito
	Rect2(1.75, 2.35, 0.85, 1.0),    # paleteira decorativa
]


func _resolver_colisoes(pos: Vector3) -> Vector3:
	# Paredes invisíveis nos limites + sólidos: mesa, palete, terminal,
	# prateleira, poste, paletes, caixas decorativas, técnico, caminhão,
	# cones, caixas da missão e o entregador. Nada de atravessar nem
	# passar por cima de objeto/boneco.
	var raio := 0.34
	for passagem in range(3):
		pos.x = clampf(pos.x, -8.0, 8.0)
		pos.z = clampf(pos.z, -3.54, 7.0)
		var retangulos: Array = OBSTACULOS.duplicate()
		# Caminhão é sólido onde estiver (na rua ou na doca)
		retangulos.append(Rect2(caminhao.position.x - 1.28, caminhao.position.z - 3.05, 2.56, 4.95))
		# Cerca/portaria: não entra na rua nem atravessa a cancela
		retangulos.append(Rect2(-8.6, -6.65, 17.2, 0.5))
		for r in retangulos:
			var ret: Rect2 = (r as Rect2).grow(raio)
			if ret.has_point(Vector2(pos.x, pos.z)):
				var esquerda := pos.x - ret.position.x
				var direita := ret.position.x + ret.size.x - pos.x
				var cima := pos.z - ret.position.y
				var baixo := ret.position.y + ret.size.y - pos.z
				var menor := minf(minf(esquerda, direita), minf(cima, baixo))
				if menor == esquerda:
					pos.x = ret.position.x
				elif menor == direita:
					pos.x = ret.position.x + ret.size.x
				elif menor == cima:
					pos.z = ret.position.y
				else:
					pos.z = ret.position.y + ret.size.y
		# Círculos sólidos: entregador, cones e caixas no chão/mesa
		var circulos: Array = [[entregador.global_position, 0.58]]
		# Ambiente vivo sólido: empilhadeira e funcionário c/ transpalete
		# (círculos móveis) + personagens ambientes parados.
		if empilhadeira:
			circulos.append([empilhadeira.global_position + empilhadeira.global_transform.basis.z * 0.55, 1.05])
		if funcionario_transpalete:
			circulos.append([funcionario_transpalete.global_position + funcionario_transpalete.global_transform.basis.z * 0.5, 0.8])
		circulos.append([Vector3(-3.2, 0, 6.35), 0.5])
		circulos.append([Vector3(4.35, 0, 4.75), 0.5])
		for cone_pos in [Vector3(-4.3, 0, -3.1), Vector3(-1.5, 0, -3.1), Vector3(1.9, 0, -3.3), Vector3(-4.4, 0, 0.9), Vector3(-5.6, 0, -3.15), Vector3(5.9, 0, -3.15)]:
			circulos.append([cone_pos, 0.3])
		for c in caixas:
			if c["estado"] in ["doca", "conferencia_ok", "divergencia_ok"]:
				circulos.append([(c["no"] as Node3D).global_position, 0.46])
		for item in circulos:
			var centro: Vector3 = item[0]
			var r_min := float(item[1]) + raio * 0.55
			var d := _dist_xz(pos, centro)
			if d < r_min:
				var dir := pos - centro
				dir.y = 0
				if dir.length() < 0.001:
					dir = Vector3(0, 0, 1)
				pos = centro + dir.normalized() * r_min
				pos.y = 0
	pos.x = clampf(pos.x, -8.0, 8.0)
	pos.z = clampf(pos.z, -3.54, 7.0)
	return pos

func _mover_jogador(delta: float) -> void:
	jogador.rotation.y = guinada
	cabeca.rotation.x = inclinacao
	if ui_aberta or etapa == 0:
		return
	var entrada := vetor_joy
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		entrada.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		entrada.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		entrada.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		entrada.x += 1.0
	if entrada.length() > 1.0:
		entrada = entrada.normalized()
	if entrada.length() > 0.05:
		var frente := -jogador.global_transform.basis.z
		frente.y = 0
		frente = frente.normalized()
		var lado := jogador.global_transform.basis.x
		lado.y = 0
		lado = lado.normalized()
		# Analógico no fim = correr (boost suave a partir de 85%)
		var correndo := smoothstep(0.85, 1.0, entrada.length())
		var velocidade := 3.0 * (1.0 + 0.38 * correndo)
		camera.fov = lerpf(camera.fov, 72.0 + 4.0 * correndo, delta * 5.0)
		var movimento := (lado * entrada.x - frente * entrada.y) * velocidade * delta
		# Subpassos: não atravessa parede/objeto nem correndo
		var passos := maxi(1, int(ceil(movimento.length() / 0.07)))
		for i in range(passos):
			jogador.global_position = _resolver_colisoes(jogador.global_position + movimento / float(passos))
		cabeca.position.y = 1.62 + sin(tempo_anim * (9.0 + 3.0 * correndo)) * 0.022 * entrada.length()
	else:
		cabeca.position.y = lerpf(cabeca.position.y, 1.62, delta * 8.0)
		camera.fov = lerpf(camera.fov, 72.0, delta * 5.0)


func _alvo_marcador() -> Vector3:
	match etapa:
		9:
			return Vector3(0, 1.1, 0.4)
		10:
			return Vector3(0, 1.6, -1.5)
		1:
			return entregador.global_position + Vector3(0, 2.85, 0)
		2:
			return POS_NOTA + Vector3(0, 1.75, 0)
		7:
			return POS_AUTORIZAR + Vector3(0, 2.25, 0)
		3:
			if not caixa_segurada.is_empty():
				if caixa_segurada["divergente"]:
					return Vector3(-3.1, 1.65, -0.4)
				return Vector3(0, 1.95, -1.5)
			var melhor := Vector3.INF
			var menor := 999.0
			for c in caixas:
				if c["estado"] == "doca":
					var p: Vector3 = (c["no"] as Node3D).global_position
					var d := _dist_xz(jogador.global_position, p)
					if d < menor:
						menor = d
						melhor = p + Vector3(0, 1.05, 0)
			return melhor
		4:
			return POS_TERMINAL + Vector3(0, 2.35, 0)
		5:
			if not caixa_segurada.is_empty():
				var alvo: Vector3 = prateleiras.get(caixa_segurada["nome"], Vector3.ZERO)
				return alvo + Vector3(0, 1.35, 0)
			return Vector3(0, 1.95, -1.5)
	return Vector3.INF


func _process(delta: float) -> void:
	if pausado:
		return  # missão, personagens e ambiente vivo congelados na pausa
	tempo_anim += delta
	# Caminhões da frente da empresa: atravessando, saindo e dando ré
	for item in caminhoes_rua:
		var no_c: Node3D = item["no"]
		var fase := tempo_anim + float(item["fase"])
		match str(item["tipo"]):
			"atravessa":
				var ciclo := fmod(fase * 1.55, 34.0)
				no_c.position = Vector3(-17.0 + ciclo, 0, -10.6)
				no_c.rotation.y = deg_to_rad(-90.0)
			"sai":
				var ciclo2 := fmod(fase * 1.35, 34.0)
				no_c.position = Vector3(17.0 - ciclo2, 0, -8.3)
				no_c.rotation.y = deg_to_rad(90.0)
			"re":
				var vai := 0.5 + 0.5 * sin(fase * 0.42)
				no_c.position = Vector3(3.0, 0, lerpf(-10.9, -13.45, vai))
	if etapa == 0:
		# Menu panorâmico tipo drone: câmera flutua na frente da empresa,
		# varrendo a fachada laranja e as docas com caminhões.
		var passeio := sin(tempo_anim * 0.11)
		jogador.position = Vector3(passeio * 6.2, 4.5 + sin(tempo_anim * 0.07) * 0.55, -5.2 - absf(passeio) * 0.8)
		var alvo := Vector3(passeio * 2.4, 2.5, -15.6)
		_ajustar_menu_responsivo()
		guinada = atan2(-(alvo.x - jogador.position.x), -(alvo.z - jogador.position.z))
		var dist_alvo := Vector2(alvo.x - jogador.position.x, alvo.z - jogador.position.z).length()
		inclinacao = atan2(alvo.y - (jogador.position.y + 1.62), dist_alvo)
		if rotulo_splash:
			var pulso := 1.0 + 0.035 * sin(tempo_anim * 4.2)
			rotulo_splash.scale = Vector2(pulso, pulso)
	# Personagem do menu / técnico respirando
	if personagem:
		personagem.position.y = 0.03 * sin(tempo_anim * 2.0)
		personagem.rotation_degrees.y = -38.0 + 5.0 * sin(tempo_anim * 0.7)
		braco_esq.rotation_degrees.x = 14.0 * sin(tempo_anim * 2.0)
		braco_dir.rotation_degrees.x = -14.0 * sin(tempo_anim * 2.0)
	# Entregador andando / parado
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
		match ent_modo:
			"falando":
				# Gesticula entregando a nota / explicando
				ent_braco_dir.rotation_degrees.x = -62.0 + sin(tempo_anim * 3.4) * 16.0
				ent_braco_esq.rotation_degrees.x = sin(tempo_anim * 2.6) * 18.0
				entregador.position.y = absf(sin(tempo_anim * 3.4)) * 0.02
			"guiando":
				# Sinaliza para o caminhão entrar de ré
				ent_braco_dir.rotation_degrees.x = -95.0 + sin(tempo_anim * 4.5) * 28.0
				ent_braco_esq.rotation_degrees.x = -95.0 - sin(tempo_anim * 4.5) * 28.0
				entregador.position.y = 0.0
			"observando":
				# Aponta de leve para a mercadoria e acompanha o jogador com o corpo
				ent_braco_dir.rotation_degrees.x = -38.0 + sin(tempo_anim * 1.7) * 7.0
				ent_braco_esq.rotation_degrees.x = sin(tempo_anim * 1.8) * 5.0
				entregador.position.y = 0.0
				if etapa >= 3 and etapa <= 5:
					var alvo := jogador.global_position - entregador.global_position
					alvo.y = 0
					if alvo.length() > 0.4:
						entregador.rotation.y = lerp_angle(entregador.rotation.y, atan2(alvo.x, alvo.z), minf(1.0, delta * 2.5))
			"comemorando":
				ent_braco_dir.rotation_degrees.x = -165.0 + sin(tempo_anim * 7.0) * 18.0
				ent_braco_esq.rotation_degrees.x = -165.0 - sin(tempo_anim * 7.0) * 18.0
				entregador.position.y = absf(sin(tempo_anim * 6.0)) * 0.09
			_:
				ent_braco_esq.rotation_degrees.x = sin(tempo_anim * 1.8) * 5.0
				ent_braco_dir.rotation_degrees.x = -sin(tempo_anim * 1.8) * 5.0
				entregador.position.y = 0.0
	if caminhao_andando:
		for roda in rodas:
			(roda as MeshInstance3D).rotate_x(delta * 2.4)
	# Ambiente vivo: empilhadeira vai/volta no corredor esquerdo e o
	# funcionário empurra a transpalete no direito (pausa suave nas pontas).
	if empilhadeira:
		var fase_e := tempo_anim * 0.20
		empilhadeira.position.z = 2.0 + sin(fase_e) * 3.1
		var alvo_y := 0.0 if cos(fase_e) >= 0.0 else PI
		empilhadeira.rotation.y = lerp_angle(empilhadeira.rotation.y, alvo_y, minf(1.0, delta * 1.6))
		for roda_e in rodas_empilhadeira:
			(roda_e as MeshInstance3D).rotate_x(delta * cos(fase_e) * 1.8)
		if giroflex:
			giroflex.rotation.y += delta * 5.0  # gira o giroflex, sem piscar luz
	if funcionario_transpalete:
		var fase_f := tempo_anim * 0.24 + 2.1
		funcionario_transpalete.position.z = 2.2 + sin(fase_f) * 2.55
		var alvo_yf := 0.0 if cos(fase_f) >= 0.0 else PI
		funcionario_transpalete.rotation.y = lerp_angle(funcionario_transpalete.rotation.y, alvo_yf, minf(1.0, delta * 2.2))
		var passo := sin(tempo_anim * 6.4) * 22.0 * clampf(absf(cos(fase_f)) * 2.2, 0.0, 1.0)
		if ft_perna_esq:
			ft_perna_esq.rotation_degrees.x = passo
			ft_perna_dir.rotation_degrees.x = -passo
		funcionario_transpalete.position.y = absf(sin(tempo_anim * 6.4)) * 0.03 * clampf(absf(cos(fase_f)) * 2.2, 0.0, 1.0)
	# Mãozinha só aparece jogando (não no drone do menu)
	if mao_fps:
		mao_fps.visible = etapa != 0 and modelo_maos_fps == null
	if modelo_maos_fps:
		modelo_maos_fps.visible = etapa != 0
	if mao_item:
		mao_item.visible = etapa != 0 and item_equipado != ""
	# Item da pochete balança de leve na mão
	if mao_item and mao_item.visible:
		mao_item.position.y = -0.315 + sin(tempo_anim * 2.6) * 0.006
	_mover_jogador(delta)
	if etapa == 9 and _dist_xz(jogador.global_position, Vector3(0, 0, 0.4)) < 1.25:
		etapa = 10
		_tocar("acerto")
		_objetivo("Tutorial 2/3 — Abra a POCHETE e equipe o Leitor.", "Botão da pochete (bolsinha) no canto da tela: toque no Leitor de código de barras.")
	# Caixa segurada acompanha a frente do jogador
	if not caixa_segurada.is_empty():
		var no: Node3D = caixa_segurada["no"]
		var frente := -jogador.global_transform.basis.z
		var lado := jogador.global_transform.basis.x
		var alvo := jogador.global_position + frente * 0.95 + lado * 0.30 + Vector3(0, 0.76 + sin(tempo_anim * 3.0) * 0.015, 0)
		no.global_position = no.global_position.lerp(alvo, minf(1.0, delta * 14.0))
		no.rotation.y = lerp_angle(no.rotation.y, guinada, minf(1.0, delta * 10.0))
	# Gravidade simples das caixas soltas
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
	# Blob das caixas só quando estão no chão/palete de divergências
	for c in caixas:
		var sombra_c: MeshInstance3D = c.get("sombra", null)
		if sombra_c:
			var no_c: Node3D = c["no"]
			sombra_c.visible = no_c.visible and no_c.global_position.y < 0.55
	# Marcador do objetivo
	var alvo_m := _alvo_marcador()
	var dist_m := jogador.global_position.distance_to(alvo_m) if alvo_m != Vector3.INF else 0.0
	if alvo_m == Vector3.INF or ui_aberta or etapa == 0 or dist_m < 1.5:
		marcador.visible = false
	else:
		marcador.visible = true
		marcador.scale = Vector3.ONE * clampf(dist_m * 0.16, 0.38, 0.75)
		marcador.global_position = alvo_m + Vector3(0, sin(tempo_anim * 3.2) * 0.07, 0)
		marcador.rotation.y += delta * 2.2
	# Manche acompanha o dedo rápido e volta suave ao centro ao soltar
	var taxa_joy := 22.0 if vetor_joy_alvo != Vector2.ZERO else 11.0
	vetor_joy = vetor_joy.lerp(vetor_joy_alvo, minf(1.0, delta * taxa_joy))
	if vetor_joy_alvo == Vector2.ZERO and vetor_joy.length() < 0.01:
		vetor_joy = Vector2.ZERO
	_atualizar_posicao_manche()
	# Pulso de destaque: ação disponível "respira" (sem texto no HUD)
	if not editando_controles and not ui_aberta and etapa != 0:
		var pulso := 1.0 + 0.05 * (0.5 + 0.5 * sin(tempo_anim * 6.0))
		if acao_disponivel and not botao_acao.is_pressed():
			botao_acao.scale = Vector2.ONE * escala_controles * pulso
		elif not botao_acao.is_pressed():
			botao_acao.scale = Vector2.ONE * escala_controles
		if confirmar_disponivel and botao_confirmar.visible and not botao_confirmar.is_pressed():
			botao_confirmar.scale = Vector2.ONE * escala_controles * pulso
	# Minimapa: redraw 2D barato a ~10 Hz (objetivo pulsa sem custar FPS)
	tempo_mapa += delta
	if tempo_mapa >= 0.1 and etapa != 0:
		tempo_mapa = 0.0
		_atualizar_minimapa()
	_atualizar_rotulos_3d(delta)
	# Qualidade automática: ajusta a resolução 3D pelo FPS (sem piscar:
	# só muda a cada 2 s e em degraus pequenos) — pensado p/ realme C71.
	if qualidade == "automatica" and etapa != 0:
		tempo_fps += delta
		if tempo_fps >= 2.0:
			tempo_fps = 0.0
			var fps := Engine.get_frames_per_second()
			var nova := escala_render
			if fps < 42:
				nova = maxf(0.68, escala_render - 0.08)
			elif fps > 56:
				nova = minf(1.0, escala_render + 0.05)
			if absf(nova - escala_render) > 0.001:
				escala_render = nova
				RenderingServer.viewport_set_scaling_3d_scale(get_viewport().get_viewport_rid(), escala_render)
				_atualizar_efeitos_visuais()  # MSAA/poeira acompanham a escala
	_atualizar_acao()


# ---------------------------------------------------------------- teste na VM (capturas)
func _modo_teste() -> void:
	# Uso: godot --path . -- --shot=doca --saida=/tmp/doca.png
	# Sem esses argumentos (celular), não faz nada.
	var shot := ""
	var saida := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--saida="):
			saida = arg.trim_prefix("--saida=")
	if "--teste-toque" in OS.get_cmdline_user_args():
		_teste_toque()
		return
	if "--teste-logica" in OS.get_cmdline_user_args():
		_teste_logica()
		return
	if "--teste-colisao" in OS.get_cmdline_user_args():
		_teste_colisao()
		return
	if "--teste-pausa" in OS.get_cmdline_user_args():
		_teste_pausa()
		return
	if "--teste-ondas" in OS.get_cmdline_user_args():
		_teste_ondas()
		return
	if "--teste-hud" in OS.get_cmdline_user_args():
		_teste_hud()
		return
	if shot == "" or saida == "":
		return
	print("prateleiras: ", prateleiras)
	match shot:
		"menu":
			pass
		"pergunta":
			_mostrar_painel("pergunta_tutorial")
		"pochete", "pausa", "galpao":
			_iniciar_jogo(false)
			_matar_tween()
			animando = false
			caminhando = false
			etapa = 3
			jogador.position = Vector3(0, 0, 2.6)
			guinada = 0.0
			if shot == "pochete":
				_abrir_pochete()
			elif shot == "pausa":
				_abrir_pausa()
			else:
				jogador.position = Vector3(-3.4, 0, -2.4)
				guinada = deg_to_rad(128.0)
				inclinacao = -0.06
		"personalizacao":
			_abrir_personalizacao("opcoes")
		"sobre":
			_mostrar_painel("sobre")
		"opcoes":
			_mostrar_painel("opcoes")
		"hud":
			_iniciar_jogo(false)
			_matar_tween()
			animando = false
			caminhando = false
			caminhao.position.z = -4.6
			entregador.position = Vector3(-4.3, 0, -2.35)
			ent_modo = "observando"
			for c in caixas:
				c["estado"] = "doca"
				var no: Node3D = c["no"]
				no.visible = true
				no.global_position = c["pos_fila"]
			etapa = 3
			jogador.position = Vector3(0.4, 0, 0.6)
			guinada = 0.18
			vetor_joy = Vector2(0.45, -0.7)
			vetor_joy_alvo = vetor_joy
			_pegar_caixa(0)
			(caixas[0]["no"] as Node3D).global_position = Vector3(0.4, 1.02, -0.3)
			_objetivo("Etapa 4 de 6 — Confira a mercadoria caixa por caixa.", "Na zona, o check azul acende: entregue a caixa certa na mesa.")
		"hud-interagir", "mapa":
			_iniciar_jogo(false)
			_matar_tween()
			animando = false
			caminhando = false
			caminhao.position.z = -4.6
			entregador.position = Vector3(-7.2, 0, -2.35)
			ent_modo = "observando"
			for c in caixas:
				c["estado"] = "doca"
				var no: Node3D = c["no"]
				no.visible = true
				no.global_position = c["pos_fila"]
			etapa = 3
			# Perto da 1ª caixa da fila: mãozinha vira "pegar", nota visível
			var pos_caixa: Vector3 = caixas[0]["pos_fila"]
			jogador.position = pos_caixa + Vector3(0.35, 0, 1.15)
			guinada = atan2(-(pos_caixa.x - jogador.position.x), -(pos_caixa.z - jogador.position.z))
			vetor_joy = Vector2(-0.35, -0.55)
			vetor_joy_alvo = vetor_joy
			_objetivo("Etapa 4 de 6 — Confira a mercadoria caixa por caixa.", "Perto da caixa, o botão vira caixa subindo (pegar).")
			if shot == "mapa":
				jogador.position = Vector3(0.4, 0, 0.6)
				guinada = 0.35
				_alternar_mapa()
		"tutorial":
			_mostrar_tutorial(false, false)
		"doca", "pegando", "nota", "terminal", "final":
			_iniciar_jogo(false)
			_matar_tween()
			animando = false
			caminhando = false
			entregador.position = Vector3(-4.3, 0, -2.35)
			ent_modo = "observando"
			caminhao.position.z = -4.6
			cancela.rotation_degrees.z = 78.0
			alavanca.rotation_degrees.z = -38.0
			for c in caixas:
				c["estado"] = "doca"
				var no: Node3D = c["no"]
				no.visible = true
				no.global_position = c["pos_fila"]
			pontos = 230
			_atualizar_pontos()
			jogador.position = Vector3(0.9, 0, 1.15)
			guinada = 0.12
			etapa = 3
			_objetivo("Etapa 4 de 6 — Confira a mercadoria caixa por caixa.", "Perto da caixa aparece PEGAR. Certa vai para a MESA; errada/avariada, para DIVERGÊNCIAS.")
			if shot == "pegando":
				jogador.position = Vector3(0, 0, -0.05)
				guinada = 0.0
				_pegar_caixa(0)
				var no0: Node3D = caixas[0]["no"]
				no0.global_position = Vector3(0, 1.02, -0.87)
			elif shot == "nota":
				etapa = 2
				_abrir_nota()
			elif shot == "terminal":
				etapa = 4
				lancados = {0: true}
				_abrir_terminal()
			elif shot == "final":
				etapa = 6
				var txt := hud.find_child("TextoFinal", true, false) as Label
				txt.text = "RECEBIMENTO CONCLUÍDO!\n------------------------\nPontuação: 1240 pontos\nCaixas conferidas: 5\nDivergências encontradas: 2\nErros: 1   •   Tempo: 214s\nBônus de tempo: +86\n\nTrabalho de conferente nota dez!"
				_mostrar_painel("final")
	_capturar(saida)



func _teste_logica() -> void:
	# Joga a missão inteira por código e confere cada etapa (teste na VM).
	var falhas: Array = []
	var confere := func(cond: bool, nome: String) -> void:
		print(("OK  " if cond else "FALHA  ") + nome)
		if not cond:
			falhas.append(nome)
	_iniciar_jogo(true)
	_matar_tween()
	_entregador_chegou()
	entregador.position = Vector3(-0.5, 0, -2.6)
	jogador.position = Vector3(-0.5, 0, -0.9)
	guinada = 0.0
	jogador.rotation.y = 0.0
	_atualizar_acao()
	confere.call(acao_atual.get("tipo", "") == "entregador", "botao INTERAGIR perto do entregador")
	_executar_acao_principal()
	confere.call(etapa == 2 and ui_aberta, "falou com entregador e abriu a nota")
	_ao_botao_ui("nota_conferida")
	confere.call(etapa == 7, "confirmou a nota -> autorizar")
	jogador.position = Vector3(1.45, 0, -1.4)
	_atualizar_acao()
	confere.call(acao_atual.get("tipo", "") == "autorizar", "botao INTERAGIR no poste")
	_executar_acao_principal()
	confere.call(etapa == 8, "autorizou o caminhao")
	_matar_tween()
	caminhao.position.z = -4.6
	for c in caixas:
		c["estado"] = "doca"
		(c["no"] as Node3D).visible = true
		(c["no"] as Node3D).global_position = c["pos_fila"]
	_descarga_pronta()
	confere.call(etapa == 3 and caixas.size() == 4, "descarga pronta: 4 caixas (apresentacao)")
	# Erro: divergente na mesa desconta e nao trava
	var idx_div := -1
	for i in range(caixas.size()):
		if caixas[i]["divergente"]:
			idx_div = i
			break
	_pegar_caixa(idx_div)
	(caixas[idx_div]["no"] as Node3D).global_position = Vector3(0, 1.0, -1.5)
	_soltar_caixa()
	confere.call(erros == 1 and caixas[idx_div]["estado"] == "doca", "divergente na mesa: -50 e volta")
	# Cancelar devolve sem desconto
	_pegar_caixa(idx_div)
	_cancelar_caixa()
	confere.call(erros == 1 and caixa_segurada.is_empty(), "CANCELAR devolve sem desconto")
	# Separa tudo certo
	for i in range(caixas.size()):
		_pegar_caixa(i)
		var destino := Vector3(-3.1, 0.8, -0.4) if caixas[i]["divergente"] else Vector3(0, 1.0, -1.5)
		(caixas[i]["no"] as Node3D).global_position = destino
		_soltar_caixa()
	confere.call(etapa == 4, "conferencia completa -> lancamento")
	_abrir_terminal()
	for i in range(3):
		_ao_botao_ui("lancar_" + str(i))
	confere.call(lancados.size() == 3, "lancou os 3 itens")
	_ao_botao_ui("confirmar_lancamento")
	confere.call(etapa == 5, "confirmou -> guardar no estoque")
	for i in range(caixas.size()):
		if caixas[i]["divergente"]:
			continue
		_pegar_caixa(i)
		(caixas[i]["no"] as Node3D).global_position = prateleiras[caixas[i]["nome"]]
		_soltar_caixa()
	confere.call(etapa == 6 and ui_aberta, "missao concluida com resumo")
	print("TESTE-LOGICA ", "OK" if falhas.is_empty() else "FALHOU " + str(falhas), " pontos=", pontos, " erros=", erros)
	get_tree().quit(0 if falhas.is_empty() else 1)


func _teste_colisao() -> void:
	# Colisão, analógico e personalização por código (regressão na VM).
	var falhas: Array = []
	var confere := func(cond: bool, nome: String) -> void:
		print(("OK  " if cond else "FALHA  ") + nome)
		if not cond:
			falhas.append(nome)
	_iniciar_jogo(false)
	_matar_tween()
	animando = false
	caminhando = false
	caminhao.position.z = -4.6
	entregador.position = Vector3(-4.3, 0, -2.35)
	for c in caixas:
		c["estado"] = "doca"
		(c["no"] as Node3D).visible = true
		(c["no"] as Node3D).global_position = c["pos_fila"]
	etapa = 3
	# Limites invisíveis
	var p := _resolver_colisoes(Vector3(99, 0, 99))
	confere.call(p.x <= 8.05 and p.z <= 7.05, "parede invisivel segura nos limites do galpao")
	p = _resolver_colisoes(Vector3(-99, 0, -99))
	confere.call(p.x >= -8.05 and p.z >= -3.55, "limite da rua/portaria")
	# Mesa sólida
	p = _resolver_colisoes(Vector3(0, 0, -1.5))
	confere.call(not Rect2(-1.25, -2.2, 2.5, 1.4).has_point(Vector2(p.x, p.z)), "nao atravessa a mesa")
	# Caminhão sólido
	p = _resolver_colisoes(Vector3(-2.9, 0, -3.2))
	confere.call(p.z > -2.75 or p.x > -1.6, "nao entra no caminhao")
	# Entregador sólido
	p = _resolver_colisoes(entregador.global_position)
	confere.call(_dist_xz(p, entregador.global_position) >= 0.55, "nao atravessa o entregador")
	# Caixa sólida
	var pos_caixa: Vector3 = caixas[0]["pos_fila"]
	p = _resolver_colisoes(pos_caixa)
	confere.call(_dist_xz(p, pos_caixa) >= 0.6, "nao passa por cima da caixa")
	# Entregador fora da frente das caixas
	confere.call(entregador.position.x < -3.5, "entregador da espaco na descarga")
	# Analógico: zona morta e intensidade
	_aplicar_layout_controles()
	_atualizar_joy(_centro_joy() + Vector2(6, 0))
	confere.call(vetor_joy_alvo == Vector2.ZERO, "analogico zona morta")
	_atualizar_joy(_centro_joy() + Vector2(95.0 * escala_controles, 0))
	confere.call(vetor_joy_alvo.length() > 0.9, "analogico intensidade maxima")
	_atualizar_joy(_centro_joy() + Vector2(48.0 * escala_controles, 0))
	confere.call(vetor_joy_alvo.length() > 0.05 and vetor_joy_alvo.length() < 0.6, "analogico proporcional")
	# Personalização: arrastar, salvar, restaurar padrão
	_abrir_personalizacao("opcoes")
	confere.call(editando_controles and painel_personalizacao.visible, "aba personalizar abre")
	var antes: Vector2 = layout_controles["acao"]
	_comecar_arrasto_controle(botao_acao.get_global_rect().get_center())
	confere.call(arrastando_controle == "acao", "arrasta botao de acao")
	_mover_controle(Vector2(700, 500), Vector2(1280, 720))
	confere.call(Vector2(layout_controles["acao"]) != antes, "posicao do botao muda")
	_ao_botao_ui("pers_padrao")
	confere.call(Vector2(layout_controles["acao"]) == Vector2(layout_padrao["acao"]), "restaura padrao")
	_fechar_personalizacao(true)
	confere.call(not editando_controles, "fecha personalizacao salvando")
	print("TESTE-COLISAO ", "OK" if falhas.is_empty() else "FALHOU " + str(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


func _teste_pausa() -> void:
	# Pausa de verdade, configurações salvas, mão dominante e pochete.
	var falhas: Array = []
	var confere := func(cond: bool, nome: String) -> void:
		print(("OK  " if cond else "FALHA  ") + nome)
		if not cond:
			falhas.append(nome)
	confere.call(_carregar_modelo("modelo-que-nao-existe", self, Vector3.ZERO, 1.0) == null, "slot GLB ausente retorna null (molde continua)")
	_iniciar_jogo(false)
	_matar_tween()
	animando = false
	caminhando = false
	etapa = 3
	for c in caixas:
		c["estado"] = "doca"
		(c["no"] as Node3D).visible = true
		(c["no"] as Node3D).global_position = c["pos_fila"]
	# Pochete: leitor bipa ao pegar (+2)
	_abrir_pochete()
	confere.call(painel_pochete.visible and ui_aberta, "pochete abre")
	_ao_botao_ui("item_leitor")
	confere.call(item_equipado == "leitor" and mao_item.get_child_count() > 0 and not painel_pochete.visible, "leitor equipado na mao")
	var pontos_antes := pontos
	_pegar_caixa(0)
	confere.call(bool(caixas[0].get("lida", false)) and pontos >= pontos_antes + 2, "leitor bipou +2 ao pegar")
	_cancelar_caixa()
	# Estilete abre caixa na mesa
	var idx_ok := -1
	var idx_av := -1
	for i in range(caixas.size()):
		if not caixas[i]["divergente"] and idx_ok < 0:
			idx_ok = i
		if "amassado" in str(caixas[i]["nome"]):
			idx_av = i
	caixas[idx_ok]["estado"] = "conferencia_ok"
	(caixas[idx_ok]["no"] as Node3D).global_position = Vector3(0, 1.21, -1.5)
	item_equipado = "estilete"
	_atualizar_mao_item()
	jogador.position = Vector3(0, 0, -0.1)
	guinada = 0.0
	jogador.rotation.y = 0.0
	_atualizar_acao()
	confere.call(acao_atual.get("tipo", "") == "abrir_caixa", "estilete oferece ABRIR CAIXA na mesa")
	_executar_acao_principal()
	confere.call(bool(caixas[idx_ok].get("aberta", false)), "caixa aberta com estilete")
	# Fita lacra avariada nas divergências
	if idx_av < 0:
		idx_av = 1
		caixas[idx_av]["nome"] = "Leite 1 L (amassado)"
		caixas[idx_av]["divergente"] = true
	caixas[idx_av]["estado"] = "divergencia_ok"
	(caixas[idx_av]["no"] as Node3D).global_position = Vector3(-3.1, 0.46, -0.4)
	item_equipado = "fita"
	_atualizar_mao_item()
	jogador.position = Vector3(-3.1, 0, 0.95)
	_atualizar_acao()
	confere.call(acao_atual.get("tipo", "") == "lacrar_caixa", "fita oferece LACRAR CAIXA")
	_executar_acao_principal()
	confere.call(bool(caixas[idx_av].get("lacrada", false)), "caixa avariada lacrada")
	# Caneta assina a nota (+10)
	item_equipado = "caneta"
	_atualizar_mao_item()
	etapa = 2
	_ao_botao_ui("nota_conferida")
	confere.call(bonus_nota_pochete and etapa == 7, "caneta assinou a nota com bonus")
	item_equipado = ""
	_atualizar_mao_item()
	# Pausa de verdade congela tempo e sons
	_ao_botao_ui("pausa")
	confere.call(pausado and get_tree().paused and (paineis["pausa"] as Control).visible, "botao PAUSA pausa de verdade")
	var tempo_antes := tempo_anim
	_process(0.5)
	confere.call(tempo_anim == tempo_antes, "tempo/personagens congelados na pausa")
	confere.call((jogadores_audio[0] as AudioStreamPlayer).stream_paused, "sons segurados na pausa")
	# Configurações a partir da pausa + slider salvando
	_ao_botao_ui("configuracoes_pausa")
	confere.call((paineis["opcoes"] as Control).visible and pausado, "configuracoes abre sem despausar")
	(sliders_audio["musica"] as HSlider).value = 0.33
	confere.call(absf(vol_musica - 0.33) < 0.011, "slider de musica aplica")
	vol_musica = 0.9
	_carregar_config()
	confere.call(absf(vol_musica - 0.33) < 0.011, "slider de musica salvou e recarregou")
	_ao_botao_ui("voltar_configuracoes")
	confere.call((paineis["pausa"] as Control).visible, "voltar das configuracoes retorna a pausa")
	# Como jogar / Sobre a partir da pausa voltam p/ pausa
	_ao_botao_ui("como_jogar_pausa")
	confere.call((paineis["tutorial"] as Control).visible and pausado, "como jogar abre pausado")
	_ao_botao_ui("tutorial_pular")
	confere.call((paineis["pausa"] as Control).visible, "tutorial volta p/ pausa")
	_ao_botao_ui("sobre_pausa")
	confere.call((paineis["sobre"] as Control).visible, "sobre abre da pausa")
	_ao_botao_ui("voltar_sobre")
	confere.call((paineis["pausa"] as Control).visible, "sobre volta p/ pausa")
	# Continuar despausa
	_ao_botao_ui("continuar")
	confere.call(not pausado and not get_tree().paused and not ui_aberta, "continuar despausa")
	# Mão dominante esquerda espelha sem quebrar o layout salvo
	var layout_antes: Vector2 = layout_controles["joy"]
	mao_dominante = "esquerda"
	_aplicar_layout_controles()
	var tela := get_viewport().get_visible_rect().size
	confere.call(base_joy.position.x > tela.x * 0.5 and botao_acao.position.x < tela.x * 0.5, "mao esquerda espelha joystick/botoes")
	confere.call(Vector2(layout_controles["joy"]) == layout_antes, "layout salvo intacto ao espelhar")
	_abrir_personalizacao("opcoes")
	_comecar_arrasto_controle(botao_acao.get_global_rect().get_center())
	confere.call(arrastando_controle == "acao", "personalizar arrasta espelhado")
	_mover_controle(Vector2(300, 500), tela)
	confere.call(absf(botao_acao.position.x - (300.0 - desloc_arrasto.x)) < 2.0, "arrasto espelhado cai onde o dedo soltou")
	_ao_botao_ui("pers_padrao")
	_fechar_personalizacao(true)
	mao_dominante = "ambas"
	_aplicar_layout_controles()
	confere.call(base_joy.position.x < tela.x * 0.5, "ambas volta ao layout atual")
	# Reiniciar e sair pro menu despausam
	_ao_botao_ui("pausa")
	_ao_botao_ui("reiniciar_missao")
	_matar_tween()
	confere.call(etapa == 1 and not pausado, "reiniciar missao despausa e recomeca")
	animando = false
	_ao_botao_ui("pausa")
	_ao_botao_ui("voltar_menu")
	confere.call(etapa == 0 and not pausado and (paineis["menu"] as Control).visible, "sair pro menu principal despausa")
	# Restaura padrões p/ não poluir a config da VM
	vol_musica = 0.7
	mao_dominante = "ambas"
	_salvar_config()
	print("TESTE-PAUSA ", "OK" if falhas.is_empty() else "FALHOU " + str(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


func _teste_ondas() -> void:
	# Partida em ondas + tutorial jogável guiado.
	var falhas: Array = []
	var confere := func(cond: bool, nome: String) -> void:
		print(("OK  " if cond else "FALHA  ") + nome)
		if not cond:
			falhas.append(nome)
	# Tutorial jogável: andar -> pochete/leitor -> entregador
	_ao_botao_ui("tutorial_sim")
	_matar_tween()
	confere.call(modo_tutorial and etapa == 9, "SIM comeca tutorial guiado (andar)")
	jogador.position = Vector3(0, 0, 0.5)
	_process(0.016)
	confere.call(etapa == 10, "andou ate a seta -> passo da pochete")
	_abrir_pochete()
	_ao_botao_ui("item_leitor")
	_matar_tween()
	confere.call(etapa == 1 and item_equipado == "leitor", "equipou leitor -> entregador a caminho")
	item_equipado = ""
	_atualizar_mao_item()
	# Partida em ondas: quantidades, cores sem repetir, transicao
	_iniciar_jogo(false)
	_matar_tween()
	confere.call(total_ondas == 5 and onda_atual == 1 and onda_qtd_ok == 5, "onda 1 com 5 caixas na nota")
	var cores_vistas: Array = [cores_entregador_usadas[0]]
	for onda_esperada in [2, 3, 4, 5]:
		_proxima_onda()
		_matar_tween()
		confere.call(onda_atual == onda_esperada and onda_qtd_ok == mini(5 * onda_esperada, 25), "onda %d com %d caixas" % [onda_esperada, onda_qtd_ok])
		confere.call(cores_entregador_usadas[onda_esperada - 1] not in cores_vistas, "entregador da onda %d com cor nova" % onda_esperada)
		cores_vistas.append(cores_entregador_usadas[onda_esperada - 1])
	confere.call(caixas.size() >= 25, "onda 5 descarrega 25+ caixas (%d)" % caixas.size())
	# Fim da ultima onda -> resultado
	etapa = 5
	for c in caixas:
		c["estado"] = "divergencia_ok" if c["divergente"] else "prateleira"
	_verificar_fim_jogo()
	confere.call(etapa == 6 and (paineis["final"] as Control).visible, "fim da onda 5 mostra resultado")
	# Fim de onda intermediaria agenda a proxima
	_iniciar_jogo(false)
	_matar_tween()
	etapa = 5
	for c in caixas:
		c["estado"] = "divergencia_ok" if c["divergente"] else "prateleira"
	_verificar_fim_jogo()
	confere.call(etapa == 8 and animando, "fim da onda 1 agenda a onda 2")
	_matar_tween()
	_proxima_onda()
	_matar_tween()
	confere.call(onda_atual == 2 and etapa == 1, "onda 2 comecou com novo entregador")
	_mostrar_menu()
	print("TESTE-ONDAS ", "OK" if falhas.is_empty() else "FALHOU " + str(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


func _capturar(saida: String) -> void:
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	var erro := imagem.save_png(saida)
	print("captura ", saida, " erro=", erro, " tamanho=", imagem.get_size())
	get_tree().quit()


func _toque_simulado(botao: Button) -> void:
	# Toque de verdade (InputEventScreenTouch) no centro do botão, como o dedo.
	# Converte p/ coordenadas de tela (em 1280x576 o viewport lógico é 1600x720)
	var centro := get_viewport().get_screen_transform() * botao.get_global_rect().get_center()
	for pressionado in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = centro
		ev.pressed = pressionado
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


func _teste_toque() -> void:
	# Regressão do bug "preso no menu": tocar JOGAR tem que sair do menu,
	# e tocar PULAR no tutorial tem que entrar na missão.
	await get_tree().process_frame
	await get_tree().process_frame
	var falhas: Array = []
	var confere := func(cond: bool, nome: String) -> void:
		print(("OK  " if cond else "FALHA  ") + nome)
		if not cond:
			falhas.append(nome)
	confere.call(etapa == 0 and (paineis["menu"] as Control).visible, "menu visivel ao abrir")
	var jogar := hud.find_child("Botao_comecar_normal", true, false) as Button
	confere.call(jogar != null and jogar.is_visible_in_tree(), "botao JOGAR visivel")
	await _toque_simulado(jogar)
	await get_tree().create_timer(0.35).timeout
	confere.call((paineis["pergunta_tutorial"] as Control).visible, "toque em JOGAR perguntou o tutorial")
	var nao := hud.find_child("Botao_tutorial_nao", true, false) as Button
	confere.call(nao != null and nao.is_visible_in_tree(), "botao NAO visivel")
	await _toque_simulado(nao)
	confere.call(etapa == 1 and not ui_aberta and total_ondas == 5, "NAO entrou direto na partida em ondas")
	print("TESTE-TOQUE ", "OK" if falhas.is_empty() else "FALHOU " + str(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


func _teste_hud() -> void:
	# HUD v3.2: botões só com ícone, minimapa, analógico/correr, layout.
	var falhas: Array = []
	var confere := func(cond: bool, nome: String) -> void:
		print(("OK  " if cond else "FALHA  ") + nome)
		if not cond:
			falhas.append(nome)
	_iniciar_jogo(false)
	_matar_tween()
	animando = false
	caminhando = false
	etapa = 3
	for c in caixas:
		c["estado"] = "doca"
		(c["no"] as Node3D).visible = true
		(c["no"] as Node3D).global_position = c["pos_fila"]
	# Nenhum botão do HUD tem legenda escrita; todos têm ícone
	for b in [botao_acao, botao_confirmar, botao_cancelar, botao_nota, botao_pochete, botao_menu_ref]:
		confere.call(b.text == "", "botao HUD sem texto: " + b.name)
		var icone := b.get_node_or_null("IconeOverlay") as TextureRect
		confere.call(icone != null and icone.texture != null, "botao HUD com icone: " + b.name)
		confere.call(b.size.x >= 76.0 and b.size.y >= 76.0, "alvo grande: " + b.name)
	# Ícone contextual: pegar perto da caixa, soltar segurando, check na zona
	var pos_caixa: Vector3 = caixas[0]["pos_fila"]
	jogador.position = pos_caixa + Vector3(0, 0, 1.3)
	guinada = 0.0
	jogador.rotation.y = 0.0
	_atualizar_acao()
	confere.call(acao_disponivel and str(acao_atual.get("tipo", "")) == "caixa", "acao pegar disponivel perto da caixa")
	_pegar_caixa(0)
	(caixas[0]["no"] as Node3D).global_position = Vector3(0, 1.0, -1.5)
	_atualizar_acao()
	confere.call(botao_confirmar.visible and confirmar_disponivel, "check azul aparece na zona da mesa")
	confere.call(botao_cancelar.visible, "devolver aparece segurando caixa")
	_cancelar_caixa()
	_atualizar_acao()
	jogador.position = Vector3(0, 0, 3.3)
	_atualizar_acao()
	confere.call(not acao_disponivel, "sem alvo: botao principal esmaecido/sem pulso")
	# Minimapa: existe, recebe jogador/objetivo, toque amplia e fecha
	confere.call(minimapa != null and minimapa.visible, "minimapa visivel no HUD")
	_atualizar_minimapa(true)
	confere.call(minimapa.jogador_pos.distance_to(jogador.global_position) < 0.01, "minimapa segue o jogador")
	confere.call(minimapa.objetivo_pos != Vector3.INF, "minimapa tem marcador de objetivo")
	_alternar_mapa()
	confere.call(mapa_aberto and painel_mapa.visible, "toque no minimapa amplia")
	_alternar_mapa()
	confere.call(not mapa_aberto and not painel_mapa.visible, "toque de novo fecha o mapa")
	# Analógico: limite, zona morta e correr no fim
	_aplicar_layout_controles()
	_atualizar_joy(_centro_joy() + Vector2(400, 0))
	confere.call(vetor_joy_alvo.length() <= 1.001 and vetor_joy_alvo.length() > 0.95, "manche com limite e intensidade total")
	vetor_joy = vetor_joy_alvo
	var pos_antes := jogador.global_position
	jogador.position = Vector3(0, 0, 3.3)
	pos_antes = jogador.global_position
	_mover_jogador(0.5)
	var dist_correndo := _dist_xz(jogador.global_position, pos_antes)
	vetor_joy = Vector2(0.45, 0)
	jogador.position = Vector3(0, 0, 3.3)
	_mover_jogador(0.5)
	var dist_andando := _dist_xz(jogador.global_position, Vector3(0, 0, 3.3))
	confere.call(dist_correndo > dist_andando * 1.8, "empurrar ate o fim corre (%.2f > %.2f)" % [dist_correndo, dist_andando])
	vetor_joy = Vector2.ZERO
	vetor_joy_alvo = Vector2.ZERO
	# Personalização inclui o minimapa (arrastar/salvar/restaurar)
	_abrir_personalizacao("opcoes")
	confere.call(minimapa.visible, "minimapa aparece na personalizacao")
	_comecar_arrasto_controle(minimapa.get_global_rect().get_center())
	confere.call(arrastando_controle == "minimapa", "minimapa arrastavel na personalizacao")
	_mover_controle(Vector2(500, 300), Vector2(1280, 720))
	confere.call(Vector2(layout_controles["minimapa"]) != Vector2(layout_padrao["minimapa"]), "posicao do minimapa muda")
	_ao_botao_ui("pers_padrao")
	confere.call(Vector2(layout_controles["minimapa"]) == Vector2(layout_padrao["minimapa"]), "restaura minimapa padrao")
	_fechar_personalizacao(true)
	# Espelhamento (mão esquerda) também vale p/ minimapa/pausa
	mao_dominante = "esquerda"
	_aplicar_layout_controles()
	var tela := get_viewport().get_visible_rect().size
	confere.call(minimapa.position.x > tela.x * 0.5, "mao esquerda espelha o minimapa")
	mao_dominante = "ambas"
	_aplicar_layout_controles()
	_salvar_config()
	print("TESTE-HUD ", "OK" if falhas.is_empty() else "FALHOU " + str(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)
