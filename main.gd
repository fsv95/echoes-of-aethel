extends Node2D
# Echoes of Aethel: O Véu Partido — 0.8.3-beta
# Action RPG lateral: vila hub, fases por atos, combo, HP/MP, habilidades,
# poções, portal e a bússola trocando a fase entre Luz e Cinzas.

const VERSAO := "0.8.3-beta"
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
var vila_i := 0
var resultado_i := 0
var confirmar_novo := false
var confirmar_i := 1
var sair_pedido := false
var aviso_fila: Array = []
var plano_aviso := ""
var plano_aviso_t := 0.0

# progresso
var nivel := 1
var xp := 0
var moedas := 60
var ataque_bonus := 0
var hp_max_bonus := 0
var pocoes_vida := 3
var pocoes_mana := 2
var fases_liberadas := 1
var estrelas := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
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
var queda_t := -1.0
var morte_t := -1.0
var habilidade_t := -1.0
var habilidade_tipo := ""
var shot_congelado := false
var giro_cd := 0.0
var corte_cd := 0.0
var fenda_cd := 0.0
var fenda_fx_t := -1.0
var plano_cinzas := false
var camera_x := 0.0
var vel := Vector2.ZERO
var lunge_vel := 0.0
var hitstop_t := 0.0
var ultimo_critico := false
var recompensas_fx: Array = []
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
var portal_x := 0.0
var portal_aberto := false
var portal_transicao_t := -1.0
var portal_abertura_t := -1.0 # correntes quebrando + vortice acendendo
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

# fundos aprovados pelo Fabrício (versões melhoradas por ele, JPG q92)
const FASES := [
	{"nome": "1-1  Clareira dos Sinos", "ato": "Ato 1 - Floresta dos Sinos", "largura": 5200.0, "musica": "floresta", "luz": "fundo-floresta-luz", "cinzas": "fundo-floresta-cinzas", "mult": 1.0, "chefe": ""},
	{"nome": "1-2  Trilha das Cinzas", "ato": "Ato 1 - Floresta dos Sinos", "largura": 5600.0, "musica": "batalha", "luz": "fundo-floresta-luz", "cinzas": "fundo-floresta-cinzas", "mult": 1.12, "chefe": ""},
	{"nome": "1-3  Vigília de Pedra", "ato": "Ato 1 - Floresta dos Sinos", "largura": 3000.0, "musica": "dungeon-santuario", "luz": "fundo-chefe", "cinzas": "fundo-chefe", "mult": 1.15, "chefe": "vigilia"},
	{"nome": "2-1  Trilha da Torre", "ato": "Ato 2 - Montanha do Norte", "largura": 5400.0, "musica": "batalha", "luz": "fundo-montanha-luz", "cinzas": "fundo-montanha-cinzas", "mult": 1.35, "chefe": ""},
	{"nome": "2-2  Cachoeira das Cinzas", "ato": "Ato 2 - Montanha do Norte", "largura": 5800.0, "musica": "cinzas", "luz": "fundo-montanha-luz", "cinzas": "fundo-montanha-cinzas", "mult": 1.5, "chefe": ""},
	{"nome": "2-3  Gárgula Anciã", "ato": "Ato 2 - Montanha do Norte", "largura": 3200.0, "musica": "dungeon-santuario", "luz": "fundo-montanha-luz", "cinzas": "fundo-montanha-cinzas", "mult": 1.55, "chefe": "gargula_ancia"},
	{"nome": "3-1  Pátio das Ruínas", "ato": "Ato 3 - Ruínas e Palácio", "largura": 5600.0, "musica": "batalha", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 1.75, "chefe": ""},
	{"nome": "3-2  Escadaria do Palácio", "ato": "Ato 3 - Ruínas e Palácio", "largura": 6000.0, "musica": "cinzas", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 1.95, "chefe": ""},
	{"nome": "3-3  Soldado de Pedra Rachado", "ato": "Ato 3 - Ruínas e Palácio", "largura": 3400.0, "musica": "dungeon-santuario", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 2.0, "chefe": "pedra_gigante"},
	{"nome": "4-1  Lago do Sudeste", "ato": "Ato 4 - Lago e Deserto", "largura": 5600.0, "musica": "floresta", "luz": "fundo-lago-luz", "cinzas": "fundo-lago-cinzas", "mult": 2.2, "chefe": ""},
	{"nome": "4-2  Deserto do Cânion", "ato": "Ato 4 - Lago e Deserto", "largura": 6000.0, "musica": "batalha", "luz": "fundo-deserto-luz", "cinzas": "fundo-deserto-cinzas", "mult": 2.4, "chefe": ""},
	{"nome": "4-3  Malakhor, o Arquiteto das Fendas", "ato": "Ato 4 - Lago e Deserto", "largura": 3600.0, "musica": "dungeon-santuario", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 2.6, "chefe": "malakhor"},
]

const INIMIGOS := {
	"geleia": {"nome": "Geleia de Cinzas", "hp": 34.0, "vel": 95.0, "dano": 8.0, "altura": 168.0, "alcance": 120.0, "prep": 0.3, "rec": 0.45, "xp": 12, "moedas": 6, "tex": "inimigos/geleia", "frames": 4, "tipo": "salto", "knock": 1.0},
	"saqueador": {"nome": "Saqueador das Cinzas", "hp": 62.0, "vel": 150.0, "dano": 12.0, "altura": 238.0, "alcance": 138.0, "prep": 0.28, "rec": 0.5, "xp": 20, "moedas": 14, "tex": "inimigos/saqueador", "frames": 4, "tipo": "comum", "knock": 0.8},
	"arqueiro": {"nome": "Goblin Arqueiro", "hp": 46.0, "vel": 135.0, "dano": 10.0, "altura": 222.0, "alcance": 720.0, "prep": 0.65, "rec": 0.85, "xp": 22, "moedas": 16, "tex": "inimigos/arqueiro", "frames": 3, "tipo": "atirador", "knock": 0.9},
	"lobo": {"nome": "Lobo das Sombras", "hp": 52.0, "vel": 235.0, "dano": 13.0, "altura": 150.0, "alcance": 330.0, "prep": 0.35, "rec": 0.65, "xp": 24, "moedas": 10, "tex": "inimigos/lobo", "frames": 3, "tipo": "investida", "knock": 0.7},
	"aparicao": {"nome": "Aparição de Cinzas", "hp": 58.0, "vel": 165.0, "dano": 14.0, "altura": 232.0, "alcance": 300.0, "prep": 0.5, "rec": 0.7, "xp": 30, "moedas": 20, "tex": "inimigos/aparicao", "frames": 4, "tipo": "mergulho", "knock": 0.6},
	"pedra": {"nome": "Soldado de Pedra", "hp": 150.0, "vel": 78.0, "dano": 20.0, "altura": 300.0, "alcance": 175.0, "prep": 0.45, "rec": 0.75, "xp": 45, "moedas": 34, "tex": "inimigos/pedra", "frames": 4, "tipo": "brutamontes", "knock": 0.15},
	"gargula": {"nome": "Gárgula do Portal", "hp": 120.0, "vel": 140.0, "dano": 17.0, "altura": 248.0, "alcance": 260.0, "prep": 0.4, "rec": 0.65, "xp": 55, "moedas": 42, "tex": "inimigos/gargula", "frames": 4, "tipo": "elite", "knock": 0.35},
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

func _notification(what: int) -> void:
	# ao voltar ao app, reafirma o fullscreen imersivo no Android
	# (a barra do sistema nao pode ficar sobre objetivo/combo)
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and (OS.has_feature("android") or OS.has_feature("ios")):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)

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
		# tela cheia imersiva: sem barra de status/navegacao sobre o HUD
		# (screen/immersive_mode=true no preset Android + fullscreen aqui)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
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
		# save antigo (0.7.1: 3 estrelas; 0.8 inicial: 9) -> 12 espacos;
		# ato completo abre o seguinte, inclusive o Ato 4
		while estrelas.size() < 12: estrelas.append(0)
		estrelas = estrelas.slice(0, 12)
		fases_liberadas = clampi(fases_liberadas, 1, 12)
		if estrelas[2] > 0: fases_liberadas = maxi(fases_liberadas, 4)
		if estrelas[5] > 0: fases_liberadas = maxi(fases_liberadas, 7)
		if estrelas[8] > 0: fases_liberadas = maxi(fases_liberadas, 10)
	hp = hp_max()
	mp = mp_max()

func novo_jogo() -> void:
	nivel = 1; xp = 0; moedas = 60; ataque_bonus = 0; hp_max_bonus = 0
	pocoes_vida = 3; pocoes_mana = 2; fases_liberadas = 1; estrelas = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	confirmar_novo = false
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

func desenhar_sprite(caminho: String, base: Vector2, altura: float, cor := Color.WHITE, espelhar := false, escala_x := 1.0, rotacao := 0.0) -> void:
	var t := tex(caminho)
	if t == null:
		return
	var larg := altura * float(t.get_width()) / float(t.get_height()) * escala_x
	if espelhar or rotacao != 0.0:
		draw_set_transform(base, rotacao, Vector2(-1, 1) if espelhar else Vector2.ONE)
		draw_texture_rect(t, Rect2(-larg / 2.0, -altura, larg, altura), false, cor)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		draw_texture_rect(t, Rect2(base.x - larg / 2.0, base.y - altura, larg, altura), false, cor)

func sombra(centro: Vector2, larg: float, alpha := 0.38) -> void:
	# sombra eliptica colada sob os pes
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(centro + Vector2(cos(a) * larg * 0.5, sin(a) * larg * 0.13))
	draw_colored_polygon(pts, Color(0, 0, 0, alpha))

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

func mostrar_aviso(texto: String) -> void:
	# fila: mensagem nova espera a atual terminar, sem sobrepor
	if aviso_t > 0.35 and texto.to_upper() != aviso and not aviso_fila.has(texto.to_upper()):
		aviso_fila.append(texto.to_upper())
		return
	aviso = texto.to_upper()
	aviso_t = 2.6

func mostrar_aviso_plano(texto: String) -> void:
	# aviso de plano pequeno no topo, separado da fila de mensagens
	plano_aviso = texto.to_upper()
	plano_aviso_t = 1.5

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
			entrar_vila(); sfx("clique")
		"intro":
			avancar_intro()
		"comojogar":
			estado = "pausa" if estado_antes_pausa == "pausa" else "vila"
		"ajustes":
			for i in 9:
				if rect_ajuste_item(i, tela).grow(8).has_point(p):
					ajustes_i = i; escolher_ajuste(0); return
		"fases":
			if rect_fases_voltar(tela).grow(10).has_point(p):
				entrar_vila(); sfx("clique"); return
			for i in 12:
				if rect_fase_card(i, tela).grow(8).has_point(p):
					fases_i = i; escolher_fase(); return
		"pausa":
			var itens := ["Continuar", "Controles", "Ajustes", "Salvar e sair"]
			for i in itens.size():
				if rect_menu_item(i, tela, itens.size()).grow(10).has_point(p):
					pausa_i = i; escolher_pausa(); return
		"resultado":
			# mesmo rect do desenho (antes o toque testava o meio da tela e travava)
			for i in resultado_itens().size():
				if rect_resultado_item(i, tela).grow(14).has_point(p):
					resultado_i = i; escolher_resultado(i); return
		"vila":
			if confirmar_novo:
				for i in 2:
					if rect_confirmar_item(i, tela).grow(10).has_point(p):
						confirmar_i = i; escolher_confirmar(); return
				return
			if loja_aberta != "":
				for i in 5:
					if rect_loja_item(i, tela).grow(8).has_point(p):
						loja_i = i; escolher_loja(); return
				return
			for i in 7:
				if rect_vila_item(i, tela).grow(10).has_point(p):
					vila_i = i; escolher_vila(); return
		"jogo":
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
			entrar_vila()
		"intro":
			avancar_intro()
		"comojogar":
			estado = "pausa" if estado_antes_pausa == "pausa" else "vila"
		"ajustes":
			if k in [KEY_UP, KEY_W]: ajustes_i = (ajustes_i + 8) % 9
			elif k in [KEY_DOWN, KEY_S]: ajustes_i = (ajustes_i + 1) % 9
			elif k in [KEY_LEFT, KEY_A]: escolher_ajuste(-1)
			elif k in [KEY_RIGHT, KEY_D]: escolher_ajuste(1)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_ajuste(0)
			elif k == KEY_ESCAPE: voltar_ajustes()
		"fases":
			if k in [KEY_LEFT, KEY_A]: fases_i = maxi(0, fases_i - 3)
			elif k in [KEY_RIGHT, KEY_D]: fases_i = mini(11, fases_i + 3)
			elif k in [KEY_UP, KEY_W]: fases_i = maxi(0, fases_i - 1)
			elif k in [KEY_DOWN, KEY_S]: fases_i = mini(11, fases_i + 1)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_fase()
			elif k == KEY_ESCAPE: entrar_vila()
		"pausa":
			if k in [KEY_UP, KEY_W]: pausa_i = (pausa_i + 3) % 4
			elif k in [KEY_DOWN, KEY_S]: pausa_i = (pausa_i + 1) % 4
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_pausa()
			elif k == teclas.pausa or k == KEY_ESCAPE: fechar_pausa()
		"resultado":
			var total_res := resultado_itens().size()
			if k in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]: resultado_i = (resultado_i + total_res - 1) % total_res
			elif k in [KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]: resultado_i = (resultado_i + 1) % total_res
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_resultado(resultado_i)
			elif k == KEY_ESCAPE: escolher_resultado(total_res - 1)
		"vila":
			if confirmar_novo:
				if k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]: confirmar_i = 1 - confirmar_i
				elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_confirmar()
				elif k == KEY_ESCAPE: confirmar_novo = false
				return
			if loja_aberta != "":
				if k in [KEY_UP, KEY_W]: loja_i = (loja_i + 4) % 5
				elif k in [KEY_DOWN, KEY_S]: loja_i = (loja_i + 1) % 5
				elif k in [KEY_ENTER, KEY_SPACE, KEY_E]: escolher_loja()
				elif k == KEY_ESCAPE: loja_aberta = ""
				return
			if k in [KEY_LEFT, KEY_A]: vila_i = (vila_i + 6) % 7
			elif k in [KEY_RIGHT, KEY_D]: vila_i = (vila_i + 1) % 7
			elif k in [KEY_UP, KEY_W]: vila_i = maxi(0, vila_i - 4)
			elif k in [KEY_DOWN, KEY_S]: vila_i = mini(6, vila_i + 4)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]: escolher_vila()
		"jogo":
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
			elif k == KEY_E: usar_pocao_mana()

func botao_gamepad(b: int) -> void:
	if estado == "jogo":
		match b:
			JOY_BUTTON_A: atacar()
			JOY_BUTTON_X: usar_giro()
			JOY_BUTTON_Y: trocar_plano()
			JOY_BUTTON_B: rolar()
			JOY_BUTTON_LEFT_SHOULDER: usar_pocao_vida()
			JOY_BUTTON_RIGHT_SHOULDER: usar_corte()
			JOY_BUTTON_START: abrir_pausa()
	elif estado == "vila" and b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		var mapa := {JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN}
		tecla_pressionada(_tecla_fake(mapa[b]))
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
	estado = estado_antes_pausa if estado_antes_pausa in ["pausa", "vila"] else "vila"

func abrir_pausa() -> void:
	if estado == "jogo":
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
			aviso_t = 0.0; aviso_fila.clear()
			entrar_vila()
	if pausa_i in [1, 2]:
		estado_antes_pausa = "pausa"

# ---------- vila: imagem de fundo + placas (sem NPCs, ordem do Fabrício) ----------
func entrar_vila() -> void:
	estado = "vila"
	fase_id = -1
	portal_transicao_t = -1.0
	portal_abertura_t = -1.0
	plano_cinzas = false
	inimigos.clear(); projeteis.clear(); chefe = {}
	dialogo = {}; loja_aberta = ""; npcs = []; animais = []
	hp = hp_max(); mp = mp_max()
	objetivo = ""
	aviso_t = 0.0
	vila_i = 0
	tocar_musica("vila")
	salvar_progresso()

func vila_itens() -> Array:
	# a vila E o menu inicial (ordem do Fabricio): 7 placas sem icone
	return ["Fases", "Novo Jogo", "Loja", "Ferreiro", "Ajustes", "Como Jogar", "Sair"]

func rect_vila_item(i: int, tela: Vector2) -> Rect2:
	# duas fileiras na parte de baixo: 4 + 3, sem cobrir a fonte inteira
	var larg := minf(440.0, (tela.x - 200.0) / 4.0 - 18.0)
	var alt := 84.0
	if i < 4:
		var total := 4.0 * larg + 3.0 * 18.0
		return Rect2(tela.x / 2.0 - total / 2.0 + i * (larg + 18.0), tela.y - 204.0, larg, alt)
	var total2 := 3.0 * larg + 2.0 * 18.0
	return Rect2(tela.x / 2.0 - total2 / 2.0 + (i - 4) * (larg + 18.0), tela.y - 106.0, larg, alt)

func tem_progresso() -> bool:
	if fases_liberadas > 1 or nivel > 1:
		return true
	for e in estrelas:
		if e > 0:
			return true
	return false

func rect_confirmar_item(i: int, tela: Vector2) -> Rect2:
	return Rect2(tela.x / 2.0 - 470.0 + i * 490.0, tela.y * 0.56, 450, 88)

func escolher_confirmar() -> void:
	sfx("clique")
	confirmar_novo = false
	if confirmar_i == 0:
		novo_jogo()

func escolher_vila() -> void:
	sfx("clique")
	match vila_i:
		0:
			estado = "fases"
			var prox_v := proxima_fase_jogavel()
			fases_i = prox_v if prox_v >= 0 else mini(fases_liberadas - 1, 11)
		1:
			if tem_save and tem_progresso():
				confirmar_novo = true
				confirmar_i = 1 # padrao seguro: NAO
			else:
				novo_jogo()
		2:
			loja_aberta = "geral"; loja_i = 0
		3:
			loja_aberta = "ferreiro"; loja_i = 0
		4:
			estado_antes_pausa = "vila"; ajustes_i = 0; estado = "ajustes"
		5:
			estado_antes_pausa = "vila"; estado = "comojogar"
		6:
			sair_pedido = true
			if teste_modo == "":
				get_tree().quit()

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
	# 4 colunas (Atos 1-4), 3 fases empilhadas por ato, 12 cards jogaveis
	var margem := 64.0
	var larg := (tela.x - margem * 2.0 - 3.0 * 24.0) / 4.0
	var col := i / 3
	var linha := i % 3
	var y0 := tela.y * 0.275
	var alt := (tela.y * 0.665) / 3.0 - 14.0
	return Rect2(margem + col * (larg + 24.0), y0 + linha * (alt + 14.0), larg, alt)

func proxima_fase_jogavel() -> int:
	# primeira fase liberada ainda sem estrela: e a "seguinte" da sequencia
	for i in 12:
		if i < fases_liberadas and estrelas[i] == 0:
			return i
	return -1

func rect_fases_voltar(tela: Vector2) -> Rect2:
	return Rect2(40, 34, 252, 72)

func escolher_fase() -> void:
	sfx("clique")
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
	pos = Vector2(400, 140)
	camera_x = 0.0
	facing = 1
	plano_cinzas = false
	hp = hp_max(); mp = mp_max()
	combo = 0; combo_t = 0.0
	queda_t = -1.0; morte_t = -1.0; vel = Vector2.ZERO; lunge_vel = 0.0
	fase_tempo = 0.0; fase_moedas = 0
	inimigos.clear(); projeteis.clear(); particulas.clear(); numeros.clear(); chefe = {}
	portal_x = mundo_largura - 520.0
	portal_aberto = false
	portal_transicao_t = -1.0
	portal_abertura_t = -1.0
	onda_atual = 0
	match id:
		0:
			objetivo = "DERROTE AS ONDAS E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["saqueador", "luz"]]},
				{"x": 2100.0, "lista": [["saqueador", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3300.0, "lista": [["lobo", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["planta", "luz"]]},
				{"x": 4400.0, "lista": [["gargula", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"]]},
			]
		1:
			objetivo = "AS CINZAS VAZAM PARA A TRILHA. USE A BÚSSOLA PARA TROCAR DE PLANO"
			ondas = [
				{"x": 900.0, "lista": [["lobo", "luz"], ["lobo", "cinzas"], ["arqueiro", "luz"]]},
				{"x": 2200.0, "lista": [["escaravelho", "luz"], ["saqueador", "cinzas"], ["aparicao", "cinzas"], ["planta", "cinzas"]]},
				{"x": 3500.0, "lista": [["pedra", "luz"], ["fogo", "cinzas"], ["arqueiro", "cinzas"]]},
				{"x": 4700.0, "lista": [["gargula", "cinzas"], ["lobo", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"]]},
			]
		2:
			objetivo = "DERROTE A VIGÍLIA DE PEDRA"
			ondas = []
			criar_chefe("vigilia")
		3:
			objetivo = "SUBA A TRILHA ATÉ A TORRE E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["lobo", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"]]},
				{"x": 2200.0, "lista": [["lobo", "luz"], ["lobo", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 3500.0, "lista": [["arqueiro", "luz"], ["arqueiro", "luz"], ["gargula", "cinzas"]]},
				{"x": 4600.0, "lista": [["lobo", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["gargula", "cinzas"]]},
			]
		4:
			objetivo = "A CACHOEIRA GUARDA AS CINZAS. TROQUE DE PLANO PARA AVANÇAR"
			ondas = [
				{"x": 900.0, "lista": [["arqueiro", "luz"], ["lobo", "luz"], ["fogo", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 2300.0, "lista": [["gargula", "cinzas"], ["lobo", "luz"], ["arqueiro", "luz"]]},
				{"x": 3700.0, "lista": [["aparicao", "cinzas"], ["aparicao", "cinzas"], ["lobo", "luz"], ["arqueiro", "luz"]]},
				{"x": 4900.0, "lista": [["gargula", "cinzas"], ["fogo", "cinzas"], ["lobo", "luz"], ["lobo", "luz"]]},
			]
		5:
			objetivo = "DERROTE A GÁRGULA ANCIÃ"
			ondas = []
			criar_chefe("gargula_ancia")
		6:
			objetivo = "ATRAVESSE O PÁTIO DAS RUÍNAS E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["saqueador", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"]]},
				{"x": 2300.0, "lista": [["pedra", "luz"], ["fogo", "cinzas"], ["arqueiro", "luz"]]},
				{"x": 3700.0, "lista": [["saqueador", "luz"], ["saqueador", "luz"], ["gargula", "cinzas"], ["planta", "cinzas"]]},
				{"x": 4800.0, "lista": [["pedra", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["escaravelho", "luz"]]},
			]
		7:
			objetivo = "SUBA A ESCADARIA DO PALÁCIO. O OUTRO PLANO GUARDA O CAMINHO"
			ondas = [
				{"x": 900.0, "lista": [["pedra", "luz"], ["arqueiro", "luz"], ["gargula", "cinzas"]]},
				{"x": 2400.0, "lista": [["saqueador", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 3900.0, "lista": [["pedra", "luz"], ["planta", "luz"], ["gargula", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 5100.0, "lista": [["pedra", "luz"], ["saqueador", "luz"], ["fogo", "cinzas"], ["gargula", "cinzas"]]},
			]
		8:
			objetivo = "DERROTE O SOLDADO DE PEDRA RACHADO"
			ondas = []
			criar_chefe("pedra_gigante")
		9:
			objetivo = "ATRAVESSE A MARGEM DO LAGO E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"]]},
				{"x": 2300.0, "lista": [["arqueiro", "luz"], ["geleia", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 3700.0, "lista": [["geleia", "luz"], ["arqueiro", "luz"], ["arqueiro", "luz"], ["aparicao", "cinzas"]]},
				{"x": 4800.0, "lista": [["geleia", "luz"], ["geleia", "cinzas"], ["fogo", "cinzas"], ["aparicao", "cinzas"]]},
			]
		10:
			objetivo = "CRUZE O CÂNION. NAS CINZAS, A AREIA GUARDA PLANTAS E APARIÇÕES"
			ondas = [
				{"x": 900.0, "lista": [["escaravelho", "luz"], ["saqueador", "luz"], ["planta", "cinzas"]]},
				{"x": 2400.0, "lista": [["escaravelho", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["saqueador", "luz"]]},
				{"x": 3900.0, "lista": [["saqueador", "luz"], ["saqueador", "luz"], ["planta", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 5100.0, "lista": [["escaravelho", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["planta", "cinzas"]]},
			]
		11:
			objetivo = "DERROTE MALAKHOR, O ARQUITETO DAS FENDAS"
			ondas = []
			criar_chefe("malakhor")
	tocar_musica(FASES[id].musica)

func criar_chefe(tipo: String) -> void:
	var cfg: Dictionary = {
		"vigilia": {"nome": "Vigília de Pedra, Guardião da Terra", "hp": 620.0, "tex": "pedra", "altura": 430.0,
			"dano": 24.0, "onda": 18.0, "xp": 160, "moedas": 180, "invoca": "geleia", "invoca2": "fogo",
			"aviso2": "A Vigília arrasta a luta para o Vale das Cinzas!"},
		"gargula_ancia": {"nome": "Gárgula Anciã, Vigia da Torre", "hp": 920.0, "tex": "gargula", "altura": 478.0,
			"dano": 27.0, "onda": 21.0, "xp": 270, "moedas": 310, "invoca": "geleia", "invoca2": "geleia",
			"aviso2": "A Gárgula Anciã mergulha no Vale das Cinzas!"},
		"pedra_gigante": {"nome": "Soldado de Pedra Rachado, Guarda do Palácio", "hp": 1320.0, "tex": "pedra", "altura": 528.0,
			"dano": 33.0, "onda": 25.0, "xp": 400, "moedas": 470, "invoca": "saqueador", "invoca2": "saqueador",
			"aviso2": "O Soldado Rachado arrasta a luta para o Vale das Cinzas!"},
		"malakhor": {"nome": "Malakhor, o Arquiteto das Fendas", "hp": 1750.0, "tex": "malakhor", "altura": 545.0,
			"dano": 36.0, "onda": 28.0, "xp": 650, "moedas": 800, "invoca": "aparicao", "invoca2": "fogo",
			"aviso2": "Forma das Cinzas! Malakhor arrasta você para o Vale das Cinzas!"},
	}[tipo]
	chefe = {"tipo": tipo, "nome": cfg.nome, "x": 2150.0, "lane": 140.0,
		"hp": cfg.hp, "hp_max": cfg.hp, "estado": "perseguir", "t": 0.0, "cd": 2.0,
		"padrao": 0, "fase2": false, "dir": -1, "flash": 0.0, "morto": false, "vx": 0.0,
		"tex": cfg.tex, "altura": cfg.altura, "dano": cfg.dano, "onda": cfg.onda,
		"xp": cfg.xp, "moedas": cfg.moedas, "invoca": cfg.invoca, "invoca2": cfg.invoca2, "aviso2": cfg.aviso2}

# ---------- combate ----------
func atacar() -> void:
	if estado != "jogo" or ataque_cd > 0.0 or rolar_t >= 0.0:
		return
	combo_passo = combo_passo % 3 + 1
	ataque_t = 0.0
	ataque_cd = 0.25 if combo_passo < 3 else 0.37 # cancela no golpe seguinte
	# magnetismo suave: mira e avanca ate o inimigo mais proximo do plano
	var alvo_dx := 0.0
	var melhor := 460.0
	for e in inimigos:
		if e.morto or e.plano != ("cinzas" if plano_cinzas else "luz"):
			continue
		var dxa: float = e.x - pos.x
		if absf(dxa) < melhor and absf(e.lane - pos.y) < 115.0:
			melhor = absf(dxa); alvo_dx = dxa
	if chefe.size() > 0 and not chefe.morto and absf(chefe.x - pos.x) < melhor and absf(chefe.lane - pos.y) < 130.0:
		alvo_dx = chefe.x - pos.x
	if alvo_dx != 0.0:
		facing = int(signf(alvo_dx))
		var passo: float = clampf(absf(alvo_dx) - 145.0, 40.0, 190.0)
		lunge_vel = facing * (560.0 + passo * 1.6)
	else:
		lunge_vel = facing * 520.0
	combo_t = 3.2 # janela generosa renova a cada golpe
	sfx("espada", 0.95 + combo_passo * 0.09)
	var critico := randf() < 0.16
	var dano: float = dano_base() * [0.0, 1.0, 1.15, 1.65][combo_passo] * (1.85 if critico else 1.0)
	ultimo_critico = critico
	var acertou := false
	for e in inimigos:
		if e.morto or e.plano != ("cinzas" if plano_cinzas else "luz"):
			continue
		var dx: float = e.x - pos.x
		if signf(dx) == facing and absf(dx) < 215.0 and absf(e.lane - pos.y) < 78.0:
			ferir_inimigo(e, dano, facing * (230.0 if combo_passo == 3 else 80.0))
			acertou = true
	if chefe.size() > 0 and not chefe.morto:
		var dx2: float = chefe.x - pos.x
		if signf(dx2) == facing and absf(dx2) < 280.0 and absf(chefe.lane - pos.y) < 95.0:
			ferir_chefe(dano)
			acertou = true
	if acertou:
		combo += 1
		combo_t = 3.2
		mp = minf(mp_max(), mp + 2.0)
		hitstop_t = 0.07 if combo_passo == 3 or ultimo_critico else 0.045
		if combo_passo == 3 or ultimo_critico:
			tremer_t = maxf(tremer_t, 0.22)

func ferir_inimigo(e: Dictionary, dano: float, empurrao: float) -> void:
	e.hp -= dano
	e.flash = 0.16
	e.estado = "dano"
	e.t = 0.0
	e.x += empurrao * INIMIGOS[e.tipo].knock
	if absf(empurrao) > 120.0:
		e.salto_h = 88.0 # levantado pelo golpe, cai de volta na lane
	var texto_dano := ("CRÍTICO " + str(int(dano))) if ultimo_critico else str(int(dano))
	numeros.append({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura, "texto": texto_dano, "t": 0.0, "cor": Color(1, 0.62, 0.25) if ultimo_critico else Color(1, 0.92, 0.55), "dx": randf_range(-46.0, 46.0), "tam": 70 if ultimo_critico else 58})
	sfx("dano", randf_range(0.95, 1.1))
	for i in 6:
		particulas.append({"x": e.x, "lane": e.lane, "h": INIMIGOS[e.tipo].altura * 0.6, "vx": randf_range(-130, 130), "vy": randf_range(-190, -40), "t": 0.0, "vida": 0.45, "cor": Color(1, 0.85, 0.4), "tam": randf_range(3, 7)})
	if e.hp <= 0.0 and not e.morto:
		e.morto = true
		e.estado = "morto"
		e.t = 0.0
		ganhar_xp(e.xp)
		spawn_recompensas(e.x, e.lane)
		var m: int = e.moedas
		moedas += m
		fase_moedas += m
		numeros.append({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura + 46, "texto": "+" + str(m) + " moedas", "t": 0.0, "cor": Color(1, 0.8, 0.3), "dx": 70.0, "tam": 44})
		sfx("explosao-pedra", 1.2)

func ferir_chefe(dano: float) -> void:
	chefe.hp -= dano
	chefe.flash = 0.14
	numeros.append({"x": chefe.x, "lane": chefe.lane, "altura": chefe.altura, "texto": str(int(dano)), "t": 0.0, "cor": Color(1, 0.92, 0.55), "dx": randf_range(-46.0, 46.0), "tam": 58})
	sfx("dano", 0.8)
	if chefe.hp <= chefe.hp_max * 0.5 and not chefe.fase2:
		chefe.fase2 = true
		plano_cinzas = true
		fenda_fx_t = 0.0
		chefe.estado = "recuperar"
		chefe.t = 0.0
		chefe.cd = 1.2
		mostrar_aviso(chefe.aviso2)
		sfx("fenda")
		tremer_t = 0.5
	if chefe.hp <= 0.0 and not chefe.morto:
		chefe.morto = true
		chefe.estado = "morto"
		chefe.t = 0.0
		ganhar_xp(chefe.xp)
		moedas += chefe.moedas
		fase_moedas += chefe.moedas
		portal_aberto = true
		portal_abertura_t = 0.0
		objetivo = "ENTRE NO PORTAL E VOLTE PARA CASA" if chefe.tipo == "malakhor" else "ENTRE NO PORTAL"
		sfx("vitoria")
		tremer_t = 0.7

func spawn_recompensas(wx: float, lane: float) -> void:
	var tela := get_viewport_rect().size
	var origem := Vector2(tela_x(wx), tela_y(lane, tela) - 150.0)
	for i in 3:
		recompensas_fx.append({"pos": origem + Vector2(randf_range(-40, 40), randf_range(-30, 20)), "alvo": Vector2(215, 232), "t": -i * 0.07, "tipo": "moeda"})
	for i in 2:
		recompensas_fx.append({"pos": origem + Vector2(randf_range(-40, 40), randf_range(-40, 10)), "alvo": Vector2(300, 180), "t": -0.05 - i * 0.08, "tipo": "exp"})

func atualizar_recompensas(delta: float) -> void:
	for r in recompensas_fx:
		r.t += delta
		if r.t > 0.0:
			r.pos = r.pos.move_toward(r.alvo, (420.0 + r.t * 1500.0) * delta)
	recompensas_fx = recompensas_fx.filter(func(r): return r.t < 0.0 or r.pos.distance_to(r.alvo) > 24.0)

func ganhar_xp(qtd: int) -> void:
	xp += qtd
	numeros.append({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "EXP +" + str(qtd), "t": 0.0, "cor": Color(0.65, 0.9, 1), "dx": -80.0, "tam": 46})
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
	habilidade_tipo = "giro"
	ataque_t = -1.0
	lunge_vel = facing * 640.0 # giro avancando
	sfx("espada", 0.75)
	tremer_t = maxf(tremer_t, 0.18)
	var acertou_giro := false
	for e in inimigos:
		if e.morto or e.plano != ("cinzas" if plano_cinzas else "luz"):
			continue
		if absf(e.x - pos.x) < 300.0 and absf(e.lane - pos.y) < 105.0:
			ferir_inimigo(e, dano_base() * 1.9, signf(e.x - pos.x) * 260.0)
			combo += 1
			acertou_giro = true
	if chefe.size() > 0 and not chefe.morto and absf(chefe.x - pos.x) < 360.0 and absf(chefe.lane - pos.y) < 120.0:
		ferir_chefe(dano_base() * 1.9)
		combo += 1
		acertou_giro = true
	if acertou_giro:
		hitstop_t = maxf(hitstop_t, 0.05)
	combo_t = 3.2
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
	habilidade_tipo = "corte"
	sfx("fenda", 1.25)
	ataque_t = -1.0
	lunge_vel = facing * 420.0
	projeteis.append({"x": pos.x + facing * 90.0, "lane": pos.y, "h": 140.0, "vx": facing * 1050.0, "dano": dano_base() * 2.4, "do_jogador": true, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "corte", "t": 0.0, "atingidos": []})

func trocar_plano() -> void:
	if estado != "jogo" or fenda_cd > 0.0:
		return
	plano_cinzas = not plano_cinzas
	fenda_cd = 1.1
	fenda_fx_t = 0.0
	sfx("fenda")
	mostrar_aviso_plano("Vale das Cinzas" if plano_cinzas else "Reino da Luz")
	for i in 18:
		particulas.append({"x": pos.x + randf_range(-90, 90), "lane": pos.y + randf_range(-30, 30), "h": randf_range(20, 240), "vx": randf_range(-50, 50), "vy": randf_range(-160, -50), "t": 0.0, "vida": 0.55, "cor": Color(0.72, 0.5, 1) if plano_cinzas else Color(1, 0.85, 0.45), "tam": randf_range(3, 7)})

func rolar() -> void:
	if estado != "jogo" or rolar_t >= 0.0:
		return
	var v := vetor_entrada()
	rolar_dir = int(signf(v.x)) if absf(v.x) > 0.2 else facing
	facing = rolar_dir
	rolar_t = 0.0
	ataque_t = -1.0 # rolar cancela o golpe, sem trava de estado
	lunge_vel = 0.0
	invencivel_t = maxf(invencivel_t, 0.42)
	sfx("passo", 1.3)

func usar_pocao_vida() -> void:
	if estado != "jogo":
		return
	if pocoes_vida <= 0:
		mostrar_aviso("Sem poções de vida. Compre na loja da vila.")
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
		mostrar_aviso("Sem poções de mana. Compre na loja da vila.")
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
	if morte_t >= 0.0:
		return
	hp -= dano
	dano_flash_t = 0.3
	combo = 0
	combo_t = 0.0
	if hp > 0.0 and dano >= 24.0 and queda_t < 0.0:
		# golpe forte: cai, bate no chao e levanta (folha dano/morte dele)
		queda_t = 0.0
		invencivel_t = 1.35
		ataque_t = -1.0
		vel = Vector2(signf(pos.x - de_x) * 260.0, 0)
	else:
		invencivel_t = 0.85
		pos.x = clampf(pos.x + signf(pos.x - de_x) * 70.0, 120.0, mundo_largura - 120.0)
	tremer_t = maxf(tremer_t, 0.3)
	sfx("dano", 0.7)
	numeros.append({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "-" + str(int(dano)), "t": 0.0, "cor": Color(1, 0.45, 0.4)})
	if hp <= 0.0:
		hp = 0.0
		# sequencia inteira da queda ate o caido final, depois a derrota
		morte_t = 0.0
		queda_t = -1.0
		invencivel_t = 99.0
		ataque_t = -1.0
		vel = Vector2(signf(pos.x - de_x) * 220.0, 0)
		sfx("gameover")

func criar_inimigo(tipo: String, plano: String, x: float, lane: float) -> void:
	var d: Dictionary = INIMIGOS[tipo]
	var mult: float = FASES[fase_id].mult if fase_id >= 0 else 1.0
	inimigos.append({"tipo": tipo, "plano": plano, "x": x, "lane": lane, "hp": d.hp * mult, "hp_max": d.hp * mult,
		"dano": d.dano * (0.85 + mult * 0.22), "xp": int(d.xp * mult), "moedas": int(d.moedas * mult),
		"estado": "perseguir", "t": randf_range(0.0, 0.4), "cd": randf_range(0.4, 1.1), "dir": -1,
		"flash": 0.0, "morto": false, "vx": 0.0, "salto_h": 0.0, "lado": 1 if randf() < 0.5 else -1})

func x_spawn_seguro(x_desejado: float) -> float:
	# garante nascimento fora da vista (nunca atras de joystick/botoes):
	# se o ponto cai na tela, empurra para fora pelo lado mais perto;
	# se a borda do mundo impede, usa o outro lado
	var tela := get_viewport_rect().size
	var sx := tela_x(x_desejado)
	if sx < -220.0 or sx > tela.x + 220.0:
		return clampf(x_desejado, 240.0, mundo_largura - 240.0)
	var lado := 1.0 if sx >= tela.x / 2.0 else -1.0
	for tentativa in 2:
		var candidato: float = camera_x - 320.0 if lado < 0.0 else camera_x + tela.x + 320.0
		candidato = clampf(candidato, 240.0, mundo_largura - 240.0)
		var csx := tela_x(candidato)
		if csx < -160.0 or csx > tela.x + 160.0:
			return candidato
		lado = -lado
	return clampf(x_desejado, 240.0, mundo_largura - 240.0)

func disparar_onda(i: int) -> void:
	var onda: Dictionary = ondas[i]
	var n := 0
	for item in onda.lista:
		# nasce fora da vista (nunca atras do joystick nem dos botoes);
		# a seta na borda avisa de onde ele vem
		var lado := 1 if n % 2 == 0 else -1
		var dist := randf_range(1420.0, 1640.0)
		var sx := x_spawn_seguro(pos.x + lado * dist)
		criar_inimigo(item[0], item[1], sx, clampf(pos.y + randf_range(-95.0, 95.0), 25.0, LANE_MAX - 25.0))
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
	if portal_transicao_t >= 0.0 or estado != "jogo":
		return
	var est := 1
	if hp > hp_max() * 0.55: est += 1
	if fase_tempo < 240.0 + (fase_id / 3) * 70.0: est += 1
	estrelas[fase_id] = maxi(estrelas[fase_id], est)
	fases_liberadas = maxi(fases_liberadas, mini(12, fase_id + 2))
	# recompensa do portal (sem bau): bonus cresce por ato
	var bonus := 40 + (fase_id / 3) * 35
	moedas += bonus
	fase_moedas += bonus
	resultado = {"vitoria": true, "estrelas": est, "tempo": fase_tempo, "moedas": fase_moedas, "fase": fase_id, "bonus": bonus, "final": fase_id == 11}
	resultado_i = 0
	# desbloqueio/estrelas salvos ja ao entrar no portal, antes do resultado;
	# a tela de resultado vem depois do efeito da bussola
	salvar_progresso()
	portal_transicao_t = 0.0
	fenda_fx_t = 0.0
	vel = Vector2.ZERO
	sfx("fenda", 0.9)

func resultado_itens() -> Array:
	# vitoria com fase seguinte: PROXIMA FASE em destaque, sem cacar card
	if resultado.get("vitoria", false) and int(resultado.get("fase", 11)) < 11:
		return ["Próxima fase", "Fases", "Voltar à vila"]
	return ["Voltar à vila", "Fases"]

func escolher_resultado(i: int) -> void:
	sfx("clique")
	var itens := resultado_itens()
	if i < 0 or i >= itens.size():
		return
	match itens[i]:
		"Próxima fase":
			iniciar_fase(int(resultado.get("fase", 0)) + 1)
		"Fases":
			estado = "fases"
			var prox := proxima_fase_jogavel()
			fases_i = prox if prox >= 0 else mini(fases_liberadas - 1, 11)
		_:
			entrar_vila()

# ---------- atualizacao ----------
func _process(delta: float) -> void:
	tempo += delta
	if aviso_t > 0.0:
		aviso_t -= delta
		if aviso_t <= 0.0 and aviso_fila.size() > 0:
			aviso = aviso_fila.pop_front()
			aviso_t = 2.4
	if plano_aviso_t > 0.0: plano_aviso_t -= delta
	if tremer_t > 0.0: tremer_t -= delta
	if estado == "jogo" and not shot_congelado:
		if hitstop_t > 0.0:
			hitstop_t -= delta # impacto congela o mundo por 40-70ms
		else:
			atualizar_mundo(delta)
	atualizar_recompensas(delta)
	if shot_nome != "":
		shot_frames += 1
		if shot_frames == 14:
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://shots/" + shot_nome + ".png")
			print("SHOT ", shot_nome, " ", img.get_size())
			get_tree().quit()
	queue_redraw()

func atualizar_mundo(delta: float) -> void:
	if portal_transicao_t >= 0.0:
		portal_transicao_t += delta
		atualizar_efeitos(delta)
		if portal_transicao_t > 0.85:
			portal_transicao_t = -1.0
			estado = "resultado"
			sfx("vitoria")
		return
	ataque_cd = maxf(0.0, ataque_cd - delta)
	giro_cd = maxf(0.0, giro_cd - delta)
	corte_cd = maxf(0.0, corte_cd - delta)
	fenda_cd = maxf(0.0, fenda_cd - delta)
	invencivel_t = maxf(0.0, invencivel_t - delta)
	dano_flash_t = maxf(0.0, dano_flash_t - delta)
	if portal_abertura_t >= 0.0:
		portal_abertura_t += delta
		if portal_abertura_t > 1.15: portal_abertura_t = -1.0
	if fenda_fx_t >= 0.0:
		fenda_fx_t += delta
		if fenda_fx_t > 0.72: fenda_fx_t = -1.0
	if ataque_t >= 0.0:
		ataque_t += delta
		if ataque_t > (0.46 if combo_passo == 3 else 0.3): ataque_t = -1.0
	if habilidade_t >= 0.0:
		habilidade_t += delta
		if habilidade_t > (0.62 if habilidade_tipo == "giro" else 0.42): habilidade_t = -1.0
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			combo = 0
			combo_passo = 0
	if estado == "jogo":
		fase_tempo += delta
		mp = minf(mp_max(), mp + delta * 1.6)
	if morte_t >= 0.0:
		morte_t += delta
		pos.x = clampf(pos.x + vel.x * delta, 350.0, mundo_largura - 180.0)
		vel.x = move_toward(vel.x, 0.0, 700.0 * delta)
		atualizar_efeitos(delta)
		if morte_t > 1.85:
			morte_t = -1.0
			resultado = {"vitoria": false, "estrelas": 0, "tempo": fase_tempo, "moedas": fase_moedas, "fase": fase_id}
			resultado_i = 0
			estado = "resultado"
		return
	if queda_t >= 0.0:
		queda_t += delta
		pos.x = clampf(pos.x + vel.x * delta, 350.0, mundo_largura - 180.0)
		vel.x = move_toward(vel.x, 0.0, 900.0 * delta)
		if queda_t > 0.95:
			queda_t = -1.0
	# movimento fluido: aceleracao rapida, freada suave, diagonal normalizada
	var v := vetor_entrada() if loja_aberta == "" and queda_t < 0.0 else Vector2.ZERO
	if rolar_t >= 0.0:
		rolar_t += delta
		pos.x += rolar_dir * 830.0 * delta
		vel = Vector2(rolar_dir * 830.0, 0)
		if rolar_t > 0.36:
			rolar_t = -1.0
			vel = Vector2(rolar_dir * 380.0, 0) # sai do rolamento correndo
	else:
		var alvo_vel := Vector2(v.x * 465.0, v.y * 295.0)
		var taxa := 2900.0 if v.length() > 0.15 else 2100.0
		vel = vel.move_toward(alvo_vel, taxa * delta)
		pos += vel * delta
		if absf(v.x) > 0.15:
			facing = int(signf(v.x))
		anim_t += vel.length() * delta # ciclo casado com a velocidade real
	andando = vel.length() > 45.0 and rolar_t < 0.0
	if andando and absf(vel.x) > 270.0 and fposmod(tempo, 0.1) < delta:
		# poeira do chao levantando atras das botas
		particulas.append({"x": pos.x - signf(vel.x) * 34.0, "lane": pos.y + randf_range(-6.0, 6.0), "h": 8.0, "vx": -vel.x * 0.16, "vy": randf_range(-46.0, -18.0), "t": 0.0, "vida": 0.42, "cor": Color(0.82, 0.70, 0.52, 0.8), "tam": randf_range(5.0, 9.0)})
	if lunge_vel != 0.0:
		pos.x += lunge_vel * delta
		lunge_vel = move_toward(lunge_vel, 0.0, 2400.0 * delta)
	pos.x = clampf(pos.x, 350.0, mundo_largura - 180.0)
	pos.y = clampf(pos.y, 18.0, LANE_MAX)
	var tela := get_viewport_rect().size
	# zona morta ampla: o Lior anda pela tela e a camera so acompanha
	# quando ele chega perto das bordas (nada de boneco preso no centro)
	var alvo_cam := camera_x
	if pos.x - camera_x > tela.x * 0.62:
		alvo_cam = pos.x - tela.x * 0.62
	elif pos.x - camera_x < tela.x * 0.30:
		alvo_cam = pos.x - tela.x * 0.30
	if pos.x > portal_x - 1050.0:
		# chegando no portal: camera garante portal + Lior fora dos botoes
		alvo_cam = maxf(alvo_cam, portal_x - (tela.x - 860.0))
	alvo_cam = clampf(alvo_cam, 0.0, maxf(0.0, mundo_largura - tela.x + 240.0))
	camera_x = lerpf(camera_x, alvo_cam, 1.0 - exp(-7.0 * delta))
	if absf(alvo_cam - camera_x) < 0.6:
		camera_x = alvo_cam
	# ondas
	if onda_atual < ondas.size() and pos.x >= ondas[onda_atual].x:
		disparar_onda(onda_atual)
		onda_atual += 1
	if ondas.size() > 0 and onda_atual >= ondas.size() and vivos_no_plano() == 0 and not portal_aberto:
		portal_aberto = true
		portal_abertura_t = 0.0
		objetivo = "PORTAL ABERTO! SIGA ATÉ O FIM DA FASE"
		mostrar_aviso("Portal aberto!")
		sfx("vitoria", 1.1)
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
		if e.estado != "atacar":
			e.salto_h = maxf(0.0, e.salto_h - 300.0 * delta)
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
						ferir_jogador(e.dano, e.x)
						e.estado = "recuperar"; e.t = 0.0; e.salto_h = 0.0
				if e.t > 0.42:
					e.estado = "recuperar"; e.t = 0.0; e.salto_h = 0.0
			"recuperar":
				if e.t >= d.rec:
					e.estado = "perseguir"; e.t = 0.0; e.cd = randf_range(0.5, 1.2)
					if d.tipo == "comum":
						e.x -= e.dir * 55.0 # recua um passo apos atacar
			_: # perseguir / cercar
				var tela_e := get_viewport_rect().size
				if usar_touch and d.tipo != "fixo" and d.tipo != "atirador":
					# lado de cerco que cairia atras dos botoes/joystick troca
					if tela_x(pos.x + 128.0) > tela_e.x - 640.0:
						e.lado = -1
					elif tela_x(pos.x - 128.0) < 400.0:
						e.lado = 1
				var alvo_x := pos.x
				if d.tipo == "atirador":
					alvo_x = pos.x - e.dir * 620.0
					if usar_touch:
						alvo_x = clampf(alvo_x, camera_x + 400.0, camera_x + tela_e.x - 640.0)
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
			projeteis.append({"x": e.x + e.dir * 60.0, "lane": e.lane, "h": d.altura * 0.62, "vx": e.dir * (640.0 if e.tipo == "arqueiro" else 470.0), "dano": e.dano, "do_jogador": false, "plano": e.plano, "tipo": "flecha" if e.tipo == "arqueiro" else "fogo", "t": 0.0})
		"investida", "salto", "mergulho":
			e.vx = e.dir * (760.0 if e.tipo == "lobo" else 560.0)
			sfx("passo", 0.8)
		"elite":
			if absf(pos.x - e.x) < 300.0 and absf(pos.y - e.lane) < 85.0:
				ferir_jogador(e.dano, e.x)
			projeteis.append({"x": e.x + e.dir * 80.0, "lane": e.lane, "h": 26.0, "vx": e.dir * 520.0, "dano": e.dano * 0.8, "do_jogador": false, "plano": e.plano, "tipo": "onda", "t": 0.0})
			sfx("explosao-pedra", 0.9)
		_:
			if absf(pos.x - e.x) < d.alcance + 45.0 and absf(pos.y - e.lane) < 78.0:
				ferir_jogador(e.dano, e.x)
			sfx("espada", 0.65)

func atualizar_projeteis(delta: float) -> void:
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for p in projeteis:
		p.t += delta
		p.x += p.vx * delta
		if p.tipo == "pedra":
			p.vy = p.get("vy", 0.0) + 980.0 * delta
			p.h -= p.vy * delta
			if p.h <= 6.0:
				p.h = 6.0
				if absf(pos.x - p.x) < 105.0 and absf(pos.y - p.lane) < 72.0:
					ferir_jogador(p.dano, p.x)
				tremer_t = maxf(tremer_t, 0.16)
				sfx("explosao-pedra", 0.9)
				p.t = 99.0
		if p.plano != plano_atual:
			continue
		if p.do_jogador:
			# fenda cortante atravessa a fileira inteira, um acerto por inimigo
			for e in inimigos:
				if not e.morto and e.plano == plano_atual and absf(e.x - p.x) < 85.0 and absf(e.lane - p.lane) < 85.0 and not p.atingidos.has(e):
					p.atingidos.append(e)
					ferir_inimigo(e, p.dano, signf(p.vx) * 210.0)
					combo += 1; combo_t = 3.2
					hitstop_t = maxf(hitstop_t, 0.04)
			if chefe.size() > 0 and not chefe.morto and absf(chefe.x - p.x) < 130.0 and absf(chefe.lane - p.lane) < 100.0 and not p.atingidos.has(chefe):
				p.atingidos.append(chefe)
				ferir_chefe(p.dano)
				combo += 1; combo_t = 3.2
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
	var rapidez := (1.45 if chefe.tipo == "malakhor" else 1.35) if chefe.fase2 else 1.0
	match chefe.estado:
		"preparar":
			if chefe.t >= 0.62 / rapidez:
				chefe.estado = "atacar"; chefe.t = 0.0
				match chefe.padrao:
					0: # avanco / mergulho da gargula / golpe de alabarda do Malakhor
						chefe.vx = chefe.dir * (840.0 if chefe.tipo == "gargula_ancia" else (560.0 if chefe.tipo == "malakhor" else 690.0)) * rapidez
						sfx("explosao-pedra", 0.7)
					1:
						if chefe.tipo == "malakhor":
							# succao da fenda: puxa o Lior e invoca pela fenda
							chefe.vx = 0.0
							var tipo_s: String = chefe.invoca2 if chefe.fase2 else chefe.invoca
							var plano_s := "cinzas" if plano_cinzas else "luz"
							criar_inimigo(tipo_s, plano_s, x_spawn_seguro(chefe.x - 420.0), clampf(chefe.lane - 80.0, 25.0, LANE_MAX - 25.0))
							criar_inimigo(tipo_s, plano_s, x_spawn_seguro(chefe.x + 420.0), clampf(chefe.lane + 80.0, 25.0, LANE_MAX - 25.0))
							sfx("fenda", 0.65)
							tremer_t = maxf(tremer_t, 0.3)
						elif chefe.tipo == "gargula_ancia":
							# rajada de pedras em arco na direcao do jogador
							chefe.vx = 0.0
							for i in 3:
								projeteis.append({"x": chefe.x + chefe.dir * 90.0, "lane": clampf(chefe.lane + (i - 1) * 55.0, 20.0, LANE_MAX - 10.0), "h": chefe.altura * 0.78, "vx": chefe.dir * (430.0 + i * 130.0), "vy": -190.0 - i * 60.0, "dano": chefe.onda, "do_jogador": false, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "pedra", "t": 0.0})
							sfx("explosao-pedra", 0.85)
						else: # salto com onda
							chefe.vx = chefe.dir * 430.0
							sfx("passo", 0.6)
					2: # invocacao (Malakhor tambem dispara orbes da fenda)
						if chefe.tipo == "malakhor":
							for i in 3:
								projeteis.append({"x": chefe.x + chefe.dir * 110.0, "lane": clampf(chefe.lane + (i - 1) * 60.0, 20.0, LANE_MAX - 10.0), "h": 210.0 + i * 40.0, "vx": chefe.dir * (500.0 + i * 90.0), "dano": chefe.onda, "do_jogador": false, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "fenda", "t": 0.0})
							sfx("fenda", 1.1)
						var tipo: String = chefe.invoca2 if chefe.fase2 else chefe.invoca
						var plano := "cinzas" if plano_cinzas else "luz"
						criar_inimigo(tipo, plano, x_spawn_seguro(chefe.x - 320.0), clampf(chefe.lane - 70.0, 25.0, LANE_MAX - 25.0))
						criar_inimigo(tipo, plano, x_spawn_seguro(chefe.x + 320.0), clampf(chefe.lane + 70.0, 25.0, LANE_MAX - 25.0))
						sfx("fenda", 0.8)
		"atacar":
			chefe.x += chefe.vx * delta
			chefe.lane += signf(dl) * 90.0 * delta
			if chefe.tipo == "malakhor" and chefe.padrao == 1 and absf(pos.x - chefe.x) < 820.0 and absf(pos.y - chefe.lane) < 150.0:
				pos.x = clampf(pos.x + signf(chefe.x - pos.x) * 300.0 * delta, 350.0, mundo_largura - 180.0)
				if int(tempo * 20.0) % 3 == 0:
					particulas.append({"x": pos.x + randf_range(-70, 70), "lane": pos.y, "h": randf_range(30, 230), "vx": signf(chefe.x - pos.x) * 420.0, "vy": randf_range(-30, 30), "t": 0.0, "vida": 0.35, "cor": Color(0.72, 0.45, 1), "tam": 6.0})
			if chefe.padrao == 1 and chefe.tipo != "gargula_ancia" and chefe.t > 0.5 and chefe.vx != 0.0:
				chefe.vx = 0.0
				tremer_t = 0.45
				sfx("explosao-pedra", 0.6)
				for lado in [-1, 1]:
					projeteis.append({"x": chefe.x + lado * 120.0, "lane": chefe.lane, "h": 24.0, "vx": lado * 560.0, "dano": chefe.onda, "do_jogador": false, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "onda", "t": 0.0})
			var alcance_contato := 245.0 if chefe.tipo == "malakhor" and chefe.padrao == 0 else 165.0
			if absf(chefe.x - pos.x) < alcance_contato and absf(chefe.lane - pos.y) < 95.0:
				ferir_jogador(chefe.dano, chefe.x)
			if chefe.t > (1.05 if chefe.tipo == "malakhor" and chefe.padrao == 1 else 0.72):
				chefe.estado = "recuperar"; chefe.t = 0.0; chefe.vx = 0.0
		"recuperar":
			if chefe.t >= 0.85 / rapidez:
				chefe.estado = "perseguir"; chefe.t = 0.0
				chefe.cd = randf_range(1.1, 1.8) / rapidez
		_:
			if absf(dx) > 240.0:
				chefe.x += signf(dx) * (168.0 if chefe.tipo == "gargula_ancia" else (138.0 if chefe.tipo == "malakhor" else 118.0)) * rapidez * delta
			if absf(dl) > 12.0:
				chefe.lane += signf(dl) * 82.0 * rapidez * delta
			if chefe.cd <= 0.0 and absf(dx) < 980.0:
				chefe.padrao = (chefe.padrao + 1) % 3
				chefe.estado = "preparar"; chefe.t = 0.0
	chefe.x = clampf(chefe.x, 300.0, mundo_largura - 300.0)
	chefe.lane = clampf(chefe.lane, 30.0, LANE_MAX - 10.0)

# ---------- desenho do mundo lateral ----------
# faixa de chao de cada fundo aprovado (fracao da altura da tela onde os
# pes pisam: topo da faixa = fundo do caminho, base = frente do caminho)
const CHAO := {
	"fundo-floresta-luz": [0.741, 0.921],
	"fundo-floresta-cinzas": [0.711, 0.901],
	"fundo-chefe": [0.741, 0.921],
	"fundo-montanha-luz": [0.720, 0.921],
	"fundo-montanha-cinzas": [0.701, 0.866],
	"fundo-ruinas-luz": [0.741, 0.886],
	"fundo-ruinas-cinzas": [0.741, 0.886],
	"fundo-lago-luz": [0.831, 0.921],
	"fundo-lago-cinzas": [0.841, 0.921],
	"fundo-deserto-luz": [0.701, 0.921],
	"fundo-deserto-cinzas": [0.681, 0.921],
}

func nome_fundo_atual() -> String:
	if fase_id >= 0:
		return FASES[fase_id].cinzas if plano_cinzas else FASES[fase_id].luz
	return "fundo-floresta-luz"

func rect_fundo(tela: Vector2) -> Rect2:
	# imagem aprovada COMPLETA em cover de tela cheia, com margem de
	# 5% para parallax leve DENTRO da propria imagem (deslocamento pelo
	# progresso da camera). Sem repetir, sem espelhar, sem fatiar:
	# torre, cachoeira, sol e lua aparecem uma vez so, inteiros.
	var imagem := tex("res://assets/ui/" + nome_fundo_atual() + "-rolante.jpg")
	if imagem == null:
		return Rect2(Vector2.ZERO, tela)
	var escala := maxf(tela.x * 1.05 / float(imagem.get_width()), tela.y * 1.05 / float(imagem.get_height()))
	var larg := float(imagem.get_width()) * escala
	var alt := float(imagem.get_height()) * escala
	var progresso := clampf(camera_x / maxf(1.0, mundo_largura - tela.x), 0.0, 1.0)
	var x := -(larg - tela.x) * progresso
	# ancora vertical 0.42: ceu/sol/topo inteiros, corte maior no
	# primeiro plano de baixo (grama/areia), caminho sob os pes
	var y := (tela.y - alt) * 0.42
	return Rect2(x, y, larg, alt)

func faixa_chao(tela: Vector2) -> Array:
	# faixa de combate derivada da geometria real do fundo em cover:
	# os pes pisam no caminho desenhado em qualquer proporcao de tela
	var nome := nome_fundo_atual()
	var frac: Array = CHAO.get(nome, [0.74, 0.92])
	var r := rect_fundo(tela)
	var topo_faixa := clampf((r.position.y + float(frac[0]) * r.size.y) / tela.y, 0.62, 0.88)
	var base_faixa := clampf((r.position.y + float(frac[1]) * r.size.y) / tela.y, topo_faixa + 0.09, 0.975)
	return [topo_faixa, base_faixa]

func tela_x(wx: float) -> float:
	return wx - camera_x

func tela_y(lane: float, tela: Vector2) -> float:
	var faixa := faixa_chao(tela)
	return tela.y * lerpf(faixa[0], faixa[1], clampf(lane / LANE_MAX, 0.0, 1.0))

func escala_profundidade(lane: float) -> float:
	# fundo da faixa um pouco menor, frente um pouco maior, sem pular
	return lerpf(0.90, 1.10, clampf(lane / LANE_MAX, 0.0, 1.0))

func pseudo(i: int) -> float:
	var x := sin(float(i) * 127.1) * 43758.5453
	return x - floorf(x)

func desenhar_cenario(tela: Vector2) -> void:
	var cinzas := plano_cinzas and estado == "jogo"
	# Fundo aprovado COMPLETO em cover: ceu, sol/lua, topo das arvores,
	# torre/cachoeira/porta uma vez so e caminho, tudo nitido. Parallax
	# e so o deslocamento leve dentro da margem da propria imagem.
	var imagem := tex("res://assets/ui/" + nome_fundo_atual() + "-rolante.jpg")
	if imagem == null:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.16, 0.1, 0.24) if cinzas else Color(0.45, 0.7, 0.92))
		return
	draw_texture_rect(imagem, rect_fundo(tela), false)
	if cinzas and fase_id == 2:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.32, 0.2, 0.52, 0.3))

func hash01(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

func paleta_chao() -> Array:
	# [tras escuro, meio, frente claro, borda, detalhe] por ato, no
	# mesmo tom do fundo aprovado; Cinzas escurece e arroxeia
	var nome := nome_fundo_atual()
	var cores: Array
	if nome.contains("montanha"):
		cores = [Color(0.60, 0.53, 0.40), Color(0.71, 0.64, 0.50), Color(0.82, 0.75, 0.61), Color(0.36, 0.64, 0.32), Color(0.54, 0.55, 0.57)]
	elif nome.contains("ruinas"):
		cores = [Color(0.40, 0.40, 0.46), Color(0.51, 0.51, 0.57), Color(0.62, 0.62, 0.68), Color(0.33, 0.53, 0.30), Color(0.32, 0.32, 0.38)]
	elif nome.contains("lago"):
		cores = [Color(0.64, 0.55, 0.39), Color(0.75, 0.66, 0.48), Color(0.86, 0.77, 0.59), Color(0.38, 0.66, 0.36), Color(0.55, 0.80, 0.90)]
	elif nome.contains("deserto"):
		cores = [Color(0.76, 0.53, 0.29), Color(0.87, 0.65, 0.38), Color(0.95, 0.76, 0.50), Color(0.97, 0.82, 0.57), Color(0.64, 0.42, 0.23)]
	elif nome.contains("chefe"):
		cores = [Color(0.29, 0.26, 0.35), Color(0.37, 0.33, 0.44), Color(0.46, 0.41, 0.53), Color(0.53, 0.43, 0.73), Color(0.23, 0.20, 0.29)]
	else: # floresta: terra do caminho com borda de grama
		cores = [Color(0.53, 0.39, 0.23), Color(0.65, 0.49, 0.30), Color(0.76, 0.60, 0.39), Color(0.28, 0.60, 0.26), Color(0.44, 0.32, 0.19)]
	if plano_cinzas:
		var roxas: Array = []
		for c in cores:
			roxas.append(Color(c.r * 0.58, c.g * 0.52, c.b * 0.82))
		return roxas
	return cores

func elipse_chao(centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		pontos.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pontos, cor)

func desenhar_chao(tela: Vector2) -> void:
	# Chao de verdade sobre a faixa inferior do fundo: a faixa de
	# combate fica SOBRE ele, pes plantados em qualquer profundidade.
	# Rola com a camera (ancorado no mundo), textura sem emenda e sem
	# marco duplicado; perspectiva leve: tras escuro, frente claro.
	if fase_id < 0:
		return
	var cores := paleta_chao()
	var topo := tela_y(0.0, tela) - 16.0
	var altura := tela.y - topo
	for faixa_i in 5:
		var f0 := float(faixa_i) / 5.0
		var cor_faixa: Color = cores[0].lerp(cores[2], f0)
		draw_rect(Rect2(0, topo + altura * f0, tela.x, altura / 5.0 + 2.0), cor_faixa)
	# caminho central mais claro onde a luta acontece
	elipse_chao(Vector2(tela.x * 0.5, tela_y(128.0, tela)), tela.x * 0.62, altura * 0.34, Color(cores[2].r, cores[2].g, cores[2].b, 0.35))
	# textura ancorada no mundo: pedrinhas, manchas e tufos por tile
	var tile := 130.0
	var primeiro := int(floor(camera_x / tile)) - 1
	var ultimo := primeiro + int(tela.x / tile) + 3
	for i in range(primeiro, ultimo):
		var bx := float(i) * tile - camera_x
		for k in 4:
			var h1 := hash01(float(i * 7 + k * 131))
			var h2 := hash01(float(i * 13 + k * 57))
			var px := bx + h1 * tile
			var py := topo + 26.0 + h2 * (altura - 44.0)
			var escala := lerpf(0.55, 1.25, (py - topo) / altura)
			if k == 0:
				# pedrinha com luz em cima
				elipse_chao(Vector2(px, py), 17.0 * escala, 8.0 * escala, cores[4])
				elipse_chao(Vector2(px - 4.0 * escala, py - 3.0 * escala), 9.0 * escala, 4.0 * escala, Color(cores[2].r, cores[2].g, cores[2].b, 0.8))
			elif k == 1:
				elipse_chao(Vector2(px, py), 26.0 * escala, 7.0 * escala, Color(cores[0].r, cores[0].g, cores[0].b, 0.45))
			elif k == 2:
				# tufo na borda de tras / grama curta espalhada
				var cor_tufo: Color = cores[3]
				for lamina in 3:
					var lx := px + float(lamina - 1) * 7.0 * escala
					draw_colored_polygon(PackedVector2Array([
						Vector2(lx - 4.0 * escala, py), Vector2(lx + (hash01(float(i + lamina)) - 0.5) * 8.0, py - 22.0 * escala), Vector2(lx + 4.0 * escala, py)]), cor_tufo)
			else:
				elipse_chao(Vector2(px, py), 10.0 * escala, 4.0 * escala, Color(cores[2].r, cores[2].g, cores[2].b, 0.55))
	# borda superior desenhada: festao de grama/pedra separando do fundo
	var passo := 38.0
	var primeiro_e := int(floor(camera_x / passo)) - 1
	for i in range(primeiro_e, primeiro_e + int(tela.x / passo) + 3):
		var bx := float(i) * passo - camera_x + (hash01(float(i * 7)) - 0.5) * 14.0
		var rx := 20.0 + hash01(float(i * 3)) * 17.0
		var cy := topo + 4.0 + (hash01(float(i * 13)) - 0.5) * 7.0
		elipse_chao(Vector2(bx, cy), rx, rx * 0.52, cores[3].darkened(0.08))
		elipse_chao(Vector2(bx - rx * 0.28, cy - rx * 0.2), rx * 0.42, rx * 0.22, Color(cores[3].r * 1.28, cores[3].g * 1.28, cores[3].b * 1.28, 0.8))
	draw_rect(Rect2(0, topo + 15.0, tela.x, 5.0), Color(cores[0].r, cores[0].g, cores[0].b, 0.55))

func desenhar_frente(tela: Vector2) -> void:
	# Primeiro plano do chao novo: tufos e pedras na borda de baixo,
	# rolando com a camera, ocluindo levemente os pes na lane da frente
	if fase_id < 0 or estado != "jogo":
		return
	var cores := paleta_chao()
	var passo := 74.0
	var primeiro := int(floor(camera_x / passo)) - 1
	for i in range(primeiro, primeiro + int(tela.x / passo) + 3):
		var bx := float(i) * passo - camera_x + hash01(float(i * 11)) * 30.0
		var h := hash01(float(i * 5))
		if h < 0.62:
			var altura_tufo := 20.0 + h * 24.0
			var cor_tufo: Color = cores[3].darkened(0.18)
			for lamina in 5:
				var lx := bx + float(lamina - 2) * 9.0
				var inclina := (hash01(float(i * 17 + lamina)) - 0.5) * 16.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(lx - 6.0, tela.y + 2.0), Vector2(lx + inclina, tela.y - altura_tufo), Vector2(lx + 6.0, tela.y + 2.0)]), cor_tufo)
		elif h < 0.82:
			elipse_chao(Vector2(bx, tela.y - 8.0), 30.0, 13.0, cores[4])
			elipse_chao(Vector2(bx - 8.0, tela.y - 14.0), 15.0, 6.0, Color(cores[2].r, cores[2].g, cores[2].b, 0.75))

func desenhar_estrela_bussola(centro: Vector2, raio: float, cor: Color, cor2: Color) -> void:
	# estrela de bussola de 8 pontas (a da folha de efeito do Fabricio)
	draw_arc(centro, raio * 0.72, 0, TAU, 48, cor2, 5.0)
	for i in 8:
		var a := -PI / 2.0 + i * PI / 4.0
		var comp := raio if i % 2 == 0 else raio * 0.62
		var ponta := centro + Vector2(cos(a), sin(a)) * comp
		var perp := Vector2(-sin(a), cos(a)) * raio * 0.13
		draw_colored_polygon(PackedVector2Array([centro + perp, ponta, centro - perp]), cor)
		draw_polyline(PackedVector2Array([centro + perp, ponta, centro - perp]), Color(0.16, 0.1, 0.2, cor.a), 2.5)
	draw_circle(centro, raio * 0.2, cor2)
	draw_circle(centro, raio * 0.1, Color(1, 1, 1, cor.a))

func desenhar_portal(tela: Vector2, wx: float, aberto: bool, rotulo: String) -> void:
	# Portal da arte do Fabricio (0.8.3): fechado e a arte dele exatamente;
	# conjunto completo dele: fechado, aberto Luz (runas douradas) e
	# aberto Cinzas, exatamente como mandados. Sem placa: a arte diz tudo.
	var sx := tela_x(wx)
	var base := tela_y(150, tela)
	var rotulo_final := "PORTAL" if aberto else "PORTAL SELADO"
	if sx < -300.0 or sx > tela.x + 300.0:
		# fora da vista: placa + seta na zona segura (nunca atras dos botoes)
		var larg_p := fonte.get_string_size(rotulo_final, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 96.0
		var dir_seta := 1.0 if sx > tela.x else -1.0
		var rxp := tela.x - 680.0 - larg_p / 2.0 if dir_seta > 0.0 else 330.0 + larg_p / 2.0
		var yp := base - 520.0
		draw_rect(Rect2(rxp - larg_p / 2.0, yp, larg_p, 54), Color(0.07, 0.05, 0.14, 0.88))
		draw_rect(Rect2(rxp - larg_p / 2.0, yp, larg_p, 54), Color(0.88, 0.68, 0.34, 0.95), false, 3.0)
		desenhar_estrela_bussola(Vector2(rxp - larg_p / 2.0 + 34, yp + 27), 20.0, Color(1, 0.8, 0.4) if aberto else Color(0.6, 0.58, 0.68), Color(0.72, 0.45, 1) if plano_cinzas else Color(1, 0.62, 0.3))
		desenhar_texto(rotulo_final, Vector2(rxp + 22, yp + 39), 32, Color(1, 0.92, 0.7) if aberto else Color(0.85, 0.82, 0.9))
		var ax := rxp + dir_seta * (larg_p / 2.0 + 16.0)
		draw_colored_polygon(PackedVector2Array([Vector2(ax + dir_seta * 34, yp + 27), Vector2(ax, yp + 8), Vector2(ax, yp + 46)]), Color(1, 0.85, 0.5))
		return
	var cinzas := plano_cinzas
	var pulso := 0.72 + 0.28 * sin(tempo * 3.6)
	var cor_vortice := Color(0.72, 0.45, 1) if cinzas else Color(1, 0.68, 0.3)
	var cor_clara := Color(0.88, 0.72, 1) if cinzas else Color(1, 0.9, 0.58)
	# tamanho: bem mais alto que o Lior (276), base dos degraus no chao
	var alt_portal := 690.0
	var tex_fechado: Texture2D = tex("res://assets/ui/portal-fechado-fabricio.png")
	var larg_portal := alt_portal * float(tex_fechado.get_width()) / float(tex_fechado.get_height())
	var rect_portal := Rect2(sx - larg_portal / 2.0, base + 14.0 - alt_portal, larg_portal, alt_portal)
	# sombra e brilho no piso sob a base
	var pts_chao := PackedVector2Array()
	for j in 33:
		var a_chao := TAU * j / 32.0
		pts_chao.append(Vector2(sx + cos(a_chao) * larg_portal * 0.56, base + 16.0 + sin(a_chao) * 30.0))
	draw_colored_polygon(pts_chao, Color(0, 0, 0, 0.34))
	if aberto:
		var pts_brilho := PackedVector2Array()
		for j in 33:
			var a_br := TAU * j / 32.0
			pts_brilho.append(Vector2(sx + cos(a_br) * larg_portal * 0.42, base + 14.0 + sin(a_br) * 22.0))
		draw_colored_polygon(pts_brilho, Color(cor_vortice.r, cor_vortice.g, cor_vortice.b, 0.16 + 0.1 * pulso))
	var tex_aberto: Texture2D = tex("res://assets/ui/portal-aberto-cinzas-fabricio.png" if cinzas else "res://assets/ui/portal-aberto-luz-fabricio.png")
	if not aberto:
		draw_texture_rect(tex_fechado, rect_portal, false)
	elif portal_abertura_t >= 0.0:
		# abertura em camadas com o arco base dele: vortice da arte aberta
		# girando atras do arco (interior transparente), fechado tremendo e
		# sumindo, e no fim a arte aberta completa (runas acesas na Luz)
		var p := clampf(portal_abertura_t / 1.15, 0.0, 1.0)
		var tremor := (1.0 - p) * 5.0
		var rect_treme := Rect2(rect_portal.position + Vector2(sin(tempo * 70.0) * tremor, 0), rect_portal.size)
		var centro_cam := Vector2(sx, base - 348.0)
		var giro_cam := sin(p * PI) * 0.045
		var esc_cam := 1.0 + sin(p * PI) * 0.035
		draw_set_transform(centro_cam, giro_cam, Vector2(esc_cam, esc_cam))
		draw_texture_rect(tex_aberto, Rect2(rect_portal.position - centro_cam, rect_portal.size), false, Color(1, 1, 1, clampf(p * 1.9, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_texture_rect(tex("res://assets/ui/portal-arco-base-fabricio.png"), rect_portal, false, Color(1, 1, 1, clampf(p * 2.4 - 0.2, 0.0, 1.0)))
		if p > 0.7:
			draw_texture_rect(tex_aberto, rect_portal, false, Color(1, 1, 1, clampf((p - 0.7) / 0.3, 0.0, 1.0)))
		draw_texture_rect(tex_fechado, rect_treme, false, Color(1.25, 1.15, 1.3, clampf(1.0 - p * 1.7, 0.0, 1.0)))
		# fragmentos das correntes voando
		for i in 18:
			var sem := pseudo(i * 41 + 7)
			var ang_f := sem * TAU
			var dist_f := p * (120.0 + sem * 260.0)
			var pt_f := Vector2(sx, base - 350.0) + Vector2(cos(ang_f) * dist_f, sin(ang_f) * dist_f * 0.8 + p * p * 190.0)
			draw_arc(pt_f, 9.0, ang_f, ang_f + 4.2, 10, Color(0.78, 0.76, 0.84, (1.0 - p) * 0.95), 4.5)
		# efeito da bussola expandindo + anel de clarão
		var quadro_ab := clampi(1 + int(p * 12.0), 1, 12)
		var tam_ab := 300.0 + p * 300.0
		var centro_ab := Vector2(sx, base - 350.0)
		draw_texture_rect(tex("res://assets/efeitos/fenda-%d.webp" % quadro_ab), Rect2(centro_ab - Vector2(tam_ab, tam_ab) / 2.0, Vector2(tam_ab, tam_ab)), false, Color(1.3, 1.05, 1.5, sin(p * PI) * 0.8) if cinzas else Color(2.1, 1.15, 0.3, sin(p * PI) * 0.8))
		draw_arc(centro_ab, 90.0 + p * 380.0, 0, TAU, 56, Color(cor_clara.r, cor_clara.g, cor_clara.b, (1.0 - p) * 0.75), 7.0)
	else:
		draw_texture_rect(tex_aberto, rect_portal, false, Color(0.96 + 0.1 * pulso, 0.96 + 0.08 * pulso, 0.98 + 0.06 * pulso))
	if aberto:
		# aneis e particulas girando sobre o vortice dele, sem cobrir a arte
		var centro_v := Vector2(sx, base - 348.0)
		var rx_v := larg_portal * 0.235
		var ry_v := alt_portal * 0.335
		for anel in 2:
			var rr := 0.82 - anel * 0.34
			for seg in 10:
				var a0 := seg * TAU / 10.0 - tempo * (1.5 - anel * 0.5) + anel * 0.4
				var pts_anel := PackedVector2Array()
				for j in 7:
					var aa := a0 + (TAU / 10.0) * 0.6 * j / 6.0
					pts_anel.append(centro_v + Vector2(cos(aa) * rx_v * rr, sin(aa) * ry_v * rr))
				draw_polyline(pts_anel, Color(cor_clara.r, cor_clara.g, cor_clara.b, 0.5 * pulso), 4.0)
		for i in 24:
			var semente := pseudo(i * 37 + 11)
			var ciclo := fposmod(tempo * (0.2 + semente * 0.18) + semente * 7.0, 1.0)
			var py := base - 60.0 - ciclo * 520.0
			var px2 := sx + cos(ciclo * 5.2 + semente * 40.0) * (16.0 + rx_v * 0.75 * (1.0 - ciclo))
			draw_circle(Vector2(px2, py), 2.5 + 4.0 * (1.0 - ciclo), Color(cor_clara.r, cor_clara.g, cor_clara.b, sin(ciclo * PI) * 0.9))

func desenhar_entidades(tela: Vector2) -> void:
	var fila: Array = []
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
			"inimigo": desenhar_inimigo(item.d, tela)
			"chefe": desenhar_chefe(tela)
			"jogador": desenhar_jogador(tela)
	# projeteis
	# setas na borda: inimigo fora da vista nunca nasce escondido atras dos controles
	for e in inimigos:
		if e.morto or e.plano != plano_atual:
			continue
		var sx_e := tela_x(e.x)
		if sx_e < 30.0 or sx_e > tela.x - 30.0:
			var dir_seta := -1.0 if sx_e < 30.0 else 1.0
			var px := 54.0 if dir_seta < 0.0 else tela.x - 54.0
			var py := tela.y * 0.52
			var pulso_s := 1.0 + sin(tempo * 6.0) * 0.15
			draw_circle(Vector2(px, py), 34.0 * pulso_s, Color(0.1, 0.06, 0.16, 0.82))
			draw_arc(Vector2(px, py), 34.0 * pulso_s, 0, TAU, 32, Color(1, 0.55, 0.4), 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(px + dir_seta * 20, py), Vector2(px - dir_seta * 12, py - 15), Vector2(px - dir_seta * 12, py + 15)]), Color(1, 0.6, 0.45))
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
			"pedra":
				draw_circle(sp, 27, Color(0.42, 0.4, 0.46))
				draw_circle(sp + Vector2(-8, -9), 13, Color(0.62, 0.6, 0.66))
				draw_arc(sp, 27, 0, TAU, 24, Color(0.22, 0.2, 0.26), 4.0)
			"onda":
				draw_circle(sp, 30, Color(0.85, 0.7, 0.5, 0.5))
				draw_arc(sp, 34, PI, TAU, 20, Color(0.95, 0.85, 0.6), 7.0)
			"fenda":
				draw_circle(sp, 30, Color(0.62, 0.35, 1, 0.45))
				draw_circle(sp, 18, Color(0.78, 0.5, 1))
				draw_circle(sp, 8, Color(1, 0.92, 1))
			"corte":
				var t_corte := tex("res://assets/efeitos/fenda-3.webp")
				if p.vx > 0:
					draw_texture_rect(t_corte, Rect2(sp - Vector2(105, 105), Vector2(210, 210)), false, Color(0.85, 0.95, 1.3, 0.97))
				else:
					draw_texture_rect(t_corte, Rect2(sp + Vector2(105, -105), Vector2(-210, 210)), false, Color(0.85, 0.95, 1.3, 0.97))
	for p in particulas:
		draw_circle(Vector2(tela_x(p.x), tela_y(p.lane, tela) - p.h), p.tam, Color(p.cor.r, p.cor.g, p.cor.b, 1.0 - p.t / p.vida))
	var indice_num := 0
	for n in numeros:
		var a: float = 1.0 - n.t / 0.85
		var np := Vector2(tela_x(n.x) + n.get("dx", 0.0) + float(indice_num % 3 - 1) * 46.0, tela_y(n.lane, tela) - n.altura - 34.0 - n.t * 84.0 - float(indice_num % 3) * 40.0)
		np.x = clampf(np.x, 150.0, tela.x - 700.0 if usar_touch else tela.x - 150.0)
		indice_num += 1
		var tam_n: int = n.get("tam", 56)
		for desloc_n in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
			desenhar_texto(n.texto, np + desloc_n, tam_n, Color(0.05, 0.03, 0.1, a))
		desenhar_texto(n.texto, np, tam_n, Color(n.cor.r, n.cor.g, n.cor.b, a))

func desenhar_jogador(tela: Vector2) -> void:
	var base := Vector2(tela_x(pos.x), tela_y(pos.y, tela))
	var esc_p := escala_profundidade(pos.y)
	sombra(base + Vector2(0, 3), 168.0 * esc_p, 0.42)
	if invencivel_t > 0.0 and invencivel_t < 2.0 and rolar_t < 0.0 and dano_flash_t <= 0.0 and int(tempo * 18.0) % 2 == 0:
		return # pisca na invencibilidade (o flash de dano mostra a pose nova)
	var cor := Color(1.45, 0.75, 0.75) if dano_flash_t > 0.0 and morte_t < 0.0 else Color.WHITE
	var caminho := ""
	var altura := 276.0
	var espelhar_sprite := false
	var lado := "-esq" if facing < 0 else ""
	if morte_t >= 0.0:
		var quadro_m := clampi(1 + int(morte_t / 0.3), 1, 6)
		caminho = "res://assets/personagens/lior-queda" + lado + "-%d.webp" % quadro_m
		altura = 304.0
	elif queda_t >= 0.0:
		var quadro_q := 1 if queda_t < 0.2 else (2 if queda_t < 0.42 else (3 if queda_t < 0.62 else 5))
		caminho = "res://assets/personagens/lior-queda" + lado + "-%d.webp" % quadro_q
		altura = 304.0
	elif dano_flash_t > 0.0 and rolar_t < 0.0:
		# dano leve: susto/grito e recuo da folha dele, com flash
		caminho = "res://assets/personagens/lior-dano" + lado + "-%d.webp" % (1 if dano_flash_t > 0.18 else 2)
		altura = 292.0
	elif habilidade_t >= 0.0 and habilidade_tipo == "giro":
		# folha do Giro de Lamina dele: 12 poses do giro completo
		var qg := clampi(1 + int(habilidade_t / 0.62 * 12.0), 1, 12)
		caminho = "res://assets/personagens/lior-giro" + lado + "-%d.webp" % qg
		altura = 322.0
	elif habilidade_t >= 0.0:
		# Fenda Cortante reaproveita o corte horizontal real do lado
		caminho = "res://assets/personagens/lior-combo" + lado + "-h-3.webp"
		altura = 322.0
	elif ataque_t >= 0.0:
		# folha de combo do Fabricio (direita e esquerda reais):
		# golpe 1/2 cortes horizontais alternando, golpe 3 salto vertical
		altura = 322.0
		if combo_passo == 3:
			var qv := 1 if ataque_t < 0.07 else (2 if ataque_t < 0.15 else (3 if ataque_t < 0.23 else (4 if ataque_t < 0.34 else (5 if ataque_t < 0.42 else 6))))
			caminho = "res://assets/personagens/lior-combo" + lado + "-v-%d.webp" % qv
			if qv in [2, 3, 4]:
				base.y -= sin(clampf((ataque_t - 0.07) / 0.3, 0.0, 1.0) * PI) * 92.0
		elif combo_passo == 1:
			var qh1 := 2 if ataque_t < 0.08 else (3 if ataque_t < 0.2 else 5)
			caminho = "res://assets/personagens/lior-combo" + lado + "-h-%d.webp" % qh1
		else:
			var qh2 := 1 if ataque_t < 0.08 else (4 if ataque_t < 0.2 else 6)
			caminho = "res://assets/personagens/lior-combo" + lado + "-h-%d.webp" % qh2
	elif rolar_t >= 0.0:
		# folha do rolar dele, quadros reais dos dois lados, rente ao chao
		var qr := clampi(1 + int(rolar_t / 0.36 * 12.0), 1, 12)
		caminho = "res://assets/personagens/lior-rolar" + lado + "-%d.webp" % qr
		altura = 322.0
	elif andando:
		# folha lateral do Fabricio: correr (capa voando) em velocidade
		# alta, andar nas poses de cima em velocidade baixa; ciclo casado
		# com a distancia, pes no chao sem bob. A pose 6 de andar esconde
		# a espada, entao o ciclo usa 1-2-3-4-5-3 para nao piscar.
		if absf(vel.x) > 320.0:
			var qc := 1 + int(anim_t / 118.0) % 3
			caminho = "res://assets/personagens/lior-correr" + lado + "-%d.webp" % qc
		else:
			var ciclo := [1, 2, 3, 4, 5, 3]
			var q2: int = ciclo[int(anim_t / 82.0) % 6]
			caminho = "res://assets/personagens/lior-andar" + lado + "-%d.webp" % q2
	else:
		caminho = "res://assets/personagens/lior-andar" + lado + "-3.webp"
	var inclinacao := clampf(vel.x / 465.0, -1.0, 1.0) * 0.075 if andando else 0.0
	desenhar_sprite(caminho, base, altura * esc_p, cor, espelhar_sprite, 1.0 + absf(vel.x) / 465.0 * 0.035, inclinacao * facing)
	# arco do golpe
	if ataque_t >= 0.0:
		# arco grande com rastro, varrendo na direcao do golpe
		var centro := base + Vector2(facing * 105.0, -150)
		var prog := clampf(ataque_t / 0.26, 0.0, 1.0)
		var varredura := lerpf(-1.5, 1.15, prog) * facing
		var a := 1.0 - prog
		for rastro in 3:
			var ang := varredura - facing * rastro * 0.34
			var ini := ang - 0.55
			var fim := ang + 0.55
			if facing < 0:
				ini = PI - ang - 0.55; fim = PI - ang + 0.55
			draw_arc(centro, 168 - rastro * 26, ini, fim, 26, Color(0.75, 0.92, 1, (0.34 - rastro * 0.1) * a), 13.0 - rastro * 4.0)
		draw_arc(centro, 196, varredura - 0.4 if facing > 0 else PI - varredura - 0.4, varredura + 0.4 if facing > 0 else PI - varredura + 0.4, 22, Color(1, 1, 1, 0.4 * a), 6.0)

func desenhar_inimigo(e: Dictionary, tela: Vector2) -> void:
	var d: Dictionary = INIMIGOS[e.tipo]
	var salto_bob := 0.0
	var squash := 1.0
	if e.tipo == "geleia" and not e.morto:
		# geleia pula de verdade: sobe, achata ao pousar, sombra acompanha
		var fase_salto := fposmod(tempo * 2.6 + e.x * 0.013, 1.0)
		salto_bob = sin(fase_salto * PI) * 30.0
		squash = 1.0 + cos(fase_salto * TAU) * 0.13
	var voo := 0.0
	if e.tipo in ["gargula", "fogo", "aparicao"] and not e.morto:
		voo = {"gargula": 78.0, "fogo": 96.0, "aparicao": 58.0}[e.tipo] + sin(tempo * 3.4 + e.x * 0.02) * 9.0
	var esc_e := escala_profundidade(e.lane)
	var base := Vector2(tela_x(e.x), tela_y(e.lane, tela) - e.salto_h - salto_bob - voo)
	if base.x < -320.0 or base.x > tela.x + 320.0:
		return
	# sombra sempre no chao da lane, menor e mais clara quanto mais alto voa
	var alt_voo: float = e.salto_h + salto_bob + voo
	sombra(Vector2(base.x, tela_y(e.lane, tela) + 3), d.altura * 0.62 * esc_e * clampf(1.0 - alt_voo / 320.0, 0.45, 1.0), clampf(0.42 - alt_voo / 600.0, 0.16, 0.42))
	var cor := Color.WHITE
	if e.flash > 0.0:
		cor = Color(1.5, 1.18, 1.08) # flash parcial: nao vira silhueta branca
	elif e.estado == "preparar":
		cor = Color(1.24, 1.1, 0.9) # telegrafia: brilha antes do golpe
	if e.morto:
		cor.a = clampf(1.0 - e.t / 0.55, 0.0, 1.0)
	var altura: float = d.altura * esc_e / squash
	if e.estado == "preparar":
		altura *= 0.94 # agacha preparando
	var caminho := ""
	if e.tipo in ["geleia", "saqueador", "arqueiro", "lobo", "planta", "aparicao", "fogo", "gargula", "escaravelho", "pedra"]:
		# folhas toon novas, mesmo estilo do Lior: mover/atacar/dano/morte
		altura = {"geleia": 172.0, "saqueador": 288.0, "arqueiro": 274.0, "lobo": 186.0, "planta": 276.0, "aparicao": 264.0, "fogo": 168.0, "gargula": 330.0, "escaravelho": 150.0, "pedra": 344.0}[e.tipo] * esc_e / squash
		var qt := 1
		if e.morto:
			qt = 11 if e.t < 0.28 else 12
		elif e.estado == "perseguir":
			qt = [2, 3, 4, 3][int(tempo * 7.0 + e.x * 0.01) % 4]
			if e.tipo == "planta":
				qt = [1, 2, 1, 3][int(tempo * 2.2 + e.x * 0.01) % 4]
		elif e.estado == "preparar":
			qt = 5
			altura *= 0.97
		elif e.estado == "atacar":
			qt = 7 if e.tipo == "saqueador" else 6
		elif e.estado == "dano":
			qt = 9
		elif e.estado == "recuo":
			qt = 8
		caminho = "res://assets/inimigos/toon-" + ("pedra-gigante" if e.tipo == "pedra" else e.tipo) + "-%d.webp" % qt
	elif e.tipo == "planta":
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
	desenhar_sprite(caminho, base, altura, cor, e.dir < 0, squash)
	var limite_rotulo := tela.x - 700.0 if usar_touch else tela.x - 240.0
	var rotulo_x := clampf(base.x, 240.0, limite_rotulo)
	if e.tipo in ["gargula", "pedra"] and not e.morto:
		var nivel_e := 2 + maxi(0, fase_id)
		desenhar_texto(d.nome + "  Nv." + str(nivel_e), Vector2(rotulo_x, base.y - altura - 52), 30, Color(1, 0.88, 0.62))
	if e.estado == "preparar":
		desenhar_texto("!", Vector2(rotulo_x, base.y - altura - 26), 52, Color(1, 0.45, 0.35))
	if not e.morto and e.hp < e.hp_max:
		var larg := 156.0
		var r := Rect2(rotulo_x - larg / 2.0, base.y - altura - 34, larg, 17)
		draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), Color(1, 0.95, 0.85, 0.9))
		draw_rect(r, Color(0.1, 0.07, 0.14, 0.92))
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((larg - 4) * clampf(e.hp / e.hp_max, 0.0, 1.0), 13)), Color(0.94, 0.3, 0.32))

func desenhar_chefe(tela: Vector2) -> void:
	var base := Vector2(tela_x(chefe.x), tela_y(chefe.lane, tela))
	if chefe.estado == "atacar" and chefe.padrao == 1 and chefe.tipo != "gargula_ancia":
		base.y -= sin(minf(chefe.t / 0.5, 1.0) * PI) * 190.0
	elif chefe.tipo == "gargula_ancia":
		# voa: paira alto, sobe mais preparando e mergulha no padrao 0
		var voo := 120.0 + sin(tempo * 3.2) * 16.0
		if chefe.estado == "preparar" and chefe.padrao == 0:
			voo += 130.0
		elif chefe.estado == "atacar" and chefe.padrao == 0:
			voo = lerpf(250.0, 26.0, minf(chefe.t / 0.42, 1.0))
		base.y -= voo
	var esc_c := escala_profundidade(chefe.lane)
	var alt_chefe: float = chefe.altura * esc_c
	sombra(Vector2(base.x, tela_y(chefe.lane, tela) + 4), alt_chefe * 0.68, 0.42)
	var cor := Color(1.48, 1.16, 1.08) if chefe.flash > 0.0 else (Color(1.2, 0.95, 1.25) if chefe.fase2 else Color.WHITE)
	if chefe.estado == "preparar":
		cor = Color(1.28, 1.12, 0.88)
	if chefe.morto:
		cor.a = clampf(1.0 - chefe.t / 1.6, 0.0, 1.0)
	var q := 1 + int(tempo * 4.5) % 4
	if chefe.estado in ["preparar", "atacar"]:
		q = 4
	if chefe.tipo == "malakhor":
		# folhas toon do Malakhor: Forma da Luz -> Forma das Cinzas
		var forma_m := "cinzas" if chefe.fase2 else "luz"
		var qm := 1
		if chefe.morto:
			qm = 10 if chefe.t < 0.7 else 11
		elif chefe.estado == "preparar":
			qm = 3 if chefe.padrao == 0 else 8
		elif chefe.estado == "atacar":
			qm = 4 if chefe.padrao == 0 else (8 if chefe.padrao == 1 else 6)
		elif chefe.estado == "dano":
			qm = 9
		else:
			qm = 2 if int(tempo * 2.6) % 2 == 0 else 3 # andar + guarda, sem deslizar
		var caminho_m := "res://assets/inimigos/toon-malakhor-" + forma_m + "-%d.webp" % qm
		if chefe.estado == "preparar" and chefe.padrao == 0:
			# zona telegrafada do golpe de alabarda
			var zx: float = base.x + chefe.dir * 150.0
			draw_rect(Rect2(minf(base.x, zx + chefe.dir * 190.0), base.y - 300, 340, 300), Color(1, 0.3, 0.25, 0.16 + 0.1 * sin(tempo * 14.0)))
		if chefe.estado == "atacar" and chefe.padrao == 1:
			for i in 3:
				draw_arc(Vector2(base.x, base.y - 240), 120.0 + i * 90.0 + fposmod(tempo * 260.0, 90.0), 0, TAU, 40, Color(0.72, 0.45, 1, 0.35 - i * 0.09), 6.0)
		desenhar_sprite(caminho_m, base, alt_chefe * 1.16, cor, chefe.dir < 0)
	else:
		# chefes toon (folhas novas): mover/preparar/atacar/morte
		var prefixo_c: String = {"vigilia": "vigilia", "gargula_ancia": "gargula-ancia", "pedra_gigante": "pedra-gigante"}.get(chefe.tipo, "")
		if prefixo_c != "":
			var qc: int = [2, 3, 4, 3][int(tempo * 5.0) % 4]
			if chefe.morto:
				qc = 11 if chefe.t < 0.5 else 12
			elif chefe.estado == "preparar":
				qc = 5
			elif chefe.estado == "atacar":
				qc = 7 if chefe.padrao == 0 else 6
			desenhar_sprite("res://assets/inimigos/toon-" + prefixo_c + "-%d.webp" % qc, base, alt_chefe * 1.14, cor, chefe.dir < 0)
		else:
			desenhar_sprite("res://assets/inimigos/" + chefe.tex + "-%d.png" % q, base, alt_chefe, cor, chefe.dir < 0)
	if chefe.estado == "preparar":
		var limite_chefe := tela.x - 700.0 if usar_touch else tela.x - 240.0
		desenhar_texto("!", Vector2(clampf(base.x, 240.0, limite_chefe), base.y - alt_chefe - 42), 64, Color(1, 0.45, 0.35))

# ---------- HUD e touch ----------
func desenhar_barra(rect: Rect2, fracao: float, cor: Color, rotulo: String) -> void:
	draw_rect(Rect2(rect.position - Vector2(3, 3), rect.size + Vector2(6, 6)), Color(0.1, 0.07, 0.14, 0.55))
	draw_rect(rect, Color(0.16, 0.12, 0.2, 0.72))
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4) * clampf(fracao, 0.0, 1.0), rect.size.y - 4)), cor)
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4) * clampf(fracao, 0.0, 1.0), (rect.size.y - 4) * 0.42)), Color(1, 1, 1, 0.28))
	desenhar_texto(rotulo, rect.position + Vector2(12, rect.size.y / 2.0 + 9), 26, Color.WHITE, false)

func desenhar_hud(tela: Vector2) -> void:
	# retrato + barras HP/MP/XP
	draw_circle(Vector2(86, 132), 62, Color(0.1, 0.07, 0.16, 0.88))
	draw_arc(Vector2(86, 132), 62, 0, TAU, 48, Color(0.9, 0.7, 0.35), 5.0)
	desenhar_sprite("res://assets/personagens/heroi-parado-frente.png", Vector2(86, 188), 118)
	desenhar_texto("Nv " + str(nivel), Vector2(86, 222), 30, Color(1, 0.9, 0.6))
	desenhar_barra(Rect2(164, 88, 430, 34), hp / hp_max(), Color(0.9, 0.28, 0.3), "HP " + str(int(ceil(hp))) + "/" + str(int(hp_max())))
	desenhar_barra(Rect2(164, 132, 360, 28), mp / mp_max(), Color(0.3, 0.55, 0.98), "MP " + str(int(mp)) + "/" + str(int(mp_max())))
	desenhar_barra(Rect2(164, 170, 360, 18), float(xp) / float(nivel * 120), Color(0.45, 0.9, 0.55), "EXP")
	desenhar_sprite("res://assets/itens/moeda-ouro.png", Vector2(196, 236), 42)
	desenhar_texto(str(moedas), Vector2(228, 232), 36, Color(1, 0.88, 0.5), false)
	desenhar_sprite("res://assets/itens/pocao-vermelha-1.png", Vector2(330, 238), 46)
	desenhar_texto("x" + str(pocoes_vida), Vector2(358, 234), 34, Color(1, 0.85, 0.8), false)
	desenhar_sprite("res://assets/itens/pocao-roxa-1.png", Vector2(452, 238), 46)
	desenhar_texto("x" + str(pocoes_mana), Vector2(480, 234), 34, Color(0.82, 0.85, 1), false)
	# objetivo: frase normal, caixa justa ao texto, sem placa sobrando
	if objetivo != "":
		var larg := fonte.get_string_size(objetivo, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 52
		var r := Rect2(tela.x / 2.0 - larg / 2.0, 66, larg, 48)
		draw_rect(r, Color(0.08, 0.06, 0.15, 0.72))
		draw_rect(r, Color(0.88, 0.68, 0.34, 0.85), false, 2.0)
		desenhar_texto(objetivo, Vector2(tela.x / 2.0, 100), 31, Color(1, 0.96, 0.86))
	# aviso de plano: pilula pequena logo abaixo do objetivo, some rapido
	if plano_aviso_t > 0.0:
		var ap := clampf(plano_aviso_t / 0.4, 0.0, 1.0)
		var larg_p := fonte.get_string_size(plano_aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x + 46
		var rp := Rect2(tela.x / 2.0 - larg_p / 2.0, 124, larg_p, 42)
		var cor_p := Color(0.55, 0.4, 0.95) if plano_cinzas else Color(0.95, 0.75, 0.35)
		draw_rect(rp, Color(0.08, 0.06, 0.15, 0.78 * ap))
		draw_rect(rp, Color(cor_p.r, cor_p.g, cor_p.b, ap), false, 2.0)
		desenhar_texto(plano_aviso, Vector2(tela.x / 2.0, 154), 29, Color(1, 0.96, 0.88, ap))
	# combo
	if combo >= 2:
		var escala_c := 1.0 + maxf(0.0, combo_t - 2.35) * 1.4
		draw_rect(Rect2(tela.x - 512, 108, 300, 96), Color(0.07, 0.05, 0.14, 0.45))
		desenhar_texto(str(combo) + " COMBO", Vector2(tela.x - 360, 168), int(64 * escala_c), Color(1, 0.82, 0.4))
		draw_rect(Rect2(tela.x - 490, 188, 260, 10), Color(0.1, 0.08, 0.14, 0.8))
		draw_rect(Rect2(tela.x - 488, 190, 256 * clampf(combo_t / 3.2, 0.0, 1.0), 6), Color(1, 0.72, 0.3))
	# barra do chefe
	if chefe.size() > 0 and not chefe.morto:
		desenhar_texto(chefe.nome, Vector2(tela.x / 2.0, tela.y - 104), 38, Color(1, 0.86, 0.75))
		desenhar_barra(Rect2(tela.x / 2.0 - 430, tela.y - 88, 860, 30), chefe.hp / chefe.hp_max, Color(0.92, 0.32, 0.36), "")
	# aviso
	if aviso_t > 0.0:
		var a := clampf(aviso_t / 0.5, 0.0, 1.0)
		var larg2 := fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 64
		var r2 := Rect2(tela.x / 2.0 - larg2 / 2.0, 180, larg2, 54)
		draw_rect(r2, Color(0.09, 0.06, 0.17, 0.88 * a))
		draw_rect(r2, Color(0.9, 0.7, 0.36, a), false, 2.0)
		desenhar_texto(aviso, Vector2(tela.x / 2.0, 218), 34, Color(1, 0.95, 0.84, a))
	for r in recompensas_fx:
		if r.t < 0.0:
			continue
		if r.tipo == "moeda":
			desenhar_sprite("res://assets/itens/moeda-ouro.png", r.pos + Vector2(0, 18), 36)
		else:
			draw_circle(r.pos, 11, Color(0.55, 0.9, 1, 0.9))
			draw_circle(r.pos, 6, Color(1, 1, 1, 0.95))
	if usar_touch:
		desenhar_touch(tela)

func defs_botoes_touch(tela: Vector2) -> Array:
	# botoes melhorados pelo Fabricio (0.8.2), mapeamento confirmado por ele:
	# estrela X = GIRO, seta circular Y = ROLAR.
	# Sem rotulo de texto nos botoes (0.8.3); Como Jogar explica cada um.
	return [
		["atacar", "ui/btn-atacar-fabricio.png", "ATACAR", Vector2(tela.x - 180, tela.y - 196), 172.0, 0.0, "abaixo"],
		["habilidade", "ui/btn-giro-fabricio.png", "GIRO", Vector2(tela.x - 382, tela.y - 298), 136.0, giro_cd, "acima"],
		["corte", "ui/btn-corte-fabricio.png", "CORTE", Vector2(tela.x - 185, tela.y - 408), 130.0, corte_cd, "abaixo"],
		["fenda", "ui/btn-bussola-fabricio.png", "BÚSSOLA", Vector2(tela.x - 388, tela.y - 112), 140.0, fenda_cd, "acima"],
		["rolar", "ui/btn-rolar-fabricio.png", "ROLAR", Vector2(tela.x - 562, tela.y - 196), 128.0, 0.0, "abaixo"],
		["pocao", "ui/btn-pocao-fabricio.png", "POÇÃO", Vector2(tela.x - 562, tela.y - 376), 118.0, 0.0, "abaixo"],
	]

func atualizar_botoes_touch(tela: Vector2) -> void:
	botoes_touch.clear()
	for d in defs_botoes_touch(tela):
		var centro: Vector2 = d[3]
		var tam: float = d[4]
		botoes_touch[d[0]] = Rect2(centro - Vector2(tam, tam) / 2.0, Vector2(tam, tam)).grow(14)
	botoes_touch["pausa"] = Rect2(tela.x - 128, 64, 104, 104).grow(10)

func alpha_controle(rect: Rect2, tela: Vector2) -> float:
	# botao/joystick fica translucido se alguem estiver atras dele:
	# ninguem some escondido atras dos controles
	var pontos := [Vector2(tela_x(pos.x), tela_y(pos.y, tela) - 120.0)]
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for e in inimigos:
		if not e.morto and e.plano == plano_atual:
			pontos.append(Vector2(tela_x(e.x), tela_y(e.lane, tela) - 100.0))
	if chefe.size() > 0 and not chefe.morto:
		pontos.append(Vector2(tela_x(chefe.x), tela_y(chefe.lane, tela) - 140.0))
	pontos.append(Vector2(tela_x(portal_x), tela_y(150, tela) - 260.0))
	pontos.append(Vector2(tela_x(portal_x + 150.0), tela_y(150, tela) - 170.0))
	pontos.append(Vector2(tela_x(portal_x + 190.0), tela_y(150, tela) - 60.0))
	for pt in pontos:
		if rect.grow(36.0).has_point(pt):
			return 0.32
	return 1.0

func desenhar_touch(tela: Vector2) -> void:
	atualizar_botoes_touch(tela)
	# joystick aprovado: base dourada a esquerda, manopla unica sem circulo duplo
	var base_joy := Vector2(205, tela.y - 205)
	var alpha_joy := alpha_controle(Rect2(base_joy - Vector2(112, 112), Vector2(224, 224)), tela)
	draw_circle(base_joy, 112, Color(0.14, 0.1, 0.18, 0.5 * alpha_joy))
	draw_arc(base_joy, 112, 0, TAU, 56, Color(0.88, 0.68, 0.34, 0.92 * alpha_joy), 7.0)
	for i in 4:
		var ang := i * PI / 2.0
		var p := base_joy + Vector2(cos(ang), sin(ang)) * 86.0
		var dirv := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dirv.y, dirv.x)
		draw_colored_polygon(PackedVector2Array([p + dirv * 17, p - dirv * 10 + perp * 12, p - dirv * 10 - perp * 12]), Color(0.95, 0.78, 0.42, 0.92 * alpha_joy))
	var knob := base_joy + joy_vec * 54.0
	draw_circle(knob + Vector2(0, 5), 50, Color(0, 0, 0, 0.35 * alpha_joy))
	draw_circle(knob, 50, Color(0.36, 0.24, 0.14, 0.97 * alpha_joy))
	draw_arc(knob, 50, 0, TAU, 44, Color(0.94, 0.74, 0.4, alpha_joy), 6.0)
	draw_circle(knob + Vector2(-14, -16), 13, Color(1, 0.9, 0.62, 0.55 * alpha_joy))
	# botoes do Fabricio (512x576: circulo centrado em y=256, selo abaixo);
	# giro anterior e quadrado. Proporcao preservada, circulo no centro do toque.
	for d in defs_botoes_touch(tela):
		var centro: Vector2 = d[3]
		var tam: float = d[4]
		var textura: Texture2D = tex("res://assets/" + d[1])
		var alt := tam * float(textura.get_height()) / float(textura.get_width())
		var frac_centro := 256.0 / 576.0 if textura.get_height() > textura.get_width() else 0.5
		var rect := Rect2(centro.x - tam / 2.0, centro.y - alt * frac_centro, tam, alt)
		var alpha_b := alpha_controle(Rect2(centro - Vector2(tam, tam) / 2.0, Vector2(tam, tam)), tela)
		draw_circle(centro + Vector2(0, 6), tam * 0.52, Color(0, 0, 0, 0.3 * alpha_b))
		var cor := Color(0.55, 0.52, 0.58, 0.88 * alpha_b) if d[5] > 0.0 else Color(1, 1, 1, 0.96 * alpha_b)
		draw_texture_rect(textura, rect, false, cor)
		if d[5] > 0.0:
			draw_circle(centro, 31, Color(0.05, 0.03, 0.1, 0.55 * alpha_b))
			desenhar_texto(str(int(ceil(d[5]))), centro + Vector2(0, 16), 44, Color(1, 1, 1, alpha_b))
		# sem texto nos botoes (ordem do Fabricio): so icone + selo da letra
	# pausa do Fabricio no canto superior direito, mesmo diametro visual
	var rect_pausa := Rect2(tela.x - 128, 64, 104, 104)
	draw_circle(rect_pausa.get_center() + Vector2(0, 4), 56, Color(0, 0, 0, 0.35))
	draw_texture_rect(tex("res://assets/ui/btn-pausa-fabricio.png"), Rect2(rect_pausa.position.x, rect_pausa.position.y - 6.5, 104, 117), false, Color(1, 1, 1, 0.96))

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
		"vila":
			desenhar_vila(tela)
			if loja_aberta != "":
				desenhar_loja(tela)
			if confirmar_novo:
				desenhar_confirmar(tela)
		_:
			desenhar_cenario(tela)
			desenhar_chao(tela)
			desenhar_entidades(tela)
			desenhar_portal(tela, portal_x, portal_aberto, "PORTAL" if portal_aberto else "PORTAL FECHADO")
			desenhar_frente(tela)
			if estado != "pausa":
				desenhar_hud(tela)
			if estado == "pausa":
				desenhar_pausa(tela)
	if fenda_fx_t >= 0.0 and estado == "jogo":
		var p := minf(fenda_fx_t / 0.72, 1.0)
		var a := sin(p * PI) * 0.22
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.45, 0.3, 0.85, a) if plano_cinzas else Color(1, 0.8, 0.4, a))
		var centro := Vector2(tela_x(pos.x), tela_y(pos.y, tela) - 140)
		var quadro_f := clampi(1 + int(p * 12.0), 1, 12)
		var cor_f := Color(1.5, 0.75, 1.9, 0.96) if plano_cinzas else Color(1.9, 1.45, 0.55, 0.96)
		var tam_f := 300.0 + sin(p * PI) * 190.0
		draw_texture_rect(tex("res://assets/efeitos/fenda-%d.webp" % quadro_f), Rect2(centro - Vector2(tam_f, tam_f) / 2.0, Vector2(tam_f, tam_f)), false, cor_f)
	if portal_transicao_t >= 0.0 and estado == "jogo":
		var p_tr := clampf(portal_transicao_t / 0.85, 0.0, 1.0)
		var cor_tr := Color(0.62, 0.4, 1) if plano_cinzas else Color(1, 0.8, 0.42)
		draw_rect(Rect2(Vector2.ZERO, tela), Color(cor_tr.r, cor_tr.g, cor_tr.b, sin(p_tr * PI) * 0.42))
		var centro_tr := Vector2(tela_x(portal_x), tela_y(150, tela) - 260.0)
		var quadro_tr := clampi(1 + int(p_tr * 12.0), 1, 12)
		var tam_tr := 420.0 + p_tr * 560.0
		draw_texture_rect(tex("res://assets/efeitos/fenda-%d.webp" % quadro_tr), Rect2(centro_tr - Vector2(tam_tr, tam_tr) / 2.0, Vector2(tam_tr, tam_tr)), false, Color(1.4, 1.1, 1.5, 0.95) if plano_cinzas else Color(1.8, 1.4, 0.6, 0.95))
		draw_arc(centro_tr, 120.0 + p_tr * 520.0, 0, TAU, 64, Color(cor_tr.r, cor_tr.g, cor_tr.b, (1.0 - p_tr) * 0.8), 8.0)
	if dano_flash_t > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.85, 0.15, 0.12, dano_flash_t * 0.55))

func desenhar_fundo_cover(caminho: String, tela: Vector2, escurecer := 0.0) -> void:
	var t := tex(caminho)
	var escala := maxf(tela.x / t.get_width(), tela.y / t.get_height())
	var tam := Vector2(t.get_width(), t.get_height()) * escala
	draw_texture_rect(t, Rect2((tela - tam) / 2.0, tam), false)
	if escurecer > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, escurecer))

func desenhar_vila(tela: Vector2) -> void:
	# menu inicial = a vila: so a imagem de fundo dele, placas de madeira
	# sem icone e HUD minimo. Nenhum personagem na vila.
	desenhar_fundo_cover("res://assets/ui/vila-fundo.jpg", tela)
	desenhar_texto("VILA DE AETHEL", Vector2(tela.x / 2.0, 76), 60, Color(1, 0.95, 0.82))
	# moedas/pocoes/NV: so icone e numero com sombra, sem placa preta
	desenhar_sprite("res://assets/itens/moeda-ouro.png", Vector2(64, 72), 46)
	desenhar_texto(str(moedas), Vector2(98, 68), 38, Color(1, 0.88, 0.5), false)
	desenhar_sprite("res://assets/itens/pocao-vermelha-1.png", Vector2(238, 74), 50)
	desenhar_texto("x" + str(pocoes_vida), Vector2(268, 70), 36, Color(1, 0.85, 0.8), false)
	desenhar_sprite("res://assets/itens/pocao-roxa-1.png", Vector2(368, 74), 50)
	desenhar_texto("x" + str(pocoes_mana), Vector2(398, 70), 36, Color(0.82, 0.85, 1), false)
	desenhar_texto("Nv " + str(nivel), Vector2(tela.x - 110, 70), 40, Color(1, 0.92, 0.68))
	desenhar_texto(VERSAO, Vector2(tela.x - 110, 112), 26, Color(1, 1, 1, 0.75))
	var itens := vila_itens()
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_vila_item(i, tela), i == vila_i)
	if aviso_t > 0.0:
		desenhar_texto(aviso, Vector2(tela.x / 2.0, tela.y - 238.0), 36, Color(1, 0.92, 0.7))

func desenhar_confirmar(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.62))
	desenhar_painel(Rect2(tela.x / 2.0 - 620, tela.y * 0.3, 1240, tela.y * 0.42))
	desenhar_texto("NOVO JOGO", Vector2(tela.x / 2.0, tela.y * 0.3 + 84), 56, Color(1, 0.9, 0.6))
	desenhar_texto("Apagar o progresso salvo e começar de novo?", Vector2(tela.x / 2.0, tela.y * 0.3 + 160), 40, Color(1, 0.96, 0.88))
	desenhar_botao_menu("Sim, apagar", rect_confirmar_item(0, tela), confirmar_i == 0)
	desenhar_botao_menu("Não", rect_confirmar_item(1, tela), confirmar_i == 1)

func desenhar_intro(tela: Vector2) -> void:
	var textos := [
		"Há séculos, Aethel foi partido em dois para conter uma calamidade: o Reino da Luz, vivo e verde, e o Vale das Cinzas, um reflexo onde o tempo parou.",
		"Lior, aprendiz de cartógrafo, acordou e o Mestre Eldan havia sumido. Na floresta, uma bússola de vidro rachada abre fendas entre os dois planos.",
		"A busca começa na vila. Compre poções, melhore o equipamento no ferreiro e entre nas fases. O que está preso num mundo pode estar livre no outro.",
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
	desenhar_fundo_cover("res://assets/ui/vila-fundo.jpg", tela, 0.45)
	desenhar_painel(Rect2(tela.x * 0.15, tela.y * 0.09, tela.x * 0.7, tela.y * 0.82))
	desenhar_texto("COMO JOGAR", Vector2(tela.x / 2.0, tela.y * 0.09 + 74), 58, Color(1, 0.9, 0.6))
	var linhas := [
		"Ande para os lados e um pouco para cima e para baixo na faixa do chão",
		"PC: WASD ou setas andam - Z ataca em combo de 3 golpes",
		"X Giro de Lâmina - V Fenda Cortante - C bússola troca Luz e Cinzas",
		"Shift rola com invencibilidade - Q poção de vida - E poção de mana",
		"Android: joystick à esquerda, botões com nome à direita",
		"A vila é o menu: Fases, Novo Jogo, Loja, Ferreiro, Ajustes, Como Jogar e Sair",
		"Gamepad: analógico anda, A ataca, X giro, Y bússola, B rola",
		"Inimigos só existem no plano deles. Troque de plano para alcançá-los.",
		"Derrote as ondas e entre no portal no fim da fase. Inimigos e o portal dao as recompensas.",
	]
	for i in linhas.size():
		desenhar_texto(linhas[i], Vector2(tela.x / 2.0, tela.y * 0.09 + 156 + i * 64), 35, Color(1, 0.96, 0.86))
	desenhar_texto("Toque para voltar", Vector2(tela.x / 2.0, tela.y * 0.91 - 30), 30, Color(1, 1, 1, 0.8))

func desenhar_ajustes(tela: Vector2) -> void:
	desenhar_fundo_cover("res://assets/ui/vila-fundo.jpg", tela, 0.45)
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
	desenhar_fundo_cover("res://assets/ui/fundo-ruinas-luz.jpg", tela, 0.58)
	desenhar_texto("ESCOLHA A FASE", Vector2(tela.x / 2.0, tela.y * 0.105), 62, Color(1, 0.9, 0.6))
	# dica so da plataforma atual (nada de "Esc" no Android)
	var dica := "Toque numa fase para jogar" if (usar_touch or OS.has_feature("android") or OS.has_feature("ios")) else "Setas ou WASD para escolher - Enter joga - Esc volta à vila"
	desenhar_texto(dica, Vector2(tela.x / 2.0, tela.y * 0.105 + 52), 31, Color(1, 0.96, 0.86))
	desenhar_botao_menu("Voltar", rect_fases_voltar(tela), false)
	var atos := ["ATO 1\nFloresta dos Sinos", "ATO 2\nMontanha do Norte", "ATO 3\nRuínas e Palácio", "ATO 4\nLago e Deserto"]
	var curtos := ["1-1 Clareira", "1-2 Trilha", "1-3 Vigília", "2-1 Torre", "2-2 Cachoeira", "2-3 Gárgula", "3-1 Pátio", "3-2 Escadaria", "3-3 Soldado", "4-1 Lago", "4-2 Deserto", "4-3 Malakhor"]
	for col in 4:
		var r0 := rect_fase_card(col * 3, tela)
		var cx := r0.position.x + r0.size.x / 2.0
		var ato_aberto := col == 0 or fases_liberadas > col * 3
		var linhas_ato: PackedStringArray = atos[col].split("\n")
		desenhar_texto(linhas_ato[0], Vector2(cx, tela.y * 0.195), 40, Color(1, 0.9, 0.6) if ato_aberto else Color(0.66, 0.62, 0.7))
		desenhar_texto(linhas_ato[1].to_upper(), Vector2(cx, tela.y * 0.195 + 44), 30, Color(1, 0.95, 0.8) if ato_aberto else Color(0.6, 0.57, 0.66))
	var prox_card := proxima_fase_jogavel()
	for i in 12:
		var r := rect_fase_card(i, tela)
		var liberada := i < fases_liberadas
		if i == prox_card:
			# brilho pulsante + selo: a seguinte da sequencia salta aos olhos
			# (a sequencia desce a coluna do ato; sem isso ele tocou a 2-1)
			var pulso_card := 0.5 + 0.5 * sin(tempo * 4.2)
			draw_rect(Rect2(r.position - Vector2(13, 13), r.size + Vector2(26, 26)), Color(1, 0.8, 0.35, 0.16 + 0.22 * pulso_card))
			draw_rect(Rect2(r.position - Vector2(7, 7), r.size + Vector2(14, 14)), Color(1, 0.85, 0.4, 0.55 + 0.4 * pulso_card), false, 5.0)
		if i == fases_i:
			draw_rect(Rect2(r.position - Vector2(9, 9), r.size + Vector2(18, 18)), Color(1, 0.78, 0.35, 0.32))
		desenhar_painel(r, 0.97 if liberada else 0.8)
		var cx2 := r.position.x + r.size.x / 2.0
		if true:
			var partes: PackedStringArray = curtos[i].split(" ")
			desenhar_texto(partes[0], Vector2(cx2, r.position.y + 62), 44, Color(1, 0.93, 0.72) if liberada else Color(0.68, 0.64, 0.7))
			desenhar_texto(partes[1].to_upper(), Vector2(cx2, r.position.y + 112), 38, Color(1, 0.95, 0.82) if liberada else Color(0.62, 0.59, 0.68))
			for st in 3:
				desenhar_estrela(Vector2(cx2 + (st - 1) * 68.0, r.position.y + r.size.y - 52), 29, st < estrelas[i])
			if i == prox_card:
				var selo := Rect2(r.position.x + r.size.x / 2.0 - 108, r.position.y - 24, 216, 46)
				draw_rect(selo, Color(0.55, 0.36, 0.1, 0.97))
				draw_rect(selo, Color(1, 0.85, 0.4), false, 3.0)
				desenhar_texto("PRÓXIMA", Vector2(r.position.x + r.size.x / 2.0, r.position.y + 10), 32, Color(1, 0.95, 0.78))
			if not liberada:
				var c := Vector2(r.position.x + r.size.x - 56, r.position.y + 56)
				draw_arc(c + Vector2(0, -14), 23, PI, TAU, 24, Color(0.85, 0.82, 0.88), 8.0)
				draw_rect(Rect2(c.x - 32, c.y - 14, 64, 52), Color(0.72, 0.68, 0.78))
				draw_circle(c + Vector2(0, 10), 8, Color(0.2, 0.18, 0.26))
	if aviso_t > 0.0:
		desenhar_texto(aviso, Vector2(tela.x / 2.0, tela.y * 0.975), 35, Color(1, 0.9, 0.65))

func desenhar_pausa(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.68))
	desenhar_texto("PAUSA", Vector2(tela.x / 2.0, tela.y * 0.5 - 4 * 43.0 - 56.0), 66, Color(1, 0.9, 0.6))
	var itens := ["Continuar", "Controles", "Ajustes", "Salvar e sair"]
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_menu_item(i, tela, itens.size()), i == pausa_i)

func desenhar_loja(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.55))
	desenhar_painel(Rect2(tela.x / 2.0 - 500, tela.y * 0.16, 1000, tela.y * 0.72))
	var titulo := "FERREIRO" if loja_aberta == "ferreiro" else "LOJA DE POÇÕES"
	desenhar_texto(titulo, Vector2(tela.x / 2.0, tela.y * 0.16 + 72), 52, Color(1, 0.9, 0.6))
	desenhar_sprite("res://assets/itens/moeda-ouro.png", Vector2(tela.x / 2.0 - 90, tela.y * 0.16 + 128), 44)
	desenhar_texto(str(moedas) + " moedas", Vector2(tela.x / 2.0 + 36, tela.y * 0.16 + 124), 36, Color(1, 0.88, 0.5))
	var itens := itens_loja()
	for i in itens.size():
		var texto: String = itens[i].nome + ((" - " + str(itens[i].preco)) if itens[i].preco > 0 else "")
		desenhar_botao_menu(texto, rect_loja_item(i, tela), i == loja_i, itens[i].preco <= moedas or itens[i].preco == 0)
	if aviso_t > 0.0:
		desenhar_texto(aviso, Vector2(tela.x / 2.0, tela.y * 0.16 + 172), 34, Color(1, 0.92, 0.7))

func rect_resultado_item(i: int, tela: Vector2) -> Rect2:
	if resultado_itens().size() == 3:
		return Rect2(tela.x / 2.0 - 340, tela.y * 0.625 + i * 94.0, 680, 78)
	return Rect2(tela.x / 2.0 - 340, tela.y * 0.68 + i * 98.0, 680, 80)

func desenhar_resultado(tela: Vector2) -> void:
	desenhar_fundo_cover("res://assets/ui/vila-fundo.jpg", tela, 0.62)
	desenhar_painel(Rect2(tela.x / 2.0 - 560, tela.y * 0.13, 1120, tela.y * 0.47))
	var vitoria: bool = resultado.get("vitoria", false)
	var final: bool = resultado.get("final", false) and vitoria
	desenhar_texto("O VÉU SE FECHA" if final else ("FASE COMPLETA" if vitoria else "LIOR CAIU"), Vector2(tela.x / 2.0, tela.y * 0.13 + 104), 84, Color(1, 0.9, 0.6) if vitoria else Color(1, 0.62, 0.55))
	if final:
		desenhar_texto_quebrado("Lior... você ouviu os sinos dos dois mundos e costurou a fenda. A bússola pode descansar, cartógrafo. Volte para casa. - Mestre Eldan", Rect2(tela.x / 2.0 - 500, tela.y * 0.13 + 128, 1000, 130), 36, Color(1, 0.96, 0.86))
	if vitoria and not final:
		for s in 3:
			desenhar_estrela(Vector2(tela.x / 2.0 + (s - 1) * 150.0, tela.y * 0.13 + 216), 60, s < int(resultado.estrelas))
	elif final:
		for s in 3:
			desenhar_estrela(Vector2(tela.x / 2.0 + (s - 1) * 110.0, tela.y * 0.13 + 282), 36, s < int(resultado.estrelas))
	var min_total := int(resultado.get("tempo", 0.0)) / 60
	var seg := int(resultado.get("tempo", 0.0)) % 60
	desenhar_texto("Tempo: " + str(min_total) + " min " + str(seg) + " s", Vector2(tela.x / 2.0, tela.y * 0.13 + 330), 46, Color.WHITE)
	desenhar_texto("Moedas da fase: " + str(resultado.get("moedas", 0)) + (" (bônus do portal +" + str(resultado.get("bonus", 0)) + ")" if vitoria else "") + "   Nível " + str(nivel), Vector2(tela.x / 2.0, tela.y * 0.13 + 396), 42, Color(1, 0.9, 0.65))
	if not vitoria:
		desenhar_texto("A vila espera por você. Poções e equipamento ajudam.", Vector2(tela.x / 2.0, tela.y * 0.13 + 462), 36, Color(1, 0.96, 0.88))
	var itens := resultado_itens()
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_resultado_item(i, tela), i == resultado_i, itens[i] != "Fases" or vitoria)

# ---------- testes e screenshots ----------
func afirmar(cond: bool, nome: String) -> void:
	teste_total += 1
	if cond:
		teste_ok += 1
		print("  ok - ", nome)
	else:
		print("  FALHOU - ", nome)

func teste_entrar_portal() -> void:
	pos.x = portal_x
	for i in 70:
		atualizar_mundo(1.0 / 60.0)
		if estado == "resultado":
			break

func rodar_teste() -> void:
	print("TESTE ", teste_modo)
	var tela := get_viewport_rect().size
	match teste_modo:
		"ui":
			estado = "titulo"
			toque_pressionado(tela / 2.0, 1)
			afirmar(estado == "vila", "titulo abre direto a vila-menu")
			afirmar(npcs.is_empty() and animais.is_empty(), "vila-menu sem NPCs, animais nem personagem")
			afirmar(vila_itens().size() == 7, "vila-menu tem 7 placas")
			toque_pressionado(rect_vila_item(5, tela).get_center(), 1)
			afirmar(estado == "comojogar", "placa COMO JOGAR abre sobre a vila")
			toque_pressionado(tela / 2.0, 1)
			afirmar(estado == "vila", "como jogar volta a vila-menu")
			# NOVO JOGO com progresso pede confirmacao; NAO mantem o save
			tem_save = true; fases_liberadas = 5; estrelas[0] = 3
			toque_pressionado(rect_vila_item(1, tela).get_center(), 1)
			afirmar(confirmar_novo, "NOVO JOGO com save pede confirmacao SIM/NAO")
			toque_pressionado(rect_confirmar_item(1, tela).get_center(), 1)
			afirmar(not confirmar_novo and fases_liberadas == 5 and estado == "vila", "NAO mantem o progresso")
			toque_pressionado(rect_vila_item(1, tela).get_center(), 1)
			toque_pressionado(rect_confirmar_item(0, tela).get_center(), 1)
			afirmar(estado == "intro" and fases_liberadas == 1, "SIM apaga e comeca novo jogo")
			avancar_intro(); avancar_intro(); avancar_intro()
			afirmar(estado == "vila", "introducao termina na vila-menu")
			toque_pressionado(rect_vila_item(2, tela).get_center(), 1)
			afirmar(loja_aberta == "geral", "placa LOJA abre a loja no toque")
			toque_pressionado(rect_loja_item(4, tela).get_center(), 1)
			afirmar(loja_aberta == "" and estado == "vila", "loja fecha e volta a vila")
			toque_pressionado(rect_vila_item(3, tela).get_center(), 1)
			afirmar(loja_aberta == "ferreiro", "placa FERREIRO abre a forja no toque")
			toque_pressionado(rect_loja_item(4, tela).get_center(), 1)
			toque_pressionado(rect_vila_item(4, tela).get_center(), 1)
			afirmar(estado == "ajustes", "placa AJUSTES abre ajustes")
			toque_pressionado(rect_ajuste_item(8, tela).get_center(), 1)
			afirmar(estado == "vila", "ajustes volta para a vila")
			toque_pressionado(rect_vila_item(0, tela).get_center(), 1)
			afirmar(estado == "fases", "placa FASES abre selecao")
			fases_liberadas = 1
			toque_pressionado(rect_fase_card(11, tela).get_center(), 1)
			afirmar(estado == "fases", "card do Malakhor travado nao abre sem progresso")
			tecla_pressionada(_tecla_fake(KEY_ESCAPE))
			afirmar(estado == "vila", "fases volta a vila-menu")
			sair_pedido = false
			toque_pressionado(rect_vila_item(6, tela).get_center(), 1)
			afirmar(sair_pedido, "placa SAIR pede para fechar o jogo")
			iniciar_fase(0)
			abrir_pausa()
			afirmar(estado == "pausa", "pausa abre sobre o jogo")
			toque_pressionado(rect_menu_item(1, tela, 4).get_center(), 1)
			afirmar(estado == "comojogar", "pausa abre controles no toque")
			toque_pressionado(tela / 2.0, 1)
			afirmar(estado == "pausa", "controles volta para a pausa")
			toque_pressionado(rect_menu_item(3, tela, 4).get_center(), 1)
			afirmar(estado == "vila" and aviso_t <= 0.0, "pausa salvar e sair volta a vila-menu limpa")
			# resultado: PROXIMA FASE / FASES / VOLTAR A VILA no toque
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 101.0, "moedas": 214, "fase": 0}
			estado = "resultado"
			afirmar(resultado_itens() == ["Próxima fase", "Fases", "Voltar à vila"], "resultado vitoria tem PROXIMA FASE")
			toque_pressionado(rect_resultado_item(1, tela).get_center(), 1)
			afirmar(estado == "fases", "resultado FASES responde ao toque")
			estado = "resultado"
			toque_pressionado(rect_resultado_item(2, tela).get_center(), 1)
			afirmar(estado == "vila", "resultado VOLTAR A VILA responde ao toque")
			estado = "resultado"
			toque_pressionado(rect_resultado_item(0, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 1, "resultado PROXIMA FASE entra na 1-2 no toque")
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 412.0, "moedas": 1450, "fase": 11, "final": true}
			estado = "resultado"
			afirmar(resultado_itens() == ["Voltar à vila", "Fases"], "resultado final sem proxima fase")
			fases_liberadas = 12
			estrelas = [3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			afirmar(proxima_fase_jogavel() == 1, "proxima jogavel apos 1-1 e a 1-2")
			for i in 12:
				estado = "fases"
				toque_pressionado(rect_fase_card(i, tela).get_center(), 1)
				afirmar(estado == "jogo" and fase_id == i, "card %d liberado entra no toque" % i)
			fases_liberadas = 2
			estado = "fases"
			toque_pressionado(rect_fase_card(3, tela).get_center(), 1)
			afirmar(estado == "fases", "card 2-1 travado nao abre com so 1-1 completa")
			toque_pressionado(rect_fase_card(1, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 1, "card 1-2 aberto entra no toque")
			estado = "fases"
			toque_pressionado(rect_fases_voltar(tela).get_center(), 1)
			afirmar(estado == "vila", "botao VOLTAR da selecao volta a vila no toque")
			resultado = {"vitoria": false, "estrelas": 0, "tempo": 60.0, "moedas": 10, "fase": 0}
			estado = "resultado"
			toque_pressionado(rect_resultado_item(0, tela).get_center(), 1)
			afirmar(estado == "vila", "game over VOLTAR A VILA responde ao toque")
			# rects desenhados cabem nas duas telas dos aparelhos dele
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 101.0, "moedas": 214, "fase": 0}
			for t in [Vector2(2400, 1080), Vector2(2220, 1080)]:
				for i in 3:
					var r := rect_resultado_item(i, t)
					afirmar(r.position.x >= 0 and r.position.y >= 0 and r.position.x + r.size.x <= t.x and r.position.y + r.size.y <= t.y, "botao resultado %d dentro de %s" % [i, str(t)])
				for i in 12:
					var rf := rect_fase_card(i, t)
					afirmar(rf.position.x >= 0 and rf.position.y >= 0 and rf.position.x + rf.size.x <= t.x and rf.position.y + rf.size.y <= t.y, "card fase %d dentro de %s" % [i, str(t)])
				for i in 7:
					var rv := rect_vila_item(i, t)
					afirmar(rv.position.x >= 0 and rv.position.x + rv.size.x <= t.x and rv.position.y + rv.size.y <= t.y, "placa vila %d dentro de %s" % [i, str(t)])
		"touch":
			usar_touch = true
			iniciar_fase(0)
			atualizar_botoes_touch(tela)
			for nome in ["atacar", "habilidade", "corte", "fenda", "rolar", "pocao", "pausa"]:
				afirmar(botoes_touch.has(nome), "botao " + nome + " presente")
				var r: Rect2 = botoes_touch[nome]
				afirmar(r.position.x >= -20 and r.position.y >= -20 and r.position.x + r.size.x <= tela.x + 20 and r.position.y + r.size.y <= tela.y + 20, "botao " + nome + " inteiro na tela")
			toque_pressionado(Vector2(205, tela.y - 205), 5)
			afirmar(joy_ativo, "joystick ativa no toque")
			joy_ativo = false; joy_id = -1; joy_vec = Vector2.ZERO
			toque_pressionado(botoes_touch["fenda"].get_center(), 6)
			afirmar(plano_cinzas, "botao bussola troca para Cinzas")
			fenda_cd = 0.0
			toque_pressionado(botoes_touch["fenda"].get_center(), 6)
			afirmar(not plano_cinzas, "botao bussola volta para Luz")
			toque_pressionado(botoes_touch["atacar"].get_center(), 6)
			afirmar(ataque_t >= 0.0, "botao atacar ataca")
			toque_pressionado(botoes_touch["pausa"].get_center(), 6)
			afirmar(estado == "pausa", "botao pausa abre a pausa")
			toque_pressionado(rect_menu_item(0, tela, 4).get_center(), 6)
			afirmar(estado == "jogo", "pausa CONTINUAR volta ao jogo no toque")
			# portal enquadrado fora da zona dos botoes
			pos.x = portal_x - 300.0
			camera_x = clampf(pos.x - tela.x * 0.42, 0.0, mundo_largura)
			atualizar_mundo(0.016)
			afirmar(tela_x(portal_x) < tela.x - 560.0, "portal visivel fora dos botoes da direita")
			# LOCOMOCAO: segurar direita, Lior sai do centro ate a borda da
			# zona morta e so entao a camera acompanha (nada de preso no centro)
			iniciar_fase(0)
			onda_atual = ondas.size()
			joy_ativo = true; joy_vec = Vector2(1, 0)
			var x_tela_inicio := tela_x(pos.x)
			var quadros_vistos := {}
			for i in 90:
				atualizar_mundo(1.0 / 60.0)
				quadros_vistos[1 + int(anim_t / 102.0) % 4] = true
			var x_tela_meio := tela_x(pos.x)
			afirmar(x_tela_meio > x_tela_inicio + 500.0, "segurando direita o Lior anda pela tela (%d -> %d)" % [int(x_tela_inicio), int(x_tela_meio)])
			afirmar(camera_x < 60.0, "camera parada enquanto ele cruza a zona morta")
			afirmar(quadros_vistos.size() >= 3, "ciclo de andar troca de quadro andando")
			for i in 240:
				atualizar_mundo(1.0 / 60.0)
			afirmar(camera_x > 400.0, "camera acompanha quando ele chega na borda")
			afirmar(tela_x(pos.x) > tela.x * 0.55 and tela_x(pos.x) < tela.x * 0.70, "Lior estabiliza na borda direita da zona morta")
			joy_vec = Vector2(-1, 0)
			var cam_antes := camera_x
			for i in 60:
				atualizar_mundo(1.0 / 60.0)
			afirmar(tela_x(pos.x) < tela.x * 0.45, "segurando esquerda ele volta atravessando a tela")
			afirmar(absf(camera_x - cam_antes) < 80.0, "camera nao gruda nele ao voltar")
			joy_vec = Vector2(0, 1)
			var lane_antes := pos.y
			for i in 30:
				atualizar_mundo(1.0 / 60.0)
			afirmar(pos.y > lane_antes + 60.0, "profundidade da faixa responde ao joystick")
			joy_ativo = false; joy_vec = Vector2.ZERO
			# spawn de onda fora da vista e longe dos controles
			iniciar_fase(0)
			pos.x = 1500.0; camera_x = 500.0
			disparar_onda(0)
			var spawn_seguro := true
			for e in inimigos:
				var sx_e := tela_x(e.x)
				if sx_e > 40.0 and sx_e < tela.x - 40.0:
					spawn_seguro = false
			afirmar(spawn_seguro, "onda nasce fora da vista, nunca atras de joystick/botoes")
			inimigos.clear()
			atualizar_botoes_touch(tela)
			var rect_corte: Rect2 = botoes_touch["corte"]
			criar_inimigo("geleia", "luz", camera_x + rect_corte.get_center().x, pos.y)
			var alpha_atras := alpha_controle(Rect2(rect_corte.get_center() - Vector2(65, 65), Vector2(130, 130)), tela)
			afirmar(alpha_atras < 0.6, "botao clareia com inimigo atras dele")
			inimigos.clear()
			afirmar(alpha_controle(Rect2(rect_corte.get_center() - Vector2(65, 65), Vector2(130, 130)), tela) > 0.9, "botao volta opaco sem ninguem atras")
			# FLUIDEZ: aceleracao, freada, lunge com magnetismo, cancelamento
			iniciar_fase(0)
			onda_atual = ondas.size()
			joy_ativo = true; joy_vec = Vector2(1, 0)
			for i in 6:
				atualizar_mundo(1.0 / 60.0)
			var vel_cedo := vel.x
			for i in 40:
				atualizar_mundo(1.0 / 60.0)
			afirmar(vel_cedo > 120.0 and vel_cedo < 465.0, "aceleracao rapida mas progressiva")
			afirmar(vel.x > 440.0, "velocidade de corrida cheia")
			joy_vec = Vector2.ZERO
			var x_freada := pos.x
			for i in 40:
				atualizar_mundo(1.0 / 60.0)
			afirmar(vel.length() < 30.0 and pos.x > x_freada + 30.0, "freada suave deslizando ate parar")
			joy_ativo = false
			criar_inimigo("saqueador", "luz", pos.x + 330.0, pos.y)
			var x_antes_lunge := pos.x
			ataque_cd = 0.0
			atacar()
			afirmar(lunge_vel > 400.0, "golpe avanca com lunge para o inimigo")
			for i in 20:
				atualizar_mundo(1.0 / 60.0)
			afirmar(pos.x > x_antes_lunge + 90.0, "lunge aproxima de verdade do inimigo")
			afirmar(combo_t > 2.4, "janela de combo generosa")
			ataque_t = 0.1
			rolar()
			afirmar(rolar_t >= 0.0 and ataque_t < 0.0, "rolar cancela o golpe sem trava")
			rolar_t = -1.0
			# fenda cortante atravessa dois inimigos
			inimigos.clear(); projeteis.clear()
			criar_inimigo("geleia", "luz", pos.x + 260.0, pos.y)
			criar_inimigo("geleia", "luz", pos.x + 520.0, pos.y)
			var hp_g1: float = inimigos[0].hp
			var hp_g2: float = inimigos[1].hp
			mp = mp_max(); corte_cd = 0.0
			usar_corte()
			for i in 50:
				atualizar_projeteis(1.0 / 60.0)
			afirmar(inimigos[0].hp < hp_g1 and inimigos[1].hp < hp_g2, "fenda cortante atravessa a fileira")
			# dano forte derruba e levanta; morte roda a sequencia ate a derrota
			iniciar_fase(0)
			hp = hp_max(); invencivel_t = 0.0
			ferir_jogador(30.0, pos.x + 100.0)
			afirmar(queda_t >= 0.0, "golpe forte derruba o Lior")
			for i in 70:
				atualizar_mundo(1.0 / 60.0)
			afirmar(queda_t < 0.0, "Lior levanta depois da queda")
			hp = 10.0; invencivel_t = 0.0
			ferir_jogador(30.0, pos.x + 100.0)
			afirmar(morte_t >= 0.0 and estado == "jogo", "morte comeca a sequencia de queda")
			for i in 60:
				atualizar_mundo(1.0 / 60.0)
			afirmar(estado == "jogo", "ainda caindo antes da tela de derrota")
			for i in 80:
				atualizar_mundo(1.0 / 60.0)
			afirmar(estado == "resultado" and not resultado.vitoria, "sequencia termina na tela de derrota")
		"save":
			nivel = 3; xp = 40; moedas = 777; fases_liberadas = 2; estrelas = [3, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			salvar_progresso()
			nivel = 1; moedas = 0; fases_liberadas = 1; estrelas = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			carregar_progresso()
			afirmar(nivel == 3 and moedas == 777 and fases_liberadas == 2 and estrelas[0] == 3, "save lateral restaura progresso")
			# save antigo da 0.7.1: 3 estrelas e Ato 1 completo (fases_liberadas=3)
			var cfg := ConfigFile.new()
			cfg.set_value("lateral", "nivel", 4)
			cfg.set_value("lateral", "fases_liberadas", 3)
			cfg.set_value("lateral", "estrelas", [3, 2, 1])
			cfg.save("user://save-lateral.cfg")
			carregar_progresso()
			afirmar(estrelas.size() == 12 and estrelas[2] == 1, "save antigo ganha 12 espacos de estrela")
			afirmar(fases_liberadas >= 4, "save antigo com Ato 1 completo abre o Ato 2")
			var cfg2 := ConfigFile.new()
			cfg2.set_value("lateral", "fases_liberadas", 9)
			cfg2.set_value("lateral", "estrelas", [3, 3, 3, 3, 3, 3, 3, 3, 2])
			cfg2.save("user://save-lateral.cfg")
			carregar_progresso()
			afirmar(fases_liberadas >= 10, "save com Ato 3 completo abre o Ato 4")
			vol_musica = 0.5; salvar_ajustes(); vol_musica = 0.9; carregar_ajustes()
			afirmar(absf(vol_musica - 0.5) < 0.01, "ajustes mantidos")
		_: # playthrough
			novo_jogo()
			afirmar(estado == "intro", "novo jogo abre introducao")
			avancar_intro(); avancar_intro(); avancar_intro()
			afirmar(estado == "vila" and npcs.is_empty(), "introducao leva a vila sem NPCs")
			vila_i = 2; escolher_vila()
			afirmar(loja_aberta == "geral", "placa LOJA abre a loja")
			var moedas_antes := moedas
			loja_i = 0; escolher_loja()
			afirmar(moedas == moedas_antes - 30 and pocoes_vida == 4, "compra pocao na loja")
			loja_aberta = ""
			vila_i = 0; escolher_vila()
			afirmar(estado == "fases", "placa FASES abre selecao de fases")
			fases_i = 1; escolher_fase()
			afirmar(estado == "fases", "fase travada nao abre")
			fases_i = 0; escolher_fase()
			afirmar(estado == "jogo" and fase_id == 0, "fase 1-1 comeca")
			pos.x = 950.0
			atualizar_mundo(0.016)
			afirmar(inimigos.size() == 3, "onda 1 nasce")
			for e in inimigos:
				e.x = pos.x + 120.0; e.lane = pos.y
			ataque_cd = 0.0; atacar()
			afirmar(combo >= 1, "combo conta acertos")
			for e in inimigos:
				ferir_inimigo(e, 999.0, 0.0)
			afirmar(vivos_no_plano() == 0, "onda derrotada")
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
			onda_atual = ondas.size()
			atualizar_mundo(0.016)
			afirmar(portal_aberto, "portal abre com ondas limpas")
			pos.x = portal_x
			atualizar_mundo(0.016)
			afirmar(portal_transicao_t >= 0.0 and fases_liberadas >= 2 and estrelas[0] >= 1, "entrar no portal destrava a 1-2 ja na transicao")
			teste_entrar_portal()
			afirmar(estado == "resultado" and resultado.vitoria, "transicao do portal leva ao resultado")
			afirmar(resultado_itens()[0] == "Próxima fase", "resultado oferece PROXIMA FASE")
			toque_pressionado(rect_resultado_item(0, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 1, "botao PROXIMA FASE entra direto na 1-2")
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
			teste_entrar_portal()
			afirmar(estado == "resultado" and resultado.vitoria, "ato 1 completo")
			afirmar(fases_liberadas >= 4, "ato 2 destravado ao completar o ato 1")
			# Atos 2 e 3 inteiros: ondas limpas -> portal; chefes derrotados
			for fid in [3, 4, 5, 6, 7, 8, 9, 10, 11]:
				iniciar_fase(fid)
				afirmar(fase_id == fid and estado == "jogo", "fase %s comeca" % FASES[fid].nome)
				if FASES[fid].chefe != "":
					afirmar(chefe.size() > 0 and not chefe.morto, "chefe %s presente" % chefe.nome)
					if fid == 5:
						chefe.padrao = 1; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var pedras := 0
						for pr in projeteis:
							if pr.tipo == "pedra": pedras += 1
						afirmar(pedras == 3, "gargula ancia dispara rajada de 3 pedras")
						chefe.padrao = 2; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var geleias := 0
						for e2 in inimigos:
							if e2.tipo == "geleia" and not e2.morto: geleias += 1
						afirmar(geleias == 2, "gargula ancia invoca geleias")
						projeteis.clear(); inimigos.clear()
					if fid == 11:
						# succao da fenda puxa o Lior e invoca aparicoes
						pos.x = chefe.x - 520.0; pos.y = chefe.lane
						chefe.padrao = 1; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var invocados := 0
						for e4 in inimigos:
							if not e4.morto: invocados += 1
						afirmar(invocados == 2, "malakhor invoca pela fenda na succao")
						var x_antes_succao := pos.x
						for i in 30:
							atualizar_chefe(1.0 / 60.0)
						afirmar(pos.x > x_antes_succao + 60.0, "succao da fenda puxa o Lior")
						chefe.padrao = 2; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var orbes := 0
						for pr2 in projeteis:
							if pr2.tipo == "fenda": orbes += 1
						afirmar(orbes == 3, "malakhor dispara 3 orbes da fenda")
						projeteis.clear(); inimigos.clear()
						pos.x = chefe.x - 520.0
					if fid == 8:
						chefe.padrao = 2; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var saqueadores := 0
						for e3 in inimigos:
							if e3.tipo == "saqueador" and not e3.morto: saqueadores += 1
						afirmar(saqueadores == 2, "soldado gigante invoca saqueadores")
						inimigos.clear()
					ferir_chefe(chefe.hp_max * 0.55)
					afirmar(chefe.fase2 and plano_cinzas, "chefe %s vai para as Cinzas na 2a fase" % chefe.nome)
					ferir_chefe(99999.0)
					afirmar(chefe.morto and portal_aberto, "chefe %s derrotado abre o portal" % chefe.nome)
				else:
					onda_atual = ondas.size()
					atualizar_mundo(0.016)
					afirmar(portal_aberto, "portal abre na fase %s" % FASES[fid].nome)
				teste_entrar_portal()
				afirmar(estado == "resultado" and resultado.vitoria, "fase %s completa" % FASES[fid].nome)
				afirmar(estrelas[fid] >= 1, "estrelas salvas na fase %s" % FASES[fid].nome)
			afirmar(fases_liberadas == 12, "atos 1 a 4 completos liberam tudo")
			afirmar(resultado.get("final", false), "vitoria sobre Malakhor marca o final")
			toque_pressionado(rect_resultado_item(0, tela).get_center(), 1)
			afirmar(estado == "vila", "resultado VOLTAR A VILA no toque")
	print("TESTE ", teste_modo, ": ", teste_ok, "/", teste_total)
	get_tree().quit(0 if teste_ok == teste_total else 1)

func preparar_shot() -> void:
	var base_shot := shot_nome.replace("-2220", "")
	usar_touch = base_shot in ["combate", "fenda-luz", "fenda-cinzas", "chefe", "portal", "portal-fechado", "portal-cinzas", "portal-fechado-cinzas", "portal-abertura", "montanha-luz", "montanha-cinzas", "ruinas-luz", "ruinas-cinzas", "chefe-gargula", "chefe-pedra", "lago-luz", "lago-cinzas", "deserto-luz", "deserto-cinzas", "chefe-malakhor", "chefe-malakhor-cinzas", "andar1", "andar2", "andar3", "combo1", "combo2", "combo3", "esquerda", "dano", "queda", "morte", "giro", "rolar"]
	match base_shot:
		"menu", "vila-menu":
			entrar_vila()
			moedas = 342; pocoes_vida = 4; pocoes_mana = 3; nivel = 5
			vila_i = 0
		"confirmar":
			entrar_vila()
			confirmar_novo = true
			confirmar_i = 1
		"andar1", "andar2", "andar3":
			# sequencia de locomocao: direita segurada, quadros e posicao mudam
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			joy_ativo = true; joy_vec = Vector2(1, 0)
			var passos: int = {"andar1": 45, "andar2": 120, "andar3": 260}[base_shot]
			for i in passos:
				atualizar_mundo(1.0 / 60.0)
			andando = true
			joy_ativo = false; joy_vec = Vector2.ZERO
		"vila":
			entrar_vila()
		"loja":
			entrar_vila()
			loja_aberta = "geral"
			loja_i = 0
		"portal", "portal-fechado", "portal-cinzas", "portal-fechado-cinzas", "portal-abertura":
			iniciar_fase(0)
			onda_atual = ondas.size()
			portal_aberto = not base_shot.contains("fechado")
			if base_shot == "portal-abertura":
				portal_abertura_t = 0.58
			plano_cinzas = base_shot.contains("cinzas")
			objetivo = "ENTRE NO PORTAL" if portal_aberto else "DERROTE AS ONDAS E ALCANCE O PORTAL"
			pos = Vector2(portal_x - 560.0, 150)
			camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.42, 0.0, maxf(0.0, mundo_largura - get_viewport_rect().size.x + 460.0))
			tempo = 2.35
			invencivel_t = 99.0
			shot_congelado = true
		"fases":
			entrar_vila()
			fases_liberadas = 10
			estrelas = [3, 3, 2, 3, 2, 1, 3, 2, 1, 0, 0, 0]
			estado = "fases"
			fases_i = 9
		"montanha-luz", "montanha-cinzas":
			iniciar_fase(3)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1800, 145)
			criar_inimigo("lobo", "luz", 2070, 130)
			criar_inimigo("arqueiro", "luz", 2350, 100)
			criar_inimigo("aparicao", "cinzas", 1550, 170)
			criar_inimigo("fogo", "cinzas", 2150, 95)
			criar_inimigo("gargula", "cinzas", 2450, 150)
			if base_shot == "montanha-cinzas":
				plano_cinzas = true
		"ruinas-luz", "ruinas-cinzas":
			iniciar_fase(6)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1800, 145)
			criar_inimigo("saqueador", "luz", 2060, 130)
			criar_inimigo("pedra", "luz", 2380, 110)
			criar_inimigo("aparicao", "cinzas", 1540, 170)
			criar_inimigo("fogo", "cinzas", 2140, 95)
			criar_inimigo("gargula", "cinzas", 2460, 150)
			if base_shot == "ruinas-cinzas":
				plano_cinzas = true
		"chefe-gargula":
			iniciar_fase(5)
			pos = Vector2(1500, 150)
			chefe.x = 2080.0
			chefe.hp = chefe.hp_max * 0.68
			chefe.cd = 99.0; invencivel_t = 99.0
			combo = 9; combo_t = 2.4
		"chefe-pedra":
			iniciar_fase(8)
			pos = Vector2(1450, 155)
			chefe.x = 2100.0
			chefe.hp = chefe.hp_max * 0.6
			chefe.cd = 99.0; invencivel_t = 99.0
			combo = 11; combo_t = 2.4
		"rolar":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1500, 165)
			criar_inimigo("saqueador", "luz", 1900, 140)
			rolar_t = 0.15
			shot_congelado = true
		"giro":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1500, 165)
			criar_inimigo("saqueador", "luz", 1850, 140)
			criar_inimigo("geleia", "luz", 1180, 205)
			habilidade_tipo = "giro"
			habilidade_t = 0.3
			shot_congelado = true
		"dano", "queda", "morte":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1700, 155)
			criar_inimigo("saqueador", "luz", 1980, 150)
			shot_congelado = true
			if base_shot == "dano":
				dano_flash_t = 0.24
			elif base_shot == "queda":
				queda_t = 0.5
			else:
				morte_t = 0.72
		"esquerda":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1900, 155)
			facing = -1
			vel = Vector2(-430, 0)
			andando = true
			anim_t = 240.0
			criar_inimigo("saqueador", "luz", 1500, 150)
		"combo1", "combo2", "combo3":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1500, 165)
			criar_inimigo("saqueador", "luz", 1960, 140)
			criar_inimigo("geleia", "luz", 1180, 205)
			var golpes: int = {"combo1": 1, "combo2": 2, "combo3": 3}[base_shot]
			combo_passo = golpes
			ataque_t = 0.28 if golpes == 3 else 0.14
			combo = 7 + golpes; combo_t = 3.0
			shot_congelado = true
			numeros.append({"x": inimigos[0].x, "lane": 145.0, "altura": 260.0, "texto": "CRÍTICO 41", "t": 0.12, "cor": Color(1, 0.62, 0.25), "dx": 30.0, "tam": 70})
			spawn_recompensas(inimigos[0].x, 145)
			for r in recompensas_fx:
				r.t = 0.25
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
				fenda_fx_t = 0.36
			shot_congelado = true
		"chefe":
			iniciar_fase(2)
			pos = Vector2(1650, 150)
			chefe.x = 2150.0
			chefe.hp = chefe.hp_max * 0.72
			chefe.cd = 99.0; invencivel_t = 99.0
			combo = 8; combo_t = 2.4
		"lago-luz", "lago-cinzas":
			iniciar_fase(9)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1800, 150)
			criar_inimigo("geleia", "luz", 2080, 170)
			criar_inimigo("arqueiro", "luz", 2400, 110)
			criar_inimigo("fogo", "cinzas", 2120, 100)
			criar_inimigo("aparicao", "cinzas", 1520, 175)
			if base_shot == "lago-cinzas":
				plano_cinzas = true
		"deserto-luz", "deserto-cinzas":
			iniciar_fase(10)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1800, 150)
			criar_inimigo("escaravelho", "luz", 2100, 175)
			criar_inimigo("saqueador", "luz", 2420, 115)
			criar_inimigo("planta", "cinzas", 2140, 120)
			criar_inimigo("aparicao", "cinzas", 1520, 180)
			if base_shot == "deserto-cinzas":
				plano_cinzas = true
		"chefe-malakhor", "chefe-malakhor-cinzas":
			iniciar_fase(11)
			pos = Vector2(1450, 155)
			chefe.x = 2150.0
			chefe.hp = chefe.hp_max * 0.66
			chefe.cd = 99.0; invencivel_t = 99.0
			combo = 13; combo_t = 2.4
			if base_shot == "chefe-malakhor-cinzas":
				chefe.fase2 = true
				plano_cinzas = true
				chefe.estado = "preparar"; chefe.padrao = 1; chefe.t = 0.3
		"resultado":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 187.0, "moedas": 214, "fase": 0, "bonus": 40}
			estado = "resultado"
		"vitoria":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 412.0, "moedas": 1450, "fase": 11, "bonus": 145, "final": true}
			estado = "resultado"
		"pausa":
			iniciar_fase(0)
			pos = Vector2(1500, 140)
			criar_inimigo("saqueador", "luz", 1750, 130)
			abrir_pausa()
	camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.42, 0.0, maxf(0.0, mundo_largura - get_viewport_rect().size.x + 460.0))
	queue_redraw()
