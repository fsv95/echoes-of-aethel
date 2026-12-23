extends Node2D
## Echoes of Aethel: O Véu Partido — 0.3.0-beta (botões dele, recortes limpos, vila viva + floresta)
## Clique para iniciar -> menu caprichado -> vila vista de cima (ALttP),
## Lior anda com pés animados, fala com NPCs, ataca e troca Luz <-> Cinzas
## com a bússola de vidro rachada. FSV Studio — Um jogo de Fabrício.

const VERSAO := "0.3.0-beta"
const MUNDO := Vector2(2800, 3400) # vila (y<1900) + floresta ao sul
const FONTE_PATH := "res://assets/fonte/Fonte_de_Aventura.ttf"

var fonte: FontFile
var estado := "titulo" # titulo, menu, ajustes, teclas, jogo, dialogo, pausa
var estado_anterior := "menu"
var tempo_estado := 0.0
var plano_cinzas := false
var tocando_musica := ""

# ajustes / teclas
var vol_musica := 0.8
var vol_efeitos := 0.8
var tela_cheia := true
var teclas := {
	"cima": KEY_UP, "baixo": KEY_DOWN, "esquerda": KEY_LEFT, "direita": KEY_RIGHT,
	"atacar": KEY_J, "bussola": KEY_K, "falar": KEY_E, "pausa": KEY_ESCAPE,
}
var rotulos_acao := {
	"cima": "Mover para cima", "baixo": "Mover para baixo",
	"esquerda": "Mover para a esquerda", "direita": "Mover para a direita",
	"atacar": "Atacar com a lâmina", "bussola": "Bússola Luz / Cinzas",
	"falar": "Falar / interagir", "pausa": "Pausa",
}
var capturando_tecla := ""

# mundo / jogador
var mundo_no: Node2D
var camera: Camera2D
var jogador: Sprite2D
var jogador_pos := Vector2(1400, 1280)
var direcao := "frente"
var andando := false
var tempo_anim := 0.0
var atacando := 0.0
var colisoes: Array[Rect2] = []
var npcs: Array = [] # {nome, pos, falas}
var dialogo_falas: Array = []
var dialogo_indice := 0
var dialogo_nome := ""
var neblina: CPUParticles2D
var modulacao: CanvasModulate
var tex_grama: Texture2D
var tex_terra: Texture2D
var tex_flores: Texture2D
var frames_andar := {}
var frames_parado := {}
var frames_ataque: Array = []

# UI
var ui: CanvasLayer
var camada_titulo: Control
var camada_menu: Control
var camada_ajustes: Control
var camada_teclas: Control
var camada_hud: Control
var camada_dialogo: Control
var camada_pausa: Control
var camada_touch: Control
var rotulo_toque: Label
var botoes_menu: Array[Button] = []
var gemas_menu: Array[Polygon2D] = []
var botao_continuar: Button
var rotulo_plano: Label
var coracoes: Array[TextureRect] = []
var dialogo_nome_label: Label
var dialogo_texto_label: Label
var dialogo_seta: Label
var flash: ColorRect
var veu_cinzas: ColorRect
var slider_musica: HSlider
var slider_efeitos: HSlider
var check_tela_cheia: CheckBox
var botoes_teclas := {}
var touch_flags := {"cima": false, "baixo": false, "esquerda": false, "direita": false}
var musica: AudioStreamPlayer
# interiores
var interior_atual := ""
var interior_no: Node2D
var colisoes_int: Array[Rect2] = []
var npcs_int: Array = []
var moveis_int: Array = [] # {normal, arruinado}
var interagivel_int := {}
var portas: Array = [] # {id, base}
var porta_cooldown := 0.0
var transicao := false
var fade: ColorRect
var tex_piso: Texture2D
var tex_piso_gasto: Texture2D
var tex_parede: Texture2D
var tex_parede_janela: Texture2D
var tex_tapete: Texture2D
# touch de verdade (multitoque por indice)
var toques_ativos := {} # indice -> acao do botao touch
var forcar_touch := false
var arrastando_slider: HSlider = null
# teste automatizado de touch
var teste_touch := false
var teste_etapa := 0
var teste_tempo := 0.0
var teste_pos_antes := Vector2.ZERO
var teste_falhas: Array = []
# 0.3.0: vida, contadores, missao e entidades vivas
var vida := 6 # meios-coracoes (3 coracoes)
var vida_max := 6
var moedas := 0
var gemas := 0
var objetivo := 0
var invencivel := 0.0
var area_atual := "vila"
var animais: Array = []
var cortaveis: Array = []
var quebraveis: Array = []
var coletaveis: Array = []
var inimigos: Array = []
var bau_floresta := {}
var sombra_jogador: Polygon2D
var polen: CPUParticles2D
var rotulo_moedas: Label
var rotulo_gemas: Label
var rotulo_objetivo: Label
var rotulo_lugar: Label
var lugar_tempo := 0.0
var minimapa: Panel
var painel_objetivo: Panel
var minimapa_jogador: ColorRect
var minimapa_bau: ColorRect
var tex_coracao: Texture2D
var tex_coracao_metade: Texture2D
var tex_coracao_vazio: Texture2D
var shot_modo := ""
var shot_caminho := ""
var shot_tempo := 0.0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--teste-touch":
			teste_touch = true
			forcar_touch = true
		if arg == "--forcar-touch":
			forcar_touch = true
	fonte = load(FONTE_PATH)
	carregar_ajustes()
	configurar_entrada()
	musica = AudioStreamPlayer.new()
	add_child(musica)
	aplicar_volume()
	construir_mundo()
	construir_ui()
	if not OS.has_feature("android") and tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_viewport().size_changed.connect(organizar_ui)
	organizar_ui()
	mudar_estado("titulo")
	# modo de captura para verificação (screenshots reais do jogo)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_modo = arg.trim_prefix("--shot=")
		if arg.begins_with("--shot-path="):
			shot_caminho = arg.trim_prefix("--shot-path=")
	if shot_modo != "":
		aplicar_shot()

func aplicar_shot() -> void:
	match shot_modo:
		"titulo": pass
		"menu": mudar_estado("menu")
		"ajustes": mudar_estado("ajustes")
		"teclas": mudar_estado("teclas")
		"vila":
			entrar_vila(false)
			jogador_pos = Vector2(1400, 1300)
		"cinzas":
			entrar_vila(false)
			jogador_pos = Vector2(1400, 1300)
			alternar_plano(true)
		"dialogo":
			forcar_touch = true
			entrar_vila(false)
			jogador_pos = Vector2(1060, 1180)
			iniciar_dialogo("Nara — Feirante", falas_npc("Nara"))
		"floresta":
			forcar_touch = true
			entrar_vila(false)
			jogador_pos = Vector2(1400, 2620)
			area_atual = "floresta"
			objetivo = 3
			atualizar_hud()
			mostrar_lugar("Floresta de Aethel")
		"floresta-cinzas":
			forcar_touch = true
			entrar_vila(false)
			jogador_pos = Vector2(1400, 2900)
			area_atual = "floresta"
			objetivo = 3
			atualizar_hud()
			alternar_plano(true)
		"vila-touch":
			forcar_touch = true
			entrar_vila(false)
			jogador_pos = Vector2(1400, 1300)
		"interior-loja":
			entrar_vila(false)
			construir_interior("loja")
			interior_atual = "loja"
			reparentar_jogador(interior_no)
			ajustar_camera_interior()
			jogador_pos = Vector2(960, 860)
			direcao = "costas"
			aplicar_plano(false)
			mudar_estado("jogo")
		"interior-oficina":
			entrar_vila(false)
			construir_interior("oficina")
			interior_atual = "oficina"
			reparentar_jogador(interior_no)
			ajustar_camera_interior()
			jogador_pos = Vector2(760, 700)
			direcao = "costas"
			aplicar_plano(false)
			mudar_estado("jogo")
		"interior-cinzas":
			entrar_vila(false)
			construir_interior("casa")
			interior_atual = "casa"
			reparentar_jogador(interior_no)
			ajustar_camera_interior()
			jogador_pos = Vector2(960, 860)
			direcao = "costas"
			plano_cinzas = true
			aplicar_plano(false)
			mudar_estado("jogo")
	atualizar_jogador_sprite(0.0)
	organizar_ui()
	camera.position = jogador_pos if interior_atual == "" else Vector2(960, 590)
	atualizar_hud()

# ---------------------------------------------------------------- ajustes
func carregar_ajustes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://ajustes.cfg") == OK:
		vol_musica = cfg.get_value("audio", "musica", 0.8)
		vol_efeitos = cfg.get_value("audio", "efeitos", 0.8)
		tela_cheia = cfg.get_value("video", "tela_cheia", true)
		for acao in teclas.keys():
			teclas[acao] = cfg.get_value("teclas", acao, teclas[acao])

func salvar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "musica", vol_musica)
	cfg.set_value("audio", "efeitos", vol_efeitos)
	cfg.set_value("video", "tela_cheia", tela_cheia)
	for acao in teclas.keys():
		cfg.set_value("teclas", acao, teclas[acao])
	cfg.save("user://ajustes.cfg")

func aplicar_volume() -> void:
	var db := -40.0 if vol_musica <= 0.01 else linear_to_db(vol_musica)
	AudioServer.set_bus_volume_db(0, db)

func configurar_entrada() -> void:
	for acao in teclas.keys():
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		InputMap.action_erase_events(acao)
		var ev := InputEventKey.new()
		ev.physical_keycode = teclas[acao]
		InputMap.action_add_event(acao, ev)
	# alternativas fixas (WASD) além da tecla editável
	var extras := {"cima": KEY_W, "baixo": KEY_S, "esquerda": KEY_A, "direita": KEY_D}
	for acao in extras.keys():
		var ev := InputEventKey.new()
		ev.physical_keycode = extras[acao]
		InputMap.action_add_event(acao, ev)
	# gamepad: D-pad + botões (A bússola, B atacar, X falar, Start pausa)
	var joy := {
		"cima": JOY_BUTTON_DPAD_UP, "baixo": JOY_BUTTON_DPAD_DOWN,
		"esquerda": JOY_BUTTON_DPAD_LEFT, "direita": JOY_BUTTON_DPAD_RIGHT,
		"bussola": JOY_BUTTON_A, "atacar": JOY_BUTTON_B,
		"falar": JOY_BUTTON_X, "pausa": JOY_BUTTON_START,
	}
	for acao in joy.keys():
		var ev := InputEventJoypadButton.new()
		ev.button_index = joy[acao]
		InputMap.action_add_event(acao, ev)
	# navegação de menus por gamepad/teclado
	for acao_ui in ["ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right"]:
		if not InputMap.has_action(acao_ui):
			InputMap.add_action(acao_ui)
	var ui_joy := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B,
		"ui_up": JOY_BUTTON_DPAD_UP, "ui_down": JOY_BUTTON_DPAD_DOWN,
		"ui_left": JOY_BUTTON_DPAD_LEFT, "ui_right": JOY_BUTTON_DPAD_RIGHT}
	for acao_ui in ui_joy.keys():
		var ev := InputEventJoypadButton.new()
		ev.button_index = ui_joy[acao_ui]
		InputMap.action_add_event(acao_ui, ev)

func salvar_jogo() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "pos_x", jogador_pos.x)
	cfg.set_value("jogo", "pos_y", jogador_pos.y)
	cfg.set_value("jogo", "cinzas", plano_cinzas)
	cfg.set_value("jogo", "interior", interior_atual)
	cfg.set_value("jogo", "vida", vida)
	cfg.set_value("jogo", "moedas", moedas)
	cfg.set_value("jogo", "gemas", gemas)
	cfg.set_value("jogo", "objetivo", objetivo)
	cfg.set_value("jogo", "bau_aberto", bau_floresta.get("aberto", false))
	cfg.save("user://save.cfg")

func existe_save() -> bool:
	return FileAccess.file_exists("user://save.cfg")

# ---------------------------------------------------------------- mundo
func tex(caminho: String) -> Texture2D:
	return load(caminho)

func construir_mundo() -> void:
	tex_grama = tex("res://assets/cenario/grama.png")
	tex_terra = tex("res://assets/cenario/terra.png")
	tex_flores = tex("res://assets/cenario/grama-flores.png")
	modulacao = CanvasModulate.new()
	add_child(modulacao)
	mundo_no = Node2D.new()
	mundo_no.y_sort_enabled = true
	add_child(mundo_no)
	interior_no = Node2D.new()
	interior_no.y_sort_enabled = true
	interior_no.visible = false
	add_child(interior_no)
	tex_piso = tex("res://assets/interiores/piso-madeira.png")
	tex_piso_gasto = tex("res://assets/interiores/piso-gasto.png")
	tex_parede = tex("res://assets/interiores/parede.png")
	tex_parede_janela = tex("res://assets/interiores/parede-janela.png")
	tex_tapete = tex("res://assets/interiores/tapete.png")

	# construções: textura, base (centro embaixo), altura alvo, largura de colisão
	var predios := [
		["oficina-eldan.png", Vector2(520, 560), 430.0, 560.0],
		["loja-geral.png", Vector2(1080, 470), 450.0, 640.0],
		["taverna.png", Vector2(1760, 470), 450.0, 620.0],
		["ferreiro.png", Vector2(2380, 560), 460.0, 620.0],
		["loja-pocoes.png", Vector2(520, 1300), 450.0, 600.0],
		["guilda.png", Vector2(2380, 1300), 460.0, 520.0],
		["casa-palha.png", Vector2(1080, 1620), 430.0, 460.0],
		["casa-telha.png", Vector2(1760, 1620), 420.0, 470.0],
		["cabana.png", Vector2(1400, 330), 400.0, 450.0],
		["banca-frutas.png", Vector2(1060, 1010), 300.0, 280.0],
		["banca-peixe.png", Vector2(1740, 1010), 300.0, 250.0],
		["fonte.png", Vector2(1400, 950), 470.0, 430.0],
	]
	for p in predios:
		adicionar_cenario(p[0], p[1], p[2], p[3])

	# árvores e objetos espalhados (determinístico, fora dos caminhos)
	var arvores := [
		["arvore-redonda.png", Vector2(220, 260)], ["pinheiro.png", Vector2(820, 240)],
		["arvore-florida.png", Vector2(1980, 240)], ["arvore-redonda.png", Vector2(2600, 280)],
		["pinheiro.png", Vector2(240, 920)], ["arvore-florida.png", Vector2(2580, 920)],
		["arvore-redonda.png", Vector2(300, 1620)], ["pinheiro.png", Vector2(2520, 1640)],
		["arvore-florida.png", Vector2(760, 1180)], ["arvore-redonda.png", Vector2(2060, 1180)],
		["pinheiro.png", Vector2(760, 720)], ["arvore-redonda.png", Vector2(2060, 720)],
		["arbusto.png", Vector2(1180, 620)], ["arbusto.png", Vector2(1640, 620)],
		["arbusto.png", Vector2(1180, 1400)], ["arbusto.png", Vector2(1640, 1400)],
		["barril.png", Vector2(880, 560)], ["barril.png", Vector2(1960, 560)],
		["banco.png", Vector2(1150, 1120)], ["banco.png", Vector2(1660, 1120)],
		["pedra.png", Vector2(420, 1050)], ["pedra.png", Vector2(2420, 1050)],
		["placa.png", Vector2(1520, 1370)],
	]
	for a in arvores:
		var altura := 300.0 if a[0].begins_with("arvore") or a[0] == "pinheiro.png" else (78.0 if a[0] == "banco.png" else 120.0)
		adicionar_cenario(a[0], a[1], altura, 90.0 if altura > 200.0 else 60.0)

	# portas dos predios com interior (base = centro embaixo do predio)
	portas = [
		{"id": "oficina", "base": Vector2(520, 560)},
		{"id": "loja", "base": Vector2(1080, 470)},
		{"id": "taverna", "base": Vector2(1760, 470)},
		{"id": "ferreiro", "base": Vector2(2380, 560)},
		{"id": "pocoes", "base": Vector2(520, 1300)},
		{"id": "guilda", "base": Vector2(2380, 1300)},
		{"id": "casa", "base": Vector2(1080, 1620)},
	]
	# NPCs da rua (os donos ficam dentro dos predios)
	adicionar_npc("Nara", "npc-feirantes-1.png", Vector2(1060, 1080))
	adicionar_npc("Pip", "npc-feirantes-7.png", Vector2(1740, 1080))
	construir_vida()

	# quadros do Lior (pés animados nas 4 direções)
	for dir_nome in ["frente", "costas"]:
		frames_andar[dir_nome] = []
		for i in range(1, 5):
			frames_andar[dir_nome].append(tex("res://assets/personagens/heroi-andar-%s-%d.png" % [dir_nome, i]))
	frames_andar["esquerda"] = []
	frames_andar["direita"] = []
	for i in range(1, 5):
		frames_andar["esquerda"].append(tex("res://assets/personagens/heroi-andar-lateral-esquerda-%d.png" % i))
		frames_andar["direita"].append(tex("res://assets/personagens/heroi-andar-lateral-direita-%d.png" % i))
	frames_parado = {
		"frente": tex("res://assets/personagens/heroi-parado-frente.png"),
		"costas": tex("res://assets/personagens/heroi-parado-costas.png"),
		"esquerda": tex("res://assets/personagens/heroi-parado-esquerda.png"),
		"direita": tex("res://assets/personagens/heroi-parado-direita.png"),
	}
	for i in range(1, 9):
		frames_ataque.append(tex("res://assets/personagens/heroi-ataque-lamina-%d.png" % i))

	jogador = Sprite2D.new()
	jogador.scale = Vector2(0.72, 0.72)
	mundo_no.add_child(jogador)
	sombra_jogador = adicionar_sombra(mundo_no, jogador_pos, 78.0)

	# névoa do Vale das Cinzas
	neblina = CPUParticles2D.new()
	neblina.amount = 90
	neblina.lifetime = 7.0
	neblina.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	neblina.emission_rect_extents = Vector2(1100, 650)
	neblina.direction = Vector2(1, 0.15)
	neblina.spread = 25.0
	neblina.initial_velocity_min = 18.0
	neblina.initial_velocity_max = 42.0
	neblina.scale_amount_min = 1.1
	neblina.scale_amount_max = 2.3
	neblina.color = Color(0.75, 0.7, 0.95, 0.10)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex_nevoa := GradientTexture2D.new()
	tex_nevoa.gradient = grad
	tex_nevoa.fill = GradientTexture2D.FILL_RADIAL
	tex_nevoa.fill_from = Vector2(0.5, 0.5)
	tex_nevoa.fill_to = Vector2(1.0, 0.5)
	tex_nevoa.width = 128
	tex_nevoa.height = 128
	neblina.texture = tex_nevoa
	neblina.visible = false
	neblina.z_index = 50
	add_child(neblina)
	# polen e folhinhas flutuando no Reino da Luz
	polen = CPUParticles2D.new()
	polen.amount = 46
	polen.lifetime = 6.0
	polen.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	polen.emission_rect_extents = Vector2(1050, 620)
	polen.direction = Vector2(-0.6, 0.45)
	polen.spread = 40.0
	polen.initial_velocity_min = 14.0
	polen.initial_velocity_max = 34.0
	polen.gravity = Vector2(0, 6)
	polen.scale_amount_min = 0.05
	polen.scale_amount_max = 0.11
	polen.color = Color(1.0, 0.95, 0.6, 0.5)
	polen.texture = tex_nevoa
	polen.z_index = 50
	add_child(polen)
	# agua da fonte da praca: gotinhas subindo e caindo
	var fonte_agua := CPUParticles2D.new()
	fonte_agua.amount = 70
	fonte_agua.lifetime = 1.15
	fonte_agua.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	fonte_agua.emission_sphere_radius = 46.0
	fonte_agua.direction = Vector2(0, -1)
	fonte_agua.spread = 26.0
	fonte_agua.initial_velocity_min = 95.0
	fonte_agua.initial_velocity_max = 150.0
	fonte_agua.gravity = Vector2(0, 260)
	fonte_agua.scale_amount_min = 0.045
	fonte_agua.scale_amount_max = 0.09
	fonte_agua.color = Color(0.65, 0.9, 1.0, 0.75)
	fonte_agua.texture = tex_nevoa
	fonte_agua.position = Vector2(1400, 700)
	fonte_agua.z_index = 5
	mundo_no.add_child(fonte_agua)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MUNDO.x)
	camera.limit_bottom = int(MUNDO.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	add_child(camera)
	camera.make_current()
	atualizar_jogador_sprite(0.0)

func adicionar_sombra(pai: Node2D, base: Vector2, largura: float) -> Polygon2D:
	var sombra := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 25:
		var ang := TAU * i / 24.0
		pts.append(Vector2(cos(ang) * largura / 2.0, sin(ang) * largura * 0.16))
	sombra.polygon = pts
	sombra.color = Color(0, 0, 0, 0.22)
	sombra.position = base + Vector2(0, 4)
	sombra.z_index = -1
	pai.add_child(sombra)
	return sombra

func adicionar_cenario(arquivo: String, base: Vector2, altura: float, largura_colisao: float) -> void:
	var t := tex("res://assets/cenario/" + arquivo)
	var s := Sprite2D.new()
	s.texture = t
	var escala := altura / t.get_height()
	s.scale = Vector2(escala, escala)
	s.offset = Vector2(0, -t.get_height() / 2.0)
	s.position = base
	mundo_no.add_child(s)
	adicionar_sombra(mundo_no, base, largura_colisao * 1.15)
	var prof := 70.0
	colisoes.append(Rect2(base.x - largura_colisao / 2.0, base.y - prof, largura_colisao, prof))

func adicionar_npc(nome: String, arquivo: String, pos: Vector2) -> void:
	var t := tex("res://assets/npcs/" + arquivo)
	var s := Sprite2D.new()
	s.texture = t
	var escala := 140.0 / t.get_height()
	s.scale = Vector2(escala, escala)
	s.offset = Vector2(0, -t.get_height() / 2.0)
	s.position = pos
	mundo_no.add_child(s)
	adicionar_sombra(mundo_no, pos, 84.0)
	npcs.append({"nome": nome, "pos": pos, "sprite": s})
	colisoes.append(Rect2(pos.x - 42, pos.y - 48, 84, 52))

func sprite_em(caminho: String, pos: Vector2, altura: float, pai: Node2D) -> Sprite2D:
	var t := tex(caminho)
	var sp := Sprite2D.new()
	sp.texture = t
	var escala := altura / t.get_height()
	sp.scale = Vector2(escala, escala)
	sp.offset = Vector2(0, -t.get_height() / 2.0)
	sp.position = pos
	pai.add_child(sp)
	return sp

func construir_vida() -> void:
	# --- guardas: Rurik na praca + guarda patrulhando o portao do sul
	var rurik := sprite_em("res://assets/personagens/guarda-frente-1.png", Vector2(1170, 1160), 168.0, mundo_no)
	adicionar_sombra(mundo_no, Vector2(1170, 1160), 92.0)
	npcs.append({"nome": "Capitão Rurik", "pos": Vector2(1170, 1160), "sprite": rurik})
	colisoes.append(Rect2(1170 - 42, 1160 - 48, 84, 52))
	var guarda := sprite_em("res://assets/personagens/guarda-direita-2.png", Vector2(1560, 1160), 168.0, mundo_no)
	var sombra_guarda := adicionar_sombra(mundo_no, Vector2(1560, 1160), 92.0)
	var guarda_npc := {"nome": "Guarda", "pos": Vector2(1560, 1160), "sprite": guarda,
		"patrulha": [Vector2(1500, 1160), Vector2(1720, 1160)], "patrulha_t": 0.0, "sombra": sombra_guarda}
	npcs.append(guarda_npc)
	# --- animais da vila
	adicionar_animal("gato", Vector2(1250, 1240), 86.0)
	adicionar_animal("cao", Vector2(900, 1450), 104.0)
	adicionar_animal("galinha", Vector2(700, 1500), 88.0)
	adicionar_animal("galinha", Vector2(2050, 1480), 88.0)
	adicionar_animal("gato", Vector2(1900, 700), 86.0)
	# --- arbustos e grama alta cortaveis (vila + floresta)
	var arbustos := [Vector2(980, 760), Vector2(1830, 760), Vector2(980, 1240), Vector2(1830, 1240),
		Vector2(640, 1080), Vector2(2180, 1080), Vector2(1180, 1560), Vector2(1640, 1560),
		Vector2(1120, 2150), Vector2(1700, 2280), Vector2(1080, 2560), Vector2(1760, 2700),
		Vector2(1160, 2960), Vector2(1680, 3050), Vector2(1250, 2400), Vector2(1580, 2850)]
	for i in arbustos.size():
		var arq := "arbusto-cortavel.png" if i % 3 != 2 else "arbusto-flores.png"
		if i % 3 == 1: arq = "arbusto-cortavel2.png"
		var sp := sprite_em("res://assets/cenario/" + arq, arbustos[i], 104.0, mundo_no)
		adicionar_sombra(mundo_no, arbustos[i], 104.0)
		cortaveis.append({"pos": arbustos[i], "sprite": sp, "cortado": false, "respawn": 0.0,
			"tex": sp.texture})
	# --- potes, caixas e barris quebraveis
	var quebra := [["pote-barro.png", Vector2(860, 620)], ["caixa-madeira.png", Vector2(1980, 640)],
		["pote-barro.png", Vector2(760, 1400)], ["barril-topo.png", Vector2(2080, 1420)],
		["caixa-madeira.png", Vector2(1200, 2050)], ["pote-barro.png", Vector2(1760, 2620)],
		["barril-topo.png", Vector2(1180, 2880)], ["pote-barro.png", Vector2(1560, 3180)]]
	for q in quebra:
		var sp2 := sprite_em("res://assets/cenario/" + q[0], q[1], 96.0, mundo_no)
		adicionar_sombra(mundo_no, q[1], 88.0)
		quebraveis.append({"pos": q[1], "sprite": sp2, "quebrado": false, "tex": sp2.texture})
		colisoes.append(Rect2(q[1].x - 36, q[1].y - 40, 72, 44))
	# --- floresta: arvores densas dos dois lados do caminho
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223
	for i in 64:
		var lado := -1.0 if i % 2 == 0 else 1.0
		var px := 1400.0 + lado * rng.randf_range(300.0, 1280.0)
		var py := rng.randf_range(2020.0, 3320.0)
		var arq2: String = ["pinheiro.png", "arvore-redonda.png", "arvore-florida.png", "arvore-seca-topo.png"][i % 4]
		adicionar_cenario(arq2, Vector2(px, py), 310.0, 96.0)
	adicionar_cenario("toco.png", Vector2(1040, 2380), 130.0, 90.0)
	adicionar_cenario("cogumelos.png", Vector2(1780, 2460), 92.0, 60.0)
	adicionar_cenario("lenha.png", Vector2(1060, 3060), 120.0, 90.0)
	adicionar_cenario("horta.png", Vector2(660, 1560), 190.0, 240.0)
	adicionar_cenario("pedra-pequena.png", Vector2(1860, 2920), 110.0, 90.0)
	var planta := sprite_em("res://assets/inimigos/planta-carnivora.png", Vector2(1120, 2760), 150.0, mundo_no)
	adicionar_sombra(mundo_no, Vector2(1120, 2760), 110.0)
	colisoes.append(Rect2(1120 - 44, 2760 - 46, 88, 50))
	var planta2 := sprite_em("res://assets/inimigos/planta-carnivora-aberta.png", Vector2(1720, 2160), 150.0, mundo_no)
	adicionar_sombra(mundo_no, Vector2(1720, 2160), 110.0)
	colisoes.append(Rect2(1720 - 44, 2160 - 46, 88, 50))
	# placa do portao do sul
	adicionar_cenario("placa.png", Vector2(1560, 1960), 130.0, 60.0)
	# --- inimigos da floresta (os marcados so aparecem nas Cinzas)
	adicionar_inimigo("geleia", Vector2(1240, 2320), false)
	adicionar_inimigo("geleia", Vector2(1620, 2580), false)
	adicionar_inimigo("saqueador", Vector2(1320, 2720), false)
	adicionar_inimigo("geleia", Vector2(1500, 2960), false)
	adicionar_inimigo("saqueador", Vector2(1200, 3080), true)
	adicionar_inimigo("lobo", Vector2(1640, 2880), true)
	adicionar_inimigo("geleia", Vector2(1400, 2520), true)
	# --- bau no fim da floresta
	var bau_sp := sprite_em("res://assets/itens/bau-real-fechado.png", Vector2(1400, 3220), 128.0, mundo_no)
	adicionar_sombra(mundo_no, Vector2(1400, 3220), 150.0)
	bau_floresta = {"pos": Vector2(1400, 3220), "sprite": bau_sp, "aberto": false}
	colisoes.append(Rect2(1400 - 62, 3220 - 54, 124, 58))

func adicionar_animal(tipo: String, pos: Vector2, altura: float) -> void:
	var frames := {}
	if tipo == "gato":
		for dir_nome in ["frente", "costas", "esquerda", "direita"]:
			frames[dir_nome] = []
			for i in range(1, 5):
				frames[dir_nome].append(tex("res://assets/animais/gato-%s-%d.png" % [dir_nome, i]))
	else:
		for dir_nome in ["frente", "costas", "esquerda", "direita"]:
			frames[dir_nome] = [tex("res://assets/animais/%s-%s.png" % [tipo, dir_nome])]
	var sp := Sprite2D.new()
	sp.texture = frames["frente"][0]
	var escala := altura / sp.texture.get_height()
	sp.scale = Vector2(escala, escala)
	sp.offset = Vector2(0, -sp.texture.get_height() / 2.0)
	sp.position = pos
	mundo_no.add_child(sp)
	var sombra := adicionar_sombra(mundo_no, pos, altura * 0.9)
	animais.append({"tipo": tipo, "pos": pos, "casa": pos, "sprite": sp, "sombra": sombra,
		"frames": frames, "dir": "frente", "alvo": pos, "pausa": randf() * 2.0, "anim": randf() * 4.0,
		"altura": altura})

func adicionar_inimigo(tipo: String, pos: Vector2, so_cinzas: bool) -> void:
	var frames: Array = []
	var n := 3 if tipo == "lobo" else 4
	for i in range(1, n + 1):
		frames.append(tex("res://assets/inimigos/%s-%d.png" % [tipo, i]))
	var altura := 118.0 if tipo == "geleia" else (132.0 if tipo == "lobo" else 146.0)
	var sp := Sprite2D.new()
	sp.texture = frames[0]
	var escala := altura / sp.texture.get_height()
	sp.scale = Vector2(escala, escala)
	sp.offset = Vector2(0, -sp.texture.get_height() / 2.0)
	sp.position = pos
	mundo_no.add_child(sp)
	var sombra := adicionar_sombra(mundo_no, pos, altura * 0.95)
	var hp := 2 if tipo == "geleia" else 3
	inimigos.append({"tipo": tipo, "pos": pos, "casa": pos, "sprite": sp, "sombra": sombra,
		"frames": frames, "hp": hp, "hp_max": hp, "so_cinzas": so_cinzas, "vivo": true,
		"alvo": pos, "pausa": randf() * 2.0, "anim": randf() * 4.0, "dano_cd": 0.0,
		"flash": 0.0, "altura": altura})

func falas_npc(nome: String) -> Array:
	match nome:
		"Bram":
			return ["Lior! Que bom te ver. O Mestre Eldan saiu antes do amanhecer e não voltou...",
				"Ele deixou a oficina aberta e os mapas espalhados. Isso não é do feitio dele.",
				"Se for procurar por ele, leva provisões. E cuidado com as fendas que andam aparecendo."]
		"Tilda":
			return ["Senta, Lior. Você está com a cara de quem não dormiu.",
				"Ontem à noite ouvi sinos vindo da praça, mas não tinha ninguém lá. Só névoa roxa...",
				"Quando a névoa vem, a vila parece outra. Como um reflexo cansado dela mesma."]
		"Gorin":
			return ["Sua lâmina está afiada, garoto. Eu mesmo conferi semana passada.",
				"O Eldan me pediu uma moldura de bronze pra uma bússola de vidro. Vidro rachado, imagina!",
				"Ele disse que, se rachasse do jeito certo, dava pra ver o outro lado do Véu."]
		"Lysa":
			return ["Não toque nas poções roxas, Lior. Elas reagem ao Vale das Cinzas.",
				"O Mestre Eldan estudava as fendas há anos. Ele sabia que algo estava se partindo.",
				"Se a sua bússola brilhar, respire fundo... e aperte o botão dela. Você vai entender."]
		"Corvin":
			return ["A guilda registra tudo, Lior. Inclusive o sumiço do cartógrafo-mor.",
				"Os mapas dele mostravam lugares que não existem no Reino da Luz. Ruas a mais. Portas a mais.",
				"Encontre o Eldan e a guilda paga o dobro. Traga os mapas e paga o triplo."]
		"Nara":
			return ["Fruta fresca, Lior! Colhida hoje cedo, antes da névoa.",
				"O Pip jura que viu a praça toda cinzenta por um instante. Eu acredito — ele não mente sobre comida nem sobre medo."]
		"Capitão Rurik":
			return ["Lior. A Guarda do Palácio patrulha a praça desde o sumiço do cartógrafo-mor.",
				"Se for sair pelo caminho do sul, vá de lâmina pronta: geleias e saqueadores rondam a floresta.",
				"E se o céu rachar em roxo... volte para a praça. Nas Cinzas eles ficam mais fortes."]
		"Guarda":
			return ["Circulando, Lior. A fonte, a praça, o portão do sul — tudo sob vigia.",
				"Corte os arbustos e quebre os potes pelo caminho. Sempre cai uma moeda ou um coração."]
		"Pip":
			return ["Lior, eu vi! A fonte estava seca, as casas quebradas... e eu estava lá, parado, me olhando!",
				"Depois piscou e voltou tudo ao normal. Foi a fenda, tenho certeza. Igual às histórias do Mestre Eldan."]
	return ["..."]

func _draw() -> void:
	if interior_atual != "":
		desenhar_interior()
		return
	# chão da vila: grama repetida, caminhos de terra e praça
	var tom := Color(0.62, 0.58, 0.85) if plano_cinzas else Color.WHITE
	var passo := 512.0
	var x := 0.0
	while x < MUNDO.x:
		var y := 0.0
		while y < MUNDO.y:
			var t: Texture2D = tex_flores if int(x / passo + y / passo) % 5 == 0 else tex_grama
			draw_texture_rect(t, Rect2(x, y, passo, passo), false, tom)
			y += passo
		x += passo
	# caminhos
	desenhar_terra(Rect2(1310, 0, 180, MUNDO.y), tom)
	desenhar_terra(Rect2(0, 860, MUNDO.x, 180), tom)
	desenhar_terra(Rect2(420, 1330, 1960, 150), tom)
	# floresta ao sul: grama mais funda e caminho de terra ate o bau
	draw_rect(Rect2(0, 1930, MUNDO.x, MUNDO.y - 1930), Color(0.32, 0.55, 0.3, 0.45) * tom)
	desenhar_terra(Rect2(1310, 1930, 180, MUNDO.y - 1930), tom)
	draw_circle(Vector2(1400, 950), 350, Color(0.72, 0.62, 0.48) * tom)
	draw_arc(Vector2(1400, 950), 350, 0, TAU, 64, Color(0.55, 0.46, 0.34) * tom, 10.0)
	draw_arc(Vector2(1400, 950), 290, 0, TAU, 64, Color(0.6, 0.5, 0.38) * tom, 6.0)

func desenhar_terra(ret: Rect2, tom: Color) -> void:
	var passo := 192.0
	var x := ret.position.x
	while x < ret.end.x:
		var y := ret.position.y
		while y < ret.end.y:
			var w := minf(passo, ret.end.x - x)
			var h := minf(passo, ret.end.y - y)
			draw_texture_rect_region(tex_terra, Rect2(x, y, w, h), Rect2(0, 0, w * 2, h * 2), tom)
			y += passo
		x += passo

# ---------------------------------------------------------------- UI
func estilo_botao(selecionado: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.12, 0.16, 0.24, 0.94) if selecionado else Color(0.06, 0.09, 0.14, 0.90)
	s.border_color = Color(1.0, 0.84, 0.43) if selecionado else Color(0.71, 0.59, 0.27)
	s.set_border_width_all(5 if selecionado else 3)
	s.set_corner_radius_all(22)
	s.content_margin_left = 24
	s.content_margin_right = 24
	return s

func criar_botao(texto: String, tamanho_fonte: int = 44) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_override("font", fonte)
	b.add_theme_font_size_override("font_size", tamanho_fonte)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.9))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.98, 0.9))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.55))
	b.add_theme_stylebox_override("normal", estilo_botao(false))
	b.add_theme_stylebox_override("hover", estilo_botao(true))
	b.add_theme_stylebox_override("focus", estilo_botao(true))
	b.add_theme_stylebox_override("pressed", estilo_botao(true))
	b.add_theme_stylebox_override("disabled", estilo_botao(false))
	return b

func criar_rotulo(texto: String, tamanho: int, cor := Color(1, 0.96, 0.84)) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l

func fundo_titulo() -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex("res://assets/ui/titulo.jpg")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	return tr

func construir_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	# véu roxo das Cinzas + flash de troca de plano
	veu_cinzas = ColorRect.new()
	veu_cinzas.color = Color(0.32, 0.2, 0.55, 0.16)
	veu_cinzas.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu_cinzas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veu_cinzas.visible = false
	ui.add_child(veu_cinzas)

	# --- clique para iniciar
	camada_titulo = Control.new()
	camada_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(camada_titulo)
	camada_titulo.add_child(fundo_titulo())
	rotulo_toque = criar_rotulo("TOQUE PARA INICIAR", 54, Color(1, 0.91, 0.67))
	rotulo_toque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_titulo.add_child(rotulo_toque)
	var cred_titulo := criar_rotulo("FSV Studio", 30, Color(0.9, 0.92, 0.95, 0.9))
	cred_titulo.name = "creditos_titulo"
	camada_titulo.add_child(cred_titulo)

	# --- menu inicial caprichado
	camada_menu = Control.new()
	camada_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(camada_menu)
	camada_menu.add_child(fundo_titulo())
	var escurecer := ColorRect.new()
	escurecer.color = Color(0.02, 0.03, 0.06, 0.38)
	escurecer.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_menu.add_child(escurecer)
	var rotulos := ["NOVO JOGO", "CONTINUAR", "AJUSTES", "SAIR"]
	for i in rotulos.size():
		var b := criar_botao(rotulos[i])
		b.name = "menu_" + str(i)
		var gema := Polygon2D.new()
		gema.polygon = PackedVector2Array([Vector2(0, -16), Vector2(13, 0), Vector2(0, 16), Vector2(-13, 0)])
		gema.color = Color(0.35, 0.9, 0.8)
		gema.visible = false
		b.add_child(gema)
		gemas_menu.append(gema)
		b.focus_entered.connect(_on_menu_foco.bind(i))
		b.mouse_entered.connect(_on_menu_foco.bind(i))
		b.pressed.connect(_on_menu_botao.bind(i))
		camada_menu.add_child(b)
		botoes_menu.append(b)
	botao_continuar = botoes_menu[1]
	var rodape := criar_rotulo("TECLADO: SETAS + ENTER    GAMEPAD: D-PAD + A    TECLAS EDITAVEIS NOS AJUSTES", 30, Color(0.82, 0.92, 0.88))
	rodape.name = "rodape_menu"
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_menu.add_child(rodape)
	var creditos := criar_rotulo("FSV STUDIO — UM JOGO DE FABRÍCIO    " + VERSAO, 28, Color(0.92, 0.9, 0.85, 0.95))
	creditos.name = "creditos_menu"
	camada_menu.add_child(creditos)

	# --- ajustes
	camada_ajustes = Control.new()
	camada_ajustes.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(camada_ajustes)
	camada_ajustes.add_child(fundo_titulo())
	var esc2 := ColorRect.new()
	esc2.color = Color(0.02, 0.03, 0.06, 0.62)
	esc2.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_ajustes.add_child(esc2)
	var titulo_aj := criar_rotulo("AJUSTES", 64, Color(1, 0.84, 0.43))
	titulo_aj.name = "titulo_ajustes"
	titulo_aj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_ajustes.add_child(titulo_aj)
	slider_musica = criar_slider("Volume da música", vol_musica)
	slider_musica.value_changed.connect(func(v): vol_musica = v; aplicar_volume(); salvar_ajustes())
	slider_efeitos = criar_slider("Volume dos efeitos", vol_efeitos)
	slider_efeitos.value_changed.connect(func(v): vol_efeitos = v; salvar_ajustes())
	check_tela_cheia = CheckBox.new()
	check_tela_cheia.text = "Tela cheia no PC"
	check_tela_cheia.button_pressed = tela_cheia
	check_tela_cheia.add_theme_font_override("font", fonte)
	check_tela_cheia.add_theme_font_size_override("font_size", 40)
	check_tela_cheia.add_theme_color_override("font_color", Color(1, 0.96, 0.84))
	check_tela_cheia.toggled.connect(func(ligado):
		tela_cheia = ligado
		salvar_ajustes()
		if not OS.has_feature("android"):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if ligado else DisplayServer.WINDOW_MODE_WINDOWED))
	camada_ajustes.add_child(check_tela_cheia)
	var btn_teclas := criar_botao("EDITAR TECLAS", 40)
	btn_teclas.name = "btn_editar_teclas"
	btn_teclas.pressed.connect(func(): mudar_estado("teclas"))
	camada_ajustes.add_child(btn_teclas)
	var btn_voltar_aj := criar_botao("VOLTAR", 40)
	btn_voltar_aj.name = "btn_voltar_ajustes"
	btn_voltar_aj.pressed.connect(func(): mudar_estado(estado_anterior if estado_anterior in ["menu", "pausa"] else "menu"))
	camada_ajustes.add_child(btn_voltar_aj)
	var cred_aj := criar_rotulo("FSV STUDIO — UM JOGO DE FABRÍCIO", 28, Color(0.9, 0.9, 0.88, 0.9))
	cred_aj.name = "creditos_ajustes"
	camada_ajustes.add_child(cred_aj)

	# --- editar teclas
	camada_teclas = Control.new()
	camada_teclas.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(camada_teclas)
	camada_teclas.add_child(fundo_titulo())
	var esc3 := ColorRect.new()
	esc3.color = Color(0.02, 0.03, 0.06, 0.68)
	esc3.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_teclas.add_child(esc3)
	var titulo_tc := criar_rotulo("EDITAR TECLAS", 60, Color(1, 0.84, 0.43))
	titulo_tc.name = "titulo_teclas"
	titulo_tc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_teclas.add_child(titulo_tc)
	var dica_tc := criar_rotulo("Clique numa ação e pressione a nova tecla. Gamepad já vem configurado.", 30, Color(0.85, 0.92, 0.9))
	dica_tc.name = "dica_teclas"
	dica_tc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_teclas.add_child(dica_tc)
	for acao in rotulos_acao.keys():
		var b := criar_botao("", 36)
		b.name = "tecla_" + acao
		b.pressed.connect(_on_capturar_tecla.bind(acao))
		camada_teclas.add_child(b)
		botoes_teclas[acao] = b
	atualizar_botoes_teclas()
	var btn_voltar_tc := criar_botao("VOLTAR", 40)
	btn_voltar_tc.name = "btn_voltar_teclas"
	btn_voltar_tc.pressed.connect(func(): capturando_tecla = ""; atualizar_botoes_teclas(); mudar_estado("ajustes"))
	camada_teclas.add_child(btn_voltar_tc)

	# --- HUD
	camada_hud = Control.new()
	camada_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(camada_hud)
	tex_coracao = tex("res://assets/itens/coracao.png")
	tex_coracao_metade = tex("res://assets/itens/coracao-metade.png")
	tex_coracao_vazio = tex("res://assets/itens/coracao-vazio.png")
	for i in 3:
		var coracao := TextureRect.new()
		coracao.texture = tex_coracao
		coracao.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coracao.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		camada_hud.add_child(coracao)
		coracoes.append(coracao)
	# contadores de moedas e gemas (icones dele)
	var icone_moeda := TextureRect.new()
	icone_moeda.name = "icone_moeda"
	icone_moeda.texture = tex("res://assets/itens/moeda-ouro.png")
	icone_moeda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone_moeda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	camada_hud.add_child(icone_moeda)
	rotulo_moedas = criar_rotulo("0", 38, Color(1, 0.88, 0.45))
	camada_hud.add_child(rotulo_moedas)
	var icone_gema := TextureRect.new()
	icone_gema.name = "icone_gema"
	icone_gema.texture = tex("res://assets/itens/gema-verde.png")
	icone_gema.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone_gema.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	camada_hud.add_child(icone_gema)
	rotulo_gemas = criar_rotulo("0", 38, Color(0.55, 1, 0.7))
	camada_hud.add_child(rotulo_gemas)
	# objetivo com painel e margem da borda (legivel sobre qualquer chao)
	painel_objetivo = Panel.new()
	var estilo_objetivo := StyleBoxFlat.new()
	estilo_objetivo.bg_color = Color(0.05, 0.08, 0.14, 0.72)
	estilo_objetivo.border_color = Color(0.85, 0.66, 0.25, 0.9)
	estilo_objetivo.set_border_width_all(2)
	estilo_objetivo.set_corner_radius_all(12)
	painel_objetivo.add_theme_stylebox_override("panel", estilo_objetivo)
	camada_hud.add_child(painel_objetivo)
	rotulo_objetivo = criar_rotulo("", 30, Color(1, 0.95, 0.8))
	rotulo_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camada_hud.add_child(rotulo_objetivo)
	# placa do nome do lugar
	rotulo_lugar = criar_rotulo("", 52, Color(1, 0.9, 0.55))
	rotulo_lugar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_lugar.modulate.a = 0.0
	camada_hud.add_child(rotulo_lugar)
	# minimapa simples (vila em cima, floresta embaixo, bau dourado)
	minimapa = Panel.new()
	var estilo_mapa := StyleBoxFlat.new()
	estilo_mapa.bg_color = Color(0.78, 0.83, 0.56, 0.95)
	estilo_mapa.border_color = Color(0.85, 0.66, 0.25)
	estilo_mapa.set_border_width_all(3)
	estilo_mapa.set_corner_radius_all(12)
	minimapa.add_theme_stylebox_override("panel", estilo_mapa)
	camada_hud.add_child(minimapa)
	var faixa_vila := ColorRect.new()
	faixa_vila.name = "faixa_vila"
	faixa_vila.color = Color(0.88, 0.76, 0.48, 1.0)
	minimapa.add_child(faixa_vila)
	var faixa_floresta := ColorRect.new()
	faixa_floresta.name = "faixa_floresta"
	faixa_floresta.color = Color(0.15, 0.44, 0.2, 1.0)
	minimapa.add_child(faixa_floresta)
	var caminho_mapa := ColorRect.new()
	caminho_mapa.name = "caminho_mapa"
	caminho_mapa.color = Color(0.72, 0.58, 0.36, 1.0)
	minimapa.add_child(caminho_mapa)
	var rotulo_vila_mapa := criar_rotulo("VILA", 19, Color(0.25, 0.18, 0.05))
	rotulo_vila_mapa.name = "rotulo_vila_mapa"
	minimapa.add_child(rotulo_vila_mapa)
	var rotulo_floresta_mapa := criar_rotulo("FLORESTA", 19, Color(0.92, 1, 0.85))
	rotulo_floresta_mapa.name = "rotulo_floresta_mapa"
	minimapa.add_child(rotulo_floresta_mapa)
	minimapa_bau = ColorRect.new()
	minimapa_bau.color = Color(1, 0.62, 0.05)
	minimapa.add_child(minimapa_bau)
	minimapa_jogador = ColorRect.new()
	minimapa_jogador.color = Color(0.05, 0.75, 1)
	minimapa.add_child(minimapa_jogador)
	var pilula := Panel.new()
	pilula.name = "pilula_plano"
	var estilo_pilula := StyleBoxFlat.new()
	estilo_pilula.bg_color = Color(0.05, 0.07, 0.14, 0.78)
	estilo_pilula.border_color = Color(0.85, 0.66, 0.25)
	estilo_pilula.set_border_width_all(3)
	estilo_pilula.set_corner_radius_all(26)
	pilula.add_theme_stylebox_override("panel", estilo_pilula)
	camada_hud.add_child(pilula)
	rotulo_plano = criar_rotulo("LUZ", 40, Color(1, 0.9, 0.55))
	rotulo_plano.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_hud.add_child(rotulo_plano)
	var dica_hud := criar_rotulo("Bússola: K / A    Atacar: J / B    Falar: E / X", 26, Color(1, 1, 1, 0.75))
	dica_hud.name = "dica_hud"
	camada_hud.add_child(dica_hud)

	# --- diálogo (caixa dourada com plaquinha de nome)
	camada_dialogo = Control.new()
	camada_dialogo.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(camada_dialogo)
	var caixa := Panel.new()
	caixa.name = "caixa_dialogo"
	var estilo_caixa := StyleBoxFlat.new()
	estilo_caixa.bg_color = Color(0.05, 0.08, 0.16, 0.94)
	estilo_caixa.border_color = Color(0.85, 0.66, 0.25)
	estilo_caixa.set_border_width_all(5)
	estilo_caixa.set_corner_radius_all(20)
	caixa.add_theme_stylebox_override("panel", estilo_caixa)
	camada_dialogo.add_child(caixa)
	var plaquinha := Panel.new()
	plaquinha.name = "plaquinha_nome"
	var estilo_plaquinha := StyleBoxFlat.new()
	estilo_plaquinha.bg_color = Color(0.16, 0.11, 0.05, 0.96)
	estilo_plaquinha.border_color = Color(0.9, 0.7, 0.3)
	estilo_plaquinha.set_border_width_all(3)
	estilo_plaquinha.set_corner_radius_all(12)
	plaquinha.add_theme_stylebox_override("panel", estilo_plaquinha)
	camada_dialogo.add_child(plaquinha)
	dialogo_nome_label = criar_rotulo("", 40, Color(1, 0.84, 0.43))
	camada_dialogo.add_child(dialogo_nome_label)
	dialogo_texto_label = criar_rotulo("", 38, Color(0.97, 0.96, 0.92))
	dialogo_texto_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camada_dialogo.add_child(dialogo_texto_label)
	dialogo_seta = criar_rotulo("▼", 34, Color(1, 0.84, 0.43))
	camada_dialogo.add_child(dialogo_seta)

	# --- pausa
	camada_pausa = Control.new()
	camada_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(camada_pausa)
	var esc4 := ColorRect.new()
	esc4.color = Color(0.02, 0.03, 0.08, 0.62)
	esc4.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_pausa.add_child(esc4)
	var titulo_pausa := criar_rotulo("PAUSA", 64, Color(1, 0.84, 0.43))
	titulo_pausa.name = "titulo_pausa"
	titulo_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada_pausa.add_child(titulo_pausa)
	var opcoes_pausa := ["CONTINUAR", "AJUSTES", "SALVAR E VOLTAR AO MENU"]
	for i in opcoes_pausa.size():
		var b := criar_botao(opcoes_pausa[i], 40)
		b.name = "pausa_" + str(i)
		b.pressed.connect(_on_pausa_botao.bind(i))
		camada_pausa.add_child(b)

	# --- controles touch DELE: folha dourada que o Fabrício mandou
	camada_touch = Control.new()
	camada_touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(camada_touch)
	var botoes_dele := {
		"touch_dpad": "btn-dpad.png", "touch_bussola": "btn-a-bussola.png",
		"touch_atacar": "btn-b-atacar.png", "touch_falar": "btn-x-falar.png",
		"touch_pausa_touch": "btn-engrenagem.png",
	}
	for nome in botoes_dele.keys():
		var tr := TextureRect.new()
		tr.name = nome
		tr.texture = tex("res://assets/ui/" + botoes_dele[nome])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate.a = 0.94
		camada_touch.add_child(tr)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)

	flash = ColorRect.new()
	flash.color = Color(0.85, 0.75, 1.0, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)
	# NENHUM Control pode comer o toque/clique: a entrada e tratada de forma
	# explicita em _input (toque, mouse, teclado e gamepad). Era isto que
	# travava a tela "TOQUE PARA INICIAR" no celular na 0.1.0.
	ignorar_mouse(ui)

func ignorar_mouse(no: Node) -> void:
	if no is Control:
		(no as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for filho in no.get_children():
		ignorar_mouse(filho)

func criar_slider(rotulo: String, valor: float) -> HSlider:
	var l := criar_rotulo(rotulo, 40)
	l.name = "rotulo_" + rotulo
	camada_ajustes.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.custom_minimum_size = Vector2(560, 48)
	camada_ajustes.add_child(s)
	return s

func pontos_coracao(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 33:
		var t := TAU * i / 32.0
		var px := 16.0 * pow(sin(t), 3)
		var py := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		pts.append(Vector2(px, -py) * r / 17.0)
	return pts

func organizar_ui() -> void:
	var vp := get_viewport_rect().size
	var s := vp.y / 1080.0
	# título
	rotulo_toque.position = Vector2(vp.x / 2 - 400 * s, vp.y - 170 * s)
	rotulo_toque.size = Vector2(800 * s, 80 * s)
	var cred_t: Label = camada_titulo.get_node("creditos_titulo")
	cred_t.position = Vector2(36 * s, vp.y - 64 * s)
	# menu
	for i in botoes_menu.size():
		var b := botoes_menu[i]
		b.size = Vector2(640 * s, 92 * s)
		b.position = Vector2(vp.x / 2 - 320 * s, vp.y * 0.415 + i * 116 * s)
		gemas_menu[i].position = Vector2(52 * s, 46 * s)
		gemas_menu[i].scale = Vector2(s, s)
	var rodape: Label = camada_menu.get_node("rodape_menu")
	rodape.position = Vector2(vp.x / 2 - 800 * s, vp.y - 66 * s)
	rodape.size = Vector2(1600 * s, 44 * s)
	var cred_m: Label = camada_menu.get_node("creditos_menu")
	cred_m.position = Vector2(36 * s, vp.y - 118 * s)
	# ajustes
	var titulo_aj: Label = camada_ajustes.get_node("titulo_ajustes")
	titulo_aj.position = Vector2(vp.x / 2 - 400 * s, 90 * s)
	titulo_aj.size = Vector2(800 * s, 90 * s)
	var y := 300.0 * s
	for filho in camada_ajustes.get_children():
		if filho is Label and filho.name.begins_with("rotulo_"):
			filho.position = Vector2(vp.x / 2 - 560 * s, y)
			y += 58 * s
		elif filho is HSlider:
			filho.position = Vector2(vp.x / 2 - 560 * s, y)
			filho.size = Vector2(1120 * s, 48 * s)
			y += 92 * s
	check_tela_cheia.position = Vector2(vp.x / 2 - 560 * s, y + 10 * s)
	check_tela_cheia.size = Vector2(700 * s, 64 * s)
	y += 110 * s
	var btn_tc: Button = camada_ajustes.get_node("btn_editar_teclas")
	btn_tc.size = Vector2(640 * s, 88 * s)
	btn_tc.position = Vector2(vp.x / 2 - 320 * s, y)
	y += 112 * s
	var btn_v: Button = camada_ajustes.get_node("btn_voltar_ajustes")
	btn_v.size = Vector2(640 * s, 88 * s)
	btn_v.position = Vector2(vp.x / 2 - 320 * s, y)
	var cred_a: Label = camada_ajustes.get_node("creditos_ajustes")
	cred_a.position = Vector2(36 * s, vp.y - 64 * s)
	# teclas
	var titulo_tc: Label = camada_teclas.get_node("titulo_teclas")
	titulo_tc.position = Vector2(vp.x / 2 - 500 * s, 56 * s)
	titulo_tc.size = Vector2(1000 * s, 84 * s)
	var dica_tc: Label = camada_teclas.get_node("dica_teclas")
	dica_tc.position = Vector2(vp.x / 2 - 800 * s, 146 * s)
	dica_tc.size = Vector2(1600 * s, 44 * s)
	var i := 0
	for acao in rotulos_acao.keys():
		var b: Button = botoes_teclas[acao]
		var coluna := i % 2
		var linha := i / 2
		b.size = Vector2(760 * s, 84 * s)
		b.position = Vector2(vp.x / 2 - 790 * s + coluna * 800 * s, 220 * s + linha * 104 * s)
		i += 1
	var btn_vtc: Button = camada_teclas.get_node("btn_voltar_teclas")
	btn_vtc.size = Vector2(640 * s, 88 * s)
	btn_vtc.position = Vector2(vp.x / 2 - 320 * s, vp.y - 140 * s)
	# HUD
	for j in coracoes.size():
		coracoes[j].position = Vector2(30 * s + j * 64 * s, 22 * s)
		coracoes[j].size = Vector2(58 * s, 58 * s)
	var icone_moeda: TextureRect = camada_hud.get_node("icone_moeda")
	icone_moeda.position = Vector2(34 * s, 88 * s)
	icone_moeda.size = Vector2(46 * s, 46 * s)
	rotulo_moedas.position = Vector2(88 * s, 92 * s)
	var icone_gema: TextureRect = camada_hud.get_node("icone_gema")
	icone_gema.position = Vector2(190 * s, 86 * s)
	icone_gema.size = Vector2(42 * s, 50 * s)
	rotulo_gemas.position = Vector2(240 * s, 92 * s)
	painel_objetivo.position = Vector2(26 * s, 138 * s)
	painel_objetivo.size = Vector2(612 * s, 92 * s)
	rotulo_objetivo.position = Vector2(48 * s, 150 * s)
	rotulo_objetivo.size = Vector2(568 * s, 72 * s)
	rotulo_lugar.position = Vector2(vp.x / 2 - 600 * s, 104 * s)
	rotulo_lugar.size = Vector2(1200 * s, 70 * s)
	minimapa.position = Vector2(vp.x - 196 * s, 140 * s)
	minimapa.size = Vector2(162 * s, 196 * s)
	var faixa: ColorRect = minimapa.get_node("faixa_floresta")
	faixa.position = Vector2(6 * s, 6 * s + 184 * s * 1930.0 / MUNDO.y)
	faixa.size = Vector2(150 * s, 184 * s * (MUNDO.y - 1930.0) / MUNDO.y)
	var faixa_v: ColorRect = minimapa.get_node("faixa_vila")
	faixa_v.position = Vector2(6 * s, 6 * s)
	faixa_v.size = Vector2(150 * s, 184 * s * 1930.0 / MUNDO.y)
	var caminho_m: ColorRect = minimapa.get_node("caminho_mapa")
	caminho_m.position = Vector2(6 * s + 150 * s * 1400.0 / MUNDO.x - 4 * s, 6 * s)
	caminho_m.size = Vector2(8 * s, 184 * s)
	var rot_v: Label = minimapa.get_node("rotulo_vila_mapa")
	rot_v.position = Vector2(12 * s, 10 * s)
	var rot_f: Label = minimapa.get_node("rotulo_floresta_mapa")
	rot_f.position = Vector2(12 * s, 6 * s + 184 * s * 1930.0 / MUNDO.y + 4 * s)
	minimapa_bau.size = Vector2(14 * s, 14 * s)
	minimapa_jogador.size = Vector2(14 * s, 14 * s)
	minimapa_bau.position = Vector2(6 * s + 150 * s * 1400.0 / MUNDO.x - 7 * s,
		6 * s + 184 * s * 3220.0 / MUNDO.y - 7 * s)
	minimapa_jogador.position = Vector2(6 * s + 150 * s * jogador_pos.x / MUNDO.x - 7 * s,
		6 * s + 184 * s * jogador_pos.y / MUNDO.y - 7 * s)
	minimapa.visible = interior_atual == ""
	rotulo_plano.position = Vector2(vp.x / 2 - 200 * s, 26 * s)
	rotulo_plano.size = Vector2(400 * s, 56 * s)
	var pilula: Panel = camada_hud.get_node("pilula_plano")
	pilula.position = Vector2(vp.x / 2 - 150 * s, 18 * s)
	pilula.size = Vector2(300 * s, 64 * s)
	var dica_hud: Label = camada_hud.get_node("dica_hud")
	dica_hud.position = Vector2(36 * s, vp.y - 52 * s)
	dica_hud.visible = not usar_touch()
	# diálogo
	var caixa: Panel = camada_dialogo.get_node("caixa_dialogo")
	var largura_caixa := minf(vp.x * 0.88, 1680.0 * s)
	caixa.size = Vector2(largura_caixa, 244 * s)
	caixa.position = Vector2((vp.x - largura_caixa) / 2.0, vp.y - 244 * s - 34 * s)
	var plaquinha: Panel = camada_dialogo.get_node("plaquinha_nome")
	plaquinha.position = caixa.position + Vector2(36 * s, -30 * s)
	plaquinha.size = Vector2(minf(caixa.size.x - 72 * s, 760 * s), 62 * s)
	dialogo_nome_label.position = plaquinha.position + Vector2(26 * s, 8 * s)
	dialogo_nome_label.size = Vector2(plaquinha.size.x - 52 * s, 48 * s)
	dialogo_texto_label.position = caixa.position + Vector2(44 * s, 52 * s)
	dialogo_texto_label.size = Vector2(caixa.size.x - 88 * s, 150 * s)
	dialogo_seta.position = caixa.position + Vector2(caixa.size.x - 76 * s, caixa.size.y - 62 * s)
	# pausa
	var titulo_p: Label = camada_pausa.get_node("titulo_pausa")
	titulo_p.position = Vector2(vp.x / 2 - 400 * s, vp.y * 0.16)
	titulo_p.size = Vector2(800 * s, 90 * s)
	for j in 3:
		var b: Button = camada_pausa.get_node("pausa_" + str(j))
		b.size = Vector2(760 * s, 92 * s)
		b.position = Vector2(vp.x / 2 - 380 * s, vp.y * 0.34 + j * 122 * s)
	# touch: botoes dele, grandes e confortaveis
	var dpad: TextureRect = camada_touch.get_node("touch_dpad")
	dpad.size = Vector2(350 * s, 350 * s)
	dpad.position = Vector2(34 * s, vp.y - 384 * s)
	var pos_acoes := {
		"touch_bussola": [Vector2(vp.x - 238 * s, vp.y - 306 * s), 204.0],
		"touch_atacar": [Vector2(vp.x - 428 * s, vp.y - 216 * s), 182.0],
		"touch_falar": [Vector2(vp.x - 232 * s, vp.y - 498 * s), 172.0],
		"touch_pausa_touch": [Vector2(vp.x - 138 * s, 26 * s), 104.0],
	}
	for nome in pos_acoes.keys():
		var tr: TextureRect = camada_touch.get_node(nome)
		var tam: float = pos_acoes[nome][1] * s
		tr.size = Vector2(tam, tam)
		tr.position = pos_acoes[nome][0]

func usar_touch() -> bool:
	return forcar_touch or OS.has_feature("android") or DisplayServer.is_touchscreen_available()

# ---------------------------------------------------------------- fluxo
func mudar_estado(novo: String) -> void:
	if estado in ["menu", "ajustes"] and novo in ["ajustes", "teclas"]:
		estado_anterior = estado
	estado = novo
	tempo_estado = 0.0
	camada_titulo.visible = novo == "titulo"
	camada_menu.visible = novo == "menu"
	camada_ajustes.visible = novo == "ajustes"
	camada_teclas.visible = novo == "teclas"
	camada_hud.visible = novo in ["jogo", "dialogo", "pausa"]
	camada_dialogo.visible = novo == "dialogo"
	camada_pausa.visible = novo == "pausa"
	camada_touch.visible = usar_touch() and novo == "jogo"
	mundo_no.visible = novo in ["jogo", "dialogo", "pausa"] and interior_atual == ""
	interior_no.visible = novo in ["jogo", "dialogo", "pausa"] and interior_atual != ""
	neblina.visible = plano_cinzas and (mundo_no.visible or interior_no.visible)
	polen.visible = not plano_cinzas and interior_atual == "" and novo in ["jogo", "dialogo", "pausa"]
	if novo in ["jogo", "dialogo"]:
		get_viewport().gui_release_focus()
	musica.volume_db = -7.0 if interior_atual != "" else 0.0
	if novo == "menu":
		botao_continuar.disabled = not existe_save()
		botoes_menu[0].grab_focus()
		_on_menu_foco(0)
		tocar_musica("menu")
	elif novo == "titulo":
		tocar_musica("menu")
	elif novo in ["jogo", "dialogo", "pausa"]:
		tocar_musica(musica_da_area())
	organizar_ui()

func tocar_musica(qual: String) -> void:
	if tocando_musica == qual and musica.playing:
		return
	tocando_musica = qual
	var caminhos := {"menu": "menu-tema", "vila": "vila", "floresta": "floresta", "batalha": "batalha"}
	var caminho: String = "res://assets/audio/" + caminhos.get(qual, "vila") + ".ogg"
	var stream: AudioStreamOggVorbis = load(caminho)
	if stream:
		stream.loop = true
		musica.stream = stream
		musica.pitch_scale = 0.86 if (qual in ["vila", "floresta"] and plano_cinzas) else 1.0
		musica.play()

func musica_da_area() -> String:
	if interior_atual != "":
		return "vila"
	if area_atual == "floresta":
		for ini in inimigos:
			if ini.vivo and (not ini.so_cinzas or plano_cinzas) and jogador_pos.distance_to(ini.pos) < 560.0:
				return "batalha"
		return "floresta"
	return "vila"

func _on_menu_foco(indice: int) -> void:
	for i in gemas_menu.size():
		gemas_menu[i].visible = i == indice and not botoes_menu[i].disabled

func _on_menu_botao(indice: int) -> void:
	match indice:
		0: entrar_vila(false)
		1: entrar_vila(true)
		2: mudar_estado("ajustes")
		3: get_tree().quit()

func _on_pausa_botao(indice: int) -> void:
	match indice:
		0: mudar_estado("jogo")
		1:
			estado_anterior = "pausa"
			mudar_estado("ajustes")
		2:
			salvar_jogo()
			mudar_estado("menu")

func _on_capturar_tecla(acao: String) -> void:
	capturando_tecla = acao
	atualizar_botoes_teclas()

func atualizar_botoes_teclas() -> void:
	for acao in rotulos_acao.keys():
		var b: Button = botoes_teclas[acao]
		if capturando_tecla == acao:
			b.text = rotulos_acao[acao] + ":  pressione uma tecla..."
		else:
			b.text = rotulos_acao[acao] + ":  " + OS.get_keycode_string(teclas[acao])

func _on_touch_acao(acao: String) -> void:
	match acao:
		"bussola":
			if estado == "jogo": alternar_plano()
		"atacar":
			if estado == "jogo": iniciar_ataque()
			elif estado == "dialogo": avancar_dialogo()
		"falar":
			if estado == "jogo": tentar_falar()
			elif estado == "dialogo": avancar_dialogo()
		"pausa_touch":
			if estado == "jogo": mudar_estado("pausa")
			elif estado == "pausa": mudar_estado("jogo")

func entrar_vila(continuar: bool) -> void:
	plano_cinzas = false
	interior_atual = ""
	jogador_pos = Vector2(1400, 1280)
	direcao = "frente"
	vida = vida_max
	moedas = 0
	gemas = 0
	objetivo = 0
	invencivel = 0.0
	area_atual = "vila"
	reiniciar_entidades()
	var interior_salvo := ""
	if continuar:
		var cfg := ConfigFile.new()
		if cfg.load("user://save.cfg") == OK:
			jogador_pos = Vector2(cfg.get_value("jogo", "pos_x", 1400), cfg.get_value("jogo", "pos_y", 1280))
			plano_cinzas = cfg.get_value("jogo", "cinzas", false)
			interior_salvo = cfg.get_value("jogo", "interior", "")
			vida = clampi(cfg.get_value("jogo", "vida", vida_max), 1, vida_max)
			moedas = cfg.get_value("jogo", "moedas", 0)
			gemas = cfg.get_value("jogo", "gemas", 0)
			objetivo = cfg.get_value("jogo", "objetivo", 0)
			if cfg.get_value("jogo", "bau_aberto", false):
				bau_floresta.aberto = true
				bau_floresta.sprite.texture = tex("res://assets/itens/bau-real-aberto-tesouro.png")
	area_atual = "floresta" if jogador_pos.y > 1980.0 else "vila"
	if interior_salvo != "":
		construir_interior(interior_salvo)
		interior_atual = interior_salvo
		reparentar_jogador(interior_no)
		ajustar_camera_interior()
	else:
		reparentar_jogador(mundo_no)
		ajustar_camera_vila()
	aplicar_plano(false)
	mudar_estado("jogo")
	camera.position = jogador_pos if interior_atual == "" else Vector2(960, 590)
	camera.reset_smoothing()
	atualizar_jogador_sprite(0.0)
	atualizar_hud()
	mostrar_lugar("Floresta de Aethel" if area_atual == "floresta" else "Vila de Aethel")

func reparentar_jogador(pai: Node2D) -> void:
	if jogador.get_parent() != pai:
		jogador.get_parent().remove_child(jogador)
		pai.add_child(jogador)

func ajustar_camera_vila() -> void:
	camera.zoom = Vector2.ONE
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MUNDO.x)
	camera.limit_bottom = int(MUNDO.y)

func ajustar_camera_interior() -> void:
	camera.zoom = Vector2(1.3, 1.3)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1920
	camera.limit_bottom = 1080

func alternar_plano(sem_flash := false) -> void:
	plano_cinzas = not plano_cinzas
	aplicar_plano(not sem_flash)

func aplicar_plano(com_flash: bool) -> void:
	modulacao.color = Color(0.58, 0.52, 0.8) if plano_cinzas else Color.WHITE
	veu_cinzas.visible = plano_cinzas
	neblina.visible = plano_cinzas and estado in ["jogo", "dialogo", "pausa"]
	polen.visible = not plano_cinzas and interior_atual == "" and estado in ["jogo", "dialogo", "pausa"]
	for ini in inimigos:
		var ativo: bool = ini.vivo and (not ini.so_cinzas or plano_cinzas)
		ini.sprite.visible = ativo
		ini.sombra.visible = ativo
	rotulo_plano.text = "CINZAS" if plano_cinzas else "LUZ"
	rotulo_plano.add_theme_color_override("font_color",
		Color(0.82, 0.72, 1.0) if plano_cinzas else Color(1, 0.9, 0.55))
	musica.pitch_scale = 0.86 if plano_cinzas else 1.0
	for m in moveis_int:
		if m.arruinado != null:
			m.normal.visible = not plano_cinzas
			m.arruinado.visible = plano_cinzas
		else:
			m.normal.modulate = Color(0.62, 0.58, 0.85) if plano_cinzas else Color.WHITE
	for npc in npcs_int:
		npc.sprite.modulate = Color(0.8, 0.78, 1.0, 0.72) if plano_cinzas else Color.WHITE
	queue_redraw()
	if com_flash:
		flash.color = Color(0.62, 0.45, 1.0, 0.34) if plano_cinzas else Color(1.0, 0.9, 0.6, 0.3)
		var tw := create_tween()
		tw.tween_property(flash, "color:a", 0.0, 0.24)

func iniciar_dialogo(nome: String, falas: Array) -> void:
	dialogo_nome = nome
	dialogo_falas = falas
	dialogo_indice = 0
	mudar_estado("dialogo")
	mostrar_fala()

func mostrar_fala() -> void:
	dialogo_nome_label.text = dialogo_nome
	dialogo_texto_label.text = dialogo_falas[dialogo_indice]

func avancar_dialogo() -> void:
	dialogo_indice += 1
	if dialogo_indice >= dialogo_falas.size():
		if objetivo == 0 and dialogo_nome != "Placa da praça":
			objetivo = 1
		elif objetivo == 1 and dialogo_nome.begins_with("Escrivaninha"):
			objetivo = 2
		atualizar_hud()
		mudar_estado("jogo")
	else:
		mostrar_fala()

func tentar_falar() -> void:
	var melhor: Dictionary = {}
	var melhor_dist := 170.0
	var lista_npcs: Array = npcs_int if interior_atual != "" else npcs
	for npc in lista_npcs:
		var d := jogador_pos.distance_to(npc.pos)
		if d < melhor_dist:
			melhor_dist = d
			melhor = npc
	if not melhor.is_empty():
		var titulos := {
			"Bram": "Bram — Loja Geral", "Tilda": "Tilda — Taverna e Estalagem",
			"Gorin": "Gorin — Ferreiro", "Lysa": "Lysa — Loja de Poções",
			"Corvin": "Corvin — Banco e Guilda", "Nara": "Nara — Feirante",
			"Pip": "Pip — Feirante",
		}
		iniciar_dialogo(titulos.get(melhor.nome, melhor.nome), falas_npc(melhor.nome))
	elif interior_atual != "" and not interagivel_int.is_empty() and jogador_pos.distance_to(interagivel_int.pos) < 190.0:
		iniciar_dialogo(interagivel_int.titulo, interagivel_int.falas)
	elif interior_atual == "" and not bau_floresta.is_empty() and jogador_pos.distance_to(bau_floresta.pos) < 190.0:
		if bau_floresta.aberto:
			iniciar_dialogo("Baú da floresta", ["Vazio. A pista do Mestre Eldan já está com você, Lior."])
		else:
			bau_floresta.aberto = true
			bau_floresta.sprite.texture = tex("res://assets/itens/bau-real-aberto-tesouro.png")
			moedas += 50
			gemas += 3
			if objetivo <= 3:
				objetivo = 4
			atualizar_hud()
			salvar_jogo()
			iniciar_dialogo("Baú da floresta", [
				"Dentro do baú: 50 moedas, 3 gemas... e um pergaminho com a letra do Mestre Eldan.",
				"\"Se você leu isto, a fenda já me levou. Siga a bússola rachada até o Santuário da Terra. Não confie no reflexo que sorri.\""])
	elif interior_atual == "" and jogador_pos.distance_to(Vector2(1560, 1960)) < 180.0:
		iniciar_dialogo("Placa do caminho do sul", [
			"\"Floresta de Aethel. Geleias e saqueadores à frente. Nas Cinzas, piores.\"",
			"Corte arbustos, quebre potes e cuide dos corações, Lior."])
	elif interior_atual == "" and jogador_pos.distance_to(Vector2(1520, 1370)) < 170.0:
		iniciar_dialogo("Placa da praça", [
			"\"Vila de Aethel — praça da fonte. Oficina do cartógrafo-mor ao noroeste.\"",
			"Andar: setas, WASD, D-pad ou analógico. Bússola: K ou botão A. Atacar: J ou botão B. Falar: E ou botão X."])

func iniciar_ataque() -> void:
	if atacando <= 0.0:
		atacando = 0.36
		tempo_anim = 0.0
		aplicar_golpe()

func vetor_direcao() -> Vector2:
	match direcao:
		"frente": return Vector2(0, 1)
		"costas": return Vector2(0, -1)
		"esquerda": return Vector2(-1, 0)
		_: return Vector2(1, 0)

func aplicar_golpe() -> void:
	if interior_atual != "":
		return
	var centro := jogador_pos + vetor_direcao() * 78.0
	for c in cortaveis:
		if not c.cortado and centro.distance_to(c.pos) < 96.0:
			c.cortado = true
			c.respawn = 26.0
			c.sprite.texture = tex("res://assets/cenario/arbusto-cortado.png")
			soltar_drop(c.pos)
	for q in quebraveis:
		if not q.quebrado and centro.distance_to(q.pos) < 96.0:
			q.quebrado = true
			q.sprite.texture = tex("res://assets/cenario/barril-quebrado.png")
			q.sprite.modulate = Color(0.85, 0.8, 0.75)
			soltar_drop(q.pos)
			soltar_drop(q.pos + Vector2(36, 10))
	for ini in inimigos:
		if ini.vivo and (not ini.so_cinzas or plano_cinzas) and centro.distance_to(ini.pos) < 112.0:
			ini.hp -= 1
			ini.flash = 0.18
			ini.pos += vetor_direcao() * 64.0
			if ini.hp <= 0:
				ini.vivo = false
				ini.sprite.visible = false
				ini.sombra.visible = false
				soltar_drop(ini.pos)
				soltar_drop(ini.pos + Vector2(-34, 14))
				if randf() < 0.45:
					criar_coletavel("coracao", ini.pos + Vector2(34, 14))

func soltar_drop(pos: Vector2) -> void:
	var r := randf()
	if r < 0.42:
		criar_coletavel("moeda", pos)
	elif r < 0.62:
		criar_coletavel("gema", pos)
	elif r < 0.78:
		criar_coletavel("coracao", pos)

func criar_coletavel(tipo: String, pos: Vector2) -> void:
	var arq: String = {"moeda": "moeda-ouro.png", "gema": "gema-verde.png", "coracao": "coracao.png"}[tipo]
	var sp := sprite_em("res://assets/itens/" + arq, pos, 52.0, mundo_no)
	sp.z_index = 3
	coletaveis.append({"tipo": tipo, "pos": pos, "sprite": sp, "tempo": randf() * 6.0})

func reiniciar_entidades() -> void:
	for ini in inimigos:
		ini.hp = ini.hp_max + (1 if plano_cinzas else 0)
		ini.vivo = true
		ini.pos = ini.casa
		ini.sprite.position = ini.pos
	for c in cortaveis:
		c.cortado = false
		c.sprite.texture = c.tex
	for q in quebraveis:
		q.quebrado = false
		q.sprite.texture = q.tex
		q.sprite.modulate = Color.WHITE
	for col in coletaveis:
		col.sprite.queue_free()
	coletaveis.clear()
	if not bau_floresta.is_empty():
		bau_floresta.aberto = false
		bau_floresta.sprite.texture = tex("res://assets/itens/bau-real-fechado.png")

func atualizar_hud() -> void:
	if coracoes.is_empty():
		return
	for i in coracoes.size():
		var restante := vida - i * 2
		coracoes[i].texture = tex_coracao if restante >= 2 else (tex_coracao_metade if restante == 1 else tex_coracao_vazio)
	rotulo_moedas.text = str(moedas)
	rotulo_gemas.text = str(gemas)
	var textos := ["Objetivo: fale com os moradores da vila",
		"Objetivo: investigue a oficina do Mestre Eldan",
		"Objetivo: siga o caminho ao sul, para a floresta",
		"Objetivo: abra o baú no fim da floresta",
		"Objetivo: leve a pista ao Santuário da Terra"]
	rotulo_objetivo.text = textos[clampi(objetivo, 0, textos.size() - 1)]

func mostrar_lugar(nome: String) -> void:
	if rotulo_lugar:
		rotulo_lugar.text = nome
		rotulo_lugar.modulate.a = 1.0
		lugar_tempo = 2.6

# ---------------------------------------------------------------- entrada
# Entrada explicita: toque (multitoque), mouse, teclado e gamepad.
# Nada passa por _unhandled_input nem por gui_input dos Controls — era o
# Control de tela cheia com mouse_filter STOP que comia o toque na 0.1.0.
func _input(event: InputEvent) -> void:
	if capturando_tecla != "":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode != KEY_ESCAPE:
				teclas[capturando_tecla] = event.physical_keycode
				configurar_entrada()
				salvar_ajustes()
			capturando_tecla = ""
			atualizar_botoes_teclas()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			pressionar_em(event.position, event.index)
		else:
			soltar_toque(event.index)
		return
	if event is InputEventScreenDrag:
		arrastar_em(event.position, event.index)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressionar_em(event.position, -1)
		else:
			soltar_toque(-1)
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		arrastar_em(event.position, -1)
		return
	if estado == "titulo":
		if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			if tempo_estado > 0.2:
				mudar_estado("menu")
		return
	if estado == "dialogo":
		if event.is_action_pressed("falar") or event.is_action_pressed("atacar"):
			avancar_dialogo()
		return
	if estado == "jogo":
		if event.is_action_pressed("pausa"):
			mudar_estado("pausa")
		elif event.is_action_pressed("bussola"):
			alternar_plano()
		elif event.is_action_pressed("atacar"):
			iniciar_ataque()
		elif event.is_action_pressed("falar"):
			tentar_falar()
	elif estado == "pausa":
		if event.is_action_pressed("pausa"):
			mudar_estado("jogo")
	elif estado in ["ajustes", "teclas"]:
		if event.is_action_pressed("pausa"):
			mudar_estado("ajustes" if estado == "teclas" else (estado_anterior if estado_anterior in ["menu", "pausa"] else "menu"))

func camada_atual() -> Control:
	match estado:
		"menu": return camada_menu
		"ajustes": return camada_ajustes
		"teclas": return camada_teclas
		"pausa": return camada_pausa
	return null

func pressionar_em(pos: Vector2, indice: int) -> void:
	if transicao:
		return
	if estado == "titulo":
		if tempo_estado > 0.2:
			mudar_estado("menu")
		return
	if estado == "dialogo":
		avancar_dialogo()
		return
	if estado == "jogo":
		# botoes touch DELE (multitoque: cada dedo com seu indice)
		if camada_touch.visible:
			var dpad: TextureRect = camada_touch.get_node("touch_dpad")
			if dpad.get_global_rect().grow(26).has_point(pos):
				var dir_nome := direcao_do_dpad(pos)
				if dir_nome != "":
					toques_ativos[indice] = dir_nome
					touch_flags[dir_nome] = true
					dpad.modulate = Color(1.12, 1.08, 0.95, 1.0)
					return
			for nome in ["touch_bussola", "touch_atacar", "touch_falar", "touch_pausa_touch"]:
				var tr: TextureRect = camada_touch.get_node(nome)
				if tr.get_global_rect().grow(10).has_point(pos):
					var acao: String = nome.trim_prefix("touch_")
					toques_ativos[indice] = acao
					tr.modulate = Color(1.15, 1.1, 0.95, 1.0)
					_on_touch_acao(acao)
					return
		return
	# menu / ajustes / teclas / pausa: botoes tocaveis de verdade
	var camada := camada_atual()
	if camada == null:
		return
	if estado == "ajustes":
		for slider in [slider_musica, slider_efeitos]:
			if slider.get_global_rect().grow(14).has_point(pos):
				arrastando_slider = slider
				ajustar_slider(slider, pos)
				return
		if check_tela_cheia.get_global_rect().grow(10).has_point(pos):
			check_tela_cheia.button_pressed = not check_tela_cheia.button_pressed
			return
	for filho in camada.get_children():
		if filho is Button and not filho.disabled and filho.get_global_rect().has_point(pos):
			if estado == "menu":
				_on_menu_foco(botoes_menu.find(filho))
			filho.grab_focus()
			filho.pressed.emit()
			return

func arrastar_em(pos: Vector2, indice: int) -> void:
	if arrastando_slider != null:
		ajustar_slider(arrastando_slider, pos)
		return
	# deslizar o dedo pelo direcional dourado muda a direcao sem soltar
	if estado == "jogo" and toques_ativos.has(indice) and toques_ativos[indice] in touch_flags:
		var nova := direcao_do_dpad(pos)
		if nova != "" and nova != toques_ativos[indice]:
			touch_flags[toques_ativos[indice]] = false
			toques_ativos[indice] = nova
			touch_flags[nova] = true

func ajustar_slider(slider: HSlider, pos: Vector2) -> void:
	var ret := slider.get_global_rect()
	slider.value = clampf((pos.x - ret.position.x) / ret.size.x, 0.0, 1.0)

func direcao_do_dpad(pos: Vector2) -> String:
	var dpad: TextureRect = camada_touch.get_node("touch_dpad")
	var centro := dpad.get_global_rect().get_center()
	var d := pos - centro
	if d.length() < dpad.size.x * 0.14:
		return ""
	if absf(d.x) > absf(d.y):
		return "direita" if d.x > 0 else "esquerda"
	return "baixo" if d.y > 0 else "cima"

func soltar_toque(indice: int) -> void:
	arrastando_slider = null
	if toques_ativos.has(indice):
		var acao: String = toques_ativos[indice]
		if acao in touch_flags:
			touch_flags[acao] = false
			var dpad: TextureRect = camada_touch.get_node_or_null("touch_dpad")
			if dpad:
				dpad.modulate = Color(1, 1, 1, 0.94)
		else:
			var tr: TextureRect = camada_touch.get_node_or_null("touch_" + acao)
			if tr:
				tr.modulate = Color(1, 1, 1, 0.94)
		toques_ativos.erase(indice)

func vetor_movimento() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_action_pressed("esquerda") or touch_flags.esquerda: v.x -= 1
	if Input.is_action_pressed("direita") or touch_flags.direita: v.x += 1
	if Input.is_action_pressed("cima") or touch_flags.cima: v.y -= 1
	if Input.is_action_pressed("baixo") or touch_flags.baixo: v.y += 1
	# analógico esquerdo do gamepad
	var eixo := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if eixo.length() > 0.28:
		v += eixo
	return v.limit_length(1.0)

func _process(delta: float) -> void:
	tempo_estado += delta
	if teste_touch:
		processar_teste_touch(delta)
	if shot_modo != "" and not teste_touch:
		shot_tempo += delta
		if shot_tempo > 0.8:
			var img := get_viewport().get_texture().get_image()
			img.save_png(shot_caminho)
			print("SHOT_SALVA ", shot_caminho, " ", img.get_size())
			get_tree().quit()
		return
	if estado == "titulo":
		rotulo_toque.modulate.a = 0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 450.0))
	if estado == "dialogo":
		dialogo_seta.modulate.a = 0.3 + 0.7 * absf(sin(Time.get_ticks_msec() / 300.0))
	if lugar_tempo > 0.0:
		lugar_tempo -= delta
		rotulo_lugar.modulate.a = clampf(minf(lugar_tempo, 2.6 - lugar_tempo) * 2.2, 0.0, 1.0)
	if estado != "jogo":
		return
	invencivel = maxf(0.0, invencivel - delta)
	jogador.modulate.a = 0.35 if (invencivel > 0.0 and int(Time.get_ticks_msec() / 90.0) % 2 == 0) else 1.0
	if interior_atual == "":
		atualizar_entidades(delta)
		var nova_area := "floresta" if jogador_pos.y > 1980.0 else "vila"
		if nova_area != area_atual:
			area_atual = nova_area
			if area_atual == "floresta" and objetivo == 2:
				objetivo = 3
				atualizar_hud()
			mostrar_lugar("Floresta de Aethel" if area_atual == "floresta" else "Vila de Aethel")
		tocar_musica(musica_da_area())
		# minimapa
		var s_ui := get_viewport_rect().size.y / 1080.0
		minimapa.visible = true
		minimapa_jogador.position = Vector2(6 * s_ui + 150 * s_ui * jogador_pos.x / MUNDO.x - 7 * s_ui,
			6 * s_ui + 184 * s_ui * jogador_pos.y / MUNDO.y - 7 * s_ui)
		minimapa_bau.position = Vector2(6 * s_ui + 150 * s_ui * 1400.0 / MUNDO.x - 7 * s_ui,
			6 * s_ui + 184 * s_ui * 3220.0 / MUNDO.y - 7 * s_ui)
	else:
		minimapa.visible = false
	var v := vetor_movimento()
	andando = v.length() > 0.05 and atacando <= 0.0
	if andando:
		if absf(v.x) > absf(v.y):
			direcao = "direita" if v.x > 0 else "esquerda"
		else:
			direcao = "frente" if v.y > 0 else "costas"
		var velocidade := 350.0
		var novo := jogador_pos + Vector2(v.x * velocidade * delta, 0)
		if not colide(novo): jogador_pos = novo
		novo = jogador_pos + Vector2(0, v.y * velocidade * delta)
		if not colide(novo): jogador_pos = novo
		if interior_atual != "":
			jogador_pos.x = clampf(jogador_pos.x, 330, 1590)
			var y_max := 1010.0 if (jogador_pos.x > 880 and jogador_pos.x < 1040) else 955.0
			jogador_pos.y = clampf(jogador_pos.y, 415, y_max)
		else:
			jogador_pos.x = clampf(jogador_pos.x, 60, MUNDO.x - 60)
			jogador_pos.y = clampf(jogador_pos.y, 90, MUNDO.y - 40)
	if atacando > 0.0:
		atacando -= delta
	tempo_anim += delta
	atualizar_jogador_sprite(delta)
	camera.position = jogador_pos if interior_atual == "" else Vector2(960, 590)
	neblina.position = jogador_pos
	polen.position = jogador_pos
	if sombra_jogador:
		sombra_jogador.position = jogador_pos + Vector2(0, 4)
		if sombra_jogador.get_parent() != jogador.get_parent():
			sombra_jogador.get_parent().remove_child(sombra_jogador)
			jogador.get_parent().add_child(sombra_jogador)
	porta_cooldown = maxf(0.0, porta_cooldown - delta)
	if not transicao and porta_cooldown <= 0.0:
		if interior_atual == "":
			for porta in portas:
				var zona := Rect2(porta.base.x - 55, porta.base.y + 8, 110, 62)
				if zona.has_point(jogador_pos):
					entrar_interior(porta.id)
					break
		elif jogador_pos.y > 985.0 and jogador_pos.x > 880 and jogador_pos.x < 1040:
			sair_interior()

func atualizar_entidades(delta: float) -> void:
	# guarda em patrulha (pes animados esquerda/direita)
	for npc in npcs:
		if npc.has("patrulha"):
			npc.patrulha_t += delta * 0.055
			var vai := int(npc.patrulha_t) % 2 == 0
			var frac: float = npc.patrulha_t - floorf(npc.patrulha_t)
			var a: Vector2 = npc.patrulha[0] if vai else npc.patrulha[1]
			var b: Vector2 = npc.patrulha[1] if vai else npc.patrulha[0]
			npc.pos = a.lerp(b, frac)
			var dir_nome := "direita" if (b.x > a.x) else "esquerda"
			var quadro := 2 + int(Time.get_ticks_msec() / 190.0) % 3
			npc.sprite.texture = tex("res://assets/personagens/guarda-%s-%d.png" % [dir_nome, quadro])
			npc.sprite.position = npc.pos
			npc.sombra.position = npc.pos + Vector2(0, 4)
	# animais passeando perto de casa
	for a in animais:
		a.anim += delta
		if a.pausa > 0.0:
			a.pausa -= delta
			a.sprite.texture = a.frames[a.dir][0]
			if a.pausa <= 0.0:
				a.alvo = a.casa + Vector2(randf_range(-260, 260), randf_range(-150, 150))
		else:
			var d: Vector2 = a.alvo - a.pos
			if d.length() < 14.0:
				a.pausa = randf_range(1.2, 3.4)
			else:
				var passo := d.normalized() * 74.0 * delta
				a.pos += passo
				a.dir = ("direita" if d.x > 0 else "esquerda") if absf(d.x) > absf(d.y) else ("frente" if d.y > 0 else "costas")
				var quadros: Array = a.frames[a.dir]
				a.sprite.texture = quadros[int(a.anim * 7.0) % quadros.size()]
		var escala_a: float = a.altura / a.sprite.texture.get_height()
		a.sprite.scale = Vector2(escala_a, escala_a)
		a.sprite.offset = Vector2(0, -a.sprite.texture.get_height() / 2.0)
		var pulinho := -absf(sin(a.anim * 9.0)) * 5.0 if a.pausa <= 0.0 and a.tipo != "gato" else 0.0
		a.sprite.position = a.pos + Vector2(0, pulinho)
		a.sombra.position = a.pos + Vector2(0, 4)
	# arbustos cortados renascem
	for c in cortaveis:
		if c.cortado:
			c.respawn -= delta
			if c.respawn <= 0.0:
				c.cortado = false
				c.sprite.texture = c.tex
	# coletaveis: flutuam e sao pegos ao encostar
	for i in range(coletaveis.size() - 1, -1, -1):
		var col = coletaveis[i]
		col.tempo += delta
		col.sprite.position = col.pos + Vector2(0, -14.0 + sin(col.tempo * 4.0) * 6.0)
		if jogador_pos.distance_to(col.pos) < 62.0:
			match col.tipo:
				"moeda": moedas += 1
				"gema": gemas += 1
				"coracao": vida = mini(vida_max, vida + 2)
			atualizar_hud()
			col.sprite.queue_free()
			coletaveis.remove_at(i)
	# inimigos: passeiam, perseguem e machucam
	for ini in inimigos:
		if not ini.vivo or (ini.so_cinzas and not plano_cinzas):
			continue
		ini.anim += delta
		ini.dano_cd = maxf(0.0, ini.dano_cd - delta)
		ini.flash = maxf(0.0, ini.flash - delta)
		ini.sprite.modulate = Color(2.2, 0.7, 0.7) if ini.flash > 0.0 else (Color(0.85, 0.75, 1.15) if plano_cinzas else Color.WHITE)
		var dist := jogador_pos.distance_to(ini.pos)
		var alcance := 660.0 if plano_cinzas else 540.0
		var velocidade := 96.0 if ini.tipo == "geleia" else (188.0 if ini.tipo == "lobo" else 152.0)
		if plano_cinzas:
			velocidade *= 1.28
		if dist < alcance and dist > 58.0:
			ini.pos += (jogador_pos - ini.pos).normalized() * velocidade * delta
			ini.sprite.flip_h = jogador_pos.x < ini.pos.x
		elif ini.pausa > 0.0:
			ini.pausa -= delta
			if ini.pausa <= 0.0:
				ini.alvo = ini.casa + Vector2(randf_range(-300, 300), randf_range(-190, 190))
		else:
			var d2: Vector2 = ini.alvo - ini.pos
			if d2.length() < 16.0:
				ini.pausa = randf_range(0.8, 2.4)
			else:
				ini.pos += d2.normalized() * velocidade * 0.42 * delta
				ini.sprite.flip_h = d2.x < 0
		ini.pos.x = clampf(ini.pos.x, 80, MUNDO.x - 80)
		ini.pos.y = clampf(ini.pos.y, 1980, MUNDO.y - 60)
		var quadros_i: Array = ini.frames
		ini.sprite.texture = quadros_i[int(ini.anim * 6.0) % quadros_i.size()]
		var escala_i: float = ini.altura / ini.sprite.texture.get_height()
		ini.sprite.scale = Vector2(escala_i, escala_i)
		ini.sprite.offset = Vector2(0, -ini.sprite.texture.get_height() / 2.0)
		ini.sprite.position = ini.pos
		ini.sombra.position = ini.pos + Vector2(0, 4)
		if dist < 74.0 and ini.dano_cd <= 0.0 and invencivel <= 0.0:
			ini.dano_cd = 0.95
			invencivel = 1.1
			vida -= 1
			jogador_pos += (jogador_pos - ini.pos).normalized() * 92.0
			atualizar_hud()
			if vida <= 0:
				vida = vida_max
				jogador_pos = Vector2(1400, 1280)
				area_atual = "vila"
				atualizar_hud()
				mostrar_lugar("Vila de Aethel")
				iniciar_dialogo("Lior", ["Ugh... a névoa me trouxe de volta para a praça. Preciso de mais cuidado na floresta."])

func colide(pos: Vector2) -> bool:
	var caixa := Rect2(pos.x - 24, pos.y - 22, 48, 28)
	var lista: Array = colisoes_int if interior_atual != "" else colisoes
	for c in lista:
		if caixa.intersects(c):
			return true
	if interior_atual == "":
		for npc in npcs:
			if npc.has("patrulha") and caixa.intersects(Rect2(npc.pos.x - 42, npc.pos.y - 48, 84, 52)):
				return true
		for a in animais:
			if pos.distance_to(a.pos) < 46.0:
				return true
		for ini in inimigos:
			if ini.vivo and (not ini.so_cinzas or plano_cinzas) and pos.distance_to(ini.pos) < 52.0:
				return true
	return false

func atualizar_jogador_sprite(_delta: float) -> void:
	var t: Texture2D
	if atacando > 0.0:
		var idx := clampi(int((0.36 - atacando) / 0.36 * frames_ataque.size()), 0, frames_ataque.size() - 1)
		t = frames_ataque[idx]
		jogador.flip_h = direcao == "esquerda"
	elif andando:
		var quadros: Array = frames_andar[direcao]
		t = quadros[int(tempo_anim * 9.0) % quadros.size()]
		jogador.flip_h = false
	else:
		t = frames_parado[direcao]
		jogador.flip_h = false
	jogador.texture = t
	jogador.offset = Vector2(0, -t.get_height() / 2.0)
	jogador.position = jogador_pos

# ---------------------------------------------------------------- interiores
# Sala unica 260..1660 x 180..1000; parede do fundo em cima, porta embaixo
# no centro. Moveis: [arquivo, base, altura, largura_colisao, arquivo_arruinado]
func definicoes_interiores() -> Dictionary:
	return {
		"loja": {"nome": "Loja Geral do Bram", "npc": ["Bram", "npc-dono-loja-geral-1.png", Vector2(790, 620)],
			"moveis": [
				["prateleira.png", Vector2(480, 470), 230.0, 170.0, "estante-teia.png"],
				["estante.png", Vector2(1440, 470), 240.0, 150.0, "estante-teia.png"],
				["mesa-vertical.png", Vector2(960, 700), 260.0, 150.0, "mesa-quebrada.png"],
				["caixa.png", Vector2(420, 760), 110.0, 100.0, ""],
				["caixa.png", Vector2(540, 800), 110.0, 100.0, ""],
				["barril.png", Vector2(1480, 780), 130.0, 90.0, ""],
				["bau.png", Vector2(1330, 830), 95.0, 110.0, ""],
				["planta.png", Vector2(385, 540), 130.0, 70.0, ""],
			]},
		"taverna": {"nome": "Taverna da Tilda", "npc": ["Tilda", "npc-taverneiro-1.png", Vector2(1075, 610)],
			"moveis": [
				["lareira.png", Vector2(520, 480), 260.0, 330.0, "lareira-apagada.png"],
				["prateleira.png", Vector2(1450, 470), 230.0, 170.0, "estante-teia.png"],
				["mesa.png", Vector2(620, 720), 170.0, 250.0, "mesa-quebrada.png"],
				["mesa.png", Vector2(1250, 740), 170.0, 250.0, "mesa-quebrada.png"],
				["banquinho.png", Vector2(460, 760), 70.0, 60.0, "cadeira-quebrada.png"],
				["banquinho.png", Vector2(1420, 790), 70.0, 60.0, "cadeira-quebrada.png"],
				["barril.png", Vector2(1520, 620), 130.0, 90.0, ""],
				["relogio.png", Vector2(960, 400), 130.0, 60.0, ""],
			]},
		"ferreiro": {"nome": "Forja do Gorin", "npc": ["Gorin", "npc-ferreiro-1.png", Vector2(1080, 600)],
			"moveis": [
				["lareira.png", Vector2(560, 480), 280.0, 350.0, "lareira-apagada.png"],
				["mesa.png", Vector2(1180, 560), 170.0, 260.0, "mesa-quebrada.png"],
				["barril.png", Vector2(420, 720), 140.0, 95.0, ""],
				["barril.png", Vector2(540, 760), 140.0, 95.0, ""],
				["caixa.png", Vector2(1460, 740), 115.0, 105.0, ""],
				["bau.png", Vector2(1460, 860), 95.0, 110.0, ""],
				["estante.png", Vector2(1500, 470), 240.0, 150.0, "estante-teia.png"],
			]},
		"pocoes": {"nome": "Loja de Poções da Lysa", "npc": ["Lysa", "npc-alquimista-1.png", Vector2(800, 630)],
			"moveis": [
				["estante.png", Vector2(470, 470), 250.0, 155.0, "estante-teia.png"],
				["prateleira.png", Vector2(1450, 470), 240.0, 175.0, "estante-teia.png"],
				["mesa.png", Vector2(960, 730), 170.0, 260.0, "mesa-quebrada.png"],
				["planta.png", Vector2(380, 700), 150.0, 80.0, ""],
				["planta.png", Vector2(1520, 700), 150.0, 80.0, ""],
				["pote.png", Vector2(560, 820), 95.0, 75.0, ""],
				["pote.png", Vector2(1360, 820), 95.0, 75.0, ""],
				["cadeira-balanco.png", Vector2(1240, 850), 150.0, 110.0, "cadeira-quebrada.png"],
			]},
		"guilda": {"nome": "Banco e Guilda do Corvin", "npc": ["Corvin", "npc-banqueiro-mestre-guilda-1.png", Vector2(790, 620)],
			"moveis": [
				["escrivaninha.png", Vector2(960, 700), 190.0, 290.0, "mesa-quebrada.png"],
				["estante-pergaminhos.png", Vector2(470, 470), 250.0, 155.0, "estante-teia.png"],
				["guarda-roupa.png", Vector2(1460, 480), 260.0, 140.0, "guarda-roupa-quebrado.png"],
				["bau.png", Vector2(560, 760), 100.0, 115.0, ""],
				["bau-aberto.png", Vector2(700, 800), 110.0, 115.0, ""],
				["mapa-quadro.png", Vector2(960, 400), 140.0, 130.0, ""],
				["planta.png", Vector2(1520, 760), 140.0, 75.0, ""],
			]},
		"oficina": {"nome": "Oficina do Mestre Eldan", "npc": [],
			"moveis": [
				["escrivaninha.png", Vector2(700, 560), 200.0, 300.0, "mesa-quebrada.png"],
				["estante-pergaminhos.png", Vector2(1250, 470), 260.0, 160.0, "estante-teia.png"],
				["estante.png", Vector2(1460, 470), 260.0, 160.0, "estante-teia.png"],
				["mapa-quadro.png", Vector2(700, 400), 150.0, 140.0, ""],
				["cama-solteiro.png", Vector2(430, 760), 260.0, 150.0, "cama-quebrada.png"],
				["bau-aberto.png", Vector2(1150, 780), 115.0, 120.0, ""],
				["mesinha-livro.png", Vector2(1400, 800), 130.0, 130.0, "cadeira-quebrada.png"],
				["planta.png", Vector2(1520, 640), 140.0, 75.0, ""],
			],
			"interagivel": {"pos": Vector2(700, 620), "titulo": "Escrivaninha do Mestre Eldan", "falas": [
				"Mapas espalhados, tinta ainda fresca... e um desenho da praça com ruas que não existem na vila.",
				"Num canto, a letra apressada do Mestre: \"O Véu não se partiu sozinho. Alguém costurou a fenda pelo lado das Cinzas.\"",
				"Ao lado, o molde de bronze da bússola de vidro rachada. Ele sabia que você viria buscar, Lior."]}},
		"casa": {"nome": "Casa da vila", "npc": [],
			"moveis": [
				["lareira.png", Vector2(520, 480), 260.0, 330.0, "lareira-apagada.png"],
				["cama-casal.png", Vector2(1400, 560), 280.0, 210.0, "cama-quebrada.png"],
				["mesa.png", Vector2(820, 740), 170.0, 260.0, "mesa-quebrada.png"],
				["guarda-roupa.png", Vector2(1080, 480), 260.0, 140.0, "guarda-roupa-quebrado.png"],
				["comoda.png", Vector2(1240, 490), 180.0, 130.0, ""],
				["cadeira-balanco.png", Vector2(420, 800), 150.0, 110.0, "cadeira-quebrada.png"],
				["planta.png", Vector2(1520, 820), 140.0, 75.0, ""],
			],
			"interagivel": {"pos": Vector2(520, 560), "titulo": "Lareira", "falas": [
				"O fogo estala baixinho. Alguém saiu às pressas e deixou a panela no gancho."]}},
	}

func construir_interior(id: String) -> void:
	for filho in interior_no.get_children():
		if filho != jogador:
			filho.queue_free()
	colisoes_int.clear()
	npcs_int.clear()
	moveis_int.clear()
	interagivel_int = {}
	var def: Dictionary = definicoes_interiores()[id]
	for m in def.moveis:
		var normal := adicionar_movel(m[0], m[1], m[2])
		var arruinado: Sprite2D = null
		if m[4] != "":
			arruinado = adicionar_movel(m[4], m[1], m[2])
			arruinado.visible = false
		moveis_int.append({"normal": normal, "arruinado": arruinado})
		colisoes_int.append(Rect2(m[1].x - m[3] * 0.45, m[1].y - 78, m[3] * 0.9, 82))
	if not def.npc.is_empty():
		var t := tex("res://assets/npcs/" + def.npc[1])
		var s := Sprite2D.new()
		s.texture = t
		var escala := 140.0 / t.get_height()
		s.scale = Vector2(escala, escala)
		s.offset = Vector2(0, -t.get_height() / 2.0)
		s.position = def.npc[2]
		interior_no.add_child(s)
		adicionar_sombra(interior_no, def.npc[2], 84.0)
		npcs_int.append({"nome": def.npc[0], "pos": def.npc[2], "sprite": s})
		colisoes_int.append(Rect2(def.npc[2].x - 42, def.npc[2].y - 48, 84, 52))
	if def.has("interagivel"):
		interagivel_int = def.interagivel

func adicionar_movel(arquivo: String, base: Vector2, altura: float) -> Sprite2D:
	adicionar_sombra(interior_no, base, altura * 0.72)
	var t := tex("res://assets/interiores/" + arquivo)
	var s := Sprite2D.new()
	s.texture = t
	var escala := altura / t.get_height()
	s.scale = Vector2(escala, escala)
	s.offset = Vector2(0, -t.get_height() / 2.0)
	s.position = base
	interior_no.add_child(s)
	return s

func desenhar_interior() -> void:
	var tom := Color(0.62, 0.58, 0.85) if plano_cinzas else Color.WHITE
	# fora da sala: madeira escura (preenche a tela, sem faixa preta)
	var fx := 0.0
	while fx < 1920:
		var fy := 0.0
		while fy < 1080:
			draw_texture_rect(tex_piso, Rect2(fx, fy, 350, 350), false, Color(0.32, 0.24, 0.18) * tom)
			fy += 350
		fx += 350
	# piso de madeira (gasto nas Cinzas)
	var piso: Texture2D = tex_piso_gasto if plano_cinzas else tex_piso
	var passo := 350.0
	var x := 260.0
	while x < 1660:
		var y := 380.0
		while y < 1000:
			draw_texture_rect_region(piso, Rect2(x, y, passo, minf(passo, 1000 - y)),
				Rect2(0, 0, piso.get_width(), piso.get_height() * minf(passo, 1000 - y) / passo), tom)
			y += passo
		x += passo
	# tapete no centro da sala
	draw_texture_rect(tex_tapete, Rect2(960 - 220, 720 - 220, 440, 440), false, tom * Color(1, 1, 1, 0.9))
	# parede do fundo com janela no meio
	var parede_w := 350.0
	for i in 4:
		var t: Texture2D = tex_parede_janela if i == 1 or i == 2 else tex_parede
		draw_texture_rect(t, Rect2(260 + i * parede_w, 180, parede_w, 210), false, tom)
	# paredes laterais e da frente (com vao da porta embaixo no centro)
	var cor_parede := Color(0.36, 0.24, 0.14) * tom
	draw_rect(Rect2(260, 180, 46, 820), cor_parede)
	draw_rect(Rect2(1614, 180, 46, 820), cor_parede)
	draw_rect(Rect2(260, 954, 620, 46), cor_parede)
	draw_rect(Rect2(1040, 954, 620, 46), cor_parede)
	draw_rect(Rect2(260, 180, 1400, 26), Color(0.25, 0.16, 0.09) * tom)
	# tapete de entrada / soleira da porta
	draw_rect(Rect2(880, 954, 160, 46), Color(0.45, 0.3, 0.18) * tom)
func entrar_interior(id: String) -> void:
	if transicao:
		return
	transicao = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.22)
	tw.tween_callback(func():
		construir_interior(id)
		interior_atual = id
		reparentar_jogador(interior_no)
		ajustar_camera_interior()
		jogador_pos = Vector2(960, 905)
		direcao = "costas"
		porta_cooldown = 0.8
		aplicar_plano(false)
		mudar_estado("jogo")
		mostrar_lugar(definicoes_interiores()[id].nome)
		camera.position = Vector2(960, 590)
		camera.reset_smoothing()
		atualizar_jogador_sprite(0.0))
	tw.tween_property(fade, "color:a", 0.0, 0.22)
	tw.tween_callback(func(): transicao = false)

func sair_interior() -> void:
	if transicao:
		return
	transicao = true
	var id_saida := interior_atual
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.22)
	tw.tween_callback(func():
		interior_atual = ""
		reparentar_jogador(mundo_no)
		ajustar_camera_vila()
		for porta in portas:
			if porta.id == id_saida:
				jogador_pos = porta.base + Vector2(0, 95)
		direcao = "frente"
		porta_cooldown = 0.8
		aplicar_plano(false)
		mudar_estado("jogo")
		camera.position = jogador_pos
		camera.reset_smoothing()
		atualizar_jogador_sprite(0.0))
	tw.tween_property(fade, "color:a", 0.0, 0.22)
	tw.tween_callback(func(): transicao = false)

# ---------------------------------------------------------------- teste de touch
# Injeta InputEventScreenTouch/Drag sinteticos e confere cada passo.
# Rodar: godot --path . -- --teste-touch   (sai com codigo 0 se passar)
func injetar_toque(pos: Vector2, indice: int, pressionado: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	# injeta em coordenadas de janela; o motor converte para o viewport,
	# igual a um toque fisico no celular
	ev.position = get_viewport().get_final_transform() * pos
	ev.pressed = pressionado
	Input.parse_input_event(ev)

func centro_botao(nome: String) -> Vector2:
	# centro de toque dos botoes dele (direcional: braco da cruz)
	var dpad: TextureRect = camada_touch.get_node("touch_dpad")
	var centro := dpad.get_global_rect().get_center()
	var braco := dpad.size.x * 0.34
	match nome:
		"touch_cima": return centro + Vector2(0, -braco)
		"touch_baixo": return centro + Vector2(0, braco)
		"touch_esquerda": return centro + Vector2(-braco, 0)
		"touch_direita": return centro + Vector2(braco, 0)
	var tr: TextureRect = camada_touch.get_node(nome)
	return tr.get_global_rect().get_center()

func teste_ok(condicao: bool, rotulo: String) -> void:
	print("TESTE_TOUCH ", "OK  " if condicao else "FALHA ", rotulo)
	if not condicao:
		teste_falhas.append(rotulo)

func processar_teste_touch(delta: float) -> void:
	teste_tempo += delta
	match teste_etapa:
		0:
			if teste_tempo > 0.6:
				teste_ok(estado == "titulo", "comeca na tela de titulo")
				injetar_toque(Vector2(960, 700), 0, true)
				injetar_toque(Vector2(960, 700), 0, false)
				teste_etapa = 1
				teste_tempo = 0.0
		1:
			if teste_tempo > 0.3:
				teste_ok(estado == "menu", "toque no titulo abre o menu")
				var centro: Vector2 = botoes_menu[0].get_global_rect().get_center()
				injetar_toque(centro, 0, true)
				injetar_toque(centro, 0, false)
				teste_etapa = 2
				teste_tempo = 0.0
		2:
			if teste_tempo > 0.3:
				teste_ok(estado == "jogo" and camada_touch.visible, "toque em Novo Jogo entra na vila com botoes touch")
				teste_pos_antes = jogador_pos
				injetar_toque(centro_botao("touch_direita"), 0, true)
				teste_etapa = 3
				teste_tempo = 0.0
		3:
			if teste_tempo > 0.25:
				# multitoque: com o D-pad segurado (dedo 0), toca a bussola (dedo 1)
				injetar_toque(centro_botao("touch_bussola"), 1, true)
				injetar_toque(centro_botao("touch_bussola"), 1, false)
				teste_etapa = 4
				teste_tempo = 0.0
		4:
			if teste_tempo > 0.45:
				teste_ok(plano_cinzas, "botao A touch troca para as Cinzas com D-pad segurado (multitoque)")
				teste_ok(jogador_pos.x > teste_pos_antes.x + 60.0, "D-pad touch move o Lior para a direita")
				injetar_toque(centro_botao("touch_direita"), 0, false)
				injetar_toque(centro_botao("touch_bussola"), 1, true)
				injetar_toque(centro_botao("touch_bussola"), 1, false)
				injetar_toque(centro_botao("touch_atacar"), 1, true)
				injetar_toque(centro_botao("touch_atacar"), 1, false)
				teste_etapa = 5
				teste_tempo = 0.0
		5:
			if teste_tempo > 0.1:
				teste_ok(not plano_cinzas, "botao A touch volta para a Luz")
				teste_ok(atacando > 0.0, "botao B touch ataca")
				# vai para perto da Nara e fala com o botao X touch
				jogador_pos = Vector2(1060, 1180)
				teste_etapa = 6
				teste_tempo = 0.0
		6:
			if teste_tempo > 0.5:
				injetar_toque(centro_botao("touch_falar"), 0, true)
				injetar_toque(centro_botao("touch_falar"), 0, false)
				teste_etapa = 7
				teste_tempo = 0.0
		7:
			if teste_tempo > 0.3:
				teste_ok(estado == "dialogo", "botao X touch abre dialogo com a Nara")
				injetar_toque(Vector2(960, 500), 0, true)
				injetar_toque(Vector2(960, 500), 0, false)
				teste_etapa = 8
				teste_tempo = 0.0
		8:
			if teste_tempo > 0.3:
				teste_ok(estado == "dialogo" and dialogo_indice == 1, "toque na tela avanca o dialogo")
				injetar_toque(Vector2(960, 500), 0, true)
				injetar_toque(Vector2(960, 500), 0, false)
				teste_etapa = 9
				teste_tempo = 0.0
		9:
			if teste_tempo > 0.3:
				teste_ok(estado == "jogo", "toque fecha o dialogo e volta ao jogo")
				# entra na loja pela porta andando para cima com o D-pad touch
				jogador_pos = Vector2(1080, 620)
				injetar_toque(centro_botao("touch_cima"), 0, true)
				teste_etapa = 10
				teste_tempo = 0.0
		10:
			if teste_tempo > 1.6:
				injetar_toque(centro_botao("touch_cima"), 0, false)
				teste_ok(interior_atual == "loja", "andar ate a porta entra no interior da loja")
				# sai pela porta andando para baixo
				injetar_toque(centro_botao("touch_baixo"), 0, true)
				teste_etapa = 11
				teste_tempo = 0.0
		11:
			if teste_tempo > 1.6:
				injetar_toque(centro_botao("touch_baixo"), 0, false)
				teste_ok(interior_atual == "", "andar ate a porta do interior volta para a vila")
				print("TESTE_TOUCH RESULTADO: ", "PASSOU" if teste_falhas.is_empty() else "FALHOU " + str(teste_falhas))
				get_tree().quit(0 if teste_falhas.is_empty() else 1)
