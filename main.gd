extends Node2D
# Echoes of Aethel: O Véu Partido — 0.7.0-beta
# Action RPG lateral: vila hub, fases por atos, combo, HP/MP, habilidades,
# poções, portal e a bússola trocando a fase entre Luz e Cinzas.

const VERSAO := "0.7.0-beta"
const LANE_MAX := 250.0

var fonte: Font
var tex_cache := {}
var estado := "titulo" # titulo menu intro comojogar ajustes vila fases jogo pausa resultado
var estado_antes_pausa := "vila"
var tempo := 0.0
var usar_touch := false
var teste_modo := ""
var teste_ok := 0
var teste_total := 0
var shot_nome := ""
var shot_frames := 0

# ajustes (mesmo arquivo das versoes anteriores)
var vol_musica := 0.8
var vol_sfx := 0.9
var tela_cheia := true
var teclas := {"atacar": KEY_Z, "habilidade": KEY_X, "fenda": KEY_C, "rolar": KEY_SHIFT, "pausa": KEY_ESCAPE}
var capturando_tecla := ""
var ajustes_i := 0
var menu_i := 0
var pausa_i := 0
var intro_i := 0
var fases_i := 0

# progresso
var nivel := 1
var xp := 0
var moedas := 60
var ataque_bonus := 0
var hp_max_bonus := 0
var pocoes_vida := 3
var pocoes_mana := 2
var fases_liberadas := 1
var estrelas := [0, 0, 0]
var tem_save := false

# jogador
var pos := Vector2(400, 130) # x no mundo, y = faixa do chao (0..250)
var facing := 1
var andando := false
var anim_t := 0.0
var hp := 120.0
var mp := 60.0
var combo := 0
var combo_t := 0.0
var combo_passo := 0
var ataque_t := -1.0
var ataque_cd := 0.0
var rolar_t := -1.0
var rolar_dir := 1
var invencivel_t := 0.0
var dano_flash_t := 0.0
var habilidade_t := -1.0
var giro_cd := 0.0
var corte_cd := 0.0
var fenda_cd := 0.0
var fenda_fx_t := -1.0
var plano_cinzas := false
var camera_x := 0.0
var tremer_t := 0.0

# mundo atual
var mundo_largura := 3800.0
var fase_id := -1
var fase_nome := ""
var fase_tempo := 0.0
var fase_moedas := 0
var ondas: Array = []
var onda_atual := 0
var inimigos: Array = []
var projeteis: Array = []
var particulas: Array = []
var numeros: Array = []
var baus: Array = []
var portal_x := 0.0
var portal_aberto := false
var objetivo := ""
var aviso := ""
var aviso_t := 0.0
var chefe: Dictionary = {}
var resultado := {}
var npcs: Array = []
var animais: Array = []
var dialogo: Dictionary = {}
var loja_aberta := ""
var loja_i := 0

# touch
var joy_ativo := false
var joy_id := -1
var joy_vec := Vector2.ZERO
var botoes_touch := {}

var musica_player: AudioStreamPlayer
var musica_atual := ""
var sfx_players: Array = []
var sfx_i := 0

const FASES := [
	{"nome": "1-1  Clareira dos Sinos", "ato": "Ato 1 - Floresta dos Sinos", "largura": 5200.0, "musica": "floresta"},
	{"nome": "1-2  Trilha das Cinzas", "ato": "Ato 1 - Floresta dos Sinos", "largura": 5600.0, "musica": "batalha"},
	{"nome": "1-3  Vigília de Pedra", "ato": "Ato 1 - Floresta dos Sinos", "largura": 3000.0, "musica": "chefe"},
]

const INIMIGOS := {
	"geleia": {"nome": "Geleia de Cinzas", "hp": 34.0, "vel": 95.0, "dano": 8.0, "altura": 118.0, "alcance": 120.0, "prep": 0.3, "rec": 0.45, "xp": 12, "moedas": 6, "tex": "inimigos/geleia", "frames": 4, "tipo": "salto", "knock": 1.0},
	"saqueador": {"nome": "Saqueador das Cinzas", "hp": 62.0, "vel": 150.0, "dano": 12.0, "altura": 238.0, "alcance": 138.0, "prep": 0.28, "rec": 0.5, "xp": 20, "moedas": 14, "tex": "inimigos/saqueador", "frames": 4, "tipo": "comum", "knock": 0.8},
	"arqueiro": {"nome": "Goblin Arqueiro", "hp": 46.0, "vel": 135.0, "dano": 10.0, "altura": 222.0, "alcance": 720.0, "prep": 0.65, "rec": 0.85, "xp": 22, "moedas": 16, "tex": "inimigos/arqueiro", "frames": 3, "tipo": "atirador", "knock": 0.9},
	"lobo": {"nome": "Lobo das Sombras", "hp": 52.0, "vel": 235.0, "dano": 13.0, "altura": 150.0, "alcance": 330.0, "prep": 0.35, "rec": 0.65, "xp": 24, "moedas": 10, "tex": "inimigos/lobo", "frames": 3, "tipo": "investida", "knock": 0.7},
	"aparicao": {"nome": "Aparição de Cinzas", "hp": 58.0, "vel": 165.0, "dano": 14.0, "altura": 232.0, "alcance": 300.0, "prep": 0.5, "rec": 0.7, "xp": 30, "moedas": 20, "tex": "inimigos/aparicao", "frames": 4, "tipo": "mergulho", "knock": 0.6},
	"pedra": {"nome": "Soldado de Pedra", "hp": 150.0, "vel": 78.0, "dano": 20.0, "altura": 315.0, "alcance": 175.0, "prep": 0.45, "rec": 0.75, "xp": 45, "moedas": 34, "tex": "inimigos/pedra", "frames": 4, "tipo": "brutamontes", "knock": 0.15},
	"gargula": {"nome": "Gárgula do Portal", "hp": 120.0, "vel": 140.0, "dano": 17.0, "altura": 282.0, "alcance": 260.0, "prep": 0.4, "rec": 0.65, "xp": 55, "moedas": 42, "tex": "inimigos/gargula", "frames": 4, "tipo": "elite", "knock": 0.35},
	"escaravelho": {"nome": "Escaravelho de Bronze", "hp": 70.0, "vel": 120.0, "dano": 11.0, "altura": 128.0, "alcance": 360.0, "prep": 0.25, "rec": 0.4, "xp": 26, "moedas": 24, "tex": "inimigos/escaravelho", "frames": 4, "tipo": "investida", "knock": 0.3},
	"fogo": {"nome": "Fogo-fátuo das Fendas", "hp": 44.0, "vel": 120.0, "dano": 13.0, "altura": 142.0, "alcance": 640.0, "prep": 0.55, "rec": 0.95, "xp": 32, "moedas": 22, "tex": "inimigos/fogo", "frames": 4, "tipo": "atirador", "knock": 0.5},
	"planta": {"nome": "Planta Carnívora de Cristal", "hp": 86.0, "vel": 0.0, "dano": 16.0, "altura": 242.0, "alcance": 168.0, "prep": 0.4, "rec": 0.85, "xp": 34, "moedas": 26, "tex": "inimigos/planta-carnivora", "frames": 1, "tipo": "fixo", "knock": 0.0},
}

func hp_max() -> float: return 120.0 + (nivel - 1) * 14.0 + hp_max_bonus
func mp_max() -> float: return 60.0 + (nivel - 1) * 6.0
func dano_base() -> float: return 16.0 + (nivel - 1) * 2.5 + ataque_bonus

func tex(caminho: String) -> Texture2D:
	if not tex_cache.has(caminho):
		tex_cache[caminho] = load(caminho)
	return tex_cache[caminho]

func _ready() -> void:
	fonte = load("res://assets/fonte/Fonte_de_Aventura.ttf")
	randomize()
	carregar_ajustes()
	carregar_progresso()
	musica_player = AudioStreamPlayer.new()
	add_child(musica_player)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--teste="): teste_modo = a.trim_prefix("--teste=")
		if a.begins_with("--shot="): shot_nome = a.trim_prefix("--shot=")
	if OS.has_feature("android") or OS.has_feature("ios"):
		usar_touch = true
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	elif tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	tocar_musica("menu-tema")
	if teste_modo != "":
		await get_tree().create_timer(0.3).timeout
		rodar_teste()
	if shot_nome != "":
		preparar_shot()

# ---------- ajustes e progresso ----------
func carregar_ajustes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://ajustes.cfg") == OK:
		vol_musica = cfg.get_value("ajustes", "vol_musica", 0.8)
		vol_sfx = cfg.get_value("ajustes", "vol_sfx", 0.9)
		tela_cheia = cfg.get_value("ajustes", "tela_cheia", true)
		for acao in teclas:
			teclas[acao] = cfg.get_value("teclas", acao, teclas[acao])

func salvar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ajustes", "vol_musica", vol_musica)
	cfg.set_value("ajustes", "vol_sfx", vol_sfx)
	cfg.set_value("ajustes", "tela_cheia", tela_cheia)
	for acao in teclas:
		cfg.set_value("teclas", acao, teclas[acao])
	cfg.save("user://ajustes.cfg")

func salvar_progresso() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("lateral", "nivel", nivel)
	cfg.set_value("lateral", "xp", xp)
	cfg.set_value("lateral", "moedas", moedas)
	cfg.set_value("lateral", "ataque_bonus", ataque_bonus)
	cfg.set_value("lateral", "hp_max_bonus", hp_max_bonus)
	cfg.set_value("lateral", "pocoes_vida", pocoes_vida)
	cfg.set_value("lateral", "pocoes_mana", pocoes_mana)
	cfg.set_value("lateral", "fases_liberadas", fases_liberadas)
	cfg.set_value("lateral", "estrelas", estrelas)
	cfg.save("user://save-lateral.cfg")
	tem_save = true

func carregar_progresso() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://save-lateral.cfg") == OK:
		tem_save = true
		nivel = cfg.get_value("lateral", "nivel", 1)
		xp = cfg.get_value("lateral", "xp", 0)
		moedas = cfg.get_value("lateral", "moedas", 60)
		ataque_bonus = cfg.get_value("lateral", "ataque_bonus", 0)
		hp_max_bonus = cfg.get_value("lateral", "hp_max_bonus", 0)
		pocoes_vida = cfg.get_value("lateral", "pocoes_vida", 3)
		pocoes_mana = cfg.get_value("lateral", "pocoes_mana", 2)
		fases_liberadas = cfg.get_value("lateral", "fases_liberadas", 1)
		estrelas = cfg.get_value("lateral", "estrelas", [0, 0, 0])
	hp = hp_max()
	mp = mp_max()

func novo_jogo() -> void:
	nivel = 1; xp = 0; moedas = 60; ataque_bonus = 0; hp_max_bonus = 0
	pocoes_vida = 3; pocoes_mana = 2; fases_liberadas = 1; estrelas = [0, 0, 0]
	hp = hp_max(); mp = mp_max()
	salvar_progresso()
	intro_i = 0
	estado = "intro"

# ---------- audio ----------
func tocar_musica(nome: String) -> void:
	if musica_atual == nome and musica_player.playing:
		return
	musica_atual = nome
	var stream: AudioStream = load("res://assets/audio/" + nome + ".ogg")
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	musica_player.stream = stream
	musica_player.volume_db = linear_to_db(maxf(vol_musica, 0.001)) - 5.0
	musica_player.play()

func sfx(nome: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = sfx_players[sfx_i]
	sfx_i = (sfx_i + 1) % sfx_players.size()
	p.stream = load("res://assets/audio/" + nome + ".wav")
	p.volume_db = linear_to_db(maxf(vol_sfx, 0.001)) - 4.0
	p.pitch_scale = pitch
	p.play()

# ---------- desenho basico ----------
func desenhar_texto(texto: String, centro: Vector2, tamanho: int, cor: Color, centrado := true) -> void:
	var larg := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var x := centro.x - larg / 2.0 if centrado else centro.x
	draw_string(fonte, Vector2(x + 2, centro.y + 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color(0, 0, 0, 0.55 * cor.a))
	draw_string(fonte, Vector2(x, centro.y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)

func desenhar_texto_quebrado(texto: String, rect: Rect2, tamanho: int, cor: Color) -> void:
	var palavras := texto.split(" ")
	var linha := ""
	var y := rect.position.y + tamanho
	for palavra in palavras:
		var teste := linha + (" " if linha != "" else "") + palavra
		if fonte.get_string_size(teste, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > rect.size.x and linha != "":
			desenhar_texto(linha, Vector2(rect.position.x + rect.size.x / 2.0, y), tamanho, cor)
			y += tamanho * 1.45
			linha = palavra
		else:
			linha = teste
	if linha != "":
		desenhar_texto(linha, Vector2(rect.position.x + rect.size.x / 2.0, y), tamanho, cor)

func desenhar_sprite(caminho: String, base: Vector2, altura: float, cor := Color.WHITE, espelhar := false) -> void:
	var t := tex(caminho)
	if t == null:
		return
	var larg := altura * float(t.get_width()) / float(t.get_height())
	var rect := Rect2(base.x - larg / 2.0, base.y - altura, larg, altura)
	if espelhar:
		draw_set_transform(Vector2(base.x * 2.0, 0), 0, Vector2(-1, 1))
		draw_texture_rect(t, rect, false, cor)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		draw_texture_rect(t, rect, false, cor)

func sombra(centro: Vector2, larg: float) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(centro + Vector2(cos(a) * larg * 0.5, sin(a) * larg * 0.13))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.32))

func desenhar_fundo_titulo(tela: Vector2) -> void:
	var t := tex("res://assets/ui/titulo.jpg")
	var escala := maxf(tela.x / t.get_width(), tela.y / t.get_height())
	var tam := Vector2(t.get_width(), t.get_height()) * escala
	draw_texture_rect(t, Rect2((tela - tam) / 2.0, tam), false)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.05, 0.04, 0.12, 0.22))

# Placa de madeira com texto centrado. SEM nenhum icone (ordem do Fabrício).
func desenhar_botao_menu(texto: String, rect: Rect2, selecionado: bool, habilitado := true) -> void:
	var r := rect
	if selecionado:
		r = Rect2(rect.position - Vector2(12, 4), rect.size + Vector2(24, 8))
		draw_rect(Rect2(r.position - Vector2(8, 8), r.size + Vector2(16, 16)), Color(1, 0.78, 0.35, 0.28))
	draw_rect(Rect2(r.position + Vector2(6, 9), r.size), Color(0, 0, 0, 0.5))
	var textura := "res://assets/ui/placa-menu-sel.png" if selecionado else "res://assets/ui/placa-menu.png"
	var mod := Color.WHITE if habilitado else Color(0.55, 0.52, 0.55, 0.85)
	draw_texture_rect(tex(textura), r, false, mod)
	var cor := Color(1, 0.93, 0.72) if habilitado else Color(0.62, 0.58, 0.56)
	desenhar_texto(texto.to_upper(), Vector2(r.position.x + r.size.x / 2.0, r.position.y + r.size.y / 2.0 + 16), 42, cor)

func desenhar_painel(rect: Rect2, alpha := 0.96) -> void:
	draw_rect(Rect2(rect.position + Vector2(10, 14), rect.size), Color(0, 0, 0, 0.45))
	draw_texture_rect(tex("res://assets/ui/painel-menu.png"), rect, false, Color(1, 1, 1, alpha))

func rect_menu_item(i: int, tela: Vector2, total: int) -> Rect2:
	var larg := 680.0
	var y0 := tela.y * 0.5 - total * 43.0
	return Rect2(tela.x / 2.0 - larg / 2.0, y0 + i * 86.0, larg, 74)

func menu_itens() -> Array:
	return ["Novo Jogo", "Continuar", "Como Jogar", "Ajustes", "Sair"]

func mostrar_aviso(texto: String) -> void:
	aviso = texto
	aviso_t = 2.6

# ---------- entrada ----------
func vetor_entrada() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.25:
		v = joy
	if joy_ativo:
		v = joy_vec
	return v.limit_length(1.0)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		usar_touch = true
		if event.pressed:
			toque_pressionado(event.position, event.index)
		else:
			if event.index == joy_id:
				joy_ativo = false; joy_id = -1; joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			var base_joy := Vector2(210, get_viewport_rect().size.y - 210)
			joy_vec = ((event.position - base_joy) / 95.0).limit_length(1.0)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not usar_touch:
			toque_pressionado(event.position, 99)
	elif event is InputEventKey and event.pressed and not event.echo:
		tecla_pressionada(event)
	elif event is InputEventJoypadButton and event.pressed:
		botao_gamepad(event.button_index)

func toque_pressionado(p: Vector2, indice: int) -> void:
	var tela := get_viewport_rect().size
	match estado:
		"titulo":
			estado = "menu"; sfx("clique")
		"intro":
			avancar_intro()
		"menu":
			var itens := menu_itens()
			for i in itens.size():
				if rect_menu_item(i, tela, itens.size()).grow(10).has_point(p):
					menu_i = i; escolher_menu(); return
		"comojogar":
			estado = estado_antes_pausa if estado_antes_pausa in ["pausa"] else "menu"
			if estado == "pausa": estado = "pausa"
		"ajustes":
			for i in 9:
				if rect_ajuste_item(i, tela).grow(8).has_point(p):
					ajustes_i = i; escolher_ajuste(0); return
		"fases":
			for i in 5:
				if rect_fase_card(i, tela).grow(8).has_point(p):
					fases_i = i; escolher_fase(); return
		"pausa":
			var itens := ["Continuar", "Controles", "Ajustes", "Salvar e sair"]
			for i in itens.size():
				if rect_menu_item(i, tela, itens.size()).grow(10).has_point(p):
					pausa_i = i; escolher_pausa(); return
		"resultado":
			var itens := ["Voltar à vila", "Fases"]
			for i in itens.size():
				if rect_menu_item(i, tela, itens.size()).grow(10).has_point(p):
					escolher_resultado(i); return
		"vila", "jogo":
			if dialogo.size() > 0:
				avancar_dialogo(); return
			if loja_aberta != "":
				for i in 5:
					if rect_loja_item(i, tela).grow(8).has_point(p):
						loja_i = i; escolher_loja(); return
				return
			# botoes de acao primeiro, joystick depois
			for nome in botoes_touch:
				if botoes_touch[nome].has_point(p):
					acao_botao(nome); return
			if p.x < tela.x * 0.42 and p.y > tela.y * 0.45:
				joy_ativo = true; joy_id = indice
				var base_joy := Vector2(210, tela.y - 210)
				joy_vec = ((p - base_joy) / 95.0).limit_length(1.0)

func acao_botao(nome: String) -> void:
	match nome:
		"atacar": atacar()
		"habilidade": usar_giro()
		"corte": usar_corte()
		"fenda": trocar_plano()
		"rolar": rolar()
		"pocao": usar_pocao_vida()
		"interagir": interagir()
		"pausa": abrir_pausa()

func tecla_pressionada(event: InputEventKey) -> void:
	var k := event.physical_keycode
	if capturando_tecla != "":
		teclas[capturando_tecla] = k
		capturando_tecla = ""
		salvar_ajustes()
		return
	match estado:
		"titulo":
			estado = "menu"
		"intro":
			avancar_intro()
		"menu":
			if k in [KEY_UP, KEY_W]: menu_i = (menu_i + 4) % 5
			elif k in [KEY_DOWN, KEY_S]: menu_i = (menu_i + 1) % 5
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_menu()
		"comojogar":
			estado = "pausa" if estado_antes_pausa == "pausa" else "menu"
		"ajustes":
			if k in [KEY_UP, KEY_W]: ajustes_i = (ajustes_i + 8) % 9
			elif k in [KEY_DOWN, KEY_S]: ajustes_i = (ajustes_i + 1) % 9
			elif k in [KEY_LEFT, KEY_A]: escolher_ajuste(-1)
			elif k in [KEY_RIGHT, KEY_D]: escolher_ajuste(1)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_ajuste(0)
			elif k == KEY_ESCAPE: voltar_ajustes()
		"fases":
			if k in [KEY_LEFT, KEY_A]: fases_i = maxi(0, fases_i - 1)
			elif k in [KEY_RIGHT, KEY_D]: fases_i = mini(4, fases_i + 1)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_fase()
			elif k == KEY_ESCAPE: entrar_vila()
		"pausa":
			if k in [KEY_UP, KEY_W]: pausa_i = (pausa_i + 3) % 4
			elif k in [KEY_DOWN, KEY_S]: pausa_i = (pausa_i + 1) % 4
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_pausa()
			elif k == teclas.pausa or k == KEY_ESCAPE: fechar_pausa()
		"resultado":
			if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_resultado(0)
			elif k == KEY_ESCAPE: escolher_resultado(0)
		"vila", "jogo":
			if dialogo.size() > 0:
				if k in [KEY_ENTER, KEY_SPACE, KEY_E]: avancar_dialogo()
				return
			if loja_aberta != "":
				if k in [KEY_UP, KEY_W]: loja_i = (loja_i + 4) % 5
				elif k in [KEY_DOWN, KEY_S]: loja_i = (loja_i + 1) % 5
				elif k in [KEY_ENTER, KEY_SPACE, KEY_E]: escolher_loja()
				elif k == KEY_ESCAPE: loja_aberta = ""
				return
			if k == teclas.pausa or k == KEY_ESCAPE: abrir_pausa()
			elif k == teclas.atacar or k == KEY_J: atacar()
			elif k == teclas.habilidade: usar_giro()
			elif k == KEY_V: usar_corte()
			elif k == teclas.fenda or k == KEY_K: trocar_plano()
			elif k == teclas.rolar or k == KEY_L: rolar()
			elif k == KEY_Q: usar_pocao_vida()
			elif k == KEY_E:
				if estado == "vila": interagir()
				else: usar_pocao_mana()

func botao_gamepad(b: int) -> void:
	if estado in ["vila", "jogo"]:
		match b:
			JOY_BUTTON_A: atacar()
			JOY_BUTTON_X: usar_giro()
			JOY_BUTTON_Y: trocar_plano()
			JOY_BUTTON_B: rolar()
			JOY_BUTTON_LEFT_SHOULDER: usar_pocao_vida()
			JOY_BUTTON_RIGHT_SHOULDER: usar_corte()
			JOY_BUTTON_START: abrir_pausa()
	elif b in [JOY_BUTTON_A, JOY_BUTTON_START]:
		tecla_pressionada(_tecla_fake(KEY_ENTER))

func _tecla_fake(k: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	return e

func avancar_intro() -> void:
	intro_i += 1
	sfx("clique")
	if intro_i >= 3:
		entrar_vila()

func escolher_menu() -> void:
	sfx("clique")
	match menu_i:
		0: novo_jogo()
		1:
			if tem_save: entrar_vila()
			else: mostrar_aviso("Nenhum jogo salvo ainda")
		2:
			estado_antes_pausa = "menu"; estado = "comojogar"
		3:
			estado_antes_pausa = "menu"; ajustes_i = 0; estado = "ajustes"
		4: get_tree().quit()

func rect_ajuste_item(i: int, tela: Vector2) -> Rect2:
	return Rect2(tela.x / 2.0 - 400, tela.y * 0.2 + i * 72.0, 800, 62)

func escolher_ajuste(d: int) -> void:
	sfx("clique")
	match ajustes_i:
		0:
			vol_musica = clampf(vol_musica + (0.1 if d == 0 else d * 0.1), 0.0, 1.0)
			if vol_musica > 1.0: vol_musica = 0.0
			musica_player.volume_db = linear_to_db(maxf(vol_musica, 0.001)) - 5.0
		1:
			vol_sfx = clampf(vol_sfx + (0.1 if d == 0 else d * 0.1), 0.0, 1.0)
		2:
			tela_cheia = not tela_cheia
			if not OS.has_feature("android"):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
		3: capturando_tecla = "atacar"
		4: capturando_tecla = "habilidade"
		5: capturando_tecla = "fenda"
		6: capturando_tecla = "rolar"
		7: capturando_tecla = "pausa"
		8: voltar_ajustes()
	salvar_ajustes()

func voltar_ajustes() -> void:
	estado = "pausa" if estado_antes_pausa == "pausa" else "menu"

func abrir_pausa() -> void:
	if estado in ["vila", "jogo"]:
		estado_antes_pausa = estado
		pausa_i = 0
		estado = "pausa"
		sfx("clique")

func fechar_pausa() -> void:
	estado = estado_antes_pausa

func escolher_pausa() -> void:
	sfx("clique")
	match pausa_i:
		0: fechar_pausa()
		1: estado = "comojogar" # estado_antes_pausa continua "pausa" via marcador abaixo
		2: ajustes_i = 0; estado = "ajustes"
		3:
			salvar_progresso()
			aviso_t = 0.0
			estado = "menu"
			tocar_musica("menu-tema")
	if pausa_i in [1, 2]:
		estado_antes_pausa = "pausa"

# ---------- vila hub ----------
func entrar_vila() -> void:
	estado = "vila"
	fase_id = -1
	mundo_largura = 3800.0
	pos = Vector2(500, 140)
	plano_cinzas = false
	inimigos.clear(); projeteis.clear(); baus.clear(); chefe = {}
	dialogo = {}; loja_aberta = ""
	hp = hp_max(); mp = mp_max()
	objetivo = "Fale com os moradores ou siga até o portal de fases, à direita"
	npcs = [
		{"nome": "Bram", "tex": "npcs/npc-dono-loja-geral", "frames": 7, "x": 980.0, "lane": 120.0, "loja": "geral", "falas": ["Bram: Poções, corda e mapas novos. A floresta anda sussurrando, Lior.", "Se for entrar no Santuário, leve poção de vida. E volte inteiro."]},
		{"nome": "Tilda", "tex": "npcs/npc-taverneiro", "frames": 7, "x": 1500.0, "lane": 150.0, "loja": "", "falas": ["Tilda: Eldan passou por aqui na noite em que sumiu. Cheirava a cinza fria.", "Come alguma coisa antes de sair, menino. Herói com fome cai mais rápido."]},
		{"nome": "Gorin", "tex": "npcs/npc-ferreiro", "frames": 8, "x": 2050.0, "lane": 115.0, "loja": "ferreiro", "falas": ["Gorin: Sua lâmina está boa, mas posso deixar melhor. E essa armadura também.", "Pedra viva não gosta de giro de lâmina. Fica a dica."]},
		{"nome": "Lysa", "tex": "npcs/npc-alquimista", "frames": 6, "x": 2580.0, "lane": 145.0, "loja": "pocoes", "falas": ["Lysa: A bússola rachada bebe mana para abrir fendas. Leve poção azul.", "Nas Cinzas, o que é sólido aqui pode estar livre lá. Lembre disso."]},
		{"nome": "Corvin", "tex": "npcs/npc-banqueiro-mestre-guilda", "frames": 6, "x": 3050.0, "lane": 120.0, "loja": "", "falas": ["Corvin: A guilda paga bem por cada fase limpa. Estrelas valem reputação.", "Três fases na floresta. Depois, a montanha. Um passo de cada vez."]},
		{"nome": "Pip", "tex": "npcs/npc-feirantes", "frames": 9, "x": 700.0, "lane": 175.0, "loja": "", "falas": ["Pip: Eu vi uma geleia do tamanho de um barril! Ou era um barril. Tanto faz!"]},
		{"nome": "Nara", "tex": "npcs/npc-feirantes", "frames": 9, "x": 3320.0, "lane": 165.0, "loja": "", "falas": ["Nara: O portal ali leva às fases. A bússola troca o plano no meio da luta, viu?"]},
	]
	animais = [
		{"tipo": "gato", "x": 1250.0, "lane": 200.0, "alvo": 1250.0, "t": 0.0, "dir": 1},
		{"tipo": "cao", "x": 2300.0, "lane": 210.0, "alvo": 2300.0, "t": 0.0, "dir": 1},
		{"tipo": "galinha", "x": 1750.0, "lane": 220.0, "alvo": 1750.0, "t": 0.0, "dir": -1},
	]
	tocar_musica("vila")
	salvar_progresso()

func npc_perto() -> Dictionary:
	for n in npcs:
		if absf(n.x - pos.x) < 190.0 and absf(n.lane - pos.y) < 90.0:
			return n
	return {}

func interagir() -> void:
	if estado != "vila":
		return
	if pos.x > 3450.0:
		estado = "fases"
		fases_i = mini(fases_liberadas - 1, 2)
		sfx("portal" if false else "porta")
		return
	var n := npc_perto()
	if n.size() > 0:
		dialogo = {"nome": n.nome, "falas": n.falas, "i": 0, "loja": n.loja}
		sfx("clique")

func avancar_dialogo() -> void:
	dialogo.i += 1
	sfx("clique")
	if dialogo.i >= dialogo.falas.size():
		var loja: String = dialogo.loja
		dialogo = {}
		if loja != "":
			loja_aberta = loja
			loja_i = 0

func itens_loja() -> Array:
	if loja_aberta == "ferreiro":
		return [
			{"nome": "Afiar lâmina (+2 ataque)", "preco": 120, "id": "ataque"},
			{"nome": "Reforçar armadura (+20 HP máx)", "preco": 120, "id": "armadura"},
			{"nome": "Poção de vida", "preco": 30, "id": "vida"},
			{"nome": "Poção de mana", "preco": 25, "id": "mana"},
			{"nome": "Sair", "preco": 0, "id": "sair"},
		]
	return [
		{"nome": "Poção de vida", "preco": 30, "id": "vida"},
		{"nome": "Poção de mana", "preco": 25, "id": "mana"},
		{"nome": "Poção de vida x3", "preco": 80, "id": "vida3"},
		{"nome": "Poção de mana x3", "preco": 65, "id": "mana3"},
		{"nome": "Sair", "preco": 0, "id": "sair"},
	]

func rect_loja_item(i: int, tela: Vector2) -> Rect2:
	return Rect2(tela.x / 2.0 - 420, tela.y * 0.3 + i * 84.0, 840, 72)

func escolher_loja() -> void:
	var item: Dictionary = itens_loja()[loja_i]
	if item.id == "sair":
		loja_aberta = ""
		sfx("clique")
		return
	if moedas < item.preco:
		mostrar_aviso("Moedas insuficientes")
		sfx("fenda-negada")
		return
	moedas -= item.preco
	match item.id:
		"vida": pocoes_vida += 1
		"mana": pocoes_mana += 1
		"vida3": pocoes_vida += 3
		"mana3": pocoes_mana += 3
		"ataque": ataque_bonus += 2
		"armadura": hp_max_bonus += 20; hp += 20
	sfx("chave")
	mostrar_aviso("Comprou: " + item.nome)
	salvar_progresso()

# ---------- selecao de fases ----------
func rect_fase_card(i: int, tela: Vector2) -> Rect2:
	var larg := 400.0
	var x0 := tela.x / 2.0 - (5 * larg + 4 * 28.0) / 2.0
	return Rect2(x0 + i * (larg + 28.0), tela.y * 0.34, larg, 360)

func escolher_fase() -> void:
	sfx("clique")
	if fases_i >= 3:
		mostrar_aviso("Ato em breve. Termine a Floresta dos Sinos primeiro.")
		return
	if fases_i >= fases_liberadas:
		mostrar_aviso("Fase travada. Vença a anterior para abrir.")
		sfx("fenda-negada")
		return
	iniciar_fase(fases_i)

func iniciar_fase(id: int) -> void:
	fase_id = id
	fase_nome = FASES[id].nome
	mundo_largura = FASES[id].largura
	estado = "jogo"
	pos = Vector2(320, 140)
	facing = 1
	plano_cinzas = false
	hp = hp_max(); mp = mp_max()
	combo = 0; combo_t = 0.0
	fase_tempo = 0.0; fase_moedas = 0
	inimigos.clear(); projeteis.clear(); particulas.clear(); numeros.clear(); chefe = {}
	portal_x = mundo_largura - 420.0
	portal_aberto = false
	onda_atual = 0
	baus = []
	match id:
		0:
			objetivo = "Derrote as ondas e alcance o portal"
			ondas = [
				{"x": 900.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["saqueador", "luz"]]},
				{"x": 2100.0, "lista": [["saqueador", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3300.0, "lista": [["lobo", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["planta", "luz"]]},
				{"x": 4400.0, "lista": [["gargula", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"]]},
			]
			baus = [{"x": 2700.0, "lane": 90.0, "plano": "cinzas", "aberto": false, "premio": "pocoes"},
				{"x": 3900.0, "lane": 210.0, "plano": "luz", "aberto": false, "premio": "moedas"}]
		1:
			objetivo = "As Cinzas vazam para a trilha. Use a bússola (botão A / tecla C)"
			ondas = [
				{"x": 900.0, "lista": [["lobo", "luz"], ["lobo", "cinzas"], ["arqueiro", "luz"]]},
				{"x": 2200.0, "lista": [["escaravelho", "luz"], ["saqueador", "cinzas"], ["aparicao", "cinzas"], ["planta", "cinzas"]]},
				{"x": 3500.0, "lista": [["pedra", "luz"], ["fogo", "cinzas"], ["arqueiro", "cinzas"]]},
				{"x": 4700.0, "lista": [["gargula", "cinzas"], ["lobo", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"]]},
			]
			baus = [{"x": 2900.0, "lane": 200.0, "plano": "luz", "aberto": false, "premio": "pocoes"},
				{"x": 4200.0, "lane": 80.0, "plano": "cinzas", "aberto": false, "premio": "moedas"}]
		2:
			objetivo = "Derrote a Vigília de Pedra"
			ondas = []
			criar_chefe()
	tocar_musica(FASES[id].musica)
	mostrar_aviso(fase_nome)

func criar_chefe() -> void:
	chefe = {"nome": "Vigília de Pedra, Guardião da Terra", "x": 2100.0, "lane": 140.0,
		"hp": 620.0, "hp_max": 620.0, "estado": "perseguir", "t": 0.0, "cd": 2.0,
		"padrao": 0, "fase2": false, "dir": -1, "flash": 0.0, "morto": false, "vx": 0.0}

# ---------- combate ----------
func atacar() -> void:
	if estado == "vila":
		interagir()
		return
	if estado != "jogo" or ataque_cd > 0.0 or rolar_t >= 0.0:
		return
	combo_passo = combo_passo % 3 + 1
	ataque_t = 0.0
	ataque_cd = 0.34 if combo_passo < 3 else 0.46
	pos.x = clampf(pos.x + facing * 26.0, 120.0, mundo_largura - 120.0)
	sfx("espada", 0.95 + combo_passo * 0.09)
	var dano: float = dano_base() * [0.0, 1.0, 1.15, 1.6][combo_passo]
	var acertou := false
	for e in inimigos:
		if e.morto or e.plano != ("cinzas" if plano_cinzas else "luz"):
			continue
		var dx: float = e.x - pos.x
		if signf(dx) == facing and absf(dx) < 215.0 and absf(e.lane - pos.y) < 78.0:
			ferir_inimigo(e, dano, facing * (150.0 if combo_passo == 3 else 70.0))
			acertou = true
	if chefe.size() > 0 and not chefe.morto:
		var dx2: float = chefe.x - pos.x
		if signf(dx2) == facing and absf(dx2) < 280.0 and absf(chefe.lane - pos.y) < 95.0:
			ferir_chefe(dano)
			acertou = true
	if acertou:
		combo += 1
		combo_t = 2.6
		mp = minf(mp_max(), mp + 2.0)

func ferir_inimigo(e: Dictionary, dano: float, empurrao: float) -> void:
	e.hp -= dano
	e.flash = 0.16
	e.estado = "dano"
	e.t = 0.0
	e.x += empurrao * INIMIGOS[e.tipo].knock
	numeros.append({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura, "texto": str(int(dano)), "t": 0.0, "cor": Color(1, 0.92, 0.55)})
	sfx("dano", randf_range(0.95, 1.1))
	for i in 6:
		particulas.append({"x": e.x, "lane": e.lane, "h": INIMIGOS[e.tipo].altura * 0.6, "vx": randf_range(-130, 130), "vy": randf_range(-190, -40), "t": 0.0, "vida": 0.45, "cor": Color(1, 0.85, 0.4), "tam": randf_range(3, 7)})
	if e.hp <= 0.0 and not e.morto:
		e.morto = true
		e.estado = "morto"
		e.t = 0.0
		ganhar_xp(INIMIGOS[e.tipo].xp)
		var m: int = INIMIGOS[e.tipo].moedas
		moedas += m
		fase_moedas += m
		numeros.append({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura + 46, "texto": "+" + str(m) + " moedas", "t": 0.0, "cor": Color(1, 0.8, 0.3)})
		sfx("explosao-pedra", 1.2)

func ferir_chefe(dano: float) -> void:
	chefe.hp -= dano
	chefe.flash = 0.14
	numeros.append({"x": chefe.x, "lane": chefe.lane, "altura": 430.0, "texto": str(int(dano)), "t": 0.0, "cor": Color(1, 0.92, 0.55)})
	sfx("dano", 0.8)
	if chefe.hp <= chefe.hp_max * 0.5 and not chefe.fase2:
		chefe.fase2 = true
		plano_cinzas = true
		fenda_fx_t = 0.0
		chefe.estado = "recuperar"
		chefe.t = 0.0
		chefe.cd = 1.2
		mostrar_aviso("A Vigília arrasta a luta para o Vale das Cinzas!")
		sfx("fenda")
		tremer_t = 0.5
	if chefe.hp <= 0.0 and not chefe.morto:
		chefe.morto = true
		chefe.estado = "morto"
		chefe.t = 0.0
		ganhar_xp(160)
		moedas += 180
		fase_moedas += 180
		portal_aberto = true
		objetivo = "Entre no portal"
		sfx("vitoria")
		tremer_t = 0.7

func ganhar_xp(qtd: int) -> void:
	xp += qtd
	numeros.append({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "EXP +" + str(qtd), "t": 0.0, "cor": Color(0.65, 0.9, 1)})
	while xp >= nivel * 120:
		xp -= nivel * 120
		nivel += 1
		hp = hp_max(); mp = mp_max()
		mostrar_aviso("Nível " + str(nivel) + "! HP e MP restaurados")
		sfx("vitoria", 1.15)

func usar_giro() -> void:
	if estado != "jogo" or giro_cd > 0.0:
		return
	if mp < 20.0:
		mostrar_aviso("MP insuficiente para o Giro de Lâmina")
		sfx("fenda-negada")
		return
	mp -= 20.0
	giro_cd = 5.0
	habilidade_t = 0.0
	sfx("espada", 0.75)
	tremer_t = maxf(tremer_t, 0.18)
	for e in inimigos:
		if e.morto or e.plano != ("cinzas" if plano_cinzas else "luz"):
			continue
		if absf(e.x - pos.x) < 300.0 and absf(e.lane - pos.y) < 105.0:
			ferir_inimigo(e, dano_base() * 1.9, signf(e.x - pos.x) * 260.0)
			combo += 1
	if chefe.size() > 0 and not chefe.morto and absf(chefe.x - pos.x) < 360.0 and absf(chefe.lane - pos.y) < 120.0:
		ferir_chefe(dano_base() * 1.9)
		combo += 1
	combo_t = 2.6
	for i in 26:
		var a := TAU * i / 26.0
		particulas.append({"x": pos.x + cos(a) * 150.0, "lane": pos.y + sin(a) * 42.0, "h": 130.0, "vx": cos(a) * 260.0, "vy": randf_range(-60, 20), "t": 0.0, "vida": 0.4, "cor": Color(0.75, 0.95, 1), "tam": 6.0})

func usar_corte() -> void:
	if estado != "jogo" or corte_cd > 0.0:
		return
	if mp < 28.0:
		mostrar_aviso("MP insuficiente para a Fenda Cortante")
		sfx("fenda-negada")
		return
	mp -= 28.0
	corte_cd = 7.0
	habilidade_t = 0.0
	sfx("fenda", 1.25)
	projeteis.append({"x": pos.x + facing * 90.0, "lane": pos.y, "h": 140.0, "vx": facing * 980.0, "dano": dano_base() * 2.4, "do_jogador": true, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "corte", "t": 0.0})

func trocar_plano() -> void:
	if estado != "jogo" or fenda_cd > 0.0:
		return
	plano_cinzas = not plano_cinzas
	fenda_cd = 1.1
	fenda_fx_t = 0.0
	sfx("fenda")
	mostrar_aviso("Vale das Cinzas" if plano_cinzas else "Reino da Luz")
	for i in 18:
		particulas.append({"x": pos.x + randf_range(-90, 90), "lane": pos.y + randf_range(-30, 30), "h": randf_range(20, 240), "vx": randf_range(-50, 50), "vy": randf_range(-160, -50), "t": 0.0, "vida": 0.55, "cor": Color(0.72, 0.5, 1) if plano_cinzas else Color(1, 0.85, 0.45), "tam": randf_range(3, 7)})

func rolar() -> void:
	if estado not in ["vila", "jogo"] or rolar_t >= 0.0:
		return
	var v := vetor_entrada()
	rolar_dir = int(signf(v.x)) if absf(v.x) > 0.2 else facing
	facing = rolar_dir
	rolar_t = 0.0
	invencivel_t = maxf(invencivel_t, 0.42)
	sfx("passo", 1.3)

func usar_pocao_vida() -> void:
	if estado not in ["vila", "jogo"]:
		return
	if pocoes_vida <= 0:
		mostrar_aviso("Sem poções de vida. Compre com Bram ou Lysa.")
		sfx("fenda-negada")
		return
	if hp >= hp_max():
		mostrar_aviso("HP já está cheio")
		return
	pocoes_vida -= 1
	hp = minf(hp_max(), hp + 55.0)
	sfx("coracao")
	numeros.append({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "+55 HP", "t": 0.0, "cor": Color(0.55, 1, 0.6)})

func usar_pocao_mana() -> void:
	if pocoes_mana <= 0:
		mostrar_aviso("Sem poções de mana. Compre com Bram ou Lysa.")
		sfx("fenda-negada")
		return
	if mp >= mp_max():
		mostrar_aviso("MP já está cheio")
		return
	pocoes_mana -= 1
	mp = minf(mp_max(), mp + 40.0)
	sfx("coracao", 1.2)
	numeros.append({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "+40 MP", "t": 0.0, "cor": Color(0.6, 0.8, 1)})

func ferir_jogador(dano: float, de_x: float) -> void:
	if invencivel_t > 0.0 or rolar_t >= 0.0 or estado != "jogo":
		return
	hp -= dano
	invencivel_t = 0.85
	dano_flash_t = 0.25
	combo = 0
	combo_t = 0.0
	pos.x = clampf(pos.x + signf(pos.x - de_x) * 70.0, 120.0, mundo_largura - 120.0)
	tremer_t = maxf(tremer_t, 0.3)
	sfx("dano", 0.7)
	numeros.append({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "-" + str(int(dano)), "t": 0.0, "cor": Color(1, 0.45, 0.4)})
	if hp <= 0.0:
		hp = 0.0
		resultado = {"vitoria": false, "estrelas": 0, "tempo": fase_tempo, "moedas": fase_moedas, "fase": fase_id}
		estado = "resultado"
		sfx("gameover")

func criar_inimigo(tipo: String, plano: String, x: float, lane: float) -> void:
	var d: Dictionary = INIMIGOS[tipo]
	inimigos.append({"tipo": tipo, "plano": plano, "x": x, "lane": lane, "hp": d.hp, "hp_max": d.hp,
		"estado": "perseguir", "t": randf_range(0.0, 0.4), "cd": randf_range(0.4, 1.1), "dir": -1,
		"flash": 0.0, "morto": false, "vx": 0.0, "salto_h": 0.0, "lado": 1 if randf() < 0.5 else -1})

func disparar_onda(i: int) -> void:
	var onda: Dictionary = ondas[i]
	var n := 0
	for item in onda.lista:
		var lado := 1 if n % 2 == 0 else -1
		criar_inimigo(item[0], item[1], pos.x + lado * randf_range(760.0, 1050.0), clampf(pos.y + randf_range(-95.0, 95.0), 25.0, LANE_MAX - 25.0))
		n += 1
	mostrar_aviso("Onda " + str(i + 1) + " de " + str(ondas.size()))
	sfx("porta", 0.8)

func vivos_no_plano() -> int:
	var c := 0
	for e in inimigos:
		if not e.morto:
			c += 1
	return c

func concluir_fase() -> void:
	var est := 1
	if hp > hp_max() * 0.55: est += 1
	if fase_tempo < 240.0: est += 1
	estrelas[fase_id] = maxi(estrelas[fase_id], est)
	fases_liberadas = maxi(fases_liberadas, mini(3, fase_id + 2))
	resultado = {"vitoria": true, "estrelas": est, "tempo": fase_tempo, "moedas": fase_moedas, "fase": fase_id}
	estado = "resultado"
	sfx("vitoria")
	salvar_progresso()

func escolher_resultado(i: int) -> void:
	sfx("clique")
	if i == 1 and resultado.get("vitoria", false):
		estado = "fases"
	else:
		entrar_vila()

# ---------- atualizacao ----------
func _process(delta: float) -> void:
	tempo += delta
	if aviso_t > 0.0: aviso_t -= delta
	if tremer_t > 0.0: tremer_t -= delta
	if estado in ["vila", "jogo"]:
		atualizar_mundo(delta)
	elif estado == "fases":
		pass
	if shot_nome != "":
		shot_frames += 1
		if shot_frames == 14:
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://shots/" + shot_nome + ".png")
			print("SHOT ", shot_nome, " ", img.get_size())
			get_tree().quit()
	queue_redraw()

func atualizar_mundo(delta: float) -> void:
	ataque_cd = maxf(0.0, ataque_cd - delta)
	giro_cd = maxf(0.0, giro_cd - delta)
	corte_cd = maxf(0.0, corte_cd - delta)
	fenda_cd = maxf(0.0, fenda_cd - delta)
	invencivel_t = maxf(0.0, invencivel_t - delta)
	dano_flash_t = maxf(0.0, dano_flash_t - delta)
	if fenda_fx_t >= 0.0:
		fenda_fx_t += delta
		if fenda_fx_t > 0.42: fenda_fx_t = -1.0
	if ataque_t >= 0.0:
		ataque_t += delta
		if ataque_t > 0.3: ataque_t = -1.0
	if habilidade_t >= 0.0:
		habilidade_t += delta
		if habilidade_t > 0.42: habilidade_t = -1.0
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			combo = 0
			combo_passo = 0
	if estado == "jogo":
		fase_tempo += delta
		mp = minf(mp_max(), mp + delta * 1.6)
	# movimento
	var v := Vector2.ZERO
	if dialogo.size() == 0 and loja_aberta == "":
		v = vetor_entrada()
	andando = v.length() > 0.15 and rolar_t < 0.0
	if rolar_t >= 0.0:
		rolar_t += delta
		pos.x += rolar_dir * 720.0 * delta
		if rolar_t > 0.38: rolar_t = -1.0
	elif andando:
		pos.x += v.x * 430.0 * delta
		pos.y += v.y * 265.0 * delta
		if absf(v.x) > 0.15:
			facing = int(signf(v.x))
		anim_t += delta
	pos.x = clampf(pos.x, 130.0, mundo_largura - 130.0)
	pos.y = clampf(pos.y, 18.0, LANE_MAX)
	var tela := get_viewport_rect().size
	camera_x = clampf(pos.x - tela.x * 0.42, 0.0, maxf(0.0, mundo_largura - tela.x))
	# animais da vila
	for a in animais:
		a.t -= delta
		if a.t <= 0.0:
			a.t = randf_range(1.6, 4.0)
			a.alvo = clampf(a.x + randf_range(-520.0, 520.0), 350.0, 3500.0)
		var dx: float = a.alvo - a.x
		if absf(dx) > 12.0:
			a.dir = int(signf(dx))
			a.x += signf(dx) * (95.0 if a.tipo == "galinha" else 140.0) * delta
	if estado != "jogo":
		atualizar_efeitos(delta)
		return
	# ondas
	if onda_atual < ondas.size() and pos.x >= ondas[onda_atual].x:
		disparar_onda(onda_atual)
		onda_atual += 1
	if ondas.size() > 0 and onda_atual >= ondas.size() and vivos_no_plano() == 0 and not portal_aberto:
		portal_aberto = true
		objetivo = "Portal aberto! Siga até o fim da fase"
		mostrar_aviso("Portal aberto!")
		sfx("vitoria", 1.1)
	# baus: abrem ao passar perto no plano certo
	for b in baus:
		if not b.aberto and b.plano == ("cinzas" if plano_cinzas else "luz") and absf(b.x - pos.x) < 105.0 and absf(b.lane - pos.y) < 70.0:
			b.aberto = true
			sfx("bau")
			if b.premio == "pocoes":
				pocoes_vida += 1; pocoes_mana += 1
				mostrar_aviso("Baú: +1 poção de vida e +1 de mana")
			else:
				moedas += 90; fase_moedas += 90
				mostrar_aviso("Baú: +90 moedas")
	# portal
	if portal_aberto and absf(pos.x - portal_x) < 95.0:
		concluir_fase()
		return
	atualizar_inimigos(delta)
	if chefe.size() > 0:
		atualizar_chefe(delta)
	atualizar_projeteis(delta)
	atualizar_efeitos(delta)

func atualizar_efeitos(delta: float) -> void:
	for p in particulas:
		p.t += delta
		p.x += p.vx * delta
		p.h += p.vy * delta
		p.vy += 520.0 * delta
	particulas = particulas.filter(func(p): return p.t < p.vida)
	for n in numeros:
		n.t += delta
	numeros = numeros.filter(func(n): return n.t < 0.85)

func atualizar_inimigos(delta: float) -> void:
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	var atacando := 0
	for e in inimigos:
		if e.estado in ["preparar", "atacar"] and not e.morto and e.plano == plano_atual:
			atacando += 1
	for e in inimigos:
		e.flash = maxf(0.0, e.flash - delta)
		if e.morto:
			e.t += delta
			continue
		if e.plano != plano_atual:
			continue # so existe e age no plano dele
		var d: Dictionary = INIMIGOS[e.tipo]
		e.t += delta
		e.cd = maxf(0.0, e.cd - delta)
		var dx: float = pos.x - e.x
		var dl: float = pos.y - e.lane
		e.dir = int(signf(dx)) if dx != 0.0 else e.dir
		match e.estado:
			"dano":
				if e.t > 0.2:
					e.estado = "perseguir"; e.t = 0.0
			"preparar":
				if e.t >= d.prep:
					e.estado = "atacar"; e.t = 0.0
					executar_ataque_inimigo(e)
			"atacar":
				if d.tipo == "investida" or d.tipo == "salto" or d.tipo == "mergulho":
					e.x += e.vx * delta
					e.salto_h = sin(minf(e.t / 0.42, 1.0) * PI) * (95.0 if d.tipo == "salto" else 55.0)
					if absf(e.x - pos.x) < 85.0 and absf(e.lane - pos.y) < 62.0:
						ferir_jogador(d.dano, e.x)
						e.estado = "recuperar"; e.t = 0.0; e.salto_h = 0.0
				if e.t > 0.42:
					e.estado = "recuperar"; e.t = 0.0; e.salto_h = 0.0
			"recuperar":
				if e.t >= d.rec:
					e.estado = "perseguir"; e.t = 0.0; e.cd = randf_range(0.5, 1.2)
					if d.tipo == "comum":
						e.x -= e.dir * 55.0 # recua um passo apos atacar
			_: # perseguir / cercar
				var alvo_x := pos.x
				if d.tipo == "atirador":
					alvo_x = pos.x - e.dir * 620.0
				elif d.tipo != "fixo":
					alvo_x = pos.x + e.lado * 128.0
				var mx: float = alvo_x - e.x
				if d.tipo != "fixo" and absf(mx) > 14.0:
					e.x += signf(mx) * d.vel * delta
				if d.tipo != "fixo" and absf(dl) > 10.0:
					e.lane += signf(dl) * d.vel * 0.62 * delta
				e.lane = clampf(e.lane, 16.0, LANE_MAX)
				# separacao: nao empilha no mesmo ponto
				for o in inimigos:
					if o != e and not o.morto and o.plano == plano_atual:
						var sx: float = e.x - o.x
						var sl: float = e.lane - o.lane
						if absf(sx) < 92.0 and absf(sl) < 34.0:
							e.x += signf(sx if sx != 0.0 else 1.0) * 130.0 * delta
							e.lane += signf(sl if sl != 0.0 else 1.0) * 60.0 * delta
				var no_alcance: bool = absf(dx) < d.alcance and absf(dl) < (95.0 if d.tipo == "atirador" else 68.0)
				if no_alcance and e.cd <= 0.0 and atacando < 2:
					e.estado = "preparar"; e.t = 0.0
					atacando += 1
	inimigos = inimigos.filter(func(e): return not e.morto or e.t < 0.55)

func executar_ataque_inimigo(e: Dictionary) -> void:
	var d: Dictionary = INIMIGOS[e.tipo]
	match d.tipo:
		"atirador":
			sfx("flecha", 1.0)
			projeteis.append({"x": e.x + e.dir * 60.0, "lane": e.lane, "h": d.altura * 0.62, "vx": e.dir * (640.0 if e.tipo == "arqueiro" else 470.0), "dano": d.dano, "do_jogador": false, "plano": e.plano, "tipo": "flecha" if e.tipo == "arqueiro" else "fogo", "t": 0.0})
		"investida", "salto", "mergulho":
			e.vx = e.dir * (760.0 if e.tipo == "lobo" else 560.0)
			sfx("passo", 0.8)
		"elite":
			if absf(pos.x - e.x) < 300.0 and absf(pos.y - e.lane) < 85.0:
				ferir_jogador(d.dano, e.x)
			projeteis.append({"x": e.x + e.dir * 80.0, "lane": e.lane, "h": 26.0, "vx": e.dir * 520.0, "dano": d.dano * 0.8, "do_jogador": false, "plano": e.plano, "tipo": "onda", "t": 0.0})
			sfx("explosao-pedra", 0.9)
		_:
			if absf(pos.x - e.x) < d.alcance + 45.0 and absf(pos.y - e.lane) < 78.0:
				ferir_jogador(d.dano, e.x)
			sfx("espada", 0.65)

func atualizar_projeteis(delta: float) -> void:
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for p in projeteis:
		p.t += delta
		p.x += p.vx * delta
		if p.plano != plano_atual:
			continue
		if p.do_jogador:
			for e in inimigos:
				if not e.morto and e.plano == plano_atual and absf(e.x - p.x) < 80.0 and absf(e.lane - p.lane) < 80.0:
					ferir_inimigo(e, p.dano, signf(p.vx) * 190.0)
					combo += 1; combo_t = 2.6
					p.t = 99.0
					break
			if chefe.size() > 0 and not chefe.morto and absf(chefe.x - p.x) < 130.0 and absf(chefe.lane - p.lane) < 100.0:
				ferir_chefe(p.dano)
				combo += 1; combo_t = 2.6
				p.t = 99.0
		else:
			if absf(pos.x - p.x) < 62.0 and absf(pos.y - p.lane) < 66.0:
				ferir_jogador(p.dano, p.x)
				p.t = 99.0
	projeteis = projeteis.filter(func(p): return p.t < 2.6 and p.x > camera_x - 300.0 and p.x < camera_x + 2800.0)

func atualizar_chefe(delta: float) -> void:
	if chefe.morto:
		chefe.t += delta
		return
	chefe.flash = maxf(0.0, chefe.flash - delta)
	chefe.t += delta
	chefe.cd = maxf(0.0, chefe.cd - delta)
	var dx: float = pos.x - chefe.x
	var dl: float = pos.y - chefe.lane
	chefe.dir = int(signf(dx)) if dx != 0.0 else chefe.dir
	var rapidez := 1.35 if chefe.fase2 else 1.0
	match chefe.estado:
		"preparar":
			if chefe.t >= 0.62 / rapidez:
				chefe.estado = "atacar"; chefe.t = 0.0
				match chefe.padrao:
					0: # avanco
						chefe.vx = chefe.dir * 690.0 * rapidez
						sfx("explosao-pedra", 0.7)
					1: # salto com onda
						chefe.vx = chefe.dir * 430.0
						sfx("passo", 0.6)
					2: # invocacao
						var tipo := "fogo" if chefe.fase2 else "geleia"
						var plano := "cinzas" if plano_cinzas else "luz"
						criar_inimigo(tipo, plano, chefe.x - 320.0, clampf(chefe.lane - 70.0, 25.0, LANE_MAX - 25.0))
						criar_inimigo(tipo, plano, chefe.x + 320.0, clampf(chefe.lane + 70.0, 25.0, LANE_MAX - 25.0))
						sfx("fenda", 0.8)
		"atacar":
			chefe.x += chefe.vx * delta
			chefe.lane += signf(dl) * 90.0 * delta
			if chefe.padrao == 1 and chefe.t > 0.5 and chefe.vx != 0.0:
				chefe.vx = 0.0
				tremer_t = 0.45
				sfx("explosao-pedra", 0.6)
				for lado in [-1, 1]:
					projeteis.append({"x": chefe.x + lado * 120.0, "lane": chefe.lane, "h": 24.0, "vx": lado * 560.0, "dano": 18.0, "do_jogador": false, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "onda", "t": 0.0})
			if absf(chefe.x - pos.x) < 150.0 and absf(chefe.lane - pos.y) < 85.0:
				ferir_jogador(24.0, chefe.x)
			if chefe.t > 0.72:
				chefe.estado = "recuperar"; chefe.t = 0.0; chefe.vx = 0.0
		"recuperar":
			if chefe.t >= 0.85 / rapidez:
				chefe.estado = "perseguir"; chefe.t = 0.0
				chefe.cd = randf_range(1.1, 1.8) / rapidez
		_:
			if absf(dx) > 240.0:
				chefe.x += signf(dx) * 118.0 * rapidez * delta
			if absf(dl) > 12.0:
				chefe.lane += signf(dl) * 82.0 * rapidez * delta
			if chefe.cd <= 0.0 and absf(dx) < 980.0:
				chefe.padrao = (chefe.padrao + 1) % 3
				chefe.estado = "preparar"; chefe.t = 0.0
	chefe.x = clampf(chefe.x, 300.0, mundo_largura - 300.0)
	chefe.lane = clampf(chefe.lane, 30.0, LANE_MAX - 10.0)

# ---------- desenho do mundo lateral ----------
func horizonte(tela: Vector2) -> float:
	return tela.y * 0.6

func tela_x(wx: float) -> float:
	return wx - camera_x

func tela_y(lane: float, tela: Vector2) -> float:
	return horizonte(tela) + lane / LANE_MAX * tela.y * 0.34

func pseudo(i: int) -> float:
	var x := sin(float(i) * 127.1) * 43758.5453
	return x - floorf(x)

func desenhar_cenario(tela: Vector2) -> void:
	var cinzas := plano_cinzas and estado == "jogo"
	# ceu em faixas
	var ceu := [Color(0.16, 0.1, 0.24), Color(0.3, 0.18, 0.36), Color(0.48, 0.3, 0.42)] if cinzas else [Color(0.35, 0.62, 0.88), Color(0.55, 0.78, 0.95), Color(0.82, 0.92, 0.98)]
	for i in 3:
		draw_rect(Rect2(0, tela.y * 0.2 * i, tela.x, tela.y * 0.21), ceu[i])
	# sol / lua rachada
	var astro := Vector2(tela.x * 0.82 - camera_x * 0.02, tela.y * 0.16)
	draw_circle(astro, 54, Color(0.85, 0.75, 1, 0.9) if cinzas else Color(1, 0.92, 0.6, 0.95))
	draw_circle(astro, 74, Color(0.7, 0.5, 1, 0.18) if cinzas else Color(1, 0.9, 0.5, 0.2))
	if cinzas:
		draw_line(astro + Vector2(-30, -48), astro + Vector2(6, 0), Color(0.16, 0.1, 0.24), 5.0)
		draw_line(astro + Vector2(6, 0), astro + Vector2(-14, 50), Color(0.16, 0.1, 0.24), 5.0)
	# montanhas distantes (parallax)
	var base_m := horizonte(tela) + 6
	for i in 9:
		var mx := fmod(i * 430.0 - camera_x * 0.18, tela.x + 520.0) - 260.0
		var mh := 240.0 + pseudo(i * 7 + (3 if cinzas else 0)) * 190.0
		var cor_m := Color(0.24, 0.18, 0.34) if cinzas else Color(0.36, 0.5, 0.62)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 300, base_m), Vector2(mx, base_m - mh), Vector2(mx + 300, base_m)]), cor_m)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 52, base_m - mh + 74), Vector2(mx, base_m - mh), Vector2(mx + 52, base_m - mh + 74), Vector2(mx + 18, base_m - mh + 58), Vector2(mx, base_m - mh + 78), Vector2(mx - 20, base_m - mh + 56)]), Color(0.92, 0.94, 1, 0.85) if not cinzas else Color(0.6, 0.55, 0.75, 0.8))
	# arvores do meio (parallax leve)
	var arvore := "res://assets/cenario/arvore-seca.png" if cinzas else "res://assets/cenario/arvore-redonda.png"
	var pinheiro := "res://assets/cenario/arvore-seca.png" if cinzas else "res://assets/cenario/pinheiro.png"
	for i in 16:
		var wx := i * 460.0 + pseudo(i * 13) * 190.0
		var sx := wx - camera_x * 0.55
		sx = fmod(sx, tela.x + 700.0)
		if sx < -350.0: sx += tela.x + 700.0
		var alt := 330.0 + pseudo(i * 29) * 150.0
		desenhar_sprite(pinheiro if i % 3 == 0 else arvore, Vector2(sx, horizonte(tela) + 66), alt, Color(0.72, 0.66, 0.85) if cinzas else Color(0.9, 0.97, 0.9))
	# predios da vila
	if estado == "vila" or (estado == "pausa" and estado_antes_pausa == "vila"):
		var predios := [
			[700.0, "cenario/banca-frutas.png", 250.0], [980.0, "cenario/loja-geral.png", 430.0],
			[1500.0, "cenario/taverna.png", 440.0], [2050.0, "cenario/ferreiro.png", 420.0],
			[2580.0, "cenario/loja-pocoes.png", 430.0], [3050.0, "cenario/guilda.png", 470.0],
			[3450.0, "cenario/casa-telha.png", 390.0],
		]
		for p in predios:
			var sx2 := tela_x(p[0])
			if sx2 > -520.0 and sx2 < tela.x + 520.0:
				sombra(Vector2(sx2, horizonte(tela) + 58), p[2] * 0.95)
				desenhar_sprite("res://assets/" + p[1], Vector2(sx2, horizonte(tela) + 62), p[2])
	# chao: faixa jogavel com textura
	var topo_chao := horizonte(tela) + 40.0
	var tex_chao := tex("res://assets/cenario/terra.png" if cinzas else "res://assets/cenario/grama.png")
	var tile := 256.0
	var inicio := -fmod(camera_x, tile)
	var x := inicio
	while x < tela.x:
		draw_texture_rect(tex_chao, Rect2(x, topo_chao, tile, tela.y - topo_chao), false, Color(0.62, 0.55, 0.72) if cinzas else Color(1.05, 1.08, 0.95))
		x += tile
	draw_rect(Rect2(0, topo_chao, tela.x, 12), Color(0.42, 0.34, 0.5) if cinzas else Color(0.55, 0.78, 0.38))
	draw_rect(Rect2(0, tela.y - 26, tela.x, 26), Color(0.2, 0.14, 0.3, 0.85) if cinzas else Color(0.24, 0.42, 0.2, 0.85))
	# caminho de terra no meio da faixa
	draw_rect(Rect2(0, tela_y(78, tela), tela.x, tela_y(196, tela) - tela_y(78, tela)), Color(0.45, 0.36, 0.42, 0.4) if cinzas else Color(0.78, 0.66, 0.45, 0.42))
	# props no chao
	var props := ["cenario/pedra-pequena.png", "cenario/arbusto-flores.png", "cenario/cogumelos.png", "cenario/toco.png", "cenario/grama-alta.png"]
	for i in 26:
		var wx2 := i * 390.0 + pseudo(i * 41) * 230.0
		var sx3 := tela_x(wx2)
		if sx3 < -180.0 or sx3 > tela.x + 180.0:
			continue
		var lane_p := 12.0 + pseudo(i * 53) * 46.0 if i % 2 == 0 else 218.0 + pseudo(i * 53) * 30.0
		desenhar_sprite("res://assets/" + props[i % props.size()], Vector2(sx3, tela_y(lane_p, tela)), 74.0 + pseudo(i * 61) * 52.0, Color(0.7, 0.64, 0.82) if cinzas else Color.WHITE)
	if cinzas:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.3, 0.18, 0.45, 0.14))

func desenhar_portal(tela: Vector2, wx: float, aberto: bool, rotulo: String) -> void:
	var sx := tela_x(wx)
	if sx < -260.0 or sx > tela.x + 260.0:
		return
	var base := tela_y(150, tela)
	var pulso := 0.75 + 0.25 * sin(tempo * 4.0)
	var cor := Color(1, 0.62, 0.3, 0.95) if aberto else Color(0.55, 0.5, 0.65, 0.75)
	for i in 3:
		var raio_x := 78.0 - i * 17.0
		var raio_y := 205.0 - i * 34.0
		var pts := PackedVector2Array()
		for j in 41:
			var a := TAU * j / 40.0
			pts.append(Vector2(sx + cos(a) * raio_x, base - 205.0 + sin(a) * raio_y))
		draw_polyline(pts, Color(cor.r, cor.g, cor.b, cor.a * (0.95 - i * 0.24) * pulso), 9.0 - i * 2.0)
	if aberto:
		draw_circle(Vector2(sx, base - 205), 30.0 * pulso, Color(1, 0.8, 0.45, 0.85))
	desenhar_texto(rotulo, Vector2(sx, base - 448), 34, Color(1, 0.92, 0.7) if aberto else Color(0.85, 0.82, 0.9))

func desenhar_entidades(tela: Vector2) -> void:
	var fila: Array = []
	if estado == "vila" or (estado == "pausa" and estado_antes_pausa == "vila"):
		for n in npcs:
			fila.append({"lane": n.lane, "tipo": "npc", "d": n})
		for a in animais:
			fila.append({"lane": a.lane, "tipo": "animal", "d": a})
	for b in baus:
		fila.append({"lane": b.lane, "tipo": "bau", "d": b})
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for e in inimigos:
		if e.plano == plano_atual:
			fila.append({"lane": e.lane, "tipo": "inimigo", "d": e})
	if chefe.size() > 0:
		fila.append({"lane": chefe.lane, "tipo": "chefe", "d": chefe})
	fila.append({"lane": pos.y, "tipo": "jogador", "d": {}})
	fila.sort_custom(func(a, b): return a.lane < b.lane)
	for item in fila:
		match item.tipo:
			"npc": desenhar_npc(item.d, tela)
			"animal": desenhar_animal(item.d, tela)
			"bau": desenhar_bau(item.d, tela)
			"inimigo": desenhar_inimigo(item.d, tela)
			"chefe": desenhar_chefe(tela)
			"jogador": desenhar_jogador(tela)
	# projeteis
	for p in projeteis:
		if p.plano != plano_atual:
			continue
		var sp := Vector2(tela_x(p.x), tela_y(p.lane, tela) - p.h)
		match p.tipo:
			"flecha":
				desenhar_sprite("res://assets/itens/flecha.png", sp + Vector2(0, 16), 34, Color.WHITE, p.vx < 0)
			"fogo":
				draw_circle(sp, 26, Color(1, 0.5, 0.2, 0.45))
				draw_circle(sp, 15, Color(1, 0.72, 0.3))
			"onda":
				draw_circle(sp, 30, Color(0.85, 0.7, 0.5, 0.5))
				draw_arc(sp, 34, PI, TAU, 20, Color(0.95, 0.85, 0.6), 7.0)
			"corte":
				draw_arc(sp, 74, -1.15 if p.vx > 0 else PI - 1.15, 1.15 if p.vx > 0 else PI + 1.15, 26, Color(0.78, 0.55, 1, 0.95), 13.0)
				draw_arc(sp, 54, -1.0 if p.vx > 0 else PI - 1.0, 1.0 if p.vx > 0 else PI + 1.0, 22, Color(1, 1, 1, 0.9), 6.0)
	for p in particulas:
		draw_circle(Vector2(tela_x(p.x), tela_y(p.lane, tela) - p.h), p.tam, Color(p.cor.r, p.cor.g, p.cor.b, 1.0 - p.t / p.vida))
	for n in numeros:
		var a: float = 1.0 - n.t / 0.85
		desenhar_texto(n.texto, Vector2(tela_x(n.x), tela_y(n.lane, tela) - n.altura - n.t * 72.0), 40, Color(n.cor.r, n.cor.g, n.cor.b, a))

func desenhar_jogador(tela: Vector2) -> void:
	var base := Vector2(tela_x(pos.x), tela_y(pos.y, tela))
	sombra(base + Vector2(0, 4), 150)
	if invencivel_t > 0.0 and rolar_t < 0.0 and int(tempo * 18.0) % 2 == 0:
		return # pisca ao tomar dano
	var cor := Color(1.6, 0.7, 0.7) if dano_flash_t > 0.0 else Color.WHITE
	var caminho := ""
	var altura := 252.0
	if habilidade_t >= 0.0:
		caminho = "res://assets/personagens/heroi-lateral-habilidade.png"
		altura = 262.0
	elif ataque_t >= 0.0:
		caminho = "res://assets/personagens/heroi-lateral-ataque-%d.png" % maxi(1, combo_passo)
		altura = 262.0
	elif rolar_t >= 0.0:
		var q := 1 + int(rolar_t / 0.38 * 4.0) % 4
		caminho = "res://assets/personagens/heroi-andar-lateral-direita-%d.png" % q
		altura = 252.0 - sin(minf(rolar_t / 0.38, 1.0) * PI) * 46.0
	elif andando:
		var q2 := 1 + int(anim_t * 9.0) % 4
		caminho = "res://assets/personagens/heroi-andar-lateral-direita-%d.png" % q2
	else:
		caminho = "res://assets/personagens/heroi-andar-lateral-direita-1.png"
		base.y += sin(tempo * 2.6) * 3.0 # respira parado
	desenhar_sprite(caminho, base, altura, cor, facing < 0)
	# arco do golpe
	if ataque_t >= 0.0:
		var centro := base + Vector2(facing * 92.0, -138)
		var ini := -1.25 if facing > 0 else PI - 1.25
		var fim := 1.05 if facing > 0 else PI + 1.05
		var a := 1.0 - ataque_t / 0.3
		draw_arc(centro, 118, ini, fim, 30, Color(0.8, 0.95, 1, 0.75 * a), 15.0)
		draw_arc(centro, 92, ini, fim, 26, Color(1, 1, 1, 0.85 * a), 7.0)

func desenhar_inimigo(e: Dictionary, tela: Vector2) -> void:
	var d: Dictionary = INIMIGOS[e.tipo]
	var base := Vector2(tela_x(e.x), tela_y(e.lane, tela) - e.salto_h)
	if base.x < -320.0 or base.x > tela.x + 320.0:
		return
	sombra(Vector2(base.x, tela_y(e.lane, tela) + 4), d.altura * 0.62)
	var cor := Color.WHITE
	if e.flash > 0.0:
		cor = Color(2.2, 2.2, 2.2)
	elif e.estado == "preparar":
		cor = Color(1.35, 1.12, 0.82) # telegrafia: brilha antes do golpe
	if e.morto:
		cor.a = clampf(1.0 - e.t / 0.55, 0.0, 1.0)
	var altura: float = d.altura
	if e.estado == "preparar":
		altura *= 0.94 # agacha preparando
	var caminho := ""
	if e.tipo == "planta":
		caminho = "res://assets/inimigos/planta-carnivora-aberta.png" if e.estado in ["preparar", "atacar"] else "res://assets/inimigos/planta-carnivora.png"
	else:
		var q := 1
		if e.estado == "perseguir":
			q = 1 + int(tempo * 7.0 + e.x * 0.01) % int(d.frames)
		elif e.estado in ["preparar", "atacar"]:
			q = int(d.frames)
		elif e.estado == "dano":
			q = 2
		caminho = "res://assets/" + d.tex + "-" + str(q) + ".png"
	desenhar_sprite(caminho, base, altura, cor, e.dir < 0)
	if e.estado == "preparar":
		desenhar_texto("!", base + Vector2(0, -altura - 26), 52, Color(1, 0.45, 0.35))
	if not e.morto and e.hp < e.hp_max:
		var larg := 104.0
		var r := Rect2(base.x - larg / 2.0, base.y - altura - 20, larg, 11)
		draw_rect(r, Color(0.08, 0.06, 0.12, 0.85))
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((larg - 4) * clampf(e.hp / e.hp_max, 0.0, 1.0), 7)), Color(0.92, 0.3, 0.32))

func desenhar_chefe(tela: Vector2) -> void:
	var base := Vector2(tela_x(chefe.x), tela_y(chefe.lane, tela))
	if chefe.estado == "atacar" and chefe.padrao == 1:
		base.y -= sin(minf(chefe.t / 0.5, 1.0) * PI) * 190.0
	sombra(Vector2(base.x, tela_y(chefe.lane, tela) + 6), 300)
	var cor := Color(2.0, 2.0, 2.0) if chefe.flash > 0.0 else (Color(1.2, 0.95, 1.25) if chefe.fase2 else Color.WHITE)
	if chefe.estado == "preparar":
		cor = Color(1.45, 1.15, 0.8)
	if chefe.morto:
		cor.a = clampf(1.0 - chefe.t / 1.6, 0.0, 1.0)
	var q := 1 + int(tempo * 4.5) % 4
	if chefe.estado in ["preparar", "atacar"]:
		q = 4
	desenhar_sprite("res://assets/inimigos/pedra-%d.png" % q, base, 430, cor, chefe.dir < 0)
	if chefe.estado == "preparar":
		desenhar_texto("!", base + Vector2(0, -472), 64, Color(1, 0.45, 0.35))

func desenhar_npc(n: Dictionary, tela: Vector2) -> void:
	var base := Vector2(tela_x(n.x), tela_y(n.lane, tela))
	if base.x < -300.0 or base.x > tela.x + 300.0:
		return
	sombra(base + Vector2(0, 4), 140)
	var q := 1 + int(tempo * 1.6 + n.x * 0.01) % int(n.frames)
	desenhar_sprite("res://assets/" + n.tex + "-" + str(q) + ".png", base + Vector2(0, sin(tempo * 2.2 + n.x) * 2.5), 238)
	desenhar_texto(n.nome, base + Vector2(0, -262), 32, Color(1, 0.95, 0.82))
	if npc_perto() == n and dialogo.size() == 0 and loja_aberta == "":
		var tecla := "Toque no botão de conversa" if usar_touch else "Aperte E para falar"
		desenhar_texto(tecla, base + Vector2(0, -306), 30, Color(1, 0.88, 0.55))

func desenhar_animal(a: Dictionary, tela: Vector2) -> void:
	var base := Vector2(tela_x(a.x), tela_y(a.lane, tela))
	if base.x < -220.0 or base.x > tela.x + 220.0:
		return
	sombra(base + Vector2(0, 3), 92)
	var andando_a := absf(a.alvo - a.x) > 12.0
	var q := 1 + int(tempo * 8.0 + a.x * 0.02) % 4 if andando_a else 1
	var lado := "direita" if a.dir > 0 else "esquerda"
	desenhar_sprite("res://assets/animais/%s-%s-%d.png" % [a.tipo, lado, q], base, 104 if a.tipo != "galinha" else 84)

func desenhar_bau(b: Dictionary, tela: Vector2) -> void:
	if b.plano != ("cinzas" if plano_cinzas else "luz"):
		return
	var base := Vector2(tela_x(b.x), tela_y(b.lane, tela))
	sombra(base + Vector2(0, 3), 130)
	var tex_bau := "res://assets/itens/bau-real-aberto-tesouro.png" if b.aberto else "res://assets/itens/bau-real-fechado.png"
	desenhar_sprite(tex_bau, base, 118)
	if not b.aberto:
		desenhar_texto("Baú", base + Vector2(0, -142), 30, Color(1, 0.9, 0.6))

# ---------- HUD e touch ----------
func desenhar_barra(rect: Rect2, fracao: float, cor: Color, rotulo: String) -> void:
	draw_rect(Rect2(rect.position - Vector2(3, 3), rect.size + Vector2(6, 6)), Color(0.1, 0.07, 0.14, 0.9))
	draw_rect(rect, Color(0.16, 0.12, 0.2, 0.95))
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4) * clampf(fracao, 0.0, 1.0), rect.size.y - 4)), cor)
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4) * clampf(fracao, 0.0, 1.0), (rect.size.y - 4) * 0.42)), Color(1, 1, 1, 0.28))
	desenhar_texto(rotulo, rect.position + Vector2(12, rect.size.y / 2.0 + 9), 26, Color.WHITE, false)

func desenhar_hud(tela: Vector2) -> void:
	# retrato + barras HP/MP/XP
	draw_circle(Vector2(86, 92), 62, Color(0.1, 0.07, 0.16, 0.88))
	draw_arc(Vector2(86, 92), 62, 0, TAU, 48, Color(0.9, 0.7, 0.35), 5.0)
	desenhar_sprite("res://assets/personagens/heroi-parado-frente.png", Vector2(86, 148), 118)
	desenhar_texto("Nv " + str(nivel), Vector2(86, 182), 30, Color(1, 0.9, 0.6))
	desenhar_barra(Rect2(164, 48, 430, 34), hp / hp_max(), Color(0.9, 0.28, 0.3), "HP " + str(int(ceil(hp))) + "/" + str(int(hp_max())))
	desenhar_barra(Rect2(164, 92, 360, 28), mp / mp_max(), Color(0.3, 0.55, 0.98), "MP " + str(int(mp)) + "/" + str(int(mp_max())))
	desenhar_barra(Rect2(164, 130, 360, 18), float(xp) / float(nivel * 120), Color(0.45, 0.9, 0.55), "EXP")
	desenhar_sprite("res://assets/itens/moeda-ouro.png", Vector2(196, 196), 42)
	desenhar_texto(str(moedas), Vector2(228, 192), 36, Color(1, 0.88, 0.5), false)
	desenhar_sprite("res://assets/itens/pocao-vermelha-1.png", Vector2(330, 198), 46)
	desenhar_texto("x" + str(pocoes_vida), Vector2(358, 194), 34, Color(1, 0.85, 0.8), false)
	desenhar_sprite("res://assets/itens/pocao-roxa-1.png", Vector2(452, 198), 46)
	desenhar_texto("x" + str(pocoes_mana), Vector2(480, 194), 34, Color(0.82, 0.85, 1), false)
	# plano atual + objetivo
	var plano_txt := "VALE DAS CINZAS" if plano_cinzas else "REINO DA LUZ"
	var cor_plano := Color(0.82, 0.66, 1) if plano_cinzas else Color(1, 0.9, 0.58)
	desenhar_texto(plano_txt, Vector2(tela.x / 2.0, 56), 36, cor_plano)
	if objetivo != "":
		var larg := fonte.get_string_size(objetivo, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 72
		var r := Rect2(tela.x / 2.0 - larg / 2.0, 74, larg, 52)
		draw_rect(r, Color(0.08, 0.06, 0.15, 0.82))
		draw_rect(r, Color(0.88, 0.68, 0.34), false, 3.0)
		desenhar_texto(objetivo, Vector2(tela.x / 2.0, 110), 32, Color(1, 0.96, 0.86))
	# combo
	if combo >= 2:
		var escala_c := 1.0 + maxf(0.0, combo_t - 2.35) * 1.4
		desenhar_texto(str(combo) + " COMBO", Vector2(tela.x - 300, 120), int(64 * escala_c), Color(1, 0.82, 0.4))
		draw_rect(Rect2(tela.x - 430, 140, 260, 10), Color(0.1, 0.08, 0.14, 0.8))
		draw_rect(Rect2(tela.x - 428, 142, 256 * clampf(combo_t / 2.6, 0.0, 1.0), 6), Color(1, 0.72, 0.3))
	# barra do chefe
	if chefe.size() > 0 and not chefe.morto:
		desenhar_texto(chefe.nome, Vector2(tela.x / 2.0, tela.y - 104), 38, Color(1, 0.86, 0.75))
		desenhar_barra(Rect2(tela.x / 2.0 - 430, tela.y - 88, 860, 30), chefe.hp / chefe.hp_max, Color(0.92, 0.32, 0.36), "")
	# aviso
	if aviso_t > 0.0:
		var a := clampf(aviso_t / 0.5, 0.0, 1.0)
		var larg2 := fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 84
		var r2 := Rect2(tela.x / 2.0 - larg2 / 2.0, tela.y * 0.24, larg2, 66)
		draw_rect(r2, Color(0.09, 0.06, 0.17, 0.9 * a))
		draw_rect(r2, Color(0.9, 0.7, 0.36, a), false, 3.0)
		desenhar_texto(aviso, Vector2(tela.x / 2.0, tela.y * 0.24 + 46), 38, Color(1, 0.95, 0.84, a))
	if usar_touch:
		desenhar_touch(tela)

func desenhar_touch(tela: Vector2) -> void:
	botoes_touch.clear()
	# joystick aprovado: base dourada a esquerda, manopla unica
	var base_joy := Vector2(210, tela.y - 210)
	draw_circle(base_joy, 118, Color(0.14, 0.1, 0.18, 0.55))
	draw_arc(base_joy, 118, 0, TAU, 56, Color(0.88, 0.68, 0.34, 0.95), 7.0)
	draw_arc(base_joy, 92, 0, TAU, 48, Color(0.62, 0.44, 0.2, 0.8), 3.0)
	for i in 4:
		var ang := i * PI / 2.0
		var p := base_joy + Vector2(cos(ang), sin(ang)) * 92.0
		var dirv := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dirv.y, dirv.x)
		draw_colored_polygon(PackedVector2Array([p + dirv * 18, p - dirv * 10 + perp * 13, p - dirv * 10 - perp * 13]), Color(0.95, 0.78, 0.42, 0.95))
	var knob := base_joy + joy_vec * 58.0
	draw_circle(knob, 52, Color(0.32, 0.22, 0.13, 0.96))
	draw_arc(knob, 52, 0, TAU, 44, Color(0.92, 0.72, 0.38), 6.0)
	draw_circle(knob, 17, Color(0.85, 0.65, 0.32))
	# botoes ornamentados a direita
	var defs: Array = []
	if estado == "vila":
		defs = [
			["interagir", "ui/btn-x-novo.png", Vector2(tela.x - 205, tela.y - 205), 176.0, 0.0],
			["rolar", "ui/btn-y-novo.png", Vector2(tela.x - 405, tela.y - 150), 140.0, 0.0],
			["pocao", "ui/btn-pocao-novo.png", Vector2(tela.x - 150, tela.y - 420), 128.0, 0.0],
		]
	else:
		defs = [
			["atacar", "ui/btn-b-novo.png", Vector2(tela.x - 200, tela.y - 200), 184.0, 0.0],
			["habilidade", "ui/btn-hab-novo.png", Vector2(tela.x - 420, tela.y - 300), 148.0, giro_cd],
			["corte", "ui/btn-fenda-cortante-novo.png", Vector2(tela.x - 205, tela.y - 452), 140.0, corte_cd],
			["fenda", "ui/btn-a-novo.png", Vector2(tela.x - 430, tela.y - 128), 148.0, fenda_cd],
			["rolar", "ui/btn-y-novo.png", Vector2(tela.x - 618, tela.y - 205), 136.0, 0.0],
			["pocao", "ui/btn-pocao-novo.png", Vector2(tela.x - 430, tela.y - 500), 122.0, 0.0],
		]
	for d in defs:
		var centro: Vector2 = d[2]
		var tam: float = d[3]
		var rect := Rect2(centro - Vector2(tam, tam) / 2.0, Vector2(tam, tam))
		botoes_touch[d[0]] = rect
		draw_circle(centro, tam * 0.52, Color(0, 0, 0, 0.32))
		var cor := Color(0.55, 0.52, 0.58, 0.9) if d[4] > 0.0 else Color.WHITE
		draw_texture_rect(tex("res://assets/" + d[1]), rect, false, cor)
		if d[4] > 0.0:
			desenhar_texto(str(int(ceil(d[4]))), centro + Vector2(0, 16), 44, Color.WHITE)
	# pausa no canto superior direito
	var rect_pausa := Rect2(tela.x - 138, 36, 104, 104)
	botoes_touch["pausa"] = rect_pausa
	draw_texture_rect(tex("res://assets/ui/btn-pausa-novo.png"), rect_pausa, false)

# ---------- telas ----------
func _draw() -> void:
	var tela := get_viewport_rect().size
	match estado:
		"titulo":
			desenhar_fundo_titulo(tela)
			var pulso := 0.75 + 0.25 * sin(tempo * 3.0)
			desenhar_texto("TOQUE PARA INICIAR", Vector2(tela.x / 2.0, tela.y * 0.84), 52, Color(1, 0.92, 0.65, pulso))
			desenhar_texto("FSV Studio - Um jogo de Fabrício", Vector2(tela.x / 2.0, tela.y - 58), 30, Color(1, 1, 1, 0.85))
			desenhar_texto(VERSAO, Vector2(tela.x - 120, tela.y - 58), 28, Color(1, 1, 1, 0.7))
		"menu":
			desenhar_fundo_titulo(tela)
			var itens := menu_itens()
			for i in itens.size():
				desenhar_botao_menu(itens[i], rect_menu_item(i, tela, itens.size()), i == menu_i, i != 1 or tem_save)
			desenhar_texto("SETAS OU TOQUE PARA ESCOLHER - ENTER CONFIRMA", Vector2(tela.x / 2.0, tela.y - 52), 28, Color(1, 1, 1, 0.85))
			desenhar_texto("FSV STUDIO - UM JOGO DE FABRÍCIO", Vector2(270, tela.y - 52), 26, Color(1, 1, 1, 0.7))
			desenhar_texto(VERSAO, Vector2(tela.x - 120, tela.y - 52), 26, Color(1, 1, 1, 0.7))
		"intro":
			desenhar_intro(tela)
		"comojogar":
			desenhar_comojogar(tela)
		"ajustes":
			desenhar_ajustes(tela)
		"fases":
			desenhar_fases(tela)
		"resultado":
			desenhar_resultado(tela)
		_:
			desenhar_cenario(tela)
			if estado == "vila" or (estado == "pausa" and estado_antes_pausa == "vila"):
				desenhar_portal(tela, 3620.0, true, "PORTAL DE FASES")
			if estado == "jogo" or (estado == "pausa" and estado_antes_pausa == "jogo"):
				desenhar_portal(tela, portal_x, portal_aberto, "PORTAL" if portal_aberto else "PORTAL FECHADO")
			desenhar_entidades(tela)
			if estado != "pausa":
				desenhar_hud(tela)
			if dialogo.size() > 0:
				desenhar_dialogo(tela)
			if loja_aberta != "":
				desenhar_loja(tela)
			if estado == "pausa":
				desenhar_pausa(tela)
	if fenda_fx_t >= 0.0:
		var p := minf(fenda_fx_t / 0.42, 1.0)
		var a := sin(p * PI) * 0.3
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.45, 0.3, 0.85, a) if plano_cinzas else Color(1, 0.8, 0.4, a))
		var centro := Vector2(tela_x(pos.x), tela_y(pos.y, tela) - 130)
		for i in 2:
			draw_arc(centro, 40.0 + p * 130.0 + i * 24.0, -0.6, 3.6, 36, Color(1, 1, 1, a * 0.9), 4.0)
	if dano_flash_t > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.85, 0.15, 0.12, dano_flash_t * 0.55))

func desenhar_intro(tela: Vector2) -> void:
	var textos := [
		"Há séculos, Aethel foi partido em dois para conter uma calamidade: o Reino da Luz, vivo e verde, e o Vale das Cinzas, um reflexo onde o tempo parou.",
		"Lior, aprendiz de cartógrafo, acordou e o Mestre Eldan havia sumido. Na floresta, uma bússola de vidro rachada abre fendas entre os dois planos.",
		"A busca começa na vila. Fale com os moradores, compre poções e entre no portal de fases. O que está preso num mundo pode estar livre no outro.",
	]
	desenhar_fundo_titulo(tela)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.3))
	if intro_i == 1:
		desenhar_sprite("res://assets/itens/bussola-rachada.png", Vector2(tela.x / 2.0, tela.y * 0.62), 330)
	elif intro_i == 2:
		desenhar_sprite("res://assets/personagens/heroi-lateral-habilidade.png", Vector2(tela.x / 2.0, tela.y * 0.64), 360)
	var caixa := Rect2(tela.x * 0.12, tela.y * 0.68, tela.x * 0.76, tela.y * 0.19)
	draw_rect(caixa, Color(0.07, 0.05, 0.15, 0.9))
	draw_rect(caixa, Color(0.85, 0.62, 0.28), false, 3.0)
	desenhar_texto_quebrado(textos[mini(intro_i, 2)].to_upper(), Rect2(caixa.position.x + 48, caixa.position.y + 20, caixa.size.x - 96, caixa.size.y - 32), 38, Color(1, 0.96, 0.86))
	desenhar_texto("TOQUE OU ENTER PARA CONTINUAR - " + str(intro_i + 1) + "/3", Vector2(tela.x / 2.0, tela.y - 42), 32, Color(1, 0.95, 0.82))

func desenhar_comojogar(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	desenhar_painel(Rect2(tela.x * 0.15, tela.y * 0.09, tela.x * 0.7, tela.y * 0.82))
	desenhar_texto("COMO JOGAR", Vector2(tela.x / 2.0, tela.y * 0.09 + 74), 58, Color(1, 0.9, 0.6))
	var linhas := [
		"Ande para os lados e um pouco para cima e para baixo na faixa do chão",
		"PC: WASD ou setas andam - Z ataca em combo de 3 golpes",
		"X Giro de Lâmina - V Fenda Cortante - C bússola troca Luz e Cinzas",
		"Shift rola com invencibilidade - Q poção de vida - E fala ou poção de mana",
		"Android: joystick à esquerda, botões dourados à direita",
		"Gamepad: analógico anda, A ataca, X giro, Y bússola, B rola",
		"Inimigos só existem no plano deles. Troque de plano para alcançá-los.",
		"Derrote as ondas, abra baús e entre no portal no fim da fase.",
	]
	for i in linhas.size():
		desenhar_texto(linhas[i], Vector2(tela.x / 2.0, tela.y * 0.09 + 156 + i * 64), 35, Color(1, 0.96, 0.86))
	desenhar_texto("Toque para voltar", Vector2(tela.x / 2.0, tela.y * 0.91 - 30), 30, Color(1, 1, 1, 0.8))

func desenhar_ajustes(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	desenhar_painel(Rect2(tela.x / 2.0 - 470, tela.y * 0.1, 940, tela.y * 0.84))
	desenhar_texto("AJUSTES", Vector2(tela.x / 2.0, tela.y * 0.1 + 70), 56, Color(1, 0.9, 0.6))
	var nomes := {"atacar": "Atacar", "habilidade": "Habilidade", "fenda": "Bússola", "rolar": "Rolar", "pausa": "Pausa"}
	var itens := ["Música: " + str(int(vol_musica * 100)), "Efeitos: " + str(int(vol_sfx * 100)),
		"Tela cheia: " + ("Sim" if tela_cheia else "Não")]
	for acao in ["atacar", "habilidade", "fenda", "rolar", "pausa"]:
		var valor: String = "aperte uma tecla..." if capturando_tecla == acao else OS.get_keycode_string(teclas[acao])
		itens.append("Tecla " + nomes[acao] + ": " + valor)
	itens.append("Voltar")
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_ajuste_item(i, tela), i == ajustes_i)
	desenhar_texto("Esquerda e direita ajustam o volume", Vector2(tela.x / 2.0, tela.y - 44), 30, Color(1, 1, 1, 0.85))

func desenhar_estrela(centro: Vector2, raio: float, cheia: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var r := raio if i % 2 == 0 else raio * 0.45
		pts.append(centro + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, Color(1, 0.8, 0.3) if cheia else Color(0.32, 0.3, 0.38, 0.9))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.55, 0.38, 0.16), 3.0)

func desenhar_fases(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.45))
	draw_rect(Rect2(tela.x / 2.0 - 560, tela.y * 0.115, 1120, 128), Color(0.05, 0.04, 0.12, 0.78))
	desenhar_texto("ATO 1 - FLORESTA DOS SINOS", Vector2(tela.x / 2.0, tela.y * 0.16), 62, Color(1, 0.9, 0.6))
	desenhar_texto("Escolha a fase - Esc volta à vila", Vector2(tela.x / 2.0, tela.y * 0.16 + 58), 32, Color(1, 0.96, 0.86))
	var nomes := ["1-1\nClareira\ndos Sinos", "1-2\nTrilha\ndas Cinzas", "1-3\nVigília\nde Pedra", "ATO 2\nMontanha\ndo Norte", "ATO 3\nRuínas e\nPalácio"]
	for i in 5:
		var r := rect_fase_card(i, tela)
		var liberada := i < fases_liberadas and i < 3
		if i == fases_i:
			draw_rect(Rect2(r.position - Vector2(10, 10), r.size + Vector2(20, 20)), Color(1, 0.78, 0.35, 0.3))
		desenhar_painel(r, 0.97 if liberada else 0.82)
		var linhas: PackedStringArray = nomes[i].split("\n")
		for j in linhas.size():
			desenhar_texto(linhas[j].to_upper(), Vector2(r.position.x + r.size.x / 2.0, r.position.y + 86 + j * 54), 42 if j > 0 else 48, Color(1, 0.93, 0.72) if liberada else Color(0.68, 0.64, 0.7))
		if i < 3:
			for s in 3:
				desenhar_estrela(Vector2(r.position.x + r.size.x / 2.0 + (s - 1) * 76.0, r.position.y + 286), 32, s < estrelas[i])
			if not liberada:
				# cadeado desenhado
				var c := Vector2(r.position.x + r.size.x / 2.0, r.position.y + 238)
				draw_arc(c + Vector2(0, -16), 26, PI, TAU, 24, Color(0.85, 0.82, 0.88), 9.0)
				draw_rect(Rect2(c.x - 36, c.y - 16, 72, 58), Color(0.72, 0.68, 0.78))
				draw_circle(c + Vector2(0, 12), 9, Color(0.2, 0.18, 0.26))
		else:
			desenhar_texto("EM BREVE", Vector2(r.position.x + r.size.x / 2.0, r.position.y + 292), 40, Color(0.85, 0.8, 0.9))
	if aviso_t > 0.0:
		desenhar_texto(aviso, Vector2(tela.x / 2.0, tela.y * 0.86), 36, Color(1, 0.9, 0.65))

func desenhar_pausa(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.68))
	desenhar_texto("PAUSA", Vector2(tela.x / 2.0, tela.y * 0.5 - 4 * 43.0 - 56.0), 66, Color(1, 0.9, 0.6))
	var itens := ["Continuar", "Controles", "Ajustes", "Salvar e sair"]
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_menu_item(i, tela, itens.size()), i == pausa_i)

func desenhar_dialogo(tela: Vector2) -> void:
	var caixa := Rect2(tela.x * 0.14, tela.y * 0.7, tela.x * 0.72, tela.y * 0.22)
	draw_rect(caixa, Color(0.07, 0.05, 0.15, 0.94))
	draw_rect(caixa, Color(0.88, 0.68, 0.34), false, 4.0)
	desenhar_texto(dialogo.nome.to_upper(), Vector2(caixa.position.x + 44, caixa.position.y + 52), 40, Color(1, 0.88, 0.55), false)
	desenhar_texto_quebrado(dialogo.falas[dialogo.i], Rect2(caixa.position.x + 44, caixa.position.y + 72, caixa.size.x - 88, caixa.size.y - 110), 36, Color(1, 0.97, 0.9))
	desenhar_texto("Toque ou aperte E para continuar", Vector2(caixa.position.x + caixa.size.x - 44, caixa.position.y + caixa.size.y - 26), 28, Color(1, 1, 1, 0.75), false)

func desenhar_loja(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.55))
	desenhar_painel(Rect2(tela.x / 2.0 - 500, tela.y * 0.16, 1000, tela.y * 0.72))
	var titulo := "FORJA DO GORIN" if loja_aberta == "ferreiro" else ("POÇÕES DA LYSA" if loja_aberta == "pocoes" else "LOJA DO BRAM")
	desenhar_texto(titulo, Vector2(tela.x / 2.0, tela.y * 0.16 + 72), 52, Color(1, 0.9, 0.6))
	desenhar_sprite("res://assets/itens/moeda-ouro.png", Vector2(tela.x / 2.0 - 90, tela.y * 0.16 + 128), 44)
	desenhar_texto(str(moedas) + " moedas", Vector2(tela.x / 2.0 + 36, tela.y * 0.16 + 124), 36, Color(1, 0.88, 0.5))
	var itens := itens_loja()
	for i in itens.size():
		var texto: String = itens[i].nome + ((" - " + str(itens[i].preco)) if itens[i].preco > 0 else "")
		desenhar_botao_menu(texto, rect_loja_item(i, tela), i == loja_i, itens[i].preco <= moedas or itens[i].preco == 0)
	if aviso_t > 0.0:
		desenhar_texto(aviso, Vector2(tela.x / 2.0, tela.y * 0.16 + 172), 34, Color(1, 0.92, 0.7))

func desenhar_resultado(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.55))
	var vitoria: bool = resultado.get("vitoria", false)
	draw_rect(Rect2(tela.x / 2.0 - 520, tela.y * 0.19, 1040, 118), Color(0.05, 0.04, 0.12, 0.78))
	desenhar_texto("FASE COMPLETA" if vitoria else "LIOR CAIU", Vector2(tela.x / 2.0, tela.y * 0.27), 84, Color(1, 0.9, 0.6) if vitoria else Color(1, 0.62, 0.55))
	if vitoria:
		for s in 3:
			desenhar_estrela(Vector2(tela.x / 2.0 + (s - 1) * 150.0, tela.y * 0.4), 62, s < int(resultado.estrelas))
	var min_total := int(resultado.get("tempo", 0.0)) / 60
	var seg := int(resultado.get("tempo", 0.0)) % 60
	desenhar_texto("Tempo: " + str(min_total) + " min " + str(seg) + " s", Vector2(tela.x / 2.0, tela.y * 0.52), 44, Color.WHITE)
	desenhar_texto("Moedas da fase: " + str(resultado.get("moedas", 0)) + "   Nível " + str(nivel), Vector2(tela.x / 2.0, tela.y * 0.52 + 62), 40, Color(1, 0.9, 0.65))
	if not vitoria:
		desenhar_texto("A vila espera por você. Poções e equipamento ajudam.", Vector2(tela.x / 2.0, tela.y * 0.52 + 122), 36, Color(1, 0.96, 0.88))
	var itens := ["Voltar à vila", "Fases"]
	for i in itens.size():
		desenhar_botao_menu(itens[i], Rect2(tela.x / 2.0 - 340, tela.y * 0.68 + i * 92.0, 680, 76), i == 0, i == 0 or vitoria)

# ---------- testes e screenshots ----------
func afirmar(cond: bool, nome: String) -> void:
	teste_total += 1
	if cond:
		teste_ok += 1
		print("  ok - ", nome)
	else:
		print("  FALHOU - ", nome)

func rodar_teste() -> void:
	print("TESTE ", teste_modo)
	match teste_modo:
		"ui":
			estado = "titulo"
			toque_pressionado(Vector2(960, 540), 1)
			afirmar(estado == "menu", "titulo abre menu")
			menu_i = 2; escolher_menu()
			afirmar(estado == "comojogar", "menu abre como jogar")
			tecla_pressionada(_tecla_fake(KEY_ESCAPE))
			afirmar(estado == "menu", "como jogar volta ao menu")
			menu_i = 3; escolher_menu()
			afirmar(estado == "ajustes", "menu abre ajustes")
			ajustes_i = 8; escolher_ajuste(0)
			afirmar(estado == "menu", "ajustes volta ao menu sem empilhar")
			entrar_vila()
			abrir_pausa()
			afirmar(estado == "pausa", "pausa abre sobre a vila")
			pausa_i = 1; escolher_pausa()
			afirmar(estado == "comojogar", "pausa abre controles")
			tecla_pressionada(_tecla_fake(KEY_ESCAPE))
			afirmar(estado == "pausa", "controles volta para a pausa")
			pausa_i = 3; escolher_pausa()
			afirmar(estado == "menu" and aviso_t <= 0.0, "salvar e sair vai ao menu limpo")
		"touch":
			usar_touch = true
			entrar_vila()
			var tela := get_viewport_rect().size
			desenhar_touch(tela)
			afirmar(botoes_touch.has("interagir") and botoes_touch.has("pausa"), "botoes touch da vila existem")
			toque_pressionado(Vector2(210, tela.y - 210), 5)
			afirmar(joy_ativo, "joystick ativa no toque")
			iniciar_fase(0)
			desenhar_touch(tela)
			for nome in ["atacar", "habilidade", "corte", "fenda", "rolar", "pocao", "pausa"]:
				afirmar(botoes_touch.has(nome), "botao " + nome + " presente")
				var r: Rect2 = botoes_touch[nome]
				afirmar(r.position.x >= 0 and r.position.y >= 0 and r.position.x + r.size.x <= tela.x and r.position.y + r.size.y <= tela.y, "botao " + nome + " inteiro na tela")
			toque_pressionado(botoes_touch["fenda"].get_center(), 6)
			afirmar(plano_cinzas, "botao bussola troca para Cinzas")
			fenda_cd = 0.0
			toque_pressionado(botoes_touch["fenda"].get_center(), 6)
			afirmar(not plano_cinzas, "botao bussola volta para Luz")
			toque_pressionado(botoes_touch["atacar"].get_center(), 6)
			afirmar(ataque_t >= 0.0, "botao atacar ataca")
		"save":
			nivel = 3; xp = 40; moedas = 777; fases_liberadas = 2; estrelas = [3, 1, 0]
			salvar_progresso()
			nivel = 1; moedas = 0; fases_liberadas = 1; estrelas = [0, 0, 0]
			carregar_progresso()
			afirmar(nivel == 3 and moedas == 777 and fases_liberadas == 2 and estrelas[0] == 3, "save lateral restaura progresso")
			vol_musica = 0.5; salvar_ajustes(); vol_musica = 0.9; carregar_ajustes()
			afirmar(absf(vol_musica - 0.5) < 0.01, "ajustes mantidos")
		_: # playthrough
			novo_jogo()
			afirmar(estado == "intro", "novo jogo abre introducao")
			avancar_intro(); avancar_intro(); avancar_intro()
			afirmar(estado == "vila", "introducao leva a vila hub")
			pos = Vector2(980, 130)
			interagir()
			afirmar(dialogo.size() > 0, "fala com Bram")
			avancar_dialogo(); avancar_dialogo()
			afirmar(loja_aberta == "geral", "dialogo abre loja")
			var moedas_antes := moedas
			loja_i = 0; escolher_loja()
			afirmar(moedas == moedas_antes - 30 and pocoes_vida == 4, "compra pocao na loja")
			loja_aberta = ""
			pos = Vector2(3600, 140)
			interagir()
			afirmar(estado == "fases", "portal da vila abre selecao de fases")
			fases_i = 1; escolher_fase()
			afirmar(estado == "fases", "fase travada nao abre")
			fases_i = 0; escolher_fase()
			afirmar(estado == "jogo" and fase_id == 0, "fase 1-1 comeca")
			pos.x = 950.0
			atualizar_mundo(0.016)
			afirmar(inimigos.size() == 3, "onda 1 nasce")
			# mata a onda no plano certo
			for e in inimigos:
				e.x = pos.x + 120.0; e.lane = pos.y
			ataque_cd = 0.0; atacar()
			afirmar(combo >= 1, "combo conta acertos")
			for e in inimigos:
				ferir_inimigo(e, 999.0, 0.0)
			afirmar(vivos_no_plano() == 0, "onda derrotada")
			# inimigo das Cinzas nao age na Luz
			criar_inimigo("aparicao", "cinzas", pos.x + 150.0, pos.y)
			var hp_antes := hp
			for i in 30:
				atualizar_inimigos(0.05)
			afirmar(hp == hp_antes, "inimigo das Cinzas nao ataca na Luz")
			trocar_plano()
			afirmar(plano_cinzas, "bussola troca o plano da fase")
			ferir_inimigo(inimigos[-1], 999.0, 0.0)
			fenda_cd = 0.0
			trocar_plano()
			# limpa o resto e abre o portal
			onda_atual = ondas.size()
			atualizar_mundo(0.016)
			afirmar(portal_aberto, "portal abre com ondas limpas")
			pos.x = portal_x
			atualizar_mundo(0.016)
			afirmar(estado == "resultado" and resultado.vitoria, "portal leva ao resultado")
			afirmar(fases_liberadas >= 2 and estrelas[0] >= 1, "fase 2 destravada com estrelas")
			escolher_resultado(1)
			afirmar(estado == "fases", "resultado volta para fases")
			fases_i = 1; escolher_fase()
			afirmar(fase_id == 1, "fase 1-2 comeca")
			usar_giro()
			afirmar(giro_cd > 0.0 and mp < mp_max(), "giro de lamina gasta MP e entra em recarga")
			usar_corte()
			afirmar(projeteis.size() >= 1, "fenda cortante dispara projetil")
			hp = 40.0; pocoes_vida = 2
			usar_pocao_vida()
			afirmar(hp > 40.0 and pocoes_vida == 1, "pocao de vida cura")
			iniciar_fase(2)
			afirmar(chefe.size() > 0 and not chefe.morto, "chefe da fase 1-3 presente")
			pos.x = chefe.x - 200.0; pos.y = chefe.lane
			ataque_cd = 0.0; atacar()
			afirmar(chefe.hp < chefe.hp_max, "combo fere o chefe")
			ferir_chefe(chefe.hp_max * 0.55)
			afirmar(chefe.fase2 and plano_cinzas, "chefe arrasta a luta para as Cinzas na 2a fase")
			ferir_chefe(9999.0)
			afirmar(chefe.morto and portal_aberto, "chefe derrotado abre o portal")
			pos.x = portal_x
			atualizar_mundo(0.016)
			afirmar(estado == "resultado" and resultado.vitoria, "ato 1 completo")
	print("TESTE ", teste_modo, ": ", teste_ok, "/", teste_total)
	get_tree().quit(0 if teste_ok == teste_total else 1)

func preparar_shot() -> void:
	var base_shot := shot_nome.replace("-2220", "")
	usar_touch = base_shot in ["vila", "combate", "fenda-luz", "fenda-cinzas", "chefe"]
	match base_shot:
		"menu":
			estado = "menu"
		"vila":
			entrar_vila()
			pos = Vector2(1900, 150)
		"fases":
			entrar_vila()
			fases_liberadas = 2
			estrelas = [3, 0, 0]
			estado = "fases"
			fases_i = 1
		"combate":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1500, 140)
			criar_inimigo("saqueador", "luz", 1720, 125)
			criar_inimigo("geleia", "luz", 1330, 190)
			criar_inimigo("arqueiro", "luz", 2050, 105)
			combo = 12; combo_t = 2.4; combo_passo = 2
			ataque_t = 0.08
			numeros.append({"x": 1720.0, "lane": 125.0, "altura": 270.0, "texto": "23", "t": 0.15, "cor": Color(1, 0.92, 0.55)})
		"fenda-luz", "fenda-cinzas":
			iniciar_fase(1)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(2400, 140)
			criar_inimigo("lobo", "luz", 2650, 130)
			criar_inimigo("aparicao", "cinzas", 2180, 165)
			criar_inimigo("fogo", "cinzas", 2720, 95)
			if base_shot == "fenda-cinzas":
				plano_cinzas = true
				fenda_fx_t = 0.18
		"chefe":
			iniciar_fase(2)
			pos = Vector2(1650, 150)
			chefe.x = 2150.0
			chefe.hp = chefe.hp_max * 0.72
			chefe.cd = 99.0; invencivel_t = 99.0
			combo = 8; combo_t = 2.4
		"resultado":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 187.0, "moedas": 214, "fase": 0}
			estado = "resultado"
		"pausa":
			iniciar_fase(0)
			pos = Vector2(1500, 140)
			criar_inimigo("saqueador", "luz", 1750, 130)
			abrir_pausa()
	camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.42, 0.0, maxf(0.0, mundo_largura - get_viewport_rect().size.x))
	queue_redraw()
