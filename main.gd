extends Node2D
# Echoes of Aethel: O Véu Partido — 0.4.0-beta
# Aventura top-down: vila, floresta, Santuário da Terra, dois mundos.
const T := 64.0
const VERSAO := "0.6.0-beta"
var fonte: Font
var tex_cache := {}
var estado := "titulo" # titulo menu intro comojogar jogo dialogo pausa ajustes teclas gameover final
var tempo := 0.0
var tempo_jogo := 0.0
# jogador
var pos := Vector2(1408, 1088)
var dir := Vector2.DOWN
var dir_nome := "frente"
var vida := 6
var vida_max := 6
var moedas := 0
var gemas := 0
var chaves := 0
var chave_chefe := false
var tem_bussola := false
var tem_luvas := false
var plano_cinzas := false
var invencivel := 0.0
var ataque_t := -1.0
var ataque_dir := Vector2.DOWN
var rolando_t := -1.0
var rolar_dir := Vector2.DOWN
var andando := false
var anim_t := 0.0
var passo_t := 0.0
var knock := Vector2.ZERO
# mundo
var area := "vila"
var area_dados := {}
var objetos: Array = []
var solidos: Array = []
var npcs: Array = []
var animais: Array = []
var inimigos: Array = []
var projeteis: Array = []
var coletaveis: Array = []
var particulas: Array = []
var blocos: Array = []
var baus: Array = []
var portas: Array = []
var interruptores: Array = []
var placas: Array = []
var saidas: Array = []
var espinhos: Array = []
var aguas: Array = []
var flags := {}
var objetivo := ""
var lugar_nome := ""
var lugar_t := 0.0
var aviso := ""
var aviso_t := 0.0
var fenda_t := -1.0
var fenda_para_cinzas := false
var transicao_t := -1.0
var transicao_para := ""
var transicao_pos := Vector2.ZERO
var camera := Vector2.ZERO
var escala_mundo := 1.0

func zoom_atual() -> float:
	if area.begins_with("int-"): return 1.38
	if area.length() == 2 and area.begins_with("s"): return 1.32
	return 1.42
var checkpoint := {"area": "vila", "pos": Vector2(1408, 1088), "cinzas": false}
var chefe := {}
var chefe_ativo := false
# dialogo / menus
var dialogo_nome := ""
var dialogo_falas: Array = []
var dialogo_i := 0
var dialogo_ao_fechar := ""
var menu_i := 0
var ui_pilha: Array = []
var ui_fade := 0.0
var pausa_i := 0
var intro_i := 0
var item_obtido := {}
var item_t := -1.0
# ajustes / teclas
var vol_musica := 0.8
var vol_sfx := 0.9
var tela_cheia := true
var teclas := {"atacar": KEY_Z, "bussola": KEY_X, "rolar": KEY_SHIFT, "falar": KEY_E, "pausa": KEY_ESCAPE}
var capturando_tecla := ""
var ajustes_i := 0
# audio
var musica_player: AudioStreamPlayer
var musica_atual := ""
var sfx_players: Array = []
var sfx_i := 0
# touch
var toques := {}
var joy_ativo := false
var joy_id := -1
var joy_base := Vector2.ZERO
var joy_vec := Vector2.ZERO
var botoes_touch := {}
var usar_touch := false
var teste_modo := ""
var teste_ok := 0
var teste_total := 0
var shot_nome := ""
var shot_frames := 0

func tex(caminho: String) -> Texture2D:
	if not tex_cache.has(caminho):
		tex_cache[caminho] = load(caminho)
	return tex_cache[caminho]

func _ready() -> void:
	fonte = load("res://assets/fonte/Fonte_de_Aventura.ttf")
	randomize()
	carregar_ajustes()
	configurar_entrada()
	musica_player = AudioStreamPlayer.new()
	add_child(musica_player)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--teste="):
			teste_modo = a.trim_prefix("--teste=")
		if a.begins_with("--shot="):
			shot_nome = a.trim_prefix("--shot=")
	if OS.has_feature("android") or OS.has_feature("ios"):
		usar_touch = true
	if tela_cheia and not OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	tocar_musica("menu-tema")
	if teste_modo != "":
		await get_tree().create_timer(0.3).timeout
		rodar_teste()
	if shot_nome != "":
		preparar_shot()

func configurar_entrada() -> void:
	var mapa := {
		"mover_cima": [KEY_W, KEY_UP], "mover_baixo": [KEY_S, KEY_DOWN],
		"mover_esquerda": [KEY_A, KEY_LEFT], "mover_direita": [KEY_D, KEY_RIGHT],
		"atacar": [teclas.atacar, KEY_J], "bussola": [teclas.bussola, KEY_K],
		"rolar": [teclas.rolar, KEY_L], "falar": [teclas.falar, KEY_ENTER],
		"pausa": [teclas.pausa, KEY_P],
	}
	for acao in mapa:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		InputMap.action_erase_events(acao)
		for k in mapa[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(acao, ev)
	var joy := {"atacar": JOY_BUTTON_X, "bussola": JOY_BUTTON_Y, "rolar": JOY_BUTTON_B,
		"falar": JOY_BUTTON_A, "pausa": JOY_BUTTON_START}
	for acao in joy:
		var ev := InputEventJoypadButton.new()
		ev.button_index = joy[acao]
		InputMap.action_add_event(acao, ev)
	for acao_ui in ["ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right"]:
		if not InputMap.has_action(acao_ui):
			InputMap.add_action(acao_ui)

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

func tocar_musica(nome: String) -> void:
	if musica_atual == nome:
		return
	musica_atual = nome
	var stream: AudioStream = load("res://assets/audio/" + nome + ".ogg")
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	musica_player.stream = stream
	musica_player.volume_db = linear_to_db(maxf(vol_musica, 0.001)) - 4.0
	musica_player.play()

func sfx(nome: String, vol := 1.0) -> void:
	var p: AudioStreamPlayer = sfx_players[sfx_i]
	sfx_i = (sfx_i + 1) % sfx_players.size()
	p.stream = load("res://assets/audio/" + nome + ".wav")
	p.volume_db = linear_to_db(maxf(vol_sfx * vol, 0.001))
	p.play()

func musica_da_area() -> String:
	if chefe_ativo:
		return "batalha"
	if plano_cinzas:
		return "cinzas-vila" if area in ["vila", "floresta"] else "cinzas"
	match area:
		"vila": return "vila"
		"floresta": return "floresta"
		_: return "dungeon-santuario"

func existe_save() -> bool:
	return FileAccess.file_exists("user://save.cfg")

func salvar_jogo() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "versao", VERSAO)
	cfg.set_value("jogo", "area", area)
	cfg.set_value("jogo", "pos_x", pos.x)
	cfg.set_value("jogo", "pos_y", pos.y)
	cfg.set_value("jogo", "cinzas", plano_cinzas)
	cfg.set_value("jogo", "vida", vida)
	cfg.set_value("jogo", "vida_max", vida_max)
	cfg.set_value("jogo", "moedas", moedas)
	cfg.set_value("jogo", "gemas", gemas)
	cfg.set_value("jogo", "chaves", chaves)
	cfg.set_value("jogo", "chave_chefe", chave_chefe)
	cfg.set_value("jogo", "bussola", tem_bussola)
	cfg.set_value("jogo", "luvas", tem_luvas)
	cfg.set_value("jogo", "tempo", tempo_jogo)
	cfg.set_value("jogo", "objetivo", objetivo)
	cfg.set_value("jogo", "flags", JSON.stringify(flags))
	cfg.set_value("jogo", "checkpoint_area", checkpoint.area)
	cfg.set_value("jogo", "checkpoint_x", checkpoint.pos.x)
	cfg.set_value("jogo", "checkpoint_y", checkpoint.pos.y)
	cfg.set_value("jogo", "checkpoint_cinzas", checkpoint.cinzas)
	cfg.save("user://save.cfg")

func carregar_jogo() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://save.cfg") != OK:
		return false
	area = cfg.get_value("jogo", "area", "vila")
	pos = Vector2(cfg.get_value("jogo", "pos_x", 1408), cfg.get_value("jogo", "pos_y", 1088))
	plano_cinzas = cfg.get_value("jogo", "cinzas", false)
	vida_max = cfg.get_value("jogo", "vida_max", 6)
	vida = clampi(cfg.get_value("jogo", "vida", vida_max), 1, vida_max)
	moedas = cfg.get_value("jogo", "moedas", 0)
	gemas = cfg.get_value("jogo", "gemas", 0)
	chaves = cfg.get_value("jogo", "chaves", 0)
	chave_chefe = cfg.get_value("jogo", "chave_chefe", false)
	tem_bussola = cfg.get_value("jogo", "bussola", false)
	tem_luvas = cfg.get_value("jogo", "luvas", false)
	tempo_jogo = cfg.get_value("jogo", "tempo", 0.0)
	objetivo = cfg.get_value("jogo", "objetivo", "")
	var f = JSON.parse_string(cfg.get_value("jogo", "flags", "{}"))
	flags = f if f is Dictionary else {}
	checkpoint = {"area": cfg.get_value("jogo", "checkpoint_area", "vila"),
		"pos": Vector2(cfg.get_value("jogo", "checkpoint_x", 1408), cfg.get_value("jogo", "checkpoint_y", 1088)),
		"cinzas": cfg.get_value("jogo", "checkpoint_cinzas", false)}
	# migracao do save da 0.3.0: bau da floresta aberto = bussola obtida
	if cfg.get_value("jogo", "bau_aberto", false) and not tem_bussola:
		tem_bussola = true
		flags["bau_bussola"] = true
	if area == "" or area == "interior":
		area = "vila"
	return true

func novo_jogo() -> void:
	vida = 6
	vida_max = 6
	moedas = 0
	gemas = 0
	chaves = 0
	chave_chefe = false
	tem_bussola = false
	tem_luvas = false
	plano_cinzas = false
	tempo_jogo = 0.0
	flags = {}
	objetivo = "Fale com os moradores da vila"
	checkpoint = {"area": "vila", "pos": Vector2(1408, 1088), "cinzas": false}
	entrar_area("vila", Vector2(1408, 1088))
	salvar_jogo()

# ---------------------------------------------------------------- areas
func obj(textura: String, x: float, y: float, altura: float, col_largura := 0.0, mundo := "ambos", cor := Color.WHITE) -> void:
	var coll := Rect2()
	if col_largura > 0.0:
		var topo := altura * 0.72 if altura >= 140.0 else 34.0
		coll = Rect2(x - col_largura / 2.0, y - topo, col_largura, topo + 8.0)
	objetos.append({"tex": textura, "pos": Vector2(x, y), "h": altura, "coll": coll, "mundo": mundo, "cor": cor})

func solido_tiles(x: float, y: float, w: float, h: float, mundo := "ambos") -> void:
	solidos.append({"rect": Rect2(x * T, y * T, w * T, h * T), "mundo": mundo})

func arvores_borda(w: int, h: int, aberturas: Array, seca := false) -> void:
	for x in w:
		for y in [0, 1, h - 2, h - 1]:
			if Vector2i(x, y) in aberturas:
				continue
			var t := "cenario/arvore-seca.png" if seca else ("cenario/pinheiro.png" if (x + y) % 3 == 0 else "cenario/arvore-redonda.png")
			obj(t, x * T + 32, y * T + 58, 150)
	for y in h:
		for x in [0, 1, w - 2, w - 1]:
			if Vector2i(x, y) in aberturas:
				continue
			var t := "cenario/arvore-seca.png" if seca else ("cenario/pinheiro.png" if (x + y) % 3 == 1 else "cenario/arvore-redonda.png")
			obj(t, x * T + 32, y * T + 58, 150)
	for faixa in [[0, 0, w, 2], [0, h - 2, w, 2], [0, 0, 2, h], [w - 2, 0, 2, h]]:
		for tx in range(faixa[0], faixa[0] + faixa[2]):
			for ty in range(faixa[1], faixa[1] + faixa[3]):
				if Vector2i(tx, ty) not in aberturas:
					solido_tiles(tx, ty, 1, 1)

func entrar_area(nova: String, destino: Vector2) -> void:
	area = nova
	pos = destino
	projeteis.clear()
	coletaveis.clear()
	construir_area()
	camera = pos
	tocar_musica(musica_da_area())
	mostrar_lugar(area_dados.get("nome", ""))
	atualizar_objetivo()
	queue_redraw()

func atualizar_objetivo() -> void:
	if flags.get("chefe_derrotado", false):
		return
	if area.length() == 2 and area.begins_with("s"):
		return
	if not tem_bussola:
		if area == "floresta":
			objetivo = "Ache a Bússola de Vidro na clareira nordeste"
		elif area == "vila":
			if objetivo == "" or "Santuário" in objetivo:
				objetivo = "Fale com os moradores da vila"
		else:
			objetivo = "Volte à vila e siga para a Floresta dos Sinos"
	elif objetivo in ["", "Fale com os moradores da vila", "Ache a Bússola de Vidro na clareira nordeste",
			"Busque a Bússola de Vidro na clareira nordeste da floresta", "Explore a vila e fale com os moradores"]:
		objetivo = "Entre no Santuário da Terra ao sul da floresta"

func mostrar_lugar(nome: String) -> void:
	if nome != "":
		lugar_nome = nome
		lugar_t = 3.2

func mostrar_aviso(texto: String) -> void:
	aviso = texto
	aviso_t = 2.6

# --- maquina de estados da UI: UMA tela/painel por vez ---
func abrir_painel(novo: String) -> void:
	ui_pilha.append(estado)
	estado = novo
	ui_fade = 0.16
	queue_redraw()

func voltar_painel(padrao := "menu") -> void:
	estado = str(ui_pilha.pop_back()) if not ui_pilha.is_empty() else padrao
	ui_fade = 0.16
	queue_redraw()

func ir_tela(novo: String) -> void:
	ui_pilha.clear()
	estado = novo
	ui_fade = 0.16
	queue_redraw()

func construir_area() -> void:
	objetos.clear()
	solidos.clear()
	npcs.clear()
	animais.clear()
	inimigos.clear()
	blocos.clear()
	baus.clear()
	portas.clear()
	interruptores.clear()
	placas.clear()
	saidas.clear()
	espinhos.clear()
	aguas.clear()
	chefe_ativo = false
	chefe = {}
	match area:
		"vila": construir_vila()
		"floresta": construir_floresta()
		"montanha", "palacio", "lago", "deserto", "ruinas": construir_regiao(area)
		"s1", "s2", "s3", "s4", "s5", "s6", "s7": construir_santuario(area)
		_: construir_interior(area)
	gerar_inimigos()

func npc(nome: String, prefixo: String, x: float, y: float, falas: String) -> void:
	npcs.append({"nome": nome, "prefixo": prefixo, "pos": Vector2(x, y), "casa": Vector2(x, y),
		"falas": falas, "dir": Vector2.DOWN, "t": randf() * 3.0, "alvo": Vector2(x, y), "espera": randf() * 2.0, "andando": false})

func animal(tipo: String, x: float, y: float) -> void:
	animais.append({"tipo": tipo, "pos": Vector2(x, y), "casa": Vector2(x, y), "dir": Vector2.DOWN,
		"t": randf() * 3.0, "alvo": Vector2(x, y), "espera": randf() * 2.0, "andando": false})

func bau(id: String, x: float, y: float, conteudo: String, textura := "itens/bau-madeira-fechado.png") -> void:
	baus.append({"id": id, "pos": Vector2(x, y), "conteudo": conteudo, "tex": textura,
		"aberto": flags.get(id, false), "anim": 0.0})

func placa(x: float, y: float, titulo: String, texto: String) -> void:
	placas.append({"pos": Vector2(x, y), "titulo": titulo, "texto": texto})
	obj("cenario/placa.png", x, y, 74, 44)

func decorar_campo(semente: int, w: int, h: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente * 977
	var pecas := ["cenario/arbusto-flores.png", "cenario/cogumelos.png", "cenario/pedra.png",
		"cenario/arbusto-cortavel.png", "cenario/arvore-redonda.png", "cenario/arvore-florida.png"]
	for i in 240:
		var px := rng.randf_range(3.0, float(w - 3)) * T
		var py := rng.randf_range(3.4, float(h - 2.6)) * T
		if px > 18.5 * T and px < 25.5 * T:
			continue # caminho central livre
		if py > 10.5 * T and py < 16.5 * T and w <= 36:
			continue # caminho horizontal das regioes livre
		if circulo_colide(Vector2(px, py), 86.0):
			continue
		var peca: String = pecas[rng.randi_range(0, pecas.size() - 1)]
		var altura := 165.0 if "arvore" in peca else (96.0 if "pedra" in peca else 74.0)
		obj(peca, px, py, altura, 46.0 if "arvore" in peca else 0.0)

func construir_vila() -> void:
	area_dados = {"nome": "Vila de Aethel", "w": 44, "h": 30, "chao": "grama"}
	var aberturas: Array = []
	for x in range(20, 24):
		aberturas.append(Vector2i(x, 28))
		aberturas.append(Vector2i(x, 29))
		aberturas.append(Vector2i(x, 0))
		aberturas.append(Vector2i(x, 1))
	for y in range(13, 17):
		aberturas.append(Vector2i(0, y))
		aberturas.append(Vector2i(1, y))
		aberturas.append(Vector2i(42, y))
		aberturas.append(Vector2i(43, y))
	arvores_borda(44, 30, aberturas)
	# casas (4 + oficina do mestre)
	obj("cenario/oficina-eldan.png", 8 * T, 8.2 * T, 330, 380)
	obj("cenario/casa-telha.png", 16 * T, 7.6 * T, 300, 330)
	obj("cenario/loja-geral.png", 29 * T, 7.8 * T, 320, 420)
	obj("cenario/casa-palha.png", 36.5 * T, 9 * T, 300, 330)
	obj("cenario/loja-pocoes.png", 8 * T, 20 * T, 310, 400)
	obj("cenario/taverna.png", 36 * T, 20 * T, 330, 420)
	obj("cenario/ferreiro.png", 29 * T, 21 * T, 300, 420)
	obj("cenario/guilda.png", 16 * T, 21 * T, 300, 380)
	# fonte da praca
	obj("cenario/fonte.png", 22 * T, 15.4 * T, 300, 300)
	# bancas, bancos, horta, barris
	obj("cenario/banca-frutas.png", 18.6 * T, 13.2 * T, 150, 150)
	obj("cenario/banca-peixe.png", 25.6 * T, 13.2 * T, 150, 150)
	obj("cenario/banco.png", 19.4 * T, 17.6 * T, 70, 110)
	obj("cenario/banco.png", 24.8 * T, 17.6 * T, 70, 110)
	obj("cenario/horta.png", 12.5 * T, 12 * T, 130, 170)
	obj("cenario/barril.png", 30.8 * T, 10.4 * T, 84, 56)
	obj("cenario/caixa-madeira.png", 14.2 * T, 10.2 * T, 76, 62)
	obj("cenario/pote-barro.png", 34.6 * T, 17.4 * T, 66, 46)
	for p in [Vector2(5, 13), Vector2(12, 16), Vector2(33, 14), Vector2(39, 16), Vector2(6, 24), Vector2(38, 25), Vector2(13, 25), Vector2(31, 25)]:
		obj("cenario/arvore-florida.png" if int(p.x) % 2 == 0 else "cenario/arvore-redonda.png", p.x * T, p.y * T, 175, 52)
	for p in [Vector2(10, 15), Vector2(34, 12), Vector2(15, 18), Vector2(28, 18), Vector2(20, 23), Vector2(25, 24)]:
		obj("cenario/arbusto-flores.png", p.x * T, p.y * T, 72, 54)
	# arvores secas extras nas Cinzas (bloqueiam atalhos)
	obj("cenario/arvore-seca.png", 22 * T, 20.5 * T, 190, 60, "cinzas")
	obj("cenario/arvore-seca.png", 18 * T, 10.5 * T, 190, 60, "cinzas")
	decorar_campo(7, 44, 30)
	placa(22 * T, 18.6 * T, "Praça da Vila", "Vila de Aethel. Ao sul fica a Floresta dos Sinos. O Santuário da Terra dorme além das árvores.")
	placa(21.2 * T, 26.4 * T, "Caminho do Sul", "Floresta dos Sinos ao sul. Cuidado com saqueadores e geleias de cinzas.")
	placa(8 * T, 9.6 * T, "Oficina do Mestre Eldan", "Cartógrafo-mor de Aethel. Fechado desde o desaparecimento do mestre.")
	npc("Bram", "npc-dono-loja-geral", 27.4 * T, 11.6 * T, "bram")
	npc("Tilda", "npc-taverneiro", 34.4 * T, 16.8 * T, "tilda")
	npc("Gorin", "npc-ferreiro", 27.6 * T, 18.2 * T, "gorin")
	npc("Capitão Rurik", "guarda", 24.6 * T, 16.4 * T, "rurik")
	animal("gato", 20 * T, 16.8 * T)
	animal("galinha", 17 * T, 15 * T)
	animal("cao", 26 * T, 20 * T)
	# portas dos interiores
	saidas.append({"rect": Rect2(7.5 * T, 8.0 * T, 64, 40), "para": "int-oficina", "pos": Vector2(12 * T, 11.6 * T), "nome": "Oficina de Eldan"})
	saidas.append({"rect": Rect2(28.5 * T, 7.6 * T, 64, 40), "para": "int-loja", "pos": Vector2(12 * T, 11.6 * T), "nome": "Loja do Bram"})
	saidas.append({"rect": Rect2(7.5 * T, 19.8 * T, 64, 40), "para": "int-pocoes", "pos": Vector2(12 * T, 11.6 * T), "nome": "Poções da Lysa"})
	saidas.append({"rect": Rect2(35.5 * T, 19.8 * T, 64, 40), "para": "int-taverna", "pos": Vector2(12 * T, 11.6 * T), "nome": "Taverna da Tilda"})
	saidas.append({"rect": Rect2(20 * T, 29.2 * T, 4 * T, 60), "para": "floresta", "pos": Vector2(22 * T, 3.4 * T), "nome": "Floresta dos Sinos"})
	saidas.append({"rect": Rect2(20 * T, 0, 4 * T, 56), "para": "montanha", "pos": Vector2(18 * T, 22.6 * T), "nome": "Montanha do Norte"})
	saidas.append({"rect": Rect2(42.8 * T, 13 * T, 60, 4 * T), "para": "palacio", "pos": Vector2(3.4 * T, 13 * T), "nome": "Palácio de Aethel"})
	saidas.append({"rect": Rect2(0, 13 * T, 56, 4 * T), "para": "deserto", "pos": Vector2(32.6 * T, 13 * T), "nome": "Deserto do Cânion"})
	placa(22 * T, 4.2 * T, "Norte e Leste", "Ao norte, a Montanha e a torre de vigia. A leste, o Palácio cercado pelo rio. A oeste, o Deserto do Cânion.")

func construir_floresta() -> void:
	area_dados = {"nome": "Floresta dos Sinos", "w": 44, "h": 34, "chao": "floresta"}
	var aberturas: Array = []
	for x in range(20, 24):
		aberturas.append(Vector2i(x, 0))
		aberturas.append(Vector2i(x, 1))
		aberturas.append(Vector2i(x, 32))
		aberturas.append(Vector2i(x, 33))
	arvores_borda(44, 34, aberturas)
	# rio horizontal com ponte
	aguas.append(Rect2(2 * T, 16 * T, 40 * T, 2 * T))
	solido_tiles(2, 16, 18, 2)
	solido_tiles(24, 16, 18, 2)
	# arvores internas (corredores)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 150:
		var x := rng.randi_range(3, 40)
		var y := rng.randi_range(3, 30)
		if x >= 19 and x <= 24:
			continue
		if y >= 15 and y <= 18:
			continue
		if x >= 30 and y <= 9:
			continue # clareira do bau
		obj("cenario/pinheiro.png" if i % 3 == 0 else "cenario/arvore-redonda.png", x * T + 32, y * T + 58, 165, 50)
	for p in [Vector2(6, 8), Vector2(14, 12), Vector2(36, 22), Vector2(10, 24), Vector2(30, 27), Vector2(16, 28)]:
		obj("cenario/arbusto-cortavel.png", p.x * T, p.y * T, 84, 60)
	for p in [Vector2(8, 20), Vector2(33, 13), Vector2(13, 6), Vector2(38, 28)]:
		obj("cenario/cogumelos.png", p.x * T, p.y * T, 62, 40)
	obj("cenario/toco.png", 15 * T, 21 * T, 84, 70)
	obj("cenario/lenha.png", 28 * T, 24 * T, 80, 90)
	obj("cenario/pedra.png", 12 * T, 14 * T, 110, 96)
	# clareira do bau da bussola (nordeste), guardada
	decorar_campo(11, 44, 34)
	bau("bau_bussola", 35 * T, 5.6 * T, "bussola", "itens/bau-real-fechado.png")
	placa(22 * T, 5 * T, "Floresta dos Sinos", "Dizem que sinos tocam sozinhos quando uma fenda se abre. A clareira a nordeste guarda algo antigo.")
	placa(22 * T, 29.6 * T, "Santuário da Terra", "Ao sul, a porta de pedra do Santuário Elemental da Terra. Só a Bússola de Vidro abre o caminho.")
	# portao de arvore seca na Luz bloqueando a saida sul; nas Cinzas o caminho abre
	obj("cenario/arvore-seca.png", 21 * T, 31.4 * T, 210, 90, "luz")
	obj("cenario/arvore-seca.png", 23 * T, 31.4 * T, 210, 90, "luz")
	saidas.append({"rect": Rect2(20 * T, 0, 4 * T, 50), "para": "vila", "pos": Vector2(22 * T, 27.6 * T), "nome": "Vila de Aethel"})
	saidas.append({"rect": Rect2(20 * T, 33.2 * T, 4 * T, 60), "para": "s1", "pos": Vector2(15 * T, 14.6 * T), "nome": "Santuário da Terra", "exige_bussola": true})


func saida_borda(lado: String, para: String, destino: Vector2, nome: String) -> void:
	var rect := Rect2()
	match lado:
		"n": rect = Rect2(16 * T, 0, 4 * T, 56)
		"s": rect = Rect2(16 * T, 25.2 * T, 4 * T, 60)
		"o": rect = Rect2(0, 11 * T, 56, 4 * T)
		"l": rect = Rect2(34.8 * T, 11 * T, 60, 4 * T)
	saidas.append({"rect": rect, "para": para, "pos": destino, "nome": nome})

func construir_regiao(qual: String) -> void:
	var nomes := {"montanha": "Montanha do Norte", "palacio": "Palácio de Aethel",
		"lago": "Lago do Sudeste", "deserto": "Deserto do Cânion", "ruinas": "Ruínas do Leste"}
	area_dados = {"nome": nomes[qual], "w": 36, "h": 26, "chao": "grama"}
	var aberturas: Array = []
	for x in range(16, 20):
		aberturas.append(Vector2i(x, 0)); aberturas.append(Vector2i(x, 1))
		aberturas.append(Vector2i(x, 24)); aberturas.append(Vector2i(x, 25))
	for y in range(11, 15):
		aberturas.append(Vector2i(0, y)); aberturas.append(Vector2i(1, y))
		aberturas.append(Vector2i(34, y)); aberturas.append(Vector2i(35, y))
	arvores_borda(36, 26, aberturas, qual in ["deserto", "ruinas"])
	match qual:
		"montanha":
			for p in [Vector2(6, 6), Vector2(11, 4), Vector2(26, 5), Vector2(31, 8), Vector2(8, 12), Vector2(29, 15), Vector2(13, 9)]:
				obj("cenario/pedra.png", p.x * T, p.y * T, 190, 150, "ambos", Color(0.82, 0.74, 0.68))
			obj("cenario/guilda.png", 18 * T, 7.6 * T, 380, 380, "ambos", Color(0.9, 0.88, 1.0))
			obj("cenario/cabana.png", 9 * T, 18 * T, 260, 300, "ambos", Color(1.05, 0.9, 0.78))
			obj("cenario/casa-palha.png", 27 * T, 19 * T, 280, 320, "ambos", Color(0.95, 0.85, 0.7))
			aguas.append(Rect2(23 * T, 10 * T, 2 * T, 9 * T))
			solido_tiles(23, 10, 2, 9)
			placa(18 * T, 12.4 * T, "Torre de Vigia", "Da torre se vê o reino inteiro: vila a oeste, palácio no centro, lago ao sudeste.")
			npc("Vigia Sana", "npc-ferreiro", 20.6 * T, 11.4 * T, "sana")
			animal("cao", 15 * T, 17 * T)
			saida_borda("s", "vila", Vector2(22 * T, 3.4 * T), "Vila de Aethel")
			saida_borda("l", "ruinas", Vector2(3.4 * T, 13 * T), "Ruínas do Leste")
		"palacio":
			aguas.append(Rect2(4 * T, 3 * T, 28 * T, 2 * T))
			aguas.append(Rect2(4 * T, 20 * T, 28 * T, 2 * T))
			solido_tiles(4, 3, 13, 2); solido_tiles(20, 3, 12, 2)
			solido_tiles(4, 20, 13, 2); solido_tiles(20, 20, 12, 2)
			obj("cenario/guilda.png", 18 * T, 10.4 * T, 460, 520, "ambos", Color(1.05, 1.0, 0.92))
			obj("cenario/casa-telha.png", 8 * T, 13 * T, 300, 330, "ambos", Color(0.92, 0.9, 1.08))
			obj("cenario/loja-geral.png", 28 * T, 13 * T, 310, 400, "ambos", Color(1.06, 0.95, 0.85))
			obj("cenario/fonte.png", 18 * T, 16.6 * T, 280, 280)
			obj("cenario/banca-frutas.png", 12.4 * T, 17.4 * T, 150, 150)
			obj("cenario/banca-peixe.png", 23.6 * T, 17.4 * T, 150, 150)
			npc("Capitão Rurik", "guarda", 15.4 * T, 15 * T, "rurik")
			npc("Guarda Breno", "guarda", 20.6 * T, 15 * T, "breno")
			npc("Pip", "npc-dono-loja-geral", 12.4 * T, 18.6 * T, "pip")
			npc("Nara", "npc-taverneiro", 23.6 * T, 18.6 * T, "nara")
			animal("gato", 18 * T, 19 * T)
			placa(18 * T, 13.8 * T, "Palácio de Aethel", "O rio abraça o palácio. Pontes ao norte e ao sul, ruínas a leste, lago ao sudeste.")
			saida_borda("o", "vila", Vector2(41.6 * T, 15 * T), "Vila de Aethel")
			saida_borda("l", "ruinas", Vector2(3.4 * T, 13 * T), "Ruínas do Leste")
			saida_borda("s", "lago", Vector2(18 * T, 3.4 * T), "Lago do Sudeste")
		"lago":
			aguas.append(Rect2(10 * T, 8 * T, 18 * T, 11 * T))
			solido_tiles(10, 8, 8, 11); solido_tiles(21, 8, 7, 11)
			solido_tiles(18, 8, 3, 4); solido_tiles(18, 15, 3, 4)
			bau("bau_lago", 19.5 * T, 13.4 * T, "moedas", "itens/bau-real-fechado.png")
			obj("cenario/cabana.png", 6 * T, 8 * T, 260, 300, "ambos", Color(0.9, 1.02, 0.95))
			obj("cenario/banca-peixe.png", 30 * T, 7 * T, 160, 160)
			npc("Pescadora Iara", "npc-taverneiro", 29 * T, 9.4 * T, "iara")
			animal("galinha", 7 * T, 15 * T)
			animal("gato", 31 * T, 16 * T)
			placa(18 * T, 6.4 * T, "Lago do Sudeste", "Uma ilha no meio do lago guarda um segredo antigo. A ponte de terra leva até lá.")
			saida_borda("n", "palacio", Vector2(18 * T, 22.6 * T), "Palácio de Aethel")
			saida_borda("o", "deserto", Vector2(32.6 * T, 13 * T), "Deserto do Cânion")
		"deserto":
			for p in [Vector2(7, 6), Vector2(14, 9), Vector2(26, 6), Vector2(30, 15), Vector2(10, 19), Vector2(22, 20)]:
				obj("cenario/pedra.png", p.x * T, p.y * T, 170, 140, "ambos", Color(1.12, 0.92, 0.7))
			obj("cenario/cabana.png", 18 * T, 9 * T, 270, 310, "ambos", Color(1.1, 0.95, 0.78))
			obj("cenario/casa-palha.png", 9 * T, 15 * T, 280, 320, "ambos", Color(1.08, 0.98, 0.8))
			obj("cenario/banca-frutas.png", 24 * T, 14 * T, 150, 150, "ambos", Color(1.05, 0.95, 0.85))
			npc("Mercador Omar", "npc-dono-loja-geral", 24 * T, 15.6 * T, "omar")
			animal("cao", 16 * T, 17 * T)
			placa(18 * T, 12.6 * T, "Deserto do Cânion", "Areia, pedra e silêncio. A leste fica o lago; a nordeste, a vila.")
			saida_borda("l", "vila", Vector2(3.4 * T, 15 * T), "Vila de Aethel")
		"ruinas":
			for p in [Vector2(8, 7), Vector2(15, 5), Vector2(24, 8), Vector2(29, 14), Vector2(11, 17), Vector2(21, 19)]:
				obj("cenario/pedra.png", p.x * T, p.y * T, 180, 150, "ambos", Color(0.78, 0.76, 0.85))
			obj("cenario/guilda.png", 18 * T, 9 * T, 360, 420, "ambos", Color(0.72, 0.7, 0.8))
			obj("cenario/arvore-seca.png", 7 * T, 14 * T, 200, 60)
			obj("cenario/arvore-seca.png", 29 * T, 19 * T, 200, 60)
			bau("bau_ruinas", 18 * T, 15.4 * T, "moedas", "itens/bau-cinzas-fechado.png")
			npc("Estudiosa Vera", "npc-alquimista", 15 * T, 13.4 * T, "vera")
			animal("gato", 24 * T, 17 * T)
			placa(18 * T, 12.2 * T, "Ruínas do Leste", "Pedras de um templo anterior ao Véu. Nas Cinzas, os sussurros ficam mais altos.")
			saida_borda("o", "palacio", Vector2(32.6 * T, 13 * T), "Palácio de Aethel")
			saida_borda("s", "lago", Vector2(18 * T, 3.4 * T), "Lago do Sudeste")
	for p in [Vector2(6, 15), Vector2(30, 10), Vector2(12, 21), Vector2(27, 21)]:
		obj("cenario/arvore-seca.png", p.x * T, p.y * T, 195, 60, "cinzas")
	obj("cenario/arvore-seca.png", 18 * T, 18.6 * T, 195, 70, "cinzas")
	decorar_campo(qual.length() * 13, 36, 26)

func construir_interior(qual: String) -> void:
	var nomes := {"int-oficina": "Oficina de Eldan", "int-loja": "Loja do Bram",
		"int-pocoes": "Poções da Lysa", "int-taverna": "Taverna da Tilda"}
	area_dados = {"nome": nomes.get(qual, "Interior"), "w": 24, "h": 14, "chao": "interior"}
	solido_tiles(0, 0, 24, 2)
	solido_tiles(0, 13, 24, 1)
	solido_tiles(0, 0, 1, 14)
	solido_tiles(23, 0, 1, 14)
	obj("interiores/tapete.png", 12 * T, 10.2 * T, 270)
	match qual:
		"int-oficina":
			obj("interiores/escrivaninha.png", 6.4 * T, 5.4 * T, 210, 280)
			obj("interiores/estante-pergaminhos.png", 17.6 * T, 5.2 * T, 300, 170)
			obj("interiores/mapa-quadro.png", 12 * T, 3.6 * T, 170)
			obj("interiores/lareira.png", 20.8 * T, 5.6 * T, 250, 250)
			obj("interiores/cadeira-balanco.png", 4.4 * T, 9.4 * T, 170, 110)
			obj("interiores/mesinha-livro.png", 19.4 * T, 9.6 * T, 160, 140)
			obj("interiores/planta.png", 3.2 * T, 5.8 * T, 160, 90)
			placas.append({"pos": Vector2(6.4 * T, 6.6 * T), "titulo": "Mesa de Eldan",
				"texto": "Mapas pela metade e uma nota: a fenda da floresta guarda a bússola. Não confie no reflexo, Lior."})
		"int-loja":
			obj("interiores/prateleira.png", 5.6 * T, 5.2 * T, 290, 310)
			obj("interiores/prateleira.png", 18.4 * T, 5.2 * T, 290, 310)
			obj("interiores/mesa.png", 12 * T, 7.6 * T, 180, 300)
			obj("interiores/barril.png", 4.2 * T, 9.8 * T, 150, 105)
			obj("interiores/caixa.png", 19.8 * T, 9.8 * T, 140, 120)
			obj("interiores/planta.png", 21.2 * T, 7.4 * T, 160, 90)
			npc("Bram", "npc-dono-loja-geral", 12 * T, 6.2 * T, "bram")
		"int-pocoes":
			obj("interiores/prateleira.png", 6 * T, 5.2 * T, 290, 310)
			obj("interiores/mesinha-livro.png", 16.4 * T, 7.4 * T, 170, 150)
			obj("interiores/planta.png", 20 * T, 6 * T, 170, 95)
			obj("interiores/planta.png", 3.6 * T, 9.6 * T, 160, 90)
			obj("interiores/cadeira-balanco.png", 19.6 * T, 10.2 * T, 170, 110)
			obj("interiores/barril.png", 10.4 * T, 10.4 * T, 150, 105)
			npc("Lysa", "npc-alquimista", 12.4 * T, 7.6 * T, "lysa")
		"int-taverna":
			obj("interiores/mesa.png", 6.2 * T, 7.6 * T, 180, 300)
			obj("interiores/mesa-vertical.png", 17.8 * T, 7.6 * T, 230, 170)
			obj("interiores/lareira.png", 12 * T, 5.2 * T, 260, 260)
			obj("interiores/barril.png", 20.6 * T, 10.4 * T, 150, 105)
			obj("interiores/barril.png", 3.8 * T, 10.4 * T, 150, 105)
			obj("interiores/banquinho.png", 9.6 * T, 10.2 * T, 110, 90)
			npc("Tilda", "npc-taverneiro", 12 * T, 9.2 * T, "tilda")
	var volta := {"int-oficina": Vector2(8 * T, 9.4 * T), "int-loja": Vector2(29 * T, 9.2 * T),
		"int-pocoes": Vector2(8 * T, 21.4 * T), "int-taverna": Vector2(36 * T, 21.4 * T)}
	saidas.append({"rect": Rect2(11.4 * T, 12.6 * T, 1.2 * T, 50), "para": "vila",
		"pos": volta.get(qual, Vector2(22 * T, 18 * T)), "nome": "Vila de Aethel"})

func parede_sala(w: int, h: int, portas_abertas: Array) -> void:
	# bordas solidas com vaos nas portas: "n","s","l","o"
	if "n" in portas_abertas:
		solido_tiles(0, 0, 13, 2)
		solido_tiles(17, 0, w - 17, 2)
	else:
		solido_tiles(0, 0, w, 2)
	if "s" in portas_abertas:
		solido_tiles(0, h - 1, 13, 1)
		solido_tiles(17, h - 1, w - 17, 1)
	else:
		solido_tiles(0, h - 1, w, 1)
	if "o" in portas_abertas:
		solido_tiles(0, 0, 1, 7)
		solido_tiles(0, 10, 1, h - 10)
	else:
		solido_tiles(0, 0, 1, h)
	if "l" in portas_abertas:
		solido_tiles(w - 1, 0, 1, 7)
		solido_tiles(w - 1, 10, 1, h - 10)
	else:
		solido_tiles(w - 1, 0, 1, h)

func porta(id: String, x: float, y: float, tipo: String) -> void:
	portas.append({"id": id, "pos": Vector2(x, y), "tipo": tipo, "aberta": flags.get(id, false)})

func bloco(id: String, tx: int, ty: int, tipo: String, mundo := "ambos") -> void:
	var salvo = flags.get("bloco_" + area + "_" + id, null)
	var p := Vector2(tx * T + 32, ty * T + 32)
	if salvo is Array and salvo.size() == 2:
		p = Vector2(float(salvo[0]), float(salvo[1]))
	blocos.append({"id": id, "pos": p, "alvo": p, "tipo": tipo, "mundo": mundo, "movendo": false})

func interruptor(id: String, x: float, y: float) -> void:
	interruptores.append({"id": id, "pos": Vector2(x, y), "pressionado": false})

func espinho_rect(x: float, y: float, w: float, h: float, mundo := "ambos") -> void:
	espinhos.append({"rect": Rect2(x * T, y * T, w * T, h * T), "mundo": mundo})

func construir_santuario(sala: String) -> void:
	var nomes := {"s1": "Santuário da Terra — Entrada", "s2": "Sala do Bloco Cinzento",
		"s3": "Sala do Canal", "s4": "Sala das Luvas", "s5": "Sala dos Dois Sinais",
		"s6": "Antecâmara", "s7": "Câmara do Guardião"}
	area_dados = {"nome": nomes[sala], "w": 30, "h": 17, "chao": "santuario"}
	match sala:
		"s1":
			parede_sala(30, 17, ["n", "s"])
			porta("porta_s1", 15 * T, 1.6 * T, "chave")
			bau("bau_chave1", 25 * T, 4 * T, "chave")
			bau("bau_coracao1", 4.6 * T, 4 * T, "coracao")
			placa(11 * T, 12 * T, "Santuário da Terra", "A bússola troca de plano. O que está preso num mundo pode estar livre no outro.")
			obj("cenario/pedra.png", 7 * T, 8 * T, 110, 96)
			obj("cenario/pedra.png", 23 * T, 10 * T, 110, 96)
			espinho_rect(13, 7, 4, 1)
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "floresta", "pos": Vector2(22 * T, 31.6 * T), "nome": "Floresta dos Sinos"})
			saidas.append({"rect": Rect2(13.4 * T, 0, 3.2 * T, 40), "para": "s2", "pos": Vector2(15 * T, 14.8 * T), "nome": nomes.s2, "porta": "porta_s1"})
		"s2":
			parede_sala(30, 17, ["n", "s"])
			porta("grade_s2", 15 * T, 1.6 * T, "grade")
			# interruptor cercado de espinhos na Luz; bloco so existe nas Cinzas
			interruptor("sw_s2", 22.5 * T, 8.5 * T)
			espinho_rect(20, 6, 5, 1, "luz")
			espinho_rect(20, 10, 5, 1, "luz")
			espinho_rect(20, 7, 1, 3, "luz")
			espinho_rect(24, 7, 1, 3, "luz")
			bloco("b1", 8, 8, "leve", "cinzas")
			placa(7 * T, 13 * T, "Sala do Bloco Cinzento", "O bloco só existe nas Cinzas. Empurre-o até o sinal dourado para erguer a grade.")
			obj("cenario/pedra.png", 5 * T, 5 * T, 110, 96)
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "s1", "pos": Vector2(15 * T, 3.2 * T), "nome": nomes.s1})
			saidas.append({"rect": Rect2(13.4 * T, 0, 3.2 * T, 40), "para": "s3", "pos": Vector2(15 * T, 14.8 * T), "nome": nomes.s3, "porta": "grade_s2"})
		"s3":
			parede_sala(30, 17, ["n", "s"])
			# canal de agua na Luz; seco nas Cinzas. interruptor de drenagem ao norte
			if not flags.get("drenado", false):
				aguas.append(Rect2(1 * T, 8 * T, 28 * T, 2 * T))
			interruptor("sw_drena", 15 * T, 4.5 * T)
			placa(7 * T, 13.4 * T, "Sala do Canal", "A água barra a Luz. Nas Cinzas o canal secou, mas a porta do norte só se abre na Luz. Drene o canal.")
			bau("bau_chave2", 25 * T, 13.6 * T, "chave")
			obj("cenario/pedra.png", 5 * T, 5 * T, 110, 96)
			obj("cenario/pedra.png", 25 * T, 5 * T, 110, 96)
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "s2", "pos": Vector2(15 * T, 3.2 * T), "nome": nomes.s2})
			saidas.append({"rect": Rect2(13.4 * T, 0, 3.2 * T, 40), "para": "s4", "pos": Vector2(15 * T, 14.8 * T), "nome": nomes.s4, "so_luz": true})
		"s4":
			parede_sala(30, 17, ["n", "s"])
			bau("bau_luvas", 6 * T, 4.6 * T, "luvas", "itens/bau-real-fechado.png")
			espinho_rect(4, 7, 5, 1)
			espinho_rect(21, 7, 5, 1)
			bloco("pesado1", 14, 3, "pesado")
			bloco("pesado2", 15, 3, "pesado")
			solido_tiles(12, 2, 2, 2)
			solido_tiles(16, 2, 2, 2)
			placa(22 * T, 13 * T, "Sala das Luvas", "Blocos pesados só cedem com as Luvas de Pedra. Empurre-os para abrir a passagem do norte.")
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "s3", "pos": Vector2(15 * T, 3.2 * T), "nome": nomes.s3})
			saidas.append({"rect": Rect2(13.4 * T, 0, 3.2 * T, 40), "para": "s5", "pos": Vector2(15 * T, 14.8 * T), "nome": nomes.s5})
		"s5":
			parede_sala(30, 17, ["n", "s"])
			porta("grade_s5", 22 * T, 1.6 * T, "grade")
			# divisoria: vao em cima na Luz, embaixo nas Cinzas
			solido_tiles(14, 5, 1, 11, "luz")
			solido_tiles(14, 2, 1, 11, "cinzas")
			interruptor("sw_s5a", 6.5 * T, 8.5 * T)
			interruptor("sw_s5b", 22.5 * T, 12.5 * T)
			bloco("b5", 9, 8, "leve")
			bau("bau_chave_chefe", 25 * T, 4 * T, "chave_chefe", "itens/bau-real-fechado.png")
			placa(6 * T, 14 * T, "Sala dos Dois Sinais", "Os dois sinais precisam estar apertados ao mesmo tempo. Um bloco pode segurar um deles.")
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "s4", "pos": Vector2(15 * T, 3.2 * T), "nome": nomes.s4})
			saidas.append({"rect": Rect2(20.4 * T, 0, 3.2 * T, 40), "para": "s6", "pos": Vector2(15 * T, 14.8 * T), "nome": nomes.s6, "porta": "grade_s5"})
		"s6":
			parede_sala(30, 17, ["n", "s"])
			porta("porta_chefe", 15 * T, 1.6 * T, "chefe")
			bau("bau_coracao2", 5 * T, 5 * T, "coracao")
			bau("bau_pocao", 25 * T, 5 * T, "pocao")
			placa(15 * T, 11 * T, "Antecâmara", "O Guardião de Pedra espera além da porta. Respire. O jogo salvou aqui.")
			obj("cenario/fonte.png", 15 * T, 7.6 * T, 210, 220)
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "s5", "pos": Vector2(22 * T, 3.2 * T), "nome": nomes.s5})
			saidas.append({"rect": Rect2(13.4 * T, 0, 3.2 * T, 40), "para": "s7", "pos": Vector2(15 * T, 14.4 * T), "nome": nomes.s7, "porta": "porta_chefe"})
		"s7":
			parede_sala(30, 17, ["s"])
			obj("cenario/pedra.png", 4 * T, 4 * T, 130, 110)
			obj("cenario/pedra.png", 26 * T, 4 * T, 130, 110)
			obj("cenario/pedra.png", 4 * T, 13 * T, 130, 110)
			obj("cenario/pedra.png", 26 * T, 13 * T, 130, 110)
			saidas.append({"rect": Rect2(13 * T, 16.2 * T, 4 * T, 50), "para": "s6", "pos": Vector2(15 * T, 3.4 * T), "nome": nomes.s6, "trava_chefe": true})
			if not flags.get("chefe_derrotado", false):
				iniciar_chefe()
			else:
				bau("bau_final", 15 * T, 5 * T, "final", "itens/bau-real-fechado.png")

func iniciar_chefe() -> void:
	chefe_ativo = true
	chefe = {"nome": "Vigília de Pedra, Guardião da Terra", "pos": Vector2(15 * T, 6 * T),
		"hp": 60, "hp_max": 60, "fase": 1, "t": 0.0, "estado": "persegue", "estado_t": 0.0,
		"dir": Vector2.DOWN, "flash": 0.0, "knock": Vector2.ZERO, "invoca_t": 6.0}
	sfx("chefe")
	mostrar_aviso("Vigília de Pedra despertou")

func gerar_inimigos() -> void:
	inimigos.clear()
	var lista: Array = []
	match area:
		"floresta":
			if plano_cinzas:
				lista = [["lobo", 12, 10], ["lobo", 30, 22], ["aparicao", 18, 24], ["fogo", 35, 12], ["aparicao", 8, 27]]
			else:
				lista = [["saqueador", 12, 10], ["geleia", 17, 13], ["arqueiro", 31, 20],
					["saqueador", 33, 8], ["geleia", 10, 23], ["arqueiro", 15, 27], ["escaravelho", 27, 12]]
		"montanha", "deserto", "ruinas":
			lista = [[ "saqueador", 10, 10], ["geleia", 26, 16]] if not plano_cinzas else [["lobo", 10, 10], ["fogo", 26, 16]]
		"lago":
			lista = [["geleia", 8, 18], ["escaravelho", 29, 19]] if not plano_cinzas else [["fogo", 8, 18], ["aparicao", 29, 19]]
		"s1":
			lista = [["geleia", 10, 10], ["escaravelho", 22, 6]] if not plano_cinzas else [["fogo", 10, 10], ["aparicao", 22, 6]]
		"s2":
			lista = [["saqueador", 8, 12], ["geleia", 24, 13]] if not plano_cinzas else [["lobo", 8, 12], ["fogo", 24, 13]]
		"s3":
			lista = [["arqueiro", 8, 12], ["arqueiro", 22, 12]] if not plano_cinzas else [["aparicao", 8, 12], ["aparicao", 22, 12]]
		"s4":
			lista = [["tanque", 15, 9], ["geleia", 22, 12]] if not plano_cinzas else [["gargula", 15, 9], ["fogo", 22, 12]]
		"s5":
			lista = [["saqueador", 8, 5], ["arqueiro", 24, 8]] if not plano_cinzas else [["lobo", 8, 5], ["aparicao", 24, 8]]
		"s6":
			lista = [["gargula", 8, 9], ["gargula", 22, 9]] if plano_cinzas else [["tanque", 8, 9]]
	for e in lista:
		criar_inimigo(e[0], Vector2(e[1] * T, e[2] * T))

func criar_inimigo(tipo: String, p: Vector2) -> void:
	var base := {"saqueador": [6, 95.0, 1], "geleia": [4, 55.0, 1], "arqueiro": [5, 70.0, 1],
		"escaravelho": [8, 60.0, 1], "lobo": [6, 150.0, 1], "aparicao": [6, 80.0, 1],
		"fogo": [4, 105.0, 1], "tanque": [18, 48.0, 2], "gargula": [12, 95.0, 2]}
	var b = base.get(tipo, [6, 80.0, 1])
	inimigos.append({"tipo": tipo, "pos": p, "casa": p, "hp": b[0], "vel": b[1], "dano": b[2],
		"dir": Vector2.DOWN, "t": randf() * 2.0, "tiro_t": randf() * 1.5 + 0.8, "flash": 0.0,
		"knock": Vector2.ZERO, "alvo": p, "espera": randf() * 1.5})

# ---------------------------------------------------------------- fisica
func mundo_ok(mundo: String) -> bool:
	return mundo == "ambos" or (mundo == "cinzas") == plano_cinzas

func retangulos_solidos() -> Array:
	var lista: Array = []
	for s in solidos:
		if mundo_ok(s.mundo):
			lista.append(s.rect)
	for o in objetos:
		if o.coll.size.x > 0 and mundo_ok(o.mundo):
			lista.append(o.coll)
	for b in baus:
		lista.append(Rect2(b.pos.x - 42, b.pos.y - 30, 84, 44))
	for p in portas:
		if not p.aberta:
			lista.append(Rect2(p.pos.x - 52, p.pos.y - 44, 104, 60))
	for b in blocos:
		if mundo_ok(b.mundo):
			lista.append(Rect2(b.pos.x - 30, b.pos.y - 30, 60, 60))
	if not flags.get("drenado", false):
		for a in aguas:
			if not plano_cinzas:
				lista.append(a)
	return lista

func circulo_colide(p: Vector2, raio: float, ignorar_bloco := {}) -> bool:
	for r in retangulos_solidos():
		if not ignorar_bloco.is_empty() and r.position == Vector2(ignorar_bloco.pos.x - 30, ignorar_bloco.pos.y - 30):
			continue
		var perto := Vector2(clampf(p.x, r.position.x, r.position.x + r.size.x),
			clampf(p.y, r.position.y, r.position.y + r.size.y))
		if p.distance_squared_to(perto) < raio * raio:
			return true
	return false

func mover_entidade(p: Vector2, delta_pos: Vector2, raio: float) -> Vector2:
	var passos := maxi(1, int(ceil(delta_pos.length() / 7.0)))
	var novo := p
	for i in passos:
		var passo := delta_pos / float(passos)
		var tentativa := Vector2(novo.x + passo.x, novo.y)
		if not circulo_colide(tentativa, raio):
			novo.x = tentativa.x
		tentativa = Vector2(novo.x, novo.y + passo.y)
		if not circulo_colide(tentativa, raio):
			novo.y = tentativa.y
	return novo

func posicao_livre_no_outro_mundo(p: Vector2) -> bool:
	var antes := plano_cinzas
	plano_cinzas = not plano_cinzas
	var livre := not circulo_colide(p, 16.0)
	plano_cinzas = antes
	return livre

func trocar_mundo() -> void:
	if not tem_bussola:
		mostrar_aviso("Você ainda não tem a Bússola de Vidro")
		sfx("fenda-negada", 0.7)
		return
	if fenda_t >= 0.0:
		return
	if not posicao_livre_no_outro_mundo(pos):
		mostrar_aviso("A fenda se fecha: há algo sólido no outro plano")
		sfx("fenda-negada")
		tremer(0.25)
		return
	fenda_t = 0.0
	fenda_para_cinzas = not plano_cinzas
	sfx("fenda")

var tremer_t := 0.0
func tremer(dur: float) -> void:
	tremer_t = maxf(tremer_t, dur)

func concluir_troca() -> void:
	plano_cinzas = fenda_para_cinzas
	gerar_inimigos()
	tocar_musica(musica_da_area())
	for i in 26:
		particulas.append({"pos": pos + Vector2(randf_range(-50, 50), randf_range(-90, 10)),
			"vel": Vector2(randf_range(-40, 40), randf_range(-90, -30)), "t": 0.0, "vida": randf_range(0.4, 0.9),
			"cor": Color(0.75, 0.6, 1.0) if plano_cinzas else Color(1.0, 0.85, 0.45), "tam": randf_range(3, 7)})
	if plano_cinzas:
		mostrar_aviso("Vale das Cinzas")
	else:
		mostrar_aviso("Reino da Luz")

# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
	tempo += delta
	if ui_fade > 0: ui_fade = maxf(0.0, ui_fade - delta)
	if lugar_t > 0: lugar_t -= delta
	if aviso_t > 0: aviso_t -= delta
	if tremer_t > 0: tremer_t -= delta
	if item_t >= 0:
		item_t += delta
		if item_t > 2.6:
			item_t = -1.0
			if dialogo_ao_fechar != "":
				var acao := dialogo_ao_fechar
				dialogo_ao_fechar = ""
				executar_acao_dialogo(acao)
	if estado == "jogo":
		tempo_jogo += delta
		atualizar_jogo(delta)
	elif estado in ["titulo", "menu", "intro", "comojogar", "gameover", "final"]:
		pass
	# transicao entre areas
	if transicao_t >= 0.0:
		transicao_t += delta
		if transicao_t >= 0.45 and transicao_para != "":
			entrar_area(transicao_para, transicao_pos)
			transicao_para = ""
		if transicao_t >= 0.9:
			transicao_t = -1.0
	# camera suave
	var alvo_cam := pos + dir * 36.0
	var w := float(area_dados.get("w", 44)) * T
	var h := float(area_dados.get("h", 30)) * T
	var tela := get_viewport_rect().size
	var vista := tela / zoom_atual()
	alvo_cam.x = clampf(alvo_cam.x, vista.x / 2.0, maxf(vista.x / 2.0, w - vista.x / 2.0))
	alvo_cam.y = clampf(alvo_cam.y, vista.y / 2.0, maxf(vista.y / 2.0, h - vista.y / 2.0))
	if w <= vista.x: alvo_cam.x = w / 2.0
	if h <= vista.y: alvo_cam.y = h / 2.0
	camera = camera.lerp(alvo_cam, minf(1.0, delta * 4.2))
	# garantia: Lior sempre enquadrado com margem, mesmo nas bordas
	var margem := Vector2(240.0, 200.0) / zoom_atual()
	camera.x = clampf(camera.x, pos.x - vista.x / 2.0 + margem.x, pos.x + vista.x / 2.0 - margem.x)
	camera.y = clampf(camera.y, pos.y - vista.y / 2.0 + margem.y, pos.y + vista.y / 2.0 - margem.y)
	if shot_nome != "":
		if shot_nome == "ataque":
			ataque_t = 0.16
		shot_frames += 1
		if shot_frames == 40:
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://shots/" + shot_nome + ".png")
			print("SHOT ", shot_nome, " ", img.get_size())
			get_tree().quit()
	queue_redraw()

func vetor_entrada() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_action_pressed("mover_esquerda"): v.x -= 1
	if Input.is_action_pressed("mover_direita"): v.x += 1
	if Input.is_action_pressed("mover_cima"): v.y -= 1
	if Input.is_action_pressed("mover_baixo"): v.y += 1
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.25:
		v = joy
	if joy_ativo and joy_vec.length() > 0.12:
		v = joy_vec
	return v.limit_length(1.0)

func atualizar_jogo(delta: float) -> void:
	if invencivel > 0: invencivel -= delta
	# fenda
	if fenda_t >= 0.0:
		fenda_t += delta
		if fenda_t >= 0.32 and plano_cinzas != fenda_para_cinzas:
			concluir_troca()
		if fenda_t >= 0.65:
			fenda_t = -1.0
	var entrada := vetor_entrada()
	andando = entrada.length() > 0.1 and ataque_t < 0.0
	if rolando_t >= 0.0:
		rolando_t += delta
		pos = mover_entidade(pos, rolar_dir * 560.0 * delta, 20.0)
		if rolando_t >= 0.38:
			rolando_t = -1.0
	elif ataque_t >= 0.0:
		ataque_t += delta
		pos = mover_entidade(pos, ataque_dir * 60.0 * delta, 20.0)
		if ataque_t >= 0.34:
			ataque_t = -1.0
	elif andando:
		dir = entrada.normalized()
		atualizar_dir_nome()
		anim_t += delta * (7.0 + entrada.length() * 4.0)
		var antes := pos
		pos = mover_entidade(pos, entrada * 265.0 * delta, 20.0)
		empurrar_blocos(entrada)
		passo_t -= delta
		if passo_t <= 0.0 and pos.distance_to(antes) > 0.5:
			passo_t = 0.34
			sfx("passo", 0.35)
	if knock.length() > 4.0:
		pos = mover_entidade(pos, knock * delta, 20.0)
		knock = knock.lerp(Vector2.ZERO, delta * 10.0)
	# espinhos
	for e in espinhos:
		if mundo_ok(e.mundo) and e.rect.has_point(pos):
			sofrer_dano(1, pos + Vector2(0, 70))
	# saidas
	if transicao_t < 0.0:
		for s in saidas:
			if s.rect.has_point(pos):
				if s.get("exige_bussola", false) and not tem_bussola:
					mostrar_aviso("A porta de pedra exige a Bússola de Vidro")
					pos.y = s.rect.position.y - 30
					break
				if s.get("so_luz", false) and plano_cinzas:
					mostrar_aviso("Nas Cinzas esta porta está selada")
					pos.y = s.rect.position.y + s.rect.size.y + 30
					break
				if s.has("porta") and not flags.get(s.porta, false):
					break
				if s.get("trava_chefe", false) and chefe_ativo:
					mostrar_aviso("A câmara se selou")
					pos.y = s.rect.position.y - 30
					break
				transicao_t = 0.0
				transicao_para = s.para
				transicao_pos = s.pos
				sfx("porta", 0.6)
				break
	atualizar_blocos(delta)
	atualizar_interruptores()
	atualizar_npcs(delta)
	atualizar_animais(delta)
	atualizar_inimigos(delta)
	if chefe_ativo:
		atualizar_chefe(delta)
	atualizar_projeteis(delta)
	atualizar_coletaveis(delta)
	for p in particulas:
		p.t += delta
		p.pos += p.vel * delta
	particulas = particulas.filter(func(p): return p.t < p.vida)
	for b in baus:
		if b.anim > 0.0 and b.anim < 1.0:
			b.anim = minf(1.0, b.anim + delta * 2.2)
	# limites duros do mapa: nunca sair para o vazio
	var limite_w := float(area_dados.get("w", 44)) * T
	var limite_h := float(area_dados.get("h", 30)) * T
	pos.x = clampf(pos.x, 40.0, limite_w - 40.0)
	pos.y = clampf(pos.y, 40.0, limite_h - 24.0)
	# checkpoint automatico
	if area in ["vila", "s1", "s6"] and pos.distance_to(checkpoint.pos) > 10.0:
		if checkpoint.area != area:
			checkpoint = {"area": area, "pos": pos, "cinzas": plano_cinzas}
			salvar_jogo()
			mostrar_aviso("Progresso salvo")

func atualizar_dir_nome() -> void:
	if absf(dir.x) > absf(dir.y):
		dir_nome = "direita" if dir.x > 0 else "esquerda"
	else:
		dir_nome = "frente" if dir.y > 0 else "costas"

func empurrar_blocos(entrada: Vector2) -> void:
	for b in blocos:
		if b.movendo or not mundo_ok(b.mundo):
			continue
		var dif: Vector2 = b.pos - pos
		if dif.length() > 74.0:
			continue
		var eixo := Vector2.ZERO
		if absf(entrada.x) > absf(entrada.y) and signf(entrada.x) == signf(dif.x) and absf(dif.y) < 34.0:
			eixo = Vector2(signf(entrada.x), 0)
		elif absf(entrada.y) >= absf(entrada.x) and signf(entrada.y) == signf(dif.y) and absf(dif.x) < 34.0:
			eixo = Vector2(0, signf(entrada.y))
		if eixo == Vector2.ZERO:
			continue
		if b.tipo == "pesado" and not tem_luvas:
			mostrar_aviso("Pesado demais. Você precisa das Luvas de Pedra")
			continue
		var destino: Vector2 = b.pos + eixo * T
		# destino livre?
		var livre := true
		for r in retangulos_solidos():
			if r.position == Vector2(b.pos.x - 30, b.pos.y - 30):
				continue
			if Rect2(destino.x - 28, destino.y - 28, 56, 56).intersects(r):
				livre = false
		for outro in blocos:
			if outro != b and mundo_ok(outro.mundo) and destino.distance_to(outro.pos) < 60.0:
				livre = false
		if livre:
			b.alvo = destino
			b.movendo = true
			sfx("empurrar", 0.8)

func atualizar_blocos(delta: float) -> void:
	for b in blocos:
		if b.movendo:
			b.pos = b.pos.move_toward(b.alvo, 150.0 * delta)
			if b.pos.distance_to(b.alvo) < 2.0:
				b.pos = b.alvo
				b.movendo = false
				flags["bloco_" + area + "_" + b.id] = [b.pos.x, b.pos.y]

func atualizar_interruptores() -> void:
	for sw in interruptores:
		var pressionado: bool = pos.distance_to(sw.pos) < 46.0
		if not pressionado:
			for b in blocos:
				if mundo_ok(b.mundo) and b.pos.distance_to(sw.pos) < 46.0:
					pressionado = true
		if pressionado and not sw.pressionado:
			sfx("interruptor")
		sw.pressionado = pressionado
	# puzzle 1: grade s2
	if area == "s2" and not flags.get("grade_s2", false):
		for sw in interruptores:
			if sw.id == "sw_s2" and sw.pressionado:
				abrir_grade("grade_s2")
	# drenagem s3
	if area == "s3" and not flags.get("drenado", false):
		for sw in interruptores:
			if sw.id == "sw_drena" and sw.pressionado:
				flags["drenado"] = true
				aguas.clear()
				sfx("fenda", 0.8)
				mostrar_aviso("O canal drenou no Reino da Luz")
				objetivo = "Atravesse o canal na Luz e suba ao norte"
				salvar_jogo()
	# puzzle 3: dois sinais
	if area == "s5" and not flags.get("grade_s5", false):
		var a := false
		var b := false
		for sw in interruptores:
			if sw.id == "sw_s5a": a = sw.pressionado
			if sw.id == "sw_s5b": b = sw.pressionado
		if a and b:
			abrir_grade("grade_s5")

func abrir_grade(id: String) -> void:
	flags[id] = true
	for p in portas:
		if p.id == id:
			p.aberta = true
	sfx("porta")
	tremer(0.4)
	mostrar_aviso("Uma grade se ergueu")
	salvar_jogo()

func passear(e: Dictionary, delta: float, velocidade: float, raio_casa: float) -> void:
	e.t += delta
	if e.espera > 0.0:
		e.espera -= delta
		e.andando = false
		return
	if e.pos.distance_to(e.alvo) < 8.0:
		e.espera = randf_range(0.7, 1.9)
		for tentativa in 6:
			var candidato: Vector2 = e.casa + Vector2(randf_range(-raio_casa, raio_casa), randf_range(-raio_casa * 0.6, raio_casa * 0.6))
			candidato.x = clampf(candidato.x, 2.2 * T, float(area_dados.get("w", 44)) * T - 2.2 * T)
			candidato.y = clampf(candidato.y, 3.2 * T, float(area_dados.get("h", 30)) * T - 1.6 * T)
			if not circulo_colide(candidato, 20.0):
				e.alvo = candidato
				break
		e.andando = false
		return
	var direcao: Vector2 = (e.alvo - e.pos).normalized()
	e.dir = direcao
	var antes: Vector2 = e.pos
	e.pos = mover_entidade(e.pos, direcao * velocidade * delta, 18.0)
	e.andando = e.pos.distance_to(antes) > 0.2
	if not e.andando:
		e.espera = 0.6
		e.alvo = e.casa

func atualizar_npcs(delta: float) -> void:
	for n in npcs:
		if pos.distance_to(n.pos) < 120.0:
			n.andando = false
			n.dir = (pos - n.pos).normalized()
			n.t += delta
		else:
			passear(n, delta, 66.0, 120.0 if area.begins_with("int-") else 200.0)

func atualizar_animais(delta: float) -> void:
	for a in animais:
		passear(a, delta, 78.0 if a.tipo == "gato" else 58.0, 190.0)

func atualizar_inimigos(delta: float) -> void:
	for e in inimigos:
		e.t += delta
		if e.flash > 0: e.flash -= delta
		var dist: float = pos.distance_to(e.pos)
		var movimento := Vector2.ZERO
		match e.tipo:
			"arqueiro", "aparicao":
				if dist < 560.0 and dist > 300.0:
					movimento = (pos - e.pos).normalized()
				elif dist <= 260.0:
					movimento = (e.pos - pos).normalized()
				e.tiro_t -= delta
				if dist < 620.0 and e.tiro_t <= 0.0:
					e.tiro_t = randf_range(1.7, 2.4)
					var vel: Vector2 = (pos - e.pos).normalized() * 330.0
					projeteis.append({"pos": e.pos + Vector2(0, -46), "vel": vel,
						"tipo": "flecha" if e.tipo == "arqueiro" else "magia", "t": 0.0, "dano": 1})
					sfx("flecha", 0.7)
			"geleia", "fogo":
				if dist < 430.0:
					var pulso := 0.55 + 0.45 * sin(e.t * 5.0)
					movimento = (pos - e.pos).normalized() * pulso
			"tanque", "gargula":
				if dist < 520.0:
					movimento = (pos - e.pos).normalized()
			_:
				if dist < 520.0:
					movimento = (pos - e.pos).normalized()
		if movimento != Vector2.ZERO:
			e.dir = movimento.normalized()
			e.pos = mover_entidade(e.pos, movimento * e.vel * delta, 20.0)
		if e.knock.length() > 4.0:
			e.pos = mover_entidade(e.pos, e.knock * delta, 20.0)
			e.knock = e.knock.lerp(Vector2.ZERO, delta * 9.0)
		if dist < 52.0:
			sofrer_dano(e.dano, e.pos)
	# separacao: inimigos nao grudam um no outro nem sobrepoem o Lior
	for i in inimigos.size():
		var e = inimigos[i]
		var d_jog: float = pos.distance_to(e.pos)
		var min_jog := 74.0 if e.tipo in ["tanque", "gargula"] else 58.0
		if d_jog > 0.01 and d_jog < min_jog:
			e.pos = mover_entidade(e.pos, (e.pos - pos).normalized() * (min_jog - d_jog), 20.0)
		for j in range(i + 1, inimigos.size()):
			var o = inimigos[j]
			var d: float = e.pos.distance_to(o.pos)
			if d > 0.01 and d < 66.0:
				var empurra: Vector2 = (o.pos - e.pos).normalized() * (66.0 - d) * 0.5
				o.pos = mover_entidade(o.pos, empurra, 20.0)
				e.pos = mover_entidade(e.pos, -empurra, 20.0)
	inimigos = inimigos.filter(func(e): return e.hp > 0)

func atualizar_chefe(delta: float) -> void:
	var c := chefe
	c.t += delta
	if c.flash > 0: c.flash -= delta
	c.estado_t -= delta
	var dist: float = pos.distance_to(c.pos)
	var vel := 78.0 if c.fase == 1 else 118.0
	match c.estado:
		"persegue":
			if dist > 110.0:
				c.dir = (pos - c.pos).normalized()
				c.pos = mover_entidade(c.pos, c.dir * vel * delta, 44.0)
			if c.estado_t <= 0.0:
				if dist < 240.0:
					c.estado = "golpe"
					c.estado_t = 0.65
					sfx("chefe", 0.6)
				else:
					c.estado = "atira"
					c.estado_t = 0.5
		"golpe":
			if c.estado_t <= 0.0:
				tremer(0.55)
				sfx("explosao-pedra")
				for i in 18:
					var ang := TAU * i / 18.0
					particulas.append({"pos": c.pos + Vector2(cos(ang), sin(ang)) * 60.0,
						"vel": Vector2(cos(ang), sin(ang)) * 190.0, "t": 0.0, "vida": 0.55,
						"cor": Color(0.85, 0.75, 0.6), "tam": 6.0})
				if dist < 210.0 and rolando_t < 0.0:
					sofrer_dano(2, c.pos)
				c.estado = "persegue"
				c.estado_t = randf_range(1.4, 2.2) if c.fase == 1 else randf_range(0.9, 1.5)
		"atira":
			if c.estado_t <= 0.0:
				var n := 3 if c.fase == 1 else 5
				for i in n:
					var ang: float = (pos - c.pos).angle() + (i - (n - 1) / 2.0) * 0.22
					projeteis.append({"pos": c.pos + Vector2(0, -80), "vel": Vector2(cos(ang), sin(ang)) * 320.0,
						"tipo": "pedra", "t": 0.0, "dano": 1})
				sfx("flecha", 0.8)
				c.estado = "persegue"
				c.estado_t = randf_range(1.6, 2.4)
	c.invoca_t -= delta
	if c.invoca_t <= 0.0 and inimigos.size() < 3:
		c.invoca_t = 11.0
		criar_inimigo("geleia" if c.fase == 1 else "fogo", c.pos + Vector2(randf_range(-260, 260), 120))
	if dist < 86.0:
		sofrer_dano(2, c.pos)
	chefe = c

func atualizar_projeteis(delta: float) -> void:
	for p in projeteis:
		p.t += delta
		p.pos += p.vel * delta
		if circulo_colide(p.pos, 6.0):
			p.t = 99.0
		if p.pos.distance_to(pos + Vector2(0, -40)) < 42.0 and rolando_t < 0.0:
			sofrer_dano(p.dano, p.pos - p.vel.normalized() * 60.0)
			p.t = 99.0
	projeteis = projeteis.filter(func(p): return p.t < 3.0)

func atualizar_coletaveis(delta: float) -> void:
	for c in coletaveis:
		c.t += delta
		if c.pos.distance_to(pos) < 130.0:
			c.pos = c.pos.move_toward(pos, 340.0 * delta)
		if c.pos.distance_to(pos) < 44.0:
			c.t = 99.0
			match c.tipo:
				"moeda": moedas += 1; sfx("chave", 0.5)
				"gema": gemas += 1; sfx("chave", 0.7)
				"coracao":
					vida = mini(vida_max, vida + 2)
					sfx("coracao")
	coletaveis = coletaveis.filter(func(c): return c.t < 20.0)

func sofrer_dano(qtd: int, origem: Vector2) -> void:
	if invencivel > 0.0 or rolando_t >= 0.0 or estado != "jogo":
		return
	vida -= qtd
	invencivel = 1.1
	knock = (pos - origem).normalized() * 380.0
	sfx("dano")
	tremer(0.3)
	if vida <= 0:
		vida = 0
		estado = "gameover"
		sfx("gameover")
		tocar_musica("menu-tema")

func atacar() -> void:
	if ataque_t >= 0.0 or rolando_t >= 0.0:
		return
	ataque_t = 0.0
	ataque_dir = Vector2(dir.x, 0) if absf(dir.x) > absf(dir.y) else Vector2(0, dir.y)
	if ataque_dir == Vector2.ZERO:
		ataque_dir = Vector2.DOWN
	sfx("espada")
	var centro := pos + ataque_dir * 86.0 + Vector2(0, -40)
	for e in inimigos:
		if e.pos.distance_to(centro) < 96.0:
			e.hp -= 2
			e.flash = 0.18
			e.knock = ataque_dir * 330.0
			if e.hp <= 0:
				derrotar_inimigo(e)
	if chefe_ativo and chefe.pos.distance_to(centro) < 150.0:
		chefe.hp -= 2
		chefe.flash = 0.18
		sfx("explosao-pedra", 0.5)
		if chefe.hp <= 30 and chefe.fase == 1:
			chefe.fase = 2
			sfx("chefe")
			tremer(0.8)
			mostrar_aviso("A Vigília arrasta você para as Cinzas")
			if not plano_cinzas:
				fenda_t = 0.0
				fenda_para_cinzas = true
				sfx("fenda")
		elif chefe.hp <= 0:
			derrotar_chefe()
	# arbustos cortaveis
	for o in objetos:
		if "arbusto-cortavel" in o.tex and o.pos.distance_to(centro) < 90.0:
			o.tex = "cenario/arbusto-cortado.png"
			o.coll = Rect2()
			coletaveis.append({"tipo": "moeda" if randf() < 0.6 else "coracao", "pos": o.pos, "t": 0.0})

func derrotar_inimigo(e: Dictionary) -> void:
	sfx("explosao-pedra", 0.6)
	for i in 14:
		particulas.append({"pos": e.pos + Vector2(randf_range(-30, 30), randf_range(-70, 0)),
			"vel": Vector2(randf_range(-90, 90), randf_range(-140, -20)), "t": 0.0, "vida": 0.6,
			"cor": Color(0.8, 0.7, 1.0) if plano_cinzas else Color(1.0, 0.85, 0.5), "tam": 5.0})
	var sorte := randf()
	if sorte < 0.45:
		coletaveis.append({"tipo": "moeda", "pos": e.pos, "t": 0.0})
	elif sorte < 0.65:
		coletaveis.append({"tipo": "coracao", "pos": e.pos, "t": 0.0})
	elif sorte < 0.78:
		coletaveis.append({"tipo": "gema", "pos": e.pos, "t": 0.0})

func derrotar_chefe() -> void:
	chefe_ativo = false
	flags["chefe_derrotado"] = true
	tremer(1.0)
	sfx("explosao-pedra")
	sfx("vitoria")
	tocar_musica("dungeon-santuario")
	bau("bau_final", 15 * T, 5 * T, "final", "itens/bau-real-fechado.png")
	objetivo = "Abra o baú do Guardião"
	mostrar_aviso("A Vigília de Pedra caiu")
	salvar_jogo()

func rolar() -> void:
	if rolando_t >= 0.0 or ataque_t >= 0.0:
		return
	rolando_t = 0.0
	rolar_dir = dir if dir != Vector2.ZERO else Vector2.DOWN
	invencivel = maxf(invencivel, 0.42)
	sfx("passo", 0.8)

func interagir() -> void:
	# baus
	for b in baus:
		if not b.aberto and pos.distance_to(b.pos + Vector2(0, 40)) < 110.0:
			abrir_bau(b)
			return
	# portas trancadas
	for p in portas:
		if not p.aberta and pos.distance_to(p.pos + Vector2(0, 60)) < 130.0:
			if p.tipo == "chave" and chaves > 0:
				chaves -= 1
				flags[p.id] = true
				p.aberta = true
				sfx("porta")
				mostrar_aviso("A chave girou. Porta aberta")
				salvar_jogo()
			elif p.tipo == "chefe" and chave_chefe:
				flags[p.id] = true
				p.aberta = true
				sfx("porta")
				tremer(0.5)
				mostrar_aviso("A Chave do Guardião abriu a câmara")
				salvar_jogo()
			elif p.tipo == "grade":
				mostrar_aviso("Grade pesada. Algo precisa ergue-la")
				sfx("fenda-negada", 0.6)
			else:
				mostrar_aviso("Trancada. Falta a chave certa")
				sfx("fenda-negada", 0.6)
			return
	# npcs
	for n in npcs:
		if pos.distance_to(n.pos) < 130.0:
			iniciar_dialogo(n.nome, falas(n.falas))
			return
	# placas
	for pl in placas:
		if pos.distance_to(pl.pos) < 120.0:
			iniciar_dialogo(pl.titulo, [pl.texto])
			return

func abrir_bau(b: Dictionary) -> void:
	b.aberto = true
	b.anim = 0.01
	flags[b.id] = true
	sfx("bau")
	match b.conteudo:
		"bussola":
			tem_bussola = true
			objetivo = "Use a bússola e entre no Santuário da Terra ao sul"
			mostrar_item("itens/bussola-rachada.png", "Bússola de Vidro",
				"A bússola rachada abre fendas entre a Luz e as Cinzas. Aperte X para trocar de plano.")
		"luvas":
			tem_luvas = true
			objetivo = "Empurre os blocos pesados do norte"
			mostrar_item("itens/luvas-pedra.png", "Luvas de Pedra",
				"Força de montanha nas mãos. Agora você empurra blocos pesados.")
		"chave":
			chaves += 1
			mostrar_item("itens/chave.png", "Chave Pequena", "Abre uma porta trancada do santuário.")
		"moedas":
			moedas += 40
			gemas += 2
			mostrar_item("itens/moeda-ouro.png", "Tesouro escondido", "Quarenta moedas e dois fragmentos das Cinzas.")
		"chave_chefe":
			chave_chefe = true
			objetivo = "Abra a câmara do Guardião ao norte"
			mostrar_item("itens/chave-chefe-1.png", "Chave do Guardião", "Pesada e antiga. Abre a porta do chefe.")
		"coracao":
			vida_max += 2
			vida = vida_max
			mostrar_item("itens/coracao.png", "Coração de Pedra", "Sua vida máxima aumentou.")
		"pocao":
			vida = vida_max
			moedas += 20
			mostrar_item("itens/pocao-vermelha-1.png", "Poção Rubra", "Vida restaurada e 20 moedas de bônus.")
		"final":
			mostrar_item("itens/mapa-pergaminho-1.png", "Mapa de Eldan",
				"A caligrafia do mestre: o próximo santuário dorme sob o lago. Venha sozinho, Lior.")
			dialogo_ao_fechar = "final"
	salvar_jogo()

func mostrar_item(textura: String, titulo: String, texto: String) -> void:
	item_obtido = {"tex": textura, "titulo": titulo, "texto": texto}
	item_t = 0.0

func executar_acao_dialogo(acao: String) -> void:
	if acao == "final":
		estado = "final"
		sfx("vitoria")
		tocar_musica("menu-tema")

func iniciar_dialogo(nome: String, falas_lista: Array) -> void:
	dialogo_nome = nome
	dialogo_falas = falas_lista
	dialogo_i = 0
	estado = "dialogo"
	sfx("clique", 0.6)

func falas(quem: String) -> Array:
	match quem:
		"bram":
			if not tem_bussola:
				return ["Lior! Seu mestre sumiu faz três dias e a oficina dele cheira a cinza fria.",
					"Ele falava de uma bússola de vidro escondida na clareira nordeste da floresta.",
					"Pegue-a antes que os saqueadores achem. E leve a espada afiada, ouviu?"]
			return ["Então a bússola é real... O reflexo da vila me dá arrepios, mas confio em você.",
				"O Santuário da Terra fica ao sul da floresta. Boa sorte, cartógrafo."]
		"tilda":
			return ["Sente, coma algo. Eldan passou aqui na véspera, desenhando mapas no guardanapo.",
				"Ele disse: se eu sumir, o santuário guarda a pista. Dramático como sempre."]
		"gorin":
			return ["Sua lâmina está boa, Lior. O problema é quem segura.",
				"Rolar salva mais que escudo. Aperte Shift e saia da frente das pedradas.",
				"Bloco pesado não se empurra no braço. No santuário há luvas antigas para isso."]
		"rurik":
			return ["A guarda viu luzes roxas na floresta. Fendas, dizem os velhos.",
				"Se trocar de plano e o chão estiver ocupado, a fenda se fecha. Não force."]
		"lysa":
			return ["Poções de cura, de coragem e de não virar cinza. A última está em falta.",
				"Nas Cinzas, os bichos mudam: lobo no lugar de saqueador, aparição no lugar de arqueiro."]
		"sana":
			return ["Da torre eu vejo fendas abrindo e fechando sobre a floresta.", "Se o reflexo da montanha sussurrar seu nome, não responda."]
		"breno":
			return ["Alto! Brincadeira. O Capitão Rurik manda dizer que você tem passagem livre.", "O palácio anda quieto desde que o mestre Eldan sumiu."]
		"pip":
			return ["Frutas da vila, preço de amigo! A Nara diz que eu falo demais.", "Viu o lago ao sudeste? Tem uma ilha com baú, dizem."]
		"nara":
			return ["Peixe fresco do rio do palácio!", "O Pip exagera, mas a ilha do lago é real. Leve a bússola."]
		"iara":
			return ["Pesco aqui desde menina. Nas Cinzas, o lago fica parado como vidro.", "A ilha guarda um baú antigo. A ponte de terra aparece nos dois planos."]
		"omar":
			return ["Água, tâmaras e mapas do cânion, viajante!", "O deserto esconde pedras mais velhas que o reino. E escorpiões, mas esses eu não vendo."]
		"vera":
			return ["Estudo as ruínas há anos. As pedras foram cortadas antes do Véu existir.", "Nas Cinzas, dá para ler inscrições que na Luz estão apagadas."]
	return ["..."]

# ---------------------------------------------------------------- entrada
func _input(event: InputEvent) -> void:
	if capturando_tecla != "" and event is InputEventKey and event.pressed:
		teclas[capturando_tecla] = event.physical_keycode
		capturando_tecla = ""
		configurar_entrada()
		salvar_ajustes()
		sfx("clique")
		return
	if event is InputEventScreenTouch:
		usar_touch = true
		if event.pressed:
			toques[event.index] = event.position
			toque_pressionado(event.position, event.index)
		else:
			toques.erase(event.index)
			if event.index == joy_id:
				joy_ativo = false
				joy_id = -1
				joy_vec = Vector2.ZERO
	if event is InputEventScreenDrag:
		toques[event.index] = event.position
		if event.index == joy_id:
			joy_vec = (event.position - joy_base) / 68.0
			if joy_vec.length() > 1.0:
				joy_vec = joy_vec.normalized()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not usar_touch:
			toque_pressionado(event.position, 99)
	if event is InputEventKey and event.pressed and not event.echo:
		tecla_pressionada(event)
	if event is InputEventJoypadButton and event.pressed:
		botao_gamepad(event.button_index)

func tecla_pressionada(event: InputEventKey) -> void:
	match estado:
		"titulo":
			ir_tela("menu")
			menu_i = 0
			sfx("clique")
		"menu":
			if event.is_action("mover_cima"): menu_i = wrapi(menu_i - 1, 0, 5); sfx("clique", 0.6)
			elif event.is_action("mover_baixo"): menu_i = wrapi(menu_i + 1, 0, 5); sfx("clique", 0.6)
			elif event.is_action("falar") or event.keycode == KEY_ENTER or event.keycode == KEY_Z:
				escolher_menu(menu_i)
		"intro":
			avancar_intro()
		"comojogar":
			voltar_painel()
		"jogo":
			if event.is_action("atacar"): atacar()
			elif event.is_action("bussola"): trocar_mundo()
			elif event.is_action("rolar"): rolar()
			elif event.is_action("falar"): interagir()
			elif event.is_action("pausa"):
				ui_pilha.clear()
				estado = "pausa"
				pausa_i = 0
				sfx("clique")
		"dialogo":
			if event.is_action("falar") or event.is_action("atacar") or event.keycode == KEY_ENTER:
				avancar_dialogo()
		"pausa":
			if event.is_action("mover_cima"): pausa_i = wrapi(pausa_i - 1, 0, 5); sfx("clique", 0.6)
			elif event.is_action("mover_baixo"): pausa_i = wrapi(pausa_i + 1, 0, 5); sfx("clique", 0.6)
			elif event.is_action("falar") or event.keycode == KEY_ENTER or event.keycode == KEY_Z:
				escolher_pausa(pausa_i)
			elif event.is_action("pausa"):
				ir_tela("jogo")
		"ajustes":
			tecla_ajustes(event)
		"gameover":
			if event.is_action("falar") or event.keycode == KEY_ENTER:
				renascer()
		"final":
			if event.is_action("falar") or event.keycode == KEY_ENTER:
				ir_tela("menu")
				menu_i = 0

func botao_gamepad(botao: int) -> void:
	var ev := InputEventKey.new()
	match botao:
		JOY_BUTTON_DPAD_UP: ev.physical_keycode = KEY_W
		JOY_BUTTON_DPAD_DOWN: ev.physical_keycode = KEY_S
		JOY_BUTTON_A: ev.physical_keycode = teclas.falar
		JOY_BUTTON_X: ev.physical_keycode = teclas.atacar
		JOY_BUTTON_Y: ev.physical_keycode = teclas.bussola
		JOY_BUTTON_B: ev.physical_keycode = teclas.rolar
		JOY_BUTTON_START: ev.physical_keycode = teclas.pausa
		_: return
	ev.pressed = true
	tecla_pressionada(ev)

func avancar_dialogo() -> void:
	dialogo_i += 1
	sfx("clique", 0.5)
	if dialogo_i >= dialogo_falas.size():
		estado = "jogo"
		if objetivo == "Fale com os moradores da vila" and dialogo_nome in ["Bram", "Tilda", "Gorin"]:
			objetivo = "Busque a Bússola de Vidro na clareira nordeste da floresta"

func avancar_intro() -> void:
	intro_i += 1
	sfx("clique", 0.6)
	if intro_i >= 4:
		intro_i = 0
		estado = "jogo"
		tocar_musica(musica_da_area())
		mostrar_lugar("Vila de Aethel")

func escolher_menu(i: int) -> void:
	sfx("clique")
	match i:
		0:
			novo_jogo()
			intro_i = 0
			ir_tela("intro")
		1:
			if existe_save() and carregar_jogo():
				entrar_area(area, pos)
				ir_tela("jogo")
			else:
				mostrar_aviso("Nenhum jogo salvo ainda")
		2:
			abrir_painel("comojogar")
		3:
			abrir_painel("ajustes")
			ajustes_i = 0
		4:
			get_tree().quit()

func escolher_pausa(i: int) -> void:
	sfx("clique")
	match i:
		0: ir_tela("jogo")
		1:
			salvar_jogo()
			mostrar_aviso("Jogo salvo")
			ir_tela("jogo")
		2:
			abrir_painel("comojogar")
		3:
			abrir_painel("ajustes")
			ajustes_i = 0
		4:
			salvar_jogo()
			ir_tela("menu")
			menu_i = 0
			tocar_musica("menu-tema")

func tecla_ajustes(event: InputEventKey) -> void:
	var total := 9
	if event.is_action("mover_cima"): ajustes_i = wrapi(ajustes_i - 1, 0, total)
	elif event.is_action("mover_baixo"): ajustes_i = wrapi(ajustes_i + 1, 0, total)
	elif event.is_action("mover_esquerda") or event.is_action("mover_direita"):
		var d := -0.1 if event.is_action("mover_esquerda") else 0.1
		if ajustes_i == 0:
			vol_musica = clampf(vol_musica + d, 0.0, 1.0)
			musica_player.volume_db = linear_to_db(maxf(vol_musica, 0.001)) - 4.0
		elif ajustes_i == 1:
			vol_sfx = clampf(vol_sfx + d, 0.0, 1.0)
			sfx("clique")
		salvar_ajustes()
	elif event.is_action("falar") or event.keycode == KEY_ENTER:
		match ajustes_i:
			2:
				tela_cheia = not tela_cheia
				if not OS.has_feature("android"):
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
				salvar_ajustes()
			3: capturando_tecla = "atacar"
			4: capturando_tecla = "bussola"
			5: capturando_tecla = "rolar"
			6: capturando_tecla = "falar"
			7: capturando_tecla = "pausa"
			8: voltar_painel()
	elif event.is_action("pausa"):
		voltar_painel()

func renascer() -> void:
	vida = vida_max
	plano_cinzas = checkpoint.cinzas
	entrar_area(checkpoint.area, checkpoint.pos)
	estado = "jogo"
	invencivel = 1.5
	salvar_jogo()

# botoes touch calculados no desenho; aqui so o toque
func toque_pressionado(p: Vector2, indice: int) -> void:
	var tela := get_viewport_rect().size
	match estado:
		"titulo":
			ir_tela("menu")
			menu_i = 0
			sfx("clique")
		"menu":
			var itens := menu_itens()
			for i in itens.size():
				if rect_menu_item(i, tela).has_point(p):
					menu_i = i
					escolher_menu(i)
					return
		"intro":
			avancar_intro()
		"comojogar":
			voltar_painel()
		"final":
			ir_tela("menu")
		"gameover":
			renascer()
		"dialogo":
			avancar_dialogo()
		"pausa":
			for i in 5:
				if rect_menu_item(i, tela).has_point(p):
					pausa_i = i
					escolher_pausa(i)
					return
		"ajustes":
			for i in 9:
				if rect_ajuste_item(i, tela).has_point(p):
					ajustes_i = i
					var ev := InputEventKey.new()
					ev.physical_keycode = KEY_ENTER
					ev.pressed = true
					tecla_ajustes(ev)
					return
		"jogo":
			# botoes de acao a direita
			for nome in botoes_touch:
				if botoes_touch[nome].has_point(p):
					match nome:
						"atacar": atacar()
						"bussola": trocar_mundo()
						"rolar": rolar()
						"falar": interagir()
						"pausa":
							ui_pilha.clear()
							estado = "pausa"
							pausa_i = 0
					return
			# joystick fixo a esquerda (uma base so, sem fantasma)
			var base_fixa := Vector2(176, tela.y - 176)
			if not joy_ativo and p.distance_to(base_fixa) < 190.0:
				joy_ativo = true
				joy_id = indice
				joy_base = base_fixa
				joy_vec = ((p - base_fixa) / 68.0).limit_length(1.0)

func menu_itens() -> Array:
	return ["Novo Jogo", "Continuar", "Como Jogar", "Ajustes", "Sair"]

func rect_menu_item(i: int, tela: Vector2) -> Rect2:
	return Rect2(tela.x / 2.0 - 290, tela.y * 0.47 + 24.0 + i * 86.0, 580, 72)

func rect_ajuste_item(i: int, tela: Vector2) -> Rect2:
	return Rect2(tela.x / 2.0 - 380, tela.y * 0.24 + i * 72.0, 760, 60)

# ---------------------------------------------------------------- desenho
func desenhar_texto(texto: String, p: Vector2, tamanho: int, cor := Color(1, 0.96, 0.84), centro := false, sombra := true) -> void:
	var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var inicio := p - Vector2(largura / 2.0, 0) if centro else p
	if sombra:
		draw_string(fonte, inicio + Vector2(2, 3), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color(0, 0, 0, 0.65))
	draw_string(fonte, inicio, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)

func desenhar_sprite(caminho: String, base: Vector2, altura: float, cor := Color.WHITE, espelhar := false) -> void:
	var t := tex(caminho)
	if t == null:
		return
	altura *= escala_mundo
	var largura := altura * float(t.get_width()) / float(t.get_height())
	var rect := Rect2(base.x - largura / 2.0, base.y - altura, largura, altura)
	if espelhar:
		draw_set_transform(Vector2(base.x * 2.0, 0), 0, Vector2(-1, 1))
		draw_texture_rect(t, rect, false, cor)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		draw_texture_rect(t, rect, false, cor)

func sombra(base: Vector2, largura: float) -> void:
	largura *= escala_mundo * 0.82
	var pontos := PackedVector2Array()
	for i in 20:
		var ang := TAU * i / 20.0
		pontos.append(base + Vector2(cos(ang) * largura / 2.0, sin(ang) * largura / 6.0))
	draw_colored_polygon(pontos, Color(0, 0, 0, 0.17))

func tint_mundo() -> Color:
	return Color(0.58, 0.5, 0.72) if plano_cinzas else Color.WHITE

func _draw() -> void:
	var tela := get_viewport_rect().size
	match estado:
		"titulo": desenhar_titulo(tela)
		"menu": desenhar_menu(tela)
		"intro": desenhar_intro(tela)
		"comojogar": desenhar_comojogar(tela)
		"ajustes": desenhar_ajustes(tela)
		"gameover":
			desenhar_mundo(tela)
			draw_rect(Rect2(Vector2.ZERO, tela), Color(0.08, 0.02, 0.12, 0.78))
			desenhar_texto("Lior caiu nas cinzas...", tela / 2.0 + Vector2(0, -40), 64, Color(1, 0.75, 0.7), true)
			desenhar_texto("Toque ou aperte Enter para acordar no último ponto salvo", tela / 2.0 + Vector2(0, 40), 34, Color.WHITE, true)
		"final": desenhar_final(tela)
		_:
			desenhar_mundo(tela)
			if estado != "pausa":
				desenhar_hud(tela)
			if estado == "dialogo":
				desenhar_dialogo(tela)
			if estado == "pausa":
				desenhar_pausa(tela)
	if ui_fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.03, 0.02, 0.07, ui_fade / 0.16 * 0.45))
	if transicao_t >= 0.0:
		var a := sin(minf(transicao_t / 0.9, 1.0) * PI)
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0, 0, 0, a))
	if fenda_t >= 0.0:
		var p := minf(fenda_t / 0.65, 1.0)
		var a := sin(p * PI) * 0.55
		var cor := Color(0.45, 0.3, 0.85, a) if fenda_para_cinzas else Color(1.0, 0.8, 0.4, a)
		draw_rect(Rect2(Vector2.ZERO, tela), cor)
		var centro := para_tela(pos, tela)
		for i in 3:
			draw_arc(centro + Vector2(0, -50), 40.0 + p * 190.0 + i * 26.0, tempo * 6.0, tempo * 6.0 + 4.4, 40, Color(1, 1, 1, a), 5.0)

func desenhar_fundo_titulo(tela: Vector2) -> void:
	var t := tex("res://assets/ui/titulo.jpg")
	var escala := maxf(tela.x / t.get_width(), tela.y / t.get_height())
	var tam := Vector2(t.get_width(), t.get_height()) * escala
	draw_texture_rect(t, Rect2((tela - tam) / 2.0, tam), false)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.05, 0.04, 0.12, 0.25))

func desenhar_titulo(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	var pulso := 0.75 + 0.25 * sin(tempo * 3.0)
	desenhar_texto("TOQUE PARA INICIAR", Vector2(tela.x / 2.0, tela.y * 0.82), 52, Color(1, 0.92, 0.65, pulso), true)
	desenhar_texto("FSV Studio  •  Um jogo de Fabrício", Vector2(tela.x / 2.0, tela.y - 64), 30, Color(1, 1, 1, 0.85), true)
	desenhar_texto(VERSAO, Vector2(tela.x - 130, tela.y - 64), 28, Color(1, 1, 1, 0.7), true)

func desenhar_painel(rect: Rect2, alpha := 0.94) -> void:
	draw_rect(Rect2(rect.position + Vector2(10, 14), rect.size), Color(0, 0, 0, 0.45))
	draw_texture_rect(tex("res://assets/ui/painel-menu.png"), rect, false, Color(1, 1, 1, alpha))

func desenhar_botao_menu(texto: String, rect: Rect2, selecionado: bool, habilitado := true) -> void:
	var r := rect
	if selecionado:
		r = Rect2(rect.position - Vector2(12, 4), rect.size + Vector2(24, 8))
		draw_rect(Rect2(r.position - Vector2(8, 8), r.size + Vector2(16, 16)), Color(1, 0.78, 0.35, 0.28))
	draw_rect(Rect2(r.position + Vector2(6, 9), r.size), Color(0, 0, 0, 0.5))
	var textura := "res://assets/ui/placa-menu-sel.png" if selecionado else "res://assets/ui/placa-menu.png"
	var mod := Color.WHITE if habilitado else Color(0.55, 0.52, 0.55, 0.85)
	draw_texture_rect(tex(textura), r, false, mod)
	if selecionado:
		desenhar_sprite("res://assets/itens/bussola-rachada.png", Vector2(r.position.x + 62, r.position.y + r.size.y - 2), 72)
	var cor := Color(1, 0.93, 0.72) if habilitado else Color(0.62, 0.58, 0.56)
	var centro_x := r.position.x + r.size.x / 2.0 + (34.0 if selecionado else 0.0)
	desenhar_texto(texto.to_upper(), Vector2(centro_x, r.position.y + r.size.y / 2.0 + 17), 44, cor, true)

func desenhar_menu(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	var itens := menu_itens()
	draw_rect(Rect2(tela.x / 2.0 - 380, tela.y * 0.47 - 6, 760, itens.size() * 86.0 + 52.0), Color(0.03, 0.02, 0.08, 0.34))
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_menu_item(i, tela), i == menu_i, i != 1 or existe_save())
	desenhar_texto("SETAS OU TOQUE PARA ESCOLHER  •  ENTER CONFIRMA", Vector2(tela.x / 2.0, tela.y - 58), 28, Color(1, 1, 1, 0.85), true)
	desenhar_texto("FSV STUDIO  •  UM JOGO DE FABRÍCIO", Vector2(250, tela.y - 58), 26, Color(1, 1, 1, 0.7), true)
	desenhar_texto(VERSAO, Vector2(tela.x - 130, tela.y - 58), 26, Color(1, 1, 1, 0.7), true)

func desenhar_intro(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.05, 0.04, 0.1))
	var paineis := [
		["res://assets/ui/titulo.jpg", "Há séculos, Aethel foi partido em dois para conter uma calamidade: o Reino da Luz, vivo e verde, e o Vale das Cinzas, um reflexo onde o tempo parou."],
		["res://assets/cenario/oficina-eldan.png", "Lior, aprendiz de cartógrafo, acordou e o Mestre Eldan havia sumido. Sobre a mesa, mapas pela metade e cheiro de cinza fria."],
		["res://assets/itens/bussola-rachada.png", "Na floresta, uma bússola de vidro rachada espera. Ela abre fendas entre os dois planos. O que está preso num mundo pode estar livre no outro."],
		["res://assets/cenario/fonte.png", "A busca pelo mestre começa na vila. Fale com os moradores, ache a bússola e desça ao Santuário da Terra."],
	]
	var p = paineis[mini(intro_i, 3)]
	var t: Texture2D = tex(p[0])
	var area_img := Rect2(tela.x * 0.18, tela.y * 0.08, tela.x * 0.64, tela.y * 0.56)
	var escala := minf(area_img.size.x / t.get_width(), area_img.size.y / t.get_height())
	var tam := Vector2(t.get_width(), t.get_height()) * escala
	draw_texture_rect(t, Rect2(area_img.position + (area_img.size - tam) / 2.0, tam), false)
	draw_rect(Rect2(area_img.position + (area_img.size - tam) / 2.0, tam), Color(1, 0.8, 0.4), false, 4.0)
	desenhar_texto_quebrado(p[1].to_upper(), Rect2(tela.x * 0.12, tela.y * 0.69, tela.x * 0.76, 170), 40, Color(1, 0.96, 0.86))
	var rodape_intro := "TOQUE OU ENTER PARA CONTINUAR  -  " + str(intro_i + 1) + "/4"
	var larg_r := fonte.get_string_size(rodape_intro, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 64
	draw_rect(Rect2(tela.x / 2.0 - larg_r / 2.0, tela.y - 104, larg_r, 58), Color(0.13, 0.09, 0.2, 0.92))
	draw_rect(Rect2(tela.x / 2.0 - larg_r / 2.0, tela.y - 104, larg_r, 58), Color(0.85, 0.62, 0.28), false, 3.0)
	desenhar_texto(rodape_intro, Vector2(tela.x / 2.0, tela.y - 64), 32, Color(1, 0.95, 0.82), true)

func desenhar_texto_quebrado(texto: String, rect: Rect2, tamanho: int, cor: Color) -> void:
	var palavras := texto.split(" ")
	var linha := ""
	var y := rect.position.y + tamanho
	for palavra in palavras:
		var teste := linha + (" " if linha != "" else "") + palavra
		if fonte.get_string_size(teste, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > rect.size.x and linha != "":
			desenhar_texto(linha, Vector2(rect.position.x + rect.size.x / 2.0, y), tamanho, cor, true)
			y += tamanho * 1.5
			linha = palavra
		else:
			linha = teste
	if linha != "":
		desenhar_texto(linha, Vector2(rect.position.x + rect.size.x / 2.0, y), tamanho, cor, true)

func fundo_painel(tela: Vector2) -> void:
	if not ui_pilha.is_empty() and ui_pilha[-1] == "pausa":
		desenhar_mundo(tela)
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.72))
	else:
		desenhar_fundo_titulo(tela)

func desenhar_comojogar(tela: Vector2) -> void:
	fundo_painel(tela)
	desenhar_painel(Rect2(tela.x * 0.14, tela.y * 0.1, tela.x * 0.72, tela.y * 0.8))
	desenhar_texto("COMO JOGAR", Vector2(tela.x / 2.0, tela.y * 0.1 + 72), 58, Color(1, 0.9, 0.6), true)
	var linhas := [
		"PC: WASD ou setas andam em 8 direções",
		"Z ou J ataca  •  X ou K usa a bússola  •  Shift ou L rola",
		"E fala, lê placas e abre baús e portas  •  Esc pausa",
		"Gamepad: analógico anda, X ataca, Y bússola, B rola, A fala",
		"Android: joystick dourado à esquerda, botões à direita",
		"A bússola troca entre Luz e Cinzas na mesma posição.",
		"Se houver algo sólido no outro plano, a fenda se fecha.",
		"Empurre blocos andando contra eles. Blocos pesados pedem as Luvas de Pedra.",
		"O jogo salva sozinho em pontos seguros e no menu de pausa.",
	]
	for i in linhas.size():
		desenhar_texto(linhas[i], Vector2(tela.x / 2.0, tela.y * 0.1 + 150 + i * 62), 36, Color(1, 0.96, 0.86), true)
	desenhar_texto("Toque para voltar", Vector2(tela.x / 2.0, tela.y * 0.9 - 26), 30, Color(1, 1, 1, 0.75), true)

func desenhar_ajustes(tela: Vector2) -> void:
	fundo_painel(tela)
	desenhar_painel(Rect2(tela.x / 2.0 - 430, tela.y * 0.16, 860, tela.y * 0.74))
	desenhar_texto("AJUSTES", Vector2(tela.x / 2.0, tela.y * 0.16 + 66), 56, Color(1, 0.9, 0.6), true)
	var nomes_teclas := {"atacar": "Atacar", "bussola": "Bússola", "rolar": "Rolar", "falar": "Falar", "pausa": "Pausa"}
	var itens := ["Música: " + str(int(vol_musica * 100)),
		"Efeitos: " + str(int(vol_sfx * 100)),
		"Tela cheia: " + ("Sim" if tela_cheia else "Não")]
	for acao in ["atacar", "bussola", "rolar", "falar", "pausa"]:
		var valor: String = "aperte uma tecla..." if capturando_tecla == acao else OS.get_keycode_string(teclas[acao])
		itens.append("Tecla " + nomes_teclas[acao] + ": " + valor)
	itens.append("Voltar")
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_ajuste_item(i, tela), i == ajustes_i)
		if i < 2:
			var r := rect_ajuste_item(i, tela)
			var barra := Rect2(r.position.x + r.size.x - 176, r.position.y + r.size.y / 2.0 - 11, 140, 22)
			draw_rect(barra, Color(0.08, 0.05, 0.12, 0.9))
			draw_rect(barra, Color(0.85, 0.65, 0.32), false, 2.0)
			var fracao := vol_musica if i == 0 else vol_sfx
			draw_rect(Rect2(barra.position + Vector2(3, 3), Vector2((barra.size.x - 6) * fracao, barra.size.y - 6)), Color(0.62, 0.42, 0.95))
	desenhar_texto("Esquerda e direita ajustam o volume", Vector2(tela.x / 2.0, tela.y - 62), 30, Color(1, 1, 1, 0.8), true)

func desenhar_pausa(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.72))
	draw_rect(Rect2(tela.x / 2.0 - 380, tela.y * 0.47 - 128.0, 760, 5 * 86.0 + 176.0), Color(0.03, 0.02, 0.08, 0.34))
	desenhar_texto("PAUSA", Vector2(tela.x / 2.0, tela.y * 0.47 - 34.0), 68, Color(1, 0.9, 0.6), true)
	var itens := ["Continuar", "Salvar", "Controles", "Ajustes", "Salvar e sair"]
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_menu_item(i, tela), i == pausa_i)

func desenhar_final(tela: Vector2) -> void:
	desenhar_fundo_titulo(tela)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.05, 0.04, 0.12, 0.55))
	desenhar_texto("Fim da Demo", Vector2(tela.x / 2.0, tela.y * 0.3), 96, Color(1, 0.9, 0.6), true)
	desenhar_texto_quebrado("Lior achou o mapa de Eldan: o próximo santuário dorme sob o lago. A jornada continua...",
		Rect2(tela.x * 0.2, tela.y * 0.42, tela.x * 0.6, 130), 40, Color(1, 0.96, 0.86))
	var min_total := int(tempo_jogo) / 60
	var seg := int(tempo_jogo) % 60
	desenhar_texto("Tempo de jogo: " + str(min_total) + " min " + str(seg) + " s", Vector2(tela.x / 2.0, tela.y * 0.62), 44, Color.WHITE, true)
	desenhar_texto("Moedas: " + str(moedas) + "   Fragmentos: " + str(gemas), Vector2(tela.x / 2.0, tela.y * 0.62 + 64), 38, Color(1, 0.9, 0.65), true)
	desenhar_texto("FSV Studio  •  Um jogo de Fabrício", Vector2(tela.x / 2.0, tela.y * 0.8), 36, Color(1, 1, 1, 0.9), true)
	desenhar_texto("Toque ou Enter para voltar ao menu", Vector2(tela.x / 2.0, tela.y - 68), 30, Color(1, 1, 1, 0.75), true)

func para_tela(p: Vector2, tela: Vector2) -> Vector2:
	var tremor := Vector2.ZERO
	if tremer_t > 0.0:
		tremor = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremer_t * 22.0
	return (p - camera) * zoom_atual() + tela / 2.0 + tremor

func desenhar_mundo(tela: Vector2) -> void:
	escala_mundo = zoom_atual()
	var w := float(area_dados.get("w", 44)) * T
	var h := float(area_dados.get("h", 30)) * T
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.1, 0.12, 0.2) if plano_cinzas else Color(0.16, 0.3, 0.16))
	desenhar_chao(tela, w, h)
	# lista ordenada por y (base)
	var fila: Array = []
	for o in objetos:
		if mundo_ok(o.mundo):
			fila.append({"y": o.pos.y, "tipo": "obj", "d": o})
	for b in baus:
		fila.append({"y": b.pos.y, "tipo": "bau", "d": b})
	for p in portas:
		fila.append({"y": p.pos.y, "tipo": "porta", "d": p})
	for b in blocos:
		if mundo_ok(b.mundo):
			fila.append({"y": b.pos.y + 30, "tipo": "bloco", "d": b})
	for n in npcs:
		fila.append({"y": n.pos.y, "tipo": "npc", "d": n})
	for a in animais:
		fila.append({"y": a.pos.y, "tipo": "animal", "d": a})
	for e in inimigos:
		fila.append({"y": e.pos.y, "tipo": "inimigo", "d": e})
	for c in coletaveis:
		fila.append({"y": c.pos.y, "tipo": "coletavel", "d": c})
	if chefe_ativo:
		fila.append({"y": chefe.pos.y, "tipo": "chefe", "d": chefe})
	fila.append({"y": pos.y, "tipo": "jogador", "d": {}})
	fila.sort_custom(func(a, b): return a.y < b.y)
	for item in fila:
		match item.tipo:
			"obj":
				var o = item.d
				var base := para_tela(o.pos, tela)
				if base.x > -700 and base.x < tela.x + 700 and base.y > -700 and base.y < tela.y + 300:
					if o.coll.size.x > 0:
						sombra(base, o.coll.size.x * 0.72)
					desenhar_sprite("res://assets/" + o.tex, base, o.h, Color(tint_mundo().r * o.get("cor", Color.WHITE).r, tint_mundo().g * o.get("cor", Color.WHITE).g, tint_mundo().b * o.get("cor", Color.WHITE).b))
			"bau":
				var b = item.d
				var base := para_tela(b.pos, tela)
				sombra(base, 96)
				var textura: String = b.tex
				if b.aberto:
					textura = "itens/bau-madeira-abrindo.png" if b.anim < 1.0 else "itens/bau-madeira-aberto-tesouro.png"
					if b.anim >= 1.0 and "real" in b.tex:
						textura = "itens/bau-real-aberto-tesouro.png"
				desenhar_sprite("res://assets/" + textura, base, 96, tint_mundo())
				if b.aberto and b.anim < 1.0:
					draw_circle(base + Vector2(0, -90 * escala_mundo), (30.0 * b.anim + 10.0) * escala_mundo, Color(1, 0.9, 0.5, 0.35))
			"porta":
				var p = item.d
				if not p.aberta:
					var base := para_tela(p.pos + Vector2(0, 44), tela)
					var textura := "cenario/porta-chefe.png" if p.tipo == "chefe" else "cenario/porta-trancada.png"
					desenhar_sprite("res://assets/" + textura, base, 150, tint_mundo())
			"bloco":
				var b = item.d
				var base := para_tela(b.pos + Vector2(0, 32), tela)
				sombra(base, 74)
				desenhar_sprite("res://assets/cenario/bloco-" + b.tipo + ".png", base, 78, tint_mundo())
			"npc": desenhar_npc(item.d, tela)
			"animal": desenhar_animal(item.d, tela)
			"inimigo": desenhar_inimigo(item.d, tela)
			"coletavel":
				var c = item.d
				var base := para_tela(c.pos, tela) + Vector2(0, (-14 + sin(tempo * 6.0 + c.pos.x) * 5.0) * escala_mundo)
				var textura: String = {"moeda": "itens/moeda-ouro.png", "gema": "itens/gema-cinzas.png", "coracao": "itens/coracao.png"}[c.tipo]
				desenhar_sprite("res://assets/" + textura, base, 44)
			"chefe": desenhar_chefe(tela)
			"jogador": desenhar_jogador(tela)
	# projeteis e particulas por cima
	for p in projeteis:
		var pp := para_tela(p.pos, tela)
		if p.tipo == "flecha":
			draw_set_transform(pp, p.vel.angle(), Vector2.ONE * escala_mundo)
			draw_texture_rect(tex("res://assets/itens/flecha.png"), Rect2(-34, -9, 68, 18), false)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		elif p.tipo == "pedra":
			desenhar_sprite("res://assets/itens/pedra-projetil.png", pp + Vector2(0, 22 * escala_mundo), 46)
		else:
			draw_circle(pp, 15 * escala_mundo, Color(0.8, 0.6, 1.0, 0.85))
			draw_circle(pp, 8 * escala_mundo, Color(1, 0.95, 1, 0.95))
	for p in particulas:
		var pp := para_tela(p.pos, tela)
		draw_circle(pp, p.tam * escala_mundo, Color(p.cor, 1.0 - p.t / p.vida))
	if plano_cinzas:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.32, 0.26, 0.5, 0.16))
		# nevoa
		for i in 7:
			var fx := fmod(tempo * 26.0 + i * 340.0, tela.x + 500.0) - 250.0
			var fy := tela.y * (0.16 + 0.12 * i)
			draw_circle(Vector2(fx, fy), 170, Color(0.75, 0.72, 0.9, 0.07))
	else:
		# polen na luz
		for i in 22:
			var px := fmod(i * 197.0 + tempo * 14.0, tela.x)
			var py := fmod(i * 131.0 + sin(tempo + i) * 24.0, tela.y)
			draw_circle(Vector2(px, py), 3, Color(1, 0.95, 0.7, 0.5))
	escala_mundo = 1.0

func desenhar_chao(tela: Vector2, w: float, h: float) -> void:
	var origem := para_tela(Vector2.ZERO, tela)
	var chao: String = area_dados.get("chao", "grama")
	if chao in ["grama", "floresta"]:
		var grama := tex("res://assets/cenario/grama.png")
		var flores := tex("res://assets/cenario/grama-flores.png")
		var passo := 176.0 * escala_mundo
		var x0 := int(floor(-origem.x / passo)) - 1
		var y0 := int(floor(-origem.y / passo)) - 1
		for ix in range(x0, x0 + int(tela.x / passo) + 3):
			for iy in range(y0, y0 + int(tela.y / passo) + 3):
				var rect := Rect2(origem + Vector2(ix, iy) * passo, Vector2(passo, passo))
				if rect.position.x + passo < origem.x or rect.position.y + passo < origem.y:
					continue
				if rect.position.x > origem.x + w * escala_mundo or rect.position.y > origem.y + h * escala_mundo:
					continue
				var hash_tile := absi(ix * 73856093 ^ iy * 19349663) % 16
				var t := grama
				var tom := 0.985 + float(hash_tile % 4) * 0.01
				var cor_tile := Color(tint_mundo().r * tom, tint_mundo().g * tom, tint_mundo().b * tom)
				if hash_tile % 2 == 0:
					draw_set_transform(Vector2(rect.position.x * 2.0 + passo, 0), 0, Vector2(-1, 1))
					draw_texture_rect(t, rect, false, cor_tile)
					draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
				else:
					draw_texture_rect(t, rect, false, cor_tile)
				if hash_tile % 7 == 0:
					draw_texture_rect(flores, rect, false, Color(cor_tile.r, cor_tile.g, cor_tile.b, 0.45))
		# caminhos de terra
		var terra := tex("res://assets/cenario/terra.png")
		var caminhos: Array = []
		if area == "vila":
			caminhos = [Rect2(20 * T, 10 * T, 4 * T, 20 * T), Rect2(6 * T, 15 * T, 32 * T, 3 * T),
				Rect2(18 * T, 12 * T, 8 * T, 7 * T)]
		elif area == "floresta":
			caminhos = [Rect2(20 * T, 2 * T, 4 * T, 30 * T)]
		else:
			caminhos = [Rect2(16 * T, 2 * T, 4 * T, 22 * T), Rect2(2 * T, 11 * T, 32 * T, 3 * T)]
		for c in caminhos:
			var ladrilho := 150.0
			var nx := int(ceil(c.size.x / ladrilho))
			var ny := int(ceil(c.size.y / ladrilho))
			for ix in nx:
				for iy in ny:
					var origem_l: Vector2 = c.position + Vector2(ix, iy) * ladrilho
					var tam_l: Vector2 = Vector2(minf(ladrilho, c.position.x + c.size.x - origem_l.x), minf(ladrilho, c.position.y + c.size.y - origem_l.y))
					var tom := 0.9 + float(absi(ix * 31 + iy * 57) % 4) * 0.05
					draw_texture_rect(terra, Rect2(para_tela(origem_l, tela), tam_l * escala_mundo), false, Color(tom, tom, tom, 0.45))
		# rios e lago
		if not aguas.is_empty():
			for a in aguas:
				var r := Rect2(para_tela(a.position, tela), a.size * escala_mundo)
				var quadro := 1 + int(tempo * 3.0) % 3
				if plano_cinzas:
					draw_texture_rect(tex("res://assets/cenario/terra.png"), r, true, Color(0.55, 0.5, 0.62))
				else:
					draw_texture_rect(tex("res://assets/cenario/agua-%d.png" % quadro), r, true)
				if area == "lago":
					var ilha := Rect2(para_tela(Vector2(17.6 * T, 10.8 * T), tela), Vector2(3.8 * T, 4.4 * T) * escala_mundo)
					draw_texture_rect(tex("res://assets/cenario/grama-flores.png"), ilha, false, tint_mundo())
					draw_rect(ilha, Color(0.76, 0.66, 0.42, 0.8), false, 5.0)
			desenhar_pontes(tela)
	elif chao == "santuario":
		draw_texture_rect(tex("res://assets/cenario/parede-santuario.png"), Rect2(Vector2.ZERO, tela), true, Color(0.42, 0.4, 0.55))
		var piso := tex("res://assets/cenario/piso-santuario.png")
		var parede := tex("res://assets/cenario/parede-santuario.png")
		draw_texture_rect(piso, Rect2(origem, Vector2(w, h) * escala_mundo), true, tint_mundo())
		draw_texture_rect(parede, Rect2(origem, Vector2(w, 2 * T) * escala_mundo), true, tint_mundo())
		draw_texture_rect(parede, Rect2(origem + Vector2(0, (h - T) * escala_mundo), Vector2(w, T) * escala_mundo), true, tint_mundo())
		draw_texture_rect(parede, Rect2(origem, Vector2(T, h) * escala_mundo), true, tint_mundo())
		draw_texture_rect(parede, Rect2(origem + Vector2((w - T) * escala_mundo, 0), Vector2(T, h) * escala_mundo), true, tint_mundo())
		# vaos das portas
		for s in saidas:
			var r := Rect2(para_tela(s.rect.position - Vector2(0, 30), tela), (s.rect.size + Vector2(0, 60)) * escala_mundo)
			draw_texture_rect(piso, r, true, Color(0.5, 0.45, 0.6) if plano_cinzas else Color(0.92, 0.88, 0.8))
		# divisoria s5
		if area == "s5":
			var div := Rect2(para_tela(Vector2(14 * T, (5 if not plano_cinzas else 2) * T), tela), Vector2(T, 11 * T) * escala_mundo)
			draw_texture_rect(parede, div, true, tint_mundo())
		# canal s3
		if area == "s3":
			var canal := Rect2(para_tela(Vector2(T, 8 * T), tela), Vector2(28 * T, 2 * T) * escala_mundo)
			if flags.get("drenado", false):
				draw_texture_rect(tex("res://assets/cenario/terra.png"), canal, true, Color(0.6, 0.55, 0.5))
			elif plano_cinzas:
				draw_texture_rect(tex("res://assets/cenario/terra.png"), canal, true, Color(0.5, 0.46, 0.58))
			else:
				var quadro := 1 + int(tempo * 3.0) % 3
				draw_texture_rect(tex("res://assets/cenario/agua-%d.png" % quadro), canal, true)
	else: # interior
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.16, 0.1, 0.07) if not plano_cinzas else Color(0.12, 0.1, 0.18))
		var piso := tex("res://assets/interiores/piso-madeira.png")
		var parede := tex("res://assets/interiores/parede.png")
		draw_texture_rect(piso, Rect2(origem, Vector2(w, h) * escala_mundo), true, tint_mundo())
		draw_texture_rect(parede, Rect2(origem, Vector2(w, 2.4 * T) * escala_mundo), true, tint_mundo())
		draw_rect(Rect2(origem, Vector2(0.55 * T, h) * escala_mundo), Color(0.3, 0.2, 0.13, 0.95))
		draw_rect(Rect2(origem + Vector2((w - 0.55 * T) * escala_mundo, 0), Vector2(0.55 * T, h) * escala_mundo), Color(0.3, 0.2, 0.13, 0.95))
		draw_rect(Rect2(origem + Vector2(0, (h - 0.5 * T) * escala_mundo), Vector2(w, 0.5 * T) * escala_mundo), Color(0.3, 0.2, 0.13, 0.95))
	# espinhos e interruptores
	for e in espinhos:
		if mundo_ok(e.mundo):
			var r := Rect2(para_tela(e.rect.position, tela), e.rect.size * escala_mundo)
			draw_texture_rect(tex("res://assets/cenario/espinhos.png"), r, true, tint_mundo())
	for sw in interruptores:
		var base := para_tela(sw.pos + Vector2(0, 26), tela)
		desenhar_sprite("res://assets/cenario/interruptor-ativo.png" if sw.pressionado else "res://assets/cenario/interruptor.png", base, 64)

func desenhar_pontes(tela: Vector2) -> void:
	var pontes: Array = []
	match area:
		"floresta": pontes = [Rect2(20 * T, 15.7 * T, 4 * T, 2.6 * T)]
		"palacio": pontes = [Rect2(17 * T, 2.7 * T, 3 * T, 2.6 * T), Rect2(17 * T, 19.7 * T, 3 * T, 2.6 * T)]
		"lago": pontes = [Rect2(18 * T, 7.7 * T, 3 * T, 4.6 * T), Rect2(18 * T, 14.7 * T, 3 * T, 4.6 * T)]
	for p in pontes:
		var r := Rect2(para_tela(p.position, tela), p.size * escala_mundo)
		draw_rect(Rect2(r.position + Vector2(10, 16) * escala_mundo, r.size), Color(0.02, 0.08, 0.14, 0.45))
		var tabuas := 9
		for i in tabuas:
			var y := r.position.y + i * r.size.y / tabuas
			var alt := r.size.y / tabuas
			var tom := 0.86 + float(i % 3) * 0.09
			draw_rect(Rect2(r.position.x, y + 2, r.size.x, alt - 4), Color(0.52 * tom, 0.36 * tom, 0.2 * tom))
			draw_line(Vector2(r.position.x + 8, y + alt * 0.5), Vector2(r.position.x + r.size.x - 8, y + alt * 0.5), Color(0.34, 0.22, 0.12, 0.7), 2.0)
			for lado in [0.12, 0.88]:
				draw_circle(Vector2(r.position.x + r.size.x * lado, y + alt * 0.5), 4.0 * escala_mundo, Color(0.25, 0.16, 0.09))
		for lado in [0.0, 1.0]:
			var x: float = r.position.x + float(lado) * r.size.x
			draw_rect(Rect2(x - 7 * escala_mundo, r.position.y - 6, 14 * escala_mundo, r.size.y + 12), Color(0.4, 0.27, 0.15))
			draw_rect(Rect2(x - 7 * escala_mundo, r.position.y - 6, 5 * escala_mundo, r.size.y + 12), Color(0.62, 0.44, 0.25))
			for i in 4:
				var py := r.position.y + i * r.size.y / 3.0
				draw_circle(Vector2(x, py), 11 * escala_mundo, Color(0.48, 0.32, 0.18))
				draw_circle(Vector2(x, py), 6 * escala_mundo, Color(0.72, 0.52, 0.3))

func desenhar_jogador(tela: Vector2) -> void:
	var base := para_tela(pos, tela)
	sombra(base, 62)
	var cor := Color.WHITE
	if invencivel > 0.0 and rolando_t < 0.0 and int(tempo * 14.0) % 2 == 0:
		cor = Color(1, 1, 1, 0.45)
	if rolando_t >= 0.0:
		var quadro := 1 + int(rolando_t / 0.38 * 4.0) % 4
		desenhar_sprite("res://assets/personagens/heroi-rolar-%d.png" % quadro, base + Vector2(0, 6 * escala_mundo), 104, cor, rolar_dir.x < 0)
		return
	if ataque_t >= 0.0:
		var p := ataque_t / 0.34
		var quadro := clampi(1 + int(p * 8.0), 1, 8)
		var espelhar := ataque_dir.x < 0
		if ataque_dir.y < 0:
			desenhar_sprite("res://assets/personagens/heroi-andar-costas-2.png", base, 118, cor)
		else:
			desenhar_sprite("res://assets/personagens/heroi-ataque-lamina-%d.png" % quadro, base, 126, cor, espelhar)
		# arco de corte unico, varrendo na direcao do golpe
		var centro := base + Vector2(0, -58 * escala_mundo)
		var ang := ataque_dir.angle()
		var varredura := lerpf(-1.15, 0.55, p)
		var raio := 104.0 * escala_mundo
		draw_arc(centro, raio, ang + varredura - 0.85, ang + varredura + 0.25, 28, Color(0.85, 0.93, 1.0, 0.95), 17.0 * escala_mundo)
		draw_arc(centro, raio - 20.0 * escala_mundo, ang + varredura - 0.7, ang + varredura + 0.2, 24, Color(1, 1, 1, 0.85), 8.0 * escala_mundo)
		return
	if andando:
		var quadro := 1 + int(anim_t) % 4
		var nome_dir: String = {"frente": "frente", "costas": "costas", "direita": "lateral-direita", "esquerda": "lateral-esquerda"}[dir_nome]
		var pulo := absf(sin(anim_t * PI)) * 3.0
		desenhar_sprite("res://assets/personagens/heroi-andar-%s-%d.png" % [nome_dir, quadro], base - Vector2(0, pulo * escala_mundo), 118, cor)
	else:
		var respiro := sin(tempo * 2.4) * 2.0
		desenhar_sprite("res://assets/personagens/heroi-parado-%s.png" % dir_nome, base - Vector2(0, respiro * escala_mundo), 118, cor)

func desenhar_npc(n: Dictionary, tela: Vector2) -> void:
	var base := para_tela(n.pos, tela)
	sombra(base, 58)
	var respiro := sin(n.t * 2.2) * 2.0
	if n.prefixo == "guarda":
		var d := "frente"
		if absf(n.dir.x) > absf(n.dir.y):
			d = "direita" if n.dir.x > 0 else "esquerda"
		elif n.dir.y < 0:
			d = "costas"
		var quadro := 1 + int(n.t * 7.0) % 4 if n.andando else 1
		desenhar_sprite("res://assets/personagens/guarda-%s-%d.png" % [d, quadro], base - Vector2(0, respiro * escala_mundo), 124, tint_mundo())
	else:
		var total: int = {"npc-dono-loja-geral": 7, "npc-taverneiro": 7, "npc-ferreiro": 8, "npc-alquimista": 6}.get(n.prefixo, 4)
		var quadro := 1 + int(n.t * 6.0) % total if n.andando else 1
		desenhar_sprite("res://assets/npcs/%s-%d.png" % [n.prefixo, quadro], base - Vector2(0, respiro * escala_mundo), 118, tint_mundo(), n.dir.x < -0.3)
	# balao de conversa
	if pos.distance_to(n.pos) < 150.0 and estado == "jogo":
		var bp := base + Vector2(0, (-150 + sin(tempo * 4.0) * 4.0) * escala_mundo)
		var rb := 24.0 * escala_mundo
		draw_circle(bp, rb, Color(1, 0.97, 0.88, 0.97))
		draw_arc(bp, rb, 0, TAU, 32, Color(0.6, 0.45, 0.2), 3.0)
		draw_colored_polygon(PackedVector2Array([bp + Vector2(-8, rb - 4) * escala_mundo, bp + Vector2(8, rb - 4) * escala_mundo, bp + Vector2(0, rb + 14.0 * escala_mundo)]), Color(1, 0.97, 0.88, 0.97))
		for i in 3:
			draw_circle(bp + Vector2((i - 1) * 13.0 * escala_mundo, 0), 4.2 * escala_mundo, Color(0.35, 0.25, 0.12))

func desenhar_animal(a: Dictionary, tela: Vector2) -> void:
	var base := para_tela(a.pos, tela)
	sombra(base, 46)
	var d := "frente"
	if absf(a.dir.x) > absf(a.dir.y):
		d = "direita" if a.dir.x > 0 else "esquerda"
	elif a.dir.y < 0:
		d = "costas"
	if a.tipo == "gato":
		var quadro := 1 + int(a.t * 9.0) % 4 if a.andando else 1
		desenhar_sprite("res://assets/animais/gato-%s-%d.png" % [d, quadro], base, 62, tint_mundo())
	else:
		var prefixo := "cao" if a.tipo == "cao" else "galinha"
		var quadro_a := 1 + int(a.t * 9.0) % 4 if a.andando else 1
		desenhar_sprite("res://assets/animais/%s-%s-%d.png" % [prefixo, d, quadro_a], base, 64 if a.tipo == "cao" else 52, tint_mundo())

func desenhar_inimigo(e: Dictionary, tela: Vector2) -> void:
	var base := para_tela(e.pos, tela)
	sombra(base, 66)
	var cor := Color(2, 2, 2) if e.flash > 0 else tint_mundo()
	var quadros := {"saqueador": 4, "geleia": 4, "arqueiro": 3, "escaravelho": 4, "lobo": 3,
		"aparicao": 4, "fogo": 4, "tanque": 3, "gargula": 4}
	var prefixos := {"tanque": "pedra"}
	var prefixo: String = prefixos.get(e.tipo, e.tipo)
	var quadro := 1 + int(e.t * 7.0) % int(quadros.get(e.tipo, 3))
	var altura := 118.0
	if e.tipo == "tanque": altura = 150.0
	if e.tipo in ["geleia", "escaravelho"]: altura = 86.0
	if e.tipo == "fogo": altura = 96.0
	var flutua := sin(e.t * 4.0) * 8.0 if e.tipo in ["fogo", "aparicao", "gargula"] else 0.0
	desenhar_sprite("res://assets/inimigos/%s-%d.png" % [prefixo, quadro], base - Vector2(0, flutua * escala_mundo), altura, cor, e.dir.x < -0.2)
	if e.tipo == "tanque":
		desenhar_barra(base + Vector2(-46, -168) * escala_mundo, 92 * escala_mundo, float(e.hp) / 18.0, Color(1, 0.45, 0.4))

func desenhar_chefe(tela: Vector2) -> void:
	var base := para_tela(chefe.pos, tela)
	sombra(base, 150)
	var cor := Color(2, 2, 2) if chefe.flash > 0 else (Color(0.8, 0.72, 1.05) if chefe.fase == 2 else Color.WHITE)
	var quadro := 3 if chefe.estado == "golpe" else 1 + int(chefe.t * 5.0) % 2
	desenhar_sprite("res://assets/inimigos/pedra-%d.png" % quadro, base, 250, cor, chefe.dir.x < -0.2)
	if chefe.estado == "golpe":
		draw_arc(base, 150 * escala_mundo, 0, TAU, 48, Color(1, 0.5, 0.4, 0.7), 6.0 * escala_mundo)

func desenhar_barra(p: Vector2, largura: float, fracao: float, cor: Color) -> void:
	draw_rect(Rect2(p, Vector2(largura, 13)), Color(0, 0, 0, 0.65))
	draw_rect(Rect2(p + Vector2(2, 2), Vector2((largura - 4) * clampf(fracao, 0, 1), 9)), cor)
	draw_rect(Rect2(p, Vector2(largura, 13)), Color(1, 0.85, 0.5), false, 2.0)

func desenhar_hud(tela: Vector2) -> void:
	# coracoes
	for i in vida_max / 2:
		var cheio := vida - i * 2
		var textura := "itens/coracao.png" if cheio >= 2 else ("itens/coracao-metade.png" if cheio == 1 else "itens/coracao-vazio.png")
		desenhar_sprite("res://assets/" + textura, Vector2(52 + i * 56, 66), 48)
	# moedas, gemas, chaves
	desenhar_sprite("res://assets/itens/moeda-ouro.png", Vector2(46, 118), 40)
	desenhar_texto(str(moedas), Vector2(74, 116), 36)
	desenhar_sprite("res://assets/itens/gema-cinzas.png", Vector2(150, 118), 40)
	desenhar_texto(str(gemas), Vector2(178, 116), 36)
	if chaves > 0:
		desenhar_sprite("res://assets/itens/chave.png", Vector2(248, 118), 42)
		desenhar_texto(str(chaves), Vector2(278, 116), 36)
	if chave_chefe:
		desenhar_sprite("res://assets/itens/chave-chefe-1.png", Vector2(340, 118), 46)
	# item equipado + bussola (troca liberada ou negada)
	var caixa := Rect2(tela.x - 240, 24, 96, 96)
	draw_circle(caixa.get_center(), 50, Color(0.13, 0.09, 0.2, 0.72))
	draw_arc(caixa.get_center(), 50, 0, TAU, 48, Color(1, 0.8, 0.4), 4.0)
	draw_arc(caixa.get_center(), 42, 0, TAU, 48, Color(0.66, 0.5, 0.26, 0.9), 2.0)
	if tem_luvas:
		desenhar_sprite("res://assets/itens/luvas-pedra.png", caixa.get_center() + Vector2(0, 38), 78)
	elif tem_bussola:
		desenhar_sprite("res://assets/itens/bussola-rachada.png", caixa.get_center() + Vector2(0, 40), 82)
	else:
		desenhar_sprite("res://assets/itens/mapa.png", caixa.get_center() + Vector2(0, 38), 72)
	if tem_bussola:
		var caixa2 := Rect2(tela.x - 128, 24, 96, 96)
		var liberada := posicao_livre_no_outro_mundo(pos)
		draw_circle(caixa2.get_center(), 50, Color(0.3, 0.2, 0.45, 0.82) if liberada else Color(0.45, 0.16, 0.16, 0.82))
		draw_arc(caixa2.get_center(), 50, 0, TAU, 48, Color(1, 0.82, 0.42) if liberada else Color(1, 0.45, 0.4), 4.0)
		desenhar_sprite("res://assets/itens/bussola-rachada.png", caixa2.get_center() + Vector2(0, 30), 66,
			Color.WHITE if liberada else Color(0.6, 0.55, 0.55))
		desenhar_texto("CINZAS" if plano_cinzas else "LUZ", caixa2.get_center() + Vector2(0, 46), 22,
			Color(0.85, 0.8, 1) if plano_cinzas else Color(1, 0.9, 0.6), true)
	# objetivo
	if objetivo == "":
		atualizar_objetivo()
	if objetivo != "":
		var texto_obj := objetivo.to_upper()
		var larg := fonte.get_string_size(texto_obj, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 92
		var rect := Rect2(tela.x / 2.0 - larg / 2.0, 20, larg, 54)
		draw_rect(rect, Color(0.93, 0.84, 0.62, 0.95))
		draw_rect(rect, Color(0.55, 0.38, 0.18), false, 3.0)
		draw_rect(Rect2(rect.position + Vector2(5, 5), rect.size - Vector2(10, 10)), Color(0.72, 0.55, 0.3, 0.8), false, 2.0)
		desenhar_sprite("res://assets/itens/bussola-rachada.png", Vector2(rect.position.x + 34, rect.position.y + 52), 46)
		desenhar_texto(texto_obj, Vector2(tela.x / 2.0 + 18, 58), 30, Color(0.32, 0.2, 0.1), true, false)
	# nome do lugar
	if lugar_t > 0.0:
		var a := clampf(lugar_t, 0.0, 1.0)
		var larg_l := fonte.get_string_size(lugar_nome.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 80
		draw_rect(Rect2(tela.x / 2.0 - larg_l / 2.0, 92, larg_l, 62), Color(0.1, 0.07, 0.18, 0.72 * a))
		draw_rect(Rect2(tela.x / 2.0 - larg_l / 2.0, 92, larg_l, 62), Color(0.85, 0.65, 0.32, a), false, 3.0)
		desenhar_texto(lugar_nome.to_upper(), Vector2(tela.x / 2.0, 138), 46, Color(1, 0.92, 0.68, a), true)
	if aviso_t > 0.0:
		var a := clampf(aviso_t, 0.0, 1.0)
		var texto_aviso := aviso.to_upper()
		var larg_a := fonte.get_string_size(texto_aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 72
		var rect_a := Rect2(tela.x / 2.0 - larg_a / 2.0, tela.y - 196, larg_a, 62)
		draw_rect(rect_a, Color(0.15, 0.1, 0.24, 0.94 * a))
		draw_rect(rect_a, Color(1, 0.82, 0.42, a), false, 3.0)
		desenhar_texto(texto_aviso, Vector2(tela.x / 2.0, tela.y - 154), 36, Color(1, 0.95, 0.8, a), true)
	# minimapas
	if area.begins_with("s") and area.length() == 2:
		desenhar_minimapa(tela)
	elif area in ["vila", "floresta", "montanha", "palacio", "lago", "deserto", "ruinas"]:
		desenhar_minimapa_mundo(tela)
	# barra do chefe
	if chefe_ativo:
		desenhar_texto(chefe.nome, Vector2(tela.x / 2.0, tela.y - 96), 38, Color(1, 0.85, 0.75), true)
		desenhar_barra(Vector2(tela.x / 2.0 - 360, tela.y - 78), 720, float(chefe.hp) / float(chefe.hp_max), Color(0.9, 0.3, 0.35))
	# item obtido
	if item_t >= 0.0 and not item_obtido.is_empty():
		var centro := tela / 2.0 + Vector2(0, -60)
		var rect := Rect2(centro.x - 380, centro.y - 170, 760, 340)
		draw_rect(rect, Color(0.07, 0.05, 0.15, 0.94))
		draw_rect(rect, Color(1, 0.8, 0.4), false, 4.0)
		var pulo := absf(sin(item_t * 5.0)) * 10.0
		desenhar_sprite("res://assets/" + item_obtido.tex, centro + Vector2(0, -6 - pulo), 150)
		desenhar_texto(item_obtido.titulo, centro + Vector2(0, 66), 48, Color(1, 0.9, 0.6), true)
		desenhar_texto_quebrado(item_obtido.texto, Rect2(rect.position.x + 50, centro.y + 84, 660, 90), 33, Color(1, 0.96, 0.86))
	if usar_touch and estado == "jogo":
		desenhar_touch(tela)

func desenhar_minimapa(tela: Vector2) -> void:
	var origem := Vector2(36, tela.y - 250)
	var salas := {"s1": Vector2(1, 2), "s2": Vector2(1, 1), "s3": Vector2(1, 0), "s4": Vector2(2, 0),
		"s5": Vector2(2, 1), "s6": Vector2(2, 2), "s7": Vector2(3, 2)}
	draw_rect(Rect2(origem - Vector2(12, 34), Vector2(4 * 52 + 24, 3 * 52 + 48)), Color(0.06, 0.05, 0.13, 0.72))
	desenhar_texto("Santuário", origem + Vector2(86, -8), 28, Color(1, 0.9, 0.65), true)
	for sala in salas:
		var p: Vector2 = origem + salas[sala] * 52.0
		var atual: bool = sala == area
		draw_rect(Rect2(p, Vector2(46, 46)), Color(1, 0.8, 0.4, 0.95) if atual else Color(0.35, 0.32, 0.5, 0.9))
		draw_rect(Rect2(p, Vector2(46, 46)), Color(1, 0.9, 0.6), false, 2.0)
		if sala == "s7":
			desenhar_texto("X", p + Vector2(23, 34), 32, Color(1, 0.4, 0.4), true, false)

func desenhar_minimapa_mundo(tela: Vector2) -> void:
	var origem := Vector2(30, tela.y - 520)
	var regioes := {"floresta": Vector2(0, 0), "montanha": Vector2(1, 0), "ruinas": Vector2(2, 0),
		"vila": Vector2(0, 1), "palacio": Vector2(1, 1), "deserto": Vector2(0, 2), "lago": Vector2(2, 2)}
	var rotulos := {"floresta": "FLORESTA", "montanha": "MONTANHA", "ruinas": "RUINAS", "vila": "VILA",
		"palacio": "PALACIO", "deserto": "DESERTO", "lago": "LAGO"}
	draw_rect(Rect2(origem - Vector2(12, 42), Vector2(3 * 92 + 24, 3 * 58 + 56)), Color(0.06, 0.05, 0.13, 0.78))
	draw_rect(Rect2(origem - Vector2(12, 42), Vector2(3 * 92 + 24, 3 * 58 + 56)), Color(0.85, 0.65, 0.32, 0.8), false, 2.0)
	desenhar_texto("AETHEL - " + ("CINZAS" if plano_cinzas else "LUZ"), origem + Vector2(138, -14), 28, Color(0.85, 0.78, 1) if plano_cinzas else Color(1, 0.9, 0.65), true)
	for regiao in regioes:
		var p: Vector2 = origem + Vector2(regioes[regiao].x * 92.0, regioes[regiao].y * 58.0)
		var atual: bool = regiao == area
		draw_rect(Rect2(p, Vector2(86, 52)), Color(1, 0.8, 0.4, 0.95) if atual else Color(0.42, 0.34, 0.5, 0.9) if plano_cinzas else Color(0.3, 0.42, 0.3, 0.9))
		draw_rect(Rect2(p, Vector2(86, 52)), Color(1, 0.9, 0.6), false, 2.0)
		desenhar_texto(rotulos[regiao], p + Vector2(43, 34), 21, Color(0.2, 0.14, 0.08) if atual else Color(1, 0.95, 0.85), true, false)

func desenhar_dialogo(tela: Vector2) -> void:
	var rect := Rect2(tela.x * 0.12, tela.y - 300, tela.x * 0.76, 240)
	draw_rect(rect, Color(0.07, 0.05, 0.15, 0.96))
	draw_rect(rect, Color(1, 0.8, 0.4), false, 4.0)
	draw_rect(Rect2(rect.position + Vector2(14, 14), rect.size - Vector2(28, 28)), Color(0.75, 0.6, 0.35, 0.7), false, 2.0)
	desenhar_texto(dialogo_nome, rect.position + Vector2(44, 66), 44, Color(1, 0.88, 0.58))
	if dialogo_i < dialogo_falas.size():
		desenhar_texto_quebrado(dialogo_falas[dialogo_i], Rect2(rect.position.x + 44, rect.position.y + 92, rect.size.x - 88, 110), 38, Color(1, 0.97, 0.9))
	var ponta := rect.position + Vector2(rect.size.x - 60, rect.size.y - 22 + sin(tempo * 5.0) * 4.0)
	draw_colored_polygon(PackedVector2Array([ponta + Vector2(-16, -18), ponta + Vector2(16, -18), ponta]), Color(1, 0.85, 0.5))

func desenhar_touch(tela: Vector2) -> void:
	botoes_touch.clear()
	# joystick fixo de madeira e bronze (base unica, sem cristal, sem fantasma)
	var base_joy := Vector2(176, tela.y - 176)
	draw_circle(base_joy, 92, Color(0.23, 0.15, 0.09, 0.55))
	draw_arc(base_joy, 92, 0, TAU, 56, Color(0.85, 0.62, 0.28, 0.9), 6.0)
	draw_arc(base_joy, 74, 0, TAU, 56, Color(0.55, 0.38, 0.18, 0.65), 3.0)
	for i in 4:
		var ang := i * PI / 2.0
		var ponta := base_joy + Vector2(cos(ang), sin(ang)) * 82.0
		var perp := Vector2(-sin(ang), cos(ang)) * 9.0
		draw_colored_polygon(PackedVector2Array([ponta, base_joy + Vector2(cos(ang), sin(ang)) * 64.0 + perp, base_joy + Vector2(cos(ang), sin(ang)) * 64.0 - perp]), Color(0.95, 0.78, 0.42, 0.8))
	var knob := base_joy + joy_vec * 46.0
	draw_circle(knob, 46, Color(0.42, 0.27, 0.14, 0.96))
	draw_arc(knob, 46, 0, TAU, 48, Color(0.95, 0.74, 0.38), 5.0)
	draw_arc(knob, 33, 0, TAU, 40, Color(0.62, 0.44, 0.2, 0.9), 3.0)
	for i in 4:
		var ang := i * PI / 2.0 + PI / 4.0
		draw_line(knob, knob + Vector2(cos(ang), sin(ang)) * 30.0, Color(0.85, 0.65, 0.32, 0.85), 4.0)
	draw_circle(knob, 9, Color(0.95, 0.78, 0.42))
	draw_circle(knob, 4, Color(0.5, 0.34, 0.16))
	# botoes dourados dele a direita, todos do mesmo tamanho e alinhados
	var tam := 164.0
	var botoes := [
		["atacar", "ui/btn-b-novo.png", Vector2(tela.x - 176, tela.y - 204)],
		["bussola", "ui/btn-a-novo.png", Vector2(tela.x - 356, tela.y - 158)],
		["rolar", "ui/btn-y-novo.png", Vector2(tela.x - 228, tela.y - 392)],
		["falar", "ui/btn-x-novo.png", Vector2(tela.x - 408, tela.y - 346)],
		["pausa", "ui/btn-pausa-novo.png", Vector2(tela.x - 104, 216)],
	]
	for b in botoes:
		var centro: Vector2 = b[2]
		var t: float = 132.0 if b[0] == "pausa" else tam
		botoes_touch[b[0]] = Rect2(centro - Vector2(t, t) / 2.0, Vector2(t, t))
		var apertado := false
		for id in toques:
			if botoes_touch[b[0]].has_point(toques[id]):
				apertado = true
		draw_circle(centro, t * 0.52, Color(0.03, 0.02, 0.08, 0.28))
		desenhar_sprite("res://assets/" + b[1], centro + Vector2(0, t / 2.0), t,
			Color(1.25, 1.25, 1.25) if apertado else Color.WHITE)

# ---------------------------------------------------------------- testes
func afirmar(condicao: bool, nome: String) -> void:
	teste_total += 1
	if condicao:
		teste_ok += 1
		print("  OK  ", nome)
	else:
		print("  FALHOU  ", nome)

func esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout

func rodar_teste() -> void:
	print("=== TESTE ", teste_modo, " ===")
	if teste_modo == "jogo":
		await teste_playthrough()
	elif teste_modo == "touch":
		await teste_touch()
	elif teste_modo == "limites":
		await teste_limites()
	elif teste_modo == "regioes":
		await teste_regioes()
	elif teste_modo == "save":
		await teste_save()
	elif teste_modo == "ui":
		await teste_ui()
	print("=== RESULTADO: ", teste_ok, "/", teste_total, " ===")
	get_tree().quit(0 if teste_ok == teste_total else 1)

func teste_playthrough() -> void:
	novo_jogo()
	estado = "intro"
	intro_i = 0
	for i in 4:
		avancar_intro()
	afirmar(estado == "jogo" and area == "vila", "menu/intro ate a vila")
	# falar com Bram
	pos = Vector2(27.4 * T, 12.6 * T)
	interagir()
	afirmar(estado == "dialogo", "dialogo com NPC")
	while estado == "dialogo":
		avancar_dialogo()
	# floresta e bau da bussola
	entrar_area("floresta", Vector2(22 * T, 3.4 * T))
	afirmar(inimigos.size() >= 3, "inimigos na floresta Luz")
	pos = Vector2(35 * T, 6.8 * T)
	interagir()
	afirmar(tem_bussola, "pegou a Bussola de Vidro")
	item_t = 3.0
	await esperar(0.1)
	# troca livre e troca negada
	pos = Vector2(22 * T, 10 * T)
	trocar_mundo()
	await esperar(0.8)
	afirmar(plano_cinzas, "trocou para as Cinzas")
	afirmar(inimigos.size() >= 3 and inimigos[0].tipo in ["lobo", "aparicao", "fogo"], "inimigos diferentes nas Cinzas")
	entrar_area("vila", Vector2(16 * T, 7.4 * T)) # dentro de casa (solido)
	trocar_mundo()
	await esperar(0.8)
	afirmar(plano_cinzas, "troca negada em posicao bloqueada")
	pos = Vector2(20 * T, 18 * T)
	trocar_mundo()
	await esperar(0.8)
	afirmar(not plano_cinzas, "voltou para a Luz")
	# santuario s1: chave e porta
	entrar_area("s1", Vector2(15 * T, 14.6 * T))
	pos = Vector2(25 * T, 5.4 * T)
	interagir()
	afirmar(chaves == 1, "chave pequena s1")
	item_t = 3.0
	pos = Vector2(15 * T, 3.4 * T)
	interagir()
	afirmar(flags.get("porta_s1", false) and chaves == 0, "porta trancada aberta com chave")
	# s2 puzzle 1
	entrar_area("s2", Vector2(15 * T, 14.8 * T))
	trocar_mundo()
	await esperar(0.8)
	afirmar(plano_cinzas, "s2 nas Cinzas para ver o bloco")
	for tentativa in 40:
		if flags.get("grade_s2", false):
			break
		var b = blocos[0]
		# posiciona a esquerda do bloco e empurra para a direita ate alinhar; depois de baixo para cima/baixo
		if absf(b.pos.y - 8.5 * T) > 10.0:
			pos = b.pos + Vector2(0, 62) if b.pos.y < 8.5 * T else b.pos + Vector2(0, -62)
			empurrar_blocos(Vector2(0, -1) if b.pos.y > 8.5 * T else Vector2(0, 1))
		else:
			pos = b.pos + Vector2(-62, 0)
			empurrar_blocos(Vector2.RIGHT)
		atualizar_blocos(1.0)
		atualizar_interruptores()
	afirmar(flags.get("grade_s2", false), "puzzle 1: bloco das Cinzas no interruptor abre a grade")
	trocar_mundo()
	await esperar(0.8)
	# s3 puzzle 2
	entrar_area("s3", Vector2(15 * T, 14.8 * T))
	afirmar(not aguas.is_empty(), "canal de agua na Luz")
	trocar_mundo()
	await esperar(0.8)
	pos = Vector2(15 * T, 4.5 * T)
	atualizar_interruptores()
	afirmar(flags.get("drenado", false), "puzzle 2: drenou o canal pelas Cinzas")
	trocar_mundo()
	await esperar(0.8)
	afirmar(not plano_cinzas and aguas.is_empty(), "canal seco na Luz")
	pos = Vector2(25 * T, 14.8 * T)
	interagir()
	afirmar(chaves == 1, "chave pequena s3")
	item_t = 3.0
	# s4 luvas e bloco pesado
	entrar_area("s4", Vector2(15 * T, 14.8 * T))
	pos = Vector2(14 * T, 4.6 * T)
	empurrar_blocos(Vector2.UP)
	afirmar(not blocos[0].movendo, "bloco pesado nao move sem luvas")
	pos = Vector2(6 * T, 5.8 * T)
	interagir()
	afirmar(tem_luvas, "pegou as Luvas de Pedra")
	item_t = 3.0
	for tentativa in 6:
		pos = Vector2(blocos[0].pos.x, blocos[0].pos.y + 62)
		empurrar_blocos(Vector2.UP)
		atualizar_blocos(1.0)
	afirmar(blocos[0].pos.y < 3.5 * T, "bloco pesado empurrado com as luvas")
	# s5 puzzle 3
	entrar_area("s5", Vector2(15 * T, 14.8 * T))
	for tentativa in 10:
		var b = blocos[0]
		if b.pos.distance_to(Vector2(6.5 * T, 8.5 * T)) < 46.0:
			break
		pos = b.pos + Vector2(62, 0)
		empurrar_blocos(Vector2.LEFT)
		atualizar_blocos(1.0)
	pos = Vector2(22.5 * T, 12.5 * T)
	atualizar_interruptores()
	afirmar(flags.get("grade_s5", false), "puzzle 3: dois sinais ao mesmo tempo")
	pos = Vector2(25 * T, 5.4 * T)
	interagir()
	afirmar(chave_chefe, "chave do chefe")
	item_t = 3.0
	# s6 porta do chefe
	entrar_area("s6", Vector2(15 * T, 14.8 * T))
	pos = Vector2(15 * T, 3.4 * T)
	interagir()
	afirmar(flags.get("porta_chefe", false), "porta do chefe aberta")
	# s7 chefe duas fases
	entrar_area("s7", Vector2(15 * T, 14.4 * T))
	afirmar(chefe_ativo and chefe.fase == 1, "chefe fase 1 na Luz")
	dir = Vector2.UP
	dir_nome = "costas"
	for golpe in 40:
		if not chefe_ativo:
			break
		pos = chefe.pos + Vector2(0, 120)
		ataque_t = -1.0
		invencivel = 1.0
		atacar()
		await esperar(0.05)
	afirmar(flags.get("chefe_derrotado", false), "chefe derrotado")
	afirmar(plano_cinzas, "fase 2 aconteceu nas Cinzas")
	# bau final
	pos = Vector2(15 * T, 6.4 * T)
	interagir()
	afirmar(flags.get("bau_final", false), "bau final com a pista do mestre")
	item_t = 3.0
	await esperar(0.2)
	afirmar(estado == "final", "tela Fim da Demo")
	# rolar e dano/game over/respawn
	estado = "jogo"
	ataque_t = -1.0
	rolar()
	afirmar(rolando_t >= 0.0, "rolar funciona")
	rolando_t = -1.0
	invencivel = 0.0
	vida = 1
	sofrer_dano(2, pos + Vector2(50, 0))
	afirmar(estado == "gameover", "game over ao zerar coracoes")
	renascer()
	afirmar(estado == "jogo" and vida == vida_max, "respawn no checkpoint")

func _tecla(codigo: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = codigo
	ev.keycode = codigo
	ev.pressed = true
	return ev

func teste_ui() -> void:
	novo_jogo()
	ir_tela("menu")
	escolher_menu(3)
	afirmar(estado == "ajustes" and ui_pilha == ["menu"], "menu -> ajustes")
	ajustes_i = 8
	tecla_ajustes(_tecla(KEY_ENTER))
	afirmar(estado == "menu" and ui_pilha.is_empty(), "ajustes voltar = menu sem pausa por cima")
	escolher_menu(2)
	afirmar(estado == "comojogar" and ui_pilha == ["menu"], "menu -> como jogar")
	voltar_painel()
	afirmar(estado == "menu", "como jogar voltar = menu")
	escolher_menu(3)
	tecla_ajustes(_tecla(KEY_ESCAPE))
	afirmar(estado == "menu", "ajustes Esc = menu")
	entrar_area("vila", Vector2(22 * T, 17 * T))
	ir_tela("jogo")
	tecla_pressionada(_tecla(teclas.pausa))
	afirmar(estado == "pausa" and ui_pilha.is_empty(), "jogo -> pausa")
	escolher_pausa(3)
	afirmar(estado == "ajustes" and ui_pilha == ["pausa"], "pausa -> ajustes")
	ajustes_i = 8
	tecla_ajustes(_tecla(KEY_ENTER))
	afirmar(estado == "pausa" and ui_pilha.is_empty(), "ajustes voltar = pausa")
	escolher_pausa(2)
	afirmar(estado == "comojogar" and ui_pilha == ["pausa"], "pausa -> controles")
	voltar_painel()
	afirmar(estado == "pausa", "controles voltar = pausa")
	escolher_pausa(0)
	afirmar(estado == "jogo" and ui_pilha.is_empty(), "pausa continuar = jogo")
	tecla_pressionada(_tecla(teclas.pausa))
	escolher_pausa(4)
	afirmar(estado == "menu" and ui_pilha.is_empty() and existe_save(), "pausa salvar e sair = menu")
	escolher_menu(1)
	afirmar(estado == "jogo", "menu continuar = jogo")
	ir_tela("menu")
	var tela := get_viewport_rect().size
	toque_pressionado(rect_menu_item(3, tela).get_center(), 1)
	afirmar(estado == "ajustes", "toque menu -> ajustes")
	toque_pressionado(rect_ajuste_item(8, tela).get_center(), 2)
	afirmar(estado == "menu", "toque ajustes voltar = menu")
	await esperar(0.2)

func teste_touch() -> void:
	novo_jogo()
	estado = "jogo"
	usar_touch = true
	queue_redraw()
	await esperar(0.2)
	# joystick: toque na base fixa e arrasto
	var tela0 := get_viewport_rect().size
	var base_joy_teste := Vector2(176, tela0.y - 176)
	toque_pressionado(base_joy_teste, 1)
	afirmar(joy_ativo, "joystick virtual ativado")
	var ev := InputEventScreenDrag.new()
	ev.index = 1
	ev.position = base_joy_teste + Vector2(90, 0)
	_input(ev)
	afirmar(joy_vec.x > 0.5, "joystick arrastado para a direita")
	toque_pressionado(base_joy_teste + Vector2(-60, -60), 9)
	afirmar(joy_id == 1 and joy_base == base_joy_teste, "segundo dedo nao cria joystick fantasma")
	pos = Vector2(22 * T, 20 * T)
	var antes := pos
	atualizar_jogo(0.5)
	afirmar(pos.x > antes.x, "jogador andou com o joystick")
	# multitoque: botao atacar com joystick segurado
	tem_bussola = true
	queue_redraw()
	await esperar(0.1)
	var tela := get_viewport_rect().size
	toque_pressionado(botoes_touch["atacar"].get_center(), 2)
	afirmar(ataque_t >= 0.0 and joy_ativo, "atacou sem soltar o joystick (multitoque)")
	ataque_t = -1.0
	toque_pressionado(botoes_touch["bussola"].get_center(), 3)
	afirmar(fenda_t >= 0.0, "botao bussola trocou de mundo")
	await esperar(0.8)
	toque_pressionado(botoes_touch["pausa"].get_center(), 4)
	afirmar(estado == "pausa", "botao pausa abriu o menu")
	toque_pressionado(rect_menu_item(1, tela).get_center(), 5)
	afirmar(estado == "jogo" and existe_save(), "salvar pelo menu de pausa touch")

func teste_limites() -> void:
	novo_jogo()
	estado = "jogo"
	for destino in [Vector2(0, 9000), Vector2(0, -9000), Vector2(9000, 0), Vector2(-9000, 0)]:
		pos = Vector2(22 * T, 17 * T)
		pos = mover_entidade(pos, destino, 20.0)
		var w := float(area_dados.w) * T
		var h := float(area_dados.h) * T
		afirmar(pos.x >= 0.0 and pos.x <= w and pos.y >= 0.0 and pos.y <= h, "nao atravessa limite do mapa " + str(destino))
		camera = pos
		var tela := get_viewport_rect().size
		var na_tela := para_tela(pos, tela)
		afirmar(na_tela.x > 0.0 and na_tela.x < tela.x and na_tela.y > 0.0 and na_tela.y < tela.y, "Lior enquadrado na borda " + str(destino))
	entrar_area("floresta", Vector2(22 * T, 12 * T))
	pos = mover_entidade(pos, Vector2(0, 9000), 20.0)
	afirmar(pos.y <= float(area_dados.h) * T, "floresta: nao sai pelo sul sem bussola")

func teste_regioes() -> void:
	novo_jogo()
	estado = "jogo"
	for regiao in ["montanha", "palacio", "lago", "deserto", "ruinas", "floresta", "vila"]:
		entrar_area(regiao, Vector2(18 * T, 13 * T))
		afirmar(area == regiao and not saidas.is_empty(), "regiao exploravel: " + regiao)
		for s in saidas:
			pos = s.rect.get_center()
			afirmar(s.rect.has_point(pos), "saida alcancavel " + regiao + " -> " + s.para)
		pos = Vector2(18 * T, 13 * T)
		pos = mover_entidade(pos, Vector2(0, 9000), 20.0)
		afirmar(pos.y <= float(area_dados.h) * T, "limite sul fechado em " + regiao)

func teste_save() -> void:
	novo_jogo()
	estado = "jogo"
	tem_bussola = true
	tem_luvas = true
	moedas = 37
	chaves = 2
	entrar_area("s4", Vector2(15 * T, 10 * T))
	salvar_jogo()
	moedas = 0
	tem_luvas = false
	area = "vila"
	afirmar(carregar_jogo(), "save carregado")
	afirmar(area == "s4" and moedas == 37 and tem_luvas and chaves == 2, "save restaurou area, itens e moedas")
	entrar_area(area, pos)
	afirmar(area == "s4", "continuar na sala salva")

func preparar_shot() -> void:
	usar_touch = "touch" in shot_nome or "joy" in shot_nome
	var base_shot := shot_nome.replace("-2220", "")
	estado = "jogo"
	tem_bussola = true
	tem_luvas = true
	match base_shot:
		"titulo": estado = "titulo"
		"menu": estado = "menu"
		"intro": estado = "intro"; intro_i = 2
		"vila", "vila-touch":
			entrar_area("vila", Vector2(22 * T, 17 * T))
		"vila-cinzas":
			plano_cinzas = true
			entrar_area("vila", Vector2(22 * T, 17 * T))
		"floresta":
			entrar_area("floresta", Vector2(22 * T, 12 * T))
		"s2":
			plano_cinzas = true
			entrar_area("s2", Vector2(12 * T, 11 * T))
		"s3":
			entrar_area("s3", Vector2(15 * T, 12 * T))
		"s5":
			entrar_area("s5", Vector2(10 * T, 11 * T))
		"chefe":
			entrar_area("s7", Vector2(15 * T, 12 * T))
		"chefe2":
			plano_cinzas = true
			entrar_area("s7", Vector2(15 * T, 12 * T))
			if chefe_ativo:
				chefe.fase = 2
				chefe.hp = 24
		"ataque":
			entrar_area("vila", Vector2(22 * T, 17 * T))
			dir = Vector2.RIGHT
			atacar()
			ataque_t = 0.16
		"dialogo":
			entrar_area("vila", Vector2(26 * T, 12.4 * T))
			iniciar_dialogo("Bram", falas("bram"))
		"pausa":
			entrar_area("vila", Vector2(22 * T, 17 * T))
			estado = "pausa"
		"comojogar": estado = "comojogar"
		"ajustes":
			ir_tela("menu"); abrir_painel("ajustes"); ui_fade = 0.0
		"ajustes-pausa":
			entrar_area("vila", Vector2(22 * T, 17 * T)); ir_tela("jogo")
			ui_pilha.clear(); estado = "pausa"; abrir_painel("ajustes"); ui_fade = 0.0
		"ponte":
			entrar_area("floresta", Vector2(22 * T, 17 * T))
		"vila-joy":
			usar_touch = true
			entrar_area("vila", Vector2(22 * T, 17 * T))
			joy_ativo = true; joy_vec = Vector2(0.8, -0.4)
		"interior-oficina":
			entrar_area("int-oficina", Vector2(12 * T, 11.4 * T))
		"interior-loja":
			entrar_area("int-loja", Vector2(12 * T, 11.4 * T))
		"montanha", "palacio", "lago", "deserto", "ruinas":
			entrar_area(base_shot, Vector2(18 * T, 15 * T))
		"campo":
			entrar_area("vila", Vector2(10 * T, 24 * T))
		"final":
			estado = "final"
			tempo_jogo = 1830
			moedas = 84
			gemas = 9
	camera = pos
	queue_redraw()
