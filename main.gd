extends Node2D
# Echoes of Aethel: O Véu Partido — 0.9.8-beta (portal lateral corrigido:
# sem sombra, sem escadinha, inteiro visivel, SEM correntes/cadeado,
# arco frontal fino dele com luz PRETA quando fechado; fundos extras HD da 0.9.6 + vistoria 0.9.5;
# Lanternas/Torre/Portao/Terraco/Lago/Desfiladeiro/Escadaria Real/Defesa da Vila/Portais;
# 18 principais + 9 extras = 27; extra abre ao vencer o chefe do ato)
# passado x futuro, automato/drone/temponauta, Guardiao do Relogio e
# slime neon; mantem Ato 5, sombra suave e slime em quase toda fase)
# Action RPG lateral: vila hub, fases por atos, combo, HP/MP, habilidades,
# poções, portal e a bússola trocando a fase entre Luz e Cinzas.

const VERSAO := "0.9.8-beta"
const LANE_MAX := 250.0
const PORTAL_LANE := 202.0 # 0.9.8: base assentada no chao, sem sombra # lane da base do portal (profundidade)
const PORTAL_RAIO_X := 150.0 # barreira a esquerda da abertura estreita
const PORTAL_ALT := 540.0 # 0.9.8: arco frontal fino dele
const PORTAL_ABERTURA_FRAC := 0.5 # centro do arco frontal (1260x2160) # abertura estreita a esquerda da arte dele
func portal_largura() -> float:
	return PORTAL_ALT * 1260.0 / 2160.0 # ~315px: parede fina no fim da fase

var fonte: Font
var fonte_ui: Font # Vila de Aethel Pixel Bold (UI de madeira 0.9.1)
var ui_press_i := -1
var ui_press_t := 0.0
var tex_cache := {}
var estado := "vila" # 0.9.2: boot direto na vila-menu, sem toque para iniciar (titulo so arte da intro)
var estado_antes_pausa := "vila"
var pausa_retorno_sub := false # Ajustes/Controles abertos da pausa voltam p/ pausa sem apagar o "jogo" (0.9.5)
var loja_ultima_compra_ms := -10000
var loja_ultimo_item := ""
var tempo := 0.0
var usar_touch := false
var teste_modo := ""
var teste_ok := 0
var teste_total := 0
var shot_nome := ""
var shot_frames := 0
var shot_frame_alvo := 14

# ajustes (mesmo arquivo das versoes anteriores)
var vol_musica := 0.8
var vol_sfx := 0.9
var tela_cheia := true
var sombra_suave := true # teste do Fabricio: suave ancora sem mancha dura
var sombra_modo_teste := "" # "", "atual", "sem", "suave" (grade A/B/C)
var quebra_guarda_atual := false
var troca_forcada_x := -1.0 # 5-2 vitrais / 6-2 feixes: arrasta p/ Cinzas
var troca_forcada_objetivo := "OS VITRAIS QUEBRARAM. TERMINE A GALERIA NAS CINZAS"
var troca_forcada_aviso := "Os vitrais quebram para o Vale das Cinzas!"
var lentidao_t := 0.0 # flecha de tempo do temponauta: 2s lento, sem travar
var inversao_t := 0.0 # pulso do Guardiao: 3s invertendo movimento/ataque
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
var estrelas := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] # 27 fases desde o perfil novo (0.9.5: extra na 1a sessao travava no portal)
var tem_save := false

# jogador
var pos := Vector2(400, 130) # x no mundo, y = faixa do chao (0..250)
var facing := 1
var andando := false
var anim_t := 0.0
var ultimo_tempo_passo := -1
# camadas de rolagem continua (sugestao do Fabricio, 0.8.4): CanvasLayer
# + TextureRect + shader canvas_item deslocando UV com wrap sem emenda.
# Menu: fundo da vila parado em layer -2, nevoa/poeira TIME lento em -1
# (atras das placas). Fase: nevoa/estrelas layer 1 e tufos de primeiro
# plano layer 2 com offset alimentado pela CAMERA (sem TIME autonomo:
# fundo nao anda com o Lior parado), parallax por camada.
var camada_fundo_vila: CanvasLayer
var camada_ambiente_menu: CanvasLayer
var camada_nevoa_fase: CanvasLayer
var camada_nevoa_fundo: CanvasLayer
var mat_nevoa_fundo: ShaderMaterial
# 0.9.3: clima gotico aprovado so no Vale das Cinzas (grade indigo/
# abismo + nevoa em camadas + poeira marfim/ambar, personagens fora).
# forca interpolada na troca de plano; 1.0 atos 1-5, 0.9 Cidade das
# Fendas (neon legivel), 0 na Luz e na vila.
var atmosfera_forca := 0.0
var atmosfera_alvo := 0.0
var camada_frente_shader: CanvasLayer
var rect_frente_shader: TextureRect
var mat_nevoa_fase: ShaderMaterial
var mat_frente_shader: ShaderMaterial
# 0.8.5: fundo HD da fase em CanvasLayer -2 (cover + parallax leve) e
# chao novo (tile pintado 2048px, padrao da previa do Fabricio) em
# CanvasLayer -1 rolando pelo shader amarrado a camera (sem TIME).
var camada_fundo_fase: CanvasLayer
var rect_fundo_fase: TextureRect
var rect_fundo_vila: TextureRect
var mat_fundo_vila: ShaderMaterial
var mat_fundo_fase: ShaderMaterial
var camada_particulas_fundo: CanvasLayer
var particulas_fundo: CPUParticles2D
var petalas_vila: CPUParticles2D
var particulas_tipo_atual := ""
var vila_animada := false
# 0.8.6-beta-teste: fundos animados pelo metodo do pacote do Fabricio
# (fundo.gdshader + mascaras + nuvens) sobre os fundos HD aprovados.
# luzes: [x, y, raio, forca, r, g, b, velocidade] em fracoes da imagem.
const FUNDOS_BASE_SEM_NUVENS := ["fundo-montanha-luz", "fundo-lago-luz", "fundo-deserto-luz", "fundo-chefe"]
const FUNDOS_ANIMADOS := {
	"fundo-vila-nova": {"vel_nuvens": 7.0, "ondular_ceu": 0.5, "forca_vento": 2.2, "vel_agua": 95.0, "raios_sol": 0.25, "alpha_nuvens": 0.95, "particulas": "fumaca", "luzes": [[0.645, 0.436, 0.038, 0.38, 1, 0.52, 0.16, 9], [0.245, 0.441, 0.024, 0.26, 1, 0.72, 0.35, 7], [0.335, 0.441, 0.024, 0.26, 1, 0.72, 0.35, 8], [0.924, 0.452, 0.026, 0.28, 1, 0.72, 0.35, 6], [0.500, 0.630, 0.068, 0.16, 0.45, 0.75, 1, 2.5], [0.810, 0.165, 0.085, 0.13, 1, 0.90, 0.68, 1], [0.362, 0.252, 0.030, 0.20, 0.72, 0.42, 1, 3], [0.717, 0.460, 0.024, 0.22, 1, 0.78, 0.42, 5]]},
	"fundo-vila": {"vel_nuvens": 13.0, "ondular_ceu": 1.1, "forca_vento": 2.1, "vel_agua": 75.0, "raios_sol": 0.30, "alpha_nuvens": 0.80, "particulas": "fumaca", "luzes": [[0.140, 0.470, 0.034, 0.20, 1, 0.65, 0.2, 7], [0.290, 0.500, 0.030, 0.20, 1, 0.65, 0.2, 8], [0.365, 0.325, 0.038, 0.24, 0.72, 0.42, 1, 3], [0.655, 0.475, 0.048, 0.34, 1, 0.55, 0.18, 9], [0.895, 0.475, 0.030, 0.20, 1, 0.65, 0.2, 7], [0.500, 0.680, 0.075, 0.15, 0.45, 0.75, 1, 2.5], [0.775, 0.215, 0.095, 0.10, 1, 0.90, 0.68, 1]]},
	"fundo-floresta-luz": {"vel_nuvens": 0.0, "ondular_ceu": 2.5, "forca_vento": 3.0, "raios_sol": 1.0, "particulas": "polen", "luzes": [[0.286, 0.529, 0.045, 0.30, 1, 0.65, 0.2, 5], [0.492, 0.430, 0.045, 0.30, 1, 0.65, 0.2, 6], [0.731, 0.526, 0.045, 0.30, 1, 0.65, 0.2, 4.5], [0.824, 0.112, 0.085, 0.12, 1, 0.95, 0.7, 1.3]]},
	"fundo-floresta-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 2.0, "forca_vento": 1.6, "estrelas": 1.0, "limite_estrelas": 0.32, "particulas": "vagalume_roxo", "luzes": [[0.286, 0.397, 0.055, 0.38, 1, 0.65, 0.2, 6], [0.492, 0.324, 0.052, 0.38, 1, 0.65, 0.2, 5], [0.734, 0.410, 0.055, 0.38, 1, 0.65, 0.2, 7], [0.822, 0.108, 0.080, 0.10, 0.85, 0.88, 1, 1], [0.130, 0.670, 0.042, 0.26, 0.70, 0.35, 1, 1.8], [0.420, 0.680, 0.042, 0.26, 0.70, 0.35, 1, 2.4], [0.620, 0.660, 0.042, 0.26, 0.70, 0.35, 1, 2.0], [0.780, 0.670, 0.042, 0.26, 0.70, 0.35, 1, 2.7], [0.920, 0.680, 0.042, 0.26, 0.70, 0.35, 1, 1.6]]},
	"fundo-montanha-luz": {"vel_nuvens": 13.0, "ondular_ceu": 0.0, "forca_vento": 2.6, "vel_agua": 95.0, "raios_sol": 0.65, "particulas": "polen", "luzes": [[0.872, 0.125, 0.100, 0.14, 1, 0.95, 0.7, 1.2], [0.812, 0.438, 0.032, 0.34, 1, 0.68, 0.25, 4], [0.540, 0.670, 0.070, 0.10, 0.55, 0.85, 1, 2.2]]},
	"fundo-montanha-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 1.8, "forca_vento": 1.8, "estrelas": 1.0, "limite_estrelas": 0.30, "particulas": "neve", "luzes": [[0.885, 0.105, 0.082, 0.10, 0.85, 0.88, 1, 1], [0.180, 0.720, 0.052, 0.32, 0.70, 0.35, 1, 2.0], [0.450, 0.730, 0.052, 0.32, 0.70, 0.35, 1, 2.6], [0.720, 0.720, 0.052, 0.32, 0.70, 0.35, 1, 1.7], [0.900, 0.720, 0.052, 0.32, 0.70, 0.35, 1, 2.3]]},
	"fundo-ruinas-luz": {"vel_nuvens": 0.0, "ondular_ceu": 2.5, "forca_vento": 1.2, "relampago": 1.0, "cor_relampago": Color(0.45, 0.95, 0.90), "particulas": "chuva", "luzes": [[0.870, 0.090, 0.075, 0.12, 0.85, 0.95, 0.95, 1], [0.772, 0.589, 0.038, 0.38, 1, 0.65, 0.2, 9], [0.859, 0.578, 0.038, 0.38, 1, 0.65, 0.2, 8]]},
	"fundo-ruinas-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 2.5, "forca_vento": 1.2, "estrelas": 0.55, "limite_estrelas": 0.28, "relampago": 1.0, "cor_relampago": Color(0.62, 0.45, 1.0), "particulas": "nevoa", "luzes": [[0.880, 0.090, 0.070, 0.12, 0.85, 0.88, 1, 1], [0.772, 0.611, 0.038, 0.38, 1, 0.65, 0.2, 9], [0.861, 0.611, 0.038, 0.38, 1, 0.65, 0.2, 8], [0.120, 0.790, 0.045, 0.28, 0.70, 0.35, 1, 2.0], [0.380, 0.800, 0.045, 0.28, 0.70, 0.35, 1, 2.6], [0.730, 0.790, 0.045, 0.28, 0.70, 0.35, 1, 1.8], [0.920, 0.800, 0.045, 0.28, 0.70, 0.35, 1, 2.2]]},
	"fundo-lago-luz": {"vel_nuvens": 13.0, "ondular_ceu": 0.0, "forca_vento": 2.2, "vel_agua": 80.0, "raios_sol": 0.55, "particulas": "polen", "luzes": [[0.092, 0.120, 0.090, 0.14, 1, 0.95, 0.7, 1.3], [0.525, 0.575, 0.035, 0.16, 1, 0.80, 0.35, 2.5]]},
	"fundo-lago-cinzas": {"vel_nuvens": 7.0, "ondular_ceu": 1.2, "forca_vento": 1.5, "vel_agua": 65.0, "estrelas": 1.0, "limite_estrelas": 0.40, "alpha_nuvens": 0.85, "particulas": "vagalume_roxo", "luzes": [[0.132, 0.075, 0.075, 0.13, 0.78, 0.72, 1, 1], [0.525, 0.575, 0.035, 0.15, 1, 0.78, 0.35, 2.2], [0.130, 0.680, 0.060, 0.10, 0.70, 0.40, 1, 1.6]]},
	"fundo-deserto-luz": {"vel_nuvens": 15.0, "ondular_ceu": 0.0, "forca_vento": 1.4, "calor": [0.42, 0.60], "particulas": "areia", "luzes": [[0.855, 0.105, 0.098, 0.15, 1, 0.95, 0.7, 1.5]]},
	"fundo-deserto-cinzas": {"vel_nuvens": 7.0, "ondular_ceu": 1.2, "forca_vento": 1.6, "estrelas": 1.0, "limite_estrelas": 0.26, "relampago": 1.0, "cor_relampago": Color(0.62, 0.42, 1.0), "alpha_nuvens": 0.85, "particulas": "areia", "luzes": [[0.855, 0.075, 0.075, 0.12, 0.85, 0.88, 1, 1], [0.675, 0.110, 0.090, 0.18, 0.70, 0.42, 1, 3], [0.210, 0.730, 0.040, 0.24, 0.70, 0.35, 1, 2.0], [0.410, 0.760, 0.040, 0.24, 0.70, 0.35, 1, 2.5], [0.680, 0.720, 0.040, 0.24, 0.70, 0.35, 1, 1.8], [0.910, 0.730, 0.040, 0.24, 0.70, 0.35, 1, 2.2]]},
	"fundo-palacio-salao-luz": {"vel_nuvens": 6.0, "ondular_ceu": 1.6, "forca_vento": 2.0, "raios_sol": 0.85, "alpha_nuvens": 0.55, "particulas": "polen", "luzes": [[0.163, 0.42, 0.075, 0.16, 1, 0.82, 0.45, 1.6], [0.837, 0.42, 0.075, 0.16, 1, 0.82, 0.45, 1.9], [0.500, 0.20, 0.055, 0.30, 1, 0.72, 0.32, 6], [0.080, 0.40, 0.030, 0.26, 1, 0.65, 0.2, 7], [0.920, 0.40, 0.030, 0.26, 1, 0.65, 0.2, 8], [0.500, 0.43, 0.045, 0.20, 1, 0.85, 0.5, 2.2]]},
	"fundo-palacio-salao-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 1.4, "forca_vento": 1.5, "estrelas": 0.9, "limite_estrelas": 0.68, "relampago": 1.0, "cor_relampago": Color(0.62, 0.45, 1.0), "particulas": "vagalume_roxo", "luzes": [[0.163, 0.42, 0.070, 0.14, 0.72, 0.5, 1, 1.8], [0.837, 0.42, 0.070, 0.14, 0.72, 0.5, 1, 2.1], [0.080, 0.40, 0.030, 0.30, 1, 0.65, 0.2, 7], [0.920, 0.40, 0.030, 0.30, 1, 0.65, 0.2, 8], [0.160, 0.78, 0.045, 0.28, 0.70, 0.35, 1, 2.0], [0.840, 0.78, 0.045, 0.28, 0.70, 0.35, 1, 2.4]]},
	"fundo-palacio-trono-luz": {"vel_nuvens": 6.0, "ondular_ceu": 1.6, "forca_vento": 2.0, "raios_sol": 0.9, "alpha_nuvens": 0.55, "particulas": "polen", "luzes": [[0.500, 0.215, 0.085, 0.22, 1, 0.85, 0.5, 1.7], [0.122, 0.40, 0.070, 0.15, 1, 0.82, 0.45, 1.6], [0.878, 0.40, 0.070, 0.15, 1, 0.82, 0.45, 1.9], [0.500, 0.52, 0.060, 0.20, 1, 0.78, 0.4, 2.4], [0.300, 0.30, 0.032, 0.28, 1, 0.65, 0.2, 7], [0.700, 0.30, 0.032, 0.28, 1, 0.65, 0.2, 8]]},
	"fundo-palacio-trono-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 1.4, "forca_vento": 1.5, "estrelas": 0.9, "limite_estrelas": 0.68, "relampago": 1.0, "cor_relampago": Color(0.62, 0.45, 1.0), "particulas": "nevoa", "luzes": [[0.500, 0.215, 0.090, 0.26, 0.72, 0.45, 1, 2.6], [0.122, 0.40, 0.065, 0.13, 0.72, 0.5, 1, 1.8], [0.878, 0.40, 0.065, 0.13, 0.72, 0.5, 1, 2.1], [0.500, 0.55, 0.065, 0.30, 0.70, 0.35, 1, 3.2], [0.180, 0.78, 0.045, 0.28, 0.70, 0.35, 1, 2.0], [0.820, 0.78, 0.045, 0.28, 0.70, 0.35, 1, 2.4]]},
	"fundo-futuro-luz": {"vel_nuvens": 12.0, "ondular_ceu": 0.8, "forca_vento": 2.4, "vel_agua": 85.0, "raios_sol": 0.45, "alpha_nuvens": 0.75, "particulas": "neon", "luzes": [[0.235, 0.630, 0.075, 0.34, 0.68, 0.38, 1, 2.2], [0.845, 0.555, 0.070, 0.34, 0.68, 0.38, 1, 2.9], [0.445, 0.625, 0.035, 0.30, 0.68, 0.38, 1, 3.6], [0.340, 0.430, 0.055, 0.22, 0.35, 0.85, 1, 5.0], [0.405, 0.530, 0.040, 0.22, 1, 0.4, 0.9, 6.5], [0.315, 0.570, 0.038, 0.20, 0.35, 0.9, 1, 4.2], [0.695, 0.510, 0.045, 0.22, 0.35, 0.85, 1, 5.8], [0.645, 0.625, 0.040, 0.20, 0.4, 0.8, 1, 4.6], [0.685, 0.615, 0.032, 0.24, 1, 0.62, 0.25, 3.4], [0.985, 0.465, 0.040, 0.22, 1, 0.4, 0.9, 6.0], [0.725, 0.610, 0.040, 0.16, 0.6, 0.85, 1, 2.6], [0.180, 0.820, 0.050, 0.16, 0.4, 0.85, 1, 3.0], [0.420, 0.860, 0.050, 0.16, 1, 0.66, 0.3, 3.8], [0.660, 0.830, 0.050, 0.16, 0.72, 0.4, 1, 4.6], [0.880, 0.870, 0.050, 0.16, 0.4, 0.9, 1, 5.4]]},
	"fundo-futuro-cinzas": {"vel_nuvens": 7.0, "ondular_ceu": 1.4, "forca_vento": 1.9, "vel_agua": 70.0, "estrelas": 1.0, "limite_estrelas": 0.42, "relampago": 1.0, "cor_relampago": Color(0.62, 0.42, 1.0), "raios_sol": 0.38, "alpha_nuvens": 0.85, "particulas": "vagalume_roxo", "luzes": [[0.235, 0.630, 0.080, 0.44, 0.72, 0.4, 1, 2.6], [0.845, 0.555, 0.075, 0.44, 0.72, 0.4, 1, 3.3], [0.445, 0.625, 0.038, 0.38, 0.72, 0.4, 1, 4.0], [0.340, 0.430, 0.058, 0.30, 0.35, 0.9, 1, 5.6], [0.405, 0.530, 0.042, 0.30, 1, 0.42, 0.95, 7.0], [0.695, 0.510, 0.048, 0.30, 0.35, 0.9, 1, 6.2], [0.645, 0.625, 0.042, 0.28, 0.4, 0.85, 1, 5.0], [0.985, 0.465, 0.042, 0.30, 1, 0.42, 0.95, 6.6], [0.725, 0.610, 0.042, 0.20, 0.62, 0.8, 1, 3.0], [0.180, 0.820, 0.052, 0.24, 0.42, 0.9, 1, 3.4], [0.420, 0.860, 0.052, 0.24, 1, 0.68, 0.32, 4.2], [0.660, 0.830, 0.052, 0.24, 0.75, 0.42, 1, 5.0], [0.880, 0.870, 0.052, 0.24, 0.42, 0.95, 1, 5.8], [0.070, 0.175, 0.045, 0.20, 0.45, 0.9, 1, 2.4]]},
	"fundo-extra-lanternas-luz": {"vel_nuvens": 0.0, "ondular_ceu": 2.2, "forca_vento": 2.8, "raios_sol": 0.8, "particulas": "polen", "luzes": [[0.212, 0.500, 0.042, 0.34, 1, 0.65, 0.2, 5], [0.462, 0.405, 0.042, 0.34, 1, 0.65, 0.2, 6], [0.712, 0.500, 0.042, 0.34, 1, 0.65, 0.2, 4.5]]},
	"fundo-extra-lanternas-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 1.8, "forca_vento": 1.6, "estrelas": 1.0, "limite_estrelas": 0.30, "particulas": "vagalume_roxo", "luzes": [[0.212, 0.500, 0.052, 0.42, 1, 0.65, 0.2, 6], [0.462, 0.405, 0.052, 0.42, 1, 0.65, 0.2, 7], [0.712, 0.500, 0.052, 0.42, 1, 0.65, 0.2, 5]]},
	"fundo-extra-torre-luz": {"vel_nuvens": 9.0, "ondular_ceu": 0.6, "forca_vento": 2.4, "vel_agua": 95.0, "raios_sol": 0.6, "alpha_nuvens": 0.6, "particulas": "polen", "luzes": [[0.845, 0.125, 0.095, 0.14, 1, 0.95, 0.7, 1.2], [0.792, 0.425, 0.032, 0.36, 1, 0.68, 0.25, 4]]},
	"fundo-extra-torre-cinzas": {"vel_nuvens": 5.0, "ondular_ceu": 1.2, "forca_vento": 1.7, "vel_agua": 85.0, "estrelas": 1.0, "limite_estrelas": 0.32, "alpha_nuvens": 0.7, "particulas": "neve", "luzes": [[0.845, 0.125, 0.085, 0.12, 0.85, 0.88, 1, 1], [0.792, 0.425, 0.038, 0.42, 1, 0.68, 0.25, 5]]},
	"fundo-extra-portao-luz": {"vel_nuvens": 8.0, "ondular_ceu": 0.8, "forca_vento": 2.2, "raios_sol": 0.7, "alpha_nuvens": 0.55, "particulas": "polen", "luzes": [[0.500, 0.285, 0.045, 0.40, 1, 0.25, 0.3, 3], [0.415, 0.500, 0.034, 0.34, 1, 0.65, 0.2, 6], [0.585, 0.500, 0.034, 0.34, 1, 0.65, 0.2, 7], [0.088, 0.525, 0.030, 0.30, 1, 0.68, 0.3, 5], [0.315, 0.525, 0.030, 0.30, 1, 0.68, 0.3, 5.5], [0.655, 0.525, 0.030, 0.30, 1, 0.68, 0.3, 6], [0.915, 0.525, 0.030, 0.30, 1, 0.68, 0.3, 6.5]]},
	"fundo-extra-portao-cinzas": {"vel_nuvens": 4.0, "ondular_ceu": 1.4, "forca_vento": 1.5, "estrelas": 0.9, "limite_estrelas": 0.30, "alpha_nuvens": 0.7, "particulas": "nevoa", "luzes": [[0.500, 0.285, 0.052, 0.48, 1, 0.25, 0.3, 3.5], [0.415, 0.500, 0.042, 0.44, 1, 0.65, 0.2, 7], [0.585, 0.500, 0.042, 0.44, 1, 0.65, 0.2, 8], [0.088, 0.525, 0.038, 0.40, 1, 0.68, 0.3, 6], [0.315, 0.525, 0.038, 0.40, 1, 0.68, 0.3, 6.5], [0.655, 0.525, 0.038, 0.40, 1, 0.68, 0.3, 7], [0.915, 0.525, 0.038, 0.40, 1, 0.68, 0.3, 7.5]]},
	"fundo-extra-terraco-luz": {"vel_nuvens": 8.0, "ondular_ceu": 0.8, "forca_vento": 2.6, "vel_agua": 90.0, "raios_sol": 0.65, "relampago": 0.8, "cor_relampago": Color(1.0, 0.85, 0.45), "alpha_nuvens": 0.55, "particulas": "polen", "luzes": [[0.855, 0.130, 0.090, 0.14, 1, 0.95, 0.7, 1.2], [0.765, 0.585, 0.034, 0.38, 1, 0.62, 0.2, 8], [0.855, 0.585, 0.034, 0.38, 1, 0.62, 0.2, 9], [0.630, 0.180, 0.070, 0.22, 1, 0.85, 0.5, 2.5]]},
	"fundo-extra-terraco-cinzas": {"vel_nuvens": 4.0, "ondular_ceu": 1.4, "forca_vento": 1.8, "vel_agua": 80.0, "estrelas": 1.0, "limite_estrelas": 0.34, "relampago": 1.0, "cor_relampago": Color(0.35, 0.95, 0.9), "alpha_nuvens": 0.7, "particulas": "nevoa", "luzes": [[0.855, 0.130, 0.082, 0.12, 0.85, 0.9, 1, 1], [0.765, 0.585, 0.040, 0.46, 1, 0.62, 0.2, 9], [0.855, 0.585, 0.040, 0.46, 1, 0.62, 0.2, 10], [0.630, 0.180, 0.075, 0.30, 0.35, 0.95, 0.9, 3]]},
	"fundo-extra-lago-luz": {"vel_nuvens": 9.0, "ondular_ceu": 0.6, "forca_vento": 2.2, "vel_agua": 80.0, "raios_sol": 0.6, "alpha_nuvens": 0.6, "particulas": "polen", "luzes": [[0.170, 0.105, 0.090, 0.14, 1, 0.95, 0.7, 1.3], [0.500, 0.560, 0.036, 0.18, 1, 0.8, 0.35, 2.5]]},
	"fundo-extra-lago-cinzas": {"vel_nuvens": 5.0, "ondular_ceu": 1.2, "forca_vento": 1.5, "vel_agua": 65.0, "estrelas": 1.0, "limite_estrelas": 0.36, "alpha_nuvens": 0.75, "particulas": "vagalume_roxo", "luzes": [[0.330, 0.150, 0.080, 0.12, 0.85, 0.88, 1, 1], [0.500, 0.560, 0.038, 0.20, 1, 0.78, 0.35, 2.2]]},
	"fundo-extra-desfiladeiro-luz": {"vel_nuvens": 10.0, "ondular_ceu": 0.4, "forca_vento": 1.4, "calor": [0.40, 0.62], "alpha_nuvens": 0.55, "particulas": "areia", "luzes": [[0.860, 0.110, 0.098, 0.15, 1, 0.95, 0.7, 1.5]]},
	"fundo-extra-desfiladeiro-cinzas": {"vel_nuvens": 5.0, "ondular_ceu": 1.2, "forca_vento": 1.6, "estrelas": 1.0, "limite_estrelas": 0.30, "alpha_nuvens": 0.75, "particulas": "areia", "luzes": [[0.860, 0.110, 0.085, 0.12, 0.85, 0.88, 1, 1]]},
	"fundo-extra-vila-luz": {"vel_nuvens": 8.0, "ondular_ceu": 0.6, "forca_vento": 2.2, "vel_agua": 95.0, "raios_sol": 0.55, "alpha_nuvens": 0.55, "particulas": "polen", "luzes": [[0.628, 0.465, 0.040, 0.40, 1, 0.52, 0.16, 9], [0.245, 0.475, 0.026, 0.28, 1, 0.72, 0.35, 7], [0.335, 0.475, 0.026, 0.28, 1, 0.72, 0.35, 8], [0.875, 0.475, 0.028, 0.30, 1, 0.72, 0.35, 6], [0.500, 0.660, 0.065, 0.16, 0.45, 0.75, 1, 2.5], [0.660, 0.140, 0.090, 0.13, 1, 0.9, 0.68, 1]]},
	"fundo-extra-vila-cinzas": {"vel_nuvens": 4.0, "ondular_ceu": 1.2, "forca_vento": 1.6, "vel_agua": 85.0, "estrelas": 1.0, "limite_estrelas": 0.30, "alpha_nuvens": 0.75, "particulas": "vagalume_roxo", "luzes": [[0.628, 0.465, 0.046, 0.50, 1, 0.52, 0.16, 10], [0.245, 0.475, 0.032, 0.40, 1, 0.72, 0.35, 8], [0.335, 0.475, 0.032, 0.40, 1, 0.72, 0.35, 9], [0.875, 0.475, 0.034, 0.42, 1, 0.72, 0.35, 7], [0.500, 0.660, 0.065, 0.18, 0.45, 0.75, 1, 2.5], [0.255, 0.160, 0.080, 0.12, 0.85, 0.88, 1, 1], [0.675, 0.295, 0.030, 0.30, 1, 0.6, 0.2, 11]]},
	"fundo-extra-portais-luz": {"vel_nuvens": 9.0, "ondular_ceu": 0.7, "forca_vento": 2.6, "vel_agua": 85.0, "raios_sol": 0.45, "alpha_nuvens": 0.55, "particulas": "neon", "luzes": [[0.185, 0.575, 0.060, 0.40, 0.72, 0.4, 1, 3], [0.825, 0.555, 0.060, 0.40, 0.72, 0.4, 1, 3.6], [0.315, 0.420, 0.045, 0.26, 0.35, 0.9, 1, 5], [0.630, 0.400, 0.045, 0.26, 0.4, 0.85, 1, 5.6], [0.800, 0.595, 0.030, 0.34, 1, 0.62, 0.2, 8], [0.855, 0.595, 0.030, 0.34, 1, 0.62, 0.2, 9]]},
	"fundo-extra-portais-cinzas": {"vel_nuvens": 5.0, "ondular_ceu": 1.3, "forca_vento": 1.9, "vel_agua": 75.0, "estrelas": 1.0, "limite_estrelas": 0.36, "alpha_nuvens": 0.75, "particulas": "neon", "luzes": [[0.185, 0.575, 0.068, 0.50, 0.72, 0.4, 1, 3.4], [0.825, 0.555, 0.068, 0.50, 0.72, 0.4, 1, 4], [0.315, 0.420, 0.050, 0.32, 0.35, 0.9, 1, 5.6], [0.630, 0.400, 0.050, 0.32, 0.4, 0.85, 1, 6.2], [0.800, 0.595, 0.034, 0.42, 1, 0.62, 0.2, 9], [0.855, 0.595, 0.034, 0.42, 1, 0.62, 0.2, 10], [0.705, 0.135, 0.080, 0.12, 0.85, 0.88, 1, 1]]},
	"fundo-extra-palacio-luz": {"vel_nuvens": 0.0, "ondular_ceu": 0.35, "forca_vento": 1.6, "raios_sol": 0.9, "particulas": "polen", "luzes": [[0.265, 0.200, 0.055, 0.40, 1, 0.72, 0.35, 9], [0.715, 0.200, 0.055, 0.40, 1, 0.72, 0.35, 10], [0.035, 0.420, 0.028, 0.36, 1, 0.68, 0.25, 7], [0.965, 0.420, 0.028, 0.36, 1, 0.68, 0.25, 8], [0.185, 0.450, 0.045, 0.22, 0.75, 0.55, 1, 2.5], [0.795, 0.450, 0.045, 0.22, 0.75, 0.55, 1, 3], [0.855, 0.450, 0.045, 0.22, 1, 0.6, 0.5, 3.5], [0.300, 0.820, 0.060, 0.16, 0.7, 0.6, 1, 4], [0.700, 0.820, 0.060, 0.16, 1, 0.65, 0.55, 4.6], [0.500, 0.380, 0.040, 0.30, 1, 0.8, 0.45, 5]]},
	"fundo-extra-palacio-cinzas": {"vel_nuvens": 0.0, "ondular_ceu": 0.35, "forca_vento": 1.2, "raios_sol": 0.5, "particulas": "nevoa", "luzes": [[0.265, 0.200, 0.050, 0.44, 1, 0.68, 0.3, 9], [0.715, 0.200, 0.050, 0.44, 1, 0.68, 0.3, 10], [0.035, 0.420, 0.028, 0.40, 1, 0.65, 0.25, 7], [0.965, 0.420, 0.028, 0.40, 1, 0.65, 0.25, 8], [0.185, 0.450, 0.048, 0.26, 0.55, 0.7, 1, 2.5], [0.795, 0.450, 0.048, 0.26, 0.55, 0.7, 1, 3], [0.855, 0.450, 0.048, 0.26, 0.7, 0.65, 1, 3.5], [0.300, 0.820, 0.060, 0.18, 0.55, 0.7, 1, 4], [0.700, 0.820, 0.060, 0.18, 0.7, 0.65, 1, 4.6]]},
	"fundo-chefe": {"vel_nuvens": 15.0, "ondular_ceu": 0.0, "forca_vento": 2.4, "raios_sol": 0.50, "particulas": "polen", "luzes": [[0.500, 0.110, 0.028, 0.42, 1, 0.22, 0.22, 2.5], [0.445, 0.410, 0.024, 0.32, 1, 0.65, 0.2, 7], [0.557, 0.410, 0.024, 0.32, 1, 0.65, 0.2, 8], [0.205, 0.491, 0.028, 0.28, 1, 0.65, 0.2, 5], [0.395, 0.491, 0.028, 0.28, 1, 0.65, 0.2, 6], [0.595, 0.491, 0.028, 0.28, 1, 0.65, 0.2, 4.5], [0.795, 0.491, 0.028, 0.28, 1, 0.65, 0.2, 5.5], [0.868, 0.167, 0.060, 0.12, 1, 0.95, 0.7, 1.2]]},
}
var camada_chao_shader: CanvasLayer
var rect_chao_shader: TextureRect
var mat_chao_shader: ShaderMaterial
var fundo_fase_atual := ""
var chao_atual := ""
const SHADER_ROLAGEM := """
shader_type canvas_item;
uniform float repeticoes_x = 2.0;
uniform float repeticoes_y = 1.0;
uniform float offset_x = 0.0;
uniform float velocidade = 0.0;
uniform float alpha_max = 0.12;
uniform vec4 cor : source_color = vec4(1.0);
uniform float manter_cor = 0.0;
uniform float tint_forca = 0.0;
uniform float cinzas_forca = 0.0;
uniform float cinzas_escurecer = 0.0;
void fragment() {
	vec2 uv = vec2(fract(UV.x * repeticoes_x + offset_x + TIME * velocidade),
		fract(UV.y * repeticoes_y));
	vec4 t = texture(TEXTURE, uv);
	vec3 rgb = mix(cor.rgb, t.rgb * mix(vec3(1.0), cor.rgb, tint_forca), manter_cor);
	// grade gotico das Cinzas no chao/primeiro plano (manter_cor):
	// roxo puxa p/ azul frio, dessatura e escurece; ambar protegido
	if (cinzas_forca > 0.001 && manter_cor > 0.5) {
		float f = clamp(cinzas_forca, 0.0, 1.0);
		float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
		float ambar = smoothstep(0.08, 0.35, rgb.r - rgb.b)
			* smoothstep(0.25, 0.55, rgb.r) * (1.0 - smoothstep(0.75, 0.95, rgb.g));
		vec3 frio = mix(rgb, vec3(luma), 0.38);
		frio = vec3(frio.r * 0.68, frio.g * 0.86, frio.b * 1.14 + 0.02);
		frio *= 0.90 - cinzas_escurecer;
		frio = mix(vec3(0.045, 0.08, 0.15), frio, 0.93);
		rgb = mix(rgb, mix(frio, rgb * vec3(1.05, 0.98, 0.85), ambar * 0.8), f);
	}
	COLOR = vec4(rgb, t.a * alpha_max * mix(cor.a, 1.0, manter_cor));
}
"""
var hp := 120.0
var mp := 60.0
var combo := 0
var combo_t := 0.0
var combo_passo := 0
var combo_pop_t := 0.0 # pulso curto e contido ao somar (sem texto gigante)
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
var portal_entrada_pos := Vector2.ZERO # de onde o Lior entrou (animacao ate o vortice)
var chefe_hp_fantasma := 0.0 # dano recente da barra do chefe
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
	{"nome": "3-1  Pátio das Ruínas", "ato": "Ato 3 - Ruínas do Véu", "largura": 5600.0, "musica": "batalha", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 1.75, "chefe": ""},
	{"nome": "3-2  Escadaria do Véu", "ato": "Ato 3 - Ruínas do Véu", "largura": 6000.0, "musica": "cinzas", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 1.95, "chefe": ""},
	{"nome": "3-3  Soldado de Pedra Rachado", "ato": "Ato 3 - Ruínas do Véu", "largura": 3400.0, "musica": "dungeon-santuario", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 2.0, "chefe": "pedra_gigante"},
	{"nome": "4-1  Lago do Sudeste", "ato": "Ato 4 - Lago e Deserto", "largura": 5600.0, "musica": "floresta", "luz": "fundo-lago-luz", "cinzas": "fundo-lago-cinzas", "mult": 2.2, "chefe": ""},
	{"nome": "4-2  Deserto do Cânion", "ato": "Ato 4 - Lago e Deserto", "largura": 6000.0, "musica": "batalha", "luz": "fundo-deserto-luz", "cinzas": "fundo-deserto-cinzas", "mult": 2.4, "chefe": ""},
	{"nome": "4-3  Malakhor, o Arquiteto das Fendas", "ato": "Ato 4 - Lago e Deserto", "largura": 3600.0, "musica": "dungeon-santuario", "luz": "fundo-ruinas-luz", "cinzas": "fundo-ruinas-cinzas", "mult": 2.6, "chefe": "malakhor"},
	{"nome": "5-1  Salão de Entrada", "ato": "Ato 5 - Palácio de Aethel", "largura": 5600.0, "musica": "batalha", "luz": "fundo-palacio-salao-luz", "cinzas": "fundo-palacio-salao-cinzas", "mult": 2.85, "chefe": ""},
	{"nome": "5-2  Galeria dos Vitrais", "ato": "Ato 5 - Palácio de Aethel", "largura": 6000.0, "musica": "cinzas", "luz": "fundo-palacio-salao-luz", "cinzas": "fundo-palacio-salao-cinzas", "mult": 3.05, "chefe": ""},
	{"nome": "5-3  Sala do Trono", "ato": "Ato 5 - Palácio de Aethel", "largura": 3600.0, "musica": "dungeon-santuario", "luz": "fundo-palacio-trono-luz", "cinzas": "fundo-palacio-trono-cinzas", "mult": 3.25, "chefe": "rurik"},
	{"nome": "6-1  Rua das Ruínas", "ato": "Ato 6 - Cidade das Fendas", "largura": 5800.0, "musica": "batalha", "luz": "fundo-futuro-luz", "cinzas": "fundo-futuro-cinzas", "mult": 3.45, "chefe": ""},
	{"nome": "6-2  Torres do Amanhã", "ato": "Ato 6 - Cidade das Fendas", "largura": 6200.0, "musica": "cinzas", "luz": "fundo-futuro-luz", "cinzas": "fundo-futuro-cinzas", "mult": 3.65, "chefe": ""},
	{"nome": "6-3  O Relógio da Cidade", "ato": "Ato 6 - Cidade das Fendas", "largura": 3800.0, "musica": "dungeon-santuario", "luz": "fundo-futuro-luz", "cinzas": "fundo-futuro-cinzas", "mult": 3.85, "chefe": "guardiao"},
	{"nome": "EXTRA  Floresta das Lanternas", "ato": "Ato 1 - Floresta dos Sinos", "ato_num": 0, "extra": true, "largura": 5800.0, "musica": "floresta", "luz": "fundo-extra-lanternas-luz", "cinzas": "fundo-extra-lanternas-cinzas", "mult": 1.30, "chefe": "", "intro": "As lanternas da clareira acendem sozinhas. Algo fareja a luz."},
	{"nome": "EXTRA  Torre da Cachoeira", "ato": "Ato 2 - Montanha do Norte", "ato_num": 1, "extra": true, "largura": 6000.0, "musica": "batalha", "luz": "fundo-extra-torre-luz", "cinzas": "fundo-extra-torre-cinzas", "mult": 1.65, "chefe": "", "intro": "A janela da torre acendeu de novo. Quem vigia a cachoeira agora?"},
	{"nome": "EXTRA  Portão Selado", "ato": "Ato 3 - Ruínas do Véu", "ato_num": 2, "extra": true, "largura": 6000.0, "musica": "cinzas", "luz": "fundo-extra-portao-luz", "cinzas": "fundo-extra-portao-cinzas", "mult": 2.15, "chefe": "", "intro": "A gema vermelha pulsa no portão. Ele não abre - mas chama."},
	{"nome": "EXTRA  Terraço das Ruínas", "ato": "Ato 3 - Ruínas do Véu", "ato_num": 2, "extra": true, "largura": 6200.0, "musica": "batalha", "luz": "fundo-extra-terraco-luz", "cinzas": "fundo-extra-terraco-cinzas", "mult": 2.22, "chefe": "", "intro": "Uma fenda de relâmpago rasga o céu sobre o terraço de pedra."},
	{"nome": "EXTRA  Lago do Santuário", "ato": "Ato 4 - Lago e Deserto", "ato_num": 3, "extra": true, "largura": 6000.0, "musica": "floresta", "luz": "fundo-extra-lago-luz", "cinzas": "fundo-extra-lago-cinzas", "mult": 2.58, "chefe": "", "intro": "O santuário da ilha reflete nos dois planos. A margem guarda o caminho."},
	{"nome": "EXTRA  Desfiladeiro do Sol", "ato": "Ato 4 - Lago e Deserto", "ato_num": 3, "extra": true, "largura": 6200.0, "musica": "batalha", "luz": "fundo-extra-desfiladeiro-luz", "cinzas": "fundo-extra-desfiladeiro-cinzas", "mult": 2.66, "chefe": "", "intro": "O sol castiga o cânion de dia; à noite, a areia sussurra."},
	{"nome": "EXTRA  Escadaria Real", "ato": "Ato 5 - Palácio de Aethel", "ato_num": 4, "extra": true, "largura": 6200.0, "musica": "batalha", "luz": "fundo-extra-palacio-luz", "cinzas": "fundo-extra-palacio-cinzas", "mult": 3.45, "chefe": "", "intro": "Os lustres do salão acendem sozinhos. A guarda não reconhece o Lior."},
	{"nome": "ESPECIAL  Defesa da Vila", "ato": "Ato 6 - Cidade das Fendas", "ato_num": 5, "extra": true, "especial": true, "largura": 6400.0, "musica": "batalha", "luz": "fundo-extra-vila-luz", "cinzas": "fundo-extra-vila-cinzas", "mult": 3.95, "chefe": "", "intro": "A fenda abriu sobre a praça. A Vila de Aethel precisa do Lior!"},
	{"nome": "EXTRA  Terraço dos Portais", "ato": "Ato 6 - Cidade das Fendas", "ato_num": 5, "extra": true, "largura": 6400.0, "musica": "cinzas", "luz": "fundo-extra-portais-luz", "cinzas": "fundo-extra-portais-cinzas", "mult": 4.05, "chefe": "", "intro": "Dois portais desenhados na pedra - só um obedece à bússola: o seu."},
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
	"guarda_lanca": {"nome": "Guarda de Lança", "hp": 64.0, "vel": 132.0, "dano": 16.0, "altura": 384.0, "alcance": 235.0, "prep": 0.62, "rec": 0.7, "xp": 16, "moedas": 14, "tex": "inimigos/toon-guarda-lanca", "frames": 3, "tipo": "lanca", "knock": 0.55},
	"guarda_elite": {"nome": "Guarda de Elite", "hp": 128.0, "vel": 96.0, "dano": 21.0, "altura": 452.0, "alcance": 300.0, "prep": 0.55, "rec": 0.85, "xp": 38, "moedas": 30, "tex": "inimigos/toon-guarda-elite", "frames": 3, "tipo": "elite_palacio", "knock": 0.2},
	"mago_palacio": {"nome": "Mago do Palácio", "hp": 40.0, "vel": 125.0, "dano": 18.0, "altura": 344.0, "alcance": 700.0, "prep": 0.7, "rec": 1.0, "xp": 18, "moedas": 20, "tex": "inimigos/toon-mago-palacio", "frames": 3, "tipo": "mago", "knock": 0.7},
	"automato": {"nome": "Autômato de Engrenagem", "hp": 92.0, "vel": 104.0, "dano": 22.0, "altura": 400.0, "alcance": 245.0, "prep": 0.58, "rec": 0.8, "xp": 34, "moedas": 30, "tex": "inimigos/toon-automato", "frames": 3, "tipo": "automato", "knock": 0.35},
	"drone": {"nome": "Drone de Fenda", "hp": 48.0, "vel": 188.0, "dano": 17.0, "altura": 215.0, "alcance": 680.0, "prep": 0.7, "rec": 0.9, "xp": 30, "moedas": 26, "tex": "inimigos/toon-drone", "frames": 3, "tipo": "drone", "knock": 0.6},
	"temponauta": {"nome": "Temponauta", "hp": 44.0, "vel": 138.0, "dano": 13.0, "altura": 332.0, "alcance": 720.0, "prep": 0.75, "rec": 1.0, "xp": 32, "moedas": 30, "tex": "inimigos/toon-temponauta", "frames": 3, "tipo": "temponauta", "knock": 0.75},
	"geleia_neon": {"nome": "Slime Neon", "hp": 36.0, "vel": 102.0, "dano": 10.0, "altura": 172.0, "alcance": 125.0, "prep": 0.3, "rec": 0.45, "xp": 16, "moedas": 10, "tex": "inimigos/toon-geleia-neon", "frames": 4, "tipo": "salto", "knock": 1.0},
}


# 0.9.4: 18 principais (0-17) + 9 extras opcionais (18-26). Extra
# abre ao vencer o chefe do ato (estrela do chefe > 0), nunca trava
# a campanha; Defesa da Vila (25) e especial do Ato 6.
func ato_da_fase(id: int) -> int:
	if id < 0 or id >= FASES.size(): return 0
	return int(FASES[id].get("ato_num", id / 3))

func fase_extra(id: int) -> bool:
	return id >= 18 and id < FASES.size()

func fase_especial(id: int) -> bool:
	return id >= 0 and id < FASES.size() and bool(FASES[id].get("especial", false))

func fase_desbloqueada(id: int) -> bool:
	if id < 0 or id >= FASES.size(): return false
	if fase_extra(id):
		return estrelas[ato_da_fase(id) * 3 + 2] > 0
	return id < fases_liberadas

func total_estrelas() -> int:
	var t := 0
	for e in estrelas: t += e
	return t

func proxima_extra_apos(id: int) -> int:
	for i in range(id + 1, FASES.size()):
		if fase_extra(i) and fase_desbloqueada(i):
			return i
	return -1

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
	fonte_ui = load("res://assets/fonte/VilaDeAethel-Pixel-Bold.ttf")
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
		if a.begins_with("--shot-frame="): shot_frame_alvo = maxi(1, int(a.trim_prefix("--shot-frame=")))
	if OS.has_feature("android") or OS.has_feature("ios"):
		usar_touch = true
		# tela cheia imersiva: sem barra de status/navegacao sobre o HUD
		# (screen/immersive_mode=true no preset Android + fullscreen aqui)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	elif tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	criar_camadas_shader()
	# 0.9.2 (ordem do Fabricio): sem toque para iniciar - abre direto
	# no menu da Vila, musica da vila tocando desde o boot
	entrar_vila()
	if teste_modo != "":
		await get_tree().create_timer(0.3).timeout
		rodar_teste()
	if shot_nome != "":
		preparar_shot()

# ---------- ajustes e progresso ----------
func carregar_ajustes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://ajustes.cfg") == OK:
		vol_musica = clampf(float(cfg.get_value("ajustes", "vol_musica", 0.8)), 0.0, 1.0)
		vol_sfx = clampf(float(cfg.get_value("ajustes", "vol_sfx", 0.9)), 0.0, 1.0)
		tela_cheia = bool(cfg.get_value("ajustes", "tela_cheia", true))
		sombra_suave = bool(cfg.get_value("ajustes", "sombra_suave", true))
		for acao in teclas:
			var tecla_salva = cfg.get_value("teclas", acao, teclas[acao])
			if tecla_salva is int and tecla_salva > 0:
				teclas[acao] = tecla_salva

func salvar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ajustes", "vol_musica", vol_musica)
	cfg.set_value("ajustes", "vol_sfx", vol_sfx)
	cfg.set_value("ajustes", "tela_cheia", tela_cheia)
	cfg.set_value("ajustes", "sombra_suave", sombra_suave)
	for acao in teclas:
		cfg.set_value("teclas", acao, teclas[acao])
	cfg.save("user://ajustes.cfg")

func salvar_progresso() -> void:
	while estrelas.size() < 27: estrelas.append(0)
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
	if cfg.save("user://save-lateral.cfg") == OK:
		tem_save = true

func carregar_progresso() -> void:
	var cfg := ConfigFile.new()
	var erro_load := cfg.load("user://save-lateral.cfg")
	if erro_load != OK and FileAccess.file_exists("user://save-lateral.cfg"):
		# save corrompido/truncado: guarda copia .bak em vez de deixar o
		# boot sobrescrever o original com valores padrao (0.9.5)
		DirAccess.rename_absolute("user://save-lateral.cfg", "user://save-lateral.cfg.bak")
	if erro_load == OK:
		tem_save = true
		# coage e clampa tudo: save editado/corrompido nao quebra HUD/contas
		nivel = clampi(int(cfg.get_value("lateral", "nivel", 1)), 1, 999)
		xp = clampi(int(cfg.get_value("lateral", "xp", 0)), 0, 100000000)
		moedas = clampi(int(cfg.get_value("lateral", "moedas", 60)), 0, 100000000)
		ataque_bonus = clampi(int(cfg.get_value("lateral", "ataque_bonus", 0)), 0, 100000)
		hp_max_bonus = clampi(int(cfg.get_value("lateral", "hp_max_bonus", 0)), 0, 1000000)
		pocoes_vida = clampi(int(cfg.get_value("lateral", "pocoes_vida", 3)), 0, 99999)
		pocoes_mana = clampi(int(cfg.get_value("lateral", "pocoes_mana", 2)), 0, 99999)
		fases_liberadas = clampi(int(cfg.get_value("lateral", "fases_liberadas", 1)), 1, 18)
		var estrelas_cruas = cfg.get_value("lateral", "estrelas", [0, 0, 0])
		estrelas = []
		if estrelas_cruas is Array:
			for e in estrelas_cruas:
				estrelas.append(clampi(int(e), 0, 3))
		# save antigo (0.7.1: 3; 0.8: 12; 0.8.8: 15; 0.9.3: 18) -> 27
		# espacos (18 principais + 9 extras 0.9.4); ato completo abre o
		# seguinte e a extra do ato, sem perder nada.
		while estrelas.size() < 27: estrelas.append(0)
		estrelas = estrelas.slice(0, 27)
		fases_liberadas = clampi(fases_liberadas, 1, 18)
		if estrelas[2] > 0: fases_liberadas = maxi(fases_liberadas, 4)
		if estrelas[5] > 0: fases_liberadas = maxi(fases_liberadas, 7)
		if estrelas[8] > 0: fases_liberadas = maxi(fases_liberadas, 10)
		if estrelas[11] > 0: fases_liberadas = maxi(fases_liberadas, 13)
		if estrelas[14] > 0: fases_liberadas = maxi(fases_liberadas, 16)
	hp = hp_max()
	mp = mp_max()

func novo_jogo() -> void:
	nivel = 1; xp = 0; moedas = 60; ataque_bonus = 0; hp_max_bonus = 0
	pocoes_vida = 3; pocoes_mana = 2; fases_liberadas = 1; estrelas = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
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
	musica_player.volume_db = linear_to_db(maxf(vol_musica, 0.001)) - 5.0 - (2.0 if nome == "batalha" else 0.0) # batalha.ogg pica em 0 dB
	musica_player.play()

func sfx(nome: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = sfx_players[sfx_i]
	sfx_i = (sfx_i + 1) % sfx_players.size()
	p.stream = load("res://assets/audio/" + nome + ".wav")
	p.volume_db = linear_to_db(maxf(vol_sfx, 0.001)) - 4.0 + (7.0 if nome == "passo" else 0.0) # passo.wav e bem mais baixo que os outros SFX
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

# ---------- UI de madeira da vila (0.9.1, material do Fabricio) ----------
# 0.9.2: as minusculas da fonte Vila sao desenhadas altas como
# maiusculas (p/q/g/j/y/l), gerando "Ande Para"/"joYstick" nos prints
# do Fabricio. Decisao dele: TODO texto nesta fonte sai em MAIUSCULAS.
# A regra mora aqui: desenhar_texto_ui/_quebrado sao as unicas funcoes
# que usam fonte_ui, entao nenhuma tela escapa.
func maiusculas_ui(texto: String) -> String:
	return texto.to_upper()

func largura_texto_ui(texto: String, tam: int) -> float:
	var f := fonte_ui if fonte_ui != null else fonte
	var palavras := maiusculas_ui(texto).split(" ", false)
	if palavras.is_empty():
		return 0.0
	var larg := tam * 0.42 * float(palavras.size() - 1)
	for p in palavras:
		larg += f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	return larg

func desenhar_texto_ui(texto: String, centro: Vector2, tamanho: int, cor: Color, centrado := true, larg_max := 0.0) -> void:
	# a fonte Vila de Aethel nao tem glifo de espaco (sairia circulo de
	# nao-definido): desenha palavra por palavra com espaco manual
	var f := fonte_ui if fonte_ui != null else fonte
	var palavras := maiusculas_ui(texto).split(" ", false)
	if palavras.is_empty():
		return
	var tam := tamanho
	var larg_total := largura_texto_ui(texto, tam)
	while larg_max > 0.0 and larg_total > larg_max and tam > 18:
		tam -= 2
		larg_total = largura_texto_ui(texto, tam)
	var x := centro.x - larg_total / 2.0 if centrado else centro.x
	var base := centro.y + (f.get_ascent(tam) - f.get_descent(tam)) / 2.0
	for p in palavras:
		draw_string(f, Vector2(x + 2, base + 2), p, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.16, 0.08, 0.03, 0.75 * cor.a))
		draw_string(f, Vector2(x, base), p, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
		x += f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + tam * 0.42

func desenhar_texto_ui_quebrado(texto: String, rect: Rect2, tamanho: int, cor: Color) -> void:
	var palavras := maiusculas_ui(texto).split(" ")
	var linhas: Array = []
	var linha := ""
	for palavra in palavras:
		var teste := linha + (" " if linha != "" else "") + palavra
		if largura_texto_ui(teste, tamanho) > rect.size.x and linha != "":
			linhas.append(linha); linha = palavra
		else:
			linha = teste
	if linha != "": linhas.append(linha)
	var y := rect.position.y + tamanho * 0.62
	for l in linhas:
		desenhar_texto_ui(l, Vector2(rect.position.x + rect.size.x / 2.0, y), tamanho, cor, true, rect.size.x)
		y += tamanho * 1.42

# sombra/brilho com cantos arredondados: retangulo cheio atras de botao
# arredondado vazava como placa escura nos cantos (print do VOLTAR)
func desenhar_rect_arredondado(rect: Rect2, cor: Color, raio: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(int(raio))
	draw_style_box(sb, rect)

# 0.9.2 (print do Fabricio na tela de resultado): nada de sombra nem
# placa translucida atras de botao - nem retangular, nem arredondada.
# Selecionado se marca com contorno dourado colado no formato do botao
# (sem preenchimento) + escala leve do proprio botao.
func desenhar_contorno_arredondado(rect: Rect2, cor: Color, raio: float, largura := 4) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(largura)
	sb.border_color = cor
	sb.set_corner_radius_all(int(raio))
	draw_style_box(sb, rect)

func desenhar_ninepatch(caminho: String, rect: Rect2, mx: float, my: float, cor := Color.WHITE) -> void:
	var t := tex(caminho)
	if t == null:
		draw_rect(rect, Color(0.32, 0.19, 0.1, 0.96))
		return
	var sw := float(t.get_width()); var sh := float(t.get_height())
	var dx := minf(mx, rect.size.x * 0.32); var dy := minf(my, rect.size.y * 0.42)
	var xs := [0.0, mx, sw - mx, sw]
	var ys := [0.0, my, sh - my, sh]
	var xd := [rect.position.x, rect.position.x + dx, rect.position.x + rect.size.x - dx, rect.position.x + rect.size.x]
	var yd := [rect.position.y, rect.position.y + dy, rect.position.y + rect.size.y - dy, rect.position.y + rect.size.y]
	for ix in 3:
		for iy in 3:
			draw_texture_rect_region(t, Rect2(xd[ix], yd[iy], xd[ix + 1] - xd[ix], yd[iy + 1] - yd[iy]),
				Rect2(xs[ix], ys[iy], xs[ix + 1] - xs[ix], ys[iy + 1] - ys[iy]), cor)

# Layout do botao generico: icone em slot proprio a esquerda e texto
# comecando DEPOIS dele, conjunto icone+texto centrado no botao. Antes
# o texto era centrado no botao inteiro e o icone caia sobre a primeira
# letra dos itens longos ("Afiar"/"Reforcar" no Ferreiro).
func layout_botao_vila(texto: String, r: Rect2, icone: String) -> Dictionary:
	var tam := clampi(int(r.size.y * 0.58), 30, 48)
	var ti := tex(icone) if icone != "" else null
	if ti == null:
		while largura_texto_ui(texto, tam) > r.size.x - 56.0 and tam > 20:
			tam -= 2
		return {"tam": tam, "icone_rect": Rect2(), "texto_centro_x": r.get_center().x,
			"texto_larg": largura_texto_ui(texto, tam)}
	var alt_i := r.size.y * 0.62
	var larg_i := alt_i * float(ti.get_width()) / float(ti.get_height())
	var gap := 18.0
	var disponivel := r.size.x - 56.0 - larg_i - gap
	while largura_texto_ui(texto, tam) > disponivel and tam > 20:
		tam -= 2
	var texto_larg := largura_texto_ui(texto, tam)
	var x0 := r.get_center().x - (larg_i + gap + texto_larg) / 2.0
	return {"tam": tam,
		"icone_rect": Rect2(x0, r.position.y + (r.size.y - alt_i) / 2.0, larg_i, alt_i),
		"texto_centro_x": x0 + larg_i + gap + texto_larg / 2.0,
		"texto_larg": texto_larg}

func desenhar_botao_vila(texto: String, rect: Rect2, selecionado: bool, habilitado := true, icone := "") -> void:
	var r := rect
	var press := ui_press_t > 0.0 and selecionado
	if selecionado and not press:
		r = Rect2(rect.position - Vector2(7, 4), rect.size + Vector2(14, 8))
	if press:
		r.position.y += 4.0
	var textura := "res://assets/ui/vila-nova/btn-generico-press.png" if press else ("res://assets/ui/vila-nova/btn-generico-sel.png" if selecionado else "res://assets/ui/vila-nova/btn-generico.png")
	var mod := Color.WHITE if habilitado else Color(0.52, 0.5, 0.54, 0.88)
	desenhar_ninepatch(textura, r, 64.0, 36.0, mod)
	if selecionado and not press:
		desenhar_contorno_arredondado(r.grow(2.0), Color(1, 0.82, 0.38, 0.95), 28.0, 4)
	var lay := layout_botao_vila(texto, r, icone)
	if icone != "":
		var ti := tex(icone)
		if ti != null:
			draw_texture_rect(ti, lay.icone_rect, false, mod)
	var cor := Color(1, 0.96, 0.84) if habilitado else Color(0.66, 0.62, 0.62)
	desenhar_texto_ui(texto, Vector2(lay.texto_centro_x, r.get_center().y), lay.tam, cor, true, lay.texto_larg + 4.0)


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
	# Teste pedido pelo Fabricio: A) atual (mancha dura), B) sem sombra,
	# C) suave nova (padrao): elipse menor, borda borrada em camadas,
	# alpha bem menor, centrada sob os pes. Quem chama ja encolhe e
	# clareia quando o personagem salta/voa. Portal tem sombra propria.
	var modo := sombra_modo_teste
	if modo == "":
		modo = "suave" if sombra_suave else "sem"
	if modo == "sem" or alpha <= 0.01:
		return
	if modo == "atual":
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(centro + Vector2(cos(a) * larg * 0.5, sin(a) * larg * 0.13))
		draw_colored_polygon(pts, Color(0, 0, 0, alpha))
		return
	# suave: 4 elipses concentricas, so o miolo sob os pes escurece um
	# pouco; a borda dissolve no chao pintado sem parecer flutuar
	var camadas := [[0.86, 0.10], [0.68, 0.14], [0.48, 0.18], [0.30, 0.22]]
	for camada in camadas:
		var rx: float = larg * 0.5 * float(camada[0])
		var ry: float = larg * 0.105 * float(camada[0])
		var pts2 := PackedVector2Array()
		for i in 24:
			var a2 := TAU * i / 24.0
			pts2.append(centro + Vector2(cos(a2) * rx, sin(a2) * ry))
		draw_colored_polygon(pts2, Color(0.02, 0.01, 0.05, alpha * float(camada[1]) / 0.42))

func desenhar_fundo_titulo(tela: Vector2) -> void:
	var t := tex("res://assets/ui/titulo.jpg")
	var escala := maxf(tela.x / t.get_width(), tela.y / t.get_height())
	var tam := Vector2(t.get_width(), t.get_height()) * escala
	draw_texture_rect(t, Rect2((tela - tam) / 2.0, tam), false)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.05, 0.04, 0.12, 0.22))

# Botao de madeira da UI nova (generico em branco + fonte dele).
func desenhar_botao_menu(texto: String, rect: Rect2, selecionado: bool, habilitado := true) -> void:
	desenhar_botao_vila(texto, rect, selecionado, habilitado)

func desenhar_painel(rect: Rect2, alpha := 0.96) -> void:
	desenhar_ninepatch("res://assets/ui/vila-nova/painel-escuro.png", rect, 46.0, 42.0, Color(1, 1, 1, alpha))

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

func mostrar_aviso_prioritario(texto: String) -> void:
	# evento importante (fase 2 do chefe) entra na hora e limpa a fila:
	# nenhum texto velho aparece depois desencontrado do plano atual
	aviso_fila.clear()
	aviso = texto.to_upper()
	aviso_t = 2.6

func nome_plano_atual() -> String:
	return "Vale das Cinzas" if plano_cinzas else "Reino da Luz"

func definir_plano(cinzas: bool, anunciar := true) -> void:
	# UNICO lugar que troca de plano (bussola manual e chefe forcando):
	# estado, fundo animado, chao, particulas, selo e objetivo nascem
	# juntos do mesmo valor — nenhum frame com selo de um plano e
	# fundo do outro, e nenhum selo velho sobrevivendo a troca forcada
	plano_cinzas = cinzas
	if anunciar:
		mostrar_aviso_plano(nome_plano_atual())
	else:
		plano_aviso = ""
		plano_aviso_t = 0.0
	if camada_fundo_fase != null:
		atualizar_camadas_shader()

func registrar_combo(qtd := 1) -> void:
	# contador UNICO: soma no mesmo lugar, renova a janela e pulsa
	# curto (max +12%) ancorado no centro da placa, sem crescer por
	# cima do numero anterior nem vazar da placa em combo alto
	combo += qtd
	combo_t = 3.2
	combo_pop_t = 0.16

func zerar_combo() -> void:
	combo = 0
	combo_t = 0.0
	combo_passo = 0
	combo_pop_t = 0.0

func adicionar_numero(n: Dictionary) -> void:
	# numeros de dano em multidao: cada um ganha faixa propria (dy/dx
	# fixos na criacao, sem pular de lugar a cada frame) e o total
	# simultaneo e limitado, descartando o mais velho nao-critico
	var ocupadas := {}
	for o in numeros:
		if o.t < 0.5 and absf(o.x - n.x) < 210.0 and absf(o.lane - n.lane) < 95.0:
			ocupadas[int(o.get("faixa", 0))] = true
	var faixa := 0
	while ocupadas.has(faixa) and faixa < 7:
		faixa += 1
	n["faixa"] = faixa
	n["dy"] = -float(faixa) * 52.0
	if not n.has("dx"):
		n["dx"] = [0.0, -72.0, 72.0, -132.0, 132.0, -40.0, 40.0, -170.0][faixa]
	numeros.append(n)
	while numeros.size() > 12: # 0.9.6: multidao legivel (video Defesa)
		var removido := false
		for i in numeros.size():
			if not str(numeros[i].texto).begins_with("CRÍTICO"):
				numeros.remove_at(i)
				removido = true
				break
		if not removido:
			numeros.remove_at(0)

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
	v = v.limit_length(1.0)
	if inversao_t > 0.0 and estado == "jogo":
		v = -v # pulso de tempo: so o movimento inverte
	return v

func dir_ataque() -> int:
	# direcao do golpe tambem inverte no pulso (botao em si nao muda)
	return -facing if inversao_t > 0.0 else facing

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
	elif event is InputEventMouseMotion and not usar_touch:
		var tela_m := get_viewport_rect().size
		var p_m: Vector2 = event.position
		match estado:
			"vila":
				if confirmar_novo:
					for i in 2:
						if rect_confirmar_item(i, tela_m).has_point(p_m): confirmar_i = i
				elif loja_aberta != "":
					for i in 5:
						if rect_loja_item(i, tela_m).has_point(p_m): loja_i = i
				else:
					for i in 7:
						if rect_vila_item(i, tela_m).has_point(p_m): vila_i = i
			"ajustes":
				for i in 10:
					if rect_ajuste_item(i, tela_m).has_point(p_m): ajustes_i = i
			"fases":
				for i in 27:
					if rect_fase_card(i, tela_m).has_point(p_m): fases_i = i
			"pausa":
				for i in 4:
					if rect_menu_item(i, tela_m, 4).has_point(p_m): pausa_i = i
			"resultado":
				for i in resultado_itens().size():
					if rect_resultado_item(i, tela_m).has_point(p_m): resultado_i = i
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if not usar_touch:
				toque_pressionado(event.position, 99)
		elif joy_id == 99:
			joy_ativo = false; joy_id = -1; joy_vec = Vector2.ZERO # soltar o mouse solta o joystick (0.9.5)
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
			estado = "pausa" if pausa_retorno_sub else "vila"
		"ajustes":
			for i in 10:
				if rect_ajuste_item(i, tela).grow(8).has_point(p):
					ajustes_i = i; escolher_ajuste(0); return
		"fases":
			if rect_fases_voltar(tela).grow(10).has_point(p):
				entrar_vila(); sfx("clique"); return
			for i in 27:
				if rect_fase_card(i, tela).grow(6).has_point(p):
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
			if rect_vila_engrenagem(tela).grow(8).has_point(p):
				pausa_retorno_sub = false; ajustes_i = 0; estado = "ajustes"; sfx("clique"); return
			for i in 7:
				if rect_vila_item(i, tela).grow(10).has_point(p):
					vila_i = i; ui_press_i = i; ui_press_t = 0.16; escolher_vila(); return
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
		if k != KEY_ESCAPE:
			var duplicada := false
			for acao in teclas:
				if acao != capturando_tecla and teclas[acao] == k:
					duplicada = true
			if not duplicada:
				teclas[capturando_tecla] = k
				salvar_ajustes()
		capturando_tecla = "" # Esc cancela; tecla ja usada nao rouba a outra acao
		return
	match estado:
		"titulo":
			entrar_vila()
		"intro":
			avancar_intro()
		"comojogar":
			estado = "pausa" if pausa_retorno_sub else "vila"
		"ajustes":
			if k in [KEY_UP, KEY_W]: ajustes_i = (ajustes_i + 9) % 10
			elif k in [KEY_DOWN, KEY_S]: ajustes_i = (ajustes_i + 1) % 10
			elif k in [KEY_LEFT, KEY_A]: escolher_ajuste(-1)
			elif k in [KEY_RIGHT, KEY_D]: escolher_ajuste(1)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: escolher_ajuste(0)
			elif k == KEY_ESCAPE: voltar_ajustes()
		"fases":
			if k in [KEY_LEFT, KEY_A]: mover_foco_fases(-1, 0)
			elif k in [KEY_RIGHT, KEY_D]: mover_foco_fases(1, 0)
			elif k in [KEY_UP, KEY_W]: mover_foco_fases(0, -1)
			elif k in [KEY_DOWN, KEY_S]: mover_foco_fases(0, 1)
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
			if k in [KEY_LEFT, KEY_A]: vila_i = vila_i - 1 if vila_i not in [0, 4] else (3 if vila_i == 0 else 6)
			elif k in [KEY_RIGHT, KEY_D]: vila_i = vila_i + 1 if vila_i not in [3, 6] else (0 if vila_i == 3 else 4)
			elif k in [KEY_UP, KEY_W]: vila_i = vila_i - 4 if vila_i >= 4 else vila_i
			elif k in [KEY_DOWN, KEY_S]: vila_i = mini(6, vila_i + 4) if vila_i < 4 else vila_i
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
	if capturando_tecla != "":
		return # esperando tecla do teclado: gamepad nao grava Enter/seta
	if estado == "jogo":
		match b:
			JOY_BUTTON_A: atacar()
			JOY_BUTTON_X: usar_giro()
			JOY_BUTTON_Y: trocar_plano()
			JOY_BUTTON_B: rolar()
			JOY_BUTTON_LEFT_SHOULDER: usar_pocao_vida()
			JOY_BUTTON_RIGHT_SHOULDER: usar_corte()
			JOY_BUTTON_START: abrir_pausa()
	elif b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		var mapa := {JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN}
		tecla_pressionada(_tecla_fake(mapa[b]))
	elif b in [JOY_BUTTON_A, JOY_BUTTON_START]:
		tecla_pressionada(_tecla_fake(KEY_ENTER))
	elif b == JOY_BUTTON_B and estado != "titulo":
		tecla_pressionada(_tecla_fake(KEY_ESCAPE))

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
	return Rect2(tela.x / 2.0 - 430, tela.y * 0.19 + i * 72.0, 860, 62)

func escolher_ajuste(d: int) -> void:
	sfx("clique")
	match ajustes_i:
		0:
			vol_musica = 0.0 if (d == 0 and vol_musica >= 0.999) else clampf(vol_musica + (0.1 if d == 0 else d * 0.1), 0.0, 1.0)
			musica_player.volume_db = linear_to_db(maxf(vol_musica, 0.001)) - 5.0 - (2.0 if musica_atual == "batalha" else 0.0)
		1:
			vol_sfx = 0.0 if (d == 0 and vol_sfx >= 0.999) else clampf(vol_sfx + (0.1 if d == 0 else d * 0.1), 0.0, 1.0)
		2:
			tela_cheia = not tela_cheia
			if not OS.has_feature("android"):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
		3: sombra_suave = not sombra_suave # teste do Fabricio: suave x desligada
		4: capturando_tecla = "atacar"
		5: capturando_tecla = "habilidade"
		6: capturando_tecla = "fenda"
		7: capturando_tecla = "rolar"
		8: capturando_tecla = "pausa"
		9: voltar_ajustes()
	salvar_ajustes()

func voltar_ajustes() -> void:
	estado = "pausa" if pausa_retorno_sub else "vila"

func abrir_pausa() -> void:
	if estado == "jogo":
		estado_antes_pausa = estado
		pausa_retorno_sub = false
		pausa_i = 0
		estado = "pausa"
		sfx("clique")

func fechar_pausa() -> void:
	pausa_retorno_sub = false
	estado = estado_antes_pausa if estado_antes_pausa == "jogo" else "vila"

func escolher_pausa() -> void:
	sfx("clique")
	match pausa_i:
		0: fechar_pausa()
		1: estado = "comojogar"
		2: ajustes_i = 0; estado = "ajustes"
		3:
			salvar_progresso()
			aviso_t = 0.0; aviso_fila.clear()
			entrar_vila()
	if pausa_i in [1, 2]:
		pausa_retorno_sub = true # volta p/ pausa sem apagar o retorno ao jogo

# ---------- vila: imagem de fundo + placas (sem NPCs, ordem do Fabrício) ----------
func entrar_vila() -> void:
	estado = "vila"
	fase_id = -1
	portal_transicao_t = -1.0
	portal_abertura_t = -1.0
	definir_plano(false, false)
	inimigos.clear(); projeteis.clear(); chefe = {}
	dialogo = {}; loja_aberta = ""; npcs = []; animais = []
	hp = hp_max(); mp = mp_max()
	objetivo = ""
	aviso_t = 0.0
	vila_i = 0
	tocar_musica("vila")
	if tem_save:
		salvar_progresso() # perfil novo nao ganha save (nem confirmacao) so de abrir

func vila_itens() -> Array:
	# a vila E o menu inicial (ordem do Fabricio): 7 placas sem icone
	return ["Fases", "Novo Jogo", "Loja", "Ferreiro", "Ajustes", "Como Jogar", "Sair"]

func rect_vila_item(i: int, tela: Vector2) -> Rect2:
	# mockup dele: 4 botoes grandes embaixo + 3 menores, fonte visivel
	var larg := minf(500.0, (tela.x - 180.0 - 54.0) / 4.0)
	var alt := 100.0
	if i < 4:
		var total := 4.0 * larg + 3.0 * 18.0
		return Rect2(tela.x / 2.0 - total / 2.0 + i * (larg + 18.0), tela.y - 232.0, larg, alt)
	var total2 := 3.0 * larg + 2.0 * 18.0
	return Rect2(tela.x / 2.0 - total2 / 2.0 + (i - 4) * (larg + 18.0), tela.y - 122.0, larg, alt - 4.0)

func rect_vila_engrenagem(tela: Vector2) -> Rect2:
	return Rect2(tela.x - 118, 16, 94, 92)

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
			fases_i = prox_v if prox_v >= 0 else mini(fases_liberadas - 1, 17)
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
			pausa_retorno_sub = false; ajustes_i = 0; estado = "ajustes"
		5:
			pausa_retorno_sub = false; estado = "comojogar"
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
	return Rect2(tela.x / 2.0 - 430, tela.y * 0.335 + i * 94.0, 860, 82)

func escolher_loja() -> void:
	var item: Dictionary = itens_loja()[loja_i]
	var agora_ms := Time.get_ticks_msec()
	if item.id != "sair" and loja_ultimo_item == item.id and agora_ms - loja_ultima_compra_ms < 220:
		return # dois dedos no mesmo item nao cobram 2x (0.9.5)
	if item.id == "sair":
		loja_aberta = ""
		sfx("clique")
		return
	if moedas < item.preco:
		mostrar_aviso("Moedas insuficientes")
		sfx("fenda-negada")
		return
	loja_ultimo_item = item.id; loja_ultima_compra_ms = agora_ms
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
func pos_grade_fase(i: int) -> Vector2i:
	# grade da selecao: coluna = ato, linhas 0-2 principais, 3-4 extras
	if not fase_extra(i):
		return Vector2i(i / 3, i % 3)
	var linha := 3
	for j in range(18, i):
		if ato_da_fase(j) == ato_da_fase(i):
			linha += 1
	# Defesa da Vila (especial) fecha a coluna do Ato 6, sob o Terraco
	if fase_especial(i):
		linha = 4
	elif i == 26:
		linha = 3
	return Vector2i(ato_da_fase(i), linha)

func fase_na_grade(col: int, linha: int) -> int:
	for i in FASES.size():
		if pos_grade_fase(i) == Vector2i(col, linha):
			return i
	return -1

func mover_foco_fases(dc: int, dl: int) -> void:
	var pos_g := pos_grade_fase(fases_i)
	for passo in range(1, 7):
		var alvo := fase_na_grade(pos_g.x + dc * passo, pos_g.y + dl * passo)
		if alvo >= 0:
			fases_i = alvo
			return

func rect_grade_fase(col: int, linha: int, tela: Vector2) -> Rect2:
	var margem := 30.0
	var larg := (tela.x - margem * 2.0 - 5.0 * 12.0) / 6.0
	var y0 := tela.y * 0.238
	var alt := (tela.y * 0.728) / 5.0 - 10.0
	return Rect2(margem + col * (larg + 12.0), y0 + linha * (alt + 10.0), larg, alt)

func rect_fase_card(i: int, tela: Vector2) -> Rect2:
	# 6 colunas (Atos 1-6) x 5 linhas (3 principais + ate 2 extras):
	# 27 cards legiveis em 2400x1080 e 2220x1080
	var pos_g := pos_grade_fase(i)
	return rect_grade_fase(pos_g.x, pos_g.y, tela)

func proxima_fase_jogavel() -> int:
	# primeira principal liberada ainda sem estrela (extras fora da
	# sequencia da campanha: nao viram selo PRÓXIMA nem travam nada)
	for i in 18:
		if i < fases_liberadas and estrelas[i] == 0:
			return i
	return -1

func rect_fases_voltar(tela: Vector2) -> Rect2:
	return Rect2(40, 34, 252, 72)

func escolher_fase() -> void:
	sfx("clique")
	if not fase_desbloqueada(fases_i):
		if fase_extra(fases_i):
			mostrar_aviso("EXTRA TRAVADA. VENÇA O CHEFE DO ATO " + str(ato_da_fase(fases_i) + 1) + " PARA ABRIR.")
		else:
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
	definir_plano(false, false)
	hp = hp_max(); mp = mp_max()
	zerar_combo()
	anim_t = 0.0; ultimo_tempo_passo = -1
	queda_t = -1.0; morte_t = -1.0; vel = Vector2.ZERO; lunge_vel = 0.0
	# 0.9.5: nenhum timer de combate vaza p/ a proxima fase (morrer
	# deixava invencivel_t=99 e a fase seguinte nascia invencivel)
	invencivel_t = 0.0; ataque_cd = 0.0; giro_cd = 0.0; corte_cd = 0.0; fenda_cd = 0.0
	ataque_t = -1.0; habilidade_t = -1.0; rolar_t = -1.0; hitstop_t = 0.0
	dano_flash_t = 0.0; fenda_fx_t = -1.0; tremer_t = 0.0
	joy_ativo = false; joy_id = -1; joy_vec = Vector2.ZERO
	fase_tempo = 0.0; fase_moedas = 0
	inimigos.clear(); projeteis.clear(); particulas.clear(); numeros.clear(); chefe = {}
	portal_x = mundo_largura - 430.0 # 0.9.8: parede inteira visivel colada no final
	portal_aberto = false
	portal_transicao_t = -1.0
	portal_abertura_t = -1.0
	onda_atual = 0
	troca_forcada_x = -1.0
	troca_forcada_objetivo = "OS VITRAIS QUEBRARAM. TERMINE A GALERIA NAS CINZAS"
	troca_forcada_aviso = "Os vitrais quebram para o Vale das Cinzas!"
	lentidao_t = 0.0; inversao_t = 0.0
	match id:
		0:
			objetivo = "DERROTE AS ONDAS E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["saqueador", "luz"]]},
				{"x": 2100.0, "lista": [["saqueador", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3300.0, "lista": [["lobo", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["planta", "luz"]]},
				{"x": 3850.0, "lista": [["saqueador", "luz"], ["lobo", "luz"], ["arqueiro", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 4400.0, "lista": [["gargula", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"]]},
			]
		1:
			objetivo = "AS CINZAS VAZAM PARA A TRILHA. USE A BÚSSOLA PARA TROCAR DE PLANO"
			ondas = [
				{"x": 900.0, "lista": [["lobo", "luz"], ["lobo", "cinzas"], ["arqueiro", "luz"]]},
				{"x": 2200.0, "lista": [["escaravelho", "luz"], ["saqueador", "cinzas"], ["aparicao", "cinzas"], ["planta", "cinzas"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 3500.0, "lista": [["pedra", "luz"], ["fogo", "cinzas"], ["arqueiro", "cinzas"]]},
				{"x": 4100.0, "lista": [["lobo", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 4700.0, "lista": [["gargula", "cinzas"], ["lobo", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"]]},
			]
		2:
			objetivo = "DERROTE A VIGÍLIA DE PEDRA"
			ondas = [{"x": 750.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["saqueador", "luz"]]}] # apoio antes do chefe
			criar_chefe("vigilia")
		3:
			objetivo = "SUBA A TRILHA ATÉ A TORRE E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["lobo", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"]]},
				{"x": 2200.0, "lista": [["lobo", "luz"], ["lobo", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 3500.0, "lista": [["arqueiro", "luz"], ["arqueiro", "luz"], ["gargula", "cinzas"], ["geleia", "luz"], ["geleia", "cinzas"]]},
				{"x": 4050.0, "lista": [["lobo", "luz"], ["arqueiro", "luz"], ["gargula", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 4600.0, "lista": [["lobo", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["gargula", "cinzas"]]},
			]
		4:
			objetivo = "A CACHOEIRA GUARDA AS CINZAS. TROQUE DE PLANO PARA AVANÇAR"
			ondas = [
				{"x": 900.0, "lista": [["arqueiro", "luz"], ["lobo", "luz"], ["fogo", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 2300.0, "lista": [["gargula", "cinzas"], ["lobo", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3700.0, "lista": [["aparicao", "cinzas"], ["aparicao", "cinzas"], ["lobo", "luz"], ["arqueiro", "luz"]]},
				{"x": 4300.0, "lista": [["gargula", "cinzas"], ["arqueiro", "luz"], ["lobo", "luz"], ["fogo", "cinzas"]]},
				{"x": 4900.0, "lista": [["gargula", "cinzas"], ["fogo", "cinzas"], ["lobo", "luz"], ["lobo", "luz"]]},
			]
		5:
			objetivo = "DERROTE A GÁRGULA ANCIÃ"
			ondas = [{"x": 750.0, "lista": [["lobo", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "luz"]]}] # apoio antes do chefe
			criar_chefe("gargula_ancia")
		6:
			objetivo = "ATRAVESSE O PÁTIO DAS RUÍNAS E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["saqueador", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 2300.0, "lista": [["pedra", "luz"], ["fogo", "cinzas"], ["arqueiro", "luz"]]},
				{"x": 3700.0, "lista": [["saqueador", "luz"], ["saqueador", "luz"], ["gargula", "cinzas"], ["planta", "cinzas"]]},
				{"x": 4250.0, "lista": [["pedra", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 4800.0, "lista": [["pedra", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["escaravelho", "luz"]]},
			]
		7:
			objetivo = "SUBA A ESCADARIA DO VÉU. O OUTRO PLANO GUARDA O CAMINHO"
			ondas = [
				{"x": 900.0, "lista": [["pedra", "luz"], ["arqueiro", "luz"], ["gargula", "cinzas"]]},
				{"x": 2400.0, "lista": [["saqueador", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3900.0, "lista": [["pedra", "luz"], ["planta", "luz"], ["gargula", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 4500.0, "lista": [["gargula", "luz"], ["arqueiro", "luz"], ["pedra", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 5100.0, "lista": [["pedra", "luz"], ["saqueador", "luz"], ["fogo", "cinzas"], ["gargula", "cinzas"]]},
			]
		8:
			objetivo = "DERROTE O SOLDADO DE PEDRA RACHADO"
			ondas = [{"x": 750.0, "lista": [["saqueador", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["geleia", "luz"]]}] # apoio antes do chefe
			criar_chefe("pedra_gigante")
		9:
			objetivo = "ATRAVESSE A MARGEM DO LAGO E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"]]},
				{"x": 2300.0, "lista": [["arqueiro", "luz"], ["geleia", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 3700.0, "lista": [["geleia", "luz"], ["arqueiro", "luz"], ["arqueiro", "luz"], ["aparicao", "cinzas"]]},
				{"x": 4250.0, "lista": [["escaravelho", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 4800.0, "lista": [["geleia", "luz"], ["geleia", "cinzas"], ["fogo", "cinzas"], ["aparicao", "cinzas"]]},
			]
		10:
			objetivo = "CRUZE O CÂNION. NAS CINZAS, A AREIA GUARDA PLANTAS E APARIÇÕES"
			ondas = [
				{"x": 900.0, "lista": [["escaravelho", "luz"], ["saqueador", "luz"], ["planta", "cinzas"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 2400.0, "lista": [["escaravelho", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["saqueador", "luz"]]},
				{"x": 3900.0, "lista": [["saqueador", "luz"], ["saqueador", "luz"], ["planta", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 4500.0, "lista": [["escaravelho", "luz"], ["saqueador", "luz"], ["planta", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 5100.0, "lista": [["escaravelho", "luz"], ["saqueador", "luz"], ["aparicao", "cinzas"], ["planta", "cinzas"]]},
			]
		11:
			objetivo = "DERROTE MALAKHOR, O ARQUITETO DAS FENDAS"
			ondas = [{"x": 750.0, "lista": [["aparicao", "cinzas"], ["fogo", "cinzas"], ["saqueador", "luz"], ["escaravelho", "luz"], ["geleia", "cinzas"]]}] # apoio antes do chefe
			criar_chefe("malakhor")
		12:
			objetivo = "ATRAVESSE O SALÃO. OS GUARDAS CUMPREM ORDENS DE ALGUÉM AUSENTE"
			ondas = [
				{"x": 900.0, "lista": [["guarda_lanca", "luz"], ["guarda_lanca", "luz"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 2200.0, "lista": [["mago_palacio", "luz"], ["guarda_lanca", "luz"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3400.0, "lista": [["guarda_lanca", "cinzas"], ["mago_palacio", "cinzas"], ["saqueador", "luz"], ["geleia", "luz"]]},
				{"x": 4000.0, "lista": [["guarda_lanca", "luz"], ["guarda_lanca", "cinzas"], ["mago_palacio", "luz"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 4600.0, "lista": [["mago_palacio", "cinzas"], ["guarda_lanca", "luz"], ["guarda_lanca", "luz"], ["geleia", "luz"]]},
			]
		13:
			objetivo = "CRUZE A GALERIA DOS VITRAIS. A LUZ DAQUI NÃO É CONFIÁVEL"
			troca_forcada_x = 3200.0 # no meio, os vitrais quebram p/ Cinzas
			ondas = [
				{"x": 900.0, "lista": [["guarda_lanca", "luz"], ["mago_palacio", "luz"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 2300.0, "lista": [["guarda_elite", "luz"], ["guarda_lanca", "luz"], ["mago_palacio", "cinzas"], ["geleia", "luz"]]},
				{"x": 3700.0, "lista": [["mago_palacio", "cinzas"], ["mago_palacio", "cinzas"], ["guarda_lanca", "cinzas"], ["geleia", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 4400.0, "lista": [["guarda_elite", "cinzas"], ["guarda_lanca", "luz"], ["mago_palacio", "luz"], ["geleia", "luz"]]},
				{"x": 5050.0, "lista": [["guarda_elite", "luz"], ["guarda_elite", "cinzas"], ["mago_palacio", "cinzas"], ["guarda_lanca", "luz"]]},
			]
		14:
			objetivo = "CAPITÃO RURIK: PARE. NINGUÉM PASSA PELO TRONO VAZIO."
			ondas = [{"x": 750.0, "lista": [["guarda_lanca", "luz"], ["guarda_lanca", "cinzas"], ["mago_palacio", "luz"]]}] # apoio antes do chefe, sem slime na luta do Rurik
			criar_chefe("rurik")
		15:
			# pista do Eldan atras do trono: cidade que nao esta nos mapas,
			# onde a calamidade virou tecnologia de fendas (portais sao portas)
			objetivo = "A PISTA DE ELDAN LEVA A UMA CIDADE FORA DOS MAPAS"
			ondas = [
				{"x": 900.0, "lista": [["automato", "luz"], ["drone", "luz"], ["geleia_neon", "luz"]]},
				{"x": 2200.0, "lista": [["automato", "cinzas"], ["drone", "cinzas"], ["geleia_neon", "luz"], ["geleia_neon", "cinzas"]]},
				{"x": 3500.0, "lista": [["automato", "luz"], ["automato", "cinzas"], ["drone", "luz"]]},
				{"x": 4200.0, "lista": [["drone", "cinzas"], ["automato", "luz"], ["geleia_neon", "cinzas"], ["geleia_neon", "luz"]]},
				{"x": 4850.0, "lista": [["automato", "luz"], ["automato", "cinzas"], ["drone", "cinzas"], ["drone", "luz"]]},
			]
		16:
			objetivo = "SUBA ÀS TORRES DO AMANHÃ. OS FIOS DE LUZ PUXAM PARA AS CINZAS"
			troca_forcada_x = 3300.0 # feixes arrancam a torre p/ as Cinzas
			troca_forcada_objetivo = "OS FEIXES ARRANCAM A TORRE PARA O VALE DAS CINZAS"
			troca_forcada_aviso = "A torre inteira cai para o Vale das Cinzas!"
			ondas = [
				{"x": 900.0, "lista": [["temponauta", "luz"], ["automato", "luz"], ["geleia_neon", "luz"]]},
				{"x": 2300.0, "lista": [["temponauta", "cinzas"], ["drone", "luz"], ["automato", "cinzas"], ["geleia_neon", "cinzas"]]},
				{"x": 3700.0, "lista": [["temponauta", "luz"], ["temponauta", "cinzas"], ["drone", "cinzas"]]},
				{"x": 4500.0, "lista": [["automato", "cinzas"], ["temponauta", "cinzas"], ["geleia_neon", "cinzas"], ["drone", "cinzas"]]},
				{"x": 5200.0, "lista": [["temponauta", "luz"], ["automato", "luz"], ["temponauta", "cinzas"], ["drone", "luz"]]},
			]
		17:
			objetivo = "GUARDIÃO: O RELÓGIO COSTURA PASSADO E FUTURO. PROVE QUE ENTENDE."
			ondas = [{"x": 750.0, "lista": [["automato", "luz"], ["temponauta", "cinzas"], ["drone", "luz"]]}] # apoio antes do chefe, sem slime na luta do Guardiao
			criar_chefe("guardiao")
		18: # EXTRA Ato 1 - Floresta das Lanternas
			objetivo = "EXTRA: PROTEJA AS LANTERNAS. DERROTE AS ONDAS E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["saqueador", "luz"], ["arqueiro", "luz"], ["geleia", "luz"], ["geleia", "cinzas"]]},
				{"x": 2100.0, "lista": [["lobo", "luz"], ["planta", "luz"], ["aparicao", "cinzas"], ["geleia", "luz"]]},
				{"x": 3300.0, "lista": [["saqueador", "luz"], ["saqueador", "cinzas"], ["fogo", "cinzas"], ["arqueiro", "luz"]]},
				{"x": 4000.0, "lista": [["lobo", "cinzas"], ["aparicao", "cinzas"], ["planta", "cinzas"], ["geleia", "cinzas"], ["geleia", "luz"]]},
				{"x": 4600.0, "lista": [["arqueiro", "cinzas"], ["lobo", "luz"], ["fogo", "cinzas"], ["saqueador", "luz"]]},
				{"x": 5150.0, "lista": [["gargula", "cinzas"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "luz"]]},
			]
		19: # EXTRA Ato 2 - Torre da Cachoeira
			objetivo = "EXTRA: SUBA À TORRE DA CACHOEIRA E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["lobo", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "luz"]]},
				{"x": 2200.0, "lista": [["lobo", "luz"], ["lobo", "cinzas"], ["aparicao", "cinzas"], ["fogo", "cinzas"]]},
				{"x": 3400.0, "lista": [["arqueiro", "luz"], ["gargula", "cinzas"], ["geleia", "luz"], ["geleia", "cinzas"]]},
				{"x": 4150.0, "lista": [["aparicao", "cinzas"], ["fogo", "cinzas"], ["lobo", "luz"], ["arqueiro", "cinzas"]]},
				{"x": 4800.0, "lista": [["gargula", "cinzas"], ["lobo", "luz"], ["lobo", "luz"], ["geleia", "cinzas"]]},
				{"x": 5350.0, "lista": [["pedra", "luz"], ["gargula", "cinzas"], ["arqueiro", "luz"], ["geleia", "luz"]]},
			]
		20: # EXTRA Ato 3 - Portao Selado (porta e cenario; portal e o dele)
			objetivo = "EXTRA: O PORTÃO NÃO ABRE. LIMPE A CLAREIRA E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["saqueador", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["geleia", "luz"]]},
				{"x": 2200.0, "lista": [["pedra", "luz"], ["fogo", "cinzas"], ["arqueiro", "luz"], ["geleia", "cinzas"]]},
				{"x": 3400.0, "lista": [["saqueador", "cinzas"], ["planta", "cinzas"], ["gargula", "cinzas"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 4150.0, "lista": [["pedra", "cinzas"], ["aparicao", "cinzas"], ["saqueador", "luz"], ["fogo", "cinzas"]]},
				{"x": 4800.0, "lista": [["gargula", "luz"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 5350.0, "lista": [["pedra", "luz"], ["gargula", "cinzas"], ["aparicao", "cinzas"], ["geleia", "luz"]]},
			]
		21: # EXTRA Ato 3 - Terraco das Ruinas
			objetivo = "EXTRA: ATRAVESSE O TERRAÇO SOB A FENDA DE RELÂMPAGO"
			ondas = [
				{"x": 900.0, "lista": [["saqueador", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["geleia", "luz"]]},
				{"x": 2300.0, "lista": [["pedra", "luz"], ["gargula", "cinzas"], ["arqueiro", "luz"], ["geleia", "cinzas"]]},
				{"x": 3600.0, "lista": [["aparicao", "cinzas"], ["aparicao", "luz"], ["fogo", "cinzas"], ["saqueador", "cinzas"], ["geleia", "luz"]]},
				{"x": 4350.0, "lista": [["pedra", "cinzas"], ["gargula", "luz"], ["fogo", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 5000.0, "lista": [["gargula", "cinzas"], ["pedra", "luz"], ["aparicao", "cinzas"], ["geleia", "luz"]]},
				{"x": 5550.0, "lista": [["pedra", "luz"], ["gargula", "cinzas"], ["fogo", "cinzas"], ["geleia", "cinzas"], ["geleia", "luz"]]},
			]
		22: # EXTRA Ato 4 - Lago do Santuario (bau da ilha e so cenario)
			objetivo = "EXTRA: GUARDE A MARGEM DO SANTUÁRIO E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["geleia", "luz"], ["geleia", "luz"], ["arqueiro", "luz"], ["fogo", "cinzas"]]},
				{"x": 2200.0, "lista": [["arqueiro", "luz"], ["aparicao", "cinzas"], ["fogo", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 3400.0, "lista": [["escaravelho", "luz"], ["arqueiro", "cinzas"], ["aparicao", "cinzas"], ["geleia", "luz"], ["geleia", "luz"]]},
				{"x": 4150.0, "lista": [["fogo", "cinzas"], ["aparicao", "luz"], ["arqueiro", "luz"], ["geleia", "cinzas"]]},
				{"x": 4800.0, "lista": [["aparicao", "cinzas"], ["fogo", "cinzas"], ["escaravelho", "luz"], ["geleia", "luz"]]},
				{"x": 5350.0, "lista": [["gargula", "cinzas"], ["fogo", "cinzas"], ["arqueiro", "luz"], ["geleia", "cinzas"], ["geleia", "luz"]]},
			]
		23: # EXTRA Ato 4 - Desfiladeiro do Sol
			objetivo = "EXTRA: CRUZE O DESFILADEIRO DO SOL E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["escaravelho", "luz"], ["saqueador", "luz"], ["planta", "cinzas"], ["geleia", "luz"]]},
				{"x": 2300.0, "lista": [["escaravelho", "luz"], ["escaravelho", "cinzas"], ["aparicao", "cinzas"], ["geleia", "luz"], ["geleia", "cinzas"]]},
				{"x": 3600.0, "lista": [["saqueador", "luz"], ["saqueador", "cinzas"], ["planta", "cinzas"], ["aparicao", "cinzas"]]},
				{"x": 4350.0, "lista": [["escaravelho", "luz"], ["planta", "luz"], ["aparicao", "cinzas"], ["geleia", "cinzas"]]},
				{"x": 5000.0, "lista": [["saqueador", "cinzas"], ["escaravelho", "luz"], ["aparicao", "cinzas"], ["planta", "cinzas"]]},
				{"x": 5550.0, "lista": [["pedra", "luz"], ["escaravelho", "luz"], ["planta", "cinzas"], ["geleia", "luz"], ["geleia", "cinzas"]]},
			]
		24: # EXTRA Ato 5 - Escadaria Real (escadaria e fundo; portal lateral)
			objetivo = "EXTRA: SEGURE O SALÃO DA ESCADARIA REAL E ALCANCE O PORTAL"
			ondas = [
				{"x": 900.0, "lista": [["guarda_lanca", "luz"], ["mago_palacio", "luz"], ["geleia", "luz"], ["geleia", "cinzas"]]},
				{"x": 2300.0, "lista": [["guarda_lanca", "luz"], ["guarda_lanca", "cinzas"], ["mago_palacio", "cinzas"], ["geleia", "luz"]]},
				{"x": 3600.0, "lista": [["guarda_elite", "luz"], ["mago_palacio", "luz"], ["geleia", "cinzas"], ["geleia", "luz"]]},
				{"x": 4350.0, "lista": [["guarda_lanca", "cinzas"], ["mago_palacio", "cinzas"], ["guarda_lanca", "luz"], ["geleia", "cinzas"]]},
				{"x": 5000.0, "lista": [["guarda_elite", "cinzas"], ["guarda_lanca", "luz"], ["mago_palacio", "luz"], ["geleia", "luz"]]},
				{"x": 5550.0, "lista": [["guarda_elite", "luz"], ["mago_palacio", "cinzas"], ["guarda_lanca", "cinzas"], ["geleia", "luz"], ["geleia", "cinzas"]]},
			]
		25: # ESPECIAL - Defesa da Vila (invasores de varios atos)
			objetivo = "ESPECIAL: DEFENDA A PRAÇA! NENHUM INVASOR FICA NA VILA"
			ondas = [
				{"x": 900.0, "lista": [["saqueador", "luz"], ["lobo", "luz"], ["geleia", "luz"], ["geleia_neon", "cinzas"]]},
				{"x": 2200.0, "lista": [["aparicao", "cinzas"], ["guarda_lanca", "luz"], ["geleia", "cinzas"], ["geleia_neon", "luz"]]},
				{"x": 3400.0, "lista": [["automato", "luz"], ["mago_palacio", "cinzas"], ["lobo", "cinzas"], ["geleia_neon", "cinzas"]]},
				{"x": 4250.0, "lista": [["drone", "cinzas"], ["guarda_lanca", "cinzas"], ["aparicao", "luz"], ["geleia", "luz"], ["geleia_neon", "luz"]]},
				{"x": 5000.0, "lista": [["automato", "cinzas"], ["saqueador", "cinzas"], ["mago_palacio", "luz"], ["geleia_neon", "cinzas"]]},
				{"x": 5650.0, "lista": [["guarda_elite", "luz"], ["automato", "cinzas"], ["drone", "luz"], ["geleia_neon", "luz"], ["geleia", "cinzas"]]},
			]
		26: # EXTRA Ato 6 - Terraco dos Portais (desenhados = cenario)
			objetivo = "EXTRA: SÓ O PORTAL DA BÚSSOLA LEVA PARA CASA. LIMPE O TERRAÇO"
			ondas = [
				{"x": 900.0, "lista": [["automato", "luz"], ["drone", "luz"], ["geleia_neon", "luz"], ["geleia_neon", "cinzas"]]},
				{"x": 2200.0, "lista": [["temponauta", "luz"], ["automato", "cinzas"], ["drone", "cinzas"], ["geleia_neon", "luz"]]},
				{"x": 3400.0, "lista": [["automato", "luz"], ["temponauta", "cinzas"], ["drone", "luz"], ["geleia_neon", "cinzas"], ["geleia_neon", "luz"]]},
				{"x": 4250.0, "lista": [["drone", "cinzas"], ["automato", "cinzas"], ["temponauta", "luz"], ["geleia_neon", "cinzas"]]},
				{"x": 5000.0, "lista": [["temponauta", "cinzas"], ["automato", "luz"], ["drone", "luz"], ["geleia_neon", "luz"]]},
				{"x": 5650.0, "lista": [["automato", "luz"], ["automato", "cinzas"], ["temponauta", "cinzas"], ["geleia_neon", "cinzas"], ["geleia_neon", "luz"]]},
			]
	if fase_extra(id):
		mostrar_aviso(str(FASES[id].get("intro", "")))
	tocar_musica(FASES[id].musica)

func criar_chefe(tipo: String) -> void:
	var cfg: Dictionary = {
		"vigilia": {"nome": "Vigília de Pedra, Guardião da Terra", "curto": "VIGÍLIA DE PEDRA", "hp": 1360.0, "tex": "pedra", "altura": 430.0,
			"dano": 24.0, "onda": 18.0, "xp": 280, "moedas": 320, "invoca": "geleia", "invoca2": "fogo",
			"aviso2": "A Vigília arrasta a luta para o Vale das Cinzas!"},
		"gargula_ancia": {"nome": "Gárgula Anciã, Vigia da Torre", "curto": "GÁRGULA ANCIÃ", "hp": 1930.0, "tex": "gargula", "altura": 478.0,
			"dano": 27.0, "onda": 21.0, "xp": 460, "moedas": 540, "invoca": "geleia", "invoca2": "geleia",
			"aviso2": "A Gárgula Anciã mergulha no Vale das Cinzas!"},
		"pedra_gigante": {"nome": "Soldado de Pedra Rachado, Guarda do Palácio", "curto": "SOLDADO DE PEDRA RACHADO", "hp": 2770.0, "tex": "pedra", "altura": 528.0,
			"dano": 33.0, "onda": 25.0, "xp": 680, "moedas": 820, "invoca": "saqueador", "invoca2": "saqueador",
			"aviso2": "O Soldado Rachado arrasta a luta para o Vale das Cinzas!"},
		"malakhor": {"nome": "Malakhor, o Arquiteto das Fendas", "curto": "MALAKHOR", "hp": 3850.0, "tex": "malakhor", "altura": 545.0,
			"dano": 36.0, "onda": 28.0, "xp": 1100, "moedas": 1400, "invoca": "aparicao", "invoca2": "fogo",
			"aviso2": "Forma das Cinzas! Malakhor arrasta você para o Vale das Cinzas!"},
		"rurik": {"nome": "Capitão Rurik, Guarda do Trono Vazio", "curto": "CAPITÃO RURIK", "hp": 4400.0, "tex": "rurik", "altura": 432.0,
			"dano": 38.0, "onda": 30.0, "xp": 1500, "moedas": 1900, "invoca": "guarda_lanca", "invoca2": "guarda_lanca",
			"aviso2": "Rurik: Se o Vale quer o palácio... vai ter que passar por mim."},
		"guardiao": {"nome": "Guardião do Relógio, Vigia das Horas", "curto": "GUARDIÃO DO RELÓGIO", "hp": 5200.0, "tex": "guardiao", "altura": 455.0,
			"dano": 42.0, "onda": 34.0, "xp": 1900, "moedas": 2400, "invoca": "drone", "invoca2": "automato",
			"aviso2": "Guardião: Então veja o futuro apodrecer nas Cinzas. O pulso inverte o seu passo!"},
	}[tipo]
	chefe_hp_fantasma = cfg.hp
	chefe = {"tipo": tipo, "nome": cfg.nome, "curto": cfg.curto, "x": 2150.0, "lane": 140.0,
		"hp": cfg.hp, "hp_max": cfg.hp, "estado": "perseguir", "t": 0.0, "cd": 2.0,
		"padrao": 0, "fase2": false, "dir": -1, "flash": 0.0, "morto": false, "vx": 0.0,
		"tex": cfg.tex, "altura": cfg.altura, "dano": cfg.dano, "onda": cfg.onda,
		"xp": cfg.xp, "moedas": cfg.moedas, "invoca": cfg.invoca, "invoca2": cfg.invoca2, "aviso2": cfg.aviso2}

# ---------- combate ----------
func pode_agir() -> bool:
	# morto caindo, caido ou entrando no portal nao ataca/rola/troca/bebe
	return estado == "jogo" and morte_t < 0.0 and portal_transicao_t < 0.0 and queda_t < 0.0

func atacar() -> void:
	if not pode_agir() or ataque_cd > 0.0 or rolar_t >= 0.0:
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
		if inversao_t > 0.0:
			facing = -facing # pulso: golpe sai para o lado contrario
		var passo: float = clampf(absf(alvo_dx) - 145.0, 40.0, 190.0)
		lunge_vel = facing * (560.0 + passo * 1.6)
	else:
		facing = dir_ataque()
		lunge_vel = facing * 520.0
	# janela do combo renova so acertando (registrar_combo), nao no ar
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
		registrar_combo()
		mp = minf(mp_max(), mp + 2.0)
		hitstop_t = 0.07 if combo_passo == 3 or ultimo_critico else 0.045
		if combo_passo == 3 or ultimo_critico:
			tremer_t = maxf(tremer_t, 0.22)

func ferir_inimigo(e: Dictionary, dano: float, empurrao: float) -> void:
	# elite bloqueia de frente com o escudo (dano reduzido a 1/4, sem
	# interromper); Giro e Fenda Cortante quebram a guarda. Na investida
	# tem superarmadura leve: apanha sem parar.
	var bloqueou := false
	if e.tipo == "guarda_elite" and e.estado in ["perseguir", "preparar", "recuperar"] \
			and signf(pos.x - e.x) == float(e.dir) and not quebra_guarda_atual:
		bloqueou = true
		dano *= 0.25
		empurrao *= 0.15
	var superarmadura: bool = (e.tipo == "guarda_elite" and e.estado == "atacar" and e.get("variante", "") == "investida") \
		or (e.tipo == "automato" and e.estado in ["preparar", "atacar"] and e.get("variante", "") == "pisao")
	e.hp -= dano
	e.flash = 0.16
	if not bloqueou and not superarmadura:
		e.estado = "dano"
		e.t = 0.0
	if bloqueou:
		sfx("explosao-pedra", 1.35)
	var ex_antes: float = e.x
	e.x = resolver_colisao_portal_x(e.x + empurrao * INIMIGOS[e.tipo].knock, ex_antes)
	if absf(empurrao) > 120.0:
		e.salto_h = 88.0 # levantado pelo golpe, cai de volta na lane
	var texto_dano := ("BLOQUEIO " + str(int(dano))) if bloqueou else (("CRÍTICO " + str(int(dano))) if ultimo_critico else str(int(dano)))
	adicionar_numero({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura, "texto": texto_dano, "t": 0.0, "cor": Color(1, 0.62, 0.25) if ultimo_critico else Color(1, 0.92, 0.55), "tam": 70 if ultimo_critico else 58})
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
		adicionar_numero({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura + 46, "texto": "+" + str(m) + " moedas", "t": 0.0, "cor": Color(1, 0.8, 0.3), "dx": 70.0, "tam": 44})
		# drop de pocao: 7% vida (16% se o Lior estiver machucado),
		# 6% mana; fase mais longa e dura nao pode virar escassez
		var sorte := randf()
		var chance_vida := 0.16 if hp < hp_max() * 0.35 else 0.07
		if sorte < chance_vida:
			pocoes_vida += 1
			adicionar_numero({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura + 110, "texto": "+1 POÇÃO DE VIDA", "t": 0.0, "cor": Color(0.55, 1, 0.6), "tam": 42})
		elif sorte < chance_vida + 0.06: # mana possivel tambem com HP baixo
			pocoes_mana += 1
			adicionar_numero({"x": e.x, "lane": e.lane, "altura": INIMIGOS[e.tipo].altura + 110, "texto": "+1 POÇÃO DE MANA", "t": 0.0, "cor": Color(0.6, 0.8, 1), "tam": 42})
		sfx("explosao-pedra", 1.2)
		verificar_abertura_portal()
		atualizar_objetivo_restantes()
	if e.tipo in ["mago_palacio", "temponauta"] and not e.morto and e.cd_teleporte <= 0.0 and absf(pos.x - e.x) < 340.0:
		teleportar_mago(e)

func teleportar_mago(e: Dictionary) -> void:
	# fenda curta: some da frente do Lior e reaparece longe, dentro da
	# fase e antes do portal; mago roxo, temponauta em engrenagens azuis
	var cor_tp := Color(0.45, 0.85, 1) if e.tipo == "temponauta" else Color(0.72, 0.45, 1)
	for i in 16:
		particulas.append({"x": e.x + randf_range(-55, 55), "lane": e.lane, "h": randf_range(20, 230), "vx": randf_range(-60, 60), "vy": randf_range(-150, -40), "t": 0.0, "vida": 0.5, "cor": cor_tp, "tam": randf_range(4, 9) if e.tipo == "temponauta" else randf_range(3, 7)})
	var destino := pos.x - signf(pos.x - e.x if pos.x != e.x else 1.0) * 640.0
	e.x = clampf(destino, 320.0, maxf(320.0, portal_x - 340.0))
	e.lane = clampf(pos.y + (90.0 if e.lane < pos.y else -90.0), 25.0, LANE_MAX - 25.0)
	e.estado = "teleporte"
	e.t = 0.0
	e.cd_teleporte = 4.0 if e.tipo == "temponauta" else 3.5
	e.cd = maxf(e.cd, 0.7)
	sfx("fenda", 1.35)

func ferir_chefe(dano: float) -> void:
	chefe.hp -= dano
	chefe.flash = 0.14
	chefe_hp_fantasma = maxf(chefe_hp_fantasma, chefe.hp)
	adicionar_numero({"x": chefe.x, "lane": chefe.lane, "altura": chefe.altura, "texto": str(int(dano)), "t": 0.0, "cor": Color(1, 0.92, 0.55), "tam": 58})
	sfx("dano", 0.8)
	if chefe.hp <= chefe.hp_max * 0.5 and not chefe.fase2:
		chefe.fase2 = true
		# troca forcada sincronizada: fundo, selo, objetivo e texto do
		# evento dizem VALE DAS CINZAS juntos (sem selo REINO DA LUZ velho)
		definir_plano(true)
		fenda_fx_t = 0.0
		chefe.estado = "recuperar"
		chefe.t = 0.0
		chefe.cd = 1.2
		objetivo = "DERROTE " + str(chefe.get("curto", "O CHEFE")) + " NO VALE DAS CINZAS"
		mostrar_aviso_prioritario(chefe.aviso2)
		sfx("fenda")
		tremer_t = 0.5
	if chefe.hp <= 0.0 and not chefe.morto:
		chefe.morto = true
		chefe.estado = "morto"
		chefe.t = 0.0
		ganhar_xp(chefe.xp)
		moedas += chefe.moedas
		fase_moedas += chefe.moedas
		# portal NAO abre com invocacoes vivas: selado ate limpar a fase
		verificar_abertura_portal()
		atualizar_objetivo_restantes()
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
	adicionar_numero({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "EXP +" + str(qtd), "t": 0.0, "cor": Color(0.65, 0.9, 1), "dx": -80.0, "tam": 46})
	while xp >= nivel * 120:
		xp -= nivel * 120
		nivel += 1
		hp = hp_max(); mp = mp_max()
		mostrar_aviso("Nível " + str(nivel) + "! HP e MP restaurados")
		sfx("vitoria", 1.15)

func usar_giro() -> void:
	if not pode_agir() or giro_cd > 0.0:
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
	facing = dir_ataque()
	lunge_vel = facing * 640.0 # giro avancando (invertido no pulso)
	sfx("espada", 0.75)
	tremer_t = maxf(tremer_t, 0.18)
	var acertou_giro := false
	quebra_guarda_atual = true
	for e in inimigos:
		if e.morto or e.plano != ("cinzas" if plano_cinzas else "luz"):
			continue
		if absf(e.x - pos.x) < 300.0 and absf(e.lane - pos.y) < 105.0:
			ferir_inimigo(e, dano_base() * 1.9, signf(e.x - pos.x) * 260.0)
			registrar_combo()
			acertou_giro = true
	if chefe.size() > 0 and not chefe.morto and absf(chefe.x - pos.x) < 360.0 and absf(chefe.lane - pos.y) < 120.0:
		ferir_chefe(dano_base() * 1.9)
		registrar_combo()
		acertou_giro = true
	quebra_guarda_atual = false
	if acertou_giro:
		hitstop_t = maxf(hitstop_t, 0.05)
	for i in 26:
		var a := TAU * i / 26.0
		particulas.append({"x": pos.x + cos(a) * 150.0, "lane": pos.y + sin(a) * 42.0, "h": 130.0, "vx": cos(a) * 260.0, "vy": randf_range(-60, 20), "t": 0.0, "vida": 0.4, "cor": Color(0.75, 0.95, 1), "tam": 6.0})

func usar_corte() -> void:
	if not pode_agir() or corte_cd > 0.0:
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
	facing = dir_ataque()
	lunge_vel = facing * 420.0
	projeteis.append({"x": pos.x + facing * 90.0, "lane": pos.y, "h": 140.0, "vx": facing * 1050.0, "dano": dano_base() * 2.4, "do_jogador": true, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "corte", "t": 0.0, "atingidos": []})

func trocar_plano() -> void:
	if not pode_agir() or fenda_cd > 0.0:
		return
	definir_plano(not plano_cinzas)
	fenda_cd = 1.1
	fenda_fx_t = 0.0
	sfx("fenda")
	for i in 18:
		particulas.append({"x": pos.x + randf_range(-90, 90), "lane": pos.y + randf_range(-30, 30), "h": randf_range(20, 240), "vx": randf_range(-50, 50), "vy": randf_range(-160, -50), "t": 0.0, "vida": 0.55, "cor": Color(0.72, 0.5, 1) if plano_cinzas else Color(1, 0.85, 0.45), "tam": randf_range(3, 7)})

func rolar() -> void:
	if not pode_agir() or rolar_t >= 0.0:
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
	if not pode_agir():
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
	adicionar_numero({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "+55 HP", "t": 0.0, "cor": Color(0.55, 1, 0.6)})

func usar_pocao_mana() -> void:
	if not pode_agir():
		return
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
	adicionar_numero({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "+40 MP", "t": 0.0, "cor": Color(0.6, 0.8, 1)})

func ferir_jogador(dano: float, de_x: float) -> void:
	if invencivel_t > 0.0 or rolar_t >= 0.0 or estado != "jogo":
		return
	if morte_t >= 0.0:
		return
	hp -= dano
	dano_flash_t = 0.3
	zerar_combo()
	if hp > 0.0 and dano >= 24.0 and queda_t < 0.0:
		# golpe forte: cai, bate no chao e levanta (folha dano/morte dele)
		queda_t = 0.0
		invencivel_t = 1.35
		ataque_t = -1.0
		vel = Vector2(signf(pos.x - de_x) * 260.0, 0)
	else:
		invencivel_t = 0.85
		var px_antes := pos.x
		pos.x = resolver_colisao_portal_x(clampf(pos.x + signf(pos.x - de_x) * 70.0, 120.0, mundo_largura - 120.0), px_antes)
	tremer_t = maxf(tremer_t, 0.3)
	sfx("dano", 0.7)
	adicionar_numero({"x": pos.x, "lane": pos.y, "altura": 300.0, "texto": "-" + str(int(dano)), "t": 0.0, "cor": Color(1, 0.45, 0.4)})
	if hp <= 0.0:
		hp = 0.0
		# sequencia inteira da queda ate o caido final, depois a derrota
		morte_t = 0.0
		queda_t = -1.0
		invencivel_t = 99.0
		ataque_t = -1.0
		vel = Vector2(signf(pos.x - de_x) * 220.0, 0)
		sfx("gameover")

func abrir_portal(texto_objetivo: String) -> void:
	# abertura num lugar so: objetivo no topo (sem caixa duplicada no
	# centro), som de fenda + vitoria audivel mesmo fora da tela e
	# indicador de borda desenhado enquanto o portal nao aparece
	if portal_aberto:
		return
	portal_aberto = true
	portal_abertura_t = 0.0
	objetivo = texto_objetivo
	sfx("fenda", 0.85)
	sfx("vitoria", 1.15)

func vivos_total() -> int:
	var c := 0
	for e in inimigos:
		if not e.morto:
			c += 1
	return c

func vivos_no_plano_atual() -> int:
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	var c := 0
	for e in inimigos:
		if not e.morto and e.plano == plano_atual:
			c += 1
	return c

func aguardando_limpeza() -> bool:
	# ondas todas disparadas e chefe ausente/morto: so falta limpar
	return estado == "jogo" and fase_id >= 0 and not portal_aberto \
		and onda_atual >= ondas.size() \
		and (chefe.is_empty() or chefe.morto)

func atualizar_objetivo_restantes() -> void:
	if not aguardando_limpeza():
		return
	var restantes := vivos_total()
	if restantes <= 0:
		return
	var base_obj := "DERROTE O INIMIGO RESTANTE" if restantes == 1 \
		else "DERROTE OS %d INIMIGOS RESTANTES" % restantes
	if vivos_no_plano_atual() == 0:
		# quem falta esta do outro lado: objetivo diz onde procurar
		var outro := "REINO DA LUZ" if plano_cinzas else "VALE DAS CINZAS"
		base_obj += " - USE A BÚSSOLA: " + outro
	objetivo = base_obj

func verificar_abertura_portal() -> void:
	# regra unica: portal so abre com ondas disparadas, chefe derrotado
	# e NENHUM inimigo vivo em nenhum plano (invocacao incluida)
	if not aguardando_limpeza() or vivos_total() > 0:
		return
	if chefe.size() > 0 and chefe.tipo == "guardiao":
		abrir_portal("SIGA O SINAL DE ELDAN PELO PORTAL")
	elif chefe.size() > 0 and chefe.tipo == "rurik":
		abrir_portal("ENTRE NO PORTAL ATRÁS DO TRONO")
	elif chefe.size() > 0 and chefe.tipo == "malakhor":
		abrir_portal("O VÉU SE FECHA... MAS O PALÁCIO AINDA ESPERA")
	elif chefe.size() > 0:
		abrir_portal("ENTRE NO PORTAL")
	else:
		abrir_portal("PORTAL ABERTO! SIGA ATÉ O FIM DA FASE")

func resolver_colisao_portal_x(x: float, x_antes: float) -> float:
	# portal SELADO e solido: ninguem atravessa o footprint da base/arco
	# nem some atras dele; quem encosta fica do lado de onde veio.
	# Aberto nao bloqueia: entrar dispara o resultado antes de passar.
	if portal_aberto or fase_id < 0:
		return x
	# footprint lateral: abertura a esquerda, parede estende p/ direita
	if x <= portal_x - PORTAL_RAIO_X or x >= portal_x + 190.0:
		return x
	if x_antes > portal_x + 40.0:
		return portal_x + 190.0
	return portal_x - PORTAL_RAIO_X

func portal_fora_da_vista(tela: Vector2) -> bool:
	var sx := tela_x(portal_x)
	return sx < -260.0 or sx > tela.x + 260.0

func raio_pessoal(tipo: String) -> float:
	# espaco pessoal por tipo (metade da largura util do corpo):
	# dois saqueadores lado a lado precisam de ~164px entre centros
	return {"geleia": 68.0, "saqueador": 82.0, "arqueiro": 76.0, "lobo": 94.0,
		"aparicao": 78.0, "pedra": 112.0, "gargula": 98.0, "escaravelho": 78.0,
		"fogo": 64.0, "planta": 88.0, "guarda_lanca": 90.0,
		"guarda_elite": 108.0, "mago_palacio": 76.0, "automato": 104.0,
		"drone": 74.0, "temponauta": 78.0, "geleia_neon": 68.0}.get(tipo, 80.0)

func distancia_normalizada(ax: float, al: float, bx: float, bl: float, ra: float, rb: float) -> float:
	# elipse da faixa: profundidade vale mais que x (lane curta)
	var qx := (ax - bx) / (ra + rb)
	var ql := (al - bl) / (0.42 * (ra + rb))
	return sqrt(qx * qx + ql * ql)

func separar_inimigos(delta: float) -> void:
	# empurrao suave continuo entre pares do mesmo plano (todos os
	# estados, nao so perseguindo) e contra o chefe: ninguem fica
	# dentro do outro, sem tremer (deslocamento limitado por frame)
	if delta <= 0.0:
		return
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for i in inimigos.size():
		var a: Dictionary = inimigos[i]
		if a.morto or a.plano != plano_atual:
			continue
		var ra := raio_pessoal(a.tipo)
		var mov_a := 0.0 if INIMIGOS[a.tipo].tipo == "fixo" else (0.55 if a.tipo in ["pedra", "automato"] else 1.0)
		for j in range(i + 1, inimigos.size()):
			var b: Dictionary = inimigos[j]
			if b.morto or b.plano != plano_atual:
				continue
			var rb := raio_pessoal(b.tipo)
			var mov_b := 0.0 if INIMIGOS[b.tipo].tipo == "fixo" else (0.55 if b.tipo in ["pedra", "automato"] else 1.0)
			if mov_a + mov_b <= 0.0:
				continue
			var dist := distancia_normalizada(a.x, a.lane, b.x, b.lane, ra, rb)
			if dist >= 1.0:
				continue
			var dir_x := signf(a.x - b.x)
			var dir_l := signf(a.lane - b.lane)
			if dir_x == 0.0 and dir_l == 0.0:
				# mesmo ponto exato: direcao deterministica pelo par,
				# nunca os dois empurrados para o mesmo lado
				dir_x = 1.0 if (i + j) % 2 == 0 else -1.0
				dir_l = 1.0 if i % 2 == 0 else -1.0
			var forca := minf((1.0 - dist) * minf(ra, rb), 560.0 * delta)
			var peso_a := mov_a / (mov_a + mov_b)
			a.x += dir_x * forca * peso_a
			b.x -= dir_x * forca * (1.0 - peso_a)
			var forca_l := minf((1.0 - dist) * 34.0, 300.0 * delta)
			a.lane += dir_l * forca_l * peso_a
			b.lane -= dir_l * forca_l * (1.0 - peso_a)
		# chefe e obstaculo: invocacao nao nasce nem fica dentro dele
		if chefe.size() > 0 and not chefe.morto and mov_a > 0.0:
			var rc := 150.0
			var dist_c := distancia_normalizada(a.x, a.lane, chefe.x, chefe.lane, ra, rc)
			if dist_c < 1.0:
				var dir_cx := signf(a.x - chefe.x)
				if dir_cx == 0.0:
					dir_cx = 1.0 if i % 2 == 0 else -1.0
				a.x += dir_cx * minf((1.0 - dist_c) * ra, 560.0 * delta)
				a.lane += signf(a.lane - chefe.lane if a.lane != chefe.lane else 1.0) * minf((1.0 - dist_c) * 34.0, 300.0 * delta)
		a.lane = clampf(a.lane, 16.0, LANE_MAX)
		if fase_id >= 0:
			a.x = clampf(a.x, 240.0, maxf(240.0, portal_x - 300.0))

func fator_hp_inimigo(tipo: String) -> float:
	# balanceamento 0.8.7 (pedido do Fabricio apos zerar com 36
	# estrelas): comuns +50% no Ato 1 ate +100% no Ato 4 sobre o HP
	# que ja tinha o mult da fase; elites/brutamontes +80% a +110%.
	# Comum fraco cai em 1 combo completo no ato dele; saqueador/lobo
	# pedem combo + habilidade, sem virar esponja de 3 combos.
	var ato := ato_da_fase(fase_id) if fase_id >= 0 else 0
	if tipo in ["pedra", "gargula", "planta", "guarda_elite", "automato"]:
		return [1.8, 1.9, 2.0, 2.1, 2.25, 2.4][ato]
	return [1.5, 1.65, 1.8, 2.0, 2.15, 2.3][ato]

func criar_inimigo(tipo: String, plano: String, x: float, lane: float) -> void:
	var d: Dictionary = INIMIGOS[tipo]
	if fase_id >= 0:
		# nunca nasce atras/dentro do portal, nem alem dele
		x = minf(x, portal_x - 300.0)
	# nasce ja deslocado dos outros: procura o ponto livre mais perto
	# do desejado (grade x/lane), mantendo fora da vista se o ponto
	# desejado era fora da vista (onda/invocacao nunca surge na tela)
	var tela_spawn := get_viewport_rect().size
	var desejado_fora := tela_x(x) < -120.0 or tela_x(x) > tela_spawn.x + 120.0
	var melhor_x := x
	var melhor_lane := clampf(lane, 20.0, LANE_MAX - 20.0)
	var melhor_dist := -1.0
	for dx_c in [0.0, 140.0, -140.0, 280.0, -280.0, 420.0, -420.0]:
		for dl_c in [0.0, 58.0, -58.0, 116.0, -116.0]:
			var cx: float = x + float(dx_c)
			if fase_id >= 0:
				cx = clampf(cx, 240.0, maxf(240.0, portal_x - 300.0))
			var cl: float = clampf(lane + float(dl_c), 20.0, LANE_MAX - 20.0)
			if desejado_fora and tela_x(cx) >= -120.0 and tela_x(cx) <= tela_spawn.x + 120.0:
				continue
			var dist_min := 99.0
			for o in inimigos:
				if not o.morto and o.plano == plano:
					dist_min = minf(dist_min, distancia_normalizada(cx, cl, o.x, o.lane, raio_pessoal(tipo), raio_pessoal(o.tipo)))
			if chefe.size() > 0 and not chefe.morto:
				dist_min = minf(dist_min, distancia_normalizada(cx, cl, chefe.x, chefe.lane, raio_pessoal(tipo), 150.0))
			if dist_min > melhor_dist:
				melhor_dist = dist_min
				melhor_x = cx
				melhor_lane = cl
			if melhor_dist >= 1.05:
				break
		if melhor_dist >= 1.05:
			break
	x = melhor_x
	lane = melhor_lane
	var mult: float = FASES[fase_id].mult if fase_id >= 0 else 1.0
	var fator_hp := fator_hp_inimigo(tipo)
	var fator_recompensa := 1.0 + (fator_hp - 1.0) * 0.75
	inimigos.append({"tipo": tipo, "plano": plano, "x": x, "lane": lane, "hp": d.hp * mult * fator_hp, "hp_max": d.hp * mult * fator_hp,
		"dano": d.dano * (0.85 + mult * 0.22), "xp": int(d.xp * mult * fator_recompensa), "moedas": int(d.moedas * mult * fator_recompensa),
		"estado": "perseguir", "t": randf_range(0.0, 0.4), "cd": randf_range(0.4, 1.1), "dir": -1, "anim": randf_range(0.0, 200.0),
		"flash": 0.0, "morto": false, "vx": 0.0, "salto_h": 0.0, "lado": 1 if randf() < 0.5 else -1, "variante": "", "cd_teleporte": randf_range(1.0, 2.0)})

func x_spawn_seguro(x_desejado: float) -> float:
	# nascimento SEMPRE fora da vista e fora das zonas proibidas:
	# footprint/atras do portal, cluster de botoes e joystick (ambos
	# na tela, logo fora da vista ja resolve) e alem do portal.
	# Se o ponto desejado cai numa zona proibida, tenta as bordas
	# fora da tela dos dois lados ate achar um ponto valido.
	var tela := get_viewport_rect().size
	var limite_dir := portal_x - 300.0 if fase_id >= 0 else mundo_largura - 240.0
	var candidatos := [x_desejado, camera_x - 340.0, camera_x + tela.x + 340.0,
		limite_dir - 60.0, 320.0, camera_x - 720.0, camera_x + tela.x + 720.0,
		limite_dir - 760.0, 760.0]
	for c in candidatos:
		var cx := clampf(c, 240.0, maxf(240.0, limite_dir))
		var sx := tela_x(cx)
		if cx <= limite_dir and (sx < -170.0 or sx > tela.x + 170.0):
			return cx
	# mundo curto demais para fora da vista: zona central segura da tela,
	# longe do joystick (esquerda), dos botoes (direita) e do portal
	var seguro := clampf(camera_x + tela.x * 0.5, camera_x + 470.0, camera_x + tela.x - 730.0)
	return clampf(seguro, 240.0, maxf(240.0, limite_dir))

func disparar_onda(i: int) -> void:
	var onda: Dictionary = ondas[i]
	var n := 0
	for item in onda.lista:
		# nasce fora da vista (nunca atras do joystick nem dos botoes);
		# a seta na borda avisa de onde ele vem
		var lado := 1 if n % 2 == 0 else -1
		if pos.x > portal_x - 1750.0:
			lado = -1 # perto do fim: nasce atras, nunca alem do portal
		elif pos.x < 1750.0:
			lado = 1
		var dist := randf_range(1420.0, 1640.0)
		var sx := x_spawn_seguro(pos.x + lado * dist)
		criar_inimigo(item[0], item[1], sx, clampf(pos.y + randf_range(-95.0, 95.0), 25.0, LANE_MAX - 25.0))
		n += 1
	mostrar_aviso("Reforços do chefe!" if chefe.size() > 0 else "Onda " + str(i + 1) + " de " + str(ondas.size()))
	sfx("porta", 0.8)

func vivos_no_plano() -> int:
	var c := 0
	for e in inimigos:
		if not e.morto:
			c += 1
	return c

func tempo_estrela_fase(id: int) -> float:
	# 3a estrela recalibrada p/ a duracao nova (mais HP + mais ondas):
	# normal 4:30 a 6:45 por ato, chefe 5:00 a 6:30; estrela ja ganha
	# nunca cai (concluir usa maxi sobre o save)
	var ato := ato_da_fase(id)
	if fase_extra(id):
		return 315.0 + ato * 45.0 # extra: 6 ondas, tempo folgado
	if id % 3 == 2:
		return 300.0 + ato * 30.0
	return 270.0 + ato * 45.0

func concluir_fase() -> void:
	if portal_transicao_t >= 0.0 or estado != "jogo" or not portal_aberto:
		return
	portal_entrada_pos = pos
	var est := 1
	if hp > hp_max() * 0.55: est += 1
	if fase_tempo < tempo_estrela_fase(fase_id): est += 1
	estrelas[fase_id] = maxi(estrelas[fase_id], est)
	if not fase_extra(fase_id):
		fases_liberadas = maxi(fases_liberadas, mini(18, fase_id + 2))
	# recompensa do portal (sem bau): bonus cresce por ato
	var bonus := 70 + ato_da_fase(fase_id) * 55 + (45 if fase_extra(fase_id) else 0) # extra paga um pouco mais
	moedas += bonus
	fase_moedas += bonus
	resultado = {"vitoria": true, "estrelas": est, "tempo": fase_tempo, "moedas": fase_moedas, "fase": fase_id, "bonus": bonus, "final": fase_id == 17}
	resultado_i = 0
	# desbloqueio/estrelas salvos ja ao entrar no portal, antes do resultado;
	# a tela de resultado vem depois do efeito da bussola
	salvar_progresso()
	portal_transicao_t = 0.0
	fenda_fx_t = 0.0
	vel = Vector2.ZERO
	sfx("fenda", 0.9)

func resultado_itens() -> Array:
	# vitoria com fase seguinte: PROXIMA FASE em destaque, sem cacar
	# card. Extra: proxima extra desbloqueada; sem ela, Fases/Vila.
	var f_res := int(resultado.get("fase", 17))
	if resultado.get("vitoria", false) and f_res < 17:
		return ["Próxima fase", "Fases", "Voltar à vila"]
	if resultado.get("vitoria", false) and fase_extra(f_res) and proxima_extra_apos(f_res) >= 0:
		return ["Próxima fase", "Fases", "Voltar à vila"]
	if resultado.get("vitoria", false) and fase_extra(f_res):
		return ["Fases", "Voltar à vila"]
	return ["Voltar à vila", "Fases"]

func escolher_resultado(i: int) -> void:
	sfx("clique")
	var itens := resultado_itens()
	if i < 0 or i >= itens.size():
		return
	match itens[i]:
		"Próxima fase":
			var f_atual := int(resultado.get("fase", 0))
			iniciar_fase(proxima_extra_apos(f_atual) if fase_extra(f_atual) else f_atual + 1)
		"Fases":
			estado = "fases"
			tocar_musica("vila") # selecao nao fica com musica de batalha
			var prox := proxima_fase_jogavel()
			fases_i = prox if prox >= 0 else mini(fases_liberadas - 1, 17)
		_:
			entrar_vila()

# ---------- atualizacao ----------
func _criar_rect_shader(layer: int, textura: String, faixa_baixo: float = 0.0) -> Array:
	var camada := CanvasLayer.new()
	camada.layer = layer
	add_child(camada)
	var rect := TextureRect.new()
	rect.texture = load(textura)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	if faixa_baixo > 0.0:
		rect.anchor_top = 1.0
		rect.offset_top = -faixa_baixo
		rect.offset_bottom = 0.0
	var sh := Shader.new()
	sh.code = SHADER_ROLAGEM
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	camada.add_child(rect)
	return [camada, mat]

func criar_camadas_shader() -> void:
	# MENU/VILA: imagem dele parada atras de tudo (layer -2, cover) e
	# camada ambiente repetivel com TIME*speed bem lento (layer -1,
	# atras das placas de madeira): nevoa baixa + poeira dourada.
	camada_fundo_vila = CanvasLayer.new()
	camada_fundo_vila.layer = -2
	add_child(camada_fundo_vila)
	rect_fundo_vila = TextureRect.new()
	rect_fundo_vila.texture = load("res://assets/ui/vila-nova/fundo-vila-nova.webp")
	rect_fundo_vila.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect_fundo_vila.stretch_mode = TextureRect.STRETCH_SCALE
	rect_fundo_vila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat_fundo_vila = ShaderMaterial.new()
	mat_fundo_vila.shader = load("res://fundo.gdshader")
	rect_fundo_vila.material = mat_fundo_vila
	camada_fundo_vila.add_child(rect_fundo_vila)
	var amb := _criar_rect_shader(-1, "res://assets/ui/shader-nevoa.png")
	camada_ambiente_menu = amb[0]
	var mat_amb: ShaderMaterial = amb[1]
	mat_amb.set_shader_parameter("repeticoes_x", 2.0)
	mat_amb.set_shader_parameter("velocidade", 0.008) # 1 tile a cada ~125s
	mat_amb.set_shader_parameter("alpha_max", 0.34)
	mat_amb.set_shader_parameter("cor", Color(1.0, 0.96, 0.86, 0.22))
	# FASE (0.8.5): fundo HD aprovado em layer -2 (cover, parallax leve
	# dentro da margem) e chao novo pintado em layer -1, tile 2048px
	# rolando pelo shader com offset da camera (velocidade TIME = 0).
	camada_fundo_fase = CanvasLayer.new()
	camada_fundo_fase.layer = -2
	add_child(camada_fundo_fase)
	rect_fundo_fase = TextureRect.new()
	rect_fundo_fase.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect_fundo_fase.stretch_mode = TextureRect.STRETCH_SCALE
	rect_fundo_fase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat_fundo_fase = ShaderMaterial.new()
	mat_fundo_fase.shader = load("res://fundo.gdshader")
	rect_fundo_fase.material = mat_fundo_fase
	camada_fundo_fase.add_child(rect_fundo_fase)
	var cha := _criar_rect_shader(-1, "res://assets/ui/chao/chao-floresta-luz.png")
	camada_chao_shader = cha[0]
	mat_chao_shader = cha[1]
	rect_chao_shader = camada_chao_shader.get_child(0)
	rect_chao_shader.anchor_top = 1.0
	rect_chao_shader.anchor_bottom = 1.0
	rect_chao_shader.offset_bottom = 6.0
	mat_chao_shader.set_shader_parameter("velocidade", 0.0) # SEM tempo: so camera
	mat_chao_shader.set_shader_parameter("manter_cor", 1.0)
	mat_chao_shader.set_shader_parameter("alpha_max", 1.0)
	# particulas ambientes do fundo animado (polen, areia, neve, chuva,
	# vagalumes, nevoa, fumaca da vila): layer -1, atras dos personagens
	camada_particulas_fundo = CanvasLayer.new()
	camada_particulas_fundo.layer = -1
	add_child(camada_particulas_fundo)
	particulas_fundo = CPUParticles2D.new()
	particulas_fundo.texture = load("res://assets/ui/fundos-animados/particula.png")
	particulas_fundo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas_fundo.local_coords = false
	camada_particulas_fundo.add_child(particulas_fundo)
	# petalas caindo da arvore florida da vila (leve, so no menu)
	petalas_vila = CPUParticles2D.new()
	petalas_vila.texture = load("res://assets/ui/fundos-animados/particula.png")
	petalas_vila.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petalas_vila.emission_rect_extents = Vector2(170, 100)
	petalas_vila.local_coords = false
	petalas_vila.amount = 24; petalas_vila.lifetime = 6.0; petalas_vila.preprocess = 6.0
	petalas_vila.direction = Vector2(-0.45, 1); petalas_vila.spread = 38.0
	petalas_vila.gravity = Vector2(-6, 20)
	petalas_vila.initial_velocity_min = 10.0; petalas_vila.initial_velocity_max = 28.0
	petalas_vila.scale_amount_min = 0.045; petalas_vila.scale_amount_max = 0.085
	petalas_vila.color = Color(1.0, 0.62, 0.78, 0.85)
	camada_particulas_fundo.add_child(petalas_vila)
	# nevoa/estrelas (layer 1, sobre o cenario, alfa baixo) e pedras/
	# arbustos de primeiro plano (layer 2, faixa de 96px na base, arte
	# pintada com cor propria). Offset vem da camera.
	var nev := _criar_rect_shader(1, "res://assets/ui/shader-nevoa.png")
	camada_nevoa_fase = nev[0]
	mat_nevoa_fase = nev[1]
	mat_nevoa_fase.set_shader_parameter("repeticoes_x", 2.0)
	mat_nevoa_fase.set_shader_parameter("velocidade", 0.0035) # deriva minima da nevoa
	var fre := _criar_rect_shader(2, "res://assets/ui/chao/frente-pedras-arbustos.png", 96.0)
	camada_frente_shader = fre[0]
	mat_frente_shader = fre[1]
	rect_frente_shader = camada_frente_shader.get_child(0)
	mat_frente_shader.set_shader_parameter("velocidade", 0.0) # SEM tempo: so camera
	mat_frente_shader.set_shader_parameter("manter_cor", 1.0)
	mat_frente_shader.set_shader_parameter("tint_forca", 0.22)
	mat_frente_shader.set_shader_parameter("alpha_max", 0.96)
	mat_frente_shader.set_shader_parameter("cinzas_escurecer", 0.22)
	mat_chao_shader.set_shader_parameter("cinzas_escurecer", 0.04)
	# 0.9.3: nevoa indigo de fundo das Cinzas (layer -1, sobre chao e
	# particulas, atras dos personagens): empurra o cenario p/ tras.
	# A faixa da frente e a camada_nevoa_fase (layer 1, leve nos pes).
	var nevf := _criar_rect_shader(-1, "res://assets/ui/shader-nevoa.png")
	camada_nevoa_fundo = nevf[0]
	mat_nevoa_fundo = nevf[1]
	mat_nevoa_fundo.set_shader_parameter("repeticoes_x", 1.6)
	mat_nevoa_fundo.set_shader_parameter("velocidade", 0.002)
	mat_nevoa_fundo.set_shader_parameter("alpha_max", 0.0)
	mat_nevoa_fundo.set_shader_parameter("cor", Color(0.36, 0.53, 0.85, 0.34))
	camada_nevoa_fundo.visible = false
	atualizar_camadas_shader()

func aplicar_fundo_animado(mat: ShaderMaterial, nome: String, tam: Vector2) -> void:
	var cfg: Dictionary = FUNDOS_ANIMADOS.get(nome, {})
	var base := "res://assets/ui/fundos-animados/" + nome
	mat.set_shader_parameter("mascara", tex(base + "-mascara.png"))
	mat.set_shader_parameter("mascara2", tex(base + "-mascara2.png"))
	mat.set_shader_parameter("nuvens", tex(base + "-nuvens.webp"))
	mat.set_shader_parameter("tam", tam)
	mat.set_shader_parameter("vel_nuvens", float(cfg.get("vel_nuvens", 0.0)))
	mat.set_shader_parameter("ondular_ceu", float(cfg.get("ondular_ceu", 0.0)))
	mat.set_shader_parameter("forca_vento", float(cfg.get("forca_vento", 3.0)))
	mat.set_shader_parameter("vel_agua", float(cfg.get("vel_agua", 80.0)))
	mat.set_shader_parameter("estrelas", float(cfg.get("estrelas", 0.0)))
	mat.set_shader_parameter("limite_estrelas", float(cfg.get("limite_estrelas", 0.0)) * tam.y)
	mat.set_shader_parameter("raios_sol", float(cfg.get("raios_sol", 0.0)))
	mat.set_shader_parameter("relampago", float(cfg.get("relampago", 0.0)))
	mat.set_shader_parameter("cor_relampago", cfg.get("cor_relampago", Color(0.55, 0.7, 1.0)))
	mat.set_shader_parameter("alpha_nuvens", float(cfg.get("alpha_nuvens", 1.0)))
	var calor_cfg: Array = cfg.get("calor", [0.0, 0.0])
	mat.set_shader_parameter("calor", Vector2(float(calor_cfg[0]) * tam.y, float(calor_cfg[1]) * tam.y))
	var pos_luzes := PackedVector4Array()
	var cor_luzes := PackedVector4Array()
	var luzes: Array = cfg.get("luzes", [])
	for i in 16:
		if i < luzes.size():
			var l: Array = luzes[i]
			pos_luzes.append(Vector4(float(l[0]) * tam.x, float(l[1]) * tam.y,
				float(l[2]) * tam.x, float(l[3])))
			cor_luzes.append(Vector4(float(l[4]), float(l[5]), float(l[6]), float(l[7])))
		else:
			pos_luzes.append(Vector4(0, 0, 1, 0))
			cor_luzes.append(Vector4(1, 0.95, 0.7, 0))
	mat.set_shader_parameter("luz_pos", pos_luzes)
	mat.set_shader_parameter("luz_cor", cor_luzes)

func configurar_particulas_fundo(tipo: String, tela: Vector2) -> void:
	if particulas_fundo == null:
		return
	var p := particulas_fundo
	var chave_tipo := tipo + ("_cinzas" if plano_cinzas else "_luz")
	if chave_tipo == particulas_tipo_atual:
		return # mesmo tipo: nao resetar posicao (fumaca saia do centro da tela)
	p.position = tela / 2.0
	p.emission_rect_extents = tela / 2.0
	particulas_tipo_atual = chave_tipo
	p.emitting = tipo != ""
	p.amount = 45
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.direction = Vector2(1, 0.25)
	p.spread = 35.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 34.0
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.11
	p.color = Color(1, 0.92, 0.66, 0.55)
	match tipo:
		"vagalume_roxo":
			p.amount = 38; p.lifetime = 6.0; p.preprocess = 6.0
			p.direction = Vector2(1, -0.15); p.spread = 70.0
			p.initial_velocity_min = 10.0; p.initial_velocity_max = 30.0
			p.scale_amount_min = 0.05; p.scale_amount_max = 0.10
			p.color = Color(0.78, 0.55, 1.0, 0.85)
		"areia":
			p.amount = 110; p.lifetime = 4.5; p.preprocess = 4.5
			p.direction = Vector2(1, 0.10); p.spread = 14.0
			p.initial_velocity_min = 130.0; p.initial_velocity_max = 260.0
			p.scale_amount_min = 0.025; p.scale_amount_max = 0.06
			p.color = Color(0.96, 0.84, 0.62, 0.40)
		"neve":
			p.amount = 80; p.lifetime = 8.0; p.preprocess = 8.0
			p.direction = Vector2(0.25, 1); p.spread = 24.0
			p.initial_velocity_min = 26.0; p.initial_velocity_max = 55.0
			p.scale_amount_min = 0.035; p.scale_amount_max = 0.085
			p.color = Color(0.92, 0.95, 1.0, 0.65)
		"chuva":
			p.amount = 170; p.lifetime = 1.15; p.preprocess = 1.15
			p.direction = Vector2(0.22, 1); p.spread = 6.0
			p.initial_velocity_min = 620.0; p.initial_velocity_max = 820.0
			p.scale_amount_min = 0.018; p.scale_amount_max = 0.032
			p.color = Color(0.72, 0.86, 1.0, 0.38)
		"nevoa":
			p.amount = 42; p.lifetime = 11.0; p.preprocess = 11.0
			p.direction = Vector2(1, 0.03); p.spread = 12.0
			p.initial_velocity_min = 16.0; p.initial_velocity_max = 38.0
			p.scale_amount_min = 1.4; p.scale_amount_max = 3.2
			p.color = Color(0.78, 0.76, 0.95, 0.055)
		"neon": # poeira de circuito ciano/roxa da Cidade das Fendas
			p.amount = 42; p.lifetime = 6.5; p.preprocess = 6.5
			p.direction = Vector2(1, -0.12); p.spread = 55.0
			p.initial_velocity_min = 12.0; p.initial_velocity_max = 34.0
			p.scale_amount_min = 0.04; p.scale_amount_max = 0.09
			p.color = Color(0.45, 0.9, 1.0, 0.75)
		"fumaca":
			p.amount = 26; p.lifetime = 5.5; p.preprocess = 5.5
			p.position = Vector2(tela.x * 0.362, (tela.y - tela.x * 0.5175) * 0.55 + tela.x * 0.5175 * 0.258)
			p.emission_rect_extents = Vector2(16, 8)
			p.direction = Vector2(0.35, -1); p.spread = 18.0
			p.initial_velocity_min = 24.0; p.initial_velocity_max = 44.0
			p.scale_amount_min = 0.28; p.scale_amount_max = 0.75
			p.color = Color(0.82, 0.68, 1.0, 0.30)
	# 0.9.3: nas Cinzas a poeira ambiente vira marfim/ambar esparsa
	# (clima gotico aprovado); chuva/neve/areia mantem o carater
	if plano_cinzas and tipo in ["vagalume_roxo", "polen", "neon"]:
		p.amount = mini(p.amount, 40)
		p.color = Color(0.93, 0.88, 0.76, 0.52)
	elif plano_cinzas and tipo == "nevoa":
		p.color = Color(0.45, 0.60, 0.90, 0.05)

func forca_atmosfera_alvo() -> float:
	# clima gotico so nas Cinzas em fase: cheia nos atos 1-5, 0.9 na
	# Cidade das Fendas p/ o neon continuar legivel, 0 na Luz/vila
	if estado not in ["jogo", "pausa"] or not plano_cinzas:
		return 0.0
	return 0.9 if nome_fundo_atual().begins_with("fundo-futuro") or nome_fundo_atual().begins_with("fundo-extra-portais") else 1.0

func atualizar_camadas_shader() -> void:
	if camada_fundo_vila == null:
		return
	var na_vila := estado == "vila"
	camada_fundo_vila.visible = na_vila
	camada_ambiente_menu.visible = na_vila
	var na_fase := estado in ["jogo", "pausa"]
	camada_fundo_fase.visible = na_fase
	camada_chao_shader.visible = na_fase
	camada_nevoa_fase.visible = na_fase
	if camada_nevoa_fundo != null:
		camada_nevoa_fundo.visible = na_fase and atmosfera_forca > 0.01
	camada_frente_shader.visible = na_fase
	camada_particulas_fundo.visible = na_vila or na_fase
	if petalas_vila != null:
		petalas_vila.visible = na_vila
		petalas_vila.emitting = na_vila
	var tela_geral := get_viewport_rect().size
	if na_vila:
		# vila animada: nuvens do por do sol passando, vento nas arvores,
		# fonte descendo (mascara verde), luzes de janela/forja/fonte
		var tex_vila := tex("res://assets/ui/vila-nova/fundo-vila-nova.webp")
		if tex_vila != null:
			var esc_v := maxf(tela_geral.x / float(tex_vila.get_width()),
				tela_geral.y / float(tex_vila.get_height()))
			var tam_v := Vector2(tex_vila.get_width(), tex_vila.get_height()) * esc_v
			tam_v.y *= 0.92 # foco: moinho inteiro no topo, fonte acima dos botoes
			rect_fundo_vila.position = Vector2((tela_geral.x - tam_v.x) / 2.0,
				(tela_geral.y - tam_v.y) * 0.55)
			rect_fundo_vila.size = tam_v
			if not vila_animada:
				vila_animada = true
				aplicar_fundo_animado(mat_fundo_vila, "fundo-vila-nova",
					Vector2(tex_vila.get_width(), tex_vila.get_height()))
		configurar_particulas_fundo("fumaca", tela_geral)
		if petalas_vila != null:
			petalas_vila.position = Vector2(tela_geral.x * 0.435,
				(tela_geral.y - tela_geral.x * 0.5175) * 0.55 + tela_geral.x * 0.5175 * 0.37)
	if na_fase:
		var tela := get_viewport_rect().size
		var nome := nome_fundo_atual()
		if fundo_fase_atual != nome:
			fundo_fase_atual = nome
			# base sem nuvens onde a camada movel substitui as originais
			var caminho_fundo := "res://assets/ui/fundos-animados/" + nome + "-base-hd.webp" \
				if nome in FUNDOS_BASE_SEM_NUVENS else "res://assets/ui/" + nome + "-hd.webp"
			rect_fundo_fase.texture = tex(caminho_fundo)
			var tex_fundo := tex("res://assets/ui/" + nome + "-hd.webp")
			aplicar_fundo_animado(mat_fundo_fase, nome,
				Vector2(tex_fundo.get_width(), tex_fundo.get_height()))
			configurar_particulas_fundo(
				str(FUNDOS_ANIMADOS.get(nome, {}).get("particulas", "")), tela)
		if not particulas_tipo_atual.begins_with("fumaca"):
			particulas_fundo.position = tela / 2.0
			particulas_fundo.emission_rect_extents = tela / 2.0
		var r := rect_fundo(tela)
		rect_fundo_fase.position = r.position
		rect_fundo_fase.size = r.size
		# chao novo: tile do bioma/plano, topo transparente com grama/
		# pedras entrando no fundo; faixa opaca sob os pes ate a base
		# palacio: salao e trono dividem o mesmo chao de marmore/tapete
		var nome_chao := "chao-chefe" if nome == "fundo-chefe" else ("chao-palacio-cinzas" if plano_cinzas else "chao-palacio-luz") if nome.begins_with("fundo-palacio") else nome.replace("fundo-", "chao-")
		var caminho_frente := "res://assets/ui/chao/frente-palacio.png" if (nome.begins_with("fundo-palacio") or nome.begins_with("fundo-extra-palacio")) else ("res://assets/ui/chao/frente-futuro.png" if (nome.begins_with("fundo-futuro") or nome.begins_with("fundo-extra-portais")) else "res://assets/ui/chao/frente-pedras-arbustos.png")
		if rect_frente_shader.texture == null or rect_frente_shader.texture.resource_path != caminho_frente:
			rect_frente_shader.texture = tex(caminho_frente)
		if chao_atual != nome_chao:
			chao_atual = nome_chao
			rect_chao_shader.texture = tex("res://assets/ui/chao/" + nome_chao + (".webp" if nome_chao.begins_with("chao-extra") else ".png")) # 0.9.6 chao extra WebP
		var altura_chao := tela.y - (tela_y(0.0, tela) - 84.0) + 6.0
		rect_chao_shader.offset_top = -altura_chao
		# Cenas extras ja tem piso desenhado: tile derivado translucido
		# onde ele brigaria com a arte (lagoa/margem/areia do canion),
		# para o piso original continuar visivel sob os pes
		var alpha_chao := 1.0
		if nome.begins_with("fundo-extra"):
			# 0.9.6: fundo novo ja traz chao integrado no terco inferior;
			# tile derivado entra leve so p/ rolagem, sem cobrir a arte
			alpha_chao = 0.30 if nome.contains("extra-torre") or nome.contains("extra-lago") or nome.contains("extra-desfiladeiro") else 0.38
		mat_chao_shader.set_shader_parameter("alpha_max", alpha_chao)
		var tile_w := 2048.0 * altura_chao / 576.0
		mat_chao_shader.set_shader_parameter("repeticoes_x", tela.x / tile_w)
		mat_chao_shader.set_shader_parameter("offset_x", camera_x / tile_w)
		# 0.9.3: grade gotico das Cinzas (forca interpolada na troca
		# de plano) no fundo HD, chao e primeiro plano; personagens,
		# portal, HUD e botoes fora do grade, cores intactas
		mat_fundo_fase.set_shader_parameter("cinzas_forca", atmosfera_forca)
		mat_chao_shader.set_shader_parameter("cinzas_forca", atmosfera_forca)
		mat_frente_shader.set_shader_parameter("cinzas_forca", atmosfera_forca)
		if mat_nevoa_fundo != null:
			mat_nevoa_fundo.set_shader_parameter("offset_x", camera_x * 0.12 / 900.0)
			mat_nevoa_fundo.set_shader_parameter("alpha_max", 0.95 * atmosfera_forca)
		# parallax amarrado ao deslocamento real da camera/mundo;
		# faixa de nevoa da frente: dourada leve na Luz, indigo nas
		# Cinzas conforme a forca (sem lavar pes/HUD/botoes)
		mat_nevoa_fase.set_shader_parameter("offset_x", camera_x * 0.22 / 900.0)
		mat_nevoa_fase.set_shader_parameter("alpha_max", lerpf(0.4, 0.8, atmosfera_forca))
		mat_nevoa_fase.set_shader_parameter("cor",
			Color(1.0, 0.90, 0.66, 0.12).lerp(Color(0.42, 0.60, 0.90, 0.20), atmosfera_forca))
		mat_frente_shader.set_shader_parameter("repeticoes_x", tela.x / 768.0)
		mat_frente_shader.set_shader_parameter("offset_x", camera_x * 1.16 / 768.0)
		var borda: Color = paleta_chao()[3] if not plano_cinzas and not nome.contains("deserto") else paleta_chao()[2]
		if nome.begins_with("fundo-palacio"):
			borda = Color(0.62, 0.55, 0.78) if plano_cinzas else Color(0.92, 0.88, 0.80)
		elif nome.begins_with("fundo-futuro") or nome.begins_with("fundo-extra-portais"):
			borda = Color(0.55, 0.48, 0.85) if plano_cinzas else Color(0.72, 0.78, 0.92)
		if atmosfera_forca > 0.01:
			borda = borda.lerp(Color(0.30, 0.46, 0.74), atmosfera_forca * 0.7)
		mat_frente_shader.set_shader_parameter("alpha_max", 0.18 if nome.begins_with("fundo-extra") else 0.96) # cena extra ja tem piso: frente leve
		mat_frente_shader.set_shader_parameter("tint_forca", (0.4 if plano_cinzas else 0.16) if nome.begins_with("fundo-palacio") or nome.contains("extra-palacio") else ((0.45 if plano_cinzas else 0.18) if nome.begins_with("fundo-futuro") or nome.begins_with("fundo-extra-portais") else (0.6 if plano_cinzas else 0.22)))
		mat_frente_shader.set_shader_parameter("cor", Color(
			clampf(borda.r * 0.95 + 0.10, 0.0, 1.0),
			clampf(borda.g * 0.90 + 0.10, 0.0, 1.0),
			clampf(borda.b * 0.95 + 0.10, 0.0, 1.0), 1.0))

func _process(delta: float) -> void:
	tempo += delta
	# clima das Cinzas entra/sai interpolado, chegando perto do alvo
	# no pico do brilho da bussola (fenda 0.72s, pico ~0.36s)
	atmosfera_alvo = forca_atmosfera_alvo()
	atmosfera_forca = move_toward(atmosfera_forca, atmosfera_alvo,
		delta * (3.2 if fenda_fx_t >= 0.0 else 2.2))
	atualizar_camadas_shader()
	if estado not in ["pausa", "ajustes", "comojogar"]:
		if aviso_t > 0.0:
			aviso_t -= delta
			if aviso_t <= 0.0 and aviso_fila.size() > 0:
				aviso = aviso_fila.pop_front()
				aviso_t = 2.4
		if plano_aviso_t > 0.0: plano_aviso_t -= delta
	if ui_press_t > 0.0: ui_press_t -= delta
	if tremer_t > 0.0: tremer_t -= delta
	if estado == "jogo" and not shot_congelado:
		if hitstop_t > 0.0:
			hitstop_t -= delta # impacto congela o mundo por 40-70ms
		else:
			atualizar_mundo(delta)
	if particulas.size() > 260:
		particulas = particulas.slice(particulas.size() - 260) # teto anti-engasgo
	atualizar_recompensas(delta)
	if shot_nome != "":
		shot_frames += 1
		if shot_frames == shot_frame_alvo:
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://shots/" + shot_nome + ".png")
			print("SHOT ", shot_nome, " ", img.get_size())
			get_tree().quit()
	queue_redraw()

func atualizar_mundo(delta: float) -> void:
	if portal_transicao_t >= 0.0:
		portal_transicao_t += delta
		# entrada visivel: sai de onde estava ate o centro do portal,
		# desenhado NA FRENTE do arco (lane de desenho forcada), depois
		# encolhe e desvanece para dentro do vortice em desenhar_jogador
		var p_entrada := clampf(portal_transicao_t / 0.62, 0.0, 1.0)
		var suave := p_entrada * p_entrada * (3.0 - 2.0 * p_entrada)
		pos.x = lerpf(portal_entrada_pos.x, portal_x, suave)
		pos.y = lerpf(portal_entrada_pos.y, PORTAL_LANE, suave)
		facing = 1 if portal_x >= portal_entrada_pos.x else -1
		vel = Vector2.ZERO
		atualizar_efeitos(delta)
		if portal_transicao_t > 0.85:
			portal_transicao_t = -1.0
			# nenhum risco/particula/numero da transicao vaza pro painel
			particulas.clear(); numeros.clear(); recompensas_fx.clear()
			fenda_fx_t = -1.0; dano_flash_t = 0.0
			aviso_t = 0.0; aviso_fila.clear(); plano_aviso_t = 0.0
			zerar_combo()
			estado = "resultado"
			sfx("vitoria")
		return
	lentidao_t = maxf(0.0, lentidao_t - delta)
	inversao_t = maxf(0.0, inversao_t - delta)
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
	combo_pop_t = maxf(0.0, combo_pop_t - delta)
	if chefe.size() > 0 and not chefe.morto:
		chefe_hp_fantasma = maxf(chefe.hp, chefe_hp_fantasma - chefe.hp_max * 0.30 * delta)
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			zerar_combo()
	if estado == "jogo":
		fase_tempo += delta
		mp = minf(mp_max(), mp + delta * 1.6)
	if morte_t >= 0.0:
		morte_t += delta
		var xm_antes := pos.x
		pos.x = resolver_colisao_portal_x(clampf(pos.x + vel.x * delta, 350.0, mundo_largura - 180.0), xm_antes)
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
		var xq_antes := pos.x
		pos.x = resolver_colisao_portal_x(clampf(pos.x + vel.x * delta, 350.0, mundo_largura - 180.0), xq_antes)
		vel.x = move_toward(vel.x, 0.0, 900.0 * delta)
		if queda_t > 0.95:
			queda_t = -1.0
	# movimento fluido: aceleracao rapida, freada suave, diagonal normalizada
	var x_antes_mov := pos.x
	var v := vetor_entrada() if loja_aberta == "" and queda_t < 0.0 else Vector2.ZERO
	if rolar_t >= 0.0:
		rolar_t += delta
		var vel_rolar := 830.0 * (0.68 if lentidao_t > 0.0 else 1.0)
		pos.x += rolar_dir * vel_rolar * delta
		vel = Vector2(rolar_dir * vel_rolar, 0)
		if rolar_t > 0.36:
			rolar_t = -1.0
			vel = Vector2(rolar_dir * 380.0, 0) # sai do rolamento correndo
	else:
		var fator_lento := 0.45 if lentidao_t > 0.0 else 1.0 # flecha de tempo: lento, nunca travado
		var alvo_vel := Vector2(v.x * 465.0, v.y * 295.0) * fator_lento
		var taxa := 2900.0 if v.length() > 0.15 else 2100.0
		vel = vel.move_toward(alvo_vel, taxa * delta)
		pos += vel * delta
		if absf(v.x) > 0.15:
			facing = int(signf(v.x))
		anim_t += vel.length() * delta # ciclo casado com a velocidade real
	andando = vel.length() > 45.0 and rolar_t < 0.0
	if andando and absf(vel.x) > 320.0:
		# poeira SO no contato da bota com o chao (tempos 0 e 4 de 6)
		var tempo_passo := int(anim_t / 52.0) % 6
		if tempo_passo in [0, 4] and tempo_passo != ultimo_tempo_passo:
			for i in 3:
				particulas.append({"x": pos.x - facing * 44.0 + randf_range(-8.0, 8.0), "lane": pos.y + randf_range(-5.0, 5.0), "h": 6.0, "vx": -vel.x * 0.14 + randf_range(-24.0, 24.0), "vy": randf_range(-52.0, -20.0), "t": 0.0, "vida": 0.4, "cor": Color(0.82, 0.70, 0.52, 0.8), "tam": randf_range(5.0, 9.0)})
		ultimo_tempo_passo = tempo_passo
	else:
		ultimo_tempo_passo = -1
	if lunge_vel != 0.0:
		pos.x += lunge_vel * delta
		lunge_vel = move_toward(lunge_vel, 0.0, 2400.0 * delta)
	pos.x = clampf(pos.x, 350.0, mundo_largura - 180.0)
	pos.x = resolver_colisao_portal_x(pos.x, x_antes_mov)
	if pos.x != x_antes_mov and absf(pos.x - portal_x) <= PORTAL_RAIO_X + 1.0 and signf(vel.x) == signf(portal_x - pos.x):
		vel.x = 0.0 # encostou no portal selado: para, sem deslizar pra dentro
	pos.y = clampf(pos.y, 18.0, LANE_MAX)
	var tela := get_viewport_rect().size
	# zona morta ampla: o Lior anda pela tela e a camera so acompanha
	# quando ele chega perto das bordas (nada de boneco preso no centro)
	var alvo_cam := camera_x
	if pos.x - camera_x > tela.x * 0.62:
		alvo_cam = pos.x - tela.x * 0.62
	elif pos.x - camera_x < tela.x * 0.30:
		alvo_cam = pos.x - tela.x * 0.30
	if pos.x > portal_x - 1750.0: # camera garante portal inteiro cedo
		# chegando no portal: camera garante portal + Lior fora dos botoes
		alvo_cam = maxf(alvo_cam, portal_x - (tela.x - 860.0))
	alvo_cam = clampf(alvo_cam, 0.0, maxf(0.0, mundo_largura - tela.x + 520.0)) # 0.9.8: portal inteiro, solido, fora dos botoes
	camera_x = lerpf(camera_x, alvo_cam, 1.0 - exp(-7.0 * delta))
	if absf(alvo_cam - camera_x) < 0.6:
		camera_x = alvo_cam
	# troca forcada no meio da fase (5-2 vitrais / 6-2 feixes): a
	# fase inteira arrasta para o Vale das Cinzas (selo/fundo/objetivo)
	if troca_forcada_x > 0.0 and pos.x >= troca_forcada_x and not plano_cinzas:
		troca_forcada_x = -1.0
		definir_plano(true)
		fenda_fx_t = 0.0
		objetivo = troca_forcada_objetivo
		mostrar_aviso_prioritario(troca_forcada_aviso)
		sfx("fenda")
		tremer_t = maxf(tremer_t, 0.35)
	# ondas
	if onda_atual < ondas.size() and pos.x >= ondas[onda_atual].x and vivos_total() <= 5:
		# teto de simultaneos (separacao + Galaxy A9): onda nova so
		# entra com ate 5 vivos; quem correu na frente limpa e ela vem
		disparar_onda(onda_atual)
		onda_atual += 1
	# portal so abre com a fase limpa (ondas + chefe + invocacoes);
	# com inimigo vivo segue selado e o objetivo conta quantos faltam
	verificar_abertura_portal()
	atualizar_objetivo_restantes()
	# portal aberto: entrar dispara o resultado antes de passar dele
	if portal_aberto and absf(pos.x - portal_x) < 92.0: # abertura estreita
		concluir_fase()
		return
	atualizar_inimigos(delta)
	if chefe.size() > 0:
		atualizar_chefe(delta)
		separar_inimigos(delta) # invocacao recem-nascida ja se afasta
		pos.x = resolver_colisao_portal_x(pos.x, pos.x)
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
		var ex_antes_up: float = e.x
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
		e.cd_teleporte = maxf(0.0, e.get("cd_teleporte", 0.0) - delta)
		var dx: float = pos.x - e.x
		var dl: float = pos.y - e.lane
		e.dir = int(signf(dx)) if dx != 0.0 else e.dir
		match e.estado:
			"teleporte":
				if e.t > 0.38:
					e.estado = "perseguir"; e.t = 0.0
			"dano":
				if e.t > 0.2:
					e.estado = "perseguir"; e.t = 0.0
			"preparar":
				if e.t >= d.prep:
					e.estado = "atacar"; e.t = 0.0
					executar_ataque_inimigo(e)
			"atacar":
				if d.tipo in ["investida", "salto", "mergulho", "lanca", "elite_palacio", "automato"]:
					e.x += e.vx * delta
					e.salto_h = sin(minf(e.t / 0.42, 1.0) * PI) * (95.0 if d.tipo == "salto" else (55.0 if d.tipo in ["investida", "mergulho"] else 0.0))
					if e.get("variante", "") != "pisao" and absf(e.x - pos.x) < 92.0 and absf(e.lane - pos.y) < 68.0:
						ferir_jogador(e.dano, e.x)
						e.estado = "recuperar"; e.t = 0.0; e.salto_h = 0.0; e.vx = 0.0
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
				# mago/temponauta encurralado some pela fenda antes de apanhar
				if e.tipo in ["mago_palacio", "temponauta"] and e.cd_teleporte <= 0.0 and absf(dx) < 270.0 and absf(dl) < 95.0:
					teleportar_mago(e)
					e.x = resolver_colisao_portal_x(e.x, ex_antes_up)
					continue
				var alvo_x := pos.x
				if d.tipo in ["atirador", "mago", "drone", "temponauta"]:
					# drone paira longe e recua rapido quando encurralado;
					# temponauta mantem distancia de arco (teleporta se colar)
					alvo_x = pos.x - e.dir * (560.0 if d.tipo == "drone" else 620.0)
					if usar_touch:
						alvo_x = clampf(alvo_x, camera_x + 400.0, camera_x + tela_e.x - 640.0)
				elif d.tipo == "automato":
					alvo_x = pos.x + e.lado * 150.0 # para na distancia da espada
				elif d.tipo == "lanca":
					alvo_x = pos.x + e.lado * 185.0 # para na distancia da lanca
				elif d.tipo != "fixo":
					alvo_x = pos.x + e.lado * 128.0
				var mx: float = alvo_x - e.x
				if d.tipo != "fixo" and absf(mx) > 14.0:
					e.x += signf(mx) * d.vel * delta
				if d.tipo != "fixo" and absf(dl) > 10.0:
					e.lane += signf(dl) * d.vel * 0.62 * delta
				e.lane = clampf(e.lane, 16.0, LANE_MAX)
				var tol_lane := 95.0 if d.tipo in ["atirador", "mago", "drone", "temponauta"] else (82.0 if d.tipo in ["lanca", "elite_palacio", "automato"] else 68.0)
				var no_alcance: bool = absf(dx) < d.alcance and absf(dl) < tol_lane
				if no_alcance and e.cd <= 0.0 and atacando < 2:
					e.estado = "preparar"; e.t = 0.0
					# variante decidida na telegrafia (quadro mostra qual vem)
					if e.tipo == "guarda_lanca":
						e.variante = "varrida" if absf(dx) < 165.0 else "estocada"
					elif e.tipo == "guarda_elite":
						e.variante = "investida" if absf(dx) > 255.0 else "corte"
					elif e.tipo == "automato":
						e.variante = "pisao" if absf(dx) < 175.0 else "corte_energia"
					elif e.tipo == "drone":
						e.variante = "sobrecarga" if absf(dx) < 330.0 else "plasma"
					elif e.tipo == "temponauta":
						e.variante = "flecha_tempo"
					atacando += 1
		e.x = resolver_colisao_portal_x(e.x, ex_antes_up)
		e.anim = e.get("anim", 0.0) + absf(e.x - ex_antes_up)
	separar_inimigos(delta)
	inimigos = inimigos.filter(func(e): return not e.morto or e.t < 0.55)

func executar_ataque_inimigo(e: Dictionary) -> void:
	var d: Dictionary = INIMIGOS[e.tipo]
	match d.tipo:
		"lanca":
			# estocada em linha avancando; varrida curta pune quem cola/rola
			e.vx = e.dir * (300.0 if e.get("variante", "") == "varrida" else 545.0)
			sfx("espada", 0.8)
			if e.get("variante", "") == "varrida" and absf(pos.x - e.x) < 205.0 and absf(pos.y - e.lane) < 88.0:
				ferir_jogador(e.dano * 0.9, e.x)
		"elite_palacio":
			if e.get("variante", "") == "investida":
				e.vx = e.dir * 770.0 # escudo na frente, superarmadura leve
				sfx("passo", 0.65)
			else:
				e.vx = e.dir * 210.0
				if absf(pos.x - e.x) < 245.0 and absf(pos.y - e.lane) < 92.0:
					ferir_jogador(e.dano, e.x)
				projeteis.append({"x": e.x + e.dir * 90.0, "lane": e.lane, "h": 24.0, "vx": e.dir * 500.0, "dano": e.dano * 0.7, "do_jogador": false, "plano": e.plano, "tipo": "onda", "t": 0.0})
				sfx("espada", 0.6)
		"automato":
			if e.get("variante", "") == "pisao":
				# pisao em area curta com cristais roxos, superarmadura leve
				e.vx = 0.0
				tremer_t = maxf(tremer_t, 0.32)
				sfx("explosao-pedra", 0.75)
				for i in 12:
					particulas.append({"x": e.x + randf_range(-120, 120), "lane": e.lane + randf_range(-30, 30), "h": randf_range(0, 60), "vx": randf_range(-90, 90), "vy": randf_range(-260, -90), "t": 0.0, "vida": 0.5, "cor": Color(0.72, 0.42, 1), "tam": randf_range(4, 9)})
				if absf(pos.x - e.x) < 228.0 and absf(pos.y - e.lane) < 100.0:
					ferir_jogador(e.dano * 1.15, e.x)
				for lado_p in [-1, 1]:
					projeteis.append({"x": e.x + lado_p * 110.0, "lane": e.lane, "h": 24.0, "vx": lado_p * 500.0, "dano": e.dano * 0.65, "do_jogador": false, "plano": e.plano, "tipo": "onda", "t": 0.0})
			else:
				e.vx = e.dir * 435.0 # corte de espada de energia avancando
				sfx("espada", 0.72)
		"drone":
			if e.get("variante", "") == "sobrecarga":
				# cone de sobrecarga roxo quando o Lior cola no drone
				sfx("fenda", 0.7)
				tremer_t = maxf(tremer_t, 0.2)
				for i in 14:
					particulas.append({"x": e.x + e.dir * randf_range(40, 230), "lane": e.lane + randf_range(-45, 45), "h": randf_range(60, 220), "vx": e.dir * randf_range(120, 320), "vy": randf_range(-70, 70), "t": 0.0, "vida": 0.4, "cor": Color(0.78, 0.45, 1), "tam": randf_range(4, 8)})
				if absf(pos.x - e.x) < 335.0 and absf(pos.y - e.lane) < 105.0:
					ferir_jogador(e.dano * 1.1, e.x)
			else:
				sfx("fenda", 1.55)
				projeteis.append({"x": e.x + e.dir * 65.0, "lane": e.lane, "h": 212.0, "vx": e.dir * 615.0, "dano": e.dano, "do_jogador": false, "plano": e.plano, "tipo": "plasma", "t": 0.0})
		"temponauta":
			# flecha de tempo azul telegrafada: desacelera 2s ao acertar
			sfx("flecha", 1.3)
			projeteis.append({"x": e.x + e.dir * 62.0, "lane": e.lane, "h": 215.0, "vx": e.dir * 635.0, "dano": e.dano, "do_jogador": false, "plano": e.plano, "tipo": "tempo", "t": 0.0})
		"mago":
			# projetil de luz ambar telegrafado (quadro de conjurar antes)
			sfx("fenda", 1.45)
			projeteis.append({"x": e.x + e.dir * 70.0, "lane": e.lane, "h": 205.0, "vx": e.dir * 565.0, "dano": e.dano, "do_jogador": false, "plano": e.plano, "tipo": "luz", "t": 0.0})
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
				if p.plano == plano_atual and absf(pos.x - p.x) < 105.0 and absf(pos.y - p.lane) < 72.0:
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
					quebra_guarda_atual = true
					ferir_inimigo(e, p.dano, signf(p.vx) * 210.0)
					quebra_guarda_atual = false
					registrar_combo()
					hitstop_t = maxf(hitstop_t, 0.04)
			if chefe.size() > 0 and not chefe.morto and absf(chefe.x - p.x) < 130.0 and absf(chefe.lane - p.lane) < 100.0 and not p.atingidos.has(chefe):
				p.atingidos.append(chefe)
				ferir_chefe(p.dano)
				registrar_combo()
		else:
			if absf(pos.x - p.x) < 62.0 and absf(pos.y - p.lane) < 66.0:
				var hp_antes_p := hp
				ferir_jogador(p.dano, p.x)
				if p.tipo == "tempo" and hp < hp_antes_p:
					lentidao_t = 2.0 # desacelera, sem travar os controles
					adicionar_numero({"x": pos.x, "lane": pos.y, "altura": 360.0, "texto": "TEMPO LENTO!", "t": 0.0, "cor": Color(0.5, 0.85, 1), "tam": 48})
					for i in 12:
						particulas.append({"x": pos.x + randf_range(-60, 60), "lane": pos.y, "h": randf_range(30, 240), "vx": randf_range(-50, 50), "vy": randf_range(-40, 40), "t": 0.0, "vida": 0.6, "cor": Color(0.45, 0.85, 1), "tam": randf_range(3, 7)})
				p.t = 99.0
	projeteis = projeteis.filter(func(p): return p.t < 2.6 and p.x > camera_x - 300.0 and p.x < camera_x + 2800.0)

func atualizar_chefe(delta: float) -> void:
	if chefe.morto:
		chefe.t += delta
		return
	var chefe_x_antes: float = chefe.x
	chefe.flash = maxf(0.0, chefe.flash - delta)
	chefe.t += delta
	chefe.cd = maxf(0.0, chefe.cd - delta)
	var dx: float = pos.x - chefe.x
	var dl: float = pos.y - chefe.lane
	chefe.dir = int(signf(dx)) if dx != 0.0 else chefe.dir
	var rapidez := (1.45 if chefe.tipo == "malakhor" else (1.4 if chefe.tipo == "rurik" else (1.38 if chefe.tipo == "guardiao" else 1.35))) if chefe.fase2 else 1.0
	match chefe.estado:
		"preparar":
			var prep_chefe := 0.62
			if chefe.tipo == "rurik":
				prep_chefe = [0.5, 0.72, 0.8][chefe.padrao] # combo, salto, chamado
			elif chefe.tipo == "guardiao":
				prep_chefe = [0.55, 0.75, 0.85][chefe.padrao] # estocada, salto, relogio
			if chefe.t >= prep_chefe / rapidez:
				chefe.estado = "atacar"; chefe.t = 0.0
				match chefe.padrao:
					0: # avanco / mergulho / alabarda / combo de 3 cortes do Rurik
						chefe.vx = chefe.dir * (840.0 if chefe.tipo == "gargula_ancia" else (560.0 if chefe.tipo == "malakhor" else (610.0 if chefe.tipo == "rurik" else (665.0 if chefe.tipo == "guardiao" else 690.0)))) * rapidez
						sfx("explosao-pedra", 0.7)
					1:
						if chefe.tipo == "malakhor":
							# succao da fenda: puxa o Lior e invoca pela fenda
							chefe.vx = 0.0
							if vivos_total() < 4: # teto igual Rurik/Guardiao, sem acumular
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
						else: # salto com onda (Rurik pousa mais longe)
							chefe.vx = chefe.dir * (545.0 if chefe.tipo == "rurik" else (575.0 if chefe.tipo == "guardiao" else 430.0))
							sfx("passo", 0.6)
					2: # invocacao (Malakhor orbes; Rurik guardas; Guardiao relogio)
						if chefe.tipo == "guardiao":
							chefe.vx = 0.0
							if chefe.fase2:
								# especial do relogio: pulso que inverte movimento e
								# direcao de ataque por 3s (pausa/pocao intactos)
								inversao_t = 3.0
								mostrar_aviso_prioritario("PULSO DE TEMPO! CONTROLES INVERTIDOS!")
								tremer_t = maxf(tremer_t, 0.4)
								for i in 22:
									var ang_p := TAU * i / 22.0
									particulas.append({"x": chefe.x + cos(ang_p) * 130.0, "lane": chefe.lane + sin(ang_p) * 40.0, "h": 240.0 + sin(ang_p) * 150.0, "vx": cos(ang_p) * 380.0, "vy": sin(ang_p) * 120.0, "t": 0.0, "vida": 0.65, "cor": Color(0.72, 0.45, 1), "tam": 7.0})
							if vivos_total() < 4:
								var plano_g := "cinzas" if plano_cinzas else "luz"
								var tipo_g: String = chefe.invoca2 if chefe.fase2 else chefe.invoca
								criar_inimigo(tipo_g, plano_g, x_spawn_seguro(chefe.x - 360.0), clampf(chefe.lane - 80.0, 25.0, LANE_MAX - 25.0))
								criar_inimigo(tipo_g, plano_g, x_spawn_seguro(chefe.x + 360.0), clampf(chefe.lane + 80.0, 25.0, LANE_MAX - 25.0))
								mostrar_aviso("O Guardião chama os vigias do relógio!" if not chefe.fase2 else "Autômatos atendem ao relógio!")
							sfx("fenda", 0.62)
						elif chefe.tipo == "rurik":
							if chefe.fase2:
								# corte de fenda roxo junto do chamado
								for i in 2:
									projeteis.append({"x": chefe.x + chefe.dir * 110.0, "lane": clampf(chefe.lane + (i * 2 - 1) * 55.0, 20.0, LANE_MAX - 10.0), "h": 200.0, "vx": chefe.dir * (540.0 + i * 110.0), "dano": chefe.onda, "do_jogador": false, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "fenda", "t": 0.0})
							if vivos_total() < 4:
								var plano_r := "cinzas" if plano_cinzas else "luz"
								criar_inimigo("guarda_lanca", plano_r, x_spawn_seguro(chefe.x - 340.0), clampf(chefe.lane - 75.0, 25.0, LANE_MAX - 25.0))
								criar_inimigo("guarda_lanca", plano_r, x_spawn_seguro(chefe.x + 340.0), clampf(chefe.lane + 75.0, 25.0, LANE_MAX - 25.0))
								mostrar_aviso("Rurik chama os guardas do trono!")
							sfx("porta", 0.9)
						elif chefe.tipo == "malakhor":
							for i in 3:
								projeteis.append({"x": chefe.x + chefe.dir * 110.0, "lane": clampf(chefe.lane + (i - 1) * 60.0, 20.0, LANE_MAX - 10.0), "h": 210.0 + i * 40.0, "vx": chefe.dir * (500.0 + i * 90.0), "dano": chefe.onda, "do_jogador": false, "plano": "cinzas" if plano_cinzas else "luz", "tipo": "fenda", "t": 0.0})
							sfx("fenda", 1.1)
						if chefe.tipo not in ["rurik", "guardiao"] and vivos_total() < 4:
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
			var alcance_contato := 245.0 if chefe.tipo == "malakhor" and chefe.padrao == 0 else (262.0 if chefe.tipo == "guardiao" and chefe.padrao == 0 else 165.0)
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
				chefe.x += signf(dx) * (168.0 if chefe.tipo == "gargula_ancia" else (150.0 if chefe.tipo == "rurik" else (138.0 if chefe.tipo == "malakhor" else (152.0 if chefe.tipo == "guardiao" else 118.0)))) * rapidez * delta
			if absf(dl) > 12.0:
				chefe.lane += signf(dl) * 82.0 * rapidez * delta
			if chefe.cd <= 0.0 and absf(dx) < 980.0:
				chefe.padrao = (chefe.padrao + 1) % 3
				chefe.estado = "preparar"; chefe.t = 0.0
	chefe.x = clampf(chefe.x, 300.0, minf(mundo_largura - 300.0, portal_x - 300.0))
	chefe.anim = chefe.get("anim", 0.0) + absf(chefe.x - chefe_x_antes)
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
	"fundo-palacio-salao-luz": [0.680, 0.920],
	"fundo-palacio-salao-cinzas": [0.680, 0.920],
	"fundo-palacio-trono-luz": [0.680, 0.920],
	"fundo-palacio-trono-cinzas": [0.680, 0.920],
	"fundo-futuro-luz": [0.735, 0.925],
	"fundo-futuro-cinzas": [0.735, 0.925],
	"fundo-extra-lanternas-luz": [0.795, 0.925],
	"fundo-extra-lanternas-cinzas": [0.795, 0.925],
	"fundo-extra-torre-luz": [0.86, 0.96],
	"fundo-extra-torre-cinzas": [0.86, 0.96],
	"fundo-extra-portao-luz": [0.73, 0.90],
	"fundo-extra-portao-cinzas": [0.73, 0.90],
	"fundo-extra-terraco-luz": [0.745, 0.895],
	"fundo-extra-terraco-cinzas": [0.745, 0.895],
	"fundo-extra-lago-luz": [0.855, 0.96],
	"fundo-extra-lago-cinzas": [0.855, 0.96],
	"fundo-extra-desfiladeiro-luz": [0.64, 0.875],
	"fundo-extra-desfiladeiro-cinzas": [0.64, 0.875],
	"fundo-extra-vila-luz": [0.795, 0.945],
	"fundo-extra-vila-cinzas": [0.795, 0.945],
	"fundo-extra-portais-luz": [0.73, 0.90],
	"fundo-extra-portais-cinzas": [0.73, 0.90],
	"fundo-extra-palacio-luz": [0.80, 0.935],
	"fundo-extra-palacio-cinzas": [0.80, 0.935],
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
	var imagem := tex("res://assets/ui/" + nome_fundo_atual() + "-hd.webp")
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
	# Fundo HD aprovado COMPLETO em cover na CanvasLayer -2 (ver
	# atualizar_camadas_shader): ceu, sol/lua, torre/cachoeira/porta
	# uma vez so, nitido em 2560px. Aqui so o veu roxo do chefe Cinzas.
	var cinzas := plano_cinzas and estado == "jogo"
	if cinzas and fase_id == 2 and atmosfera_forca > 0.01:
		# veu da arena da Vigilia nas Cinzas, agora indigo/abismo
		draw_rect(Rect2(Vector2.ZERO, Vector2(tela.x, tela.y * 0.55)), Color(0.09, 0.17, 0.37, 0.50 * atmosfera_forca))
		draw_rect(Rect2(Vector2(0, tela.y * 0.55), Vector2(tela.x, tela.y * 0.45)), Color(0.11, 0.20, 0.40, 0.34 * atmosfera_forca))

func hash01(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

func paleta_chao() -> Array:
	# [tras escuro, meio, frente claro, borda, detalhe] por ato, no
	# mesmo tom do fundo aprovado; Cinzas escurece e arroxeia
	var nome := nome_fundo_atual()
	var cores: Array
	if nome.contains("palacio"):
		# marmore claro + tapete vermelho; Cinzas arroxeia pelo bloco abaixo
		cores = [Color(0.62, 0.58, 0.52), Color(0.74, 0.70, 0.63), Color(0.86, 0.82, 0.74), Color(0.55, 0.16, 0.18), Color(0.45, 0.42, 0.48)]
	elif nome.contains("montanha") or nome.contains("extra-torre"):
		cores = [Color(0.60, 0.53, 0.40), Color(0.71, 0.64, 0.50), Color(0.82, 0.75, 0.61), Color(0.36, 0.64, 0.32), Color(0.54, 0.55, 0.57)]
	elif nome.contains("ruinas") or nome.contains("extra-terraco") or nome.contains("extra-portao"):
		cores = [Color(0.40, 0.40, 0.46), Color(0.51, 0.51, 0.57), Color(0.62, 0.62, 0.68), Color(0.33, 0.53, 0.30), Color(0.32, 0.32, 0.38)]
	elif nome.contains("lago"):
		cores = [Color(0.64, 0.55, 0.39), Color(0.75, 0.66, 0.48), Color(0.86, 0.77, 0.59), Color(0.38, 0.66, 0.36), Color(0.55, 0.80, 0.90)]
	elif nome.contains("deserto") or nome.contains("desfiladeiro"):
		cores = [Color(0.76, 0.53, 0.29), Color(0.87, 0.65, 0.38), Color(0.95, 0.76, 0.50), Color(0.97, 0.82, 0.57), Color(0.64, 0.42, 0.23)]
	elif nome.contains("futuro") or nome.contains("extra-portais"):
		# pedra cinza-azulada com circuitos: borda roxa, detalhe ciano
		cores = [Color(0.42, 0.44, 0.52), Color(0.54, 0.56, 0.64), Color(0.68, 0.69, 0.76), Color(0.55, 0.38, 0.85), Color(0.35, 0.80, 0.95)]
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
	# Chao novo 0.8.5 (padrao da previa do Fabricio): tile pintado
	# 2048px por bioma/plano na CanvasLayer -1, rolando pelo shader
	# amarrado a camera. Ver atualizar_camadas_shader. Nada a desenhar
	# aqui: personagens/HUD vem por cima na layer 0.
	pass

func desenhar_detalhe_ato(centro_base: Vector2, escala: float, variante: float, frente: bool) -> void:
	# arbusto/pedra/flor/junco/cacto conforme o ato, desenhado em codigo
	# com a paleta do chao: quebra o padrao do fundo sem regenera-lo,
	# esparso e baixo para nunca esconder pes, inimigo ou combate
	var cores := paleta_chao()
	var nome := nome_fundo_atual()
	var escuro: Color = cores[3].darkened(0.32 if frente else 0.18)
	var claro: Color = cores[3].lightened(0.18)
	if nome.contains("deserto") or nome.contains("ruinas") or nome.contains("chefe") or variante > 0.72:
		# pedra/rocha com musgo ou areia no topo
		var larg_r := 74.0 * escala
		var alt_r := 44.0 * escala
		draw_colored_polygon(PackedVector2Array([
			centro_base + Vector2(-larg_r * 0.5, 0), centro_base + Vector2(-larg_r * 0.34, -alt_r * 0.72),
			centro_base + Vector2(-larg_r * 0.05, -alt_r), centro_base + Vector2(larg_r * 0.36, -alt_r * 0.8),
			centro_base + Vector2(larg_r * 0.52, 0)]), cores[4].darkened(0.12 if frente else 0.0))
		elipse_chao(centro_base + Vector2(-larg_r * 0.12, -alt_r * 0.82), larg_r * 0.3, alt_r * 0.2, Color(escuro.r, escuro.g, escuro.b, 0.85))
		elipse_chao(centro_base + Vector2(larg_r * 0.2, -alt_r * 0.55), larg_r * 0.16, alt_r * 0.13, Color(claro.r, claro.g, claro.b, 0.7))
	elif nome.contains("lago"):
		# juncos com flor na margem
		for lamina in 7:
			var lx := centro_base.x + float(lamina - 3) * 11.0 * escala
			var alt_l := (52.0 + hash01(variante * 91.0 + lamina) * 34.0) * escala
			var inclina := (hash01(variante * 57.0 + lamina * 3.0) - 0.5) * 22.0 * escala
			draw_colored_polygon(PackedVector2Array([
				Vector2(lx - 4.5 * escala, centro_base.y), Vector2(lx + inclina, centro_base.y - alt_l),
				Vector2(lx + 4.5 * escala, centro_base.y)]), escuro if lamina % 2 == 0 else claro)
			if lamina in [1, 5]:
				draw_circle(Vector2(lx + inclina, centro_base.y - alt_l), 6.0 * escala, Color(0.95, 0.62, 0.72) if not plano_cinzas else Color(0.7, 0.52, 0.95))
	else:
		# arbusto redondo com flores (floresta/montanha)
		elipse_chao(centro_base + Vector2(0, -20.0 * escala), 58.0 * escala, 30.0 * escala, escuro)
		elipse_chao(centro_base + Vector2(-30.0 * escala, -13.0 * escala), 36.0 * escala, 21.0 * escala, escuro.lightened(0.1))
		elipse_chao(centro_base + Vector2(31.0 * escala, -14.0 * escala), 34.0 * escala, 20.0 * escala, escuro.lightened(0.16))
		elipse_chao(centro_base + Vector2(-12.0 * escala, -34.0 * escala), 30.0 * escala, 16.0 * escala, Color(claro.r, claro.g, claro.b, 0.9))
		for flor in 4:
			var fx := centro_base.x + (hash01(variante * 131.0 + flor * 17.0) - 0.5) * 86.0 * escala
			var fy := centro_base.y - (18.0 + hash01(variante * 71.0 + flor * 29.0) * 26.0) * escala
			draw_circle(Vector2(fx, fy), 4.6 * escala, Color(1, 0.78, 0.45) if flor % 2 == 0 else Color(0.96, 0.6, 0.72))

func desenhar_detalhes_meio(tela: Vector2) -> void:
	# detalhes atras da faixa de combate, ancorados no mundo em
	# espacamento irregular: o fundo aprovado nao repete em padrao
	if fase_id < 0 or estado != "jogo":
		return
	var passo := 470.0
	var primeiro := int(floor(camera_x / passo)) - 1
	for i in range(primeiro, primeiro + int(tela.x / passo) + 3):
		var h := hash01(float(i * 23 + fase_id * 101))
		if h < 0.34:
			continue # esparso de verdade
		var wx := float(i) * passo + h * 260.0
		if absf(wx - portal_x) < 330.0:
			continue # nunca encosta no portal
		var base_y := tela_y(6.0, tela) + 8.0
		desenhar_detalhe_ato(Vector2(wx - camera_x, base_y), 0.82 + h * 0.4, h, false)

func desenhar_primeiro_plano(tela: Vector2) -> void:
	# primeiro plano rolando mais rapido que o mundo (parallax 1.16):
	# arbustos/pedras baixos na borda de baixo, sem cobrir pes/combate
	if fase_id < 0 or estado != "jogo":
		return
	var passo := 560.0
	var cam_frente := camera_x * 1.16
	var primeiro := int(floor(cam_frente / passo)) - 1
	for i in range(primeiro, primeiro + int(tela.x / passo) + 3):
		var h := hash01(float(i * 31 + 7 + fase_id * 57))
		if h < 0.58:
			continue
		var sx := float(i) * passo + h * 300.0 - cam_frente
		desenhar_detalhe_ato(Vector2(sx, tela.y + 16.0), 0.95 + h * 0.45, h, true)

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
		if h < 0.34:
			var altura_tufo := 20.0 + h * 24.0
			var cor_tufo: Color = cores[3].darkened(0.18)
			for lamina in 5:
				var lx := bx + float(lamina - 2) * 9.0
				var inclina := (hash01(float(i * 17 + lamina)) - 0.5) * 16.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(lx - 6.0, tela.y + 2.0), Vector2(lx + inclina, tela.y - altura_tufo), Vector2(lx + 6.0, tela.y + 2.0)]), cor_tufo)
		elif h < 0.46:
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

func desenhar_indicador_portal(tela: Vector2, sx: float, aberto: bool) -> void:
	# SO quando o portal esta fora da vista (ou atras dos botoes):
	# placa de madeira na zona segura + seta pulsante apontando pra ele.
	# Com o portal na tela nao ha placa flutuante nas arvores.
	var rotulo_final := "PORTAL ABERTO" if aberto else "PORTAL SELADO"
	var larg_p := fonte.get_string_size(rotulo_final, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 108.0
	var dir_seta := 1.0 if sx > tela.x / 2.0 else -1.0
	var rxp := tela.x - 700.0 - larg_p / 2.0 if dir_seta > 0.0 else 350.0 + larg_p / 2.0
	var yp := tela_y(PORTAL_LANE, tela) - 452.0
	var pulso_i := 0.5 + 0.5 * sin(tempo * 5.2)
	var rect_p := Rect2(rxp - larg_p / 2.0, yp, larg_p, 58)
	draw_texture_rect(tex("res://assets/ui/placa-menu-sel.png" if aberto else "res://assets/ui/placa-menu.png"), rect_p, false)
	draw_rect(rect_p, Color(1, 0.82, 0.42, 0.55 + 0.45 * pulso_i), false, 3.0)
	desenhar_estrela_bussola(Vector2(rxp - larg_p / 2.0 + 36, yp + 29), 20.0 + pulso_i * 3.0, Color(1, 0.8, 0.4) if aberto else Color(0.62, 0.6, 0.7), Color(0.72, 0.45, 1) if plano_cinzas else Color(1, 0.62, 0.3))
	desenhar_texto(rotulo_final, Vector2(rxp + 24, yp + 41), 32, Color(1, 0.93, 0.72) if aberto else Color(0.9, 0.87, 0.92))
	var ax := rxp + dir_seta * (larg_p / 2.0 + 14.0 + pulso_i * 14.0)
	draw_colored_polygon(PackedVector2Array([Vector2(ax + dir_seta * 38, yp + 29), Vector2(ax, yp + 7), Vector2(ax, yp + 51)]), Color(1, 0.85, 0.5, 0.75 + 0.25 * pulso_i))

func alpha_portal_zona(tela: Vector2, sx: float) -> float:
	# 0.9.6 (video Defesa): portal atras dos botoes/joystick clareia;
	# no meio da tela fica inteiro. Controles desenhados depois, opacos.
	return 0.42 if usar_touch and (sx > tela.x - 700.0 or sx < 360.0) else 1.0 # parede vai ate sx+272

func desenhar_portal(tela: Vector2, wx: float, aberto: bool, rotulo: String) -> void:
	# Portal FRONTAL fino da arte do Fabricio (0.9.8): arco de pedra
	# colado no final da fase, centro em portal_x, SEM correntes/cadeado,
	# sem escadinha, sem sombra. Fechado luz PRETA, Luz runas douradas,
	# Cinzas vortice roxo vivo. Sem placa.
	var sx := tela_x(wx)
	var base := tela_y(PORTAL_LANE, tela)
	if portal_fora_da_vista(tela):
		desenhar_indicador_portal(tela, sx, aberto)
		return
	var cinzas := plano_cinzas
	var pulso := 0.72 + 0.28 * sin(tempo * 3.6)
	var cor_vortice := Color(0.72, 0.45, 1) if cinzas else Color(1, 0.68, 0.3)
	var cor_clara := Color(0.88, 0.72, 1) if cinzas else Color(1, 0.9, 0.58)
	# tamanho: bem mais alto que o Lior (276), base dos degraus no chao
	var alt_portal := PORTAL_ALT
	# atras da zona dos botoes da direita (ou do joystick): portal
	# clareia e os controles, desenhados depois, ficam opacos por cima
	var alpha_portal := alpha_portal_zona(tela, sx)
	var tex_fechado: Texture2D = tex("res://assets/ui/portal-frontal-fechado.png")
	var larg_portal := alt_portal * float(tex_fechado.get_width()) / float(tex_fechado.get_height())
	var rect_portal := Rect2(sx - larg_portal * PORTAL_ABERTURA_FRAC, base + 6.0 - alt_portal, larg_portal, alt_portal) # base direto no chao
	# 0.9.8: SEM sombra/brilho sob o portal (pedido dele: nao flutuar)
	var tex_aberto: Texture2D = tex("res://assets/ui/portal-frontal-aberto-cinzas.png" if cinzas else "res://assets/ui/portal-frontal-aberto-luz.png")
	if not aberto:
		draw_texture_rect(tex_fechado, rect_portal, false, Color(1, 1, 1, alpha_portal))
	elif portal_abertura_t >= 0.0:
		# abertura: fechado treme e some sobre a arte aberta acendendo
		# (correntes quebrando), fragmentos voando da abertura estreita
		var p := clampf(portal_abertura_t / 1.15, 0.0, 1.0)
		var tremor := (1.0 - p) * 5.0
		var rect_treme := Rect2(rect_portal.position + Vector2(sin(tempo * 70.0) * tremor, 0), rect_portal.size)
		var centro_cam := Vector2(sx, base - 268.0)
		var giro_cam := sin(p * PI) * 0.045
		var esc_cam := 1.0 + sin(p * PI) * 0.035
		draw_set_transform(centro_cam, giro_cam, Vector2(esc_cam, esc_cam))
		draw_texture_rect(tex_aberto, Rect2(rect_portal.position - centro_cam, rect_portal.size), false, Color(1, 1, 1, clampf(p * 1.9, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_texture_rect(tex_fechado, rect_treme, false, Color(1.25, 1.15, 1.3, clampf(1.0 - p * 1.7, 0.0, 1.0)))
		# fragmentos das correntes voando
		for i in 18:
			var sem := pseudo(i * 41 + 7)
			var ang_f := sem * TAU
			var dist_f := p * (120.0 + sem * 260.0)
			var pt_f := Vector2(sx, base - 268.0) + Vector2(cos(ang_f) * dist_f, sin(ang_f) * dist_f * 0.8 + p * p * 190.0)
			draw_arc(pt_f, 9.0, ang_f, ang_f + 4.2, 10, Color(0.78, 0.76, 0.84, (1.0 - p) * 0.95), 4.5)
		# efeito da bussola expandindo + anel de clarão
		var quadro_ab := clampi(1 + int(p * 12.0), 1, 12)
		var tam_ab := 240.0 + p * 240.0
		var centro_ab := Vector2(sx, base - 268.0)
		draw_texture_rect(tex("res://assets/efeitos/fenda-%d.webp" % quadro_ab), Rect2(centro_ab - Vector2(tam_ab, tam_ab) / 2.0, Vector2(tam_ab, tam_ab)), false, Color(1.3, 1.05, 1.5, sin(p * PI) * 0.8) if cinzas else Color(2.1, 1.15, 0.3, sin(p * PI) * 0.8))
		draw_arc(centro_ab, 70.0 + p * 300.0, 0, TAU, 56, Color(cor_clara.r, cor_clara.g, cor_clara.b, (1.0 - p) * 0.75), 7.0)
	else:
		draw_texture_rect(tex_aberto, rect_portal, false, Color(0.96 + 0.1 * pulso, 0.96 + 0.08 * pulso, 0.98 + 0.06 * pulso, alpha_portal))
	if aberto:
		# aneis e particulas girando sobre o vortice dele, sem cobrir a arte
		var centro_v := Vector2(sx, base - 268.0)
		var rx_v := larg_portal * 0.30 # abertura do arco
		var ry_v := alt_portal * 0.34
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
			var py := base - 50.0 - ciclo * 430.0
			var px2 := sx + cos(ciclo * 5.2 + semente * 40.0) * (16.0 + rx_v * 0.75 * (1.0 - ciclo))
			draw_circle(Vector2(px2, py), 2.5 + 4.0 * (1.0 - ciclo), Color(cor_clara.r, cor_clara.g, cor_clara.b, sin(ciclo * PI) * 0.9))
	if usar_touch and (sx > tela.x - 700.0 or sx < 360.0):
		# atras dos controles (aberto OU selado): indicador coerente
		# aponta pra ele; sem placa flutuante com portal visivel no meio
		desenhar_indicador_portal(tela, sx, aberto)

func desenhar_entidades(tela: Vector2) -> void:
	var fila: Array = []
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for e in inimigos:
		if e.plano == plano_atual:
			fila.append({"lane": e.lane, "tipo": "inimigo", "d": e})
	if chefe.size() > 0:
		fila.append({"lane": chefe.lane, "tipo": "chefe", "d": chefe})
	# portal na fila pela lane da base: quem esta abaixo da base (frente)
	# desenha na frente do arco, quem esta acima fica atras das pedras
	# sem sumir inteiro; colisao impede atravessar o footprint selado
	fila.append({"lane": PORTAL_LANE, "tipo": "portal", "d": {}})
	# entrando no portal: desenhado depois do arco, nunca atras da pedra
	fila.append({"lane": 999.0 if portal_transicao_t >= 0.0 else pos.y, "tipo": "jogador", "d": {}})
	fila.sort_custom(func(a, b): return a.lane < b.lane)
	for item in fila:
		match item.tipo:
			"inimigo": desenhar_inimigo(item.d, tela)
			"chefe": desenhar_chefe(tela)
			"portal": desenhar_portal(tela, portal_x, portal_aberto, "PORTAL" if portal_aberto else "PORTAL FECHADO")
			"jogador": desenhar_jogador(tela)
	# projeteis
	# setas na borda: inimigo fora da vista nunca nasce escondido atras dos controles
	for e in inimigos:
		if e.morto:
			continue
		var sx_e := tela_x(e.x)
		if e.plano != plano_atual:
			# restante do outro plano com a fase aguardando limpeza:
			# estrela da bussola marca onde ele esta (sem softlock)
			if aguardando_limpeza():
				var mx := clampf(sx_e, 76.0, tela.x - 76.0)
				var my := tela.y * 0.52
				var pulso_m := 1.0 + sin(tempo * 5.2) * 0.14
				draw_circle(Vector2(mx, my), 36.0 * pulso_m, Color(0.1, 0.06, 0.16, 0.85))
				desenhar_estrela_bussola(Vector2(mx, my), 27.0 * pulso_m,
					Color(0.78, 0.55, 1) if e.plano == "cinzas" else Color(1, 0.82, 0.42),
					Color(0.72, 0.45, 1) if e.plano == "cinzas" else Color(1, 0.62, 0.3))
			continue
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
			"luz":
				draw_circle(sp - Vector2(signf(p.vx) * 34.0, 0), 17, Color(1, 0.78, 0.35, 0.35))
				draw_circle(sp, 27, Color(1, 0.8, 0.38, 0.45))
				draw_circle(sp, 16, Color(1, 0.88, 0.5))
				draw_circle(sp, 8, Color(1, 0.98, 0.88))
			"pedra":
				draw_circle(sp, 27, Color(0.42, 0.4, 0.46))
				draw_circle(sp + Vector2(-8, -9), 13, Color(0.62, 0.6, 0.66))
				draw_arc(sp, 27, 0, TAU, 24, Color(0.22, 0.2, 0.26), 4.0)
			"onda":
				draw_circle(sp, 30, Color(0.85, 0.7, 0.5, 0.5))
				draw_arc(sp, 34, PI, TAU, 20, Color(0.95, 0.85, 0.6), 7.0)
			"plasma": # disparo roxo do drone, com rastro
				draw_circle(sp - Vector2(signf(p.vx) * 42.0, 0), 15, Color(0.72, 0.4, 1, 0.35))
				draw_circle(sp - Vector2(signf(p.vx) * 22.0, 0), 20, Color(0.72, 0.4, 1, 0.45))
				draw_circle(sp, 27, Color(0.66, 0.36, 1, 0.55))
				draw_circle(sp, 17, Color(0.82, 0.52, 1))
				draw_circle(sp, 8, Color(1, 0.94, 1))
			"tempo": # flecha azul com anel de relogio: desacelera ao acertar
				draw_circle(sp - Vector2(signf(p.vx) * 38.0, 0), 13, Color(0.4, 0.8, 1, 0.35))
				draw_arc(sp, 24, 0, TAU, 28, Color(0.55, 0.88, 1, 0.95), 5.0)
				draw_line(sp, sp + Vector2(0, -17), Color(0.75, 0.95, 1), 4.5)
				draw_line(sp, sp + Vector2(signf(p.vx) * 13.0, 5), Color(0.75, 0.95, 1), 4.5)
				draw_circle(sp, 7, Color(0.9, 0.98, 1))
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
	for n in numeros:
		var a: float = 1.0 - n.t / 0.85
		var np := Vector2(tela_x(n.x) + n.get("dx", 0.0), tela_y(n.lane, tela) - n.altura - 34.0 - n.t * 84.0 + n.get("dy", 0.0))
		np.x = clampf(np.x, 130.0, tela.x - 130.0)
		var tam_n: int = n.get("tam", 56)
		for desloc_n in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
			desenhar_texto(n.texto, np + desloc_n, tam_n, Color(0.05, 0.03, 0.1, a))
		desenhar_texto(n.texto, np, tam_n, Color(n.cor.r, n.cor.g, n.cor.b, a))

func desenhar_jogador(tela: Vector2) -> void:
	var base := Vector2(tela_x(pos.x), tela_y(pos.y, tela))
	var esc_p := escala_profundidade(pos.y)
	# bob do corpo por tempo do ciclo: baixo no contato, alto na
	# passagem/elevacao; sombra encolhe e clareia quando ele sobe
	var bob := 0.0
	var correndo := absf(vel.x) > 320.0
	if andando and ataque_t < 0.0 and habilidade_t < 0.0 and rolar_t < 0.0 and queda_t < 0.0 and morte_t < 0.0 and dano_flash_t <= 0.0:
		if correndo:
			bob = [0.0, 4.0, 7.0, 4.0, 0.0, 5.0][int(anim_t / 52.0) % 6]
		else:
			bob = [0.0, 2.0, 3.0, 3.0, 2.0, 4.0, 3.0, 2.0, 0.0, 1.0, 2.0, 3.0][int(anim_t / 19.0) % 12]
	var entrada_p := -1.0
	if portal_transicao_t >= 0.0:
		entrada_p = clampf(portal_transicao_t / 0.85, 0.0, 1.0)
		var suave_e := entrada_p * entrada_p * (3.0 - 2.0 * entrada_p)
		base.y -= 252.0 * suave_e # pes sobem ate o centro da abertura estreita
		sombra(Vector2(base.x, tela_y(PORTAL_LANE, tela) + 3), 124.0 * esc_p * (1.0 - suave_e * 0.7), 0.42 * (1.0 - suave_e))
	else:
		sombra(base + Vector2(0, 3), 168.0 * esc_p * (1.0 - bob * 0.014), 0.42 - bob * 0.016)
	base.y -= bob * esc_p
	if entrada_p < 0.0 and invencivel_t > 0.0 and invencivel_t < 2.0 and rolar_t < 0.0 and dano_flash_t <= 0.0 and int(tempo * 18.0) % 2 == 0:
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
		# PES (0.8.4): ciclos casados com a DISTANCIA (passo = distancia,
		# sem deslizar). Andar = 12 tempos (6 poses dele + 6 intermediarios
		# de perna entre elas, pose 6 corrigida com espada 6b), um tempo a
		# cada 19px = ciclo de 228px. Correr = 6 tempos (3 poses + 3
		# intermediarios), um a cada 52px = ciclo de 312px com suspensao.
		# Contato, passagem e elevacao da bota bem distintos nos dois lados.
		if correndo:
			var ciclo_correr := ["1", "m1", "2", "m2", "3", "m3"]
			caminho = "res://assets/personagens/lior-correr" + lado + "-" + ciclo_correr[int(anim_t / 52.0) % 6] + ".webp"
		else:
			var ciclo_andar := ["1", "m1", "2", "m2", "3", "m3", "4", "m4", "5", "m5", "6b", "m6"]
			caminho = "res://assets/personagens/lior-andar" + lado + "-" + ciclo_andar[int(anim_t / 19.0) % 12] + ".webp"
	else:
		# parado: pes plantados, respiro leve so no tronco (altura),
		# sem deslizar nem flutuar
		caminho = "res://assets/personagens/lior-andar" + lado + "-3.webp"
		altura *= 1.0 + sin(tempo * 2.2) * 0.008
	var inclinacao := clampf(vel.x / 465.0, -1.0, 1.0) * 0.075 if andando else 0.0
	if entrada_p >= 0.0:
		# encolhe e desvanece PARA DENTRO do vortice, sempre visivel
		# na frente do arco ate sumir no centro
		altura *= lerpf(1.0, 0.34, entrada_p * entrada_p)
		cor.a = clampf(1.0 - maxf(0.0, entrada_p - 0.45) / 0.55, 0.0, 1.0)
		inclinacao = 0.0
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
	if e.tipo in ["geleia", "geleia_neon"] and not e.morto:
		# geleia pula de verdade: sobe, achata ao pousar, sombra acompanha
		var fase_salto := fposmod(tempo * 2.6 + e.x * 0.013, 1.0)
		salto_bob = sin(fase_salto * PI) * 30.0
		squash = 1.0 + cos(fase_salto * TAU) * 0.13
	var voo := 0.0
	if e.tipo in ["gargula", "fogo", "aparicao", "drone"] and not e.morto:
		voo = {"gargula": 78.0, "fogo": 96.0, "aparicao": 58.0, "drone": 122.0}[e.tipo] + sin(tempo * 3.4 + e.x * 0.02) * 9.0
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
	if e.tipo == "geleia" and e.flash <= 0.0:
		# mesma slime redonda: verde na Luz (original), roxa translucida
		# nas Cinzas, dourada suave no palacio (fonte/jardim dos vitrais)
		if e.plano == "cinzas":
			cor = Color(1.45, 0.42, 2.1, cor.a) # roxa translucida de verdade
		elif ato_da_fase(fase_id) == 4:
			cor = Color(2.4, 1.35, 0.42, cor.a) # dourada so no palacio (Ato 5 + Escadaria Real); extras dos outros atos verde/roxa
	if e.morto:
		cor.a = clampf(1.0 - e.t / 0.55, 0.0, 1.0)
	var altura: float = d.altura * esc_e / squash
	if e.estado == "preparar":
		altura *= 0.94 # agacha preparando
	var caminho := ""
	if e.tipo in ["geleia", "saqueador", "arqueiro", "lobo", "planta", "aparicao", "fogo", "gargula", "escaravelho", "pedra", "guarda_lanca", "guarda_elite", "mago_palacio", "automato", "drone", "temponauta", "geleia_neon"]:
		# folhas toon novas, mesmo estilo do Lior: mover/atacar/dano/morte
		altura = {"geleia": 172.0, "saqueador": 288.0, "arqueiro": 274.0, "lobo": 186.0, "planta": 276.0, "aparicao": 264.0, "fogo": 168.0, "gargula": 330.0, "escaravelho": 150.0, "pedra": 344.0, "guarda_lanca": 384.0, "guarda_elite": 452.0, "mago_palacio": 344.0, "automato": 400.0, "drone": 215.0, "temponauta": 332.0, "geleia_neon": 172.0}[e.tipo] * esc_e / squash
		var prefixo_e: String = {"pedra": "pedra-gigante", "guarda_lanca": "guarda-lanca", "guarda_elite": "guarda-elite", "mago_palacio": "mago-palacio", "geleia_neon": "geleia-neon"}.get(e.tipo, e.tipo)
		var qt := 1
		var caminho_ciclo := ""
		if e.morto:
			qt = 11 if e.t < 0.28 else 12
			if e.tipo == "guarda_lanca":
				qt = 8 if e.t < 0.28 else 9 # caindo -> caido com escudo
			elif e.tipo == "mago_palacio":
				qt = 11 if e.t < 0.28 else 12 # dissipando -> caido
			elif e.tipo in ["automato", "drone", "temponauta"]:
				qt = 9 if e.t < 0.28 else 10 # caido -> desmontado/destroco/deitado
		elif e.estado == "teleporte":
			qt = 12 if e.tipo == "temponauta" else (6 if e.t < 0.19 else 7) # engrenagens azuis / portal roxo
		elif e.estado == "perseguir" and e.tipo in ["guarda_lanca", "guarda_elite", "mago_palacio", "automato", "temponauta"]:
			# andar pela distancia: passo, passo, guarda, passo (pes no chao)
			var ciclo_palacio := ["2", "3", "1", "3"]
			caminho_ciclo = "res://assets/inimigos/toon-" + prefixo_e + "-" + ciclo_palacio[int(e.get("anim", 0.0) / 38.0) % 4] + ".webp"
		elif e.estado == "perseguir" and e.tipo in ["saqueador", "arqueiro", "lobo", "pedra"]:
			# 6 tempos de passo (2,m1,3,m2,4,m3) pela distancia andada:
			# contato/passagem/elevacao sem deslizar; lobo galopa no 4
			var passo_px := 44.0 if e.tipo == "lobo" else (40.0 if e.tipo == "pedra" else 34.0)
			var ciclo_e := ["2", "m1", "3", "m2", "4", "m3"]
			caminho_ciclo = "res://assets/inimigos/toon-" + prefixo_e + "-" + ciclo_e[int(e.get("anim", 0.0) / passo_px) % 6] + ".webp"
		elif e.estado == "perseguir":
			qt = [2, 3, 4, 3][int(tempo * 7.0 + e.x * 0.01) % 4]
			if e.tipo == "planta":
				qt = [1, 2, 1, 3][int(tempo * 2.2 + e.x * 0.01) % 4]
		elif e.estado == "preparar":
			qt = 5
			altura *= 0.97
			if e.tipo == "automato":
				qt = 11 if e.get("variante", "") == "pisao" else 5 # nucleo aceso ou espada alta
			elif e.tipo == "drone":
				qt = 11 if e.get("variante", "") == "sobrecarga" else 5 # sobrecarga ou olho carregando
			elif e.tipo == "guarda_lanca":
				qt = 12 if e.get("variante", "") == "varrida" else 4 # agacha ou recua a lanca
			elif e.tipo == "guarda_elite":
				qt = 7 if e.get("variante", "") == "investida" else 4 # escudo a frente ou espada alta
			elif e.tipo == "mago_palacio":
				qt = 4 # conjurando, cristal aceso
		elif e.estado == "atacar":
			qt = 7 if e.tipo == "saqueador" else 6
			if e.tipo == "automato":
				qt = 12 if e.get("variante", "") == "pisao" else 6 # cristais do pisao ou corte
			elif e.tipo == "drone":
				qt = 12 if e.get("variante", "") == "sobrecarga" else 6 # cone ou disparo
			elif e.tipo == "guarda_lanca":
				qt = 6 if e.get("variante", "") == "varrida" else 5
			elif e.tipo == "guarda_elite":
				qt = 6 if e.get("variante", "") == "investida" else 5
			elif e.tipo == "mago_palacio":
				qt = 5
		elif e.estado == "dano":
			qt = 9
			if e.tipo in ["automato", "drone", "temponauta"]:
				qt = 7
			elif e.tipo == "guarda_lanca":
				qt = 7
			elif e.tipo == "guarda_elite":
				qt = 8
		elif e.estado == "recuperar" and e.tipo in ["guarda_lanca", "guarda_elite", "mago_palacio", "automato", "drone", "temponauta"]:
			qt = {"guarda_lanca": 10, "guarda_elite": 7, "mago_palacio": 8, "automato": 1, "drone": 1, "temponauta": 1}[e.tipo]
		elif e.estado == "recuo":
			qt = 8
		caminho = caminho_ciclo if caminho_ciclo != "" else "res://assets/inimigos/toon-" + prefixo_e + "-%d.webp" % qt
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
	if e.tipo in ["gargula", "pedra", "guarda_elite", "automato"] and not e.morto:
		var nivel_e := 2 + maxi(0, fase_id)
		# 0.9.6: nomes de elite em multidao ganham faixa propria por
		# proximidade (video: "Automato Nv.27" um em cima do outro)
		var faixa_nome := 0
		for o in inimigos:
			if not o.morto and o.plano == e.plano and o.tipo in ["gargula", "pedra", "guarda_elite", "automato"] and absf(o.x - e.x) < 760.0 and absf(o.lane - e.lane) < 260.0 and (o.x < e.x - 1.0 or (absf(o.x - e.x) <= 1.0 and o.lane < e.lane - 1.0)):
				faixa_nome += 1
		if faixa_nome == 0: # so o primeiro do grupo: nome nao empilha
			desenhar_texto(d.nome + "  Nv." + str(nivel_e), Vector2(rotulo_x, base.y - altura - 52), 30, Color(1, 0.88, 0.62))
	if e.estado == "preparar":
		desenhar_texto("!", Vector2(rotulo_x, base.y - altura - 26), 52, Color(1, 0.45, 0.35))
	if not e.morto and e.hp < e.hp_max:
		var larg := 156.0
		var barra_x := clampf(base.x, 92.0, tela.x - 92.0)
		var r := Rect2(barra_x - larg / 2.0, base.y - altura - 34, larg, 17)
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
	if chefe.tipo == "rurik":
		# folha do capitao: andar pela distancia, combo 4-5-6, salto 7-8,
		# chamado 9, bloqueio 10, dano 11, ajoelhado derrotado 12.
		# Maior que o elite (~1,3x o Lior), como autorizado.
		var qr := 1
		if chefe.morto:
			qr = 12
		elif chefe.estado == "preparar":
			qr = [4, 7, 9][chefe.padrao]
			if chefe.padrao == 1:
				# zona de pouso telegrafada no chao
				var pouso := Vector2(base.x + chefe.dir * 300.0, tela_y(chefe.lane, tela) + 6.0)
				var pts_pouso := PackedVector2Array()
				for j in 25:
					var a_pouso := TAU * j / 24.0
					pts_pouso.append(pouso + Vector2(cos(a_pouso) * 150.0, sin(a_pouso) * 30.0))
				draw_colored_polygon(pts_pouso, Color(1, 0.3, 0.25, 0.20 + 0.10 * sin(tempo * 14.0)))
				draw_polyline(pts_pouso, Color(1, 0.5, 0.4, 0.8), 3.5)
		elif chefe.estado == "atacar":
			if chefe.padrao == 0:
				qr = 4 if chefe.t < 0.24 else (5 if chefe.t < 0.48 else 6) # 3 cortes avancando
			elif chefe.padrao == 1:
				qr = 7 if chefe.t < 0.42 else 8 # salto -> pouso agachado
			else:
				qr = 9
		elif chefe.estado == "recuperar":
			qr = 10 # escudo a frente entre padroes
		elif chefe.flash > 0.0:
			qr = 11
		else:
			var ciclo_r := ["2", "3", "1", "3"]
			desenhar_sprite("res://assets/inimigos/toon-rurik-" + ciclo_r[int(chefe.get("anim", 0.0) / 42.0) % 4] + ".webp", base, alt_chefe * 1.14, cor, chefe.dir < 0)
			qr = -1
		if qr >= 0:
			desenhar_sprite("res://assets/inimigos/toon-rurik-%d.webp" % qr, base, alt_chefe * 1.14, cor, chefe.dir < 0)
		if chefe.estado == "atacar" and chefe.padrao == 0:
			# arco do corte acompanhando cada golpe do combo
			var centro_r := base + Vector2(chefe.dir * 130.0, -215.0)
			draw_arc(centro_r, 175.0, -1.2 if chefe.dir > 0 else PI - 0.5, 0.5 if chefe.dir > 0 else PI + 1.2, 24, Color(0.85, 0.95, 1, 0.4), 9.0)
	elif chefe.tipo == "guardiao":
		# folha do Guardiao: andar pela distancia, estocada 5-6 com rastro,
		# salto 12 com zona de pouso, relogio/pulso 11, dano 7, derrotado
		# ajoelhado 9-10. Maior que o Rurik (~1,35x o Lior). Fase 2 = Cinzas.
		var forma_g := "cinzas" if chefe.fase2 else "luz"
		var qg := 1
		if chefe.morto:
			qg = 9 if chefe.t < 0.7 else 10
		elif chefe.estado == "preparar":
			qg = [5, 1, 11][chefe.padrao]
			if chefe.padrao == 1:
				var pouso_g := Vector2(base.x + chefe.dir * 315.0, tela_y(chefe.lane, tela) + 6.0)
				var pts_g := PackedVector2Array()
				for j in 25:
					var a_g := TAU * j / 24.0
					pts_g.append(pouso_g + Vector2(cos(a_g) * 165.0, sin(a_g) * 32.0))
				draw_colored_polygon(pts_g, Color(0.72, 0.4, 1, 0.20 + 0.10 * sin(tempo * 14.0)))
				draw_polyline(pts_g, Color(0.82, 0.55, 1, 0.85), 3.5)
			elif chefe.padrao == 2:
				# anel do relogio carregando o pulso/chamado
				var centro_g := base + Vector2(0, -330)
				for i in 3:
					draw_arc(centro_g, 90.0 + i * 55.0 + fposmod(tempo * 220.0, 55.0), 0, TAU, 44, Color(0.72, 0.45, 1, 0.42 - i * 0.11), 6.0)
				if chefe.fase2:
					desenhar_texto("PULSO DE TEMPO!", Vector2(clampf(base.x, 300.0, tela.x - 700.0 if usar_touch else tela.x - 300.0), base.y - alt_chefe * 1.14 - 78), 40, Color(0.85, 0.62, 1))
		elif chefe.estado == "atacar":
			if chefe.padrao == 0:
				qg = 6
				# rastro roxo da lanca-ponteiro na estocada
				for i in 4:
					var rx: float = base.x - chefe.dir * (60.0 + i * 85.0)
					draw_line(Vector2(rx, base.y - 300 + i * 14), Vector2(rx + chefe.dir * 150.0, base.y - 312 + i * 14), Color(0.78, 0.5, 1, 0.5 - i * 0.11), 9.0 - i * 1.6)
			elif chefe.padrao == 1:
				qg = 12 if chefe.t < 0.42 else 8 # salto de lanca -> pouso
			else:
				qg = 11
		elif chefe.estado == "recuperar":
			qg = 1
		elif chefe.flash > 0.0:
			qg = 7
		else:
			var ciclo_g := ["2", "3", "1", "3"]
			desenhar_sprite("res://assets/inimigos/toon-guardiao-" + forma_g + "-" + ciclo_g[int(chefe.get("anim", 0.0) / 44.0) % 4] + ".webp", base, alt_chefe * 1.14, cor, chefe.dir < 0)
			qg = -1
		if qg >= 0:
			desenhar_sprite("res://assets/inimigos/toon-guardiao-" + forma_g + "-%d.webp" % qg, base, alt_chefe * 1.14, cor, chefe.dir < 0)
	elif chefe.tipo == "malakhor":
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
			# andar do Malakhor em 4 tempos pela distancia (2,m1,1,m1):
			# passo, intermediario de perna, guarda, intermediario
			var ciclo_m := ["2", "m1", "1", "m1"]
			var caminho_m2: String = "res://assets/inimigos/toon-malakhor-" + forma_m + "-" + ciclo_m[int(chefe.get("anim", 0.0) / 46.0) % 4] + ".webp"
			desenhar_sprite(caminho_m2, base, alt_chefe * 1.16, cor, chefe.dir < 0)
			qm = -1
		var caminho_m := "res://assets/inimigos/toon-malakhor-" + forma_m + "-%d.webp" % maxi(qm, 1)
		if chefe.estado == "preparar" and chefe.padrao == 0:
			# zona telegrafada do golpe de alabarda
			var zx: float = base.x + chefe.dir * 150.0
			draw_rect(Rect2(minf(base.x, zx + chefe.dir * 190.0), base.y - 300, 340, 300), Color(1, 0.3, 0.25, 0.16 + 0.1 * sin(tempo * 14.0)))
		if chefe.estado == "atacar" and chefe.padrao == 1:
			for i in 3:
				draw_arc(Vector2(base.x, base.y - 240), 120.0 + i * 90.0 + fposmod(tempo * 260.0, 90.0), 0, TAU, 40, Color(0.72, 0.45, 1, 0.35 - i * 0.09), 6.0)
		if qm >= 0:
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
			if prefixo_c == "pedra-gigante" and chefe.estado == "perseguir":
				# soldado de pedra chefe: mesmo ciclo de 6 tempos do comum
				var ciclo_p := ["2", "m1", "3", "m2", "4", "m3"]
				desenhar_sprite("res://assets/inimigos/toon-pedra-gigante-" + ciclo_p[int(chefe.get("anim", 0.0) / 40.0) % 6] + ".webp", base, alt_chefe * 1.14, cor, chefe.dir < 0)
			else:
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

func texto_combo() -> String:
	return str(combo) + " COMBO"

func escala_pop_combo() -> float:
	# pulso contido: no maximo +12%, ancorado no centro da placa
	return 1.0 + 0.12 * clampf(combo_pop_t / 0.16, 0.0, 1.0)

func rect_combo_hud(tela: Vector2) -> Rect2:
	# placa justa ao texto em fonte fixa (combo 2 ou 999): nunca vaza,
	# nunca encosta no objetivo, na pausa nem na barra do chefe
	var larg := maxf(316.0, fonte.get_string_size(texto_combo(), HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x + 64.0)
	return Rect2(56, 272, larg, 96)

func rect_hud_chefe(tela: Vector2) -> Rect2:
	# area segura no topo, abaixo de objetivo/selo/aviso e longe de
	# combo (esquerda), pausa e botoes (direita) nos dois aspect ratios
	var larg := minf(820.0, tela.x - 1180.0)
	return Rect2(tela.x / 2.0 + 70.0 - larg / 2.0, 248, larg, 92)

func fonte_nome_chefe(tela: Vector2) -> int:
	var r := rect_hud_chefe(tela)
	var tam := 40
	while tam > 29 and fonte.get_string_size(chefe.nome.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > r.size.x - 56.0:
		tam -= 1
	return tam

func desenhar_hud_chefe(tela: Vector2) -> void:
	if chefe.is_empty() or chefe.morto:
		return
	var r := rect_hud_chefe(tela)
	draw_texture_rect(tex("res://assets/ui/placa-menu.png"), r, false, Color(1, 1, 1, 0.96))
	draw_rect(r, Color(0.92, 0.7, 0.36, 0.95), false, 2.5)
	desenhar_texto(str(chefe.nome).to_upper(), Vector2(r.get_center().x, r.position.y + 42), fonte_nome_chefe(tela), Color(1, 0.9, 0.78))
	var barra := Rect2(r.position.x + 36, r.position.y + 54, r.size.x - 72, 26)
	var frac := clampf(chefe.hp / chefe.hp_max, 0.0, 1.0)
	var frac_fantasma := clampf(chefe_hp_fantasma / chefe.hp_max, frac, 1.0)
	draw_rect(Rect2(barra.position - Vector2(3, 3), barra.size + Vector2(6, 6)), Color(0.1, 0.07, 0.14, 0.75))
	draw_rect(barra, Color(0.16, 0.12, 0.2, 0.92))
	# fantasma claro do dano recente atras, valor atual vermelho na frente
	draw_rect(Rect2(barra.position + Vector2(2, 2), Vector2((barra.size.x - 4) * frac_fantasma, barra.size.y - 4)), Color(1, 0.82, 0.62, 0.85))
	draw_rect(Rect2(barra.position + Vector2(2, 2), Vector2((barra.size.x - 4) * frac, barra.size.y - 4)), Color(0.92, 0.32, 0.36))
	draw_rect(Rect2(barra.position + Vector2(2, 2), Vector2((barra.size.x - 4) * frac, (barra.size.y - 4) * 0.42)), Color(1, 1, 1, 0.28))
	desenhar_texto(str(int(ceil(maxf(chefe.hp, 0.0)))) + " / " + str(int(chefe.hp_max)), Vector2(barra.get_center().x, barra.get_center().y + 9), 24, Color.WHITE)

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
	# objetivo: placa de madeira com moldura dourada, igual as placas
	# do menu (nada de caixa preta destoando), justa ao texto e menor
	if objetivo != "":
		var tam_obj := 29
		var larg := fonte.get_string_size(objetivo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_obj).x + 76
		if larg > tela.x - 860.0:
			tam_obj = 25
			larg = fonte.get_string_size(objetivo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_obj).x + 68
		var centro_obj := tela.x / 2.0 + 70.0
		var r := Rect2(centro_obj - larg / 2.0, 58, larg, 54)
		draw_texture_rect(tex("res://assets/ui/placa-menu.png"), r, false)
		draw_rect(r, Color(0.92, 0.7, 0.36, 0.9), false, 2.5)
		desenhar_texto(objetivo, Vector2(centro_obj, 95), tam_obj, Color(1, 0.95, 0.82))
	# aviso de plano: pilula pequena logo abaixo do objetivo, some rapido
	if plano_aviso_t > 0.0:
		var ap := clampf(plano_aviso_t / 0.4, 0.0, 1.0)
		var larg_p := fonte.get_string_size(plano_aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x + 46
		var rp := Rect2(tela.x / 2.0 + 70.0 - larg_p / 2.0, 122, larg_p, 42)
		var cor_p := Color(0.55, 0.4, 0.95) if plano_cinzas else Color(0.95, 0.75, 0.35)
		draw_texture_rect(tex("res://assets/ui/placa-menu.png"), rp, false, Color(1, 1, 1, 0.94 * ap))
		draw_rect(rp, Color(cor_p.r, cor_p.g, cor_p.b, ap), false, 2.0)
		desenhar_texto(plano_aviso, Vector2(tela.x / 2.0 + 70.0, 152), 29, Color(1, 0.96, 0.88, ap))
	# combo a esquerda, abaixo de moedas/pocoes: nunca encosta na
	# pausa (canto direito) nem no objetivo (topo) em 2400 ou 2220
	if combo >= 2:
		# UM contador so, fonte fixa, placa justa ao texto e pop de no
		# maximo +12% ancorado no centro: nada de numero novo por cima
		# do velho nem texto vazando da placa em combo alto
		var rect_combo := rect_combo_hud(tela)
		var centro_combo := rect_combo.get_center()
		var escala_c := escala_pop_combo()
		draw_set_transform(centro_combo, 0.0, Vector2(escala_c, escala_c))
		var rc := Rect2(-rect_combo.size / 2.0, rect_combo.size)
		draw_texture_rect(tex("res://assets/ui/placa-menu.png"), rc, false, Color(1, 1, 1, 0.88))
		draw_rect(rc, Color(0.92, 0.7, 0.36, 0.8), false, 2.5)
		desenhar_texto(texto_combo(), Vector2(0, 12), 52, Color(1, 0.84, 0.42))
		var larg_timer := rect_combo.size.x - 56.0
		draw_rect(Rect2(-larg_timer / 2.0 - 2, 26, larg_timer + 4, 10), Color(0.1, 0.08, 0.14, 0.85))
		draw_rect(Rect2(-larg_timer / 2.0, 28, larg_timer * clampf(combo_t / 3.2, 0.0, 1.0), 6), Color(1, 0.72, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# aviso
	if aviso_t > 0.0:
		var a := clampf(aviso_t / 0.5, 0.0, 1.0)
		var larg2 := fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 64
		var r2 := Rect2(tela.x / 2.0 + 70.0 - larg2 / 2.0, 178, larg2, 54)
		draw_texture_rect(tex("res://assets/ui/placa-menu-sel.png"), r2, false, Color(1, 1, 1, 0.96 * a))
		draw_rect(r2, Color(0.95, 0.76, 0.4, a), false, 2.5)
		desenhar_texto(aviso, Vector2(tela.x / 2.0 + 70.0, 216), 34, Color(1, 0.95, 0.84, a))
	for r in recompensas_fx:
		if r.t < 0.0:
			continue
		if r.tipo == "moeda":
			desenhar_sprite("res://assets/itens/moeda-ouro.png", r.pos + Vector2(0, 18), 36)
		else:
			draw_circle(r.pos, 11, Color(0.55, 0.9, 1, 0.9))
			draw_circle(r.pos, 6, Color(1, 1, 1, 0.95))
	# indicadores de tempo do Ato 6: relogio + segundos restantes,
	# a esquerda abaixo do combo, longe de objetivo/pausa/botoes
	var y_tempo := 392.0
	if inversao_t > 0.0:
		var r_inv := Rect2(56, y_tempo, 452, 66)
		draw_texture_rect(tex("res://assets/ui/placa-menu.png"), r_inv, false, Color(1, 1, 1, 0.94))
		draw_rect(r_inv, Color(0.78, 0.5, 1, 0.95), false, 3.0)
		var c_inv := Vector2(104, y_tempo + 33)
		draw_arc(c_inv, 23, 0, TAU, 32, Color(0.85, 0.62, 1), 5.0)
		draw_line(c_inv, c_inv + Vector2(0, -16), Color(0.9, 0.75, 1), 4.5)
		draw_line(c_inv, c_inv + Vector2(-12, 6), Color(0.9, 0.75, 1), 4.5)
		desenhar_texto("TEMPO INVERTIDO %.1fs" % inversao_t, Vector2(142, y_tempo + 45), 34, Color(0.92, 0.8, 1), false)
		y_tempo += 78.0
	if lentidao_t > 0.0:
		var r_len := Rect2(56, y_tempo, 452, 66)
		draw_texture_rect(tex("res://assets/ui/placa-menu.png"), r_len, false, Color(1, 1, 1, 0.94))
		draw_rect(r_len, Color(0.5, 0.85, 1, 0.95), false, 3.0)
		var c_len := Vector2(104, y_tempo + 33)
		draw_arc(c_len, 23, 0, TAU, 32, Color(0.55, 0.88, 1), 5.0)
		draw_line(c_len, c_len + Vector2(0, -16), Color(0.8, 0.95, 1), 4.5)
		draw_line(c_len, c_len + Vector2(12, 6), Color(0.8, 0.95, 1), 4.5)
		desenhar_texto("TEMPO LENTO %.1fs" % lentidao_t, Vector2(142, y_tempo + 45), 34, Color(0.82, 0.93, 1), false)
	if usar_touch:
		desenhar_touch(tela)
	desenhar_hud_chefe(tela) # por ultimo: nada cobre nome/barra do chefe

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
	# 0.9.6: intersecao com a AREA do corpo (nao so um ponto): inimigo
	# lutando atras do joystick/botao clareia o controle de verdade.
	# Portal nao entra: ele clareia sozinho atras dos botoes, e o botao
	# fica opaco e legivel por cima dele.
	var corpos := [Rect2(tela_x(pos.x) - 85.0, tela_y(pos.y, tela) - 290.0, 170.0, 290.0)]
	var plano_atual := "cinzas" if plano_cinzas else "luz"
	for e in inimigos:
		if not e.morto and e.plano == plano_atual:
			corpos.append(Rect2(tela_x(e.x) - 95.0, tela_y(e.lane, tela) - 330.0, 190.0, 330.0))
	if chefe.size() > 0 and not chefe.morto:
		corpos.append(Rect2(tela_x(chefe.x) - 130.0, tela_y(chefe.lane, tela) - 430.0, 260.0, 430.0))
	for corpo in corpos:
		if rect.grow(20.0).intersects(corpo):
			return 0.55 # clareia, mas o icone nunca quase some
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
	draw_circle(knob, 50, Color(0.36, 0.24, 0.14, 0.97 * alpha_joy))
	draw_arc(knob, 50, 0, TAU, 44, Color(0.94, 0.74, 0.4, alpha_joy), 6.0)
	draw_circle(knob + Vector2(-14, -16), 13, Color(1, 0.9, 0.62, 0.55 * alpha_joy))
	# 0.9.2: sem sombra/disco/placa atras de nenhum botao em fase
	# (print do Fabricio: "essa sombra tem em todos botoes durante o
	# jogo") - arte dele direta sobre o cenario, cantos transparentes.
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
		var cor := Color(0.55, 0.52, 0.58, 0.88 * alpha_b) if d[5] > 0.0 else Color(1, 1, 1, 0.96 * alpha_b)
		draw_texture_rect(textura, rect, false, cor)
		if d[5] > 0.0:
			draw_circle(centro, 31, Color(0.05, 0.03, 0.1, 0.55 * alpha_b))
			desenhar_texto(str(int(ceil(d[5]))), centro + Vector2(0, 16), 44, Color(1, 1, 1, alpha_b))
		# sem texto nos botoes (ordem do Fabricio): so icone + selo da letra
	# pausa do Fabricio no canto superior direito, mesmo diametro visual
	var rect_pausa := Rect2(tela.x - 128, 64, 104, 104)
	draw_texture_rect(tex("res://assets/ui/btn-pausa-fabricio.png"), Rect2(rect_pausa.position.x, rect_pausa.position.y - 6.5, 104, 117), false, Color(1, 1, 1, 0.96))

# ---------- telas ----------
func _draw() -> void:
	var tela := get_viewport_rect().size
	match estado:
		"titulo":
			desenhar_fundo_titulo(tela)
			var pulso := 0.75 + 0.25 * sin(tempo * 3.0)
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
			# desenhar_detalhes_meio(tela) aposentado na 0.8.5: tile de chao pintado + frente do shader
			desenhar_entidades(tela)
			# desenhar_primeiro_plano(tela) aposentado na 0.8.5: tile de chao pintado + frente do shader
			# desenhar_frente(tela) aposentado na 0.8.5: tile de chao pintado + frente do shader
			if estado != "pausa":
				desenhar_hud(tela)
			if estado == "pausa":
				desenhar_pausa(tela)
	if fenda_fx_t >= 0.0 and estado == "jogo" and portal_transicao_t < 0.0:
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
		draw_rect(Rect2(Vector2.ZERO, tela), Color(cor_tr.r, cor_tr.g, cor_tr.b, sin(p_tr * PI) * 0.20))
		var centro_tr := Vector2(tela_x(portal_x), tela_y(150, tela) - 230.0)
		var quadro_tr := clampi(1 + int(p_tr * 12.0), 1, 12)
		var tam_tr := 260.0 + p_tr * 260.0
		var alpha_tr := sin(p_tr * PI) * 0.55
		draw_texture_rect(tex("res://assets/efeitos/fenda-%d.webp" % quadro_tr), Rect2(centro_tr - Vector2(tam_tr, tam_tr) / 2.0, Vector2(tam_tr, tam_tr)), false, Color(1.4, 1.1, 1.5, alpha_tr) if plano_cinzas else Color(1.8, 1.4, 0.6, alpha_tr))
		draw_arc(centro_tr, 110.0 + p_tr * 340.0, 0, TAU, 64, Color(cor_tr.r, cor_tr.g, cor_tr.b, (1.0 - p_tr) * 0.65), 7.0)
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
	# menu inicial = vila nova dele: fundo limpo animado (layer -2),
	# placa de titulo, HUD com valores REAIS e botoes de madeira com
	# icone. Sem trofeu/carta (sem tela real = nada de botao morto).
	if camada_fundo_vila == null or not camada_fundo_vila.visible:
		desenhar_fundo_cover("res://assets/ui/vila-nova/fundo-vila-nova.webp", tela)
	var base := "res://assets/ui/vila-nova/"
	# HUD esquerda: retrato do Lior + NV + EXP real
	draw_texture_rect(tex(base + "retrato-lior.png"), Rect2(22, 14, 100, 102), false)
	desenhar_ninepatch(base + "placa-nv.png", Rect2(130, 24, 168, 74), 34.0, 30.0)
	desenhar_texto_ui("NV " + str(nivel), Vector2(214, 61), 40, Color(1, 0.96, 0.84))
	var exp_frac := clampf(float(xp) / float(maxi(1, nivel * 120)), 0.0, 1.0)
	draw_rect(Rect2(132, 106, 300, 24), Color(0.13, 0.09, 0.06, 0.92))
	draw_rect(Rect2(135, 109, 294.0 * exp_frac, 18), Color(0.35, 0.9, 0.3))
	draw_rect(Rect2(132, 106, 300, 24), Color(0.85, 0.62, 0.28), false, 3.0)
	desenhar_texto_ui("EXP", Vector2(168, 118), 24, Color(1, 0.98, 0.9))
	# moedas e pocoes reais nas placas em branco dele
	desenhar_ninepatch(base + "placa-moedas.png", Rect2(306, 24, 216, 74), 34.0, 30.0)
	draw_texture_rect(tex(base + "icone-moeda.png"), Rect2(322, 34, 54, 54), false)
	desenhar_texto_ui(str(moedas), Vector2(438, 61), 40, Color(1, 0.92, 0.62), true, 120.0)
	desenhar_ninepatch(base + "placa-pocoes.png", Rect2(530, 24, 292, 74), 34.0, 30.0)
	draw_texture_rect(tex(base + "icone-pocao-vida.png"), Rect2(548, 32, 40, 58), false)
	desenhar_texto_ui("x" + str(pocoes_vida), Vector2(626, 61), 36, Color(1, 0.9, 0.84), true, 76.0)
	draw_texture_rect(tex(base + "icone-pocao-mana.png"), Rect2(676, 32, 40, 58), false)
	desenhar_texto_ui("x" + str(pocoes_mana), Vector2(754, 61), 36, Color(0.88, 0.9, 1), true, 76.0)
	# placa de titulo dele no topo, engrenagem real a direita
	var larg_titulo := minf(660.0, tela.x - 1676.0) # nao sobrepoe placa de pocoes (termina x=822) em 2220
	draw_texture_rect(tex(base + "placa-titulo.png"), Rect2(tela.x / 2.0 - larg_titulo / 2.0, 12, larg_titulo, larg_titulo * 230.0 / 1304.0), false)
	var rg := rect_vila_engrenagem(tela)
	if vila_i == 4 and loja_aberta == "" and not confirmar_novo:
		desenhar_contorno_arredondado(rg.grow(3.0), Color(1, 0.82, 0.38, 0.95), 22.0, 4)
	draw_texture_rect(tex(base + "icone-engrenagem.png"), rg, false)
	desenhar_texto_ui(VERSAO, Vector2(tela.x - 112, 140), 24, Color(1, 1, 1, 0.85))
	# botoes grandes dele com icone+rotulo assados; selecionado acende
	var artes := ["btn-fases", "btn-novo-jogo", "btn-loja", "btn-ferreiro", "btn-ajustes", "btn-como-jogar", "btn-sair"]
	for i in 7:
		var r := rect_vila_item(i, tela)
		var sel := i == vila_i and loja_aberta == "" and not confirmar_novo
		if sel and ui_press_t <= 0.0:
			r = Rect2(r.position - Vector2(8, 5), r.size + Vector2(16, 10))
		if sel and ui_press_t > 0.0 and ui_press_i == i:
			r.position.y += 5.0
		var mod := Color(1.14, 1.06, 0.9) if sel and ui_press_t <= 0.0 else (Color(0.82, 0.76, 0.7) if sel else Color.WHITE)
		draw_texture_rect(tex(base + artes[i] + ".png"), r, false, mod)
		if sel and ui_press_t <= 0.0:
			desenhar_contorno_arredondado(r.grow(2.0), Color(1, 0.82, 0.38, 0.95), 26.0, 4)
	if aviso_t > 0.0:
		var larg_av := minf(tela.x * 0.7, 90.0 + aviso.length() * 19.0)
		var r_av := Rect2(tela.x / 2.0 - larg_av / 2.0, tela.y - 306.0, larg_av, 58)
		desenhar_ninepatch(base + "btn-generico.png", r_av, 64.0, 36.0)
		desenhar_texto_ui(aviso, r_av.get_center(), 34, Color(1, 0.95, 0.8), true, larg_av - 60.0)

func desenhar_confirmar(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.62))
	var painel := Rect2(tela.x / 2.0 - 620, tela.y * 0.3, 1240, tela.y * 0.42)
	desenhar_painel(painel)
	desenhar_texto_ui("NOVO JOGO", Vector2(tela.x / 2.0, tela.y * 0.3 + 82), 58, Color(1, 0.92, 0.66))
	desenhar_texto_ui_quebrado("Apagar o progresso salvo e começar de novo?", Rect2(painel.position.x + 90, tela.y * 0.3 + 128, painel.size.x - 180, 110), 42, Color(1, 0.97, 0.9))
	desenhar_botao_vila("Sim", rect_confirmar_item(0, tela), confirmar_i == 0, true, "res://assets/ui/vila-nova/icone-check.png")
	desenhar_botao_vila("Não", rect_confirmar_item(1, tela), confirmar_i == 1, true, "res://assets/ui/vila-nova/icone-x.png")

func desenhar_intro(tela: Vector2) -> void:
	var textos := [
		"Há séculos, Aethel foi partido em dois para conter uma calamidade: o Reino da Luz, vivo e verde, e o Vale das Cinzas, um reflexo onde o tempo parou.",
		"Lior, aprendiz de cartógrafo, acordou e o Mestre Eldan havia sumido. Na floresta, uma bússola de vidro rachada abre fendas entre os dois planos.",
		"A busca começa na vila. Compre poções, melhore o equipamento no ferreiro e entre nas fases. O que está preso num mundo pode estar livre no outro.",
	]
	desenhar_fundo_titulo(tela)
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.3))
	# artes melhoradas do Fabricio (0.8.9): cabem entre o subtitulo/logo
	# e a caixa de texto (topo 0.68), sem esconder nenhum dos dois
	if intro_i == 1:
		desenhar_sprite("res://assets/itens/bussola-rachada.png", Vector2(tela.x / 2.0, tela.y * 0.665), tela.y * 0.340)
	elif intro_i == 2:
		desenhar_sprite("res://assets/personagens/heroi-lateral-habilidade.png", Vector2(tela.x / 2.0, tela.y * 0.665), tela.y * 0.340)
	var caixa := Rect2(tela.x * 0.12, tela.y * 0.68, tela.x * 0.76, tela.y * 0.19)
	draw_rect(caixa, Color(0.07, 0.05, 0.15, 0.9))
	draw_rect(caixa, Color(0.85, 0.62, 0.28), false, 3.0)
	desenhar_texto_quebrado(textos[mini(intro_i, 2)].to_upper(), Rect2(caixa.position.x + 48, caixa.position.y + 20, caixa.size.x - 96, caixa.size.y - 32), 38, Color(1, 0.96, 0.86))
	desenhar_texto("TOQUE OU ENTER PARA CONTINUAR - " + str(intro_i + 1) + "/3", Vector2(tela.x / 2.0, tela.y - 42), 32, Color(1, 0.95, 0.82))

func desenhar_comojogar(tela: Vector2) -> void:
	desenhar_fundo_cover("res://assets/ui/vila-nova/fundo-vila-nova.webp", tela, 0.5)
	var painel := Rect2(tela.x * 0.13, tela.y * 0.07, tela.x * 0.74, tela.y * 0.86)
	desenhar_painel(painel)
	desenhar_texto_ui("COMO JOGAR", Vector2(tela.x / 2.0, tela.y * 0.07 + 72), 58, Color(1, 0.92, 0.66))
	var linhas := [
		"Ande para os lados e um pouco para cima e para baixo na faixa do chão",
		"PC: WASD ou setas andam - Z ataca em combo de 3 golpes",
		"X Giro de Lâmina - V Fenda Cortante - C bússola troca Luz e Cinzas",
		"Shift rola com invencibilidade - Q poção de vida - E poção de mana",
		"Android: joystick à esquerda - botões dourados à direita",
		"Ajustes tem Sombra Suave ou Desligada para testar o chão",
		"A vila é o menu: Fases - Novo Jogo - Loja - Ferreiro - Ajustes - Como Jogar e Sair",
		"Gamepad: analógico anda - A ataca - X giro - Y bússola - B rola - nos menus direcional e A/B",
		"Inimigos só existem no plano deles. Troque de plano para alcançá-los.",
		"Derrote as ondas e entre no portal no fim da fase. Inimigos e o portal dão as recompensas.",
		"Cidade das Fendas: flecha azul desacelera - pulso do Guardião inverte o movimento (3s)",
	]
	# maiusculas sao mais largas: um tamanho comum p/ todas as linhas,
	# o maior que faz a linha mais longa caber no painel
	var tam_linhas := 36
	while tam_linhas > 24:
		var cabe := true
		for l in linhas:
			if largura_texto_ui(l, tam_linhas) > painel.size.x - 130.0:
				cabe = false
		if cabe:
			break
		tam_linhas -= 2
	for i in linhas.size():
		desenhar_texto_ui(linhas[i], Vector2(tela.x / 2.0, tela.y * 0.07 + 152 + i * 62), tam_linhas, Color(1, 0.97, 0.9), true, painel.size.x - 130.0)
	desenhar_botao_vila("Voltar", Rect2(tela.x / 2.0 - 220, tela.y * 0.93 - 84, 440, 72), true)

func desenhar_ajustes(tela: Vector2) -> void:
	desenhar_fundo_cover("res://assets/ui/vila-nova/fundo-vila-nova.webp", tela, 0.5)
	desenhar_painel(Rect2(tela.x / 2.0 - 500, tela.y * 0.08, 1000, tela.y * 0.88))
	desenhar_texto_ui("AJUSTES", Vector2(tela.x / 2.0, tela.y * 0.08 + 68), 58, Color(1, 0.92, 0.66))
	var nomes := {"atacar": "Atacar", "habilidade": "Habilidade", "fenda": "Bússola", "rolar": "Rolar", "pausa": "Pausa"}
	var itens := ["Música: " + str(int(vol_musica * 100)), "Efeitos: " + str(int(vol_sfx * 100)),
		"Tela cheia: " + ("Sim" if tela_cheia else "Não"),
		"Sombra: " + ("Suave" if sombra_suave else "Desligada")]
	for acao in ["atacar", "habilidade", "fenda", "rolar", "pausa"]:
		var valor: String = "aperte uma tecla..." if capturando_tecla == acao else OS.get_keycode_string(teclas[acao])
		itens.append("Tecla " + nomes[acao] + ": " + valor)
	itens.append("Voltar")
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_ajuste_item(i, tela), i == ajustes_i)
	desenhar_texto_ui("Esquerda e direita ajustam o volume", Vector2(tela.x / 2.0, tela.y * 0.925), 30, Color(1, 1, 1, 0.9))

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
	desenhar_fundo_cover("res://assets/ui/vila-nova/fundo-vila-nova.webp", tela, 0.62)
	desenhar_texto_ui("ESCOLHA A FASE", Vector2(tela.x / 2.0, tela.y * 0.072), 56, Color(1, 0.9, 0.6))
	var dica := "Toque numa fase para jogar" if (usar_touch or OS.has_feature("android") or OS.has_feature("ios")) else "Setas ou WASD para escolher - Enter joga - Esc volta à vila"
	desenhar_texto_ui(dica, Vector2(tela.x / 2.0, tela.y * 0.072 + 46), 28, Color(1, 0.96, 0.86))
	desenhar_texto_ui("18 principais + 9 extras - extra abre ao vencer o chefe do ato", Vector2(tela.x / 2.0, tela.y * 0.072 + 84), 26, Color(0.62, 0.95, 0.9))
	desenhar_botao_menu("Voltar", rect_fases_voltar(tela), false)
	desenhar_estrela(Vector2(tela.x - 268, tela.y * 0.072 - 16), 21, true)
	desenhar_texto_ui(str(total_estrelas()) + "/81", Vector2(tela.x - 150, tela.y * 0.072), 38, Color(1, 0.92, 0.62))
	var atos := ["ATO 1\nFloresta dos Sinos", "ATO 2\nMontanha do Norte", "ATO 3\nRuínas do Véu", "ATO 4\nLago e Deserto", "ATO 5\nPalácio de Aethel", "ATO 6\nCidade das Fendas"]
	var numeros := ["1-1", "1-2", "1-3", "2-1", "2-2", "2-3", "3-1", "3-2", "3-3", "4-1", "4-2", "4-3", "5-1", "5-2", "5-3", "6-1", "6-2", "6-3", "EXTRA", "EXTRA", "EXTRA", "EXTRA", "EXTRA", "EXTRA", "EXTRA", "ESPECIAL", "EXTRA"]
	var nomes := ["Clareira", "Trilha", "Vigília", "Torre", "Cachoeira", "Gárgula", "Pátio", "Escadaria", "Soldado", "Lago", "Deserto", "Malakhor", "Salão", "Vitrais", "Rurik", "Ruínas", "Torres", "Relógio", "Lanternas", "Torre Cachoeira", "Portão Selado", "Terraço Ruínas", "Lago Santuário", "Desfiladeiro", "Escadaria Real", "Defesa da Vila", "Terraço Portais"]
	for col in 6:
		var r0 := rect_grade_fase(col, 0, tela)
		var cx := r0.position.x + r0.size.x / 2.0
		var ato_aberto := col == 0 or fases_liberadas > col * 3
		var linhas_ato: PackedStringArray = atos[col].split("\n")
		desenhar_texto_ui(linhas_ato[0], Vector2(cx, tela.y * 0.190), 30, Color(1, 0.9, 0.6) if ato_aberto else Color(0.66, 0.62, 0.7))
		desenhar_texto_ui(linhas_ato[1].to_upper(), Vector2(cx, tela.y * 0.190 + 34), 20, Color(1, 0.95, 0.8) if ato_aberto else Color(0.6, 0.57, 0.66), true, r0.size.x - 8.0)
		for linha in 5:
			if fase_na_grade(col, linha) < 0:
				var rv := rect_grade_fase(col, linha, tela)
				draw_rect(rv, Color(1, 1, 1, 0.10), false, 2.0)
	var prox_card := proxima_fase_jogavel()
	for i in 27:
		var r := rect_fase_card(i, tela)
		var liberada := fase_desbloqueada(i)
		var extra := fase_extra(i)
		var especial := fase_especial(i)
		if i == prox_card:
			var pulso_card := 0.5 + 0.5 * sin(tempo * 4.2)
			desenhar_contorno_arredondado(Rect2(r.position - Vector2(7, 7), r.size + Vector2(14, 14)), Color(1, 0.85, 0.4, 0.55 + 0.4 * pulso_card), 28.0, 5)
		if i == fases_i:
			desenhar_contorno_arredondado(Rect2(r.position - Vector2(5, 5), r.size + Vector2(10, 10)), Color(1, 0.82, 0.38, 0.95), 26.0, 4)
		desenhar_painel(r, 0.97 if liberada else 0.8)
		if extra:
			var cor_extra := Color(0.85, 0.55, 1.0) if especial else Color(0.35, 0.9, 0.85)
			desenhar_contorno_arredondado(Rect2(r.position + Vector2(5, 5), r.size - Vector2(10, 10)), Color(cor_extra, 0.85 if liberada else 0.45), 20.0, 3)
		var cx2 := r.position.x + r.size.x / 2.0
		var cor_num := Color(1, 0.93, 0.72)
		if especial:
			cor_num = Color(0.92, 0.72, 1.0)
		elif extra:
			cor_num = Color(0.55, 0.98, 0.92)
		if not liberada:
			cor_num = Color(0.68, 0.64, 0.7)
		desenhar_texto_ui(numeros[i], Vector2(cx2, r.position.y + 42), 32, cor_num, true, r.size.x - 70.0)
		desenhar_texto_ui(nomes[i].to_upper(), Vector2(cx2, r.position.y + 80), 27, Color(1, 0.95, 0.82) if liberada else Color(0.62, 0.59, 0.68), true, r.size.x - 18.0)
		for st in 3:
			desenhar_estrela(Vector2(cx2 + (st - 1) * 46.0, r.position.y + r.size.y - 32), 19, st < estrelas[i])
		if i == prox_card:
			var selo := Rect2(r.position.x + r.size.x / 2.0 - 85, r.position.y - 21, 170, 40)
			draw_rect(selo, Color(0.55, 0.36, 0.1, 0.97))
			draw_rect(selo, Color(1, 0.85, 0.4), false, 3.0)
			desenhar_texto_ui("PRÓXIMA", Vector2(r.position.x + r.size.x / 2.0, r.position.y + 7), 27, Color(1, 0.95, 0.78))
		if not liberada:
			var c := Vector2(r.position.x + r.size.x - 36, r.position.y + 42)
			draw_arc(c + Vector2(0, -10), 16, PI, TAU, 24, Color(0.85, 0.82, 0.88), 6.0)
			draw_rect(Rect2(c.x - 23, c.y - 10, 46, 38), Color(0.72, 0.68, 0.78))
			draw_circle(c + Vector2(0, 8), 6, Color(0.2, 0.18, 0.26))
	if aviso_t > 0.0:
		var placa := Rect2(tela.x / 2.0 - 620, tela.y * 0.140, 1240, 54)
		draw_rect(placa, Color(0.08, 0.05, 0.14, 0.88))
		draw_rect(placa, Color(1, 0.85, 0.4, 0.8), false, 2.0)
		desenhar_texto_ui(aviso, Vector2(tela.x / 2.0, tela.y * 0.140 + 37), 30, Color(1, 0.9, 0.65), true, 1200.0)

func desenhar_pausa(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.68))
	var painel := Rect2(tela.x / 2.0 - 460, tela.y * 0.5 - 290, 920, 580)
	desenhar_painel(painel)
	desenhar_texto_ui("PAUSA", Vector2(tela.x / 2.0, painel.position.y + 86), 64, Color(1, 0.92, 0.66))
	var itens := ["Continuar", "Controles", "Ajustes", "Salvar e sair"]
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_menu_item(i, tela, itens.size()), i == pausa_i)

func desenhar_loja(tela: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.04, 0.03, 0.1, 0.55))
	var painel := Rect2(tela.x / 2.0 - 540, tela.y * 0.13, 1080, tela.y * 0.78)
	desenhar_painel(painel)
	var titulo := "FERREIRO" if loja_aberta == "ferreiro" else "LOJA DE POÇÕES"
	desenhar_texto_ui(titulo, Vector2(tela.x / 2.0, tela.y * 0.13 + 74), 56, Color(1, 0.92, 0.66))
	var base := "res://assets/ui/vila-nova/"
	desenhar_ninepatch(base + "placa-moedas.png", Rect2(tela.x / 2.0 - 150, tela.y * 0.13 + 104, 300, 68), 34.0, 30.0)
	draw_texture_rect(tex(base + "icone-moeda.png"), Rect2(tela.x / 2.0 - 132, tela.y * 0.13 + 112, 52, 52), false)
	desenhar_texto_ui(str(moedas), Vector2(tela.x / 2.0 + 42, tela.y * 0.13 + 138), 40, Color(1, 0.92, 0.62), true, 170.0)
	var icones := {"vida": "icone-pocao-vida", "vida3": "icone-pocao-vida", "mana": "icone-pocao-mana", "mana3": "icone-pocao-mana", "ataque": "icone-check", "armadura": "icone-check", "sair": "icone-x"}
	var itens := itens_loja()
	for i in itens.size():
		var texto: String = itens[i].nome + ((" - " + str(itens[i].preco)) if itens[i].preco > 0 else "")
		var icone: String = base + str(icones.get(itens[i].id, "icone-check")) + ".png"
		desenhar_botao_vila(texto, rect_loja_item(i, tela), i == loja_i, itens[i].preco <= moedas or itens[i].preco == 0, icone)
	if aviso_t > 0.0:
		desenhar_texto_ui(aviso, Vector2(tela.x / 2.0, tela.y * 0.855), 36, Color(1, 0.94, 0.74), true, painel.size.x - 120.0)

func rect_resultado_item(i: int, tela: Vector2) -> Rect2:
	if resultado_itens().size() == 3:
		return Rect2(tela.x / 2.0 - 340, tela.y * 0.625 + i * 94.0, 680, 78)
	return Rect2(tela.x / 2.0 - 340, tela.y * 0.68 + i * 98.0, 680, 80)

func desenhar_resultado(tela: Vector2) -> void:
	desenhar_fundo_cover("res://assets/ui/vila-nova/fundo-vila-nova.webp", tela, 0.62)
	var topo_res := tela.y * 0.075
	desenhar_painel(Rect2(tela.x / 2.0 - 560, topo_res, 1120, tela.y * 0.525))
	var vitoria: bool = resultado.get("vitoria", false)
	var final: bool = resultado.get("final", false) and vitoria
	desenhar_texto_ui("O RELÓGIO DA CIDADE" if final else ("FASE COMPLETA" if vitoria else "LIOR CAIU"), Vector2(tela.x / 2.0, topo_res + 96), 78 if final else 84, Color(1, 0.9, 0.6) if vitoria else Color(1, 0.62, 0.55))
	if final:
		desenhar_texto_ui_quebrado("Guardião ajoelha entre os ponteiros: Eldan passou por aqui — e deixou uma página do diário presa no relógio. Um sinal novo pisca numa torre distante.", Rect2(tela.x / 2.0 - 500, topo_res + 118, 1000, 110), 34, Color(1, 0.96, 0.86))
	elif vitoria and int(resultado.get("fase", -1)) == 14:
		desenhar_texto_ui("O TRONO VAZIO FICA PARA TRÁS. A BÚSSOLA APONTA PARA A CIDADE DAS FENDAS", Vector2(tela.x / 2.0, topo_res + 262), 28, Color(1, 0.93, 0.75), true, 1040.0)
	elif vitoria and int(resultado.get("fase", -1)) == 11:
		desenhar_texto_ui("O VÉU SE FECHA... MAS O PALÁCIO DE AETHEL AINDA ESPERA", Vector2(tela.x / 2.0, topo_res + 262), 31, Color(1, 0.93, 0.75), true, 1040.0)
	if vitoria and not final:
		for s in 3:
			desenhar_estrela(Vector2(tela.x / 2.0 + (s - 1) * 150.0, topo_res + 196), 58, s < int(resultado.estrelas))
	elif final:
		for s in 3:
			desenhar_estrela(Vector2(tela.x / 2.0 + (s - 1) * 110.0, topo_res + 296), 34, s < int(resultado.estrelas))
	# estatisticas uma por linha, com respiro (nada apertado numa so)
	var min_total := int(resultado.get("tempo", 0.0)) / 60
	var seg := int(resultado.get("tempo", 0.0)) % 60
	var y_stat := topo_res + (372.0 if final else 292.0)
	desenhar_texto_ui("Tempo: " + str(min_total) + " min " + str(seg) + " s", Vector2(tela.x / 2.0, y_stat), 44, Color.WHITE)
	y_stat += 58.0
	desenhar_texto_ui("Moedas da fase: " + str(resultado.get("moedas", 0)), Vector2(tela.x / 2.0, y_stat), 44, Color(1, 0.9, 0.65))
	y_stat += 58.0
	if vitoria:
		desenhar_texto_ui("Bônus do portal: +" + str(resultado.get("bonus", 0)) + " moedas", Vector2(tela.x / 2.0, y_stat), 40, Color(1, 0.84, 0.5))
		y_stat += 58.0
	desenhar_texto_ui("Nível " + str(nivel), Vector2(tela.x / 2.0, y_stat), 44, Color(0.82, 0.95, 1))
	if not vitoria:
		desenhar_texto_ui("A vila espera por você. Poções e equipamento ajudam.", Vector2(tela.x / 2.0, y_stat + 58.0), 36, Color(1, 0.96, 0.88))
	var itens := resultado_itens()
	for i in itens.size():
		desenhar_botao_menu(itens[i], rect_resultado_item(i, tela), i == resultado_i, true)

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
			afirmar(estado == "vila", "boot abre direto na vila-menu, sem toque para iniciar")
			afirmar(musica_atual == "vila" and musica_player.playing, "musica da vila tocando desde o boot")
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
			toque_pressionado(rect_ajuste_item(9, tela).get_center(), 1)
			afirmar(estado == "vila", "ajustes volta para a vila")
			toque_pressionado(rect_vila_item(0, tela).get_center(), 1)
			afirmar(estado == "fases", "placa FASES abre selecao")
			fases_liberadas = 1
			toque_pressionado(rect_fase_card(14, tela).get_center(), 1)
			afirmar(estado == "fases", "card do Rurik travado nao abre sem progresso")
			# sombra: opcao nos Ajustes alterna e persiste
			sombra_suave = true
			ajustes_i = 3; escolher_ajuste(0)
			afirmar(not sombra_suave, "Ajustes SOMBRA alterna para DESLIGADA")
			escolher_ajuste(0)
			afirmar(sombra_suave, "Ajustes SOMBRA volta para SUAVE (padrao)")
			tecla_pressionada(_tecla_fake(KEY_ESCAPE))
			afirmar(estado == "vila", "fases volta a vila-menu")
			sair_pedido = false
			toque_pressionado(rect_vila_item(6, tela).get_center(), 1)
			afirmar(sair_pedido, "placa SAIR pede para fechar o jogo")
			# UI nova 0.9.1: engrenagem real, fonte com acentos, HUD sem
			# numero falso (valores vem do save), foco por gamepad
			afirmar(fonte_ui != null and fonte_ui.has_char(0xC7) and fonte_ui.has_char(0xC3) and fonte_ui.has_char(0xC9), "fonte Vila de Aethel com Ç Ã É")
			# 0.9.2: tudo na fonte Vila sai em maiusculas (minusculas dela
			# sao altas e pareciam maiuscula solta no meio da palavra)
			var amostras_ui := ["Ande para os lados na faixa do chão", "Poção de vida - 30", "Reforçar armadura (+20 HP máx) - 120", "x22", "Não", "Esquerda e direita ajustam o volume", "A vila espera por você. Poções e equipamento ajudam.", "ÁÉÍÓÚÂÊÔÃÕÇ áéíóúâêôãõç"]
			var sem_minuscula := true
			for a in amostras_ui:
				if maiusculas_ui(a) != a.to_upper() or maiusculas_ui(a) != maiusculas_ui(a).to_upper():
					sem_minuscula = false
			afirmar(sem_minuscula and maiusculas_ui("Poção de vida - 30") == "POÇÃO DE VIDA - 30" and maiusculas_ui("x22") == "X22", "fonte Vila sempre em maiusculas, acentos e simbolos preservados")
			# linha mais longa do Como Jogar cabe no painel em maiusculas
			var painel_cj := Rect2(tela.x * 0.13, tela.y * 0.07, tela.x * 0.74, tela.y * 0.86)
			var tam_cj := 36
			while tam_cj > 24 and largura_texto_ui("A vila é o menu: Fases - Novo Jogo - Loja - Ferreiro - Ajustes - Como Jogar e Sair", tam_cj) > painel_cj.size.x - 130.0:
				tam_cj -= 2
			afirmar(largura_texto_ui("A vila é o menu: Fases - Novo Jogo - Loja - Ferreiro - Ajustes - Como Jogar e Sair", tam_cj) <= painel_cj.size.x - 130.0 and tam_cj >= 26, "Como Jogar em maiusculas cabe no painel (tam %d)" % tam_cj)
			# icone do item nao sobrepoe a primeira letra (Ferreiro/Loja)
			var sem_sobrepor := true
			for txt_item in ["Afiar lâmina (+2 ataque) - 120", "Reforçar armadura (+20 HP máx) - 120", "Poção de vida - 30", "Poção de mana - 25", "Sair"]:
				var lay_t := layout_botao_vila(txt_item, rect_loja_item(0, tela), "res://assets/ui/vila-nova/icone-check.png")
				var texto_esq: float = lay_t.texto_centro_x - lay_t.texto_larg / 2.0
				if lay_t.icone_rect.position.x + lay_t.icone_rect.size.x >= texto_esq:
					sem_sobrepor = false
				if texto_esq < rect_loja_item(0, tela).position.x + 20.0 or lay_t.texto_centro_x + lay_t.texto_larg / 2.0 > rect_loja_item(0, tela).position.x + rect_loja_item(0, tela).size.x - 20.0:
					sem_sobrepor = false
			afirmar(sem_sobrepor, "icone em slot proprio, sem sobrepor texto, conjunto dentro do botao")
			nivel = 7; moedas = 519; pocoes_vida = 6; pocoes_mana = 2; xp = 300
			toque_pressionado(rect_vila_engrenagem(tela).get_center(), 1)
			afirmar(estado == "ajustes", "engrenagem do HUD abre Ajustes")
			toque_pressionado(rect_ajuste_item(9, tela).get_center(), 1)
			afirmar(estado == "vila" and nivel == 7 and moedas == 519, "ajustes volta e HUD mantem valores reais")
			vila_i = 0
			botao_gamepad(JOY_BUTTON_DPAD_RIGHT)
			afirmar(vila_i == 1, "gamepad direcional move foco da vila")
			botao_gamepad(JOY_BUTTON_DPAD_DOWN)
			afirmar(vila_i == 5, "gamepad desce para a fileira de baixo da vila")
			botao_gamepad(JOY_BUTTON_DPAD_UP)
			botao_gamepad(JOY_BUTTON_DPAD_LEFT)
			afirmar(vila_i == 0, "gamepad volta o foco para FASES")
			toque_pressionado(rect_vila_item(0, tela).get_center(), 1)
			afirmar(estado == "fases", "FASES abre selecao apos foco gamepad")
			botao_gamepad(JOY_BUTTON_B)
			afirmar(estado == "vila", "gamepad B volta da selecao para a vila")
			for t2 in [Vector2(2400, 1080), Vector2(2220, 1080)]:
				afirmar(rect_vila_engrenagem(t2).position.x + 94 <= t2.x and rect_vila_item(0, t2).position.y > t2.y * 0.68, "HUD/botoes da vila dentro de %s sem cobrir a fonte" % str(t2))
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
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 412.0, "moedas": 1450, "fase": 11}
			estado = "resultado"
			afirmar(resultado_itens()[0] == "Próxima fase", "4-3 vira transicao: resultado oferece a 5-1")
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 412.0, "moedas": 1900, "fase": 14}
			estado = "resultado"
			afirmar(resultado_itens()[0] == "Próxima fase", "5-3 vira transicao: resultado oferece a 6-1")
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 412.0, "moedas": 2400, "fase": 17, "final": true}
			estado = "resultado"
			afirmar(resultado_itens() == ["Voltar à vila", "Fases"], "resultado final do Ato 6 sem proxima fase")
			fases_liberadas = 18
			estrelas = [3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			afirmar(proxima_fase_jogavel() == 1, "proxima jogavel apos 1-1 e a 1-2")
			for i in 18:
				estado = "fases"
				toque_pressionado(rect_fase_card(i, tela).get_center(), 1)
				afirmar(estado == "jogo" and fase_id == i, "card %d liberado entra no toque" % i)
			fases_liberadas = 2
			estado = "fases"
			toque_pressionado(rect_fase_card(3, tela).get_center(), 1)
			afirmar(estado == "fases", "card 2-1 travado nao abre com so 1-1 completa")
			toque_pressionado(rect_fase_card(1, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 1, "card 1-2 aberto entra no toque")
			# 0.9.4 extras no toque: travada antes do chefe, aberta depois;
			# Defesa/Portais so apos o Guardiao; grade pula slots vazios
			fases_liberadas = 1
			estrelas = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			estado = "fases"
			toque_pressionado(rect_fase_card(18, tela).get_center(), 1)
			afirmar(estado == "fases", "extra Lanternas travada antes do chefe do Ato 1")
			estrelas[2] = 3
			toque_pressionado(rect_fase_card(18, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 18, "extra Lanternas abre apos vencer a Vigilia, sem exigir campanha")
			estado = "fases"
			toque_pressionado(rect_fase_card(25, tela).get_center(), 1)
			afirmar(estado == "fases", "Defesa da Vila travada antes do Guardiao")
			toque_pressionado(rect_fase_card(24, tela).get_center(), 1)
			afirmar(estado == "fases", "Escadaria Real travada antes do Rurik")
			estrelas[14] = 3; estrelas[17] = 3
			toque_pressionado(rect_fase_card(24, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 24, "Escadaria Real abre apos o Rurik")
			estado = "fases"
			toque_pressionado(rect_fase_card(25, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 25, "Defesa da Vila abre apos o Guardiao")
			estado = "fases"
			toque_pressionado(rect_fase_card(26, tela).get_center(), 1)
			afirmar(estado == "jogo" and fase_id == 26, "Terraco dos Portais abre apos o Guardiao")
			fases_i = 0; mover_foco_fases(1, 0)
			afirmar(fases_i == 3, "teclado/gamepad: direita vai do Ato 1 ao Ato 2")
			mover_foco_fases(0, 1)
			afirmar(fases_i == 4, "teclado/gamepad: baixo desce na coluna")
			fases_i = 24; mover_foco_fases(1, 0)
			afirmar(fases_i == 26, "teclado/gamepad: Escadaria Real -> Terraco dos Portais")
			mover_foco_fases(0, 1)
			afirmar(fases_i == 25, "teclado/gamepad: baixo do Terraco cai na Defesa especial")
			fases_i = 18; mover_foco_fases(0, 1)
			afirmar(fases_i == 18, "teclado/gamepad: slot vazio sob a extra do Ato 1 nao recebe foco")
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
				for i in 27:
					var rf := rect_fase_card(i, t)
					afirmar(rf.position.x >= 0 and rf.position.y >= 0 and rf.position.x + rf.size.x <= t.x and rf.position.y + rf.size.y <= t.y, "card fase %d dentro de %s" % [i, str(t)])
				for i in 7:
					var rv := rect_vila_item(i, t)
					afirmar(rv.position.x >= 0 and rv.position.x + rv.size.x <= t.x and rv.position.y + rv.size.y <= t.y, "placa vila %d dentro de %s" % [i, str(t)])
			# 0.9.5 vistoria: regressoes dos bugs corrigidos
			afirmar(estrelas.size() == 27, "estrelas com 27 espacos desde o perfil novo")
			iniciar_fase(0); abrir_pausa(); pausa_i = 1; escolher_pausa()
			afirmar(estado == "comojogar", "pausa abre Controles")
			toque_pressionado(tela / 2.0, 1)
			afirmar(estado == "pausa", "Controles volta para a pausa")
			pausa_i = 2; escolher_pausa()
			afirmar(estado == "ajustes", "pausa abre Ajustes")
			voltar_ajustes()
			afirmar(estado == "pausa", "Ajustes volta para a pausa")
			fechar_pausa()
			afirmar(estado == "jogo", "Continuar apos Ajustes/Controles volta ao jogo (sem beco)")
			invencivel_t = 99.0; ataque_cd = 9.0; giro_cd = 9.0
			iniciar_fase(1)
			afirmar(invencivel_t == 0.0 and ataque_cd == 0.0 and giro_cd == 0.0, "iniciar fase zera invencibilidade/cooldowns vazados")
			morte_t = 0.0
			afirmar(not pode_agir(), "morto nao age")
			ataque_t = -1.0; atacar()
			afirmar(ataque_t < 0.0, "morto nao ataca")
			morte_t = -1.0; portal_transicao_t = 0.0
			afirmar(not pode_agir(), "entrando no portal nao age")
			portal_transicao_t = -1.0
			vol_musica = 1.0; ajustes_i = 0; escolher_ajuste(0)
			afirmar(vol_musica == 0.0, "volume da a volta de 100 para 0")
			vol_musica = 0.8
			var tecla_atacar_antes = teclas.atacar
			capturando_tecla = "atacar"; tecla_pressionada(_tecla_fake(KEY_ESCAPE))
			afirmar(teclas.atacar == tecla_atacar_antes and capturando_tecla == "", "Esc cancela captura de tecla")
			capturando_tecla = "atacar"; tecla_pressionada(_tecla_fake(teclas.habilidade))
			afirmar(teclas.atacar == tecla_atacar_antes, "tecla duplicada nao rouba outra acao")
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 101.0, "moedas": 214, "fase": 0}
			estado = "resultado"; escolher_resultado(1)
			afirmar(estado == "fases" and musica_atual == "vila", "resultado -> Fases toca musica da vila")
			afirmar(minf(660.0, 2220.0 - 1676.0) / 2.0 + 1110.0 <= 2220.0 and 1110.0 - minf(660.0, 2220.0 - 1676.0) / 2.0 >= 822.0, "placa de titulo nao sobrepoe pocoes em 2220")
			# 0.9.3: clima gotico so nas Cinzas (cheia atos 1-5, 0.9 na
			# Cidade das Fendas, zero na Luz e na vila), grade nos
			# shaders de fundo/chao/frente e nevoa de fundo ligada
			entrar_vila()
			afirmar(forca_atmosfera_alvo() == 0.0, "atmosfera desligada na vila-menu")
			iniciar_fase(0)
			afirmar(forca_atmosfera_alvo() == 0.0, "atmosfera desligada no Reino da Luz")
			definir_plano(true, false)
			afirmar(forca_atmosfera_alvo() == 1.0, "atmosfera cheia nas Cinzas do Ato 1")
			atmosfera_forca = 1.0
			atualizar_camadas_shader()
			afirmar(float(mat_fundo_fase.get_shader_parameter("cinzas_forca")) == 1.0 and float(mat_chao_shader.get_shader_parameter("cinzas_forca")) == 1.0 and float(mat_frente_shader.get_shader_parameter("cinzas_forca")) == 1.0, "grade gotico ligado em fundo, chao e frente nas Cinzas")
			afirmar(camada_nevoa_fundo.visible and float(mat_nevoa_fundo.get_shader_parameter("alpha_max")) > 0.9, "nevoa indigo de fundo ligada nas Cinzas")
			iniciar_fase(15)
			definir_plano(true, false)
			afirmar(is_equal_approx(forca_atmosfera_alvo(), 0.9), "atmosfera 0.9 na Cidade das Fendas (neon legivel)")
			definir_plano(false, false)
			afirmar(forca_atmosfera_alvo() == 0.0, "atmosfera desliga ao voltar para a Luz")
			atmosfera_forca = 0.0
			atualizar_camadas_shader()
			afirmar(float(mat_fundo_fase.get_shader_parameter("cinzas_forca")) == 0.0 and not camada_nevoa_fundo.visible, "grade e nevoa zerados na Luz (visual intocado)")
			entrar_vila()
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
			for i in 90: # tempo p/ atravessar tambem em tela 2400 (20:9)
				atualizar_mundo(1.0 / 60.0)
			afirmar(tela_x(pos.x) < tela.x * 0.45, "segurando esquerda ele volta atravessando a tela")
			afirmar(absf(camera_x - cam_antes) < 80.0, "camera nao gruda nele ao voltar")
			joy_vec = Vector2(0, 1)
			var lane_antes := pos.y
			for i in 30:
				atualizar_mundo(1.0 / 60.0)
			afirmar(pos.y > lane_antes + 60.0, "profundidade da faixa responde ao joystick")
			joy_ativo = false; joy_vec = Vector2.ZERO
			# SPAWN 100x: nunca no portal, atras dele, botoes ou joystick
			iniciar_fase(0)
			var spawn_ok := 0
			for i in 100:
				pos.x = 400.0 + pseudo(i * 13 + 5) * 4300.0
				camera_x = clampf(pos.x - tela.x * pseudo(i * 7 + 2), 0.0, maxf(0.0, mundo_largura - tela.x))
				var sx_teste := x_spawn_seguro(pos.x + (1500.0 if i % 2 == 0 else -1500.0))
				var sx_tela_teste := tela_x(sx_teste)
				if sx_teste <= portal_x - 300.0 and (sx_tela_teste < -160.0 or sx_tela_teste > tela.x + 160.0):
					spawn_ok += 1
			afirmar(spawn_ok == 100, "spawn 100x fora do portal/botoes/joystick (%d/100)" % spawn_ok)
			# FUNDOS ANIMADOS 0.8.6: shader dele sobre o fundo HD, layer -2
			iniciar_fase(3)
			atualizar_camadas_shader()
			afirmar(camada_fundo_fase.layer == -2 and camada_fundo_fase.visible, "fundo animado montanha em CanvasLayer -2")
			afirmar(mat_fundo_fase.get_shader_parameter("mascara") != null and mat_fundo_fase.get_shader_parameter("mascara2") != null and mat_fundo_fase.get_shader_parameter("nuvens") != null, "mascaras e nuvens da montanha carregadas")
			afirmar(float(mat_fundo_fase.get_shader_parameter("vel_nuvens")) > 0.0 and float(mat_fundo_fase.get_shader_parameter("vel_agua")) > 0.0, "montanha com nuvens passando e cachoeira animada")
			afirmar(rect_fundo_fase.texture.resource_path.contains("base-hd"), "montanha usa base HD sem nuvens (ceu repintado)")
			iniciar_fase(0)
			atualizar_camadas_shader()
			afirmar(float(mat_fundo_fase.get_shader_parameter("vel_nuvens")) == 0.0 and float(mat_fundo_fase.get_shader_parameter("ondular_ceu")) > 0.0, "floresta so ondula de leve, sem camada de nuvens (ressalva dele)")
			plano_cinzas = true
			atualizar_camadas_shader()
			afirmar(float(mat_fundo_fase.get_shader_parameter("estrelas")) > 0.0, "floresta Cinzas com estrelas")
			plano_cinzas = false
			iniciar_fase(9)
			atualizar_camadas_shader()
			afirmar(rect_fundo_fase.texture.resource_path.contains("lago-luz-base-hd"), "lago usa base HD sem nuvens (perto do sol paradas)")
			entrar_vila()
			atualizar_camadas_shader()
			afirmar(camada_fundo_vila.layer == -2 and float(mat_fundo_vila.get_shader_parameter("vel_nuvens")) > 0.0, "vila-menu com nuvens passando em layer -2")
			# ATO 5: fundo animado do palacio, chao de marmore e frente propria
			iniciar_fase(12)
			atualizar_camadas_shader()
			afirmar(fundo_fase_atual == "fundo-palacio-salao-luz" and camada_fundo_fase.layer == -2, "salao do palacio animado em CanvasLayer -2")
			afirmar(mat_fundo_fase.get_shader_parameter("mascara") != null and mat_fundo_fase.get_shader_parameter("mascara2") != null and float(mat_fundo_fase.get_shader_parameter("raios_sol")) > 0.0, "vitrais com luz do sol e estandartes ao vento")
			afirmar(rect_chao_shader.texture.resource_path.contains("chao-palacio-luz") and rect_chao_shader.texture.get_width() == 2048, "chao de marmore/tapete 2048 rolando pela camera")
			afirmar(rect_frente_shader.texture.resource_path.contains("frente-palacio"), "frente do palacio (coluna/candelabro) em parallax")
			afirmar(float(mat_chao_shader.get_shader_parameter("velocidade")) == 0.0, "chao do palacio sem TIME autonomo")
			plano_cinzas = true
			atualizar_camadas_shader()
			afirmar(fundo_fase_atual == "fundo-palacio-salao-cinzas" and float(mat_fundo_fase.get_shader_parameter("relampago")) > 0.0 and rect_chao_shader.texture.resource_path.contains("chao-palacio-cinzas"), "salao Cinzas com relampago nos vitrais e marmore rachado")
			plano_cinzas = false
			# 5-2: troca forcada no meio sincroniza plano/selo/objetivo
			iniciar_fase(13)
			onda_atual = 2 # ondas restantes: objetivo nao vira portal aberto
			pos.x = 3300.0
			atualizar_mundo(0.016)
			afirmar(plano_cinzas and plano_aviso == "VALE DAS CINZAS" and objetivo.contains("CINZAS"), "5-2 quebra os vitrais p/ Cinzas sincronizado [plano=%s selo=%s obj=%s troca=%.0f pos=%.0f estado=%s]" % [str(plano_cinzas), plano_aviso, objetivo, troca_forcada_x, pos.x, estado])
			atualizar_camadas_shader()
			afirmar(fundo_fase_atual == "fundo-palacio-salao-cinzas", "fundo da 5-2 acompanha a troca forcada")
			# elite bloqueia de frente; giro quebra a guarda
			nivel = 11
			iniciar_fase(13)
			onda_atual = ondas.size()
			pos = Vector2(1500, 150); facing = 1
			criar_inimigo("guarda_elite", "luz", 1680.0, 150.0)
			inimigos[-1].dir = -1; inimigos[-1].estado = "perseguir"
			var hp_elite: float = inimigos[-1].hp
			ultimo_critico = false
			ferir_inimigo(inimigos[-1], 100.0, 80.0)
			afirmar(absf((hp_elite - inimigos[-1].hp) - 25.0) < 0.01 and inimigos[-1].estado == "perseguir", "elite bloqueia de frente: 100 vira 25 sem interromper")
			hp_elite = inimigos[-1].hp
			mp = mp_max(); giro_cd = 0.0
			usar_giro()
			afirmar(hp_elite - inimigos[-1].hp > 60.0, "giro quebra a guarda do elite (dano cheio)")
			# mago teleporta quando encurralado e atira luz telegrafada
			inimigos.clear(); projeteis.clear()
			criar_inimigo("mago_palacio", "luz", pos.x + 200.0, pos.y)
			inimigos[-1].cd_teleporte = 0.0
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].estado == "teleporte" and absf(inimigos[-1].x - pos.x) > 420.0, "mago some pela fenda quando encurralado")
			inimigos[-1].estado = "preparar"; inimigos[-1].t = 99.0
			atualizar_inimigos(0.016)
			var luzes := 0
			for pr3 in projeteis:
				if pr3.tipo == "luz": luzes += 1
			afirmar(luzes == 1, "mago dispara projetil de luz ambar")
			# guarda de lanca: estocada longa x varrida curta
			inimigos.clear()
			criar_inimigo("guarda_lanca", "luz", pos.x + 220.0, pos.y)
			inimigos[-1].cd = 0.0; inimigos[-1].estado = "perseguir"
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].estado == "preparar" and inimigos[-1].variante == "estocada", "guarda telegrafa a estocada de longe")
			inimigos[-1].x = pos.x + 130.0; inimigos[-1].estado = "perseguir"; inimigos[-1].cd = 0.0
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].variante == "varrida", "guarda telegrafa a varrida de perto")
			# ATO 6: fundo animado futuro, chao pedra/circuitos, frente propria
			iniciar_fase(15)
			atualizar_camadas_shader()
			afirmar(fundo_fase_atual == "fundo-futuro-luz" and camada_fundo_fase.layer == -2 and camada_chao_shader.layer == -1, "Cidade das Fendas animada em -2, chao em -1")
			afirmar(mat_fundo_fase.get_shader_parameter("mascara") != null and mat_fundo_fase.get_shader_parameter("mascara2") != null and float(mat_fundo_fase.get_shader_parameter("vel_nuvens")) > 0.0 and float(mat_fundo_fase.get_shader_parameter("vel_agua")) > 0.0, "futuro Luz: nuvens passando, cachoeira e portais ondulando")
			afirmar(rect_chao_shader.texture.resource_path.contains("chao-futuro-luz") and rect_chao_shader.texture.get_width() == 2048 and float(mat_chao_shader.get_shader_parameter("velocidade")) == 0.0, "chao pedra/circuitos 2048 rolando so pela camera, sem TIME")
			afirmar(rect_frente_shader.texture.resource_path.contains("frente-futuro"), "frente esparsa do futuro em parallax")
			plano_cinzas = true
			atualizar_camadas_shader()
			afirmar(fundo_fase_atual == "fundo-futuro-cinzas" and float(mat_fundo_fase.get_shader_parameter("relampago")) > 0.0 and float(mat_fundo_fase.get_shader_parameter("estrelas")) > 0.0 and rect_chao_shader.texture.resource_path.contains("chao-futuro-cinzas"), "futuro Cinzas: relampago, estrelas e neon mais forte")
			plano_cinzas = false
			# slime neon bonita nas ondas da 6-1/6-2, fora do chefe
			var neon_61 := 0
			for onda_n in ondas:
				for item_n in onda_n.lista:
					if item_n[0] == "geleia_neon": neon_61 += 1
			afirmar(neon_61 >= 4, "slime neon entre as ondas da 6-1 (%d)" % neon_61)
			# 6-2: troca forcada no meio sincroniza plano/selo/fundo/objetivo
			iniciar_fase(16)
			onda_atual = 2
			pos.x = 3400.0
			atualizar_mundo(0.016)
			afirmar(plano_cinzas and plano_aviso == "VALE DAS CINZAS" and objetivo.contains("CINZAS") and not objetivo.contains("VITRAIS"), "6-2 feixes arrancam p/ Cinzas sincronizado [obj=%s]" % objetivo)
			atualizar_camadas_shader()
			afirmar(fundo_fase_atual == "fundo-futuro-cinzas", "fundo da 6-2 acompanha a troca forcada")
			# automato: pisao telegrafado de perto, superarmadura, area curta
			nivel = 13
			iniciar_fase(15)
			onda_atual = ondas.size()
			pos = Vector2(1500, 150); facing = 1; hp = hp_max(); invencivel_t = 0.0
			criar_inimigo("automato", "luz", pos.x + 150.0, pos.y)
			inimigos[-1].cd = 0.0; inimigos[-1].estado = "perseguir"
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].estado == "preparar" and inimigos[-1].variante == "pisao", "automato telegrafa o pisao de perto")
			var hp_aut: float = inimigos[-1].hp
			ferir_inimigo(inimigos[-1], 60.0, 200.0)
			afirmar(inimigos[-1].hp < hp_aut and inimigos[-1].estado == "preparar", "superarmadura leve: pisao nao interrompe ao apanhar")
			inimigos[-1].x = pos.x + 150.0; inimigos[-1].lane = pos.y; inimigos[-1].t = 99.0
			var hp_antes_pisao := hp
			atualizar_inimigos(0.016)
			afirmar(hp < hp_antes_pisao, "pisao do automato fere em area curta")
			inimigos.clear(); projeteis.clear()
			criar_inimigo("automato", "luz", pos.x + 235.0, pos.y)
			inimigos[-1].cd = 0.0; inimigos[-1].estado = "perseguir"
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].variante == "corte_energia", "automato telegrafa o corte de energia de longe")
			# drone: plasma telegrafado, recua encurralado, sobrecarga de perto
			inimigos.clear(); projeteis.clear()
			criar_inimigo("drone", "luz", pos.x + 560.0, pos.y)
			inimigos[-1].estado = "preparar"; inimigos[-1].variante = "plasma"; inimigos[-1].t = 99.0
			atualizar_inimigos(0.016)
			var plasmas := 0
			for pr_p in projeteis:
				if pr_p.tipo == "plasma": plasmas += 1
			afirmar(plasmas == 1, "drone dispara projetil de plasma roxo")
			inimigos[-1].x = pos.x + 240.0; inimigos[-1].estado = "perseguir"; inimigos[-1].cd = 5.0
			camera_x = pos.x - 1100.0 # camera acompanhando, como em jogo
			var x_drone_antes: float = inimigos[-1].x
			for i in 60:
				atualizar_inimigos(1.0 / 60.0)
			afirmar(inimigos[-1].x > x_drone_antes + 120.0, "drone recua quando encurralado")
			inimigos[-1].x = pos.x + 260.0; inimigos[-1].lane = pos.y; inimigos[-1].estado = "perseguir"; inimigos[-1].cd = 0.0
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].variante == "sobrecarga", "drone telegrafa sobrecarga quando o Lior cola")
			# temponauta: flecha de tempo desacelera 2s; teleporte encurralado
			inimigos.clear(); projeteis.clear()
			hp = hp_max(); invencivel_t = 0.0; lentidao_t = 0.0
			criar_inimigo("temponauta", "luz", pos.x + 620.0, pos.y)
			inimigos[-1].estado = "preparar"; inimigos[-1].variante = "flecha_tempo"; inimigos[-1].t = 99.0
			atualizar_inimigos(0.016)
			var flechas_tempo := 0
			for pr_t in projeteis:
				if pr_t.tipo == "tempo": flechas_tempo += 1
			afirmar(flechas_tempo == 1, "temponauta dispara flecha de tempo azul telegrafada")
			projeteis[0].x = pos.x; projeteis[0].lane = pos.y
			atualizar_projeteis(0.016)
			afirmar(lentidao_t > 1.8, "flecha de tempo desacelera o Lior por 2s (%.1fs)" % lentidao_t)
			joy_ativo = true; joy_vec = Vector2(1, 0); vel = Vector2.ZERO; queda_t = -1.0
			for i in 50:
				atualizar_mundo(1.0 / 60.0)
			afirmar(vel.x > 120.0 and vel.x < 320.0, "lento anda a ~45%% sem travar os controles (vel %.0f)" % vel.x)
			# sem segunda flecha no meio da espera: o que se mede aqui e
			# a lentidao expirando sozinha (o disparo ja foi afirmado)
			inimigos.clear(); projeteis.clear()
			joy_ativo = false; joy_vec = Vector2.ZERO
			for i in 140:
				atualizar_mundo(1.0 / 60.0)
			afirmar(lentidao_t <= 0.0, "lentidao termina sozinha e volta ao normal")
			inimigos.clear()
			criar_inimigo("temponauta", "luz", pos.x + 200.0, pos.y)
			inimigos[-1].cd_teleporte = 0.0
			atualizar_inimigos(0.016)
			afirmar(inimigos[-1].estado == "teleporte" and absf(inimigos[-1].x - pos.x) > 420.0, "temponauta teleporta em engrenagens quando encurralado")
			# PORTAL SELADO SOLIDO: empurrando dos dois lados nao atravessa
			iniciar_fase(0)
			onda_atual = ondas.size()
			criar_inimigo("geleia", "cinzas", 900.0, 100.0) # mantem portal fechado
			pos = Vector2(portal_x - 430.0, 205.0)
			joy_ativo = true; joy_vec = Vector2(1, 0)
			for i in 200:
				atualizar_mundo(1.0 / 60.0)
			afirmar(not portal_aberto and pos.x <= portal_x - 140.0 and pos.x > portal_x - 220.0, "portal selado barra o Lior vindo da esquerda (x=%d portal=%d)" % [int(pos.x), int(portal_x)])
			pos = Vector2(portal_x + 430.0, 205.0)
			joy_vec = Vector2(-1, 0)
			for i in 200:
				atualizar_mundo(1.0 / 60.0)
			afirmar(pos.x >= portal_x + 180.0 and pos.x < portal_x + 270.0, "portal selado barra o Lior vindo da direita (x=%d portal=%d)" % [int(pos.x), int(portal_x)])
			# inimigo tambem nao atravessa nem nasce atras do portal
			inimigos.clear()
			criar_inimigo("fogo", "luz", portal_x + 500.0, 150.0)
			afirmar(inimigos[0].x <= portal_x - 300.0, "inimigo nunca nasce atras do portal")
			joy_ativo = false; joy_vec = Vector2.ZERO
			# PORTAL ABRE FORA DA TELA: objetivo unico + indicador de borda
			iniciar_fase(0)
			onda_atual = ondas.size()
			inimigos.clear()
			aviso = ""; aviso_t = 0.0; aviso_fila.clear()
			pos.x = 600.0; camera_x = 0.0
			atualizar_mundo(0.016)
			afirmar(portal_aberto and portal_fora_da_vista(tela), "portal abre fora da tela com indicador de borda")
			afirmar(alpha_portal_zona(tela, tela.x - 300.0) < 0.5 and alpha_portal_zona(tela, tela.x / 2.0) == 1.0, "portal clareia atras dos botoes e fica inteiro no meio (0.9.6)")
			# 0.9.8 portal frontal dele: fino, colado no final, luz preta fechado
			afirmar(PORTAL_ALT < 560.0 and portal_largura() < 400.0, "portal lateral mais fino que a amostra (alt %d larg %d)" % [int(PORTAL_ALT), int(portal_largura())])
			afirmar(portal_x >= mundo_largura - 480.0 and portal_x + portal_largura() * (1.0 - PORTAL_ABERTURA_FRAC) <= mundo_largura - 120.0, "portal inteiro colado no final sem sair do mundo (0.9.8)")
			afirmar(PORTAL_LANE >= 190.0, "base do portal assentada no chao sem sombra (0.9.8)")
			afirmar(tex("res://assets/ui/portal-frontal-fechado.png") != null and tex("res://assets/ui/portal-frontal-aberto-luz.png") != null and tex("res://assets/ui/portal-frontal-aberto-cinzas.png") != null, "3 formas do portal frontal carregam")
			afirmar(objetivo.begins_with("PORTAL ABERTO") and aviso_t <= 0.0, "abertura sem banner duplicado (so o objetivo no topo)")
			# PES: ciclo de correr 6 tempos fecha em ~312px de distancia
			iniciar_fase(0)
			onda_atual = ondas.size()
			criar_inimigo("geleia", "cinzas", 900.0, 100.0)
			pos.x = 1200.0; anim_t = 0.0; vel = Vector2.ZERO
			joy_ativo = true; joy_vec = Vector2(1, 0)
			var tempos_vistos := {}
			var x_inicio_pes := pos.x
			for i in 300:
				atualizar_mundo(1.0 / 60.0)
				if absf(vel.x) > 320.0:
					tempos_vistos[int(anim_t / 52.0) % 6] = true
				if anim_t >= 312.0:
					break
			afirmar(tempos_vistos.size() >= 5, "correr mostra os tempos do ciclo (%d/6)" % tempos_vistos.size())
			afirmar(pos.x - x_inicio_pes >= 300.0 and pos.x - x_inicio_pes <= 360.0, "ciclo de correr fecha com a distancia, sem deslizar (%dpx)" % int(pos.x - x_inicio_pes))
			joy_ativo = false; joy_vec = Vector2.ZERO
			# SHADER rolagem: menu atras da UI, frente da fase sem TIME
			afirmar(camada_fundo_vila.layer == -2 and camada_ambiente_menu.layer == -1, "vila em CanvasLayer -2 e ambiente -1 atras das placas")
			afirmar(float(mat_frente_shader.get_shader_parameter("velocidade")) == 0.0, "primeiro plano rola so pela camera, sem TIME autonomo")
			atualizar_camadas_shader()
			afirmar(absf(float(mat_frente_shader.get_shader_parameter("offset_x")) - camera_x * 1.16 / 768.0) < 0.001, "offset do shader alimentado pela posicao da camera")
			# 0.8.5: fundo HD em layer -2 e chao pintado em layer -1, sem TIME
			afirmar(camada_fundo_fase.layer == -2 and camada_chao_shader.layer == -1, "fundo HD em -2 e chao novo em -1, atras dos personagens")
			afirmar(float(mat_chao_shader.get_shader_parameter("velocidade")) == 0.0, "chao rola so pela camera, sem TIME autonomo")
			var tile_w_teste := 2048.0 * (-rect_chao_shader.offset_top) / 576.0
			afirmar(absf(float(mat_chao_shader.get_shader_parameter("offset_x")) - camera_x / tile_w_teste) < 0.001, "offset do chao alimentado pela posicao da camera")
			afirmar(rect_fundo_fase.texture != null and rect_fundo_fase.texture.get_width() >= 2560, "fundo da fase em alta resolucao (2560px+)")
			afirmar(rect_chao_shader.texture != null and rect_chao_shader.texture.get_width() == 2048, "tile de chao pintado em 2048px")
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
			inimigos.clear(); chefe = {} # cenario limpo: spawn nao desvia de chefe velho
			atualizar_botoes_touch(tela)
			var rect_corte: Rect2 = botoes_touch["rolar"] # botao na altura da faixa de combate
			pos.y = 140.0 # lane deterministica: inimigo atras do botao Rolar
			criar_inimigo("geleia", "luz", camera_x + rect_corte.get_center().x, pos.y)
			var alpha_atras := alpha_controle(Rect2(rect_corte.get_center() - Vector2(65, 65), Vector2(130, 130)), tela)
			afirmar(alpha_atras < 0.6 and alpha_atras >= 0.55, "botao clareia com inimigo atras, sem quase sumir (piso 0.55) [alpha=%.2f inimigo_tela=%s centro=%s plano=%s]" % [alpha_atras, str(Vector2(tela_x(inimigos[0].x), tela_y(inimigos[0].lane, tela) - 100.0)) if inimigos.size() > 0 else "sem", str(rect_corte.get_center()), str(plano_cinzas)])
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
			combo_t = 1.0
			atacar()
			afirmar(lunge_vel > 400.0, "golpe avanca com lunge para o inimigo")
			for i in 20:
				atualizar_mundo(1.0 / 60.0)
			afirmar(pos.x > x_antes_lunge + 90.0, "lunge aproxima de verdade do inimigo")
			afirmar(combo_t < 1.0, "golpe no ar nao renova a janela do combo (so acertando)")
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
			# 0.8.7 COMBO UNICO: 34 acertos, um contador so, pop contido,
			# placa justa ao texto e longe de objetivo/pausa/barra do chefe
			iniciar_fase(2)
			combo = 0; combo_t = 0.0; combo_pop_t = 0.0
			for i in 34:
				registrar_combo()
			afirmar(combo == 34 and texto_combo() == "34 COMBO", "combo alto conta num contador unico (34)")
			afirmar(escala_pop_combo() <= 1.121, "pop do combo contido em +12%% (%.3f)" % escala_pop_combo())
			for t_combo in [Vector2(2400, 1080), Vector2(2220, 1080)]:
				var rc := rect_combo_hud(t_combo)
				var larg_texto := fonte.get_string_size(texto_combo(), HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x
				afirmar(larg_texto <= rc.size.x - 40.0, "texto do combo cabe na placa em %s" % str(t_combo))
				afirmar(not rc.intersects(Rect2(t_combo.x / 2.0 - 500, 58, 1140, 54)), "combo longe do objetivo em %s" % str(t_combo))
				afirmar(not rc.intersects(Rect2(t_combo.x - 128, 64, 104, 104)), "combo longe da pausa em %s" % str(t_combo))
				afirmar(not rc.intersects(rect_hud_chefe(t_combo)), "combo longe da barra do chefe em %s" % str(t_combo))
			zerar_combo()
			afirmar(combo == 0 and combo_t == 0.0 and combo_pop_t == 0.0, "combo reseta limpo ao expirar/zerar")
			# 0.8.7 HUD DO CHEFE: nome/barra inteiros no topo, sem colidir
			chefe.hp = chefe.hp_max * 0.62
			chefe_hp_fantasma = chefe.hp_max * 0.8
			for t_chefe in [Vector2(2400, 1080), Vector2(2220, 1080)]:
				var rh := rect_hud_chefe(t_chefe)
				afirmar(rh.position.x >= 420.0 and rh.position.x + rh.size.x <= t_chefe.x - 220.0 and rh.position.y >= 240.0 and rh.position.y + rh.size.y <= 360.0, "barra do chefe inteira na area segura do topo em %s" % str(t_chefe))
				afirmar(fonte.get_string_size(str(chefe.nome).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fonte_nome_chefe(t_chefe)).x <= rh.size.x - 56.0, "nome do chefe inteiro legivel em %s" % str(t_chefe))
				atualizar_botoes_touch(t_chefe)
				var colide_botao := false
				for nome_b in botoes_touch:
					if rh.intersects(botoes_touch[nome_b]):
						colide_botao = true
				afirmar(not colide_botao, "barra do chefe sem colidir com botoes/pausa em %s" % str(t_chefe))
			afirmar(chefe_hp_fantasma > chefe.hp, "fantasma de dano recente atras do valor atual")
			# 0.8.7 SEPARACAO: onda cheia nasce deslocada e se afasta
			iniciar_fase(6)
			onda_atual = ondas.size()
			pos = Vector2(1500, 140)
			camera_x = 400.0
			invencivel_t = 99.0
			for i in 6:
				criar_inimigo("saqueador", "luz", 1900.0, 140.0)
			var dist_spawn := 99.0
			for i in inimigos.size():
				for j in range(i + 1, inimigos.size()):
					dist_spawn = minf(dist_spawn, distancia_normalizada(inimigos[i].x, inimigos[i].lane, inimigos[j].x, inimigos[j].lane, raio_pessoal("saqueador"), raio_pessoal("saqueador")))
			afirmar(dist_spawn >= 0.85, "spawn ja nasce deslocado, sem empilhar (dist %.2f)" % dist_spawn)
			# forca empilhamento exato e confere a separacao continua
			for e in inimigos:
				e.x = 1900.0; e.lane = 140.0; e.estado = "recuperar"; e.t = 0.0; e.cd = 99.0
			for i in 240:
				for e in inimigos:
					e.estado = "recuperar"; e.t = 0.0; e.cd = 99.0
				atualizar_inimigos(1.0 / 60.0)
			var dist_final := 99.0
			for i in inimigos.size():
				for j in range(i + 1, inimigos.size()):
					dist_final = minf(dist_final, distancia_normalizada(inimigos[i].x, inimigos[i].lane, inimigos[j].x, inimigos[j].lane, raio_pessoal("saqueador"), raio_pessoal("saqueador")))
			afirmar(dist_final >= 0.82, "saqueadores empilhados se separam de verdade (dist %.2f)" % dist_final)
			# 0.8.7 NUMEROS: faixas distintas no mesmo ponto, teto simultaneo
			numeros.clear()
			for i in 8:
				adicionar_numero({"x": 1900.0, "lane": 140.0, "altura": 280.0, "texto": str(20 + i), "t": 0.0, "cor": Color.WHITE, "tam": 58})
			var faixas := {}
			for n in numeros:
				faixas[int(n.faixa)] = true
			afirmar(faixas.size() >= 5, "numeros de dano em faixas distintas no mesmo ponto (%d)" % faixas.size())
			for i in 30:
				adicionar_numero({"x": 900.0 + i * 30.0, "lane": 120.0, "altura": 280.0, "texto": "9", "t": 0.0, "cor": Color.WHITE, "tam": 58})
			afirmar(numeros.size() <= 12, "numeros simultaneos limitados p/ multidao legivel (%d)" % numeros.size())
			numeros.clear()
			# 0.8.7 PORTAL COM INIMIGO VIVO: chefe cai, portal segue selado
			iniciar_fase(8)
			onda_atual = ondas.size() # apoio ja disparado e limpo no caminho
			criar_inimigo("saqueador", "luz", chefe.x - 420.0, chefe.lane)
			criar_inimigo("saqueador", "cinzas", chefe.x + 420.0, chefe.lane)
			ferir_chefe(99999.0)
			afirmar(chefe.morto and not portal_aberto, "chefe cai mas portal segue selado com invocacoes vivas")
			afirmar(objetivo.contains("2 INIMIGOS RESTANTES"), "objetivo conta os restantes: " + objetivo)
			definir_plano(false) # fase 2 arrastou p/ Cinzas; jogador volta p/ Luz
			atualizar_objetivo_restantes()
			ferir_inimigo(inimigos[0], 9999.0, 0.0)
			afirmar(not portal_aberto and objetivo.contains("USE A BÚSSOLA"), "restante do outro plano pede a bussola: " + objetivo)
			ferir_inimigo(inimigos[1], 9999.0, 0.0)
			afirmar(portal_aberto and objetivo == "ENTRE NO PORTAL", "limpou tudo, portal abre")
			# 0.8.7 ENTRADA NO PORTAL: visivel na frente ate o vortice
			pos = Vector2(portal_x - 300.0, 205.0)
			camera_x = clampf(pos.x - tela.x * 0.42, 0.0, mundo_largura)
			concluir_fase()
			afirmar(portal_transicao_t >= 0.0 and portal_entrada_pos.x == portal_x - 300.0, "entrada guarda a origem do Lior")
			for i in 24:
				atualizar_mundo(1.0 / 60.0)
			afirmar(pos.x > portal_x - 120.0 and absf(pos.y - PORTAL_LANE) < 45.0, "Lior avanca ate o centro do portal (x=%d)" % int(pos.x))
			teste_entrar_portal()
			afirmar(estado == "resultado" and resultado.vitoria, "entrada termina no resultado")
			# 0.8.7 PLANO SINCRONIZADO na fase 2 do chefe
			iniciar_fase(2)
			definir_plano(false)
			plano_aviso = "REINO DA LUZ"; plano_aviso_t = 1.5
			aviso = "TEXTO VELHO"; aviso_t = 2.0; aviso_fila = ["OUTRO VELHO"]
			ferir_chefe(chefe.hp_max * 0.55)
			atualizar_camadas_shader()
			afirmar(plano_cinzas and plano_aviso == "VALE DAS CINZAS", "selo troca junto com o plano forcado")
			afirmar(fundo_fase_atual == nome_fundo_atual(), "fundo animado sincronizado com o plano (%s)" % fundo_fase_atual)
			afirmar(objetivo.contains("VALE DAS CINZAS") and aviso.contains("VALE DAS CINZAS") and aviso_fila.is_empty(), "objetivo e evento dizem Cinzas, sem texto velho na fila")
		"save":
			nivel = 3; xp = 40; moedas = 777; fases_liberadas = 2; estrelas = [3, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			salvar_progresso()
			nivel = 1; moedas = 0; fases_liberadas = 1; estrelas = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			carregar_progresso()
			afirmar(nivel == 3 and moedas == 777 and fases_liberadas == 2 and estrelas[0] == 3, "save lateral restaura progresso")
			# save antigo da 0.7.1: 3 estrelas e Ato 1 completo (fases_liberadas=3)
			var cfg := ConfigFile.new()
			cfg.set_value("lateral", "nivel", 4)
			cfg.set_value("lateral", "fases_liberadas", 3)
			cfg.set_value("lateral", "estrelas", [3, 2, 1])
			cfg.save("user://save-lateral.cfg")
			carregar_progresso()
			afirmar(estrelas.size() == 27 and estrelas[2] == 1, "save antigo ganha 27 espacos de estrela (18+9 extras)")
			afirmar(fase_desbloqueada(18) and not fase_desbloqueada(19), "extra do Ato 1 abre com chefe vencido; a do Ato 2 segue travada")
			afirmar(fases_liberadas >= 4, "save antigo com Ato 1 completo abre o Ato 2")
			var cfg2 := ConfigFile.new()
			cfg2.set_value("lateral", "fases_liberadas", 9)
			cfg2.set_value("lateral", "estrelas", [3, 3, 3, 3, 3, 3, 3, 3, 2])
			cfg2.save("user://save-lateral.cfg")
			carregar_progresso()
			afirmar(fases_liberadas >= 10, "save com Ato 3 completo abre o Ato 4")
			# save da 0.8.7 com 36 estrelas: 5-1 ja desbloqueada, nada perdido
			var cfg3 := ConfigFile.new()
			cfg3.set_value("lateral", "nivel", 11)
			cfg3.set_value("lateral", "moedas", 4321)
			cfg3.set_value("lateral", "fases_liberadas", 12)
			cfg3.set_value("lateral", "estrelas", [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3])
			cfg3.save("user://save-lateral.cfg")
			carregar_progresso()
			var soma_estrelas := 0
			for e3 in estrelas: soma_estrelas += e3
			afirmar(estrelas.size() == 27 and soma_estrelas == 36 and moedas == 4321 and total_estrelas() == 36, "36 estrelas e progresso preservados na 0.9.4")
			afirmar(fases_liberadas >= 13 and proxima_fase_jogavel() == 12, "quem completou a 4-3 entra com a 5-1 desbloqueada e selo nela")
			# save da 0.8.10 com a 5-3 completa: 6-1 desbloqueada com selo
			var cfg4 := ConfigFile.new()
			cfg4.set_value("lateral", "nivel", 13)
			cfg4.set_value("lateral", "moedas", 5678)
			cfg4.set_value("lateral", "fases_liberadas", 15)
			cfg4.set_value("lateral", "estrelas", [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2])
			cfg4.save("user://save-lateral.cfg")
			carregar_progresso()
			var total_estrelas6 := 0
			for e6 in estrelas: total_estrelas6 += e6
			afirmar(estrelas.size() == 27 and total_estrelas6 == 44 and moedas == 5678, "save da 0.8.10 preserva estrelas/moedas na 0.9.4")
			afirmar(fases_liberadas >= 16 and proxima_fase_jogavel() == 15, "quem completou a 5-3 entra com a 6-1 desbloqueada e selo nela")
			# save da 0.9.3 com campanha completa (18 espacos, 54 estrelas):
			# migra p/ 27 sem perder nada e as 9 extras ja entram abertas
			var cfg5 := ConfigFile.new()
			cfg5.set_value("lateral", "nivel", 15)
			cfg5.set_value("lateral", "moedas", 9999)
			cfg5.set_value("lateral", "fases_liberadas", 18)
			cfg5.set_value("lateral", "estrelas", [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3])
			cfg5.save("user://save-lateral.cfg")
			carregar_progresso()
			afirmar(estrelas.size() == 27 and total_estrelas() == 54 and moedas == 9999 and fases_liberadas == 18, "save 0.9.3 completo migra p/ 27 espacos sem perder estrela/moeda")
			var extras_abertas := 0
			for i_x in range(18, 27):
				if fase_desbloqueada(i_x): extras_abertas += 1
			afirmar(extras_abertas == 9, "quem venceu todos os chefes entra com as 9 extras abertas (%d)" % extras_abertas)
			afirmar(fase_desbloqueada(24) and fase_desbloqueada(25) and fase_desbloqueada(26), "Escadaria Real, Defesa da Vila e Terraco dos Portais abertos apos Rurik/Guardiao")
			afirmar(proxima_fase_jogavel() == -1, "campanha completa nao aponta extra como PROXIMA")
			vol_musica = 0.5; sombra_suave = false; salvar_ajustes()
			vol_musica = 0.9; sombra_suave = true; carregar_ajustes()
			afirmar(absf(vol_musica - 0.5) < 0.01 and not sombra_suave, "ajustes mantidos, inclusive SOMBRA DESLIGADA")
			sombra_suave = true; salvar_ajustes()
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
			afirmar(particulas.is_empty() and numeros.is_empty() and recompensas_fx.is_empty() and fenda_fx_t < 0.0 and portal_transicao_t < 0.0, "resultado limpo, sem riscos da transicao sobre o painel")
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
			onda_atual = ondas.size() # apoio limpo no caminho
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
			# portal selado com invocacao viva, abre ao limpar (regra 0.8.7)
			iniciar_fase(8)
			onda_atual = ondas.size()
			criar_inimigo("saqueador", "luz", chefe.x - 420.0, chefe.lane)
			ferir_chefe(99999.0)
			afirmar(chefe.morto and not portal_aberto and objetivo.contains("INIMIGO RESTANTE"), "playthrough: portal selado com saqueador vivo")
			ferir_inimigo(inimigos[-1], 9999.0, 0.0)
			afirmar(portal_aberto, "playthrough: portal abre ao limpar o restante")
			# BALANCEAMENTO 0.8.7: HP por ato, ondas, chefes, duracao estimada
			for fid_b in 18:
				iniciar_fase(fid_b)
				if FASES[fid_b].chefe != "":
					afirmar(ondas.size() == 1 and chefe.hp_max >= 1360.0, "fase de chefe %s com onda de apoio e HP novo %.0f" % [FASES[fid_b].nome, chefe.hp_max])
				else:
					afirmar(ondas.size() == 5, "fase %s com 5 ondas (era 4)" % FASES[fid_b].nome)
			iniciar_fase(0)
			afirmar(absf(fator_hp_inimigo("saqueador") - 1.5) < 0.01 and absf(fator_hp_inimigo("gargula") - 1.8) < 0.01, "Ato 1: comum +50%%, elite +80%%")
			iniciar_fase(10)
			afirmar(absf(fator_hp_inimigo("saqueador") - 2.0) < 0.01 and absf(fator_hp_inimigo("pedra") - 2.1) < 0.01, "Ato 4: comum +100%%, elite +110%%")
			iniciar_fase(12)
			afirmar(absf(fator_hp_inimigo("guarda_lanca") - 2.15) < 0.01 and absf(fator_hp_inimigo("guarda_elite") - 2.25) < 0.01, "Ato 5: comum +115%%, elite +125%% sobre a base antiga")
			iniciar_fase(15)
			afirmar(absf(fator_hp_inimigo("drone") - 2.3) < 0.01 and absf(fator_hp_inimigo("automato") - 2.4) < 0.01, "Ato 6: comum +130%%, automato +140%% sobre a base antiga")
			# slime redonda sem pernas em praticamente toda fase
			var fases_com_slime := 0
			for fid_s in 18:
				iniciar_fase(fid_s)
				var geleias_fase := 0
				for onda_s in ondas:
					for item_s in onda_s.lista:
						if item_s[0] in ["geleia", "geleia_neon"]: geleias_fase += 1
				if geleias_fase >= 1: fases_com_slime += 1
				if fid_s % 3 != 2:
					afirmar(geleias_fase >= 2, "slime presente na fase %s (%d nas ondas)" % [FASES[fid_s].nome, geleias_fase])
			afirmar(fases_com_slime >= 16, "slime em %d/18 fases (fora so de Rurik e Guardiao; neon no Ato 6)" % fases_com_slime)
			iniciar_fase(14)
			var geleias_rurik := 0
			for onda_r in ondas:
				for item_r in onda_r.lista:
					if item_r[0] == "geleia": geleias_rurik += 1
			afirmar(geleias_rurik == 0 and chefe.hp_max >= 4200.0 and chefe.hp_max <= 4600.0, "Rurik sem slime na luta, HP %.0f na curva do Ato 5" % chefe.hp_max)
			# comum fraco cai em 1 combo no ato dele; saqueador em combo+habilidade
			var combo_nv2 := (16.0 + 2.5) * 3.8
			afirmar(INIMIGOS.geleia.hp * 1.0 * 1.5 < combo_nv2, "geleia Ato 1 (%.0f HP) cai em 1 combo nv2 (%.0f)" % [INIMIGOS.geleia.hp * 1.5, combo_nv2])
			afirmar(INIMIGOS.saqueador.hp * 1.5 < combo_nv2 * 1.6, "saqueador Ato 1 (%.0f HP) cai em combo+habilidade, sem esponja" % (INIMIGOS.saqueador.hp * 1.5))
			afirmar(tempo_estrela_fase(0) == 270.0 and tempo_estrela_fase(14) == 420.0 and tempo_estrela_fase(17) == 450.0, "tempo da 3a estrela recalibrado (1-1: 4:30, 5-3: 7:00, 6-3: 7:30)")
			# duracao estimada: pool de HP / DPS efetivo (combo com uptime
			# e AoE) + troca de plano/cacada por onda + travessia
			for dados_fase in [[0, 2], [4, 5], [8, 7], [11, 9], [12, 11], [14, 12], [15, 13], [16, 14], [17, 15]]:
				var fid_e: int = dados_fase[0]
				var nv_e: int = dados_fase[1]
				iniciar_fase(fid_e)
				var pool := 0.0
				var total_inimigos := 0
				for onda_e in ondas:
					for item_e in onda_e.lista:
						pool += INIMIGOS[item_e[0]].hp * FASES[fid_e].mult * fator_hp_inimigo(item_e[0])
						total_inimigos += 1
				var eh_chefe := chefe.size() > 0
				if eh_chefe:
					pool += chefe.hp_max
					pool += 4.0 * (INIMIGOS[chefe.invoca].hp + INIMIGOS[chefe.invoca2].hp) / 2.0 * FASES[fid_e].mult * fator_hp_inimigo(chefe.invoca)
				var dano_nv := 16.0 + (nv_e - 1) * 2.5
				var segundos := pool / (dano_nv * (0.95 if eh_chefe else 1.15)) + ondas.size() * 10.0 + mundo_largura / 650.0
				print("BALANCEAMENTO %s nv%d: %d ondas, %d inimigos+chefe, pool %.0f HP, duracao estimada %d:%02d" % [FASES[fid_e].nome, nv_e, ondas.size(), total_inimigos, pool, int(segundos) / 60, int(segundos) % 60])
				afirmar(segundos > 85.0 and segundos < 330.0, "duracao estimada saudavel em %s (%.0fs)" % [FASES[fid_e].nome, segundos])
			# Atos 2 a 6 inteiros: ondas limpas -> portal; chefes derrotados
			for fid in [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]:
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
					if fid == 14:
						# chamado de guardas com limite de vivos
						chefe.padrao = 2; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var guardas := 0
						for e5 in inimigos:
							if e5.tipo == "guarda_lanca" and not e5.morto: guardas += 1
						afirmar(guardas == 2, "rurik chama 2 guardas de lanca")
						chefe.estado = "preparar"; chefe.t = 99.0
						criar_inimigo("guarda_lanca", "luz", chefe.x - 500.0, 100.0)
						criar_inimigo("guarda_lanca", "luz", chefe.x + 500.0, 180.0)
						atualizar_chefe(0.016)
						afirmar(vivos_total() == 4, "chamado do rurik respeita o limite de vivos")
						inimigos.clear(); projeteis.clear()
						# salto com pouso em area: onda dos dois lados
						pos.x = chefe.x - 700.0; pos.y = chefe.lane
						chefe.padrao = 1; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						for i in 40:
							atualizar_chefe(1.0 / 60.0)
						var ondas_pouso := 0
						for pr4 in projeteis:
							if pr4.tipo == "onda": ondas_pouso += 1
						afirmar(ondas_pouso == 2, "pouso do rurik gera onda dos dois lados")
						projeteis.clear()
					if fid == 17:
						# Guardiao: chamado de drones, limite, pulso na fase 2
						afirmar(chefe.hp_max >= 5000.0 and chefe.hp_max <= 5400.0 and chefe.altura > 432.0, "Guardiao HP %.0f e maior que o Rurik" % chefe.hp_max)
						chefe.padrao = 2; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						var drones_chamados := 0
						for e6 in inimigos:
							if e6.tipo == "drone" and not e6.morto: drones_chamados += 1
						afirmar(drones_chamados == 2 and inversao_t <= 0.0, "Guardiao chama 2 drones na fase 1, sem pulso ainda")
						chefe.estado = "preparar"; chefe.t = 99.0
						criar_inimigo("drone", "luz", chefe.x - 500.0, 100.0)
						criar_inimigo("drone", "luz", chefe.x + 500.0, 180.0)
						atualizar_chefe(0.016)
						afirmar(vivos_total() == 4, "chamado do Guardiao respeita o limite de vivos")
						inimigos.clear(); projeteis.clear()
						# salto com zona de pouso: onda dos dois lados
						pos.x = chefe.x - 760.0; pos.y = chefe.lane
						chefe.padrao = 1; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						for i in 40:
							atualizar_chefe(1.0 / 60.0)
						var ondas_guardiao := 0
						for pr6 in projeteis:
							if pr6.tipo == "onda": ondas_guardiao += 1
						afirmar(ondas_guardiao == 2, "pouso do Guardiao gera onda dos dois lados")
						projeteis.clear()
					onda_atual = ondas.size() # onda de apoio limpa no caminho ate o chefe
					ferir_chefe(chefe.hp_max * 0.55)
					afirmar(chefe.fase2 and plano_cinzas, "chefe %s vai para as Cinzas na 2a fase" % chefe.nome)
					if fid == 17:
						# pulso de tempo: aviso claro, inverte movimento/ataque
						# por 3s, pausa/pocao intactos, volta ao normal sozinho
						chefe.padrao = 2; chefe.estado = "preparar"; chefe.t = 99.0
						atualizar_chefe(0.016)
						afirmar(inversao_t > 2.8 and aviso.contains("INVERTIDOS"), "pulso avisa e inverte por 3s (%.1fs)" % inversao_t)
						var automatos_chamados := 0
						for e7 in inimigos:
							if e7.tipo == "automato" and not e7.morto: automatos_chamados += 1
						afirmar(automatos_chamados == 2, "fase 2 do Guardiao chama automatos")
						joy_ativo = true; joy_vec = Vector2(1, 0)
						afirmar(vetor_entrada().x < -0.9, "movimento invertido durante o pulso")
						facing = 1
						afirmar(dir_ataque() == -1, "direcao de ataque invertida durante o pulso")
						var pocoes_antes_pulso := pocoes_vida
						hp = hp_max() * 0.5
						usar_pocao_vida()
						afirmar(pocoes_vida == pocoes_antes_pulso - 1, "pocao NAO inverte no pulso")
						abrir_pausa()
						afirmar(estado == "pausa", "pausa NAO inverte no pulso")
						fechar_pausa()
						joy_ativo = false; joy_vec = Vector2.ZERO
						inimigos.clear(); projeteis.clear()
						for i in 200:
							atualizar_mundo(1.0 / 60.0)
						afirmar(inversao_t <= 0.0, "pulso termina sozinho, sem softlock")
						joy_ativo = true; joy_vec = Vector2(1, 0)
						afirmar(vetor_entrada().x > 0.9, "controles voltam ao normal apos o pulso")
						joy_ativo = false; joy_vec = Vector2.ZERO
					ferir_chefe(99999.0)
					afirmar(chefe.morto and portal_aberto, "chefe %s derrotado abre o portal" % chefe.nome)
				else:
					onda_atual = ondas.size()
					atualizar_mundo(0.016)
					afirmar(portal_aberto, "portal abre na fase %s" % FASES[fid].nome)
				teste_entrar_portal()
				afirmar(estado == "resultado" and resultado.vitoria, "fase %s completa" % FASES[fid].nome)
				afirmar(estrelas[fid] >= 1, "estrelas salvas na fase %s" % FASES[fid].nome)
			afirmar(fases_liberadas == 18, "atos 1 a 6 completos liberam tudo")
			afirmar(resultado.get("final", false), "vitoria sobre o Guardiao marca o final do Ato 6")
			toque_pressionado(rect_resultado_item(0, tela).get_center(), 1)
			afirmar(estado == "vila", "resultado VOLTAR A VILA no toque")
			# 0.9.4: as 9 extras jogaveis ate o portal, 6 ondas, slime
			# presente, inimigos nos dois planos, sem avancar a campanha
			for fid_x in range(18, 27):
				iniciar_fase(fid_x)
				var slimes_x := 0
				var planos_x := {}
				for onda_x in ondas:
					for item_x in onda_x.lista:
						if item_x[0] in ["geleia", "geleia_neon"]: slimes_x += 1
						planos_x[item_x[1]] = true
				afirmar(ondas.size() == 6 and slimes_x >= 2 and planos_x.has("luz") and planos_x.has("cinzas"), "extra %s: 6 ondas, slime x%d, dois planos" % [FASES[fid_x].nome, slimes_x])
				onda_atual = ondas.size()
				atualizar_mundo(0.016)
				afirmar(portal_aberto, "portal abre ao limpar a extra %s" % FASES[fid_x].nome)
				teste_entrar_portal()
				afirmar(estado == "resultado" and resultado.vitoria and estrelas[fid_x] >= 1, "extra %s completa e salva estrela" % FASES[fid_x].nome)
			afirmar(fases_liberadas == 18, "extras nao avancam nem travam a campanha principal")
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 300.0, "moedas": 900, "fase": 18}
			afirmar(resultado_itens()[0] == "Próxima fase" and proxima_extra_apos(18) == 19, "resultado de extra oferece a proxima extra desbloqueada")
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 300.0, "moedas": 900, "fase": 26}
			afirmar(resultado_itens() == ["Fases", "Voltar à vila"], "ultima extra sem proxima: FASES/VOLTAR, sem botao morto")
			iniciar_fase(18); definir_plano(true, false)
			afirmar(forca_atmosfera_alvo() == 1.0, "clima gotico cheio nas Cinzas da extra do Ato 1")
			iniciar_fase(24); definir_plano(true, false)
			afirmar(forca_atmosfera_alvo() == 1.0, "clima gotico cheio nas Cinzas da Escadaria Real")
			iniciar_fase(25); definir_plano(true, false)
			afirmar(forca_atmosfera_alvo() == 1.0, "clima gotico cheio na noite da Defesa da Vila")
			iniciar_fase(26); definir_plano(true, false)
			afirmar(absf(forca_atmosfera_alvo() - 0.9) < 0.01, "Terraco dos Portais com 0.9 como a Cidade das Fendas")
	print("TESTE ", teste_modo, ": ", teste_ok, "/", teste_total)
	get_tree().quit(0 if teste_ok == teste_total else 1)

func preparar_shot() -> void:
	var base_shot := shot_nome.replace("-2220", "")
	usar_touch = base_shot.begins_with("extra-") or base_shot in ["selecao-094", "resultado-extra", "defesa-portal-botoes", "combate", "fenda-luz", "fenda-cinzas", "chefe", "portal", "portal-fechado", "portal-cinzas", "portal-fechado-cinzas", "portal-abertura", "portal-encostado", "floresta-luz", "floresta-cinzas", "montanha-luz", "montanha-cinzas", "ruinas-luz", "ruinas-cinzas", "chefe-gargula", "gargula-portal", "chefe-pedra", "lago-luz", "lago-cinzas", "deserto-luz", "deserto-cinzas", "chefe-malakhor", "chefe-malakhor-cinzas", "combo-alto", "chefe-barra", "portal-entrada", "chefe-cinzas", "portal-selado-restante", "palacio-salao", "palacio-vitrais-cinzas", "rurik-luz", "rurik-cinzas", "futuro-luz", "futuro-cinzas", "guardiao-luz", "guardiao-cinzas", "slime-neon", "sombra-palacio-atual", "sombra-palacio-sem", "sombra-palacio-suave", "sombra-floresta-atual", "sombra-floresta-sem", "sombra-floresta-suave", "sombra-cinzas-atual", "sombra-cinzas-sem", "sombra-cinzas-suave", "andar1", "andar2", "andar3", "combo1", "combo2", "combo3", "esquerda", "dano", "queda", "morte", "giro", "rolar"]
	if base_shot.begins_with("extra-"):
		var mapa_extra := {"extra-lanternas": 18, "extra-torre": 19, "extra-portao": 20, "extra-terraco": 21, "extra-lago": 22, "extra-desfiladeiro": 23, "extra-escadaria": 24, "extra-defesa": 25, "extra-portais": 26}
		var chave_extra := base_shot.replace("-luz", "").replace("-cinzas", "").replace("-fechado", "").replace("-aberto", "")
		iniciar_fase(int(mapa_extra.get(chave_extra, 18)))
		onda_atual = 1; invencivel_t = 99.0
		pos = Vector2(1750, 150)
		camera_x = 820.0
		var tipos_shot: Array = ondas[0].lista
		for k in mini(4, tipos_shot.size()):
			criar_inimigo(tipos_shot[k][0], "cinzas" if base_shot.ends_with("-cinzas") else "luz", 1980.0 + k * 230.0, 95.0 + (k % 3) * 45.0)
			inimigos[-1].estado = "perseguir"
		if base_shot.ends_with("-cinzas"):
			definir_plano(true, false)
			atmosfera_forca = forca_atmosfera_alvo()
			atualizar_camadas_shader()
		if base_shot.contains("-fechado") or base_shot.contains("-aberto"):
			# shot no portal lateral colado no fim da extra
			inimigos.clear()
			portal_aberto = base_shot.contains("-aberto")
			objetivo = "ENTRE NO PORTAL" if portal_aberto else "DERROTE AS ONDAS E ALCANCE O PORTAL"
			pos = Vector2(portal_x - 540.0, 165)
			camera_x = portal_x - (1360.0 if shot_nome.contains("-2220") else 1540.0)
			criar_inimigo("geleia_neon" if chave_extra in ["extra-defesa", "extra-portais"] else "geleia", "cinzas" if base_shot.ends_with("-cinzas") else "luz", portal_x - 820.0, 200.0)
		tempo = 2.35
		shot_congelado = true
		return
	match base_shot:
		"boot":
			pass # primeira tela apos abrir: vila-menu direto, sem toque
		"titulo":
			estado = "titulo"
		"intro-1", "intro-bussola", "intro-lior":
			estado = "intro"
			intro_i = 0 if base_shot == "intro-1" else (1 if base_shot == "intro-bussola" else 2)
		"menu", "vila-menu":
			entrar_vila()
			moedas = 342; pocoes_vida = 4; pocoes_mana = 3; nivel = 5; xp = 210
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
			moedas = 342; loja_aberta = "geral"
			loja_i = 0
		"ferreiro":
			entrar_vila()
			moedas = 342; loja_aberta = "ferreiro"
			loja_i = 0
		"ajustes":
			entrar_vila()
			estado_antes_pausa = "vila"; ajustes_i = 3; estado = "ajustes"
		"comojogar":
			entrar_vila()
			pausa_retorno_sub = false; estado = "comojogar"
		"portal", "portal-fechado", "portal-cinzas", "portal-fechado-cinzas", "portal-abertura", "portal-encostado":
			iniciar_fase(0)
			onda_atual = ondas.size()
			portal_aberto = not base_shot.contains("fechado") and base_shot != "portal-encostado"
			if base_shot == "portal-abertura":
				portal_abertura_t = 0.58
			plano_cinzas = base_shot.contains("cinzas")
			objetivo = "ENTRE NO PORTAL" if portal_aberto else "DERROTE AS ONDAS E ALCANCE O PORTAL"
			pos = Vector2(portal_x - 560.0, 150)
			if base_shot == "portal-encostado":
				# encostado no portal selado, na frente da base, sem sumir;
				# combo a esquerda e objetivo em madeira no mesmo shot
				pos = Vector2(portal_x - PORTAL_RAIO_X - 4.0, 208.0)
				facing = 1
				combo = 5; combo_t = 2.4
			camera_x = portal_x - (1360.0 if shot_nome.contains("-2220") else 1540.0)
			tempo = 2.35
			invencivel_t = 99.0
			shot_congelado = true
		"defesa-portal-botoes":
			# 0.9.6: Defesa com portal selado atras dos botoes da direita
			# (clareado + indicador), multidao e numeros em faixas
			iniciar_fase(25)
			onda_atual = 1; invencivel_t = 99.0
			pos = Vector2(portal_x - 1500.0, 160)
			camera_x = portal_x - (get_viewport_rect().size.x - 340.0)
			for dados in [["automato", -420.0, 120.0], ["automato", -240.0, 185.0], ["saqueador", -620.0, 150.0], ["geleia_neon", -820.0, 205.0]]:
				criar_inimigo(dados[0], "luz", portal_x + dados[1], dados[2])
				inimigos[-1].hp = inimigos[-1].hp_max * 0.6
				inimigos[-1].estado = "perseguir"
			combo = 21; combo_t = 2.6
			for i in 6:
				adicionar_numero({"x": portal_x - 420.0, "lane": 140.0, "altura": 340.0, "texto": str(31 + i * 7), "t": 0.05 * i, "cor": Color(1, 0.92, 0.55), "tam": 58})
			tempo = 2.35
			shot_congelado = true
		"combo-alto":
			# 0.8.7: contador unico 34, saqueadores separados com barras
			# proprias e numeros em faixas, sem nada empilhado
			iniciar_fase(6)
			onda_atual = 1; invencivel_t = 99.0
			pos = Vector2(1500, 150)
			camera_x = 620.0
			for dados in [[1880.0, 95.0], [2060.0, 175.0], [2240.0, 115.0]]:
				criar_inimigo("saqueador", "luz", dados[0], dados[1])
				inimigos[-1].hp = inimigos[-1].hp_max * 0.55
				inimigos[-1].estado = "perseguir"
			combo = 34; combo_t = 2.6; combo_pop_t = 0.10
			for i in 5:
				adicionar_numero({"x": 1970.0, "lane": 150.0, "altura": 300.0, "texto": str(24 + i * 3), "t": 0.08 * i, "cor": Color(1, 0.92, 0.55), "tam": 58})
			objetivo = "DERROTE AS ONDAS E ALCANCE O PORTAL"
			tempo = 2.35
			shot_congelado = true
		"chefe-barra":
			# 0.8.7: nome/barra da Vigilia inteiros no topo, fantasma atras
			iniciar_fase(2)
			invencivel_t = 99.0
			pos = Vector2(chefe.x - 680.0, 165)
			camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.40, 0.0, mundo_largura)
			chefe.hp = chefe.hp_max * 0.62
			chefe_hp_fantasma = chefe.hp_max * 0.82
			criar_inimigo("saqueador", "luz", chefe.x - 430.0, 205.0)
			inimigos[-1].hp = inimigos[-1].hp_max * 0.6
			combo = 18; combo_t = 2.8; combo_pop_t = 0.0
			tempo = 2.35
			shot_congelado = true
		"portal-entrada":
			# 0.8.7: Lior na frente do arco, a caminho do centro do vortice
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			portal_aberto = true
			objetivo = "ENTRE NO PORTAL"
			pos = Vector2(portal_x - 300.0, 205.0)
			camera_x = portal_x - (1360.0 if shot_nome.contains("-2220") else 1540.0)
			concluir_fase()
			for i in 27:
				atualizar_mundo(1.0 / 60.0)
			tempo = 2.35
			shot_congelado = true
		"chefe-cinzas":
			# 0.8.7: fase 2 forcada com selo/fundo/objetivo/evento em Cinzas
			iniciar_fase(2)
			invencivel_t = 99.0
			definir_plano(false)
			plano_aviso = "REINO DA LUZ"; plano_aviso_t = 1.5
			ferir_chefe(chefe.hp_max * 0.55)
			numeros.clear()
			plano_aviso_t = 9.0; aviso_t = 9.0 # timers vivos no frame do shot
			pos = Vector2(chefe.x - 680.0, 165)
			camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.40, 0.0, mundo_largura)
			combo = 12; combo_t = 2.8
			tempo = 2.35
			shot_congelado = true
		"portal-selado-restante":
			# 0.8.7: chefe caiu, saqueador vivo, portal selado e objetivo conta
			iniciar_fase(8)
			invencivel_t = 99.0
			criar_inimigo("saqueador", "luz", portal_x - 560.0, 175.0)
			ferir_chefe(99999.0)
			numeros.clear()
			pos = Vector2(portal_x - 980.0, 150)
			camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.40, 0.0, mundo_largura)
			tempo = 2.35
			shot_congelado = true
		"fases", "selecao-ato6", "selecao-094":
			entrar_vila()
			fases_liberadas = 18
			estrelas = [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 3, 2, 0, 3, 2, 0, 2, 3, 0]
			estado = "fases"
			fases_i = 25
		"resultado-extra":
			iniciar_fase(25)
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 287.0, "moedas": 1840, "fase": 25, "bonus": 390}
			resultado_i = 0
			estado = "resultado"
			shot_congelado = true
		"floresta-luz", "floresta-cinzas":
			iniciar_fase(0)
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(1800, 145)
			criar_inimigo("geleia", "luz", 2100, 170)
			criar_inimigo("saqueador", "luz", 2380, 115)
			if base_shot == "floresta-cinzas":
				plano_cinzas = true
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
		"gargula-portal":
			# 0.9.8: replica do print dele - Gargula Ancia nas Cinzas,
			# portal fechado inteiro visivel, sem sombra, sem escadinha
			iniciar_fase(5)
			definir_plano(true, false)
			atmosfera_forca = forca_atmosfera_alvo()
			atualizar_camadas_shader()
			onda_atual = ondas.size(); invencivel_t = 99.0
			pos = Vector2(portal_x - 900.0, 165)
			chefe.x = portal_x - 1420.0
			chefe.hp = chefe.hp_max * 0.94
			chefe.cd = 99.0
			criar_inimigo("geleia", "cinzas", portal_x - 760.0, 205.0)
			camera_x = portal_x - (1360.0 if shot_nome.contains("-2220") else 1540.0)
			objetivo = "DERROTE A GARGULA ANCIA"
			tempo = 2.35
			shot_congelado = true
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
		"palacio-salao":
			iniciar_fase(12)
			onda_atual = 1; invencivel_t = 99.0
			pos = Vector2(1700, 155)
			criar_inimigo("guarda_lanca", "luz", 2050, 130)
			criar_inimigo("mago_palacio", "luz", 2400, 105)
			criar_inimigo("geleia", "luz", 1420, 200)
			criar_inimigo("geleia", "luz", 2280, 195)
			combo = 9; combo_t = 2.6
			tempo = 2.35
			shot_congelado = true
		"palacio-vitrais-cinzas":
			iniciar_fase(13)
			onda_atual = 3; invencivel_t = 99.0
			definir_plano(true, false)
			objetivo = "OS VITRAIS QUEBRARAM. TERMINE A GALERIA NAS CINZAS"
			pos = Vector2(3600, 155)
			criar_inimigo("guarda_elite", "cinzas", 3980, 130)
			criar_inimigo("mago_palacio", "cinzas", 4320, 105)
			criar_inimigo("geleia", "cinzas", 3320, 200)
			combo = 14; combo_t = 2.6
			tempo = 2.35
			shot_congelado = true
		"rurik-luz", "rurik-cinzas":
			iniciar_fase(14)
			invencivel_t = 99.0
			pos = Vector2(chefe.x - 720.0, 160)
			chefe.hp = chefe.hp_max * (0.42 if base_shot == "rurik-cinzas" else 0.78)
			chefe_hp_fantasma = chefe.hp_max * 0.85
			chefe.cd = 99.0
			criar_inimigo("guarda_lanca", "luz" if base_shot == "rurik-luz" else "cinzas", chefe.x - 430.0, 205.0)
			combo = 16; combo_t = 2.6
			if base_shot == "rurik-cinzas":
				chefe.fase2 = true
				definir_plano(true, false)
				objetivo = "DERROTE CAPITÃO RURIK NO VALE DAS CINZAS"
				chefe.estado = "preparar"; chefe.padrao = 1; chefe.t = 0.3
			tempo = 2.35
			shot_congelado = true
		"sombra-palacio-atual", "sombra-palacio-sem", "sombra-palacio-suave", "sombra-floresta-atual", "sombra-floresta-sem", "sombra-floresta-suave", "sombra-cinzas-atual", "sombra-cinzas-sem", "sombra-cinzas-suave":
			# grade A/B/C do teste de sombra: mesmo trecho, so a sombra muda
			sombra_modo_teste = "atual" if base_shot.ends_with("atual") else ("sem" if base_shot.ends_with("sem") else "suave")
			if base_shot.contains("palacio"):
				iniciar_fase(12)
				pos = Vector2(1700, 165)
				criar_inimigo("guarda_lanca", "luz", 2050, 150)
				criar_inimigo("geleia", "luz", 1420, 205)
			elif base_shot.contains("floresta"):
				iniciar_fase(0)
				pos = Vector2(1700, 165)
				criar_inimigo("saqueador", "luz", 2050, 150)
				criar_inimigo("geleia", "luz", 1420, 205)
			else:
				iniciar_fase(12)
				definir_plano(true, false)
				pos = Vector2(1700, 165)
				criar_inimigo("guarda_lanca", "cinzas", 2050, 150)
				criar_inimigo("geleia", "cinzas", 1420, 205)
			onda_atual = ondas.size(); invencivel_t = 99.0
			tempo = 2.35
			shot_congelado = true
		"futuro-luz":
			iniciar_fase(15)
			onda_atual = 1; invencivel_t = 99.0
			pos = Vector2(1700, 155)
			criar_inimigo("automato", "luz", 2080, 135)
			criar_inimigo("drone", "luz", 2420, 105)
			criar_inimigo("geleia_neon", "luz", 1420, 205)
			criar_inimigo("geleia_neon", "luz", 2280, 200)
			combo = 9; combo_t = 2.6
			tempo = 2.35
			shot_congelado = true
		"futuro-cinzas":
			iniciar_fase(16)
			onda_atual = 3; invencivel_t = 99.0
			definir_plano(true, false)
			objetivo = "OS FEIXES ARRANCAM A TORRE PARA O VALE DAS CINZAS"
			pos = Vector2(3600, 155)
			criar_inimigo("temponauta", "cinzas", 4020, 120)
			criar_inimigo("automato", "cinzas", 4380, 150)
			criar_inimigo("geleia_neon", "cinzas", 3320, 205)
			lentidao_t = 1.4
			combo = 12; combo_t = 2.6
			tempo = 2.35
			shot_congelado = true
		"slime-neon":
			iniciar_fase(15)
			onda_atual = 1; invencivel_t = 99.0
			pos = Vector2(1700, 165)
			criar_inimigo("geleia_neon", "luz", 1980, 190)
			criar_inimigo("geleia_neon", "luz", 2260, 130)
			criar_inimigo("drone", "luz", 2480, 105)
			tempo = 2.35
			shot_congelado = true
		"guardiao-luz", "guardiao-cinzas":
			iniciar_fase(17)
			invencivel_t = 99.0
			pos = Vector2(chefe.x - 760.0, 160)
			chefe.hp = chefe.hp_max * (0.42 if base_shot == "guardiao-cinzas" else 0.78)
			chefe_hp_fantasma = chefe.hp_max * 0.85
			chefe.cd = 99.0
			criar_inimigo("drone" if base_shot == "guardiao-luz" else "automato", "luz" if base_shot == "guardiao-luz" else "cinzas", chefe.x - 460.0, 205.0)
			combo = 16; combo_t = 2.6
			if base_shot == "guardiao-cinzas":
				chefe.fase2 = true
				definir_plano(true, false)
				objetivo = "DERROTE GUARDIÃO DO RELÓGIO NO VALE DAS CINZAS"
				chefe.estado = "preparar"; chefe.padrao = 2; chefe.t = 0.3
				inversao_t = 2.4
				tempo = 2.35
			shot_congelado = true
		"resultado-ato6":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 402.0, "moedas": 2310, "fase": 17, "bonus": 345, "final": true}
			estado = "resultado"
		"resultado-ato5":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 402.0, "moedas": 2310, "fase": 14, "bonus": 290}
			estado = "resultado"
		"resultado":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 187.0, "moedas": 214, "fase": 0, "bonus": 40}
			estado = "resultado"
		"vitoria":
			resultado = {"vitoria": true, "estrelas": 3, "tempo": 412.0, "moedas": 1450, "fase": 11, "bonus": 235}
			estado = "resultado"
		"pausa":
			iniciar_fase(0)
			pos = Vector2(1500, 140)
			criar_inimigo("saqueador", "luz", 1750, 130)
			abrir_pausa()
	if not (base_shot.contains("portal") or base_shot.begins_with("extra-")):
		camera_x = clampf(pos.x - get_viewport_rect().size.x * 0.42, 0.0, maxf(0.0, mundo_largura - get_viewport_rect().size.x + 460.0))
	queue_redraw()
