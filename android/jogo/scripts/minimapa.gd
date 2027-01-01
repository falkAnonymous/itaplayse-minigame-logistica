extends Control
## Minimapa 2D leve do galpão (Android v3.2): desenho vetorial barato,
## sem câmera extra nem renderizar a cena de novo. O main.gd atualiza
## posição/direção/objetivo ~10x/s e pede queue_redraw().
## Toque alterna entre mini (canto) e ampliado (overlay) via sinal.

signal tocado

var jogador_pos := Vector3(0, 0, 3.3)
var guinada := 0.0  # yaw do jogador (0 = olhando p/ a doca, -Z = cima do mapa)
var objetivo_pos := Vector3.INF  # Vector3.INF = sem marcador
var tempo := 0.0  # p/ pulso do marcador (atualizado pelo main)
var ampliado := false

# Janela do mundo desenhada: galpão + portaria/rua em cima.
const MUNDO_MIN := Vector2(-8.9, -6.4)  # (x, z)
const MUNDO_MAX := Vector2(8.9, 7.9)

# Setores do galpão: [nome curto, nome longo, rect no mundo (x,z,w,d), cor]
const SETORES := [
	["RUA", "PORTARIA / RUA", Rect2(-8.9, -6.4, 17.8, 2.5), Color(0.16, 0.22, 0.28, 0.95)],
	["REC.", "RECEBIMENTO", Rect2(-4.8, -3.9, 3.8, 1.9), Color(0.13, 0.38, 0.62, 0.95)],
	["CONF.", "CONFERÊNCIA", Rect2(-1.7, -2.4, 3.6, 2.0), Color(0.10, 0.48, 0.42, 0.95)],
	["DIV.", "DIVERGÊNCIAS", Rect2(-4.1, -1.4, 1.9, 2.0), Color(0.62, 0.20, 0.16, 0.95)],
	["DESP", "DESPACHO", Rect2(-8.7, 0.7, 2.6, 4.6), Color(0.10, 0.32, 0.48, 0.95)],
	["ESCR.", "ESCRITÓRIO", Rect2(-7.6, 5.4, 3.3, 2.4), Color(0.16, 0.36, 0.52, 0.95)],
	["ARMAZ.", "ARMAZENAGEM", Rect2(3.9, -2.1, 4.8, 7.1), Color(0.55, 0.38, 0.10, 0.95)],
	["ARMAZ.", "ARMAZENAGEM", Rect2(-4.2, 6.3, 8.7, 1.5), Color(0.55, 0.38, 0.10, 0.95)],
	["SEP.", "SEPARAÇÃO", Rect2(4.6, 5.0, 4.1, 2.8), Color(0.16, 0.44, 0.22, 0.95)],
]

# Sólidos principais (mesmos retângulos da colisão, só p/ leitura do mapa)
const SOLIDOS := [
	Rect2(-1.25, -2.2, 2.5, 1.4), Rect2(-3.9, -1.2, 1.6, 1.6),
	Rect2(2.0, -2.35, 1.0, 0.9), Rect2(4.15, -1.7, 0.95, 4.6),
	Rect2(-8.5, -2.6, 1.05, 7.6), Rect2(7.45, -1.2, 1.05, 6.0),
	Rect2(-1.7, 6.4, 4.6, 1.1), Rect2(-7.1, 5.45, 3.3, 2.05),
	Rect2(4.85, 5.3, 2.3, 1.2), Rect2(-1.05, 5.3, 3.3, 0.9),
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and evento.pressed:
		tocado.emit()
		accept_event()
	elif evento is InputEventMouseButton and evento.pressed \
			and evento.button_index == MOUSE_BUTTON_LEFT and evento.device != -2:
		tocado.emit()
		accept_event()


func _para_mapa(p: Vector3) -> Vector2:
	var fx := (p.x - MUNDO_MIN.x) / (MUNDO_MAX.x - MUNDO_MIN.x)
	var fz := (p.z - MUNDO_MIN.y) / (MUNDO_MAX.y - MUNDO_MIN.y)
	return Vector2(fx * size.x, fz * size.y)


func _rect_mapa(r: Rect2) -> Rect2:
	var a := _para_mapa(Vector3(r.position.x, 0, r.position.y))
	var b := _para_mapa(Vector3(r.position.x + r.size.x, 0, r.position.y + r.size.y))
	return Rect2(a, b - a)


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	var fonte := get_theme_default_font()
	var raio := 18.0 if not ampliado else 26.0
	# Fundo + borda (cantos arredondados via stylebox desenhado à mão)
	draw_style_box(_caixa(Color(0.03, 0.09, 0.13, 0.88), Color(1, 1, 1, 0.65), raio),
		Rect2(Vector2.ZERO, size))
	var margem := 7.0
	var area := Rect2(Vector2(margem, margem), size - Vector2(margem, margem) * 2.0)
	# Chão do galpão
	draw_rect(_encaixar(Rect2(Vector2(-8.7, -3.9), Vector2(17.4, 11.7)), area),
		Color(0.13, 0.19, 0.23, 0.95))
	# Setores (preenchimento), sólidos por cima, nomes por último
	for setor in SETORES:
		var r := _encaixar(setor[2], area)
		draw_rect(r, setor[3])
		draw_rect(r, Color(1, 1, 1, 0.28), false, 1.5)
	# Sólidos (racks, mesa, escritório...) bem apagados
	for s in SOLIDOS:
		draw_rect(_encaixar(s, area), Color(0, 0, 0, 0.30))
	# Nomes dos setores (no ampliado encolhe a fonte p/ caber no setor)
	for setor in SETORES:
		var r := _encaixar(setor[2], area)
		var nome: String = setor[1] if ampliado else setor[0]
		var tam_fonte := 21 if ampliado else 12
		while tam_fonte > 11 and fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_fonte).x > r.size.x + 26.0:
			tam_fonte -= 2
		if r.size.y > tam_fonte + 4.0 and (ampliado or fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_fonte).x <= r.size.x + 4.0):
			var pos_nome := r.position + Vector2(5, tam_fonte + 2)
			draw_string(fonte, pos_nome + Vector2(1, 1), nome,
				HORIZONTAL_ALIGNMENT_LEFT, -1, tam_fonte, Color(0, 0, 0, 0.65))
			draw_string(fonte, pos_nome, nome,
				HORIZONTAL_ALIGNMENT_LEFT, -1, tam_fonte, Color(1, 1, 1, 0.95))
	# Doca: abertura no topo do galpão
	var doca := _encaixar(Rect2(-4.55, -4.05, 3.3, 0.35), area)
	draw_rect(doca, Color(0.95, 0.80, 0.25, 0.95))
	# Objetivo: losango amarelo pulsante com anel
	if objetivo_pos != Vector3.INF:
		var p := _ponto(objetivo_pos, area)
		var pulso := 0.5 + 0.5 * sin(tempo * 5.0)
		var r_obj := (11.0 if ampliado else 8.0) + pulso * 3.0
		draw_arc(p, r_obj + 7.0 + pulso * 5.0, 0, TAU, 28, Color(1, 0.85, 0.2, 0.75), 3.0)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -r_obj), p + Vector2(r_obj * 0.72, 0),
			p + Vector2(0, r_obj), p + Vector2(-r_obj * 0.72, 0)]),
			Color(1, 0.82, 0.15, 1))
		draw_circle(p, 3.2, Color(0.1, 0.14, 0.18, 1))
	# Jogador: cone de visão + seta branca com contorno
	var pj := _ponto(jogador_pos, area)
	var frente := Vector2(-sin(guinada), -cos(guinada))  # -Z do mundo = cima
	var lado := Vector2(-frente.y, frente.x)
	var alcance := 46.0 if ampliado else 34.0
	draw_colored_polygon(PackedVector2Array([
		pj, pj + (frente * alcance + lado * alcance * 0.55),
		pj + (frente * alcance - lado * alcance * 0.55)]),
		Color(1, 1, 1, 0.16))
	var t := 15.0 if ampliado else 11.0
	var seta := PackedVector2Array([
		pj + frente * t, pj - frente * t * 0.75 + lado * t * 0.62,
		pj - frente * t * 0.35, pj - frente * t * 0.75 - lado * t * 0.62])
	draw_colored_polygon(seta, Color(1, 1, 1, 1))
	for i in range(seta.size()):
		draw_line(seta[i], seta[(i + 1) % seta.size()], Color(0.05, 0.1, 0.14, 1), 2.5)
	# Ícone de ampliar/reduzir no canto (só desenho: setinhas diagonais)
	var c := Vector2(size.x - 20, 20)
	var cor := Color(1, 1, 1, 0.9)
	if ampliado:
		draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), cor, 4.0)
		draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), cor, 4.0)
	else:
		draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), cor, 4.0)
		draw_line(c + Vector2(1, -8), c + Vector2(8, -8), cor, 4.0)
		draw_line(c + Vector2(8, -1), c + Vector2(8, -8), cor, 4.0)
		draw_line(c + Vector2(-8, 1), c + Vector2(-8, 8), cor, 4.0)
		draw_line(c + Vector2(-1, 8), c + Vector2(-8, 8), cor, 4.0)


func _ponto(p: Vector3, area: Rect2) -> Vector2:
	var fx := clampf((p.x - MUNDO_MIN.x) / (MUNDO_MAX.x - MUNDO_MIN.x), 0.0, 1.0)
	var fz := clampf((p.z - MUNDO_MIN.y) / (MUNDO_MAX.y - MUNDO_MIN.y), 0.0, 1.0)
	return area.position + Vector2(fx * area.size.x, fz * area.size.y)


func _encaixar(r: Rect2, area: Rect2) -> Rect2:
	var a := _ponto(Vector3(r.position.x, 0, r.position.y), area)
	var b := _ponto(Vector3(r.position.x + r.size.x, 0, r.position.y + r.size.y), area)
	return Rect2(a, b - a)


func _caixa(fundo: Color, borda: Color, raio: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(3)
	s.set_corner_radius_all(int(raio))
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	return s
