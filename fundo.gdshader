shader_type canvas_item;
// Fundo animado do Fabricio (pacote fundos_animados_godot_2 + passo a
// passo), adaptado aos fundos HD 2560x1440 da 0.8.5: amplitudes e
// frequencias escaladas por `escala` (tam.x/1344), estrelas desenhadas
// como pontos cintilantes so no ceu, cor do relampago configuravel.
// mascara:  R ceu, G cachoeira, B lago
// mascara2: R vento (degrade: forte na ponta, preto na base), G relampago
// nuvens: camada transparente repetivel; na base as nuvens foram
// apagadas repintando o ceu (floresta so ondula de leve, sem camada;
// no lago as nuvens perto do sol ficam paradas na base).

uniform sampler2D mascara : filter_linear;
uniform sampler2D mascara2 : filter_linear;
uniform sampler2D nuvens : filter_linear, repeat_enable;
uniform vec2 tam;
uniform vec4 luz_pos[16];  // x, y, raio, forca (px da imagem HD)
uniform vec4 luz_cor[16];  // cor, velocidade do pulso
uniform float vel_nuvens = 0.0;
uniform float ondular_ceu = 0.0;
uniform float forca_vento = 3.0;
uniform float vel_agua = 80.0;
uniform float estrelas = 0.0;
uniform float limite_estrelas = 0.0;
uniform float raios_sol = 0.0;
uniform float relampago = 0.0;
uniform vec3 cor_relampago : source_color = vec3(0.55, 0.7, 1.0);
uniform float alpha_nuvens = 1.0;
uniform vec2 calor;
uniform float cinzas_forca = 0.0; // 0.9.3 clima gotico so nas Cinzas

float ruido(vec2 c) { return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float escala = tam.x / 1344.0;
	vec2 p = UV * tam;
	vec3 m = texture(mascara, UV).rgb;
	vec2 m2 = texture(mascara2, UV).rg;
	vec2 q = p;
	// vento: balanco por faixa vertical, forte onde a mascara e clara
	float fase = floor(p.x / (130.0 * escala)) * 1.7;
	q.x += (sin(TIME * 1.6 + fase) + 0.35 * sin(TIME * 3.7 + fase + p.y * 0.05 / escala))
		* forca_vento * escala * m2.r;
	// ceu ondulando de leve (floresta: so isto, sem camada de nuvens)
	q += vec2(sin(p.y * 0.035 / escala + TIME * 0.7),
		sin(p.x * 0.018 / escala + TIME * 0.5)) * ondular_ceu * escala * m.r;
	// lago ondulando
	if (m.b > 0.5) {
		vec2 r = p + vec2(sin(p.y * 0.19 / escala - TIME * 2.5) * 2.5 * escala,
			sin(p.x * 0.05 / escala + TIME * 1.7) * escala);
		if (texture(mascara, r / tam).b > 0.5) q = r;
	}
	// calor do deserto tremulando
	if (p.y > calor.x && p.y < calor.y) {
		q.x += sin(p.y * 0.3 / escala - TIME * 5.0) * 1.1 * escala;
	}
	vec4 cor = texture(TEXTURE, q / tam);

	// cachoeira descendo (dois ciclos cruzados, como no pacote dele)
	if (m.g > 0.5) {
		float ciclo = 30.0 * escala;
		float a = fract(TIME * vel_agua * escala / ciclo);
		float b = fract(a + 0.5);
		vec2 pa = p - vec2(0.0, a * ciclo);
		vec2 pb = p - vec2(0.0, b * ciclo);
		if (texture(mascara, pa / tam).g < 0.5) pa = p;
		if (texture(mascara, pb / tam).g < 0.5) pb = p;
		cor = mix(texture(TEXTURE, pa / tam), texture(TEXTURE, pb / tam), abs(a * 2.0 - 1.0));
	}
	// brilho cintilante na agua
	if (m.b > 0.5) {
		float c = sin(p.x * 0.11 / escala + TIME * 1.9) * sin(p.y * 0.6 / escala - TIME * 2.6);
		cor.rgb += smoothstep(0.86, 1.0, c) * 0.20;
	}
	// nuvens passando, recortadas pela mascara do ceu (passam atras
	// de torre/picos/arvores), sumindo nas bordas p/ nao ter emenda
	if (vel_nuvens > 0.0 && m.r > 0.01) {
		float x = fract(UV.x - TIME * vel_nuvens / tam.x);
		vec4 n = texture(nuvens, vec2(x, UV.y));
		cor.rgb = mix(cor.rgb, n.rgb, n.a * alpha_nuvens * m.r
			* smoothstep(0.0, 0.02, x) * smoothstep(1.0, 0.98, x));
	}
	// estrelas cintilando so no ceu escuro
	if (estrelas > 0.0 && p.y < limite_estrelas && m.r > 0.05) {
		vec2 celula = floor(p / (7.0 * escala));
		float h = ruido(celula);
		if (h > 0.93) {
			vec2 centro = (celula + vec2(ruido(celula + 7.0), ruido(celula + 13.0))) * 7.0 * escala;
			float d = distance(p, centro);
			float cintila = 0.45 + 0.55 * sin(TIME * 3.0 + h * 40.0);
			cor.rgb += vec3(0.85, 0.88, 1.0) * smoothstep(2.6 * escala, 0.0, d)
				* cintila * estrelas * m.r;
		}
	}
	// relampago: clarão na regiao da mascara2.g + pulso geral sutil
	if (relampago > 0.0) {
		float t = mod(TIME + 3.0, 5.0);
		float flash = exp(-t * 9.0) + 0.7 * exp(-abs(t - 0.35) * 14.0);
		float claro = smoothstep(0.45, 0.9, max(cor.g, cor.b));
		cor.rgb += cor_relampago * m2.g * claro * (flash * 0.85 + 0.05 * sin(TIME * 17.0));
		cor.rgb *= 1.0 + flash * 0.22;
	}
	// raios de sol diagonais suaves
	if (raios_sol > 0.0) {
		float faixa = sin((p.x + p.y * 0.55) * 0.028 / escala + TIME * 0.35)
			* sin((p.x + p.y * 0.55) * 0.011 / escala - TIME * 0.2);
		cor.rgb += vec3(1.0, 0.95, 0.7) * max(faixa, 0.0) * 0.11
			* smoothstep(600.0 * escala, 0.0, p.y);
	}
	// luzes dos marcos (lanternas, janela, tochas, cristais) com pulso
	for (int i = 0; i < 16; i++) {
		if (luz_pos[i].w <= 0.0) continue;
		float g = smoothstep(luz_pos[i].z, 0.0, distance(p, luz_pos[i].xy));
		float v = luz_cor[i].w;
		float pulso = 0.7 + 0.2 * sin(TIME * v + float(i)) + 0.1 * sin(TIME * v * 2.3);
		cor.rgb += luz_cor[i].rgb * g * luz_pos[i].w * pulso;
	}
	// 0.9.3: grade gotico aprovado do Vale das Cinzas sobre o fundo
	// (personagens/portal/HUD fora daqui): roxo/neon puxa p/ azul
	// indigo/abismo, dessatura e escurece com a distancia (topo),
	// luz ambar existente protegida como ponto quente raro, vinheta
	// suave. Forca 0 = fundo aprovado byte a byte como antes.
	if (cinzas_forca > 0.001) {
		float f = clamp(cinzas_forca, 0.0, 1.0);
		vec3 c = cor.rgb;
		float luma = dot(c, vec3(0.299, 0.587, 0.114));
		float ambar = smoothstep(0.08, 0.35, c.r - c.b)
			* smoothstep(0.25, 0.55, c.r) * (1.0 - smoothstep(0.75, 0.95, c.g));
		vec3 frio = mix(c, vec3(luma), 0.45);
		frio = vec3(frio.r * 0.62, frio.g * 0.82, frio.b * 1.18 + 0.03);
		frio *= mix(0.80, 1.0, smoothstep(0.0, 0.75, UV.y));
		frio = mix(vec3(0.05, 0.09, 0.16), frio, 0.92);
		cor.rgb = mix(c, mix(frio, c * vec3(1.06, 0.99, 0.86), ambar * 0.85), f);
		float d = distance(UV, vec2(0.5, 0.46));
		cor.rgb *= 1.0 - f * 0.26 * smoothstep(0.45, 0.95, d);
	}
	COLOR = cor;
}
