extends Node3D
## Itaplayse Minigame Logística — jogo VR em português para Meta Quest 3.
## Fluxo: falar com o entregador -> conferir nota fiscal -> conferir mercadoria
## (separar divergências) -> lançamento no sistema -> guardar/reabastecer.
## Locomoção: analógico esquerdo + teleporte (botão A) + giro no analógico direito.
## Sentado/em pé: Configurações > Altura. Pochete: botão B ou Y.

# Fase 1 visual: paleta lavada/dessaturada (técnica de referência, arte
# original). Sinalização continua legível; painel/texto de UI intactos.
const COR_CHAO := Color("#3d434a")
const COR_PAREDE := Color("#3f525e")
const COR_AMARELO := Color("#d3ae4a")
const COR_AZUL := Color("#3d6b9e")
const COR_BAU := Color("#c9ced2")
const COR_PAPELAO := Color("#b08d64")
const COR_TEAL := Color("#3d8a7f")
const COR_LARANJA := Color("#c2763d")
const COR_VERMELHO := Color("#b84a3e")
const COR_VERDE := Color("#4d9a6b")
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
var grafico_nivel := 0  # 0 leve (padrão: gravação do Quest fluida), 1 médio, 2 alto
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
var menu_objetos: Array = []  # objetos interativos do menu (somem na missão)
var botao_nota: Node3D
var destaque: Node3D          # anel+seta pulsantes sobre o alvo da etapa (v2.4)
var dialogo_tempo := 0.0      # diálogo do entregador some sozinho (v2.4)
var aviso_opcoes := ""        # avisos (ex.: passthrough) só dentro de Opções
var prancheta_entregador: Node3D
var prancheta_mesa: Node3D
var porta_bau_esq: Node3D
var porta_bau_dir: Node3D
var empilhadeira: Node3D
var funcionario_galpao: Node3D
var caminhao_saiu := false
# v2.6: galpão maior + iluminação + modelos GLB opcionais + pochete
var luz_sol: DirectionalLight3D
var luzes_omni: Array = []  # OmniLight3D quentes (doca/conferência/estoque)
var retangulos_solidos: Array = []  # Rect2 XZ dos racks/setores novos
var mao_glb := {}  # mão -> nó externo do visual GLB (se houver arquivo)
var pontos_mira := {}  # mão -> bolinha onde o laser encosta
var botao_realcado: Node3D = null
var nome_realcado: Node3D = null
var mao_anim := {}  # mão -> AnimationPlayer da luva articulada
# Claude (01/01/2027): no teste real o David achou a mão pequena demais.
# 1.0 = 19 cm do punho à ponta do dedo; 1.1 dá cerca de 21 cm, tamanho de
# mão com luva de trabalho. Para ajustar o tamanho, mude só este número.
const ESCALA_LUVA := 1.1
# Claude (02/01/2027): os itens têm tamanho real, mas perto do rosto pareciam
# gigantes e cobriam a visão (apontado pelo Muse). Menores e mais baixos.
const ESCALA_ITEM := 0.65
# Claude (02/01/2027): versão de teste. Liga a caixa-preta (registro de tudo o
# que acontece, ideia do David) e a linha de medição no quadro da parede.
# Trocar para false na versão da aula.
const MODO_TESTE := true
const NOMES_BOTAO := {"trigger_click": "gatilho", "grip_click": "lateral", "ax_button": "A/X",
	"by_button": "B/Y", "menu_button": "menu", "primary_click": "analógico apertado"}
const NOMES_ETAPA := {0: "menu", 1: "falar com o entregador", 2: "conferir nota", 3: "conferir caixas",
	4: "lançar no sistema", 5: "guardar", 6: "fim", 7: "autorizar caminhão", 8: "caminhão entrando",
	10: "pergunta do tutorial", 11: "tutorial"}
var caixa_preta: Node = null
var etapa_registrada := -1
var rastreio_maos := {}
var rotulo_registro: Label3D
var rotulo_diagnostico: Label3D
var diagnostico_tempo := 0.0
var diagnostico_registro := 0
# Alinhamento do mundo com a cabeça: -1 = nada pendente, senão segundos.
var alinhar_em := -1.0
var rastreio_visto := false
# Toque com o dedo: o que cada mão está encostando agora.
var toque_atual := {}
var toque_espera := 0.0
var toque_pronto := {}  # segundos com a mão visível e longe de botão
# Dica passageira: some sozinha e a dica da etapa volta.
var dica_principal := ""
var aviso_tempo := 0.0
var tela_terminal: Node3D
var pochete: Node3D
var pochete_tampa: Node3D
var pochete_aberta := false
var pochete_cooldown := 0.0
var itens_pochete := {}  # id -> {no, area, slot, rotulo}
var item_equipado := ""
var item_equipado_no: Node3D
var mao_equipando: XRController3D = null
# v2.7: pausa + configurações salvas + conforto
var pausado := false
var painel_pausa: Node3D
var rotulo_pausa_objetivo: Label3D  # o que fazer agora, consultado na pausa
var painel_config: Node3D
var config_sliders := {}
var config_botoes := {}
var config_origem := "pausa"  # "pausa" ou "opcoes"
var paineis_antes_pausa: Array = []
var gatilho_anterior := {}
var menu_anterior := false
var ultimo_ponto_mira := Vector3.ZERO
var vol_geral := 0.85
var vol_musica := 0.7
var vol_efeitos := 0.9
var vol_vozes := 0.9
var mao_dominante := 0  # 0 direita, 1 esquerda, 2 ambas
var teleporte_ligado := true
var analogico_ligado := true
var vinheta_ligada := true
var vinheta: MeshInstance3D
var vinheta_material: ShaderMaterial
var vinheta_intensidade := 0.0
var vinheta_pulso := 0.0
var player_musica: AudioStreamPlayer
var player_ui: AudioStreamPlayer
var bonus_assinatura := false
# v2.8: menu panorâmico (drone na frente da empresa), tutorial guiado e
# partida procedural em ondas (5/10/15/20/25 caixas, ~25 min).
var fachada_menu: Node3D
var caminhoes_menu: Array = []   # {no, duracao, chaves:[[t,pos,rot_y],...]}
var pessoas_menu: Array = []     # {no, perna_esq, perna_dir, fase, velocidade, z}
var empilhadeira_menu: Node3D
var caminhao_ambiente: Node3D    # GLB ambiente fora da doca (some no menu)
var ambiente_env: Environment
# Fase 1 visual: poeira da doca + sombras de contato da fila de caixas
var poeira_doca: GPUParticles3D
var sombras_fila: Array = []
var _mats_sombra: Dictionary = {}
var _mat_halo: StandardMaterial3D
var _mat_ao: StandardMaterial3D
var quadro_etapas: Node3D
var rotulo_timer: Label3D
var origem_base_y := 0.0         # y base da origem (drone no menu, chão na missão)
var fade_quad: MeshInstance3D
var fade_material: ShaderMaterial
var transicao_fade := false
var painel_pergunta: Node3D      # painel sci-fi SIM/NÃO do tutorial
var rotulo_pergunta_extra: Label3D
var tutorial_feito := false      # salvo nas configs; pergunta aparece sempre
var tutorial_guiado := false
var tutorial_passo := 0          # 0 andar/teleporte, 1 pochete, 2 entregador/nota
var botao_pular_tutorial: Node3D
var semente_partida := 0
var plano_ondas: Array = []      # gerado por _gerar_plano_partida (puro/testável)
var onda_atual := 0
var partida_ativa := false
var tempo_partida := 0.0
var ultimo_segundo_timer := -1
var caixas_conferidas_total := 0
var divergencias_total := 0
var produtos_onda := {}          # nome -> qtd de caixas certas entregues na onda
var lancamentos_necessarios := 0
var ent_partes := {}             # parte do entregador -> [MeshInstance3D]
var rotulo_entregador_nome: Label3D
var rotulo_entregador_empresa: Label3D
var tweens_fluxo: Array = []     # tweens da missão (mortos ao voltar ao menu)
const ITENS_POCHETE := [
	{"id": "estilete", "nome": "Estilete", "altura": 0.17},
	{"id": "caneta", "nome": "Caneta", "altura": 0.16},
	{"id": "prancheta", "nome": "Prancheta", "altura": 0.24},
	{"id": "nota-fiscal", "nome": "Nota fiscal", "altura": 0.22},
	{"id": "leitor-codigo-barras", "nome": "Leitor", "altura": 0.19},
	{"id": "fita-adesiva", "nome": "Fita adesiva", "altura": 0.15},
]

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

# Entregadores das ondas: roupa/cor de uniforme diferente a cada onda,
# sem repetir na mesma partida (sorteio sem reposição no gerador).
const ENTREGADORES_POOL := [
	{"nome": "Seu Jorge", "empresa": "TransRápida", "uniforme": Color("#e07b2a"), "bone": Color("#2470c8"), "pele": Color("#8d5a3b"), "calca": Color("#263238"), "jeito": 0},
	{"nome": "Dona Cida", "empresa": "LogVale", "uniforme": Color("#2470c8"), "bone": Color("#f2c230"), "pele": Color("#c68863"), "calca": Color("#37474f"), "jeito": 1},
	{"nome": "Rafael", "empresa": "EntregaJá", "uniforme": Color("#2fbf71"), "bone": Color("#10222e"), "pele": Color("#6b4226"), "calca": Color("#263238"), "jeito": 2},
	{"nome": "Tonho", "empresa": "RotaCerta", "uniforme": Color("#d93a2b"), "bone": Color("#e8edf2"), "pele": Color("#a9744f"), "calca": Color("#4a3728"), "jeito": 3},
	{"nome": "Juliana", "empresa": "ViaExpressa", "uniforme": Color("#7b1fa2"), "bone": Color("#f2c230"), "pele": Color("#e0ac82"), "calca": Color("#263238"), "jeito": 4},
	{"nome": "Seu Osmar", "empresa": "CargaBoa", "uniforme": Color("#f2c230"), "bone": Color("#d93a2b"), "pele": Color("#8d5a3b"), "calca": Color("#37474f"), "jeito": 5},
	{"nome": "Bia", "empresa": "PontoLog", "uniforme": Color("#1f9e8f"), "bone": Color("#e8edf2"), "pele": Color("#5b3a29"), "calca": Color("#263238"), "jeito": 6},
	{"nome": "Carlos", "empresa": "SulTransporte", "uniforme": Color("#e91e63"), "bone": Color("#2470c8"), "pele": Color("#c68863"), "calca": Color("#37474f"), "jeito": 7},
]
# Banco de falas em português, um jeito de falar por entregador.
# Placeholders: {nome} {empresa} {qtd}. 2 variantes por momento.
const FALAS := [
	{"chegada": ["Bom dia! Sou o {nome}, da {empresa}.\nChegaram {qtd} caixas pra vocês.", "Olá! {nome}, da {empresa}, com a entrega\nde {qtd} caixas. Pode conferir."],
	 "nota": ["Aqui está a nota fiscal.\nConfere item por item, por favor.", "Nota na mão: confere aí que eu\naguardo a autorização."],
	 "divergencia": ["Qualquer divergência, separa ali\nno palete vermelho, combinado?", "Se algo não bater com a nota,\nme avisa que registro na hora."],
	 "fim": ["Verificação feita, tudo registrado.\nObrigado e até a próxima!", "Entrega encerrada. Bom trabalho\naí no estoque, pessoal!"]},
	{"chegada": ["Oi, meu filho! Dona Cida, da {empresa}.\nTrouxe {qtd} caixinhas pra você.", "Bom dia, querido! Sou a {nome},\nda {empresa}, com {qtd} caixas."],
	 "nota": ["Olha a notinha aqui, confere\ncom calma, sem pressa nenhuma.", "A nota tá aqui na prancheta,\nvê se tá tudo certinho."],
	 "divergencia": ["Se tiver caixinha errada, põe ali\nno palete vermelho, tá bom?", "Achou problema? Separa ali que\na gente resolve juntinho."],
	 "fim": ["Prontinho, meu filho! Deus abençoe\nseu turno. Até logo!", "Tudo conferido, graças a Deus.\nCuida bem desse estoque!"]},
	{"chegada": ["E aí! Rafael, da {empresa}.\nSão {qtd} caixas, bora conferir?", "Fala aí! Cheguei com {qtd} caixas\nda {empresa}. Partiu conferência!"],
	 "nota": ["Nota fiscal aqui, ó. Dá aquela\nconferida rápida pra liberar.", "Confere a nota aí que o caminhão\njá tá posicionado pra entrar."],
	 "divergencia": ["Caixa estranha? Joga no palete\nvermelho que eu registro.", "Deu ruim em alguma? Separa ali\nque a gente desenrola."],
	 "fim": ["Fechou! Entrega feita, valeu demais.\nAté a próxima, parceiro!", "Show de bola, tudo certo por aqui.\nFui!"]},
	{"chegada": ["Ô de casa! Tonho, da {empresa}.\nVim trazer {qtd} caixas procês.", "Bom dia, sô! Sou o {nome},\nda {empresa}, com {qtd} caixas."],
	 "nota": ["A notinha tá aqui, confere aí\nque eu espero sem pressa.", "Olha a nota fiscal, vê se\nbate com a mercadoria."],
	 "divergencia": ["Caixa errada ou amassada, põe\nno palete vermelho, ouviu?", "Se não bater, separa ali que\nnois acerta depois."],
	 "fim": ["Pronto, serviço feito!\nAté mais, e bom turno procês.", "Encerramos por aqui, sô.\nObrigado pela atenção!"]},
	{"chegada": ["Olá, bom dia! Juliana, da {empresa}.\nEntrega de {qtd} caixas, por favor.", "Bom dia! Sou a {nome}, da {empresa}.\nTrouxe {qtd} caixas para conferência."],
	 "nota": ["Segue a nota fiscal. Poderia\nconferir e autorizar a entrada?", "A nota está aqui; qualquer dúvida\nnos itens, é só me chamar."],
	 "divergencia": ["Itens divergentes vão para o\npalete vermelho, por gentileza.", "Se houver avaria ou troca,\nsepare que eu formalizo."],
	 "fim": ["Conferência concluída e registrada.\nMuito obrigada, até logo!", "Entrega finalizada com sucesso.\nBom trabalho a todos!"]},
	{"chegada": ["Uai, bom dia! Seu Osmar, da {empresa}.\nSão {qtd} caixas, confere aí.", "Ô, sô! Cheguei com {qtd} caixas\nda {empresa}, bão demais."],
	 "nota": ["A nota tá na prancheta, dá uma\nolhada boa antes de autorizar.", "Confere a notinha aí, uai,\nque eu aguardo aqui."],
	 "divergencia": ["Caixa torta ou errada, larga ali\nno palete vermelho, tá bão?", "Achou trem errado? Separa ali\nque a gente ajeita."],
	 "fim": ["Bão demais, tudo certo!\nAté a próxima entrega, sô.", "Pronto, uai! Serviço encerrado.\nBom turno procê!"]},
	{"chegada": ["Oi! Bia, da {empresa}!\n{qtd} caixas novinhas pra vocês!", "Olá! Sou a {nome}, da {empresa}.\nBora conferir essas {qtd} caixas?"],
	 "nota": ["Nota fiscal na mão! Confere aí\ne já libera o caminhão, vai!", "Olha a nota, confere rapidinho\nque o dia tá cheio de entrega!"],
	 "divergencia": ["Caixa com problema? Palete\nvermelho nela, sem dó!", "Divergiu? Separa ali que eu\ntiro foto e registro tudo."],
	 "fim": ["Arrasou na conferência!\nAté a próxima, tchau!", "Entrega feita, estoque feliz!\nValeu, pessoal!"]},
	{"chegada": ["Bom dia, tchê! Carlos, da {empresa}.\nTrouxe {qtd} caixas pra ti.", "E aí, vivente! {nome}, da {empresa},\ncom {qtd} caixas pra conferir."],
	 "nota": ["A nota tá aqui, confere com\ncalma que eu espero, tchê.", "Dá uma olhada na nota fiscal\nantes de autorizar o caminhão."],
	 "divergencia": ["Caixa errada vai pro palete\nvermelho, sem mistério.", "Se algo não fechar, separa ali\nque a gente resolve na hora."],
	 "fim": ["Bah, tudo certo por aqui!\nAté a próxima, vivente.", "Entrega encerrada, tchê.\nBom trabalho aí no estoque!"]},
]
const EVENTOS_ONDA := ["divergencia", "avaria", "falta", "troca"]

const PRODUTOS_OK := [
	{"nome": "Arroz 5 kg", "cor": Color("#f5f0e1")},
	{"nome": "Feijão 1 kg", "cor": Color("#8a5a3b")},
	{"nome": "Leite 1 L", "cor": Color("#7ec8f7")},
	{"nome": "Café 500 g", "cor": Color("#5b3a29")},
	{"nome": "Açúcar 1 kg", "cor": Color("#ffd9ec")},
]
const PRODUTOS_DIVERGENTES := [
	{"nome": "Sabão em pó", "cor": Color("#b388ff"), "motivo": "não consta na nota fiscal"},
	{"nome": "Detergente 500 ml", "cor": Color("#69f0ae"), "motivo": "não consta na nota fiscal"},
	{"nome": "Shampoo 350 ml", "cor": Color("#ff8a80"), "motivo": "não consta na nota fiscal"},
	{"nome": "Ração p/ cachorro", "cor": Color("#ffcc80"), "motivo": "não consta na nota fiscal"},
	{"nome": "Papel higiênico", "cor": Color("#e1f5fe"), "motivo": "não consta na nota fiscal"},
	{"nome": "Óleo de soja 900 ml", "cor": Color("#fff59d"), "motivo": "não consta na nota fiscal"},
]
# Itens que podem vir no lugar do pedido (evento "troca")
const PRODUTOS_TROCA := [
	{"nome": "Achocolatado 400 g", "cor": Color("#8d6e63")},
	{"nome": "Biscoito recheado", "cor": Color("#f48fb1")},
	{"nome": "Macarrão 500 g", "cor": Color("#ffe082")},
	{"nome": "Molho de tomate", "cor": Color("#ef5350")},
]

# Zonas de entrega (centro e meia-extensão no plano XZ)
const ZONA_CONFERENCIA := {"centro": Vector3(0.0, 0.0, -1.5), "raio": 1.05}
const ZONA_DIVERGENCIA := {"centro": Vector3(-3.1, 0.0, -0.4), "raio": 0.85}
var prateleiras := {}  # nome do produto -> posição do vão


func _ready() -> void:
	if MODO_TESTE:
		# Se a caixa-preta tiver defeito, o jogo abre sem ela.
		var roteiro := load("res://scripts/caixa_preta.gd") as GDScript
		if roteiro and roteiro.can_instantiate():
			caixa_preta = roteiro.new()
			add_child(caixa_preta)
	_carregar_config()
	_iniciar_xr()
	_montar_jogador()
	_montar_cenario()
	_montar_fachada_menu()
	_montar_personagem()
	_montar_paineis()
	_montar_pochete()
	_montar_pausa_config()
	_montar_audio()
	_aplicar_graficos()
	_agrupar_cenario(self)
	_agrupar_cenario(fachada_menu)
	# Controlador da pausa roda mesmo com a árvore pausada
	var controlador = ControladorPausa.new()
	controlador.principal = self
	controlador.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(controlador)
	_mostrar_abertura()
	_registrar("PRONTO", "cena montada | gráfico nível %d | mão dominante %d | sentado %s" % [grafico_nivel, mao_dominante, str(sentado)])


func _registrar(tipo: String, texto: String) -> void:
	if caixa_preta:
		caixa_preta.registrar(tipo, texto)


func _nome_mao(mao: XRController3D) -> String:
	return "esquerda" if mao == mao_esq else "direita"


func _registrar_botao(acao: String, mao: XRController3D, apertou: bool) -> void:
	if caixa_preta == null or not NOMES_BOTAO.has(acao):
		return
	if not apertou:
		if acao in ["trigger_click", "grip_click"]:
			_registrar("SOLTOU", "%s da mão %s" % [NOMES_BOTAO[acao], _nome_mao(mao)])
		return
	# O alvo é o que interessa: mostra se o laser estava no botão certo.
	var alvo := "nada"
	var batida := _mirar_resultado(mao)
	if batida.has("collider"):
		var area: Area3D = batida["collider"]
		alvo = "%s:%s a %.2f m" % [str(area.get_meta("tipo", "?")), str(area.get_meta("id", "?")),
			mao.global_position.distance_to(batida["position"])]
	_registrar("BOTAO", "%s da mão %s | laser em %s | etapa %s%s" % [NOMES_BOTAO[acao], _nome_mao(mao), alvo,
		str(NOMES_ETAPA.get(etapa, etapa)), " | na pausa" if pausado else ""])
	if acao == "primary_click":
		_registrar("MARCA", "O JOGADOR MARCOU UM PROBLEMA AQUI")
		mao.trigger_haptic_pulse("haptic", 0.0, 0.8, 0.25, 0.0)


func _iniciar_xr() -> void:
	var interface_xr := XRServer.find_interface("OpenXR")
	if interface_xr and interface_xr.initialize():
		get_viewport().use_xr = true
		# Botão Meta segurado (recentralizar do aparelho) também realinha.
		if interface_xr.has_signal("pose_recentered"):
			interface_xr.connect("pose_recentered", func() -> void: alinhar_em = 0.3)
		for nome_sinal in ["session_begun", "session_visible", "session_focussed", "session_stopping", "pose_recentered"]:
			if interface_xr.has_signal(nome_sinal):
				interface_xr.connect(nome_sinal, _registrar.bind("QUEST", nome_sinal))
		# Ao voltar para o jogo estando no menu, o menu fica na frente.
		if interface_xr.has_signal("session_focussed"):
			interface_xr.connect("session_focussed", func() -> void:
				if etapa == 0 and rastreio_visto:
					alinhar_em = 0.3)
		print("OpenXR iniciado.")
	else:
		print("OpenXR não disponível; modo de teste sem headset.")
		_registrar("AVISO", "OpenXR não iniciou")


# ---------------------------------------------------------------- construção
func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.9
	if cor.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _material_textura(caminho: String, repeticao := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(caminho):
		m.albedo_texture = load(caminho)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_color = Color(0.96, 0.97, 0.98)  # tint frio leve (Fase 1)
	m.uv1_scale = repeticao
	m.roughness = 0.94
	return m


func _caixa_mesh(pai: Node, pos: Vector3, tam: Vector3, cor: Color, nome := "CaixaMesh", textura := "", repeticao := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tam
	mesh.material = _material_textura(textura, repeticao) if textura != "" else _material(cor)
	mi.mesh = mesh
	mi.position = pos
	if cor.a > 0.999:
		mi.set_meta("lote", textura + str(repeticao) if textura != "" else cor.to_html())
	pai.add_child(mi)
	return mi


func _agrupar_cenario(pai: Node) -> void:
	# Claude (01/01/2027): junta os blocos parados de mesma cor ou textura
	# numa malha só. Eram centenas de desenhos por quadro, e o Quest não
	# dava conta. Só mexe em filhos diretos de `pai`, que não se movem.
	var lotes := {}
	for filho in pai.get_children():
		if filho is MeshInstance3D and filho.has_meta("lote") and (filho as MeshInstance3D).visible:
			var chave: String = filho.get_meta("lote")
			if not lotes.has(chave):
				lotes[chave] = []
			lotes[chave].append(filho)
	for chave in lotes:
		var pecas: Array = lotes[chave]
		if pecas.size() < 2:
			continue
		var juntas := SurfaceTool.new()
		for peca in pecas:
			juntas.append_from((peca as MeshInstance3D).mesh, 0, (peca as MeshInstance3D).transform)
		var unica := MeshInstance3D.new()
		unica.mesh = juntas.commit()
		unica.material_override = ((pecas[0] as MeshInstance3D).mesh as BoxMesh).material
		unica.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(unica)
		for peca in pecas:
			(peca as Node).queue_free()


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


func _capsula(pai: Node, pos: Vector3, raio: float, altura: float, cor: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = raio
	mesh.height = altura
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = _material(cor)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	pai.add_child(mi)
	return mi


func _rotulo(pai: Node, texto: String, pos: Vector3, tamanho := 64, cor := COR_TEXTO, billboard := false) -> Label3D:
	# Claude (01/01/2027): texto é fixo por padrão. Antes ele girava junto
	# com a cabeça do jogador, e o David relatou isso como poluição visual.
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
	l.double_sided = false  # por trás, o texto aparecia espelhado
	pai.add_child(l)
	return l


func _area_interativa(pai: Node, pos: Vector3, tam: Vector3, tipo: String, id: String, segue_visibilidade := true) -> Area3D:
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
	# Claude (01/01/2027): no Godot, esconder um nó NÃO desliga a colisão.
	# Os botões dos painéis escondidos continuavam recebendo o laser na
	# frente do jogador e bloqueavam (ou recebiam) o clique da missão.
	# Agora a área só é clicável enquanto aparece na cena. A pochete usa
	# segue_visibilidade = false porque liga/desliga as áreas dela sozinha.
	if segue_visibilidade:
		area.visibility_changed.connect(_sincronizar_area.bind(area))
		_sincronizar_area(area)
	return area


func _sincronizar_area(area: Area3D) -> void:
	# Usa a camada, e não "disabled" na forma: a camada vale na hora mesmo
	# com a física parada, então os botões do menu de pausa respondem.
	area.collision_layer = 2 if area.is_visible_in_tree() else 0


func _botao(pai: Node, texto: String, pos: Vector3, id: String, cor := COR_TEAL, largura := 1.15, altura := 0.24, cor_texto := Color.WHITE) -> Node3D:
	var no := Node3D.new()
	no.position = pos
	pai.add_child(no)
	cor.a = 1.0  # opaco: ver _painel
	_caixa_mesh(no, Vector3.ZERO, Vector3(largura, altura, 0.06), cor)
	# Letra encolhe para o texto caber no botão (antes vazava para fora).
	var tam_letra := clampi(int(largura * 0.9 / (float(maxi(texto.length(), 1)) * 0.00132)), 22, 54)
	var rotulo_botao := _rotulo(no, texto, Vector3(0, 0, 0.05), tam_letra, cor_texto, false)
	if cor_texto == Color.BLACK:
		rotulo_botao.outline_size = 0
	var area := _area_interativa(no, Vector3.ZERO, Vector3(largura + 0.12, altura + 0.18, 0.4), "botao", id)
	area.set_meta("realce", no)
	return no


func _material_emissivo(cor: Color, energia := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	m.roughness = 0.5
	return m


func _sombra_contato(pai: Node, largura: float, profundidade: float, opacidade := 0.45, desloc := Vector3.ZERO) -> MeshInstance3D:
	# Sombra de contato falsa (Fase 1): quad horizontal com blob suave,
	# sem colisão e sem projetar sombra. Adicionar DEPOIS do molde/GLB
	# para _modelo_sobre_molde não escondê-la junto com o blockout.
	var chave := snappedf(opacidade, 0.01)
	if not _mats_sombra.has(chave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0, 0, 0, chave)
		if ResourceLoader.exists("res://texturas/blob_sombra.png"):
			m.albedo_texture = load("res://texturas/blob_sombra.png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.render_priority = 2
		_mats_sombra[chave] = m
	var mi := MeshInstance3D.new()
	mi.name = "SombraContato"
	var quad := QuadMesh.new()
	quad.orientation = QuadMesh.FACE_Y
	quad.size = Vector2(largura, profundidade)
	quad.material = _mats_sombra[chave]
	mi.mesh = quad
	mi.position = Vector3(desloc.x, desloc.y if desloc.y > 0.0 else 0.025, desloc.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _ao_base(pai: Node, largura: float, altura: float, desloc: Vector3, rot_y := 0.0, opacidade := 0.5) -> MeshInstance3D:
	# AO assado de rodapé/base (Fase 1): gradiente vertical escuro na
	# base, encostado em parede ou pé de rack. Só decorativo.
	if _mat_ao == null:
		_mat_ao = StandardMaterial3D.new()
		_mat_ao.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_ao.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_ao.albedo_color = Color(0, 0, 0, opacidade)
		if ResourceLoader.exists("res://texturas/ao_canto.png"):
			_mat_ao.albedo_texture = load("res://texturas/ao_canto.png")
		_mat_ao.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mat_ao.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_ao.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_ao.disable_fog = true
		_mat_ao.render_priority = 2
	var mi := MeshInstance3D.new()
	mi.name = "AOBase"
	var quad := QuadMesh.new()
	quad.size = Vector2(largura, altura)
	quad.material = _mat_ao
	mi.mesh = quad
	mi.position = desloc
	mi.rotation_degrees = Vector3(0, rot_y, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _dessaturar_modelo(raiz: Node) -> void:
	# Override dessaturado/escurecido nos materiais de um GLB (Fase 1):
	# duplica cada material antes de mutar, sem tocar no recurso
	# compartilhado nem na geometria. Corrige branco estourado do baú.
	if raiz == null:
		return
	var malhas: Array = []
	_coletar_malhas(raiz, malhas)
	for mi_v in malhas:
		var mi := mi_v as MeshInstance3D
		if not (mi.mesh is ArrayMesh):
			continue  # só GLB; ignora primitivas do molde
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var novo := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				var c := novo.albedo_color
				var cinza := Color(c.get_luminance(), c.get_luminance(), c.get_luminance(), c.a)
				novo.albedo_color = c.lerp(cinza, 0.35) * Color(0.84, 0.86, 0.88)
				novo.roughness = maxf(novo.roughness, 0.85)
				novo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mi.set_surface_override_material(i, novo)


func _coletar_malhas(no: Node, lista: Array) -> void:
	if no is MeshInstance3D:
		lista.append(no)
	for filho in no.get_children():
		_coletar_malhas(filho, lista)


func _aabb_local(raiz: Node3D, referencia: Node3D) -> AABB:
	# AABB de todas as malhas de `raiz`, no espaço local de `referencia`.
	var malhas: Array = []
	_coletar_malhas(raiz, malhas)
	var resultado := AABB()
	var primeiro := true
	var inv := referencia.global_transform.affine_inverse()
	for mi in malhas:
		var caixa: AABB = (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		if primeiro:
			resultado = caixa
			primeiro = false
		else:
			resultado = resultado.merge(caixa)
	return resultado


func _carregar_modelo(nome: String, pai: Node, pos: Vector3, altura_alvo: float, rot_y := 0.0) -> Node3D:
	# Slot de modelo 3D (v2.6): se res://modelos/<nome>.glb existir, entra
	# auto-escalado pela AABB (altura_alvo em metros), centrado em XZ e com
	# a base no y de `pos`. Sem o arquivo, devolve null e o molde
	# procedural (blockout/colisão) continua sendo o visual. Nunca trava.
	var caminho := "res://modelos/" + nome + ".glb"
	if not ResourceLoader.exists(caminho):
		return null
	var recurso: Resource = load(caminho)
	if not (recurso is PackedScene):
		return null
	var suporte := Node3D.new()
	suporte.name = "Modelo_" + nome
	suporte.position = pos
	suporte.rotation_degrees = Vector3(0, rot_y, 0)
	pai.add_child(suporte)
	var instancia: Node = (recurso as PackedScene).instantiate()
	suporte.add_child(instancia)
	if instancia is Node3D:
		var caixa := _aabb_local(instancia as Node3D, suporte)
		if caixa.size.y > 0.001:
			var escala := altura_alvo / caixa.size.y
			var centro := caixa.get_center()
			(instancia as Node3D).scale = (instancia as Node3D).scale * escala
			(instancia as Node3D).position = Vector3(-centro.x * escala,
				-caixa.position.y * escala, -centro.z * escala)
	return suporte


func _modelo_sobre_molde(nome: String, pai: Node3D, pos: Vector3, altura_alvo: float, rot_y := 0.0) -> Node3D:
	# Como _carregar_modelo, mas escondendo as malhas do molde procedural
	# que já estavam em `pai` (rótulos/áreas/animação continuam valendo).
	var malhas_antes: Array = []
	_coletar_malhas(pai, malhas_antes)
	var modelo := _carregar_modelo(nome, pai, pos, altura_alvo, rot_y)
	if modelo:
		for mi in malhas_antes:
			(mi as MeshInstance3D).visible = false
	return modelo


func _montar_jogador() -> void:
	origem = XROrigin3D.new()
	origem.position = Vector3(0, 0, 3.1)
	add_child(origem)
	camera = XRCamera3D.new()
	camera.position = Vector3(0, 1.6, 0)
	origem.add_child(camera)
	mao_esq = _montar_mao("left_hand")
	mao_dir = _montar_mao("right_hand")
	# Controles/câmera sempre ativos: na pausa, laser e botões respondem
	# enquanto missão, personagens e sons ficam congelados.
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	mao_esq.process_mode = Node.PROCESS_MODE_ALWAYS
	mao_dir.process_mode = Node.PROCESS_MODE_ALWAYS
	for mao in [mao_esq, mao_dir]:
		var ponto := _esfera(mao, Vector3.ZERO, 0.012, Color.WHITE)
		((ponto.mesh as SphereMesh).material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ponto.visible = false
		pontos_mira[mao] = ponto
	raio_esq = _montar_raio(mao_esq)
	raio_dir = _montar_raio(mao_dir)
	# Altura salva nas configurações (sentado/em pé)
	altura_extra = 0.45 if sentado else 0.0
	origem.position.y = altura_extra
	_montar_vinheta()
	# v2.5: NADA de texto fixo no rosto seguindo a cabeça (quebrava a
	# imersão — fala do David nos vídeos). Objetivo vai num QUADRO DE
	# ETAPAS fixo no galpão, à esquerda da doca; a voz e o anel de
	# destaque guiam o jogador durante a missão.
	var quadro := Node3D.new()
	quadro_etapas = quadro
	quadro.position = Vector3(-4.35, 2.35, -2.9)
	quadro.rotation_degrees = Vector3(0, 28, 0)
	quadro.scale = Vector3.ONE * 1.3  # legível do ponto inicial
	add_child(quadro)
	_caixa_mesh(quadro, Vector3(0, 0, -0.04), Vector3(2.3, 1.15, 0.07), COR_PAINEL)
	_caixa_mesh(quadro, Vector3(-0.95, -1.15, -0.05), Vector3(0.09, 1.25, 0.09), Color("#546e7a"))
	_caixa_mesh(quadro, Vector3(0.95, -1.15, -0.05), Vector3(0.09, 1.25, 0.09), Color("#546e7a"))
	rotulo_timer = _rotulo(quadro, "", Vector3(0, 0.44, 0.02), 36, Color("#9fd8c9"), false)
	rotulo_objetivo = _rotulo(quadro, "", Vector3(0, 0.02, 0.02), 38, Color.WHITE, false)
	rotulo_dica = _rotulo(quadro, "", Vector3(0, -0.38, 0.02), 30, Color("#bfe3ff"), false)
	if MODO_TESTE:
		rotulo_diagnostico = _rotulo(quadro, "", Vector3(0, -0.53, 0.02), 18, Color("#7f97a5"), false)
	for hud in [rotulo_objetivo, rotulo_dica]:
		hud.width = 950.0
		hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Marcador de teleporte
	marcador_teleporte = _cilindro(self, Vector3(0, -10, 0), 0.32, 0.03, COR_VERDE)
	marcador_teleporte.visible = false
	_montar_destaque()


func _montar_vinheta() -> void:
	# Vinheta de conforto: escurece as bordas ao andar de analógico e dá
	# um pulso suave no teleporte. Quad perto da câmera, shader simples.
	vinheta = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 3.0)  # maior que a visão: antes a borda aparecia
	vinheta.mesh = quad
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;\nuniform float intensidade : hint_range(0.0, 1.0) = 0.0;\nvoid fragment() {\n\tfloat d = distance(UV, vec2(0.5, 0.5)) * 1.4142;\n\tfloat a = smoothstep(0.17, 0.36, d) * intensidade;\n\tALBEDO = vec3(0.0);\n\tALPHA = a;\n}"
	vinheta_material = ShaderMaterial.new()
	vinheta_material.shader = shader
	vinheta_material.set_shader_parameter("intensidade", 0.0)
	vinheta.material_override = vinheta_material
	vinheta.position = Vector3(0, 0, -0.42)
	vinheta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(vinheta)
	# Fade de transição (menu -> pergunta -> tutorial/partida): quad preto
	# colado na câmera, alfa animado por tween. Só nas transições.
	fade_quad = MeshInstance3D.new()
	var quad_fade := QuadMesh.new()
	quad_fade.size = Vector2(3.0, 3.0)
	fade_quad.mesh = quad_fade
	var shader_fade := Shader.new()
	shader_fade.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;\nuniform float alfa : hint_range(0.0, 1.0) = 0.0;\nvoid fragment() {\n\tALBEDO = vec3(0.0);\n\tALPHA = alfa;\n}"
	fade_material = ShaderMaterial.new()
	fade_material.shader = shader_fade
	fade_material.set_shader_parameter("alfa", 0.0)
	fade_material.render_priority = 10
	fade_quad.material_override = fade_material
	fade_quad.position = Vector3(0, 0, -0.30)
	fade_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fade_quad.visible = false
	camera.add_child(fade_quad)


func _montar_mao(tracker: String) -> XRController3D:
	# v2.5: mão natural de funcionário com luva — proporção de mão real
	# (~19 cm), palma arredondada, dedos de 3 falanges com curvatura de
	# repouso, polegar oposto e punho/manga curta. Orientação: com o
	# controle reto na mão, a mão já nasce virada como mão de verdade
	# (palma para dentro, dedos para frente e levemente para baixo),
	# sem precisar torcer o pulso para pegar — reclamação do David.
	var mao := XRController3D.new()
	mao.tracker = tracker
	origem.add_child(mao)
	var esquerda := tracker == "left_hand"
	var sinal := -1.0 if esquerda else 1.0
	var visual := Node3D.new()
	visual.scale = Vector3.ONE * 1.0
	visual.position = Vector3(sinal * 0.012, -0.028, 0.015)
	visual.rotation_degrees = Vector3(-34, sinal * -6, sinal * 42)
	mao.add_child(visual)
	# Luva escura de trabalho (técnica da referência que o David mandou:
	# proporção natural, dedos finos articulados), com faixa refletiva
	# amarela no punho — identidade de funcionário de logística, arte nossa.
	var luva := Color("#232a30")
	var luva_escura := Color("#161c20")
	var manga := Color("#1d3a44")       # manga do uniforme
	# Punho + manga curta, para trás e para baixo (não tampa a visão)
	_capsula(visual, Vector3(0, -0.012, 0.07), 0.03, 0.09, luva_escura, Vector3(78, 0, 0))
	var punho_manga := _capsula(visual, Vector3(0, -0.028, 0.125), 0.04, 0.1, manga, Vector3(78, 0, 0))
	punho_manga.scale = Vector3(1, 1, 0.82)
	# Faixa refletiva amarela no punho da luva
	var faixa := _cilindro(visual, Vector3(0, -0.02, 0.098), 0.042, 0.022, COR_AMARELO, Vector3(78, 0, 0))
	faixa.scale = Vector3(1, 1, 0.82)
	# Claude (01/01/2027): o painel de texto no pulso saiu a pedido do David.
	# O objetivo fica no quadro do galpão e no menu de pausa.
	# v2.6: mão Hyper3D opcional (mao-esquerda.glb / mao-direita.glb).
	# Asset: palmas para +Z, dedos para +Y, já separado e centrado.
	# Mapeamos os eixos para o espaço do visual procedural: dedos -> -Z
	# (frente), palma -> para dentro (-sinal em X). Punho/manga/HUD acima
	# continuam; sem o arquivo, a mão procedural articulada segue intacta.
	if _tentar_luva(mao, visual, esquerda, sinal) or _tentar_mao_glb(mao, visual, esquerda, sinal):
		dedos[mao] = []
		mao.button_pressed.connect(_ao_apertar_botao.bind(mao))
		mao.button_released.connect(_ao_soltar_botao.bind(mao))
		return mao
	# Palma arredondada (elipsoide) + dorso + monte do polegar
	var palma := _esfera(visual, Vector3(0, 0, -0.005), 0.05, luva)
	palma.scale = Vector3(1.0, 0.48, 1.45)
	var dorso := _esfera(visual, Vector3(0, 0.014, 0.012), 0.046, luva)
	dorso.scale = Vector3(0.88, 0.4, 1.1)
	var monte := _esfera(visual, Vector3(-sinal * 0.03, -0.012, -0.028), 0.03, luva_escura)
	monte.scale = Vector3(0.8, 0.55, 1.25)
	# Dedos: indicador, médio, anelar e mindinho (comprimentos reais)
	var lista: Array = []
	var dedos_def := [
		{"x": -sinal * 0.033, "comp": 0.078, "raio": 0.0095, "abertura": -sinal * 4.0},
		{"x": -sinal * 0.011, "comp": 0.086, "raio": 0.01, "abertura": -sinal * 1.0},
		{"x": sinal * 0.011, "comp": 0.08, "raio": 0.0095, "abertura": sinal * 2.0},
		{"x": sinal * 0.032, "comp": 0.062, "raio": 0.0082, "abertura": sinal * 6.0},
	]
	for i in range(dedos_def.size()):
		var d: Dictionary = dedos_def[i]
		var comp: float = d["comp"]
		var raio: float = d["raio"]
		var junta := Node3D.new()
		junta.position = Vector3(d["x"], 0.004, -0.068)
		junta.rotation_degrees = Vector3(-16, d["abertura"], 0)
		visual.add_child(junta)
		_esfera(junta, Vector3.ZERO, raio * 1.12, luva)  # nó do dedo
		_caixa_mesh(junta, Vector3(0, raio * 0.85, -0.012), Vector3(raio * 1.7, raio * 0.7, 0.026), luva_escura)  # almofada do nó
		var proporcoes := [0.44, 0.32, 0.24]
		var repousos := [-16.0, -22.0, -14.0]
		# Indicador fecha menos (é o dedo do gatilho); os outros abraçam
		var fechados := [-42.0, -55.0, -32.0] if i == 0 else [-74.0, -96.0, -54.0]
		var pai_junta: Node3D = junta
		var z_atual := 0.0
		for f in range(3):
			var seg_comp: float = comp * proporcoes[f]
			if f > 0:
				var nova_junta := Node3D.new()
				nova_junta.position = Vector3(0, 0, -z_atual)
				nova_junta.rotation_degrees = Vector3(repousos[f], 0, 0)
				pai_junta.add_child(nova_junta)
				pai_junta = nova_junta
				z_atual = 0.0
				lista.append({"no": pai_junta, "repouso": repousos[f], "fechado": fechados[f]})
			_capsula(pai_junta, Vector3(0, 0, -seg_comp / 2.0), raio * (1.0 - 0.14 * f),
				seg_comp + raio * 1.4, luva if f < 2 else luva_escura, Vector3(90, 0, 0))
			z_atual = seg_comp
		lista.append({"no": junta, "repouso": -16.0, "fechado": fechados[0]})
	# Polegar oposto, do lado interno, apontando para frente e para dentro
	var polegar := Node3D.new()
	polegar.position = Vector3(-sinal * 0.045, -0.014, -0.03)
	polegar.rotation_degrees = Vector3(-18, sinal * 34, sinal * -18)
	visual.add_child(polegar)
	_capsula(polegar, Vector3(0, 0, -0.026), 0.012, 0.062, luva, Vector3(90, 0, 0))
	var polegar2 := Node3D.new()
	polegar2.position = Vector3(0, 0, -0.052)
	polegar2.rotation_degrees = Vector3(-14, sinal * -10, 0)
	polegar.add_child(polegar2)
	_capsula(polegar2, Vector3(0, 0, -0.02), 0.0105, 0.05, luva_escura, Vector3(90, 0, 0))
	lista.append({"no": polegar, "repouso": -18.0, "fechado": -46.0})
	lista.append({"no": polegar2, "repouso": -14.0, "fechado": -52.0})
	dedos[mao] = lista
	mao.button_pressed.connect(_ao_apertar_botao.bind(mao))
	mao.button_released.connect(_ao_soltar_botao.bind(mao))
	return mao


func _tentar_luva(mao: XRController3D, visual: Node3D, esquerda: bool, sinal: float) -> bool:
	# Claude (01/01/2027): luva modelada em escala real, com dedos que
	# fecham de verdade. Sem o arquivo, valem as mãos anteriores.
	var caminho := "res://modelos/mao-luva-" + ("esquerda" if esquerda else "direita") + ".glb"
	if not ResourceLoader.exists(caminho):
		return false
	var recurso: Resource = load(caminho)
	if not (recurso is PackedScene):
		return false
	# Punho, manga e faixa antigos somem: a luva já traz os dela.
	for filho in visual.get_children():
		if filho is MeshInstance3D:
			(filho as MeshInstance3D).visible = false
	# A luva vem com a palma para baixo; o giro em Z vira a palma para
	# dentro e o polegar para cima, como na mão anterior. A origem dela é
	# no punho, por isso recua para o centro da mão ficar no controle.
	var luva := Node3D.new()
	luva.rotation_degrees = Vector3(0, 0, -90.0 * sinal)
	luva.scale = Vector3.ONE * ESCALA_LUVA
	luva.position = Vector3(0, 0, 0.083 * ESCALA_LUVA)
	visual.add_child(luva)
	# Claude (02/01/2027): antebraço saindo do punho. Sem ele, ao girar a
	# mão aparecia o fundo chato da luva, como um disco.
	var antebraco := _capsula(luva, Vector3(0, 0, 0.195), 0.033, 0.3, Color("#1d3a44"), Vector3(90, 0, 0))
	antebraco.scale = Vector3(1, 1, 0.8)
	var instancia: Node = (recurso as PackedScene).instantiate()
	luva.add_child(instancia)
	var animador := instancia.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animador and animador.has_animation("pegar"):
		mao_anim[mao] = animador
		if animador.has_animation("aberta"):
			animador.play("aberta")
	return true


func _tentar_mao_glb(mao: XRController3D, visual: Node3D, esquerda: bool, sinal: float) -> bool:
	var caminho := "res://modelos/mao-" + ("esquerda" if esquerda else "direita") + ".glb"
	if not ResourceLoader.exists(caminho):
		return false
	var recurso: Resource = load(caminho)
	if not (recurso is PackedScene):
		return false
	# Nó externo = animação de "pegar" (giro/escala no gatilho);
	# nó de orientação = mapeamento de eixos do asset.
	var externo := Node3D.new()
	externo.position = Vector3(0, 0, -0.012)
	visual.add_child(externo)
	var orientacao := Node3D.new()
	# Colunas = imagem dos eixos do asset: X->(0,sinal,0), Y(dedos)->-Z,
	# Z(palma)->para dentro. Determinante +1 (sem espelhar a mão).
	orientacao.transform = Transform3D(Basis(Vector3(0, sinal, 0),
		Vector3(0, 0, -1), Vector3(-sinal, 0, 0)), Vector3.ZERO)
	externo.add_child(orientacao)
	var instancia: Node = (recurso as PackedScene).instantiate()
	orientacao.add_child(instancia)
	if instancia is Node3D:
		var caixa := _aabb_local(instancia as Node3D, orientacao)
		# No espaço local da orientação, os dedos seguem o eixo Y do asset.
		var extensao := maxf(caixa.size.y, 0.001)
		var escala := 0.19 / extensao
		orientacao.scale = Vector3.ONE * escala
		var centro := caixa.get_center()
		(instancia as Node3D).position = (instancia as Node3D).position - centro
	mao_glb[mao] = externo
	return true


func _fechar_mao(mao: XRController3D, fechada: bool) -> void:
	if mao_anim.has(mao):
		var animador: AnimationPlayer = mao_anim[mao]
		if fechada:
			animador.play("pegar")
		else:
			animador.play_backwards("pegar")
		return
	if mao_glb.has(mao):
		# Com GLB não há dedos articulados: leve giro + encolhida simula pegar.
		var externo: Node3D = mao_glb[mao]
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(externo, "rotation_degrees:x", -16.0 if fechada else 0.0, 0.14)
		tw.tween_property(externo, "scale", Vector3.ONE * (0.93 if fechada else 1.0), 0.14)
		return
	if not dedos.has(mao):
		return
	for junta in dedos[mao]:
		var no: Node3D = junta["no"]
		var alvo: float = junta["fechado"] if fechada else junta["repouso"]
		var tw := create_tween()
		tw.tween_property(no, "rotation_degrees:x", alvo, 0.14)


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


func _montar_destaque() -> void:
	# Guia visual da etapa (v2.4): anel amarelo pulsante + seta sobre o
	# objeto que deve ser acionado agora, para ninguém ficar perdido.
	destaque = Node3D.new()
	add_child(destaque)
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.30
	toro.outer_radius = 0.38
	toro.rings = 24
	toro.ring_segments = 8
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#ffe082")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	toro.material = m
	anel.mesh = toro
	anel.rotation_degrees = Vector3(90, 0, 0)
	destaque.add_child(anel)
	destaque.visible = false


func _dialogo(texto: String) -> void:
	# Diálogo uma vez, menor, sobre o entregador, some em 6 s (v2.4).
	if rotulo_dialogo.text == texto and dialogo_tempo > 0.0:
		return
	rotulo_dialogo.text = texto
	rotulo_dialogo.global_position = entregador.global_position + Vector3(0, 2.62, 0)
	# Claude (01/01/2027): vira para o jogador uma vez e fica parada.
	var ate_jogador := camera.global_position - rotulo_dialogo.global_position
	rotulo_dialogo.rotation = Vector3(0, atan2(ate_jogador.x, ate_jogador.z), 0)
	dialogo_tempo = 6.0


func _placa_setor(texto: String, pos: Vector3, cor: Color, rot_y := 0.0) -> void:
	# Placa grande de setor, fixa na estrutura (sem LOD: orienta de longe).
	var no := Node3D.new()
	no.position = pos
	no.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(no)
	_caixa_mesh(no, Vector3(0, 0, -0.04), Vector3(2.7, 0.52, 0.07), cor)
	_rotulo(no, texto, Vector3(0, 0, 0.02), 64, Color.WHITE, false)


func _luminaria(pos: Vector3) -> void:
	# Luminária industrial pendurada: haste + refletor + tubo emissivo.
	# Só emissão (sem luz de verdade) para não pesar no Quest.
	var no := Node3D.new()
	no.position = pos
	add_child(no)
	_cilindro(no, Vector3(0, 0.45, 0), 0.025, 0.9, Color("#37474f"))
	_caixa_mesh(no, Vector3(0, 0.02, 0), Vector3(1.5, 0.09, 0.34), Color("#546e7a"))
	var tubo := _caixa_mesh(no, Vector3(0, -0.05, 0), Vector3(1.38, 0.05, 0.24), Color.WHITE)
	(tubo.mesh as BoxMesh).material = _material_emissivo(Color("#fff2d9"), 1.8)
	# Halo fake (Fase 1): substitui glow (proibido no Quest standalone).
	# Billboard aditivo suave, depth test ligado, sem escrever depth.
	if _mat_halo == null:
		_mat_halo = StandardMaterial3D.new()
		_mat_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_halo.albedo_color = Color(1.0, 0.9, 0.72, 0.5)
		if ResourceLoader.exists("res://texturas/halo_luminaria.png"):
			_mat_halo.albedo_texture = load("res://texturas/halo_luminaria.png")
		_mat_halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mat_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mat_halo.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_halo.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_halo.disable_fog = true
		_mat_halo.render_priority = 3
	var halo := MeshInstance3D.new()
	halo.name = "HaloLuminaria"
	var quad_halo := QuadMesh.new()
	quad_halo.size = Vector2(2.5, 1.7)
	quad_halo.material = _mat_halo
	halo.mesh = quad_halo
	halo.position = Vector3(0, -0.08, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(halo)


func _rack(pos: Vector3, rot_y: float) -> Node3D:
	# Rack porta-paletes (molde/blockout). Se houver prateleira-industrial.glb,
	# o modelo entra por cima e as malhas do molde somem; a colisão fica.
	var r := Node3D.new()
	r.position = pos
	r.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(r)
	for px in [-2.4, -0.8, 0.8, 2.4]:
		_caixa_mesh(r, Vector3(px, 2.0, -0.45), Vector3(0.14, 4.0, 0.14), COR_AZUL)
		_caixa_mesh(r, Vector3(px, 2.0, 0.45), Vector3(0.14, 4.0, 0.14), COR_AZUL)
	for nivel in [0.55, 1.75, 2.95, 4.05]:
		_caixa_mesh(r, Vector3(0, nivel, -0.45), Vector3(5.0, 0.16, 0.12), COR_LARANJA)
		_caixa_mesh(r, Vector3(0, nivel, 0.45), Vector3(5.0, 0.16, 0.12), COR_LARANJA)
		for bx2 in [-1.7, -0.15, 1.45]:
			_caixa_mesh(r, Vector3(bx2, nivel + 0.42, 0), Vector3(1.15, 0.68, 0.95), COR_PAPELAO, "CaixaRack", "res://texturas/papelao.png")
	_modelo_sobre_molde("rack-cheio", r, Vector3.ZERO, 2.85, 0.0)
	_sombra_contato(r, 5.7, 1.7, 0.38)
	_ao_base(r, 5.3, 0.75, Vector3(0, 0.37, 0.6))
	_ao_base(r, 5.3, 0.75, Vector3(0, 0.37, -0.6), 180.0)
	# Retângulo sólido no XZ mundial (rack deitado ou em pé)
	if absf(rot_y) > 45.0:
		retangulos_solidos.append(Rect2(pos.x - 0.6, pos.z - 2.6, 1.2, 5.2))
	else:
		retangulos_solidos.append(Rect2(pos.x - 2.6, pos.z - 0.6, 5.2, 1.2))
	return r


func _montar_poeira_doca() -> void:
	# Poeira no feixe da doca (Fase 1): 1 emissor barato, alpha baixo,
	# deriva lenta para dentro do galpão. Liga/desliga por nível gráfico
	# em _aplicar_graficos (desligada no leve).
	poeira_doca = GPUParticles3D.new()
	poeira_doca.name = "PoeiraDoca"
	poeira_doca.position = Vector3(-2.5, 2.2, -4.0)
	poeira_doca.amount = 90
	poeira_doca.lifetime = 5.0
	poeira_doca.preprocess = 5.0
	poeira_doca.randomness = 0.6
	poeira_doca.visibility_aabb = AABB(Vector3(-4.5, -2.6, -3.0), Vector3(9.0, 5.2, 8.0))
	var processo := ParticleProcessMaterial.new()
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	processo.emission_box_extents = Vector3(2.25, 1.5, 0.75)
	processo.direction = Vector3(0.12, -0.04, 1.0)
	processo.spread = 22.0
	processo.initial_velocity_min = 0.08
	processo.initial_velocity_max = 0.25
	processo.gravity = Vector3(0, -0.02, 0)
	processo.damping_min = 0.01
	processo.damping_max = 0.04
	processo.angular_velocity_min = -12.0
	processo.angular_velocity_max = 12.0
	processo.scale_min = 0.5
	processo.scale_max = 1.4
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	gradiente.colors = PackedColorArray([Color(1, 0.95, 0.85, 0), Color(1, 0.95, 0.85, 0.16), Color(1, 0.95, 0.85, 0.12), Color(1, 0.95, 0.85, 0)])
	var rampa := GradientTexture1D.new()
	rampa.gradient = gradiente
	processo.color_ramp = rampa
	poeira_doca.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 0.96, 0.88, 1)
	if ResourceLoader.exists("res://texturas/poeira_particula.png"):
		mat.albedo_texture = load("res://texturas/poeira_particula.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 3
	quad.material = mat
	poeira_doca.draw_pass_1 = quad
	add_child(poeira_doca)


func _montar_cenario() -> void:
	# --- Iluminação (v2.6): sol quente entrando pela doca + omnis quentes
	# sem sombra + luminárias emissivas. Leve para o Quest: sombra só no
	# nível gráfico alto (ver _aplicar_graficos). Nada piscando.
	luz_sol = DirectionalLight3D.new()
	luz_sol.position = Vector3(-4.5, 9.0, -11.0)
	luz_sol.light_color = Color("#ffd9a8")
	luz_sol.light_energy = 1.25
	luz_sol.shadow_enabled = false
	luz_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	luz_sol.directional_shadow_max_distance = 34.0
	luz_sol.shadow_bias = 0.05
	luz_sol.shadow_normal_bias = 0.8
	luz_sol.shadow_blur = 1.4
	add_child(luz_sol)
	luz_sol.look_at(Vector3(1.5, 0.0, 5.0), Vector3.UP)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	ambiente_env = env
	# Céu bonito p/ a vista panorâmica do menu (e pela doca): sky
	# procedural simples, sem custo relevante no Quest.
	var ceu := Sky.new()
	var material_ceu := ProceduralSkyMaterial.new()
	# Fase 1: céu azul-acinzentado lavado (dia nublado), grade
	# dessaturado, ACES com exposição manual, fog leve de distância e
	# glow explicitamente desligado (custa ms e mata a foveação no XR).
	material_ceu.sky_top_color = Color("#6a869c")
	material_ceu.sky_horizon_color = Color("#c3ccd1")
	material_ceu.sky_curve = 0.09
	material_ceu.ground_bottom_color = Color("#4a5548")
	material_ceu.ground_horizon_color = Color("#c3ccd1")
	material_ceu.sun_angle_max = 18.0
	ceu.sky_material = material_ceu
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.background_energy_multiplier = 0.95
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c9d3dc")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.tonemap_white = 1.0
	env.glow_enabled = false
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("#c3ccd1")
	env.fog_light_energy = 0.9
	env.fog_density = 0.004
	env.fog_sky_affect = 0.6
	# Claude (02/01/2027): ajustes de cor desligados. Nos dois vídeos a imagem
	# travou após alguns minutos, e o Godot tem relato igual com céu + ajustes
	# no Quest 3 em Compatibility (issue 105137). Não religar sem testar.
	env.adjustment_enabled = false
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.82
	ambiente.environment = env
	add_child(ambiente)
	for dados in [[Vector3(-2.5, 3.7, -3.0), 8.0, 0.75],   # doca
			[Vector3(0.0, 3.4, -1.0), 7.0, 0.6],          # conferência
			[Vector3(2.0, 4.3, 7.3), 9.0, 0.55]]:         # estoque/separação
		var omni := OmniLight3D.new()
		omni.position = dados[0]
		omni.light_color = Color("#ffdfb0")
		omni.omni_range = dados[1]
		omni.light_energy = dados[2]
		omni.shadow_enabled = false
		add_child(omni)
		luzes_omni.append(omni)
	for lx in [-6.0, 0.0, 6.0]:
		for lz in [-1.5, 3.5, 8.0]:
			_luminaria(Vector3(lx, 5.35, lz))
	_montar_poeira_doca()

	# Chão + faixas de segurança
	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	chao.collision_mask = 0
	add_child(chao)
	var forma_chao := CollisionShape3D.new()
	var caixa_chao := BoxShape3D.new()
	caixa_chao.size = Vector3(30, 0.1, 34)
	forma_chao.shape = caixa_chao
	forma_chao.position = Vector3(0, -0.05, 0)
	chao.add_child(forma_chao)
	_caixa_mesh(self, Vector3(0, -0.05, 0), Vector3(34, 0.1, 40), COR_CHAO, "Chao", "res://texturas/concreto.png", Vector3(9, 10, 1))  # tile ~3,8x4,0 m
	_caixa_mesh(self, Vector3(0, 0.012, -2.6), Vector3(12, 0.025, 0.18), COR_AMARELO)
	_caixa_mesh(self, Vector3(-2.2, 0.012, 0), Vector3(0.18, 0.025, 7), COR_AMARELO)
	# Corredores de circulação (faixas no chão dos corredores novos)
	for fx in [-7.3, 7.3]:
		_caixa_mesh(self, Vector3(fx, 0.01, 1.2), Vector3(0.16, 0.02, 11.5), COR_AMARELO)
	_caixa_mesh(self, Vector3(0, 0.01, 5.1), Vector3(15, 0.02, 0.16), COR_AMARELO)

	# --- GALPÃO MAIOR (v2.6): paredes x=±11, fundo z=10.5, altura 6 m.
	# Frente (z=-4.2) com doca larga: abertura x -5..0 para o caminhão,
	# porta de enrolar semiaberta e marcações. Objetos da missão intactos.
	_caixa_mesh(self, Vector3(0, 3.0, 10.5), Vector3(22.4, 6.0, 0.2), COR_PAREDE, "ParedeFundo", "res://texturas/parede.png", Vector3(5, 1, 1))  # só U: rodapé sujo na base
	_caixa_mesh(self, Vector3(-11, 3.0, 3.15), Vector3(0.2, 6.0, 14.9), COR_PAREDE, "ParedeE", "res://texturas/parede.png", Vector3(3, 1, 1))
	_caixa_mesh(self, Vector3(11, 3.0, 3.15), Vector3(0.2, 6.0, 14.9), COR_PAREDE, "ParedeD", "res://texturas/parede.png", Vector3(3, 1, 1))
	_caixa_mesh(self, Vector3(-8.0, 3.0, -4.2), Vector3(6.0, 6.0, 0.2), COR_PAREDE, "ParedeFrenteE", "res://texturas/parede.png", Vector3(2, 1, 1))
	_caixa_mesh(self, Vector3(5.5, 3.0, -4.2), Vector3(11.0, 6.0, 0.2), COR_PAREDE, "ParedeFrenteD", "res://texturas/parede.png", Vector3(3, 1, 1))
	_caixa_mesh(self, Vector3(-2.5, 5.1, -4.2), Vector3(5.0, 1.8, 0.2), COR_PAREDE, "VergaDoca", "res://texturas/parede.png", Vector3(2, 1, 1))
	# AO de rodapé nas paredes internas (Fase 1, só decorativo)
	_ao_base(self, 22.0, 0.85, Vector3(0, 0.42, 10.38), 180.0)
	_ao_base(self, 14.6, 0.85, Vector3(-10.88, 0.42, 3.15), 90.0)
	_ao_base(self, 14.6, 0.85, Vector3(10.88, 0.42, 3.15), -90.0)
	_ao_base(self, 5.8, 0.85, Vector3(-8.0, 0.42, -4.08))
	_ao_base(self, 10.8, 0.85, Vector3(5.5, 0.42, -4.08))
	# Porta de enrolar da doca (semiaberta, réguas horizontais)
	for i in range(5):
		_caixa_mesh(self, Vector3(-2.5, 4.05 - float(i) * 0.17, -4.05), Vector3(4.9, 0.15, 0.06), Color("#78909c"))
	_caixa_mesh(self, Vector3(-2.5, 3.18, -4.05), Vector3(4.9, 0.12, 0.1), COR_AMARELO)
	for px in [-5.05, 0.05]:
		_caixa_mesh(self, Vector3(px, 2.1, -4.1), Vector3(0.22, 4.2, 0.3), Color("#546e7a"))
		_caixa_mesh(self, Vector3(px, 0.45, -3.95), Vector3(0.3, 0.9, 0.22), Color("#263238"))  # batente
	_placa_setor("DOCA 01 — RECEBIMENTO", Vector3(-2.5, 4.62, -4.05), COR_AZUL, 0.0)
	# Marcações da doca no chão (guias do caminhão + faixa zebrada simples)
	for gx in [-4.35, -1.45]:
		_caixa_mesh(self, Vector3(gx, 0.014, -3.4), Vector3(0.16, 0.025, 1.7), Color.WHITE)
	for i in range(6):
		var cor_zebra := COR_AMARELO if i % 2 == 0 else Color("#263238")
		_caixa_mesh(self, Vector3(-4.65 + float(i) * 0.86, 0.014, -4.0), Vector3(0.84, 0.025, 0.34), cor_zebra)
	# Vigas e colunas
	for bx in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
		_caixa_mesh(self, Vector3(bx, 5.8, 3.15), Vector3(0.28, 0.34, 14.6), Color("#37474f"))
	for cx in [-10.65, 10.65]:
		for cz in [-3.5, 1.0, 5.5, 9.8]:
			_caixa_mesh(self, Vector3(cx, 3.0, cz), Vector3(0.42, 6.0, 0.42), Color("#546e7a"))
			_caixa_mesh(self, Vector3(cx, 0.5, cz), Vector3(0.48, 1.0, 0.48), COR_AMARELO)

	# Claude (01/01/2027): teto. Sem ele aparecia céu entre as vigas.
	var teto := _caixa_mesh(self, Vector3(0, 6.06, 3.15), Vector3(22.4, 0.12, 14.9), Color("#4a545c"))
	teto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# --- Racks / corredores de armazenagem
	_rack(Vector3(-9.7, 0, 0.6), 90.0)
	_rack(Vector3(9.7, 0, 0.6), -90.0)
	_rack(Vector3(9.7, 0, 4.9), -90.0)
	_rack(Vector3(-3.6, 0, 9.65), 0.0)
	_rack(Vector3(1.6, 0, 9.65), 0.0)
	_rack(Vector3(6.8, 0, 9.65), 0.0)
	_rack(Vector3(-5.6, 0, 6.7), 0.0)
	_rack(Vector3(3.4, 0, 6.7), 0.0)
	_placa_setor("ARMAZENAGEM", Vector3(1.6, 4.9, 10.35), COR_LARANJA, 180.0)
	_placa_setor("CONFERÊNCIA", Vector3(2.9, 3.6, -4.05), COR_TEAL, 0.0)
	_placa_setor("DESPACHO", Vector3(-10.85, 3.7, 4.6), Color("#3a637e"), 90.0)
	_placa_setor("SEPARAÇÃO", Vector3(10.85, 3.7, 8.2), Color("#4a6b4a"), -90.0)

	_montar_separacao()
	_montar_escritorio()
	_montar_despacho()
	_montar_empilhadeira()
	_montar_funcionario_galpao()
	# Slots de modelo ambientes (só aparecem se o GLB existir na pasta)
	caminhao_ambiente = _caminhao_visual(self, COR_TEAL)
	caminhao_ambiente.position = Vector3(-8.6, 0, -8.8)
	caminhao_ambiente.rotation_degrees = Vector3(0, 12, 0)
	_carregar_modelo("entregador", self, Vector3(-8.7, 0, 6.1), 1.78, 140.0)
	_sombra_contato(self, 0.95, 0.95, 0.42, Vector3(-8.7, 0, 6.1))
	_carregar_modelo("funcionario-estoque", self, Vector3(7.1, 0, 8.6), 1.78, -125.0)
	_sombra_contato(self, 0.95, 0.95, 0.42, Vector3(7.1, 0, 8.6))
	_carregar_modelo("escada-estoque", self, Vector3(5.9, 0, 8.55), 2.3, 180.0)
	_carregar_modelo("extintor", self, Vector3(1.95, 0, -3.75), 0.62, 0.0)
	_carregar_modelo("extintor", self, Vector3(-6.85, 0, 7.45), 0.62, 40.0)

	_montar_caminhao()
	_montar_portaria()
	_montar_entregador()
	_montar_mesa_conferencia()
	_montar_zona_divergencia()
	_montar_terminal()
	_montar_prateleiras()
	_montar_menu_objetos()


func _montar_separacao() -> void:
	# Área de separação (fundo direito): mesa, esteira, caixas e engradados.
	var mesa := Node3D.new()
	mesa.position = Vector3(8.3, 0, 7.4)
	add_child(mesa)
	_caixa_mesh(mesa, Vector3(0, 0.9, 0), Vector3(2.2, 0.09, 1.1), Color("#4a6b4a"))
	for p in [Vector3(-1.0, 0.45, -0.45), Vector3(1.0, 0.45, -0.45), Vector3(-1.0, 0.45, 0.45), Vector3(1.0, 0.45, 0.45)]:
		_caixa_mesh(mesa, p, Vector3(0.09, 0.9, 0.09), Color("#5a6b7a"))
	_caixa_mesh(mesa, Vector3(-0.6, 1.22, 0), Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CaixaSep", "res://texturas/papelao.png")
	_caixa_mesh(mesa, Vector3(0.25, 1.18, 0.1), Vector3(0.5, 0.48, 0.5), COR_PAPELAO, "CaixaSep2", "res://texturas/papelao.png")
	_caixa_mesh(mesa, Vector3(0.25, 1.44, 0.1), Vector3(0.52, 0.04, 0.2), Color("#8a6238"))
	_sombra_contato(mesa, 2.7, 1.6, 0.38)
	retangulos_solidos.append(Rect2(7.1, 6.8, 2.4, 1.2))
	# Esteira transportadora procedural (roletes) com slot de modelo por cima
	var esteira := Node3D.new()
	esteira.position = Vector3(8.3, 0, 8.75)
	add_child(esteira)
	_caixa_mesh(esteira, Vector3(0, 0.82, 0), Vector3(2.6, 0.1, 0.8), Color("#37474f"))
	for i in range(7):
		_cilindro(esteira, Vector3(-1.1 + float(i) * 0.37, 0.9, 0), 0.07, 0.72, Color("#90a4ae"), Vector3(90, 0, 0))
	for p in [Vector3(-1.2, 0.4, -0.32), Vector3(1.2, 0.4, -0.32), Vector3(-1.2, 0.4, 0.32), Vector3(1.2, 0.4, 0.32)]:
		_caixa_mesh(esteira, p, Vector3(0.08, 0.8, 0.08), Color("#546e7a"))
	_caixa_mesh(esteira, Vector3(-0.7, 1.2, 0), Vector3(0.5, 0.5, 0.5), COR_PAPELAO, "CaixaEsteira", "res://texturas/papelao.png")
	_modelo_sobre_molde("esteira-transportadora", esteira, Vector3.ZERO, 1.05, 90.0)
	_sombra_contato(esteira, 3.1, 1.3, 0.38)
	retangulos_solidos.append(Rect2(6.95, 8.3, 2.7, 0.9))
	# Balança + rolo de filme + engradados (molde + slots)
	_caixa_mesh(self, Vector3(6.9, 0.35, 6.6), Vector3(0.7, 0.7, 0.7), Color("#78909c"))
	_caixa_mesh(self, Vector3(6.9, 0.95, 6.6), Vector3(0.5, 0.4, 0.08), COR_PAINEL)
	retangulos_solidos.append(Rect2(6.5, 6.2, 0.8, 0.8))
	_carregar_modelo("caixa-papelao-aberta", self, Vector3(8.75, 0.95, 7.35), 0.55, -18.0)
	_carregar_modelo("caixa-papelao-lacrada", self, Vector3(7.55, 0, 8.0), 0.6, 24.0)
	_carregar_modelo("caixa-avariada", self, Vector3(9.35, 0, 6.35), 0.58, -30.0)
	_carregar_modelo("engradado-plastico", self, Vector3(6.75, 0, 7.9), 0.42, 10.0)
	_carregar_modelo("engradado-plastico", self, Vector3(6.75, 0.42, 7.9), 0.42, -8.0)


func _montar_escritorio() -> void:
	# Escritório no fundo esquerdo: divisórias de vidro com porta, mesa,
	# terminal, cadeira e arquivo. Não bloqueia a missão (canto do galpão).
	var vidro := Color(0.65, 0.85, 0.95, 0.32)
	_caixa_mesh(self, Vector3(-9.75, 1.5, 7.8), Vector3(2.3, 3.0, 0.08), vidro)
	_caixa_mesh(self, Vector3(-7.45, 1.5, 7.8), Vector3(0.7, 3.0, 0.08), vidro)
	_caixa_mesh(self, Vector3(-7.1, 1.5, 9.15), Vector3(0.08, 3.0, 2.7), vidro)
	_caixa_mesh(self, Vector3(-8.95, 3.05, 7.8), Vector3(3.9, 0.14, 0.14), Color("#546e7a"))
	_caixa_mesh(self, Vector3(-7.1, 3.05, 9.15), Vector3(0.14, 0.14, 2.8), Color("#546e7a"))
	_placa_setor("ESCRITÓRIO", Vector3(-8.95, 3.55, 7.72), Color("#37474f"), 180.0)
	retangulos_solidos.append(Rect2(-10.95, 7.68, 2.4, 0.24))
	retangulos_solidos.append(Rect2(-7.85, 7.68, 0.85, 0.24))
	retangulos_solidos.append(Rect2(-7.22, 7.8, 0.24, 2.75))
	# Mesa + terminal (slot) + cadeira + arquivo
	var mesa := Node3D.new()
	mesa.position = Vector3(-9.3, 0, 9.5)
	add_child(mesa)
	_caixa_mesh(mesa, Vector3(0, 0.76, 0), Vector3(1.7, 0.07, 0.8), Color("#8a6238"))
	for p in [Vector3(-0.78, 0.38, -0.32), Vector3(0.78, 0.38, -0.32), Vector3(-0.78, 0.38, 0.32), Vector3(0.78, 0.38, 0.32)]:
		_caixa_mesh(mesa, p, Vector3(0.07, 0.76, 0.07), Color("#37474f"))
	_caixa_mesh(mesa, Vector3(-0.25, 1.12, 0.18), Vector3(0.72, 0.48, 0.05), COR_PAINEL)
	_rotulo(mesa, "SISTEMA", Vector3(-0.25, 1.12, 0.13), 36, Color("#35c4ff"), false).rotation_degrees = Vector3(0, 180, 0)
	_caixa_mesh(mesa, Vector3(-0.25, 0.82, -0.12), Vector3(0.55, 0.03, 0.2), Color("#263238"))
	_sombra_contato(mesa, 2.2, 1.3, 0.36)
	retangulos_solidos.append(Rect2(-10.2, 9.05, 1.8, 0.9))
	var cadeira := Node3D.new()
	cadeira.position = Vector3(-9.55, 0, 8.75)
	cadeira.rotation_degrees = Vector3(0, 168, 0)
	add_child(cadeira)
	_caixa_mesh(cadeira, Vector3(0, 0.48, 0), Vector3(0.52, 0.08, 0.5), COR_AZUL)
	_caixa_mesh(cadeira, Vector3(0, 0.88, -0.26), Vector3(0.52, 0.72, 0.08), COR_AZUL)
	_cilindro(cadeira, Vector3(0, 0.24, 0), 0.04, 0.48, Color("#37474f"))
	_caixa_mesh(cadeira, Vector3(0, 0.04, 0), Vector3(0.56, 0.05, 0.56), Color("#37474f"))
	_caixa_mesh(self, Vector3(-7.75, 0.95, 10.05), Vector3(0.9, 1.9, 0.45), Color("#78909c"))
	for i in range(4):
		_caixa_mesh(self, Vector3(-7.75, 0.35 + float(i) * 0.45, 9.81), Vector3(0.74, 0.32, 0.03), Color("#90a4ae"))
	retangulos_solidos.append(Rect2(-8.25, 9.8, 1.0, 0.55))


func _montar_despacho() -> void:
	# Despacho (lado esquerdo): paletes, caixas prontas, cones e slots.
	for i in range(3):
		_caixa_mesh(self, Vector3(-9.6, 0.09 + float(i) * 0.17, 5.9), Vector3(1.25, 0.14, 1.05), Color("#a67c52"), "PaleteDespacho", "res://texturas/madeira.png")
	_caixa_mesh(self, Vector3(-9.55, 0.32, 4.35), Vector3(0.62, 0.62, 0.62), COR_PAPELAO, "CaixaDespacho", "res://texturas/papelao.png")
	_caixa_mesh(self, Vector3(-9.55, 0.95, 4.35), Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CaixaDespacho2", "res://texturas/papelao.png")
	_caixa_mesh(self, Vector3(-8.85, 0.32, 4.5), Vector3(0.62, 0.62, 0.62), Color("#b98a5e"))
	retangulos_solidos.append(Rect2(-10.3, 5.3, 1.4, 1.2))
	retangulos_solidos.append(Rect2(-10.0, 3.95, 1.5, 0.95))
	_carregar_modelo("palete-madeira", self, Vector3(-9.6, 0.52, 5.9), 0.16, 4.0)
	_carregar_modelo("palete-madeira", self, Vector3(-6.3, 0, 4.9), 0.16, -6.0)
	_carregar_modelo("caixa-papelao-lacrada", self, Vector3(-6.3, 0.16, 4.9), 0.62, 12.0)
	_carregar_modelo("caixa-papelao-lacrada", self, Vector3(-6.3, 0.78, 4.9), 0.58, -9.0)
	_carregar_modelo("transpalete-manual", self, Vector3(-7.6, 0, 5.6), 1.15, 55.0)
	_carregar_modelo("cone-seguranca", self, Vector3(-6.9, 0, 3.9), 0.55, 0.0)
	_carregar_modelo("cone-seguranca", self, Vector3(-5.6, 0, -3.35), 0.55, 20.0)
	_carregar_modelo("cone-seguranca", self, Vector3(0.75, 0, -3.35), 0.55, -15.0)
	_carregar_modelo("engradado-plastico", self, Vector3(-9.7, 0, 3.3), 0.42, 6.0)
	_sombra_contato(self, 1.8, 1.6, 0.42, Vector3(-9.6, 0, 5.9))
	_sombra_contato(self, 2.0, 1.4, 0.42, Vector3(-9.2, 0, 4.4))
	_sombra_contato(self, 1.7, 1.6, 0.42, Vector3(-6.3, 0, 4.9))
	_sombra_contato(self, 1.3, 1.7, 0.4, Vector3(-7.6, 0, 5.6))

func _montar_empilhadeira() -> void:
	# Empilhadeira de verdade trabalhando no fundo do galpão (ambiente vivo):
	# vai e volta pelo corredor direito levando palete com caixas.
	empilhadeira = Node3D.new()
	empilhadeira.position = Vector3(8.2, 0, -3.0)
	add_child(empilhadeira)
	var corpo := COR_AMARELO
	_caixa_mesh(empilhadeira, Vector3(0, 0.55, 0.25), Vector3(0.95, 0.75, 1.7), corpo)
	_caixa_mesh(empilhadeira, Vector3(0, 1.05, 0.95), Vector3(0.9, 0.55, 0.35), Color("#37474f"))  # contrapeso
	for px in [-0.42, 0.42]:
		for pz in [-0.25, 0.75]:
			_caixa_mesh(empilhadeira, Vector3(px, 1.55, pz), Vector3(0.09, 1.35, 0.09), Color("#263238"))
	_caixa_mesh(empilhadeira, Vector3(0, 2.26, 0.25), Vector3(0.95, 0.09, 1.15), Color("#263238"))  # teto de proteção
	# Operador sentado
	_caixa_mesh(empilhadeira, Vector3(0, 1.25, 0.45), Vector3(0.5, 0.62, 0.34), COR_AZUL)
	_caixa_mesh(empilhadeira, Vector3(0, 1.82, 0.45), Vector3(0.42, 0.42, 0.42), Color("#c68863"))
	_caixa_mesh(empilhadeira, Vector3(0, 2.08, 0.45), Vector3(0.48, 0.12, 0.48), COR_AMARELO)
	# Torre + garfos + palete com caixas na frente
	for px in [-0.4, 0.4]:
		_caixa_mesh(empilhadeira, Vector3(px, 1.5, -0.72), Vector3(0.11, 3.0, 0.11), Color("#37474f"))
	_caixa_mesh(empilhadeira, Vector3(0, 2.95, -0.72), Vector3(0.95, 0.14, 0.12), Color("#37474f"))
	_caixa_mesh(empilhadeira, Vector3(0, 1.15, -0.78), Vector3(0.9, 0.85, 0.07), Color("#546e7a"))
	for px in [-0.3, 0.3]:
		_caixa_mesh(empilhadeira, Vector3(px, 0.78, -1.35), Vector3(0.13, 0.05, 1.25), Color("#78909c"))
	_caixa_mesh(empilhadeira, Vector3(0, 0.88, -1.4), Vector3(1.15, 0.14, 1.1), Color("#a67c52"), "PaleteEmpilhadeira", "res://texturas/madeira.png")
	_caixa_mesh(empilhadeira, Vector3(-0.28, 1.28, -1.4), Vector3(0.55, 0.66, 0.95), COR_PAPELAO, "CaixaEmp", "res://texturas/papelao.png")
	_caixa_mesh(empilhadeira, Vector3(0.3, 1.28, -1.4), Vector3(0.52, 0.66, 0.95), COR_PAPELAO, "CaixaEmp2", "res://texturas/papelao.png")
	_caixa_mesh(empilhadeira, Vector3(0, 1.9, -1.4), Vector3(0.8, 0.55, 0.9), COR_PAPELAO, "CaixaEmp3", "res://texturas/papelao.png")
	for p in [Vector3(-0.48, 0.34, -0.45), Vector3(0.48, 0.34, -0.45), Vector3(-0.44, 0.28, 0.85), Vector3(0.44, 0.28, 0.85)]:
		_cilindro(empilhadeira, p, 0.34 if p.z < 0 else 0.28, 0.22, Color("#1c1c1c"), Vector3(0, 0, 90))
	_esfera(empilhadeira, Vector3(0, 2.42, 0.25), 0.09, COR_LARANJA)  # giroflex
	# Slot GLB: modelo entra no nó animado e esconde o molde (frente do
	# molde é -Z; rot_y 180 assume modelo olhando para +Z — conferir no headset).
	# Claude (02/01/2027): modelo novo, estacionado. Sem operador modelado,
	# ela andando sozinha ficaria estranha; volta a andar com o boneco novo.
	_modelo_sobre_molde("empilhadeira-nova", empilhadeira, Vector3.ZERO, 2.26, 180.0)
	empilhadeira.position = Vector3(8.2, 0, -1.2)
	empilhadeira.rotation_degrees = Vector3(0, 180, 0)
	retangulos_solidos.append(Rect2(7.5, -2.8, 1.4, 3.2))
	_sombra_contato(empilhadeira, 1.6, 3.6, 0.5, Vector3(0, 0, -0.35))


func _montar_funcionario_galpao() -> void:
	# Funcionário do galpão levando mercadoria com transpalete (ambiente).
	funcionario_galpao = Node3D.new()
	funcionario_galpao.position = Vector3(-8.2, 0, 4.8)
	add_child(funcionario_galpao)
	var f := funcionario_galpao
	_caixa_mesh(f, Vector3(-0.14, 0.42, 0), Vector3(0.24, 0.84, 0.28), Color("#37474f"))
	_caixa_mesh(f, Vector3(0.14, 0.42, 0), Vector3(0.24, 0.84, 0.28), Color("#37474f"))
	_caixa_mesh(f, Vector3(0, 1.18, 0), Vector3(0.62, 0.72, 0.34), COR_TEAL)
	_caixa_mesh(f, Vector3(0, 1.2, 0.19), Vector3(0.56, 0.62, 0.04), COR_AMARELO)
	_caixa_mesh(f, Vector3(-0.42, 1.12, 0.18), Vector3(0.2, 0.62, 0.24), COR_TEAL)
	_caixa_mesh(f, Vector3(0.42, 1.12, 0.18), Vector3(0.2, 0.62, 0.24), COR_TEAL)
	_caixa_mesh(f, Vector3(0, 1.86, 0), Vector3(0.52, 0.52, 0.52), Color("#8d5a3b"))
	_caixa_mesh(f, Vector3(0, 2.16, 0), Vector3(0.58, 0.14, 0.58), COR_AMARELO)
	# Transpalete com palete e caixas à frente dele
	_caixa_mesh(f, Vector3(0, 0.16, 1.15), Vector3(1.1, 0.14, 1.05), Color("#a67c52"), "PaleteFunc", "res://texturas/madeira.png")
	_caixa_mesh(f, Vector3(0, 0.58, 1.15), Vector3(0.95, 0.7, 0.9), COR_PAPELAO, "CaixaFunc", "res://texturas/papelao.png")
	_caixa_mesh(f, Vector3(0, 0.35, 0.45), Vector3(0.1, 0.7, 0.1), COR_VERMELHO)
	# Slots GLB ambientes sobre o funcionário animado do galpão (o da missão
	# é o entregador, intocado): corpo e transpalete trocam se houver GLB.
	# Sem GLB, o molde pixelado continua andando igual.
	var malhas_func: Array = []
	_coletar_malhas(f, malhas_func)
	if _carregar_modelo("funcionario-estoque", f, Vector3.ZERO, 1.78, 0.0):
		for mi in malhas_func:
			(mi as MeshInstance3D).visible = false
		_carregar_modelo("transpalete-manual", f, Vector3(0, 0, 1.05), 1.1, 0.0)
		_carregar_modelo("palete-madeira", f, Vector3(0, 0.12, 1.15), 0.15, 0.0)
		_carregar_modelo("caixa-papelao-lacrada", f, Vector3(0, 0.27, 1.15), 0.62, 0.0)
	_sombra_contato(f, 1.4, 2.8, 0.46, Vector3(0, 0, 0.55))


func _placa(texto: String, pos: Vector3, cor: Color, rot_y := 0.0, com_postes := true) -> void:
	# Placa pequena e FIXA na estrutura, sempre visível.
	var no := Node3D.new()
	no.position = pos
	no.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(no)
	_caixa_mesh(no, Vector3(0, 0, -0.03), Vector3(0.85, 0.22, 0.05), cor)
	_rotulo(no, texto, Vector3(0, 0, 0.01), 30, Color.WHITE, false)
	if com_postes:
		for lado in [-0.35, 0.35]:
			_caixa_mesh(no, Vector3(lado, -pos.y / 2.0 - 0.1, -0.05), Vector3(0.05, pos.y, 0.05), Color("#546e7a"))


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
	# Portas do baú FECHADAS no início (ele pediu: caminhão fechado);
	# abrem quando o caminhão encosta na doca.
	porta_bau_esq = Node3D.new()
	porta_bau_esq.position = Vector3(-1.12, 1.55, 1.78)
	t.add_child(porta_bau_esq)
	_caixa_mesh(porta_bau_esq, Vector3(0.56, 0, 0), Vector3(1.12, 2.05, 0.08), COR_AZUL)
	_caixa_mesh(porta_bau_esq, Vector3(0.56, 0.55, 0.06), Vector3(0.8, 0.5, 0.03), Color.WHITE)
	porta_bau_dir = Node3D.new()
	porta_bau_dir.position = Vector3(1.12, 1.55, 1.78)
	t.add_child(porta_bau_dir)
	_caixa_mesh(porta_bau_dir, Vector3(-0.56, 0, 0), Vector3(1.12, 2.05, 0.08), COR_AZUL)
	_caixa_mesh(porta_bau_dir, Vector3(-0.56, 0.55, 0.06), Vector3(0.8, 0.5, 0.03), Color.WHITE)
	# Cabine
	_caixa_mesh(t, Vector3(0, 1.0, -2.2), Vector3(2.0, 1.5, 1.4), COR_AZUL)
	_caixa_mesh(t, Vector3(0, 1.55, -2.85), Vector3(1.8, 0.6, 0.1), Color("#9fb6c2"))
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
	# Haste externa grande com a placa RECEBIMENTO (fora da frente do
	# portão — a placa na frente da cancela não fazia sentido, fala dele)
	var haste := Node3D.new()
	haste.position = Vector3(-5.9, 0, -6.7)
	add_child(haste)
	_cilindro(haste, Vector3(0, 1.9, 0), 0.09, 3.8, Color("#546e7a"))
	_caixa_mesh(haste, Vector3(0.55, 3.55, 0), Vector3(2.3, 0.62, 0.09), COR_AZUL)
	_rotulo(haste, "RECEBIMENTO", Vector3(0.55, 3.55, 0.08), 72, Color.WHITE, false)
	_sombra_contato(t, 3.0, 6.6, 0.5, Vector3(0, 0, -0.45))
	_trocar_caminhao_doca(t)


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
	_rotulo(poste, "AUTORIZAR\nENTRADA", Vector3(0, 1.58, 0.1), 34, Color("#ffe082"), false)
	alavanca = Node3D.new()
	alavanca.position = Vector3(-0.16, 1.12, 0.12)
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	poste.add_child(alavanca)
	_caixa_mesh(alavanca, Vector3(0, 0.17, 0), Vector3(0.05, 0.36, 0.05), Color("#b0bec5"))
	_esfera(alavanca, Vector3(0, 0.38, 0), 0.075, COR_VERMELHO)
	var botao_verde := _cilindro(poste, Vector3(0.16, 1.18, 0.12), 0.11, 0.07, COR_VERDE, Vector3(90, 0, 0))
	botao_verde.name = "BotaoAutorizar"
	_area_interativa(poste, Vector3(0, 1.22, 0.1), Vector3(0.75, 0.75, 0.45), "autorizar", "autorizar")
	# Slot GLB da cancela (gabinete ao lado do poste; o braço animado fica)
	_carregar_modelo("cancela-portaria", self, Vector3(-5.35, 0, -6.4), 1.15, 90.0)


func _montar_entregador() -> void:
	# Entregador em blocos pixelados, com braços/pernas articulados p/ andar.
	var e := Node3D.new()
	entregador = e
	e.position = Vector3(-1.7, 0, -7.1)
	add_child(e)
	var pele := Color("#8d5a3b")
	var uniforme := COR_LARANJA
	var calca := Color("#263238")
	ent_partes = {"uniforme": [], "bone": [], "pele": [], "calca": []}
	ent_perna_esq = Node3D.new()
	ent_perna_esq.position = Vector3(-0.15, 0.88, 0)
	e.add_child(ent_perna_esq)
	ent_partes["calca"].append(_caixa_mesh(ent_perna_esq, Vector3(0, -0.4, 0), Vector3(0.24, 0.8, 0.28), calca))
	_caixa_mesh(ent_perna_esq, Vector3(0, -0.84, 0.05), Vector3(0.26, 0.1, 0.4), Color("#111111"))
	ent_perna_dir = Node3D.new()
	ent_perna_dir.position = Vector3(0.15, 0.88, 0)
	e.add_child(ent_perna_dir)
	ent_partes["calca"].append(_caixa_mesh(ent_perna_dir, Vector3(0, -0.4, 0), Vector3(0.24, 0.8, 0.28), calca))
	_caixa_mesh(ent_perna_dir, Vector3(0, -0.84, 0.05), Vector3(0.26, 0.1, 0.4), Color("#111111"))
	ent_partes["uniforme"].append(_caixa_mesh(e, Vector3(0, 1.22, 0), Vector3(0.64, 0.7, 0.36), uniforme))
	_caixa_mesh(e, Vector3(0, 1.3, 0.2), Vector3(0.5, 0.34, 0.03), Color.WHITE)
	rotulo_entregador_empresa = _rotulo(e, "ENTREGA\nRÁPIDA", Vector3(0, 1.3, 0.24), 34, COR_AZUL, false)
	ent_braco_esq = Node3D.new()
	ent_braco_esq.position = Vector3(-0.44, 1.5, 0)
	e.add_child(ent_braco_esq)
	ent_partes["uniforme"].append(_caixa_mesh(ent_braco_esq, Vector3(0, -0.3, 0), Vector3(0.22, 0.62, 0.26), uniforme))
	ent_partes["pele"].append(_caixa_mesh(ent_braco_esq, Vector3(0, -0.68, 0), Vector3(0.2, 0.18, 0.24), pele))
	ent_braco_dir = Node3D.new()
	ent_braco_dir.position = Vector3(0.44, 1.5, 0)
	e.add_child(ent_braco_dir)
	ent_partes["uniforme"].append(_caixa_mesh(ent_braco_dir, Vector3(0, -0.3, 0), Vector3(0.22, 0.62, 0.26), uniforme))
	ent_partes["pele"].append(_caixa_mesh(ent_braco_dir, Vector3(0, -0.68, 0), Vector3(0.2, 0.18, 0.24), pele))
	# Prancheta com a nota fiscal na mão direita (ele entrega de verdade)
	prancheta_entregador = Node3D.new()
	prancheta_entregador.position = Vector3(0, -0.72, 0.2)
	ent_braco_dir.add_child(prancheta_entregador)
	_caixa_mesh(prancheta_entregador, Vector3.ZERO, Vector3(0.36, 0.48, 0.04), Color("#8a6238"))
	_caixa_mesh(prancheta_entregador, Vector3(0, 0, 0.04), Vector3(0.3, 0.42, 0.02), Color.WHITE)
	ent_partes["pele"].append(_caixa_mesh(e, Vector3(0, 1.86, 0), Vector3(0.52, 0.52, 0.52), pele))
	_caixa_mesh(e, Vector3(-0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(e, Vector3(0.12, 1.9, 0.27), Vector3(0.09, 0.12, 0.02), Color("#10222e"))
	_caixa_mesh(e, Vector3(0, 1.7, 0.27), Vector3(0.2, 0.05, 0.02), Color("#4a2c17"))
	ent_partes["bone"].append(_caixa_mesh(e, Vector3(0, 2.16, 0), Vector3(0.58, 0.14, 0.58), COR_AZUL))
	ent_partes["bone"].append(_caixa_mesh(e, Vector3(0, 2.08, 0.42), Vector3(0.5, 0.05, 0.3), COR_AZUL))
	_area_interativa(e, Vector3(0, 1.15, 0), Vector3(0.9, 2.1, 0.75), "entregador", "entregador")
	rotulo_dialogo = _rotulo(self, "", Vector3(-1.15, 2.6, -2.3), 26, Color("#fff3b0"))
	_sombra_contato(e, 0.95, 0.95, 0.45)


func _montar_mesa_conferencia() -> void:
	var m := Node3D.new()
	m.position = Vector3(0, 0, -1.5)
	add_child(m)
	_caixa_mesh(m, Vector3(0, 0.88, 0), Vector3(2.3, 0.09, 1.25), COR_TEAL)
	for p in [Vector3(-1.05, 0.44, -0.52), Vector3(1.05, 0.44, -0.52), Vector3(-1.05, 0.44, 0.52), Vector3(1.05, 0.44, 0.52)]:
		_caixa_mesh(m, p, Vector3(0.09, 0.88, 0.09), Color("#5a6b7a"))
	# Claude (02/01/2027): mesa do kit, no lugar da que tinha textura rasgada.
	# Mais funda (x1,35) para caber as duas fileiras de caixas do jogo.
	var modelo_mesa := _modelo_sobre_molde("mesa-conferencia-nova", m, Vector3.ZERO, 0.925, 0.0)
	if modelo_mesa:
		modelo_mesa.scale = Vector3(1, 1, 1.35)
	_sombra_contato(m, 2.8, 1.8, 0.4)
	# Prancheta com a nota fiscal
	var prancheta := Node3D.new()
	prancheta_mesa = prancheta
	prancheta.visible = false
	prancheta.position = Vector3(0.75, 0.98, 0.25)
	prancheta.rotation_degrees = Vector3(-55, -15, 0)
	m.add_child(prancheta)
	_caixa_mesh(prancheta, Vector3.ZERO, Vector3(0.42, 0.56, 0.03), Color.WHITE)
	_rotulo(prancheta, "NOTA\nFISCAL", Vector3(0, 0, 0.02), 36, Color("#10222e"), false)
	_area_interativa(prancheta, Vector3.ZERO, Vector3(0.6, 0.75, 0.3), "nota", "nota")


func _montar_zona_divergencia() -> void:
	var z := Node3D.new()
	z.position = Vector3(-3.1, 0, -0.4)
	add_child(z)
	_caixa_mesh(z, Vector3(0, 0.09, 0), Vector3(1.5, 0.18, 1.5), Color("#8a6238"), "Palete", "res://texturas/madeira.png")
	_caixa_mesh(z, Vector3(0, 0.02, 0), Vector3(1.7, 0.04, 1.7), COR_VERMELHO)
	_carregar_modelo("palete-madeira", z, Vector3(0, 0.04, 0), 0.16, 3.0)
	_carregar_modelo("cone-seguranca", self, Vector3(-4.15, 0, 0.45), 0.55, 0.0)
	_placa("DIVERGÊNCIAS", Vector3(-3.1, 1.15, -1.25), COR_VERMELHO)  # baixa, para não tampar o quadro
	_sombra_contato(z, 2.1, 2.1, 0.42, Vector3(0, 0.055, 0))


func _montar_terminal() -> void:
	var t := Node3D.new()
	t.position = Vector3(2.5, 0, -1.9)
	t.rotation_degrees = Vector3(0, -18, 0)
	add_child(t)
	_caixa_mesh(t, Vector3(0, 0.55, 0), Vector3(0.85, 1.1, 0.55), Color("#5a6b7a"))
	_sombra_contato(t, 1.4, 1.2, 0.4)
	var tela := Node3D.new()
	tela_terminal = tela
	tela.position = Vector3(0, 1.45, 0.1)
	tela.rotation_degrees = Vector3(-12, 0, 0)
	t.add_child(tela)
	_caixa_mesh(tela, Vector3.ZERO, Vector3(1.05, 0.72, 0.06), COR_PAINEL)
	_rotulo(tela, "SISTEMA", Vector3(0, 0, 0.06), 46, Color("#35c4ff"), false)
	_area_interativa(tela, Vector3.ZERO, Vector3(1.2, 0.9, 0.35), "terminal", "terminal")


func _montar_prateleiras() -> void:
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
		_rotulo(base, produto["nome"], Vector3(x, 1.745, 0.335), 40, Color.WHITE)  # na altura dos olhos
		# Posição mundial do vão (para encaixe da caixa)
		var local := Vector3(x, 0.78, 0.05)
		prateleiras[produto["nome"]] = base.to_global(local)
	_modelo_sobre_molde("prateleira-missao", base, Vector3.ZERO, 2.35, 0.0)
	_sombra_contato(base, 5.3, 1.2, 0.36)


# ---------------------------------------------------------------- menu panorâmico
# Vista de drone da frente da empresa Itaplayse (v2.8): fachada grande
# laranja vibrante (pegada de marketplace, marca própria, sem copiar
# logo), letreiro ITAPLAYSE, 5 docas com caminhões alinhados e 2-3
# caminhões animados entrando/saindo/dando ré em loop. Orçamento Quest:
# no máximo 3 GLBs de caminhão no menu (2 parados + 1 animado) e o resto
# molde procedural barato. Tudo num nó só (fachada_menu), visível apenas
# no menu/pergunta do tutorial; na missão some e o galpão assume.
func _rotulo_fachada(texto: String, pos: Vector3, tamanho: int, cor: Color) -> Label3D:
	var l := _rotulo(fachada_menu, texto, pos, tamanho, cor, false)
	l.rotation_degrees = Vector3(0, 180, 0)  # frente virada p/ o drone (-Z)
	l.outline_size = 0
	return l


func _caminhao_visual(pai: Node, cor_cabine: Color) -> Node3D:
	# Claude (01/01/2027): caminhão modelado, no lugar do que aparecia
	# amassado no vídeo. Sem o arquivo, entra o molde em blocos.
	var modelo := _carregar_modelo("caminhao-bau-novo", pai, Vector3.ZERO, 3.25)
	if modelo == null:
		return _caminhao_molde(pai, cor_cabine)
	var malhas: Array = []
	_coletar_malhas(modelo, malhas)
	for mi in malhas:
		var malha := (mi as MeshInstance3D).mesh
		for i in range(malha.get_surface_count()):
			var mat := malha.surface_get_material(i)
			if mat is StandardMaterial3D and mat.resource_name == "Pintura":
				var pintura := mat.duplicate() as StandardMaterial3D
				pintura.albedo_color = cor_cabine
				(mi as MeshInstance3D).set_surface_override_material(i, pintura)
	_sombra_contato(modelo, 3.2, 8.0, 0.48)
	return modelo


func _trocar_caminhao_doca(t: Node3D) -> void:
	# Claude (01/01/2027): põe o caminhão modelado no nó da missão. As
	# portas continuam as do jogo, porque são elas que abrem na doca.
	var caminho := "res://modelos/caminhao-doca.glb"
	if not ResourceLoader.exists(caminho):
		return
	var recurso: Resource = load(caminho)
	if not (recurso is PackedScene):
		return
	for filho in t.get_children():
		if filho != porta_bau_esq and filho != porta_bau_dir:
			(filho as Node3D).visible = false
	var modelo: Node3D = (recurso as PackedScene).instantiate()
	modelo.rotation_degrees = Vector3(0, 180, 0)
	modelo.position = Vector3(0, 0, -1.92)  # traseira no mesmo lugar de antes
	t.add_child(modelo)
	_sombra_contato(t, 3.2, 7.6, 0.45, Vector3(0, 0, -1.6))
	for porta in [porta_bau_esq, porta_bau_dir]:
		(porta as Node3D).position.y = 1.82
		(porta as Node3D).scale.y = 0.86
		var folha := (porta as Node3D).get_child(0) as MeshInstance3D
		(folha.mesh as BoxMesh).material = _material(COR_BAU)
		((porta as Node3D).get_child(1) as Node3D).visible = false
	rodas.clear()
	var malhas: Array = []
	_coletar_malhas(modelo, malhas)
	for mi in malhas:
		if str((mi as Node).name).begins_with("Roda"):
			rodas.append(mi)


func _caminhao_molde(pai: Node, cor_cabine: Color) -> Node3D:
	# Molde procedural de caminhão baú, frente para +Z (mesma convenção
	# assumida dos GLBs): cabine colorida na frente, baú branco atrás.
	var t := Node3D.new()
	pai.add_child(t)
	_caixa_mesh(t, Vector3(0, 1.78, -1.1), Vector3(2.3, 2.9, 4.6), COR_BAU)            # baú
	_caixa_mesh(t, Vector3(0, 3.28, -1.1), Vector3(2.36, 0.12, 4.66), Color("#b8bec2"))  # teto
	_caixa_mesh(t, Vector3(0, 0.42, -0.2), Vector3(2.1, 0.35, 6.6), Color("#37474f"))  # chassi
	_caixa_mesh(t, Vector3(-0.58, 1.78, -3.42), Vector3(1.1, 2.7, 0.06), Color("#c2c8cc"))  # portas traseiras
	_caixa_mesh(t, Vector3(0.58, 1.78, -3.42), Vector3(1.1, 2.7, 0.06), Color("#c2c8cc"))
	_caixa_mesh(t, Vector3(0, 0.72, -3.44), Vector3(2.2, 0.16, 0.05), COR_VERMELHO)    # faixa refletiva
	_caixa_mesh(t, Vector3(0, 1.35, 2.35), Vector3(2.15, 1.9, 1.9), cor_cabine)       # cabine
	_caixa_mesh(t, Vector3(0, 1.85, 3.32), Vector3(1.9, 0.75, 0.08), Color("#9fb6c2")) # para-brisa
	_caixa_mesh(t, Vector3(0, 0.55, 3.34), Vector3(2.2, 0.4, 0.1), Color("#263238"))   # para-choque
	_caixa_mesh(t, Vector3(-0.8, 0.95, 3.34), Vector3(0.42, 0.22, 0.06), Color("#fff59d"))  # faróis
	_caixa_mesh(t, Vector3(0.8, 0.95, 3.34), Vector3(0.42, 0.22, 0.06), Color("#fff59d"))
	for p in [Vector3(-1.02, 0.48, 2.35), Vector3(1.02, 0.48, 2.35),
			Vector3(-1.02, 0.48, -1.9), Vector3(1.02, 0.48, -1.9),
			Vector3(-1.02, 0.48, -2.85), Vector3(1.02, 0.48, -2.85)]:
		_cilindro(t, p, 0.48, 0.32, Color("#1c1c1c"), Vector3(0, 0, 90))
	for lado in [-1.17, 1.17]:
		var marca := _rotulo(t, "ITAPLAYSE", Vector3(lado, 2.15, -1.1), 170, Color("#c96a35"), false)
		marca.rotation_degrees = Vector3(0, 90 if lado > 0 else -90, 0)
		marca.outline_size = 0
	_sombra_contato(t, 3.2, 7.4, 0.48, Vector3(0, 0, -0.2))
	return t


func _pessoa_menu(cor_camisa: Color, cor_pele: Color, centro_x: float, z: float, alcance: float, fase: float) -> void:
	var p := Node3D.new()
	fachada_menu.add_child(p)
	var perna_esq := Node3D.new()
	perna_esq.position = Vector3(-0.14, 0.86, 0)
	p.add_child(perna_esq)
	_caixa_mesh(perna_esq, Vector3(0, -0.4, 0), Vector3(0.23, 0.8, 0.27), Color("#37474f"))
	var perna_dir := Node3D.new()
	perna_dir.position = Vector3(0.14, 0.86, 0)
	p.add_child(perna_dir)
	_caixa_mesh(perna_dir, Vector3(0, -0.4, 0), Vector3(0.23, 0.8, 0.27), Color("#37474f"))
	_caixa_mesh(p, Vector3(0, 1.2, 0), Vector3(0.6, 0.7, 0.34), cor_camisa)
	_caixa_mesh(p, Vector3(0, 1.22, 0.19), Vector3(0.52, 0.55, 0.04), COR_AMARELO)  # colete
	_caixa_mesh(p, Vector3(-0.42, 1.14, 0), Vector3(0.2, 0.62, 0.24), cor_camisa)
	_caixa_mesh(p, Vector3(0.42, 1.14, 0), Vector3(0.2, 0.62, 0.24), cor_camisa)
	_caixa_mesh(p, Vector3(0, 1.84, 0), Vector3(0.5, 0.5, 0.5), cor_pele)
	_caixa_mesh(p, Vector3(0, 2.14, 0), Vector3(0.56, 0.13, 0.56), COR_AMARELO)  # capacete
	_sombra_contato(p, 0.9, 0.9, 0.42)
	pessoas_menu.append({"no": p, "perna_esq": perna_esq, "perna_dir": perna_dir,
		"centro_x": centro_x, "z": z, "alcance": alcance, "fase": fase})


func _montar_fachada_menu() -> void:
	fachada_menu = Node3D.new()
	fachada_menu.name = "FachadaMenu"
	add_child(fachada_menu)
	var laranja := Color("#c96a35")  # identidade dessaturada (Fase 1)
	var laranja_escuro := Color("#a8552c")
	# Pátio de manobra + rua + gramados laterais (cores vibrantes)
	# 1 cm acima do piso do galpão: na mesma altura, os dois piscavam em listras
	_caixa_mesh(fachada_menu, Vector3(0, -0.03, -19.0), Vector3(46, 0.08, 30), Color("#454f59"), "PatioMenu", "res://texturas/asfalto.png", Vector3(7, 5, 1))
	_caixa_mesh(fachada_menu, Vector3(-31, -0.03, -19.0), Vector3(16, 0.07, 30), Color("#5a7a52"))
	_caixa_mesh(fachada_menu, Vector3(31, -0.03, -19.0), Vector3(16, 0.07, 30), Color("#5a7a52"))
	_caixa_mesh(fachada_menu, Vector3(0, 0.005, -30.5), Vector3(64, 0.03, 5.2), Color("#2e343b"), "RuaMenu", "res://texturas/asfalto.png", Vector3(10, 1, 1))  # rua
	for i in range(11):
		_caixa_mesh(fachada_menu, Vector3(-25.0 + float(i) * 5.0, 0.03, -30.5), Vector3(2.4, 0.02, 0.22), COR_AMARELO)
	# Corpo principal da fachada (cobre a frente do galpão só no menu)
	_caixa_mesh(fachada_menu, Vector3(0, 4.25, -4.7), Vector3(27, 8.5, 0.5), laranja, "FachadaMenuCorpo", "res://texturas/fachada.png", Vector3(5, 1, 1))  # só U, V=altura
	_caixa_mesh(fachada_menu, Vector3(0, 0.45, -4.98), Vector3(27, 0.9, 0.08), laranja_escuro)  # rodapé
	_caixa_mesh(fachada_menu, Vector3(0, 8.68, -4.7), Vector3(28.2, 0.36, 2.4), Color("#37474f"))  # platibanda/telhado
	_caixa_mesh(fachada_menu, Vector3(-15.6, 3.0, -6.6), Vector3(4.4, 6.0, 8.6), laranja_escuro, "AlaMenuE", "res://texturas/fachada.png", Vector3(2, 1, 1))  # alas laterais
	_caixa_mesh(fachada_menu, Vector3(15.6, 3.0, -6.6), Vector3(4.4, 6.0, 8.6), laranja_escuro, "AlaMenuD", "res://texturas/fachada.png", Vector3(2, 1, 1))
	_caixa_mesh(fachada_menu, Vector3(-15.6, 6.15, -6.6), Vector3(5.0, 0.3, 9.2), Color("#37474f"))
	_caixa_mesh(fachada_menu, Vector3(15.6, 6.15, -6.6), Vector3(5.0, 0.3, 9.2), Color("#37474f"))
	# Claude (02/01/2027): letreiro, portas e números estavam atrás da
	# parede, por isso a fachada aparecia lisa. Agora ficam na frente dela.
	# Faixa branca do letreiro + marca própria (losango com "play")
	_caixa_mesh(fachada_menu, Vector3(0, 7.45, -4.98), Vector3(27, 1.75, 0.1), Color.WHITE)
	var losango := _caixa_mesh(fachada_menu, Vector3(-6.9, 7.45, -5.06), Vector3(1.05, 1.05, 0.1), laranja)
	losango.rotation_degrees = Vector3(0, 0, 45)
	_rotulo_fachada("▶", Vector3(-6.9, 7.45, -5.14), 340, Color.WHITE)
	_rotulo_fachada("ITAPLAYSE", Vector3(0.7, 7.45, -5.06), 780, laranja)
	_rotulo_fachada("CENTRO DE DISTRIBUIÇÃO  •  ITAPERUNA – RJ", Vector3(0, 6.28, -5.02), 120, Color.WHITE)
	# Janelas envidraçadas nas laterais da fachada
	for wx in [-12.2, -10.4, -8.6, 8.6, 10.4, 12.2]:
		_caixa_mesh(fachada_menu, Vector3(wx, 5.45, -5.00), Vector3(1.5, 0.95, 0.08), Color("#9fb6c2"))
	# Banners verticais coloridos nas pontas
	for dados_banner in [[-13.1, COR_TEAL], [13.1, COR_AMARELO]]:
		_cilindro(fachada_menu, Vector3(dados_banner[0], 3.4, -5.6), 0.06, 6.8, Color("#546e7a"))
		_caixa_mesh(fachada_menu, Vector3(dados_banner[0], 5.1, -5.6), Vector3(0.85, 3.4, 0.06), dados_banner[1])
	# 5 docas numeradas com marquise, porta de enrolar e guias no pátio
	for i in range(5):
		var x := -10.0 + float(i) * 5.0
		_caixa_mesh(fachada_menu, Vector3(x, 2.1, -5.00), Vector3(3.5, 4.2, 0.16), Color("#1c262e"))  # abertura
		for j in range(4):  # réguas da porta semiaberta
			_caixa_mesh(fachada_menu, Vector3(x, 3.95 - float(j) * 0.2, -5.10), Vector3(3.4, 0.16, 0.05), Color("#90a4ae"))
		_caixa_mesh(fachada_menu, Vector3(x, 3.12, -5.10), Vector3(3.4, 0.14, 0.06), COR_AMARELO)
		for px in [-1.85, 1.85]:
			_caixa_mesh(fachada_menu, Vector3(x + px, 2.1, -5.08), Vector3(0.24, 4.2, 0.14), Color.WHITE)
			_caixa_mesh(fachada_menu, Vector3(x + px, 0.5, -5.15), Vector3(0.34, 1.0, 0.2), Color("#263238"))  # batente
		var marquise := _caixa_mesh(fachada_menu, Vector3(x, 4.55, -5.25), Vector3(4.1, 0.16, 1.7), laranja_escuro)
		marquise.rotation_degrees = Vector3(-9, 0, 0)
		_rotulo_fachada("DOCA 0" + str(i + 1), Vector3(x, 4.98, -5.04), 105, Color.WHITE)
		for gx in [-1.45, 1.45]:  # guias de ré no pátio
			_caixa_mesh(fachada_menu, Vector3(x + gx, 0.015, -8.6), Vector3(0.16, 0.025, 7.6), Color.WHITE)
		for j in range(4):  # faixa zebrada na boca da doca
			_caixa_mesh(fachada_menu, Vector3(x - 1.35 + float(j) * 0.9, 0.015, -5.45), Vector3(0.88, 0.025, 0.34),
				COR_AMARELO if j % 2 == 0 else Color("#263238"))
	# Caminhões alinhados nas docas: GLB nas pontas + molde no meio-esquerda
	for pos_glb in [Vector3(-10, 0, -9.15), Vector3(10, 0, -9.15)]:
		var parado := _caminhao_visual(fachada_menu, COR_BAU)
		parado.position = pos_glb
		parado.rotation_degrees = Vector3(0, 180, 0)
	var molde_parado := _caminhao_visual(fachada_menu, COR_TEAL)
	molde_parado.position = Vector3(-5, 0, -9.15)
	molde_parado.rotation_degrees = Vector3(0, 180, 0)
	# Caminhão GLB animado: entra, dá ré na doca central, sai (loop 30 s).
	# Se o GLB não carregar, entra um molde no lugar (nunca fica vazio).
	var animado_glb := _caminhao_visual(fachada_menu, laranja)
	caminhoes_menu.append({"no": animado_glb, "duracao": 30.0, "desloc": 0.0, "chaves": [
		[0.0, Vector3(-24, 0, -17), 90.0], [6.0, Vector3(-6, 0, -17), 90.0],
		[8.5, Vector3(0, 0, -15.5), 90.0], [10.5, Vector3(0, 0, -13.8), 180.0],
		[14.5, Vector3(0, 0, -9.15), 180.0], [19.0, Vector3(0, 0, -9.15), 180.0],
		[22.5, Vector3(0, 0, -14.2), 180.0], [24.5, Vector3(7, 0, -16.5), 90.0],
		[30.0, Vector3(24, 0, -16.5), 90.0]]})
	# Molde animado: sai da doca 04, circula e volta de ré (loop 26 s)
	var molde_animado := _caminhao_visual(fachada_menu, COR_AZUL)
	caminhoes_menu.append({"no": molde_animado, "duracao": 26.0, "desloc": 7.0, "chaves": [
		[0.0, Vector3(5, 0, -9.15), 180.0], [4.0, Vector3(5, 0, -9.15), 180.0],
		[7.5, Vector3(5, 0, -14.2), 180.0], [9.5, Vector3(10, 0, -16.5), 90.0],
		[14.0, Vector3(24, 0, -16.5), 90.0], [14.6, Vector3(-24, 0, -20.5), 90.0],
		[20.0, Vector3(-3, 0, -20.5), 90.0], [22.0, Vector3(3.5, 0, -15.0), 150.0],
		[24.0, Vector3(5, 0, -13.6), 180.0], [26.0, Vector3(5, 0, -9.15), 180.0]]})
	# Molde de passagem pela rua do pátio (loop 22 s, sentido contrário)
	var molde_rua := _caminhao_visual(fachada_menu, Color("#6b5a7a"))
	caminhoes_menu.append({"no": molde_rua, "duracao": 22.0, "desloc": 3.0, "chaves": [
		[0.0, Vector3(25, 0, -23.5), -90.0], [22.0, Vector3(-25, 0, -23.5), -90.0]]})
	# Empilhadeira ambiente do pátio (molde) indo e voltando com palete
	empilhadeira_menu = Node3D.new()
	fachada_menu.add_child(empilhadeira_menu)
	_caixa_mesh(empilhadeira_menu, Vector3(0, 0.55, 0.25), Vector3(0.95, 0.75, 1.7), COR_AMARELO)
	for px in [-0.42, 0.42]:
		for pz in [-0.25, 0.75]:
			_caixa_mesh(empilhadeira_menu, Vector3(px, 1.55, pz), Vector3(0.09, 1.35, 0.09), Color("#263238"))
	_caixa_mesh(empilhadeira_menu, Vector3(0, 2.26, 0.25), Vector3(0.95, 0.09, 1.15), Color("#263238"))
	_caixa_mesh(empilhadeira_menu, Vector3(0, 1.25, 0.45), Vector3(0.5, 0.62, 0.34), COR_AZUL)
	_caixa_mesh(empilhadeira_menu, Vector3(0, 1.82, 0.45), Vector3(0.42, 0.42, 0.42), Color("#c68863"))
	for px in [-0.4, 0.4]:
		_caixa_mesh(empilhadeira_menu, Vector3(px, 1.5, -0.72), Vector3(0.11, 3.0, 0.11), Color("#37474f"))
	_caixa_mesh(empilhadeira_menu, Vector3(0, 0.85, -1.4), Vector3(1.15, 0.14, 1.1), Color("#a67c52"))
	_caixa_mesh(empilhadeira_menu, Vector3(0, 1.3, -1.4), Vector3(0.95, 0.75, 0.95), COR_PAPELAO, "CaixaEmpMenu", "res://texturas/papelao.png")
	for p in [Vector3(-0.48, 0.34, -0.45), Vector3(0.48, 0.34, -0.45), Vector3(-0.44, 0.28, 0.85), Vector3(0.44, 0.28, 0.85)]:
		_cilindro(empilhadeira_menu, p, 0.34 if p.z < 0 else 0.28, 0.22, Color("#1c1c1c"), Vector3(0, 0, 90))
	_modelo_sobre_molde("empilhadeira-nova", empilhadeira_menu, Vector3.ZERO, 2.26, 180.0)
	empilhadeira_menu.position = Vector3(-7.5, 0, -9.3)
	_sombra_contato(empilhadeira_menu, 1.6, 3.4, 0.48, Vector3(0, 0, -0.35))
	# Pessoas ambientes caminhando na calçada do pátio
	_pessoa_menu(COR_TEAL, Color("#8d5a3b"), -6.0, -12.6, 5.0, 0.0)
	_pessoa_menu(COR_LARANJA, Color("#e0ac82"), 6.5, -12.6, 4.5, 2.4)
	_pessoa_menu(COR_AZUL, Color("#5b3a29"), 0.0, -21.8, 9.0, 4.1)
	# Cones, paletes e caixas coloridas espalhados pelo pátio
	for pos_cone in [Vector3(-12.5, 0, -13), Vector3(-2.5, 0, -13), Vector3(7.5, 0, -13), Vector3(12.5, 0, -13), Vector3(-7.5, 0, -18.5), Vector3(2.5, 0, -18.5)]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.24
		cm.height = 0.68
		cm.radial_segments = 12
		cm.material = _material(laranja)
		cone.mesh = cm
		cone.position = pos_cone + Vector3(0, 0.34, 0)
		fachada_menu.add_child(cone)
	for dados_pilha in [[Vector3(-13.2, 0, -7.5), COR_PAPELAO], [Vector3(13.2, 0, -7.5), Color("#b98a5e")], [Vector3(-13.2, 0, -10.5), Color("#8a6238")]]:
		_caixa_mesh(fachada_menu, dados_pilha[0] + Vector3(0, 0.09, 0), Vector3(1.3, 0.16, 1.1), Color("#a67c52"))
		_caixa_mesh(fachada_menu, dados_pilha[0] + Vector3(0, 0.5, 0), Vector3(0.85, 0.68, 0.85), dados_pilha[1], "CaixaPatio", "res://texturas/papelao.png")
		_caixa_mesh(fachada_menu, dados_pilha[0] + Vector3(0.1, 1.12, 0), Vector3(0.7, 0.56, 0.7), dados_pilha[1], "CaixaPatio2", "res://texturas/papelao.png")
		_sombra_contato(fachada_menu, 1.8, 1.6, 0.44, dados_pilha[0])
	# Árvores, postes e nuvens (céu vivo, tudo molde leve)
	for pos_arvore in [Vector3(-19, 0, -12), Vector3(19, 0, -12), Vector3(-21, 0, -22), Vector3(21, 0, -22), Vector3(-17.5, 0, -27), Vector3(17.5, 0, -27)]:
		_cilindro(fachada_menu, pos_arvore + Vector3(0, 1.1, 0), 0.16, 2.2, Color("#6d4c2f"))
		_esfera(fachada_menu, pos_arvore + Vector3(0, 3.1, 0), 1.55, Color("#4a6b4a"))
		_esfera(fachada_menu, pos_arvore + Vector3(0.9, 2.5, 0.3), 1.0, Color("#5d7f57"))
	for px in [-14.0, 14.0]:
		_cilindro(fachada_menu, Vector3(px, 3.2, -15.5), 0.07, 6.4, Color("#546e7a"))
		_esfera(fachada_menu, Vector3(px, 6.55, -15.5), 0.22, Color("#fff59d"))
	for dados_nuvem in [[Vector3(-16, 17.5, -6), 2.6], [Vector3(4, 19.5, 2), 3.4], [Vector3(18, 16.5, -10), 2.2], [Vector3(-4, 21, 8), 3.0]]:
		var nuvem := _esfera(fachada_menu, dados_nuvem[0], dados_nuvem[1], Color("#cfd6da"))
		nuvem.scale = Vector3(1.9, 0.42, 1.0)
		var nuvem2 := _esfera(fachada_menu, dados_nuvem[0] + Vector3(dados_nuvem[1] * 0.9, 0.3, 0), dados_nuvem[1] * 0.65, Color("#cfd6da"))
		nuvem2.scale = Vector3(1.7, 0.45, 1.0)


func _atualizar_menu_panoramico() -> void:
	# Anima caminhões/pessoas/empilhadeira do menu (só com a fachada visível)
	if fachada_menu == null or not fachada_menu.visible:
		return
	for dados in caminhoes_menu:
		var no: Node3D = dados["no"]
		var duracao: float = dados["duracao"]
		var t := fmod(tempo_anim + float(dados["desloc"]), duracao)
		var chaves: Array = dados["chaves"]
		for i in range(chaves.size() - 1):
			var a: Array = chaves[i]
			var b: Array = chaves[i + 1]
			if t >= float(a[0]) and t <= float(b[0]):
				var u := 0.0
				if float(b[0]) > float(a[0]):
					u = (t - float(a[0])) / (float(b[0]) - float(a[0]))
				u = u * u * (3.0 - 2.0 * u)  # smoothstep: arranca/freia suave
				no.position = (a[1] as Vector3).lerp(b[1], u)
				var diferenca := wrapf(float(b[2]) - float(a[2]), -180.0, 180.0)
				no.rotation_degrees = Vector3(0, float(a[2]) + diferenca * u, 0)
				break
	for dados in pessoas_menu:
		var p: Node3D = dados["no"]
		var fase: float = dados["fase"]
		var x: float = dados["centro_x"] + sin(tempo_anim * 0.22 + fase) * float(dados["alcance"])
		p.position = Vector3(x, absf(sin(tempo_anim * 6.5 + fase)) * 0.04, dados["z"])
		p.rotation_degrees = Vector3(0, 90.0 if cos(tempo_anim * 0.22 + fase) > 0.0 else -90.0, 0)
		var balanco := sin(tempo_anim * 6.5 + fase) * 26.0
		(dados["perna_esq"] as Node3D).rotation_degrees.x = balanco
		(dados["perna_dir"] as Node3D).rotation_degrees.x = -balanco


func _montar_menu_objetos() -> void:
	# Menu interativo no mundo: objetos do estoque para apontar e clicar.
	# Caixa grande JOGAR sobre palete
	var jogar := Node3D.new()
	jogar.position = Vector3(-1.55, 0, 0.55)
	jogar.rotation_degrees = Vector3(0, 14, 0)
	add_child(jogar)
	_caixa_mesh(jogar, Vector3(0, 0.09, 0), Vector3(1.05, 0.18, 1.05), Color("#8a6238"), "PaleteMenu", "res://texturas/madeira.png")
	_caixa_mesh(jogar, Vector3(0, 0.62, 0), Vector3(0.85, 0.85, 0.85), COR_PAPELAO, "CaixaJogar", "res://texturas/papelao.png")
	_rotulo(jogar, "▶ JOGAR", Vector3(0, 1.22, 0), 42, Color("#ffe082"))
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
	_rotulo(opc, "⚙ OPÇÕES", Vector3(0, 1.78, 0), 38, Color.WHITE)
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
	menu_objetos = [jogar, apres, opc, tv]
	# (Placas grandes de setor ficam em _montar_cenario.)


func _painel(pos: Vector3, largura: float, altura: float, _alfa := 0.78) -> Node3D:
	# Painel translúcido: a doca animada aparece atrás (sem bloco opaco).
	var p := Node3D.new()
	p.position = pos
	add_child(p)
	var cor := COR_PAINEL
	# Claude (01/01/2027): fundo opaco. No vídeo do teste, painel e botões
	# transparentes se embaralhavam: botão sumia atrás do fundo e a
	# lâmpada do teto aparecia por cima do menu de pausa.
	cor.a = 1.0
	_caixa_mesh(p, Vector3(0, 0, -0.04), Vector3(largura, altura, 0.06), cor)
	return p


func _montar_personagem() -> void:
	# Técnico de logística em blocos, estilo pixelado/Minecraft (leve de propósito).
	personagem = Node3D.new()
	personagem.position = Vector3(3.55, 0, 2.35)
	personagem.rotation_degrees = Vector3(0, -38, 0)
	personagem.scale = Vector3.ONE * 0.92
	add_child(personagem)
	var pele := Color("#c68863")
	var colete := Color("#d3ae4a")
	var camisa := Color("#3d6b9e")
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
	_sombra_contato(personagem, 1.0, 1.0, 0.45)


func _logo_no_painel(painel: Node3D, pos: Vector3, largura: float) -> void:
	var plano := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(largura, largura / 2.8)
	var m := _material_textura("res://texturas/logo-transparente.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = m
	plano.mesh = quad
	plano.position = pos
	painel.add_child(plano)


func _montar_paineis() -> void:
	# Abertura / créditos
	painel_abertura = _painel(Vector3(0, 1.62, 1.0), 2.5, 1.9, 0.42)
	_logo_no_painel(painel_abertura, Vector3(0, 0.55, 0.03), 2.3)
	_rotulo(painel_abertura, "Projeto feito para o Senac Itaperuna\nTécnico em Logística", Vector3(0, -0.02, 0.03), 44, Color("#bfe3ff"), false)
	_rotulo(painel_abertura, "Ideia e liderança: David, aluno Senac\nProdução: Muse", Vector3(0, -0.42, 0.03), 38, Color("#9fd8c9"), false)
	_botao(painel_abertura, "▶  ENTRAR", Vector3(0, -0.76, 0.06), "entrar", COR_VERDE, 1.15)

	# Menu principal flutuante sobre a vista panorâmica da empresa.
	# Sem instruções aqui (elas vivem no tutorial guiado).
	painel_menu = _painel(Vector3(0, 7.2, -23.0), 2.7, 3.15, 0.55)
	_logo_no_painel(painel_menu, Vector3(0, 1.18, 0.03), 2.35)
	_rotulo(painel_menu, "MINIGAME LOGÍSTICA", Vector3(0, 0.72, 0.03), 46, Color("#ffe082"), false)
	_botao(painel_menu, "JOGAR", Vector3(0, 0.34, 0.06), "comecar_normal", Color("#f06414"), 1.9, 0.34)
	_botao(painel_menu, "OPÇÕES", Vector3(0, -0.08, 0.06), "opcoes", COR_TEAL, 1.9, 0.3)
	_botao(painel_menu, "SOBRE", Vector3(0, -0.48, 0.06), "sobre", COR_AZUL, 1.9, 0.3)
	_botao(painel_menu, "APRESENTAÇÃO", Vector3(-0.52, -0.88, 0.06), "comecar_apresentacao", Color("#546e7a"), 1.28, 0.26)
	_botao(painel_menu, "PROJETAR", Vector3(0.72, -0.88, 0.06), "projetar", Color("#7b1fa2"), 1.05, 0.26)
	_botao(painel_menu, "SAIR", Vector3(0, -1.28, 0.06), "sair_jogo", COR_VERMELHO, 1.9, 0.3)
	if MODO_TESTE:
		rotulo_registro = _rotulo(painel_menu, "", Vector3(0, -1.5, 0.03), 26, Color("#9fb6c2"), false)
	painel_menu.visible = false

	# Pergunta do tutorial: painel futurístico sci-fi limpo, ancorado no
	# mundo. NÃO amarelo de um lado, SIM branco com texto preto do outro.
	painel_pergunta = _painel(Vector3(0, 7.2, -23.0), 3.1, 1.95, 0.82)
	var ciano := Color("#35e0ff")
	for dados_borda in [[Vector3(0, 0.99, 0.0), Vector3(3.14, 0.045, 0.05)],
			[Vector3(0, -0.99, 0.0), Vector3(3.14, 0.045, 0.05)],
			[Vector3(-1.57, 0, 0.0), Vector3(0.045, 2.0, 0.05)],
			[Vector3(1.57, 0, 0.0), Vector3(0.045, 2.0, 0.05)]]:
		var borda := _caixa_mesh(painel_pergunta, dados_borda[0], dados_borda[1], ciano)
		(borda.mesh as BoxMesh).material = _material_emissivo(ciano, 1.7)
	for canto in [Vector3(-1.57, 0.99, 0.01), Vector3(1.57, 0.99, 0.01),
			Vector3(-1.57, -0.99, 0.01), Vector3(1.57, -0.99, 0.01)]:
		var ponto := _esfera(painel_pergunta, canto, 0.055, ciano)
		(ponto.mesh as SphereMesh).material = _material_emissivo(ciano, 2.0)
	_rotulo(painel_pergunta, "◈  TUTORIAL GUIADO  ◈", Vector3(0, 0.74, 0.03), 52, ciano, false)
	_rotulo(painel_pergunta, "Quer fazer o tutorial antes de começar?\nVocê aprende a andar, usar a pochete e\nconferir a nota fiscal com o entregador.", Vector3(0, 0.34, 0.03), 44, Color.WHITE, false)
	rotulo_pergunta_extra = _rotulo(painel_pergunta, "", Vector3(0, -0.08, 0.03), 34, Color("#9fd8c9"), false)
	_botao(painel_pergunta, "NÃO", Vector3(-0.82, -0.58, 0.06), "tutorial_nao", Color("#f2c230"), 1.35, 0.46, Color.BLACK)
	_botao(painel_pergunta, "SIM", Vector3(0.82, -0.58, 0.06), "tutorial_sim", Color.WHITE, 1.35, 0.46, Color.BLACK)
	painel_pergunta.visible = false
	# Botão de pular o tutorial guiado, no quadro de etapas
	botao_pular_tutorial = _botao(quadro_etapas, "⏭ PULAR TUTORIAL", Vector3(0.62, -0.62, 0.06), "tutorial_pular_guiado", Color("#546e7a"), 1.05, 0.2)
	botao_pular_tutorial.visible = false

	# Opções
	painel_opcoes = _painel(Vector3(0, 1.62, 1.0), 2.4, 1.95)
	_rotulo(painel_opcoes, "⚙ OPÇÕES", Vector3(0, 0.8, 0.03), 64, Color("#ffe082"), false)
	rotulo_opcoes = _rotulo(painel_opcoes, "", Vector3(0, 0.28, 0.03), 44, COR_TEXTO, false)
	_botao(painel_opcoes, "🔊 VOLUME", Vector3(-0.78, -0.38, 0.06), "opt_volume", COR_TEAL, 0.72)
	_botao(painel_opcoes, "🎨 GRÁFICOS", Vector3(0, -0.38, 0.06), "opt_graficos", COR_TEAL, 0.72)
	_botao(painel_opcoes, "👁 PASSTHROUGH", Vector3(0.78, -0.38, 0.06), "opt_passthrough", COR_TEAL, 0.72)
	_botao(painel_opcoes, "⚙ CONFIGURAÇÕES (ÁUDIO/CONFORTO)", Vector3(0, -0.62, 0.06), "opt_config", COR_TEAL, 1.6)
	_botao(painel_opcoes, "📺 PROJEÇÃO (SALA DE AULA)", Vector3(-0.55, -0.86, 0.06), "opt_projecao", Color("#7b1fa2"), 1.05)
	_botao(painel_opcoes, "↩ VOLTAR", Vector3(0.55, -0.86, 0.06), "voltar_menu", COR_VERDE, 1.05)
	painel_opcoes.visible = false

	# Sobre / créditos
	painel_sobre = _painel(Vector3(0, 1.62, 1.0), 2.6, 2.4)
	_rotulo(painel_sobre, "SOBRE O JOGO", Vector3(0, 1.0, 0.03), 58, Color("#ffe082"), false)
	# Claude (01/01/2027): texto encurtado. No vídeo ele cobria o VOLTAR.
	_rotulo(painel_sobre, "Recebimento de mercadorias em VR\n\nAutor da ideia e líder do projeto:\nDavid, aluno Senac (Técnico em Logística)\nDesenvolvimento: Muse e Claude\n\nJogo educativo do curso de Logística\ndo Senac. Venda proibida.", Vector3(0, 0.12, 0.03), 38, COR_TEXTO, false)
	_botao(painel_sobre, "↩ VOLTAR", Vector3(0, -1.0, 0.06), "voltar_menu", COR_VERDE, 1.1)
	painel_sobre.visible = false

	# Mini tutorial
	painel_tutorial = _painel(Vector3(0, 1.62, 1.0), 2.5, 1.95)
	_rotulo(painel_tutorial, "🎓 COMO JOGAR", Vector3(0, 0.8, 0.03), 60, Color("#ffe082"), false)
	rotulo_tutorial = _rotulo(painel_tutorial, "", Vector3(0, 0.12, 0.03), 44, COR_TEXTO, false)
	_botao(painel_tutorial, "PULAR ⏭", Vector3(-0.6, -0.78, 0.06), "tutorial_pular", Color("#546e7a"), 1.1)
	_botao(painel_tutorial, "PRÓXIMO ▶", Vector3(0.6, -0.78, 0.06), "tutorial_proximo", COR_VERDE, 1.1)
	painel_tutorial.visible = false

	# Projeção na sala: QR + endereço local
	painel_projecao = _painel(Vector3(0, 1.62, 1.0), 2.5, 2.3)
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
	# v2.4: nota menor, tipo prancheta, com botão verde GRANDE e óbvio
	# (na gravação o David ficou ~3 min tentando acertar o botão).
	# v2.5: nota FIXA sobre a prancheta da mesa (nada flutuando na cara)
	# Claude (02/01/2027): maior, com o texto inteiro dentro, e mais perto da
	# beirada da mesa para dar para apertar com o dedo.
	# (Teste 3) Ao lado da mesa: em cima dela, as caixas tampavam o botão.
	painel_nota = _painel(Vector3(1.95, 1.85, -1.0), 1.45, 1.75)
	painel_nota.rotation_degrees = Vector3(-8, -24, 0)
	rotulo_nota = _rotulo(painel_nota, "", Vector3(0, 0.81, 0.03), 38, COR_TEXTO, false)
	rotulo_nota.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	botao_nota = _botao(painel_nota, "✓ CONFERI A NOTA", Vector3(0, -0.64, 0.06), "nota_conferida", COR_VERDE, 1.25, 0.34)
	painel_nota.visible = false

	# Terminal / lançamento
	# v2.5: lançamento na tela do COMPUTADOR fixo do terminal
	painel_terminal = _painel(Vector3(2.5, 1.66, -1.78), 1.7, 1.78)
	painel_terminal.rotation_degrees = Vector3(-8, -18, 0)
	rotulo_terminal = _rotulo(painel_terminal, "", Vector3(0, 0.71, 0.03), 36, COR_TEXTO, false)
	for i in range(PRODUTOS_OK.size()):
		var b := _botao(painel_terminal, "⌨ LANÇAR: " + str(PRODUTOS_OK[i]["nome"]), Vector3(0, 0.42 - float(i) * 0.3, 0.06), "lancar_" + str(i), COR_TEAL, 1.55)
		botoes_lancamento[i] = b
	botao_confirmar = _botao(painel_terminal, "✓ CONFIRMAR VERIFICAÇÃO", Vector3(0, -0.82, 0.06), "confirmar_lancamento", COR_VERDE, 1.65)
	botao_confirmar.visible = false
	painel_terminal.visible = false

	# Tela de resultado da partida
	painel_final = _painel(Vector3(0, 1.8, -2.1), 2.2, 2.15)
	rotulo_final = _rotulo(painel_final, "", Vector3(0, 0.34, 0.03), 48, COR_TEXTO, false)
	_botao(painel_final, "↻ JOGAR DE NOVO", Vector3(-0.55, -0.82, 0.06), "reiniciar", COR_VERDE, 1.05, 0.3)
	_botao(painel_final, "🏠 MENU", Vector3(0.62, -0.82, 0.06), "voltar_menu_final", Color("#f06414"), 0.95, 0.3)
	painel_final.visible = false


# ---------------------------------------------------------------- pochete
# Inventário diegético (v2.6): pochete na cintura/coxa esquerda, segue o
# corpo com suavidade. Abre/fecha no botão Y. Com a mão direita, apontar + gatilho
# equipa o item; gatilho na pochete aberta com item na mão guarda de volta.
# Itens dão bônus, nunca bloqueiam a missão. Visual procedural original,
# trocado por res://modelos/<item>.glb se o arquivo existir.
func _montar_item_visual(id: String, pai: Node, altura: float) -> Node3D:
	var no := Node3D.new()
	pai.add_child(no)
	# Claude (01/01/2027): os modelos gerados dos itens vinham deitados,
	# gigantes e com a textura embaralhada. Ficam os desenhados por código.
	match id:
		"estilete":
			_caixa_mesh(no, Vector3(0, 0, 0), Vector3(0.035, 0.15, 0.055), COR_AMARELO)
			_caixa_mesh(no, Vector3(0, 0.045, 0), Vector3(0.04, 0.05, 0.06), Color("#263238"))
			var lamina := _caixa_mesh(no, Vector3(0, 0.105, 0), Vector3(0.012, 0.07, 0.04), Color("#cfd8dc"))
			lamina.rotation_degrees = Vector3(0, 0, 12)
		"caneta":
			_cilindro(no, Vector3(0, 0, 0), 0.013, 0.15, COR_AZUL)
			_cilindro(no, Vector3(0, 0.055, 0), 0.0145, 0.035, COR_VERMELHO)
			var ponta := _esfera(no, Vector3(0, -0.082, 0), 0.013, Color("#263238"))
			ponta.scale = Vector3(1, 1.6, 1)
		"prancheta":
			_caixa_mesh(no, Vector3.ZERO, Vector3(0.17, 0.24, 0.015), Color("#8a6238"))
			_caixa_mesh(no, Vector3(0, -0.01, 0.012), Vector3(0.145, 0.2, 0.006), Color.WHITE)
			_caixa_mesh(no, Vector3(0, 0.115, 0.014), Vector3(0.07, 0.03, 0.012), Color("#90a4ae"))
			for i in range(4):
				_caixa_mesh(no, Vector3(0, 0.05 - float(i) * 0.045, 0.017), Vector3(0.11, 0.008, 0.003), Color("#78909c"))
		"nota-fiscal":
			_caixa_mesh(no, Vector3.ZERO, Vector3(0.15, 0.22, 0.006), Color.WHITE)
			_caixa_mesh(no, Vector3(0, 0.085, 0.005), Vector3(0.12, 0.03, 0.003), COR_AZUL)
			for i in range(5):
				_caixa_mesh(no, Vector3(0, 0.04 - float(i) * 0.035, 0.005), Vector3(0.115, 0.008, 0.003), Color("#90a4ae"))
		"leitor-codigo-barras":
			_caixa_mesh(no, Vector3(0, 0.045, 0.01), Vector3(0.055, 0.07, 0.13), Color("#263238"))
			var janela := _caixa_mesh(no, Vector3(0, 0.045, -0.06), Vector3(0.045, 0.05, 0.012), COR_VERMELHO)
			(janela.mesh as BoxMesh).material = _material_emissivo(COR_VERMELHO, 1.4)
			var cabo := _caixa_mesh(no, Vector3(0, -0.045, 0.045), Vector3(0.045, 0.12, 0.055), Color("#37474f"))
			cabo.rotation_degrees = Vector3(18, 0, 0)
			_caixa_mesh(no, Vector3(0, 0.005, -0.01), Vector3(0.03, 0.035, 0.02), COR_AMARELO)
		"fita-adesiva":
			var rolo := MeshInstance3D.new()
			var toro := TorusMesh.new()
			toro.inner_radius = 0.032
			toro.outer_radius = 0.068
			toro.rings = 20
			toro.ring_segments = 10
			toro.material = _material(Color("#d7b98a"))
			rolo.mesh = toro
			no.add_child(rolo)
			_cilindro(no, Vector3.ZERO, 0.034, 0.05, Color("#8a6238"), Vector3(90, 0, 0))
			var ponta_fita := _caixa_mesh(no, Vector3(0.075, -0.045, 0), Vector3(0.09, 0.045, 0.004), Color(0.92, 0.85, 0.65, 0.75))
			ponta_fita.rotation_degrees = Vector3(0, 0, -24)
	return no


func _montar_pochete() -> void:
	pochete = Node3D.new()
	pochete.position = Vector3(-0.25, 0.92, 3.35)
	add_child(pochete)
	# Corpo da pochete (molde): bolsa arredondada, cinto, zíper e tampa
	var bolsa := _esfera(pochete, Vector3(0, 0, 0.02), 0.13, Color("#1d3a44"))
	bolsa.scale = Vector3(1.25, 0.85, 0.62)
	_caixa_mesh(pochete, Vector3(0, 0.085, -0.045), Vector3(0.34, 0.05, 0.03), Color("#263238"))  # cinto
	_caixa_mesh(pochete, Vector3(0, 0.055, 0.095), Vector3(0.24, 0.018, 0.012), COR_AMARELO)  # zíper
	_caixa_mesh(pochete, Vector3(0.1, 0.03, 0.1), Vector3(0.025, 0.05, 0.01), Color("#b0bec5"))  # puxador
	pochete_tampa = Node3D.new()
	pochete_tampa.position = Vector3(0, 0.07, -0.03)
	pochete.add_child(pochete_tampa)
	var tampa_mesh := _esfera(pochete_tampa, Vector3(0, 0.015, 0.05), 0.12, Color("#26505e"))
	tampa_mesh.scale = Vector3(1.28, 0.55, 0.68)
	_caixa_mesh(pochete_tampa, Vector3(0, 0.045, 0.1), Vector3(0.2, 0.02, 0.05), COR_TEAL)
	# Slot GLB da pochete: modelo por cima, molde some (a tampa animada
	# também; a abertura passa a ser mostrada pelos itens subindo em leque)
	var malhas_antes: Array = []
	_coletar_malhas(pochete, malhas_antes)
	if _carregar_modelo("pochete", pochete, Vector3(0, -0.1, 0.02), 0.24, 0.0):
		for mi in malhas_antes:
			(mi as MeshInstance3D).visible = false
	# Área para guardar o item equipado (só ativa com a pochete aberta)
	var area_guardar := _area_interativa(pochete, Vector3(0, 0.05, 0.05), Vector3(0.42, 0.34, 0.34), "pochete", "pochete", false)
	area_guardar.collision_layer = 0
	pochete.set_meta("area_guardar", area_guardar)
	# Itens em arco (leque) sobre a pochete
	for i in range(ITENS_POCHETE.size()):
		var def: Dictionary = ITENS_POCHETE[i]
		var ang := deg_to_rad(-52.0 + float(i) * 20.8)
		var slot := Vector3(sin(ang) * 0.38, 0.17 + cos(ang) * 0.09, 0.17)
		var item := Node3D.new()
		item.position = Vector3(0, 0.02, 0.03)
		item.scale = Vector3.ONE * 0.01
		item.visible = false
		pochete.add_child(item)
		_montar_item_visual(str(def["id"]), item, float(def["altura"]))
		var nome_item := _rotulo(item, str(def["nome"]), Vector3(0, -0.17, 0.0), 30, Color("#ffe082"))
		nome_item.rotation_degrees = Vector3(0, 180, 0)  # a frente da pochete olha para longe do jogador
		nome_item.visible = false
		var area := _area_interativa(item, Vector3.ZERO, Vector3(0.24, 0.3, 0.24), "item_pochete", str(def["id"]), false)
		area.collision_layer = 0
		area.set_meta("nome_item", nome_item)
		itens_pochete[def["id"]] = {"no": item, "area": area, "slot": slot, "def": def}


func _alternar_pochete(abrir: bool) -> void:
	if etapa == 0 or etapa == 10:
		return
	if abrir == pochete_aberta or pochete_cooldown > 0.0:
		return
	pochete_aberta = abrir
	_registrar("POCHETE", "abriu" if abrir else "fechou")
	pochete_cooldown = 0.9
	_tocar("clique", -8.0)
	var area_guardar: Area3D = pochete.get_meta("area_guardar")
	area_guardar.collision_layer = 2 if abrir else 0
	if pochete_tampa:
		var tw_tampa := create_tween()
		tw_tampa.tween_property(pochete_tampa, "rotation_degrees:x", -112.0 if abrir else 0.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for id in itens_pochete:
		var dados: Dictionary = itens_pochete[id]
		var item: Node3D = dados["no"]
		var area: Area3D = dados["area"]
		if id == item_equipado:
			item.visible = false
			area.collision_layer = 0
			continue
		if abrir:
			item.visible = true
			area.collision_layer = 2
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(item, "position", dados["slot"], 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(item, "scale", Vector3.ONE * ESCALA_ITEM, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			area.collision_layer = 0
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(item, "position", Vector3(0, 0.02, 0.03), 0.3)
			tw.tween_property(item, "scale", Vector3.ONE * 0.01, 0.3)
			tw.chain().tween_callback(func() -> void:
				if not pochete_aberta:
					item.visible = false)
	if abrir:
		_avisar("Pochete aberta: aponte com a mão dominante e aperte o gatilho num item para equipar.")


func _equipar_item(id: String, mao: XRController3D = null) -> void:
	if not itens_pochete.has(id) or id == item_equipado:
		return
	_guardar_item_equipado(false)
	item_equipado = id
	mao_equipando = mao if mao else mao_dir
	var dados: Dictionary = itens_pochete[id]
	(dados["no"] as Node3D).visible = false
	(dados["area"] as Area3D).collision_layer = 0
	item_equipado_no = Node3D.new()
	item_equipado_no.position = Vector3(0.015, -0.035, -0.13)
	item_equipado_no.rotation_degrees = Vector3(-24, 0, 0)
	item_equipado_no.scale = Vector3.ONE * ESCALA_ITEM
	mao_equipando.add_child(item_equipado_no)
	_montar_item_visual(id, item_equipado_no, float(dados["def"]["altura"]))
	_tocar("clique")
	var dicas := {
		"estilete": "Estilete na mão: encoste numa caixa certa sobre a MESA para abrir a tampa (+25).",
		"caneta": "Caneta na mão: confira a nota fiscal para assinar (+40).",
		"prancheta": "Prancheta na mão: confira a nota fiscal para assinar (+40).",
		"nota-fiscal": "Nota fiscal na mão: compare os itens com as caixas da doca.",
		"leitor-codigo-barras": "Leitor na mão: pegue caixas para bipar o código (+15 por caixa).",
		"fita-adesiva": "Fita na mão: encoste na caixa avariada para lacrar (+30).",
	}
	_avisar(str(dicas.get(id, "Item equipado na mão direita.")))


func _guardar_item_equipado(avisar := true) -> void:
	if item_equipado == "":
		return
	var id := item_equipado
	item_equipado = ""
	mao_equipando = null
	if item_equipado_no:
		item_equipado_no.queue_free()
		item_equipado_no = null
	if itens_pochete.has(id):
		var dados: Dictionary = itens_pochete[id]
		var item: Node3D = dados["no"]
		if pochete_aberta:
			item.visible = true
			item.position = dados["slot"]
			item.scale = Vector3.ONE * ESCALA_ITEM
			(dados["area"] as Area3D).collision_layer = 2
	if avisar:
		_tocar("clique")
		_avisar("Item guardado na pochete.")


func _atualizar_pochete(delta: float) -> void:
	if pochete == null or camera == null:
		return
	pochete_cooldown = maxf(0.0, pochete_cooldown - delta)
	# Segue o corpo: cintura/coxa esquerda, com suavidade (sem grudar na tela)
	var frente := -camera.global_transform.basis.z
	frente.y = 0
	if frente.length() < 0.01:
		frente = Vector3(0, 0, -1)
	frente = frente.normalized()
	var direita := Vector3(-frente.z, 0, frente.x)
	var lado := 1.0 if mao_dominante == 1 else -1.0  # pochete no quadril oposto
	var alvo := camera.global_position + frente * 0.3 + direita * 0.24 * lado
	alvo.y = maxf(0.52, camera.global_position.y - 0.66)
	var peso := 1.0 - exp(-7.0 * delta)
	pochete.global_position = pochete.global_position.lerp(alvo, peso)
	var yaw_alvo := atan2(frente.x, frente.z)
	var q_atual := pochete.global_transform.basis.get_rotation_quaternion()
	var q_alvo := Basis(Vector3.UP, yaw_alvo).get_rotation_quaternion()
	pochete.global_transform.basis = Basis(q_atual.slerp(q_alvo, peso))
	# Claude (02/01/2027): abre só no botão (Y/B). Por proximidade e por
	# gesto ela abria sozinha e enchia a visão de itens.
	# Usos por proximidade da mão direita (bônus, nunca bloqueia a missão)
	if item_equipado == "estilete" or item_equipado == "fita-adesiva":
		for c in caixas:
			var no: Node3D = c["no"]
			var mao_uso := mao_equipando if mao_equipando else mao_dir
			if not no.visible or mao_uso.global_position.distance_to(no.global_position) > 0.52:
				continue
			if item_equipado == "estilete" and c["estado"] == "conferencia_ok" and not c.get("aberta_estilete", false):
				c["aberta_estilete"] = true
				if c.has("tampa") and is_instance_valid(c["tampa"]):
					var tw := create_tween()
					tw.tween_property(c["tampa"], "rotation_degrees:z", 112.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_pontuar(25, true)
				_avisar("Caixa aberta com o estilete! +25 pontos. 🔪")
			elif item_equipado == "fita-adesiva" and "amassado" in str(c["nome"]) and not c.get("lacrada", false):
				c["lacrada"] = true
				_caixa_mesh(no, Vector3(0, 0.3, 0), Vector3(0.58, 0.035, 0.2), Color("#d7b98a"))
				_caixa_mesh(no, Vector3(0, 0.05, 0.295), Vector3(0.2, 0.5, 0.02), Color("#d7b98a"))
				_pontuar(30, true)
				_avisar("Caixa avariada lacrada com a fita! +30 pontos. 🩹")


# ---------------------------------------------------------------- pausa/config
# Menu de pausa de verdade (botão de menu do controle esquerdo) +
# configurações salvas em user://configuracoes.cfg. Painéis ancorados no
# mundo: nascem na frente do jogador e ficam estáveis (nada grudado na
# cabeça); só acompanham suavemente se ele se afastar muito.
class ControladorPausa:
	extends Node
	var principal: Node = null
	func _process(delta: float) -> void:
		if principal:
			principal._process_pausa(delta)


func _carregar_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://configuracoes.cfg") != OK:
		return
	vol_geral = clampf(float(cfg.get_value("audio", "geral", vol_geral)), 0.0, 1.0)
	vol_musica = clampf(float(cfg.get_value("audio", "musica", vol_musica)), 0.0, 1.0)
	vol_efeitos = clampf(float(cfg.get_value("audio", "efeitos", vol_efeitos)), 0.0, 1.0)
	vol_vozes = clampf(float(cfg.get_value("audio", "vozes", vol_vozes)), 0.0, 1.0)
	mao_dominante = clampi(int(cfg.get_value("conforto", "mao_dominante", mao_dominante)), 0, 2)
	teleporte_ligado = bool(cfg.get_value("conforto", "teleporte", teleporte_ligado))
	analogico_ligado = bool(cfg.get_value("conforto", "analogico", analogico_ligado))
	vinheta_ligada = bool(cfg.get_value("conforto", "vinheta", vinheta_ligada))
	sentado = bool(cfg.get_value("conforto", "sentado", sentado))
	grafico_nivel = clampi(int(cfg.get_value("video", "graficos", grafico_nivel)), 0, 2)
	tutorial_feito = bool(cfg.get_value("jogo", "tutorial_feito", tutorial_feito))


func _salvar_config() -> void:
	_registrar("CONFIG", "gráfico %d | sentado %s | teleporte %s | analógico %s | vinheta %s | mão dominante %d | volume geral %.1f" % [
		grafico_nivel, str(sentado), str(teleporte_ligado), str(analogico_ligado), str(vinheta_ligada), mao_dominante, vol_geral])
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "geral", vol_geral)
	cfg.set_value("audio", "musica", vol_musica)
	cfg.set_value("audio", "efeitos", vol_efeitos)
	cfg.set_value("audio", "vozes", vol_vozes)
	cfg.set_value("conforto", "mao_dominante", mao_dominante)
	cfg.set_value("conforto", "teleporte", teleporte_ligado)
	cfg.set_value("conforto", "analogico", analogico_ligado)
	cfg.set_value("conforto", "vinheta", vinheta_ligada)
	cfg.set_value("conforto", "sentado", sentado)
	cfg.set_value("video", "graficos", grafico_nivel)
	cfg.set_value("jogo", "tutorial_feito", tutorial_feito)
	cfg.save("user://configuracoes.cfg")


func _mao_pode_interagir(mao: XRController3D) -> bool:
	# Claude (01/01/2027): as duas mãos apontam e pegam. As duas mostravam
	# laser, mas só uma clicava, e isso parecia botão quebrado. A mão
	# dominante continua decidindo o teleporte e o lado da pochete.
	return mao != null


func _mao_teleporte() -> XRController3D:
	return mao_esq if mao_dominante == 1 else mao_dir


func _mao_gesto_pochete() -> XRController3D:
	# Gesto/proximidade da pochete: mão não dominante (ambas: esquerda).
	return mao_dir if mao_dominante == 1 else mao_esq


func _lugar_livre(olho: Vector3, direcao: Vector3) -> bool:
	# O painel (2,2 m) e o caminho até ele não podem tocar em nada sólido.
	var lado := Vector3(-direcao.z, 0, direcao.x)
	for distancia in [0.6, 1.1, 1.65]:
		for desvio in [-1.1, -0.55, 0.0, 0.55, 1.1]:
			if distancia < 1.6 and absf(desvio) > 0.6:
				continue
			var p: Vector3 = olho + direcao * float(distancia) + lado * float(desvio)
			if absf(p.x) > 10.5 or p.z < -3.7 or p.z > 10.0:
				return false
			for r in _solidos():
				if (r as Rect2).grow(0.08).has_point(Vector2(p.x, p.z)):
					return false
	return true


func _ancorar_painel(painel: Node3D) -> void:
	# Nasce na frente do jogador, na altura dos olhos, e fica no mundo.
	var frente := -camera.global_transform.basis.z
	frente.y = 0
	if frente.length() < 0.01:
		frente = Vector3(0, 0, -1)
	frente = frente.normalized()
	var pos: Vector3
	if etapa == 0 or etapa == 10:
		# Menu panorâmico (drone): painel flutuante a ~3,2 m, sem limites
		pos = camera.global_position + frente * 3.2
		pos.y = camera.global_position.y - 0.25
	else:
		# Claude (02/01/2027): procura um lugar livre, do olhar para os lados.
		# O resultado da partida nasceu atrás da prateleira no teste 3.
		for graus in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 130.0, -130.0, 180.0]:
			var tentativa := frente.rotated(Vector3.UP, deg_to_rad(graus))
			if _lugar_livre(camera.global_position, tentativa):
				frente = tentativa
				break
		pos = camera.global_position + frente * 1.65
		pos.y = clampf(camera.global_position.y, 1.15, 1.85)
		pos.x = clampf(pos.x, -10.0, 10.0)
		pos.z = clampf(pos.z, -3.4, 9.6)
	painel.global_position = pos
	# Frente do painel (+Z, onde fica o texto) virada para o jogador
	painel.look_at(pos + frente, Vector3.UP)


func _linha_slider(painel: Node3D, rotulo: String, chave: String, y: float) -> void:
	var nome := _rotulo(painel, rotulo, Vector3(-1.0, y, 0.03), 38, COR_TEXTO, false)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Trilho + preenchimento do slider
	_caixa_mesh(painel, Vector3(0.18, y, 0.02), Vector3(0.78, 0.055, 0.03), Color("#37474f"))
	var preenchimento := _caixa_mesh(painel, Vector3(0.18, y, 0.045), Vector3(0.78, 0.055, 0.02), COR_TEAL)
	_area_interativa(painel, Vector3(0.18, y, 0.05), Vector3(0.86, 0.17, 0.3), "botao", "slider_" + chave)
	_botao(painel, "−", Vector3(-0.32, y, 0.05), "slider_" + chave + "_menos", Color("#546e7a"), 0.15, 0.15)
	_botao(painel, "+", Vector3(0.68, y, 0.05), "slider_" + chave + "_mais", Color("#546e7a"), 0.15, 0.15)
	var valor := _rotulo(painel, "80%", Vector3(0.92, y, 0.03), 36, Color("#ffe082"), false)
	config_sliders[chave] = {"preenchimento": preenchimento, "valor": valor}


func _linha_opcao(painel: Node3D, rotulo: String, id: String, y: float) -> Label3D:
	var nome := _rotulo(painel, rotulo, Vector3(-1.0, y, 0.03), 38, COR_TEXTO, false)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var botao := _botao(painel, "—", Vector3(0.42, y, 0.05), id, COR_TEAL, 0.95, 0.17)
	# Rótulo do botão é o 2º filho (caixa, rótulo, área)
	return botao.get_child(1) as Label3D


func _montar_pausa_config() -> void:
	# --- Menu de pausa
	painel_pausa = _painel(Vector3(0, 1.6, 0.6), 1.7, 2.15, 0.88)
	_rotulo(painel_pausa, "PAUSA", Vector3(0, 0.88, 0.03), 66, Color("#ffe082"), false)
	rotulo_pausa_objetivo = _rotulo(painel_pausa, "", Vector3(0, 0.67, 0.03), 30, Color("#bfe3ff"), false)
	rotulo_pausa_objetivo.width = 700.0
	rotulo_pausa_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_botao(painel_pausa, "CONTINUAR", Vector3(0, 0.42, 0.06), "pausa_continuar", COR_VERDE, 1.25, 0.22)
	_botao(painel_pausa, "CONFIGURAÇÕES", Vector3(0, 0.16, 0.06), "pausa_config", COR_TEAL, 1.25, 0.22)
	_botao(painel_pausa, "REINICIAR MISSÃO", Vector3(0, -0.1, 0.06), "pausa_reiniciar", COR_AZUL, 1.25, 0.22)
	_botao(painel_pausa, "COMO JOGAR", Vector3(0, -0.36, 0.06), "pausa_como", Color("#546e7a"), 1.25, 0.22)
	_botao(painel_pausa, "SOBRE", Vector3(0, -0.62, 0.06), "pausa_sobre", Color("#546e7a"), 1.25, 0.22)
	_botao(painel_pausa, "SAIR PARA O MENU", Vector3(0, -0.88, 0.06), "pausa_sair", COR_VERMELHO, 1.25, 0.22)
	painel_pausa.visible = false
	# --- Configurações (áudio, conforto, locomoção, gráficos)
	painel_config = _painel(Vector3(0, 1.6, 0.6), 2.15, 2.75, 0.88)
	_rotulo(painel_config, "⚙ CONFIGURAÇÕES", Vector3(0, 1.18, 0.03), 58, Color("#ffe082"), false)
	_rotulo(painel_config, "ÁUDIO", Vector3(-1.0, 0.98, 0.03), 34, Color("#9fd8c9"), false).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_linha_slider(painel_config, "Geral", "geral", 0.82)
	_linha_slider(painel_config, "Música", "musica", 0.64)
	_linha_slider(painel_config, "Efeitos/máq.", "efeitos", 0.46)
	_linha_slider(painel_config, "Vozes", "vozes", 0.28)
	_rotulo(painel_config, "CONFORTO E LOCOMOÇÃO", Vector3(-1.0, 0.1, 0.03), 34, Color("#9fd8c9"), false).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	config_botoes["mao"] = _linha_opcao(painel_config, "Mão dominante", "cfg_mao", -0.07)
	config_botoes["teleporte"] = _linha_opcao(painel_config, "Teleporte", "cfg_teleporte", -0.25)
	config_botoes["analogico"] = _linha_opcao(painel_config, "Analógico (andar)", "cfg_analogico", -0.43)
	config_botoes["vinheta"] = _linha_opcao(painel_config, "Vinheta de conforto", "cfg_vinheta", -0.61)
	config_botoes["sentado"] = _linha_opcao(painel_config, "Altura", "cfg_sentado", -0.79)
	config_botoes["graficos"] = _linha_opcao(painel_config, "Gráficos", "cfg_graficos", -0.97)
	_botao(painel_config, "↩ VOLTAR", Vector3(0, -1.2, 0.06), "config_voltar", COR_VERDE, 1.1, 0.2)
	# Painel mais alto que o molde: ajusta a caixa de fundo
	painel_config.scale = Vector3.ONE
	painel_config.visible = false
	_atualizar_config_ui()


func _atualizar_config_ui() -> void:
	var valores := {"geral": vol_geral, "musica": vol_musica, "efeitos": vol_efeitos, "vozes": vol_vozes}
	for chave in config_sliders:
		var v: float = valores[chave]
		var dados: Dictionary = config_sliders[chave]
		var preenchimento: MeshInstance3D = dados["preenchimento"]
		preenchimento.scale.x = maxf(v, 0.01)
		preenchimento.position.x = 0.18 - 0.39 * (1.0 - v)
		(dados["valor"] as Label3D).text = str(int(round(v * 100.0))) + "%"
	if config_botoes.has("mao"):
		(config_botoes["mao"] as Label3D).text = ["DIREITA", "ESQUERDA", "AMBAS"][mao_dominante]
		(config_botoes["teleporte"] as Label3D).text = "LIGADO" if teleporte_ligado else "DESLIGADO"
		(config_botoes["analogico"] as Label3D).text = "LIGADO" if analogico_ligado else "DESLIGADO"
		(config_botoes["vinheta"] as Label3D).text = "LIGADA" if vinheta_ligada else "DESLIGADA"
		(config_botoes["sentado"] as Label3D).text = "SENTADO" if sentado else "EM PÉ"
		(config_botoes["graficos"] as Label3D).text = ["LEVE", "MÉDIO", "ALTO"][grafico_nivel]


func _definir_volume(chave: String, valor: float) -> void:
	valor = clampf(valor, 0.0, 1.0)
	match chave:
		"geral":
			vol_geral = valor
		"musica":
			vol_musica = valor
		"efeitos":
			vol_efeitos = valor
		"vozes":
			vol_vozes = valor
	_aplicar_volumes()
	_atualizar_config_ui()
	_salvar_config()


func _todos_paineis() -> Array:
	return [painel_abertura, painel_menu, painel_opcoes, painel_sobre,
		painel_tutorial, painel_projecao, painel_nota, painel_terminal, painel_final,
		painel_pergunta]


func _abrir_pausa() -> void:
	if pausado or transicao_fade or etapa == 0 or etapa == 10:
		return  # no menu principal não há partida para pausar
	pausado = true
	# Claude (01/01/2027): registra o que já está apertado ao abrir. Sem
	# isso, o mesmo toque no botão de menu abria e fechava a pausa no
	# mesmo quadro, e o gatilho segurado clicava sozinho num botão.
	menu_anterior = true
	for mao in [mao_esq, mao_dir]:
		gatilho_anterior[mao] = mao.is_button_pressed("trigger_click") or mao.is_button_pressed("grip_click")
	paineis_antes_pausa.clear()
	for p in _todos_paineis():
		if p and (p as Node3D).visible:
			paineis_antes_pausa.append(p)
			(p as Node3D).visible = false
	painel_config.visible = false
	rotulo_pausa_objetivo.text = rotulo_objetivo.text
	_ancorar_painel(painel_pausa)
	painel_pausa.visible = true
	get_tree().paused = true
	_tocar("clique", -8.0)


func _fechar_pausa(restaurar := true) -> void:
	if not pausado:
		return
	pausado = false
	painel_pausa.visible = false
	painel_config.visible = false
	painel_sobre.visible = false
	painel_tutorial.visible = false
	get_tree().paused = false
	if restaurar:
		for p in paineis_antes_pausa:
			if is_instance_valid(p):
				(p as Node3D).visible = true
	paineis_antes_pausa.clear()
	_tocar("clique", -8.0)


func _process_pausa(_delta: float) -> void:
	# Roda mesmo com a árvore pausada (nó Always): laser, cliques e o
	# botão de menu respondem; missão/personagens/sons ficam congelados.
	_atualizar_diagnostico(_delta)
	toque_espera = maxf(0.0, toque_espera - _delta)
	if not pausado:
		return
	_atualizar_raios()
	# Botão de menu (esquerdo) fecha a pausa — leitura por polling, sem
	# depender de sinal entregue a nó pausável.
	var menu_apertado: bool = mao_esq.is_button_pressed("menu_button")
	if menu_apertado and not menu_anterior:
		_fechar_pausa()
	menu_anterior = menu_apertado
	if not pausado:
		return
	for mao in [mao_esq, mao_dir]:
		var apertado: bool = mao.is_button_pressed("trigger_click") or mao.is_button_pressed("grip_click")
		var antes: bool = gatilho_anterior.get(mao, false)
		gatilho_anterior[mao] = apertado
		if apertado and not antes and _mao_pode_interagir(mao):
			_fechar_mao(mao, true)
			var resultado := _mirar_resultado(mao)
			if resultado.has("collider"):
				ultimo_ponto_mira = resultado["position"]
				var alvo: Area3D = resultado["collider"]
				_ao_clicar(str(alvo.get_meta("tipo")), str(alvo.get_meta("id")), mao)
		elif not apertado and antes:
			_fechar_mao(mao, false)


func _mirar_resultado(mao: XRController3D) -> Dictionary:
	var de := mao.global_position
	var para := de + (-mao.global_transform.basis.z) * 5.0
	var consulta := PhysicsRayQueryParameters3D.create(de, para, 2)
	consulta.collide_with_areas = true
	consulta.collide_with_bodies = false
	return get_world_3d().direct_space_state.intersect_ray(consulta)


func _garantir_buses() -> void:
	for nome_bus in ["Musica", "Efeitos", "Vozes"]:
		if AudioServer.get_bus_index(nome_bus) == -1:
			var indice := AudioServer.bus_count
			AudioServer.add_bus(indice)
			AudioServer.set_bus_name(indice, nome_bus)
			AudioServer.set_bus_send(indice, "Master")


func _aplicar_volumes() -> void:
	_garantir_buses()
	var mapa := {"Master": vol_geral, "Musica": vol_musica, "Efeitos": vol_efeitos, "Vozes": vol_vozes}
	for nome_bus in mapa:
		var indice := AudioServer.get_bus_index(nome_bus)
		if indice >= 0:
			var v: float = mapa[nome_bus]
			AudioServer.set_bus_mute(indice, v < 0.02)
			AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(v, 0.001)))


func _categoria_audio(nome: String) -> String:
	if nome == "musica_loop":
		return "Musica"
	if nome.begins_with("instrucao_") or nome.begins_with("entregador_"):
		return "Vozes"
	return "Efeitos"


func _montar_audio() -> void:
	_garantir_buses()
	_aplicar_volumes()
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		jogadores_audio.append(p)
	player_musica = AudioStreamPlayer.new()
	player_musica.bus = "Musica"
	add_child(player_musica)
	# Cliques de menu respondem mesmo na pausa (o resto congela)
	player_ui = AudioStreamPlayer.new()
	player_ui.bus = "Efeitos"
	player_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player_ui)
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
	if nome == "musica_loop" and player_musica:
		player_musica.stream = stream
		player_musica.volume_db = volume_db
		player_musica.play()
		return
	if pausado and player_ui:
		player_ui.stream = stream
		player_ui.volume_db = volume_db
		player_ui.play()
		return
	var p: AudioStreamPlayer = jogadores_audio[indice_audio]
	indice_audio = (indice_audio + 1) % jogadores_audio.size()
	p.bus = _categoria_audio(nome)
	p.stream = stream
	p.volume_db = volume_db
	p.play()


func _criar_caixas() -> void:
	# Caixas da onda atual, vindas do plano procedural (quantidade,
	# produtos, divergências e escala conforme o tamanho da onda).
	for c in caixas:
		(c["no"] as Node3D).queue_free()
	caixas.clear()
	for sombra in sombras_fila:
		if is_instance_valid(sombra):
			(sombra as Node3D).queue_free()
	sombras_fila.clear()
	caixa_segurada = {}
	mao_segurando = null
	var dados := _dados_onda()
	var lista: Array = dados.get("itens", [])
	var escala: float = dados.get("escala", 1.0)
	produtos_onda.clear()
	for item in lista:
		if not item["divergente"]:
			produtos_onda[item["nome"]] = int(produtos_onda.get(item["nome"], 0)) + 1
	lancamentos_necessarios = produtos_onda.size()
	# Grade de descarga na doca (até 25 caixas em 3 fileiras)
	var qtd := lista.size()
	var colunas := clampi(int(ceil(float(qtd) / 3.0)), 5, 9)
	var passo := 0.66 * escala
	var x0 := -1.42 - float(colunas - 1) * passo
	for i in range(qtd):
		var item: Dictionary = lista[i]
		var coluna := i % colunas
		var fileira := i / colunas
		var pos := Vector3(x0 + float(coluna) * passo, 0.28 * escala, -2.52 + float(fileira) * passo)
		var no := Node3D.new()
		no.position = Vector3(-2.9, 1.0, -8.6)
		no.scale = Vector3.ONE * escala
		no.visible = false
		add_child(no)
		var cor_produto: Color = item["cor"]
		_caixa_mesh(no, Vector3.ZERO, Vector3(0.55, 0.55, 0.55), COR_PAPELAO, "CaixaProduto", "res://texturas/papelao.png")
		_caixa_mesh(no, Vector3(0, 0.285, 0), Vector3(0.57, 0.03, 0.16), Color("#8a6238"))  # fita
		# Tampa articulada (abre com o estilete da pochete, bônus)
		var tampa := Node3D.new()
		tampa.position = Vector3(-0.275, 0.29, 0)
		no.add_child(tampa)
		_caixa_mesh(tampa, Vector3(0.14, 0.008, 0), Vector3(0.28, 0.018, 0.54), Color("#d9b380"))
		_caixa_mesh(no, Vector3(0, 0, 0.285), Vector3(0.44, 0.3, 0.02), cor_produto)      # etiqueta colorida
		# Claude (01/01/2027): nome impresso na etiqueta branca da caixa, em
		# vez de flutuar na frente dela e girar com o jogador.
		var z_etiqueta := 0.313 if "amassado" in str(item["nome"]) else 0.297
		_caixa_mesh(no, Vector3(0, 0.02, z_etiqueta), Vector3(0.42, 0.2, 0.004), Color("#f4f3ee"))
		var nome_caixa := _rotulo(no, item["nome"], Vector3(0, 0.02, z_etiqueta + 0.004), 30, Color("#10222e"))
		nome_caixa.outline_size = 0
		nome_caixa.width = 185.0
		nome_caixa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if "amassado" in str(item["nome"]):
			# Avaria visível: caixa torta, mancha de vazamento e fita vermelha
			no.rotation_degrees = Vector3(0, 12, 9)
			_caixa_mesh(no, Vector3(0.1, -0.18, 0.29), Vector3(0.34, 0.26, 0.02), Color("#3d5a73"))
			_caixa_mesh(no, Vector3(0, 0.1, 0.3), Vector3(0.6, 0.07, 0.02), COR_VERMELHO)
		# Blob fixo na posição da fila (Fase 1): não mexe nos estados
		# da missão; fica no chão quando a caixa é retirada.
		sombras_fila.append(_sombra_contato(self, 0.9 * escala, 0.9 * escala, 0.42, Vector3(pos.x, 0.02, pos.z)))
		var area := _area_interativa(no, Vector3.ZERO, Vector3(0.68, 0.68, 0.68), "caixa", str(i))
		caixas.append({
			"no": no, "area": area, "nome": item["nome"],
			"divergente": item["divergente"], "motivo": item["motivo"],
			"estado": "caminhao", "inspecionada": false, "velocidade_y": 0.0, "pos_fila": pos,
			"tampa": tampa, "bipada": false, "aberta_estilete": false, "lacrada": false,
			"escala": escala,
		})


# ---------------------------------------------------------------- procedural
# Gerador puro da partida (sem tocar na cena): mesma semente = mesma
# partida; semente nova a cada Jogar muda ordem, eventos, quantidades e
# divergências. Ondas de 5/10/15/20/25 caixas (teto 25), entregador com
# roupa/cor diferente sem repetir, evento aleatório por onda.
func _embaralhar_com_rng(lista: Array, rng: RandomNumberGenerator) -> Array:
	var resultado := lista.duplicate()
	for i in range(resultado.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = resultado[i]
		resultado[i] = resultado[j]
		resultado[j] = tmp
	return resultado


func _distribuir_produtos(rng: RandomNumberGenerator, total: int) -> Array:
	# Distribui `total` caixas certas entre os 5 produtos da prateleira,
	# com variedade (1 de cada primeiro) e teto por produto.
	var contagens := [0, 0, 0, 0, 0]
	if total <= 0:
		return contagens
	var ordem := _embaralhar_com_rng([0, 1, 2, 3, 4], rng)
	var restantes := total
	for i in range(mini(total, PRODUTOS_OK.size())):
		contagens[ordem[i]] += 1
		restantes -= 1
	var teto := maxi(2, int(ceil(float(total) / float(PRODUTOS_OK.size()))) + 1)
	while restantes > 0:
		var candidatos: Array = []
		for i in range(PRODUTOS_OK.size()):
			if contagens[i] < teto:
				candidatos.append(i)
		if candidatos.is_empty():
			break
		contagens[candidatos[rng.randi_range(0, candidatos.size() - 1)]] += 1
		restantes -= 1
	return contagens


func _fala_resolvida(entregador_dados: Dictionary, momento: String, qtd: int, rng: RandomNumberGenerator) -> String:
	var jeito: Dictionary = FALAS[int(entregador_dados["jeito"]) % FALAS.size()]
	var variantes: Array = jeito[momento]
	var texto: String = variantes[rng.randi_range(0, variantes.size() - 1)]
	return texto.replace("{nome}", str(entregador_dados["nome"])) \
		.replace("{empresa}", str(entregador_dados["empresa"])) \
		.replace("{qtd}", str(qtd))


func _gerar_plano_partida(semente: int, apresentacao: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var quantidades: Array = [4] if apresentacao else [5, 10, 15, 20, 25]
	# Entregadores sem repetir na partida (sorteio sem reposição)
	var indices_ent := _embaralhar_com_rng(range(ENTREGADORES_POOL.size()), rng)
	# Eventos embaralhados; na 5ª onda repete um deles (sorteado)
	var eventos := _embaralhar_com_rng(EVENTOS_ONDA.duplicate(), rng)
	eventos.append(eventos[rng.randi_range(0, EVENTOS_ONDA.size() - 1)])
	if apresentacao:
		eventos = ["divergencia"]
	var plano: Array = []
	for w in range(quantidades.size()):
		var qtd: int = quantidades[w]
		var evento: String = eventos[w]
		var qtd_div := 1
		if qtd >= 10:
			qtd_div = clampi(int(round(float(qtd) * rng.randf_range(0.12, 0.22))), 1, 5)
		if evento == "falta":
			qtd_div = maxi(0, qtd_div - 1)  # a falta é o problema principal
		# Avaria/troca: 1 item da nota chega errado (conta como divergente,
		# mas estava na nota) — por isso entra 1 caixa certa a mais na conta.
		var qtd_certas_nota := qtd - qtd_div + (1 if evento in ["avaria", "troca"] else 0)
		var contagens := _distribuir_produtos(rng, qtd_certas_nota)
		var nota_contagens := contagens.duplicate()
		var itens: Array = []
		var falta_qtd := 0
		var falta_produto := ""
		var divergentes_restantes := qtd_div
		if evento == "troca" and divergentes_restantes > 0:
			# Um produto da nota é trocado por outro que não foi pedido
			var candidatos: Array = []
			for i in range(PRODUTOS_OK.size()):
				if contagens[i] > 0:
					candidatos.append(i)
			var idx: int = candidatos[rng.randi_range(0, candidatos.size() - 1)]
			contagens[idx] -= 1
			var trocado: Dictionary = PRODUTOS_TROCA[rng.randi_range(0, PRODUTOS_TROCA.size() - 1)]
			itens.append({"nome": trocado["nome"], "cor": trocado["cor"], "divergente": true,
				"motivo": "item trocado — a nota pede " + str(PRODUTOS_OK[idx]["nome"])})
			divergentes_restantes -= 1
		elif evento == "avaria" and divergentes_restantes > 0:
			# Um produto da nota chega amassado/vazando (estava na nota,
			# mas não pode ir para a mesa: conta como divergência)
			var candidatos_avaria: Array = []
			for i in range(PRODUTOS_OK.size()):
				if contagens[i] > 0:
					candidatos_avaria.append(i)
			var idx_avaria: int = candidatos_avaria[rng.randi_range(0, candidatos_avaria.size() - 1)]
			contagens[idx_avaria] -= 1
			var produto_avaria: Dictionary = PRODUTOS_OK[idx_avaria]
			itens.append({"nome": str(produto_avaria["nome"]) + " (amassado)",
				"cor": (produto_avaria["cor"] as Color).darkened(0.45), "divergente": true,
				"motivo": "caixa avariada"})
			divergentes_restantes -= 1
		elif evento == "falta":
			# A nota promete mais do que veio: falta 1-2 caixas de um item
			falta_qtd = 1 if qtd <= 10 else rng.randi_range(1, 2)
			var idx_falta := rng.randi_range(0, PRODUTOS_OK.size() - 1)
			nota_contagens[idx_falta] += falta_qtd
			falta_produto = str(PRODUTOS_OK[idx_falta]["nome"])
		# Caixas certas entregues
		var qtd_ok := 0
		for i in range(PRODUTOS_OK.size()):
			for k in range(contagens[i]):
				itens.append({"nome": PRODUTOS_OK[i]["nome"], "cor": PRODUTOS_OK[i]["cor"],
					"divergente": false, "motivo": ""})
				qtd_ok += 1
		# Divergências genéricas restantes (item fora da nota, sem repetir)
		var indices_div := _embaralhar_com_rng(range(PRODUTOS_DIVERGENTES.size()), rng)
		for d in range(divergentes_restantes):
			var produto_div: Dictionary = PRODUTOS_DIVERGENTES[indices_div[d % indices_div.size()]]
			itens.append({"nome": produto_div["nome"], "cor": produto_div["cor"],
				"divergente": true, "motivo": produto_div["motivo"]})
		# Ajuste fino: total entregue é exatamente `qtd` (teto 25)
		while itens.size() > qtd:
			itens.pop_back()
		while itens.size() < qtd:
			var produto_extra: Dictionary = PRODUTOS_OK[rng.randi_range(0, PRODUTOS_OK.size() - 1)]
			itens.append({"nome": produto_extra["nome"], "cor": produto_extra["cor"],
				"divergente": false, "motivo": ""})
			qtd_ok += 1
		itens = _embaralhar_com_rng(itens, rng)
		var nota_itens: Array = []
		var nota_total := 0
		for i in range(PRODUTOS_OK.size()):
			if nota_contagens[i] > 0:
				nota_itens.append({"nome": PRODUTOS_OK[i]["nome"], "qtd": nota_contagens[i]})
				nota_total += nota_contagens[i]
		var entregador_dados: Dictionary = ENTREGADORES_POOL[indices_ent[w % indices_ent.size()]]
		plano.append({
			"onda": w + 1, "qtd": qtd, "evento": evento,
			"qtd_ok": qtd_ok, "qtd_div": qtd - qtd_ok,
			"falta_qtd": falta_qtd, "falta_produto": falta_produto,
			"itens": itens, "nota_itens": nota_itens, "nota_total": nota_total,
			"numero_nota": rng.randi_range(1000, 9999),
			"entregador": entregador_dados,
			"escala": 1.0 if qtd <= 10 else (0.85 if qtd <= 15 else 0.72),
			"falas": {
				"chegada": _fala_resolvida(entregador_dados, "chegada", qtd, rng),
				"nota": _fala_resolvida(entregador_dados, "nota", qtd, rng),
				"divergencia": _fala_resolvida(entregador_dados, "divergencia", qtd, rng),
				"fim": _fala_resolvida(entregador_dados, "fim", qtd, rng),
			},
		})
	return plano


func _dados_onda() -> Dictionary:
	if onda_atual >= 0 and onda_atual < plano_ondas.size():
		return plano_ondas[onda_atual]
	return {}


func _prefixo_onda() -> String:
	if modo_apresentacao or plano_ondas.size() <= 1:
		return ""
	return "Onda %d de %d • " % [onda_atual + 1, plano_ondas.size()]


func _aplicar_visual_entregador(dados: Dictionary) -> void:
	# Troca uniforme/boné/pele/calça + nome/empresa do entregador da onda
	for parte in ["uniforme", "bone", "pele", "calca"]:
		if ent_partes.has(parte) and dados.has(parte):
			for mi in ent_partes[parte]:
				(mi as MeshInstance3D).material_override = _material(dados[parte])
	if rotulo_entregador_nome:
		rotulo_entregador_nome.text = str(dados.get("nome", "Entregador"))
	if rotulo_entregador_empresa:
		rotulo_entregador_empresa.text = str(dados.get("empresa", "ENTREGA\nRÁPIDA")).to_upper()


func _novo_tween_fluxo() -> Tween:
	# Tween da missão registrado: voltar ao menu mata todos de uma vez,
	# para nenhuma animação antiga brigar com a próxima partida.
	var tw := create_tween()
	tweens_fluxo.append(tw)
	return tw


func _matar_tweens_fluxo() -> void:
	for tw in tweens_fluxo:
		if is_instance_valid(tw) and (tw as Tween).is_valid():
			(tw as Tween).kill()
	tweens_fluxo.clear()


# ---------------------------------------------------------------- fluxo
func _objetivo(texto: String, dica := "") -> void:
	if texto != rotulo_objetivo.text or dica != rotulo_dica.text:
		_registrar("OBJETIVO", texto + " | " + dica)
	rotulo_objetivo.text = texto
	rotulo_dica.text = dica
	dica_principal = dica
	aviso_tempo = 0.0


func _avisar(texto: String, segundos := 6.0) -> void:
	# Claude (02/01/2027): aviso passageiro. Antes, equipar um item apagava
	# de vez a instrução da etapa, e o jogador ficava sem saber o que fazer.
	_registrar("DICA", texto)
	rotulo_dica.text = texto
	aviso_tempo = segundos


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
	if painel_pergunta:
		painel_pergunta.visible = false
	if painel_config:
		painel_config.visible = false


func _definir_menu_visivel(visivel: bool) -> void:
	# v2.8: menu é panorâmico (fachada + painel flutuante); os objetos
	# interativos antigos do galpão ficam escondidos e o técnico vira
	# mascote no pátio da empresa. Na missão, tudo isso some.
	for no in menu_objetos:
		(no as Node3D).visible = false
	if personagem:
		personagem.visible = visivel
		if visivel:
			personagem.position = Vector3(7.4, 0, -11.8)
			personagem.scale = Vector3.ONE * 1.25
		else:
			personagem.position = Vector3(3.55, 0, 2.35)
			personagem.scale = Vector3.ONE * 0.92


func _posicionar_menu_panoramico() -> void:
	# Vista de drone da frente da empresa: alto, longe, olhando a fachada
	origem_base_y = 6.0
	_alinhar_origem(Vector3(0, origem_base_y + altura_extra, -26.5), 180.0)


func _posicionar_jogador_missao() -> void:
	origem_base_y = 0.0
	_alinhar_origem(Vector3(0, altura_extra, 3.1), 0.0)


func _alinhar_origem(ponto: Vector3, giro_graus: float) -> void:
	# Claude (02/01/2027): põe a CABEÇA no ponto, olhando para o lado certo.
	# Antes só a origem ia para lá: quem ligava o óculos virado para outro
	# lado nascia de costas para o menu (David levou 2 min para achá-lo).
	var cabeca := camera.transform
	var frente := -cabeca.basis.z
	var giro_cabeca := 0.0
	if Vector2(frente.x, frente.z).length() > 0.05:
		giro_cabeca = atan2(-frente.x, -frente.z)
	var giro := deg_to_rad(giro_graus) - giro_cabeca
	origem.rotation = Vector3(0, giro, 0)
	var desvio := Basis(Vector3.UP, giro) * Vector3(cabeca.origin.x, 0, cabeca.origin.z)
	origem.position = ponto - desvio


func _reposicionar() -> void:
	# Posição inicial da cena atual (drone no menu, doca na missão)
	if etapa == 0 or etapa == 10:
		_posicionar_menu_panoramico()
	else:
		_posicionar_jogador_missao()


func _atualizar_alinhamento(delta: float) -> void:
	# No primeiro quadro o óculos ainda não mandou a posição da cabeça.
	# Espera ela chegar e assentar, e só então põe o menu na frente.
	# (1,6 m cravado é o valor de fábrica; perto de zero é pose vazia.)
	if not rastreio_visto and camera.position.y > 0.3 and not camera.position.is_equal_approx(Vector3(0, 1.6, 0)):
		rastreio_visto = true
		alinhar_em = 0.5
	if alinhar_em >= 0.0 and not transicao_fade:
		alinhar_em -= delta
		if alinhar_em < 0.0:
			_reposicionar()
			_registrar("ALINHOU", "jogador colocado de frente para a cena")


func _definir_cena_menu(visivel: bool) -> void:
	# Fachada/pátio do menu x galpão da missão (um de cada vez)
	if fachada_menu:
		fachada_menu.visible = visivel
	if caminhao:
		caminhao.visible = not visivel
	if entregador:
		entregador.visible = not visivel
	if cancela:
		cancela.visible = not visivel
	if caminhao_ambiente:
		caminhao_ambiente.visible = not visivel
	if pochete:
		pochete.visible = not visivel
	_definir_menu_visivel(visivel)


func _fechar_pochete_forcado() -> void:
	pochete_aberta = false
	pochete_cooldown = 0.0
	if pochete_tampa:
		pochete_tampa.rotation = Vector3.ZERO
	if pochete and pochete.has_meta("area_guardar"):
		(pochete.get_meta("area_guardar") as Area3D).collision_layer = 0
	for id in itens_pochete:
		var dados: Dictionary = itens_pochete[id]
		(dados["no"] as Node3D).visible = false
		(dados["area"] as Area3D).collision_layer = 0


func _transicao_fade(meio: Callable) -> void:
	# Tela escurece, troca a cena no escuro e clareia (Jogar -> pergunta
	# -> tutorial/partida). Cliques ficam bloqueados durante a transição.
	if transicao_fade:
		return
	transicao_fade = true
	fade_quad.visible = true
	var definir_alfa := func(valor: float) -> void:
		fade_material.set_shader_parameter("alfa", valor)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(definir_alfa, 0.0, 1.0, 0.45)
	tw.tween_callback(meio)
	tw.tween_method(definir_alfa, 1.0, 0.0, 0.45)
	tw.tween_callback(func() -> void:
		fade_quad.visible = false
		transicao_fade = false)


func _mostrar_abertura() -> void:
	# Ao abrir, já cai no menu principal panorâmico (sem tela intermediária)
	_mostrar_menu()


func _mostrar_menu() -> void:
	_matar_tweens_fluxo()
	partida_ativa = false
	tutorial_guiado = false
	if botao_pular_tutorial:
		botao_pular_tutorial.visible = false
	if not caixa_segurada.is_empty():
		caixa_segurada = {}
		mao_segurando = null
	for c in caixas:
		(c["no"] as Node3D).queue_free()
	caixas.clear()
	_guardar_item_equipado(false)
	_fechar_pochete_forcado()
	animando = false
	caminhando = false
	caminhao_andando = false
	etapa = 0
	_esconder_paineis()
	_definir_cena_menu(true)
	_posicionar_menu_panoramico()
	painel_menu.position = Vector3(0, 7.15 + altura_extra, -23.0)
	painel_menu.rotation_degrees = Vector3(0, 180, 0)
	painel_menu.visible = true
	if rotulo_timer:
		rotulo_timer.text = ""
	_objetivo("Itaplayse Minigame Logística", "Aponte para JOGAR e aperte o gatilho.")


func _perguntar_tutorial() -> void:
	# Painel sci-fi ancorado no mundo, sobre a vista da empresa.
	# Pergunta sempre (professor pode pular pelos alunos), mesmo com a
	# flag de tutorial feito salva nas configurações.
	etapa = 10
	_esconder_paineis()
	_definir_cena_menu(true)
	_posicionar_menu_panoramico()
	rotulo_pergunta_extra.text = "Você já fez o tutorial — pode pular se quiser." if tutorial_feito else ""
	_ancorar_painel(painel_pergunta)
	painel_pergunta.visible = true
	_objetivo("Tutorial guiado?", "SIM para aprender jogando, NÃO para ir direto à partida.")


func _iniciar_partida_normal() -> void:
	_iniciar_jogo(false)


func _iniciar_partida_apresentacao() -> void:
	_iniciar_jogo(true)


func _iniciar_tutorial_guiado() -> void:
	# Tutorial jogável: 1) andar/teleporte 2) pochete+equipar
	# 3) falar com o entregador 4) conferir a nota fiscal. Depois,
	# entra direto na partida procedural.
	tutorial_guiado = true
	tutorial_passo = 0
	partida_ativa = false
	pontos = 0
	erros = 0
	acertos = 0
	_matar_tweens_fluxo()
	for c in caixas:
		(c["no"] as Node3D).queue_free()
	caixas.clear()
	_guardar_item_equipado(false)
	_fechar_pochete_forcado()
	_esconder_paineis()
	_definir_cena_menu(false)
	_posicionar_jogador_missao()
	if botao_pular_tutorial:
		botao_pular_tutorial.visible = true
	_aplicar_visual_entregador(ENTREGADORES_POOL[0])
	caminhao.position = Vector3(-2.9, 0, -10.6)
	caminhao_saiu = false
	porta_bau_esq.rotation = Vector3.ZERO
	porta_bau_dir.rotation = Vector3.ZERO
	prancheta_entregador.visible = true
	prancheta_mesa.visible = false
	cancela.rotation = Vector3.ZERO
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	entregador.position = Vector3(-1.7, 0, -7.1)
	entregador.rotation = Vector3.ZERO
	rotulo_dialogo.text = ""
	etapa = 11
	animando = false
	caminhando = false
	_objetivo("Tutorial 1 de 4 — Ande até o anel amarelo.", "Analógico esquerdo para andar, ou aponte para o chão e aperte A/X para teleportar.")
	_tocar("bip", -10.0)


func _tutorial_chamar_entregador() -> void:
	etapa = 1
	animando = true
	caminhando = true
	_objetivo("Tutorial 3 de 4 — O entregador está chegando...", "Ele vem andando do caminhão até você, com a nota fiscal.")
	var tw := _novo_tween_fluxo()
	tw.tween_property(entregador, "position", Vector3(-1.15, 0, -2.55), 3.4)
	tw.tween_callback(_entregador_chegou)


func _encerrar_tutorial_guiado(concluiu: bool) -> void:
	if concluiu:
		tutorial_feito = true
		_salvar_config()
	tutorial_guiado = false
	if botao_pular_tutorial:
		botao_pular_tutorial.visible = false
	_transicao_fade(_iniciar_partida_normal)


func _texto_opcoes() -> String:
	var volumes := ["Baixo", "Médio", "Alto"]
	var graficos := ["Leve", "Médio", "Alto"]
	var proj := "desligada"
	if projecao_ligada:
		proj = "LIGADA — abra no navegador do projetor:\n" + _endereco_projecao()
	return "Volume geral: %d%%  •  Gráficos: %s\nPassthrough: %s (padrão: imersivo)\nProjeção: %s%s" % [int(round(vol_geral * 100.0)), graficos[grafico_nivel], "ligado" if passthrough_ligado else "desligado", proj, aviso_opcoes]


func _aplicar_volume() -> void:
	var niveis := [0.35, 0.7, 1.0]
	vol_geral = niveis[volume_nivel]
	_aplicar_volumes()
	_atualizar_config_ui()
	_salvar_config()


func _aplicar_graficos() -> void:
	# Leve prioriza fluidez; alto capricha no anti-aliasing e liga a sombra
	# suave do sol (e a da omni da doca). Omnis quentes sem sombra nos
	# níveis leve/médio; nada piscando em nível nenhum.
	# Claude (01/01/2027): no vídeo, a imagem começou a tremer ao ligar o
	# nível Alto e parou ao voltar para Leve, sinal de sobrecarga. Os três
	# níveis agora mudam só nitidez e luzes, sem sombra em tempo real.
	get_viewport().msaa_3d = Viewport.MSAA_2X
	# Claude (02/01/2027): escala fixa em 1.0. Outro valor também passa a
	# imagem por um buffer extra, suspeito do travamento.
	get_viewport().scaling_3d_scale = 1.0
	if luz_sol:
		luz_sol.shadow_enabled = false
	for i in range(luzes_omni.size()):
		var omni: OmniLight3D = luzes_omni[i]
		omni.visible = grafico_nivel >= 1 or i < 2
		omni.shadow_enabled = false
	if poeira_doca:
		# Poeira só no Alto, para tirar mais um suspeito do teste.
		poeira_doca.visible = grafico_nivel >= 2
		poeira_doca.emitting = grafico_nivel >= 2


func _alternar_passthrough() -> void:
	# v2.4: só age (e só avisa) se o jogador pediu nas Opções.
	if not painel_opcoes.visible:
		return
	aviso_opcoes = ""
	var interface_xr := XRServer.find_interface("OpenXR")
	if interface_xr == null:
		aviso_opcoes = "\nPassthrough indisponível aqui; imersivo segue ligado."
		return
	if passthrough_ligado:
		interface_xr.stop_passthrough()
		passthrough_ligado = false
	elif interface_xr.is_passthrough_supported() and interface_xr.start_passthrough():
		passthrough_ligado = true
	else:
		aviso_opcoes = "\nPassthrough não liberado neste aparelho;\no modo imersivo é o padrão do jogo."


const TUTORIAL_PAGINAS := [
	"1) CONTROLES\nAponte com o controle e aperte\no GATILHO para clicar e pegar caixas.\nAndar: analógico esquerdo.\nTeleporte: botão A. Giro: analógico direito.\nPochete de itens: botão B ou Y.\nSentado/em pé: nas Configurações.",
	"2) A CHEGADA\nO entregador vem andando até você\ne entrega a NOTA FISCAL. Confira a nota\ne aperte a ALAVANCA da portaria para\nautorizar o caminhão entrar na doca.",
	"3) CONFERÊNCIA E ESTOQUE\nConfira caixa por caixa: certa vai para\na MESA; errada ou avariada, para o\npalete vermelho DIVERGÊNCIAS. Depois\nlance cada item no SISTEMA e guarde\ncada caixa no vão da prateleira.",
	"4) POCHETE DE ITENS\nO botão B ou Y abre e fecha a pochete.\nAponte para um item e aperte o gatilho:\nleitor bipa caixa, estilete abre caixa\nda mesa, caneta assina a nota e fita\nlacra a caixa avariada. Tudo bônus!",
]


func _mostrar_tutorial(apresentacao: bool) -> void:
	tutorial_apresentacao = apresentacao
	tutorial_pagina = 0
	_esconder_paineis()
	rotulo_tutorial.text = TUTORIAL_PAGINAS[0]
	painel_tutorial.visible = true
	_objetivo("Mini tutorial — rapidinho!", "PRÓXIMO para continuar ou PULAR para jogar direto.")


func _iniciar_jogo(apresentacao: bool) -> void:
	# Partida procedural: semente nova a cada Jogar (ordem, eventos,
	# quantidades e divergências mudam). Normal = 5 ondas de
	# 5/10/15/20/25 caixas (~25 min); Apresentação = 1 onda curta.
	# Claude (01/01/2027): mata as animações da partida anterior. Ao
	# reiniciar pela pausa com o caminhão chegando, a descarga antiga
	# continuava e pulava a etapa da partida nova.
	_matar_tweens_fluxo()
	caminhao_andando = false
	modo_apresentacao = apresentacao
	tutorial_guiado = false
	if botao_pular_tutorial:
		botao_pular_tutorial.visible = false
	semente_partida = int(Time.get_unix_time_from_system()) ^ randi()
	plano_ondas = _gerar_plano_partida(semente_partida, apresentacao)
	onda_atual = 0
	pontos = 0
	erros = 0
	acertos = 0
	caixas_conferidas_total = 0
	divergencias_total = 0
	tempo_partida = 0.0
	ultimo_segundo_timer = -1
	tempo_inicio = Time.get_ticks_msec() / 1000.0
	partida_ativa = true
	_esconder_paineis()
	_definir_cena_menu(false)
	_posicionar_jogador_missao()
	_tocar("clique")
	_iniciar_onda()


func _iniciar_onda() -> void:
	# (Re)começa o fluxo da onda: entregador novo, caixas novas, cena
	# resetada; pontuação e timer da partida continuam acumulando.
	var dados := _dados_onda()
	bonus_assinatura = false
	_esconder_paineis()
	_criar_caixas()
	lancados.clear()
	for i in botoes_lancamento:
		(botoes_lancamento[i] as Node3D).visible = true
	botao_confirmar.visible = false
	caminhao.position = Vector3(-2.9, 0, -10.6)
	caminhao_saiu = false
	porta_bau_esq.rotation = Vector3.ZERO
	porta_bau_dir.rotation = Vector3.ZERO
	prancheta_entregador.visible = true
	prancheta_mesa.visible = false
	cancela.rotation = Vector3.ZERO
	alavanca.rotation_degrees = Vector3(0, 0, 38)
	_aplicar_visual_entregador(dados.get("entregador", {}))
	entregador.position = Vector3(-1.7, 0, -7.1)
	entregador.rotation = Vector3.ZERO
	rotulo_dialogo.text = ""
	etapa = 1
	animando = true
	caminhando = true
	var entregador_dados: Dictionary = dados.get("entregador", {})
	_objetivo(_prefixo_onda() + "Etapa 1 de 6 — O entregador está chegando...",
		"%s, da %s, traz %d caixas." % [str(entregador_dados.get("nome", "Entregador")),
			str(entregador_dados.get("empresa", "")), int(dados.get("qtd", 0))])
	var tw := _novo_tween_fluxo()
	tw.tween_property(entregador, "position", Vector3(-1.15, 0, -2.55), 3.4)
	tw.tween_callback(_entregador_chegou)


func _entregador_chegou() -> void:
	caminhando = false
	animando = false
	if etapa == 1:
		if tutorial_guiado:
			_objetivo("Tutorial 3 de 4 — Fale com o entregador.", "Aponte para o entregador e aperte o gatilho.")
		else:
			_objetivo(_prefixo_onda() + "Etapa 1 de 6 — Fale com o entregador.", "Aponte para o entregador e aperte o gatilho.")
		_tocar("bip", -10.0)


func _autorizar_caminhao() -> void:
	etapa = 8
	animando = true
	_pontuar(80, true)
	_objetivo(_prefixo_onda() + "Etapa 3 de 6 — Caminhão autorizado! 🚚", "Cancela abrindo... o caminhão entra de ré na doca.")
	_tocar("acerto")
	var tw := _novo_tween_fluxo()
	tw.tween_property(alavanca, "rotation_degrees:z", -38.0, 0.45)
	tw.parallel().tween_property(cancela, "rotation_degrees:z", 78.0, 1.4)
	tw.tween_callback(func() -> void: caminhao_andando = true)
	tw.tween_property(caminhao, "position:z", -4.6, 4.6)
	for i in range(5):
		tw.parallel().tween_callback(func() -> void: _tocar("bip", -8.0)).set_delay(float(i) * 0.9)
	tw.tween_callback(_descarregar)


func _descarregar() -> void:
	caminhao_andando = false
	var tw_portas := _novo_tween_fluxo()
	tw_portas.tween_property(porta_bau_esq, "rotation_degrees:y", -118.0, 0.9)
	tw_portas.parallel().tween_property(porta_bau_dir, "rotation_degrees:y", 118.0, 0.9)
	tw_portas.tween_interval(0.35)
	_objetivo(_prefixo_onda() + "Etapa 4 de 6 — Descarregando a mercadoria...", "As caixas saem do baú para a área de conferência.")
	# Entregador vai para o lado do baú acompanhar a descarga
	caminhando = true
	var tw_e := _novo_tween_fluxo()
	tw_e.tween_property(entregador, "position", Vector3(-6.0, 0, -2.3), 1.8)  # antes parava na frente do quadro
	tw_e.tween_callback(func() -> void: caminhando = false)
	var tw := _novo_tween_fluxo()
	tw.tween_interval(1.25)  # espera as portas do baú abrirem
	var tempo_caixa := clampf(4.5 / float(maxi(caixas.size(), 1)), 0.16, 0.65)
	for c in caixas:
		var no: Node3D = c["no"]
		var destino: Vector3 = c["pos_fila"]
		tw.tween_callback(func() -> void:
			no.visible = true
			no.global_position = Vector3(-2.9, 1.25, -3.1)
			_tocar("caixa", -10.0))
		tw.tween_property(no, "global_position", destino, tempo_caixa)
		tw.tween_interval(0.02)
	tw.tween_callback(_descarga_pronta)


func _descarga_pronta() -> void:
	animando = false
	# Caminhão sai da doca depois de descarregar (não fica atrapalhando)
	if not caminhao_saiu:
		caminhao_saiu = true
		var tw_sai := _novo_tween_fluxo()
		tw_sai.tween_interval(2.2)
		tw_sai.tween_callback(func() -> void: caminhao_andando = true)
		tw_sai.tween_property(caminhao, "position:z", -12.5, 5.0)
		tw_sai.tween_callback(func() -> void:
			caminhao_andando = false
			var tw_fecha := _novo_tween_fluxo()
			tw_fecha.tween_property(cancela, "rotation_degrees:z", 0.0, 1.2))
	for c in caixas:
		c["estado"] = "doca"
	etapa = 3
	_objetivo(_prefixo_onda() + "Etapa 4 de 6 — Confira a mercadoria caixa por caixa.", "Pegue cada caixa com o gatilho: certa vai para a MESA, errada/avariada vai para DIVERGÊNCIAS.")
	_tocar("instrucao_conferir")


func _texto_nota() -> String:
	if tutorial_guiado:
		return "NOTA FISCAL nº 0001 (treino)\nMercado Bom Preço\n\n2 caixas  •  Arroz 5 kg\n1 caixa  •  Leite 1 L\n\nTotal: 3 caixas"
	var dados := _dados_onda()
	var entregador_dados: Dictionary = dados.get("entregador", {})
	var linhas := "NOTA FISCAL nº %d\nMercado Bom Preço\nTransportadora: %s\n\n" % [
		int(dados.get("numero_nota", 1042)), str(entregador_dados.get("empresa", "TransRápida"))]
	for item in dados.get("nota_itens", []):
		linhas += "%d caixa(s)  •  %s\n" % [int(item["qtd"]), str(item["nome"])]
	linhas += "Total: %d caixas" % int(dados.get("nota_total", 0))
	return linhas


func _ao_clicar(tipo: String, id: String, mao: XRController3D) -> void:
	_registrar("CLIQUE", "%s:%s com a mão %s" % [tipo, id, _nome_mao(mao)])
	match tipo:
		"botao":
			_ao_clicar_botao(id)
		"entregador":
			if etapa == 1 and not animando:
				if tutorial_guiado:
					_dialogo("Seu Jorge: “Bom dia! No treino é assim:\neu entrego a nota fiscal e você confere.”")
				else:
					var falas_onda: Dictionary = _dados_onda().get("falas", {})
					var nome_ent := str(_dados_onda().get("entregador", {}).get("nome", "Entregador"))
					_dialogo(nome_ent + ": “" + str(falas_onda.get("chegada", "Bom dia! Chegou a entrega.")) + "”")
				_tocar("entregador_chegada")
				if not tutorial_guiado:
					_pontuar(50, true)
				etapa = 2
				# Entrega a prancheta: sai da mão dele, aparece na mesa
				prancheta_entregador.visible = false
				prancheta_mesa.visible = true
				rotulo_nota.text = _texto_nota()
				(botao_nota.get_child(1) as Label3D).text = "✓ CONFERI A NOTA"
				painel_terminal.visible = false
				painel_nota.visible = true
				if tutorial_guiado:
					_objetivo("Tutorial 4 de 4 — Confira a nota fiscal.", "Leia os itens na prancheta da mesa e aperte CONFERI A NOTA.")
				else:
					_objetivo(_prefixo_onda() + "Etapa 2 de 6 — Confira a nota fiscal.", "Leia os itens e aperte CONFERI A NOTA: laser + gatilho, ou encoste o dedo no botão.")
				# Entregou a nota: sai da frente andando para o lado
				caminhando = true
				var tw_e := _novo_tween_fluxo()
				tw_e.tween_property(entregador, "position", Vector3(-0.35, 0, -3.3), 1.3)
				tw_e.tween_callback(func() -> void: caminhando = false)
			elif etapa != 0 and etapa != 10:
				if tutorial_guiado:
					_dialogo("Seu Jorge: “Confere a nota ali na mesa,\ncom calma, que eu aguardo.”")
				else:
					var falas_onda2: Dictionary = _dados_onda().get("falas", {})
					var nome_ent2 := str(_dados_onda().get("entregador", {}).get("nome", "Entregador"))
					_dialogo(nome_ent2 + ": “" + str(falas_onda2.get("divergencia", "Qualquer divergência, separa no palete vermelho.")) + "”")
				_tocar("entregador_divergencia")
		"autorizar":
			if etapa == 7 and not animando:
				_autorizar_caminhao()
			elif etapa < 7 and etapa > 0:
				_avisar("Primeiro fale com o entregador e confira a nota.")
		"nota":
			if etapa in [2, 3, 4, 5, 7, 8]:  # pode reler a nota quando quiser
				rotulo_nota.text = _texto_nota()
				(botao_nota.get_child(1) as Label3D).text = "✓ CONFERI A NOTA" if etapa == 2 else "FECHAR A NOTA"
				painel_terminal.visible = false
				painel_nota.visible = true
				_tocar("clique")
			else:
				_avisar("A nota fiscal fica na mesa de conferência.")
		"terminal":
			if etapa == 4:
				rotulo_terminal.text = "SISTEMA DO MERCADO — LANÇAMENTO\nNota fiscal nº %d • lance item por item" % int(_dados_onda().get("numero_nota", 1042))
				for i in botoes_lancamento:
					var nome_produto := str(PRODUTOS_OK[int(i)]["nome"])
					var presente: bool = produtos_onda.has(nome_produto)
					(botoes_lancamento[i] as Node3D).visible = presente and not lancados.has(int(i))
					if presente:
						((botoes_lancamento[i] as Node3D).get_child(1) as Label3D).text = \
							"⌨ LANÇAR: %s ×%d" % [nome_produto, int(produtos_onda[nome_produto])]
				botao_confirmar.visible = lancados.size() >= lancamentos_necessarios
				painel_nota.visible = false
				painel_terminal.visible = true
				_tocar("clique")
			elif etapa < 4 and etapa > 0:
				_avisar("Primeiro confira a mercadoria; o lançamento vem depois.")
		"caixa":
			_pegar_caixa(int(id), mao)
		"item_pochete":
			if _mao_pode_interagir(mao):
				_equipar_item(id, mao)
			else:
				_avisar("Use a mão dominante para pegar o item (troque em Configurações).")
		"pochete":
			if item_equipado != "" and (mao == mao_equipando or _mao_pode_interagir(mao)):
				_guardar_item_equipado()


func _ao_clicar_botao(id: String) -> void:
	if id.begins_with("slider_"):
		var resto := id.trim_prefix("slider_")
		var valores := {"geral": vol_geral, "musica": vol_musica, "efeitos": vol_efeitos, "vozes": vol_vozes}
		if resto.ends_with("_menos"):
			var chave := resto.trim_suffix("_menos")
			_definir_volume(chave, float(valores[chave]) - 0.1)
		elif resto.ends_with("_mais"):
			var chave := resto.trim_suffix("_mais")
			_definir_volume(chave, float(valores[chave]) + 0.1)
		else:
			# Clique direto no trilho: posição do laser vira o valor
			var local := painel_config.to_local(ultimo_ponto_mira)
			_definir_volume(resto, (local.x - 0.18) / 0.78 + 0.5)
		_tocar("clique", -10.0)
		return
	match id:
		"pausa_continuar":
			_fechar_pausa()
			return
		"pausa_config", "opt_config":
			config_origem = "pausa" if pausado else "opcoes"
			painel_pausa.visible = false
			painel_opcoes.visible = false
			_ancorar_painel(painel_config)
			_atualizar_config_ui()
			painel_config.visible = true
			_tocar("clique")
			return
		"config_voltar":
			painel_config.visible = false
			if config_origem == "pausa" and pausado:
				_ancorar_painel(painel_pausa)
				painel_pausa.visible = true
			else:
				_mostrar_menu()
			_tocar("clique")
			return
		"pausa_reiniciar":
			var apresentacao := modo_apresentacao
			_fechar_pausa(false)
			if etapa != 0 and etapa != 10:
				_iniciar_jogo(apresentacao)
			else:
				_mostrar_menu()
			return
		"pausa_como":
			painel_pausa.visible = false
			tutorial_pagina = 0
			rotulo_tutorial.text = TUTORIAL_PAGINAS[0]
			_ancorar_painel(painel_tutorial)
			painel_tutorial.visible = true
			_tocar("clique")
			return
		"pausa_sobre":
			painel_pausa.visible = false
			_ancorar_painel(painel_sobre)
			painel_sobre.visible = true
			_tocar("clique")
			return
		"pausa_sair":
			_fechar_pausa(false)
			_mostrar_menu()
			return
		"cfg_mao":
			mao_dominante = (mao_dominante + 1) % 3
			_atualizar_config_ui()
			_salvar_config()
			_tocar("clique")
			return
		"cfg_teleporte":
			teleporte_ligado = not teleporte_ligado
			_atualizar_config_ui()
			_salvar_config()
			_tocar("clique")
			return
		"cfg_analogico":
			analogico_ligado = not analogico_ligado
			_atualizar_config_ui()
			_salvar_config()
			_tocar("clique")
			return
		"cfg_vinheta":
			vinheta_ligada = not vinheta_ligada
			_atualizar_config_ui()
			_salvar_config()
			_tocar("clique")
			return
		"cfg_sentado":
			_alternar_sentado()
			_atualizar_config_ui()
			return
		"cfg_graficos":
			grafico_nivel = (grafico_nivel + 1) % 3
			_aplicar_graficos()
			_atualizar_config_ui()
			_salvar_config()
			_tocar("clique")
			return
	if transicao_fade:
		return
	if etapa != 0 and id in ["comecar_normal", "comecar_apresentacao", "opcoes", "sobre", "projetar", "entrar", "sair_jogo"]:
		return
	if id.begins_with("lancar_") and etapa == 4:
		var i := int(id.trim_prefix("lancar_"))
		if not lancados.has(i):
			lancados[i] = true
			(botoes_lancamento[i] as Node3D).visible = false
			_tocar("bip")
			_pontuar(30, true)
			if lancados.size() >= lancamentos_necessarios:
				botao_confirmar.visible = true
				rotulo_terminal.text = "Todos os itens lançados! ✓\nConfirme a verificação para liberar o estoque."
		return
	match id:
		"entrar":
			_tocar("clique")
			_mostrar_menu()
		"comecar_normal":
			_tocar("clique")
			_transicao_fade(_perguntar_tutorial)
		"comecar_apresentacao":
			_tocar("clique")
			_transicao_fade(_iniciar_partida_apresentacao)
		"tutorial_sim":
			if etapa == 10:
				_tocar("clique")
				_transicao_fade(_iniciar_tutorial_guiado)
		"tutorial_nao":
			if etapa == 10:
				_tocar("clique")
				_transicao_fade(_iniciar_partida_normal)
		"tutorial_pular_guiado":
			if tutorial_guiado:
				_tocar("clique")
				_encerrar_tutorial_guiado(false)
		"sair_jogo":
			_tocar("clique")
			if caixa_preta:
				caixa_preta.encerrar()
			get_tree().quit()
		"tutorial_proximo":
			tutorial_pagina += 1
			_tocar("clique")
			if tutorial_pagina >= TUTORIAL_PAGINAS.size():
				painel_tutorial.visible = false
				if pausado:
					_ancorar_painel(painel_pausa)
					painel_pausa.visible = true
				else:
					_iniciar_jogo(tutorial_apresentacao)
			else:
				rotulo_tutorial.text = TUTORIAL_PAGINAS[tutorial_pagina]
		"tutorial_pular":
			painel_tutorial.visible = false
			if pausado:
				_ancorar_painel(painel_pausa)
				painel_pausa.visible = true
			else:
				_iniciar_jogo(tutorial_apresentacao)
		"projetar":
			_esconder_paineis()
			_atualizar_painel_projecao()
			_ancorar_painel(painel_projecao)
			painel_projecao.visible = true
			_tocar("clique")
		"opt_projecao_painel":
			_alternar_projecao()
			_atualizar_painel_projecao()
			_tocar("clique")
		"opcoes":
			# Claude (01/01/2027): abre direto as configurações. O painel
			# intermediário tinha botões sobrepostos e repetia as opções.
			_esconder_paineis()
			config_origem = "opcoes"
			_atualizar_config_ui()
			_ancorar_painel(painel_config)
			painel_config.visible = true
			_tocar("clique")
		"sobre":
			_esconder_paineis()
			_ancorar_painel(painel_sobre)
			painel_sobre.visible = true
			_tocar("clique")
		"voltar_menu":
			_tocar("clique")
			if pausado:
				painel_sobre.visible = false
				_ancorar_painel(painel_pausa)
				painel_pausa.visible = true
			else:
				_mostrar_menu()
		"opt_volume":
			volume_nivel = (volume_nivel + 1) % 3
			_aplicar_volume()
			rotulo_opcoes.text = _texto_opcoes()
			_tocar("acerto")
		"opt_graficos":
			grafico_nivel = (grafico_nivel + 1) % 3
			_aplicar_graficos()
			_atualizar_config_ui()
			_salvar_config()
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
			if etapa != 2:
				_tocar("clique")
			if etapa == 2 and tutorial_guiado:
				_tocar("acerto")
				_dialogo("Seu Jorge: “Isso aí! Nota conferida.\nAgora é pra valer: bom turno!”")
				_encerrar_tutorial_guiado(true)
			elif etapa == 2:
				_pontuar(100, true)
				if item_equipado in ["caneta", "prancheta"] and not bonus_assinatura:
					bonus_assinatura = true
					_pontuar(40, true)
				etapa = 7
				_objetivo(_prefixo_onda() + "Etapa 3 de 6 — Autorize a entrada do caminhão.", "Vá até o poste AUTORIZAR ENTRADA, perto da portaria, e aperte o gatilho nele.")
				_tocar("bip")
		"confirmar_lancamento":
			painel_terminal.visible = false
			if etapa == 4:
				_tocar("bip")
				_pontuar(150, true)
				if int(_dados_onda().get("falta_qtd", 0)) > 0:
					_pontuar(100, true)
					_dialogo("Sistema: falta de %d caixa(s) de %s registrada. +100" % [
						int(_dados_onda()["falta_qtd"]), str(_dados_onda()["falta_produto"])])
				etapa = 5
				_objetivo(_prefixo_onda() + "Etapa 6 de 6 — Guarde no estoque e reabasteça.", "Pegue as caixas da mesa e coloque cada uma no vão com o nome do produto.")
				_tocar("instrucao_guardar")
		"reiniciar":
			_tocar("clique")
			if modo_apresentacao:
				_transicao_fade(_iniciar_partida_apresentacao)
			else:
				_transicao_fade(_perguntar_tutorial)
		"voltar_menu_final":
			_tocar("clique")
			_transicao_fade(_mostrar_menu)


func _pontuar(valor: int, acerto: bool) -> void:
	pontos = maxi(0, pontos + valor)
	_registrar("PONTOS", "%+d (%s) | total %d" % [valor, "acerto" if acerto else "erro", pontos])
	if acerto:
		acertos += 1
		_tocar("acerto")
	else:
		erros += 1
		_tocar("erro")


func _pegar_caixa(indice: int, mao: XRController3D) -> void:
	if not caixa_segurada.is_empty():
		return
	if indice < 0 or indice >= caixas.size():
		return
	var c: Dictionary = caixas[indice]
	if c["estado"] == "prateleira" or c["estado"] == "divergencia_ok":
		return
	if etapa != 3 and etapa != 5:
		_avisar("Primeiro lance os itens: aponte para a tela SISTEMA, à direita da mesa." if etapa == 4
			else "Ainda não é hora de mexer nas caixas.")
		return
	if etapa == 5 and c["estado"] != "conferencia_ok":
		return
	caixa_segurada = c
	mao_segurando = mao
	c["estado"] = "segurada"
	c.erase("vaga")
	_registrar("CAIXA", "pegou a nº %d (%s)" % [indice, str(c["nome"])])
	if not c["inspecionada"]:
		c["inspecionada"] = true
		_pontuar(20, true)
	if item_equipado == "leitor-codigo-barras" and not c.get("bipada", false):
		c["bipada"] = true
		_tocar("bip")
		_pontuar(15, true)
		_avisar("Código de barras bipado! +15 pontos. 📟")
	_tocar("caixa")


func _soltar_caixa() -> void:
	if caixa_segurada.is_empty():
		return
	var c := caixa_segurada
	caixa_segurada = {}
	mao_segurando = null
	var no: Node3D = c["no"]
	var pos := no.global_position
	_registrar("CAIXA", "soltou %s em (%.2f, %.2f, %.2f)" % [str(c["nome"]), pos.x, pos.y, pos.z])
	if etapa == 3:
		if _dentro_da_zona(pos, ZONA_CONFERENCIA):
			if not c["divergente"]:
				c["estado"] = "conferencia_ok"
				_encaixar_na_mesa(c)
				# Só na primeira vez: dava para somar +100 sem parar
				# pegando e soltando a mesma caixa.
				if not c.get("pontuada", false):
					c["pontuada"] = true
					_pontuar(100, true)
				_objetivo(_prefixo_onda() + "Etapa 4 de 6 — Caixa certa na mesa! ✓", _restantes_texto())
			else:
				c["estado"] = "doca"
				_pontuar(-50, false)
				_objetivo("Ops! Essa caixa é divergência: " + str(c["motivo"]) + ".", "Leve para o palete vermelho de DIVERGÊNCIAS.")
		elif _dentro_da_zona(pos, ZONA_DIVERGENCIA):
			if c["divergente"]:
				c["estado"] = "divergencia_ok"
				_encaixar_divergencia(c)
				_pontuar(150, true)
				_objetivo(_prefixo_onda() + "Etapa 4 de 6 — Divergência separada! ✓", _restantes_texto())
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
		if alvo != Vector3.ZERO and pos.distance_to(alvo) < 0.95:
			var ja_guardadas := 0
			for outra in caixas:
				if outra != c and outra["estado"] == "prateleira" and outra["nome"] == c["nome"]:
					ja_guardadas += 1
			var escala: float = c.get("escala", 1.0)
			c["estado"] = "prateleira"
			if escala >= 0.99:
				no.global_position = alvo + Vector3(0, _altura_no_vao(ja_guardadas, escala), 0)
			else:
				no.global_position = alvo + Vector3(0,
					-0.28 * (1.0 - escala) + _altura_no_vao(ja_guardadas / 2, escala),
					-0.23 if ja_guardadas % 2 == 0 else 0.23)
			no.rotation = Vector3(0, deg_to_rad(-90), 0)
			_pontuar(120, true)
			_tocar("caixa")
			_verificar_fim_jogo()
		else:
			c["estado"] = "conferencia_ok"
			c["velocidade_y"] = 0.0
			if _dentro_da_zona(pos, ZONA_CONFERENCIA):
				_encaixar_na_mesa(c)
			_objetivo(_prefixo_onda() + "Etapa 6 de 6 — Quase!", "Solte a caixa bem em frente ao vão com o nome “" + str(c["nome"]) + "”.")
	else:
		c["estado"] = "doca"
		c["velocidade_y"] = 0.0


func _altura_no_vao(andar: int, escala: float) -> float:
	# Três prateleiras a cada 0,67 m; o que passar disso empilha no topo.
	return float(mini(andar, 2)) * 0.67 + float(maxi(andar - 2, 0)) * 0.56 * escala


func _dentro_da_zona(pos: Vector3, zona: Dictionary) -> bool:
	var centro: Vector3 = zona["centro"]
	return Vector2(pos.x - centro.x, pos.z - centro.z).length() <= float(zona["raio"])


func _encaixar_na_mesa(c: Dictionary) -> void:
	# Claude (02/01/2027): cada caixa ocupa uma vaga livre. Antes contava as
	# caixas: tirar uma e pôr outra colocava as duas no mesmo lugar.
	var ocupadas := {}
	for outra in caixas:
		if outra != c and outra["estado"] == "conferencia_ok" and outra.has("vaga"):
			ocupadas[int(outra["vaga"])] = true
	var vaga := 0
	while ocupadas.has(vaga):
		vaga += 1
	c["vaga"] = vaga
	var escala: float = c.get("escala", 1.0)
	var passo := 0.60 * escala
	var colunas := maxi(3, int(1.9 / passo))
	var fileiras := maxi(2, int(1.05 / passo))
	c["por_camada"] = colunas * fileiras
	var dentro := vaga % (colunas * fileiras)
	var no: Node3D = c["no"]
	no.global_position = Vector3(
		-float(colunas - 1) * passo / 2.0 + float(dentro % colunas) * passo,
		_altura_na_mesa(c),
		-1.5 - float(fileiras - 1) * passo / 2.0 + float(dentro / colunas) * passo)
	no.rotation = Vector3.ZERO
	c["velocidade_y"] = 0.0
	_tocar("caixa")


func _altura_na_mesa(c: Dictionary) -> float:
	# Em cima da mesa, mais as caixas que estão embaixo na mesma vaga. A
	# gravidade não sabia da pilha e afundava a 2ª camada dentro da 1ª.
	var escala: float = c.get("escala", 1.0)
	var embaixo := 0
	if c.has("vaga"):
		for outra in caixas:
			if outra != c and outra["estado"] == "conferencia_ok" and outra.has("vaga") \
					and int(outra["vaga"]) < int(c["vaga"]) \
					and int(outra["vaga"]) % int(c["por_camada"]) == int(c["vaga"]) % int(c["por_camada"]):
				embaixo += 1
	return 0.93 + 0.28 * escala + float(embaixo) * 0.56 * escala


func _encaixar_divergencia(c: Dictionary) -> void:
	var indice := 0
	for outra in caixas:
		if outra["estado"] == "divergencia_ok" and outra != c:
			indice += 1
	var escala: float = c.get("escala", 1.0)
	var passo := 0.60 * escala
	var colunas := 3
	var por_camada := colunas * 3
	var camada := indice / por_camada
	var dentro := indice % por_camada
	var no: Node3D = c["no"]
	no.global_position = Vector3(
		-3.1 - float(colunas - 1) * passo / 2.0 + float(dentro % colunas) * passo,
		0.18 + 0.28 * escala + float(camada) * 0.56 * escala,
		-0.4 - passo + float(dentro / colunas) * passo)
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
	# A nota aberta tampava o SISTEMA: no teste 3 custou 50 s para achá-lo.
	painel_nota.visible = false
	var dados := _dados_onda()
	caixas_conferidas_total += int(dados.get("qtd_ok", 0))
	divergencias_total += int(dados.get("qtd_div", 0))
	var nome_ent := str(dados.get("entregador", {}).get("nome", "Entregador"))
	if int(dados.get("falta_qtd", 0)) > 0:
		_dialogo(nome_ent + ": “Ué, faltou %d caixa(s) de %s!\nRegistra a falta no lançamento.”" % [
			int(dados["falta_qtd"]), str(dados["falta_produto"])])
		_objetivo(_prefixo_onda() + "Etapa 5 de 6 — Falta detectada! Lance no sistema.",
			"Faltam %d caixa(s) de %s em relação à nota. Lance os itens e confirme para registrar a falta (+100)." % [
				int(dados["falta_qtd"]), str(dados["falta_produto"])])
	else:
		_dialogo(nome_ent + ": “Verificação feita!\nAgora lança aí no sistema.”")
		_objetivo(_prefixo_onda() + "Etapa 5 de 6 — Confirme e lance no sistema.", "Aponte para a tela SISTEMA DO MERCADO e lance item por item.")
	_tocar("instrucao_lancar")


func _formatar_tempo(segundos: int) -> String:
	return "%02d:%02d" % [segundos / 60, segundos % 60]


func _verificar_fim_jogo() -> void:
	if etapa != 5:
		return
	for c in caixas:
		if not c["divergente"] and c["estado"] != "prateleira":
			var faltam := 0
			for o in caixas:
				if not o["divergente"] and o["estado"] != "prateleira":
					faltam += 1
			_objetivo(_prefixo_onda() + "Etapa 6 de 6 — Caixa na prateleira! ✓", "Faltam %d caixa(s)." % faltam)
			return
	var dados := _dados_onda()
	var nome_ent := str(dados.get("entregador", {}).get("nome", "Entregador"))
	var falas_onda: Dictionary = dados.get("falas", {})
	_dialogo(nome_ent + ": “" + str(falas_onda.get("fim", "Entrega encerrada. Obrigado!")) + "”")
	if onda_atual < plano_ondas.size() - 1:
		# Próxima onda: bônus, entregador vai embora e o próximo chega
		etapa = 9
		animando = true
		_pontuar(200, true)
		_objetivo("Onda %d de %d concluída! 🎉" % [onda_atual + 1, plano_ondas.size()],
			"Bônus de onda +200. Próxima entrega a caminho: %d caixas." % int(plano_ondas[onda_atual + 1]["qtd"]))
		_tocar("parabens")
		caminhando = true
		var tw := _novo_tween_fluxo()
		tw.tween_property(entregador, "position", Vector3(-1.7, 0, -7.1), 2.6)
		tw.tween_callback(func() -> void: caminhando = false)
		tw.tween_interval(0.8)
		tw.tween_callback(func() -> void:
			onda_atual += 1
			animando = false
			_iniciar_onda())
		return
	# Fim da última onda: tela de resultado e encerra a partida
	etapa = 6
	partida_ativa = false
	var segundos := int(tempo_partida)
	var bonus := maxi(0, int((25 * 60 - segundos) * 0.5)) if not modo_apresentacao else maxi(0, 180 - segundos)
	bonus = mini(bonus, 750)
	pontos += bonus
	rotulo_final.text = "🎉 PARTIDA CONCLUÍDA!\n———————————————\nPontuação: %d pontos\nAcertos: %d   •   Erros: %d\nCaixas conferidas: %d\nDivergências separadas: %d\nOndas: %d   •   Tempo: %s\nBônus de tempo: +%d\n\nTrabalho de conferente nota dez!" % [
		pontos, acertos, erros, caixas_conferidas_total, divergencias_total,
		plano_ondas.size(), _formatar_tempo(segundos), bonus]
	_ancorar_painel(painel_final)
	painel_final.visible = true
	_objetivo("Missão cumprida! 🏆", "JOGAR DE NOVO para outra partida ou MENU para voltar à empresa.")
	_tocar("parabens")


# ---------------------------------------------------------------- controles
func _ao_apertar_botao(acao: String, mao: XRController3D) -> void:
	_registrar_botao(acao, mao, true)
	if pausado:
		return  # na pausa, quem lê os controles é _process_pausa (polling)
	match acao:
		"trigger_click", "grip_click":
			_fechar_mao(mao, true)
			if not _mao_pode_interagir(mao):
				return
			var resultado := _mirar_resultado(mao)
			if resultado.has("collider"):
				ultimo_ponto_mira = resultado["position"]
				var alvo: Area3D = resultado["collider"]
				_ao_clicar(str(alvo.get_meta("tipo")), str(alvo.get_meta("id")), mao)
		"ax_button":
			# Apontando para um botão, A/X clica nele (como nos menus do Quest)
			var mirado := _mirar(mao)
			if mirado and str(mirado.get_meta("tipo")) in ["botao", "item_pochete", "pochete"]:
				# Mexendo na pochete, A/X pega o item em vez de teleportar
				_ao_clicar(str(mirado.get_meta("tipo")), str(mirado.get_meta("id")), mao)
				return
			# Teleporte na mão dominante (A direita / X esquerda); a outra recentraliza
			if mao == _mao_teleporte():
				_teleportar()
			else:
				_recentralizar()
		"by_button":
			# Claude (02/01/2027): B e Y fazem a mesma coisa, a pochete. B
			# trocava sentado/em pé sem querer; isso fica nas Configurações.
			_alternar_pochete(not pochete_aberta)
		"menu_button":
			if mao == mao_esq:
				_abrir_pausa()


func _ao_soltar_botao(acao: String, mao: XRController3D) -> void:
	_registrar_botao(acao, mao, false)
	if pausado:
		return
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
	if not teleporte_ligado:
		return Vector3.INF
	var mao := _mao_teleporte()
	var de := mao.global_position
	var direcao := -mao.global_transform.basis.z
	var para := de + direcao * 8.0
	var consulta := PhysicsRayQueryParameters3D.create(de, para, 1)
	consulta.collide_with_areas = false
	consulta.collide_with_bodies = true
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	if resultado.has("position"):
		var p: Vector3 = resultado["position"]
		p.x = clampf(p.x, -10.2, 10.2)
		p.z = clampf(p.z, -3.55, 9.75)
		p.y = 0.0
		return p
	return Vector3.INF


func _teleportar() -> void:
	if etapa == 0 or etapa == 10 or transicao_fade:
		return
	var destino := _ponto_teleporte()
	if destino == Vector3.INF:
		return
	# Mantém a posição da cabeça dentro do espaço de jogo
	var deslocamento := destino - Vector3(camera.global_position.x, 0, camera.global_position.z)
	origem.global_position += deslocamento
	_colidir_origem()
	_registrar("TELEPORTE", "para (%.2f, %.2f)" % [destino.x, destino.z])
	vinheta_pulso = 0.85
	_tocar("clique")


func _recentralizar() -> void:
	_reposicionar()
	_tocar("clique")


func _alternar_sentado() -> void:
	sentado = not sentado
	altura_extra = 0.45 if sentado else 0.0
	origem.position.y = origem_base_y + altura_extra
	_salvar_config()
	_avisar("Modo " + ("sentado" if sentado else "em pé") + " ativado (salvo nas configurações).")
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
	_atualizar_alinhamento(delta)
	if aviso_tempo > 0.0:
		aviso_tempo -= delta
		if aviso_tempo <= 0.0:
			rotulo_dica.text = dica_principal
	if etapa != etapa_registrada:
		_registrar("ETAPA", "%s -> %s" % [str(NOMES_ETAPA.get(etapa_registrada, "início")), str(NOMES_ETAPA.get(etapa, etapa))])
		etapa_registrada = etapa
	if personagem and personagem.visible:
		# Mascote do pátio respirando e balançando os braços (de frente
		# para o drone no menu; de frente para a doca na missão).
		personagem.position.y = 0.03 * sin(tempo_anim * 2.0)
		var base_giro := 142.0 if (fachada_menu and fachada_menu.visible) else -38.0
		personagem.rotation_degrees.y = base_giro + 6.0 * sin(tempo_anim * 0.7)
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
	# Ambiente vivo do galpão: funcionário caminha
	# (atrás da fachada no menu panorâmico, nem anima)
	var no_menu: bool = fachada_menu != null and fachada_menu.visible
	if funcionario_galpao and not no_menu:
		var ciclo_f := fmod(tempo_anim * 0.045 + 0.5, 2.0)
		var t_fun := ciclo_f if ciclo_f < 1.0 else 2.0 - ciclo_f
		funcionario_galpao.position.z = lerpf(4.8, -2.6, t_fun)
		funcionario_galpao.rotation_degrees.y = 180.0 if ciclo_f < 1.0 else 0.0
		funcionario_galpao.position.y = absf(sin(tempo_anim * 6.0)) * 0.035
	giro_cooldown = maxf(0.0, giro_cooldown - delta)
	_atualizar_pochete(delta)
	_mover_jogador(delta)
	# Vinheta de conforto: sobe ao andar de analógico, pulso no teleporte
	vinheta_pulso = maxf(0.0, vinheta_pulso - delta * 2.2)
	var andando := analogico_ligado and mao_esq.get_vector2("primary").length() > 0.18
	var alvo_vinheta := 0.0
	if vinheta_ligada:
		alvo_vinheta = maxf(0.55 if andando else 0.0, vinheta_pulso)
	vinheta_intensidade = lerpf(vinheta_intensidade, alvo_vinheta, 1.0 - exp(-6.0 * delta))
	if vinheta_material:
		vinheta_material.set_shader_parameter("intensidade", vinheta_intensidade)
	_atualizar_raios()
	_atualizar_caixa_segurada()
	_aplicar_gravidade(delta)
	if dialogo_tempo > 0.0:
		dialogo_tempo -= delta
		if dialogo_tempo <= 0.0:
			rotulo_dialogo.text = ""
	_atualizar_menu_panoramico()
	# Timer da partida no quadro de etapas (+ onda e pontos)
	if partida_ativa:
		tempo_partida += delta
		var segundo := int(tempo_partida)
		if segundo != ultimo_segundo_timer and rotulo_timer:
			ultimo_segundo_timer = segundo
			# Sem relógio correndo: número mudando todo segundo distrai. O
			# tempo total aparece na tela de resultado.
			if modo_apresentacao:
				rotulo_timer.text = "%d pontos" % pontos
			else:
				rotulo_timer.text = "Onda %d de %d  •  %d pontos" % [onda_atual + 1, plano_ondas.size(), pontos]
	# Tutorial guiado: detecta andar/teleporte e equipar item da pochete
	if tutorial_guiado and etapa == 11:
		if tutorial_passo == 0:
			var pos_cabeca := Vector2(camera.global_position.x, camera.global_position.z)
			if pos_cabeca.distance_to(Vector2(0.0, 0.4)) < 1.05:
				tutorial_passo = 1
				_tocar("acerto")
				_objetivo("Tutorial 2 de 4 — Abra a pochete e equipe um item.",
					"O botão B ou Y abre a pochete. Aponte para um item e aperte o gatilho.")
		elif tutorial_passo == 1 and item_equipado != "":
			tutorial_passo = 2
			_tocar("acerto")
			_tutorial_chamar_entregador()
	# A prancheta da mesa fica atrás da nota aberta: só aparece com ela fechada
	if prancheta_mesa and etapa in [2, 3, 4, 5, 7, 8]:
		prancheta_mesa.visible = not painel_nota.visible
	# Com o lançamento aberto, a tela pequena atravessava os botões dele
	if tela_terminal:
		tela_terminal.visible = not painel_terminal.visible
	_atualizar_destaque()
	_atualizar_dica_mira()
	_atualizar_projecao(delta)


func _alvo_destaque() -> Vector3:
	# Onde fica o objeto a acionar na etapa atual (INF = sem destaque).
	match etapa:
		11:
			if tutorial_passo == 0:
				return Vector3(0, 0.75, 0.4)  # ponto de chegada do passo 1
			if tutorial_passo == 1 and pochete:
				return pochete.global_position + Vector3(0, 0.5, 0)
		1:
			if not animando:
				return entregador.global_position + Vector3(0, 2.45, 0)
		2:
			if painel_nota.visible and botao_nota:
				return Vector3.INF  # o anel cobria a nota e o botão
			return Vector3(0.75, 1.55, -1.25)  # prancheta na mesa
		7:
			return Vector3(1.45, 2.05, -2.95)  # poste AUTORIZAR
		3:
			if caixa_segurada.is_empty():
				var melhor := Vector3.INF
				var menor := 999.0
				for c in caixas:
					if c["estado"] == "doca":
						var pos: Vector3 = (c["no"] as Node3D).global_position
						var d := camera.global_position.distance_to(pos)
						if d < menor:
							menor = d
							melhor = pos + Vector3(0, 0.75, 0)
				return melhor
		4:
			if painel_terminal.visible:
				return Vector3.INF  # com o painel aberto, o anel cobria o título
			return Vector3(2.5, 2.3, -1.9)  # terminal
		5:
			if not caixa_segurada.is_empty():
				var alvo: Vector3 = prateleiras.get(caixa_segurada["nome"], Vector3.INF)
				if alvo != Vector3.INF:
					return alvo + Vector3(0, 0.85, 0)
			else:
				for c in caixas:
					if c["estado"] == "conferencia_ok":
						return (c["no"] as Node3D).global_position + Vector3(0, 0.8, 0)
	return Vector3.INF


func _atualizar_destaque() -> void:
	if destaque == null:
		return
	var alvo := _alvo_destaque()
	if alvo == Vector3.INF:
		destaque.visible = false
		return
	destaque.visible = true
	destaque.global_position = alvo + Vector3(0, 0.09 * sin(tempo_anim * 4.0), 0)
	var pulso := 1.0 + 0.16 * sin(tempo_anim * 5.0)
	destaque.scale = Vector3.ONE * pulso


func _mover_jogador(delta: float) -> void:
	if mao_esq == null or etapa == 0 or etapa == 10 or transicao_fade:
		return
	var eixo := mao_esq.get_vector2("primary")
	if analogico_ligado and eixo.length() > 0.18:
		var frente := -camera.global_transform.basis.z
		frente.y = 0
		frente = frente.normalized()
		var lado := camera.global_transform.basis.x
		lado.y = 0
		lado = lado.normalized()
		var movimento := (lado * eixo.x + frente * eixo.y) * 1.7 * delta
		origem.global_position += movimento
		_colidir_origem()
	# Giro em passos (snap turn) no analógico direito — confortável e sem enjoo
	var eixo_dir := mao_dir.get_vector2("primary")
	if absf(eixo_dir.x) > 0.65 and giro_cooldown <= 0.0:
		var angulo := deg_to_rad(-30.0 if eixo_dir.x > 0 else 30.0)
		var centro := camera.global_position
		origem.global_position = centro + (origem.global_position - centro).rotated(Vector3.UP, angulo)
		origem.rotate_y(angulo)
		_colidir_origem()
		giro_cooldown = 0.32



func _solidos() -> Array:
	# Mesa, palete, terminal, prateleira da missão, caminhão e cenário
	var retangulos: Array = [Rect2(-1.25, -2.2, 2.5, 1.4), Rect2(-3.9, -1.2, 1.6, 1.6),
		Rect2(2.0, -2.35, 1.0, 0.9), Rect2(4.15, -1.7, 0.95, 4.6),
		Rect2(caminhao.position.x - 1.28, caminhao.position.z - 3.05, 2.56, 4.95)]
	retangulos.append_array(retangulos_solidos)
	return retangulos


func _colidir_origem() -> void:
	if etapa == 0 or etapa == 10:
		return
	# Limites invisíveis + sólidos principais (mesa, palete, terminal,
	# prateleira, caminhão, entregador e caixas): não atravessa objeto/boneco.
	# Claude (02/01/2027): mede pela cabeça. Medindo pela origem, quem andava
	# de verdade pela sala atravessava a mesa.
	var inicio := Vector3(camera.global_position.x, origem.global_position.y, camera.global_position.z)
	var pos := inicio
	for passagem in range(2):
		pos.x = clampf(pos.x, -10.2, 10.2)
		pos.z = clampf(pos.z, -3.55, 9.75)
		for r in _solidos():
			var ret: Rect2 = (r as Rect2).grow(0.3)
			if ret.has_point(Vector2(pos.x, pos.z)):
				var dists := [pos.x - ret.position.x, ret.position.x + ret.size.x - pos.x,
					pos.z - ret.position.y, ret.position.y + ret.size.y - pos.z]
				var menor: float = dists.min()
				if menor == dists[0]:
					pos.x = ret.position.x
				elif menor == dists[1]:
					pos.x = ret.position.x + ret.size.x
				elif menor == dists[2]:
					pos.z = ret.position.y
				else:
					pos.z = ret.position.y + ret.size.y
		var circulos: Array = [[entregador.global_position, 0.55]]
		for c in caixas:
			if c["estado"] in ["doca", "conferencia_ok", "divergencia_ok"]:
				circulos.append([(c["no"] as Node3D).global_position, 0.45])
		for item in circulos:
			var centro: Vector3 = item[0]
			var d := Vector2(pos.x - centro.x, pos.z - centro.z).length()
			var r_min := float(item[1]) + 0.18
			if d < r_min and d > 0.001:
				var dir := pos - centro
				dir.y = 0
				pos = centro + dir.normalized() * r_min
				pos.y = origem.global_position.y
	origem.global_position += pos - inicio

func _realcar(alvo_botao: Node3D, alvo_nome: Node3D) -> void:
	# Claude (01/01/2027): menu responde como o de qualquer jogo. O botão
	# apontado cresce um pouco, e o nome do item só aparece ao mirar nele.
	if alvo_botao != botao_realcado:
		if botao_realcado:
			botao_realcado.scale = Vector3.ONE
		if alvo_botao:
			alvo_botao.scale = Vector3.ONE * 1.08
		botao_realcado = alvo_botao
	if alvo_nome != nome_realcado:
		if nome_realcado:
			nome_realcado.visible = false
		if alvo_nome:
			alvo_nome.visible = true
		nome_realcado = alvo_nome


func _tocar_com_dedo(mao: XRController3D) -> Node3D:
	# Claude (02/01/2027): botão também aceita o dedo. No vídeo o David
	# empurrou CONFERI A NOTA com a mão e nada aconteceu. Vale só ao
	# encostar; para apertar de novo, precisa afastar a mão.
	# (02/01/2027, teste 3) Ao abrir, a mão ainda sem rastreio nasceu em cima
	# do SAIR e fechou o jogo sozinho em 5 s. Agora a mão precisa estar
	# visível para o óculos e longe de botões por meio segundo antes de valer.
	if not mao.get_has_tracking_data() or alinhar_em >= 0.0:
		toque_pronto[mao] = 0.0
		toque_atual[mao] = null
		return null
	var ponta := mao.global_transform * Vector3(0, 0, -0.1 * ESCALA_LUVA)
	var consulta := PhysicsPointQueryParameters3D.new()
	consulta.position = ponta
	consulta.collision_mask = 2
	consulta.collide_with_areas = true
	consulta.collide_with_bodies = false
	var achada: Area3D = null
	for r in get_world_3d().direct_space_state.intersect_point(consulta, 8):
		var area := r["collider"] as Area3D
		if area and str(area.get_meta("tipo", "")) == "botao" and absf(area.to_local(ponta).z) < 0.07:
			achada = area
			break
	var antes = toque_atual.get(mao)
	toque_atual[mao] = achada
	if achada == null:
		toque_pronto[mao] = float(toque_pronto.get(mao, 0.0)) + get_process_delta_time()
		return null
	# SAIR só no gatilho, para ninguém fechar o jogo esbarrando.
	if str(achada.get_meta("id")) == "sair_jogo" or float(toque_pronto.get(mao, 0.0)) < 0.5:
		return null
	var realce: Node3D = null
	if achada.has_meta("realce"):
		realce = achada.get_meta("realce")
	if antes == null and toque_espera <= 0.0 and not transicao_fade:
		toque_espera = 0.5
		ultimo_ponto_mira = ponta
		_registrar("DEDO", "encostou no botão %s com a mão %s" % [str(achada.get_meta("id")), _nome_mao(mao)])
		mao.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.06, 0.0)
		_ao_clicar("botao", str(achada.get_meta("id")), mao)
	return realce


func _atualizar_diagnostico(delta: float) -> void:
	if not MODO_TESTE or rotulo_diagnostico == null:
		return
	diagnostico_tempo += delta
	if diagnostico_tempo < 1.0:
		return
	diagnostico_tempo = 0.0
	var aberto := int(Time.get_ticks_msec() / 1000.0)
	var linha := "teste %d:%02d  •  %d fps  •  %d desenhos  •  %d MB vídeo  •  %d nós" % [
		aberto / 60, aberto % 60, int(Performance.get_monitor(Performance.TIME_FPS)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
	rotulo_diagnostico.text = linha
	diagnostico_registro += 1
	for mao in [mao_esq, mao_dir]:
		var rastreada: bool = mao.get_has_tracking_data()
		if rastreio_maos.get(mao, null) != rastreada:
			rastreio_maos[mao] = rastreada
			_registrar("CONTROLE", "%s %s" % [_nome_mao(mao), "visível para o óculos" if rastreada else "PERDIDO pelo óculos"])
	if diagnostico_registro % 5 != 0:
		return
	var cabeca := camera.global_position
	_registrar("PULSO", "%s | pior quadro %d ms | cabeça (%.2f, %.2f, %.2f) giro %d° | etapa %s%s" % [linha,
		caixa_preta.pior_quadro() if caixa_preta else 0, cabeca.x, cabeca.y, cabeca.z,
		int(camera.global_rotation_degrees.y), str(NOMES_ETAPA.get(etapa, etapa)), " | pausado" if pausado else ""])
	if caixa_preta and rotulo_registro:
		var onde: String = caixa_preta.endereco()
		rotulo_registro.text = ("Registro do teste: " + onde) if onde != "" else ""


func _atualizar_raios() -> void:
	var alvo_botao: Node3D = null
	var alvo_nome: Node3D = null
	for par in [[mao_esq, raio_esq], [mao_dir, raio_dir]]:
		var mao: XRController3D = par[0]
		var raio: MeshInstance3D = par[1]
		raio.visible = (etapa != 0 and etapa != 10) or _mao_pode_interagir(mao)
		var batida := _mirar_resultado(mao)
		var comprimento := 0.9  # sem alvo, laser curto (antes cruzava a cena)
		var ponto: MeshInstance3D = pontos_mira[mao]
		ponto.visible = batida.has("collider")
		if batida.has("collider"):
			# O laser termina onde encosta, com uma bolinha. Antes o tamanho
			# vinha do centro do alvo, e ele atravessava os botões.
			var alvo: Area3D = batida["collider"]
			comprimento = maxf(mao.global_position.distance_to(batida["position"]), 0.05)
			ponto.position = Vector3(0, 0, -comprimento)
			if _mao_pode_interagir(mao):
				if alvo.has_meta("realce"):
					alvo_botao = alvo.get_meta("realce")
				elif alvo.has_meta("nome_item"):
					alvo_nome = alvo.get_meta("nome_item")
		raio.scale = Vector3(1, comprimento, 1)
		raio.position = Vector3(0, 0, -comprimento / 2.0)
		var tocado := _tocar_com_dedo(mao)
		if tocado:
			alvo_botao = tocado
	_realcar(alvo_botao, alvo_nome)
	# Marcador de teleporte quando a mão direita aponta para o chão
	var destino := _ponto_teleporte()
	if destino != Vector3.INF and not pausado and etapa != 0 and etapa != 10 and _mao_teleporte().get_vector2("primary").length() < 0.1:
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
		var escala: float = c.get("escala", 1.0)
		var chao_y := 0.28 * escala
		if _dentro_da_zona(no.global_position, ZONA_CONFERENCIA):
			chao_y = _altura_na_mesa(c)
		elif _dentro_da_zona(no.global_position, ZONA_DIVERGENCIA):
			chao_y = 0.18 + 0.28 * escala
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
			aviso_tempo = 4.0
