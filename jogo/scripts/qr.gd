extends RefCounted
## Gerador de QR Code mínimo (versão 3, correção L, modo byte) em GDScript
## puro, para o botão Projetar mostrar o endereço local sem depender de
## internet nem biblioteca externa. Capacidade: até 53 bytes (URL local cabe).

const TAM := 29
const DADOS_CODEWORDS := 55
const EC_CODEWORDS := 15


static func gerar_textura(texto: String, escala := 10) -> ImageTexture:
	var matriz := _gerar_matriz(texto)
	var img := Image.create(TAM * escala, TAM * escala, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in range(TAM):
		for x in range(TAM):
			if matriz[y][x]:
				for dy in range(escala):
					for dx in range(escala):
						img.set_pixel(x * escala + dx, y * escala + dy, Color.BLACK)
	return ImageTexture.create_from_image(img)


static func _gerar_matriz(texto: String) -> Array:
	var bytes := texto.to_utf8_buffer()
	var bits: Array = []
	_empurrar(bits, 0b0100, 4)          # modo byte
	_empurrar(bits, bytes.size(), 8)    # tamanho
	for b in bytes:
		_empurrar(bits, b, 8)
	var capacidade := DADOS_CODEWORDS * 8
	_empurrar(bits, 0, mini(4, capacidade - bits.size()))  # terminador
	while bits.size() % 8 != 0:
		bits.append(0)
	var pad := [0xEC, 0x11]
	var i := 0
	while bits.size() < capacidade:
		_empurrar(bits, pad[i % 2], 8)
		i += 1
	var dados: Array = []
	for j in range(DADOS_CODEWORDS):
		var v := 0
		for k in range(8):
			v = (v << 1) | int(bits[j * 8 + k])
		dados.append(v)
	var todos := dados + _reed_solomon(dados, EC_CODEWORDS)
	return _desenhar(todos)


static func _empurrar(bits: Array, valor: int, qtd: int) -> void:
	for i in range(qtd - 1, -1, -1):
		bits.append((valor >> i) & 1)


# Reed-Solomon sobre GF(256), polinômio primitivo 0x11D
static func _gf_mul(x: int, y: int) -> int:
	var z := 0
	for i in range(7, -1, -1):
		z = (z << 1) ^ ((z >> 7) * 0x11D)
		if ((y >> i) & 1) != 0:
			z ^= x
	return z & 0xFF


static func _reed_solomon(dados: Array, grau: int) -> Array:
	var divisor: Array = []
	divisor.resize(grau)
	divisor.fill(0)
	divisor[grau - 1] = 1
	var raiz := 1
	for i in range(grau):
		for j in range(divisor.size()):
			divisor[j] = _gf_mul(divisor[j], raiz)
			if j + 1 < divisor.size():
				divisor[j] ^= divisor[j + 1]
		raiz = _gf_mul(raiz, 0x02)
	var resto: Array = []
	resto.resize(grau)
	resto.fill(0)
	for b in dados:
		var fator: int = b ^ resto.pop_front()
		resto.append(0)
		for j in range(grau):
			resto[j] ^= _gf_mul(divisor[j], fator)
	return resto


static func _desenhar(codewords: Array) -> Array:
	var m: Array = []
	var funcao: Array = []
	for y in range(TAM):
		var linha: Array = []
		var linha_f: Array = []
		for x in range(TAM):
			linha.append(false)
			linha_f.append(false)
		m.append(linha)
		funcao.append(linha_f)
	# Temporização
	for i in range(TAM):
		_definir(m, funcao, 6, i, i % 2 == 0)
		_definir(m, funcao, i, 6, i % 2 == 0)
	# Localizadores (cantos)
	for centro in [Vector2i(3, 3), Vector2i(TAM - 4, 3), Vector2i(3, TAM - 4)]:
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var dist := maxi(absi(dx), absi(dy))
				var x: int = centro.x + dx
				var y: int = centro.y + dy
				if x >= 0 and x < TAM and y >= 0 and y < TAM:
					_definir(m, funcao, x, y, dist != 2 and dist != 4)
	# Alinhamento (22,22)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			_definir(m, funcao, 22 + dx, 22 + dy, maxi(absi(dx), absi(dy)) != 1)
	# Reserva dos bits de formato
	for i in range(6):
		_definir(m, funcao, 8, i, false)
	_definir(m, funcao, 8, 7, false)
	_definir(m, funcao, 8, 8, false)
	_definir(m, funcao, 7, 8, false)
	for i in range(9, 15):
		_definir(m, funcao, 14 - i, 8, false)
	for i in range(8):
		_definir(m, funcao, TAM - 1 - i, 8, false)
	for i in range(8, 15):
		_definir(m, funcao, 8, TAM - 15 + i, false)
	_definir(m, funcao, 8, TAM - 8, true)  # módulo escuro
	# Dados em zigue-zague, máscara 0: inverte se (x+y) par
	var bits: Array = []
	for cw in codewords:
		_empurrar(bits, cw, 8)
	for i in range(7):  # bits restantes da versão 3
		bits.append(0)
	var indice := 0
	var direita := TAM - 1
	while direita >= 1:
		if direita == 6:
			direita = 5
		for vertical in range(TAM):
			for j in range(2):
				var x := direita - j
				var para_cima := ((direita + 1) & 2) == 0
				var y := TAM - 1 - vertical if para_cima else vertical
				if not funcao[y][x]:
					var bit := false
					if indice < bits.size():
						bit = int(bits[indice]) == 1
						indice += 1
					if (x + y) % 2 == 0:
						bit = not bit
					m[y][x] = bit
		direita -= 2
	# Bits de formato: correção L (01) + máscara 000, BCH + máscara 0x5412
	var dados_formato := 0b01000
	var resto := dados_formato
	for i in range(10):
		resto = (resto << 1) ^ ((resto >> 9) * 0x537)
	var formato := ((dados_formato << 10) | resto) ^ 0x5412
	for i in range(6):
		m[i][8] = ((formato >> i) & 1) != 0
	m[7][8] = ((formato >> 6) & 1) != 0
	m[8][8] = ((formato >> 7) & 1) != 0
	m[8][7] = ((formato >> 8) & 1) != 0
	for i in range(9, 15):
		m[8][14 - i] = ((formato >> i) & 1) != 0
	for i in range(8):
		m[8][TAM - 1 - i] = ((formato >> i) & 1) != 0
	for i in range(8, 15):
		m[TAM - 15 + i][8] = ((formato >> i) & 1) != 0
	m[TAM - 8][8] = true
	return m


static func _definir(m: Array, funcao: Array, x: int, y: int, valor: bool) -> void:
	m[y][x] = valor
	funcao[y][x] = true
