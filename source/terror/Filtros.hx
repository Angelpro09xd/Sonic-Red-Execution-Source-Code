package terror;

import flixel.system.FlxAssets.FlxShader;

/** Filtros de pantalla: uno distinto para cada canción. Comparten `uniform`s para que Terror.hx los maneje igual. **/
class Filtros
{
	public static function crear(n:String):Dynamic
	{
		return switch (n) {
			case 'cinta': new CintaShader();
			case 'venas': new VenasShader();
			case 'lapida': new LapidaShader();
			case 'termica': new TermicaShader();
			case 'sangre': new SangreShader();
			case 'ceniza': new CenizaShader();
			case 'panico': new PanicoShader();
			case 'negativo': new NegativoShader();
			case 'vigilancia': new VigilanciaShader();
			case 'lluvia': new LluviaShader();
			case 'ahogo': new AhogoShader();
			case 'zootropo': new ZootropoShader();
			case 'roto': new RotoShader();
			default: null;
		}
	}
}

/** Old friend: una cinta casera que alguien grabó encima. **/
class CintaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float t = floor(uTime * 24.0); float y = uv.y;
			float pista = smoothstep(0.06, 0.0, abs(y - fract(uTime * 0.11))) + smoothstep(0.03, 0.0, abs(y - fract(uTime * 0.043 + 0.4)));
			vec2 q = uv; q.x += (hash(vec2(floor(y * 240.0), t)) - 0.5) * (0.0022 + 0.05 * pista * uFuerza) + sin(y * 9.0 + uTime) * 0.0012;
			q.y += step(0.985, hash(vec2(t * 0.25, 2.0))) * 0.03;
			vec3 c = cam(q); float l = lum(c); vec3 b = (cam(q - vec2(0.008, 0.0)) + cam(q - vec2(0.014, 0.001)) + cam(q + vec2(0.006, 0.0))) / 3.0;
			col = vec3(l) + (b - lum(b)) * 0.72; col = mix(col, col * vec3(1.02, 0.96, 0.80), 0.8) * 0.94 + vec3(0.03, 0.02, 0.05);
			col += (hash(vec2(floor(uv.x * 420.0), floor(y * 260.0)) + t) - 0.5) * (0.12 + 0.6 * pista);
			col += step(0.9965, hash(vec2(floor(uv.x * 46.0) + t, floor(y * 260.0)))) * 0.55 * uFuerza;
			col *= 0.90 + 0.10 * sin(y * 1500.0); col *= smoothstep(1.15, 0.35, length(p));
			float cara = step(0.93, hash(vec2(floor(uTime * 1.7), 8.0))) * step(0.5, fract(uTime * 12.0)); col = mix(col, vec3(1.0 - l) * vec3(0.3, 0.32, 0.6), cara * 0.5 * uFuerza);
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** One friend one enemy: oscuridad con venas que crecen y ojos que se abren. **/
class VenasShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			vec3 c = cam(uv); float l = lum(c); col = mix(vec3(l) * vec3(0.55, 0.62, 0.85), c, 0.30) * 0.72;
			float bor = smoothstep(0.30, 0.98, length(p * vec2(0.86, 1.1))) ; float cre = bor * (1.05 + 0.25 * uBeat) * uFuerza;
			float v = 1.0 - abs(fbm(p * 5.0 + fbm(p * 3.0) * 1.6) * 2.0 - 1.0); float fina = 1.0 - abs(fbm(p * 11.0 + 4.0) * 2.0 - 1.0);
			float ven = smoothstep(0.90 - 0.10 * cre, 0.985, v) + 0.6 * smoothstep(0.94, 0.99, fina); ven *= smoothstep(0.15, 0.75, cre);
			col = mix(col, vec3(0.32, 0.0, 0.03) * (0.6 + 0.9 * uBeat), clamp(ven, 0.0, 1.0)); col *= 1.0 - 0.75 * bor;
			vec2 g = p * 5.0; vec2 id = floor(g); vec2 f = fract(g) - 0.5; float h = hash(id + 3.0); float ab = smoothstep(0.35, 0.65, sin(uTime * (0.4 + h) + h * 40.0)) * step(0.62, h) * smoothstep(0.55, 0.8, length(p));
			f.x += (h - 0.7) * 0.6; float ojo = smoothstep(0.02, 0.0, abs(f.y) - 0.10 * ab * (1.0 - pow(abs(f.x) / 0.19, 2.0))) * step(abs(f.x), 0.19) * ab;
			vec3 iris = mix(vec3(0.75, 0.70, 0.62), vec3(0.8, 0.02, 0.03), smoothstep(0.075, 0.06, length(f))); iris = mix(iris, vec3(0.0), smoothstep(0.035, 0.025, length(f))); col = mix(col, iris, ojo * 0.9);
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Fists and Tails: visto a través de cuarzo, con nombres grabados que se encienden. **/
class LapidaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			vec2 g = p * vec2(3.2, 2.4); g.x += g.y * 0.5; vec2 id = floor(g); vec2 f = fract(g); float tri = step(f.x, f.y); vec2 n = vec2(hash(id + tri * 7.0), hash(id + tri * 3.0 + 11.0)) - 0.5;
			float r = smoothstep(0.28, 0.85, length(p)); vec2 d = n * 0.075 * r * uFuerza * (1.0 + uBeat * 0.6);
			col = vec3(cam(uv + d * 1.25).r, cam(uv + d).g, cam(uv + d * 0.75).b); float l = lum(col);
			col = mix(col, l * vec3(0.55, 0.95, 1.15), 0.42); float e = min(min(f.x, f.y), min(min(1.0 - f.x, 1.0 - f.y), abs(f.x - f.y)));
			col += vec3(0.35, 0.9, 1.0) * smoothstep(0.02, 0.0, e) * r * (0.12 + 0.35 * uBeat); col *= 0.82 + 0.4 * (n.x + 0.5) * r + 0.18 * (1.0 - r);
			vec2 k = uv * vec2(64.0, 24.0); vec2 ki = floor(k); vec2 kf = fract(k); float gl = step(0.45, hash(floor(kf * vec2(3.0, 5.0)) + ki * 9.0)) * step(0.12, kf.x) * step(kf.x, 0.88) * step(0.15, kf.y);
			col += vec3(0.3, 0.95, 1.0) * gl * smoothstep(0.62, 0.95, length(p)) * smoothstep(0.55, 0.9, noise(vec2(ki.x * 0.2 - uTime, ki.y * 0.4))) * 0.35 * uFuerza;
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Death egg: el reactor te mira con su cámara térmica. **/
class TermicaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			vec2 px = vec2(256.0, 144.0); vec2 q = (floor(uv * px) + 0.5) / px; vec3 c = mix(cam(q), cam(uv), 0.45); float l = clamp(lum(c) * 1.15 + (c.r - c.b) * 0.18, 0.0, 1.0); l = pow(l, 0.85);
			vec3 a = mix(vec3(0.02, 0.0, 0.10), vec3(0.32, 0.02, 0.45), smoothstep(0.0, 0.28, l)); a = mix(a, vec3(0.90, 0.16, 0.12), smoothstep(0.25, 0.52, l)); a = mix(a, vec3(1.0, 0.70, 0.12), smoothstep(0.50, 0.76, l)); a = mix(a, vec3(1.0, 1.0, 0.86), smoothstep(0.76, 1.0, l));
			col = mix(cam(uv), a, 0.72 * uFuerza); col *= 0.88 + 0.12 * step(0.5, fract(uv.y * 120.0)); float barr = fract(uv.y - uTime * 0.18); col += vec3(1.0, 0.5, 0.2) * smoothstep(0.985, 1.0, barr) * 0.45;
			vec2 m = p - vec2(sin(uTime * 0.8) * 0.36, cos(uTime * 1.1) * 0.12); float d = length(m); float ret = smoothstep(0.004, 0.0, abs(d - 0.15 + 0.03 * uBeat)) * step(0.35, abs(sin(atan(m.y, m.x) * 2.0 + uTime))) + smoothstep(0.003, 0.0, min(abs(m.x), abs(m.y))) * step(0.11, d) * step(d, 0.20);
			col = mix(col, vec3(0.7, 1.0, 1.0), ret * 0.85); col *= smoothstep(1.25, 0.55, length(p));
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Eclipse carmesí: tinta negra y sangre que escurre por el cristal. **/
class SangreShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float cx = floor(uv.x * 46.0); float h = hash(vec2(cx, 4.0)); float baja = fract(uTime * (0.035 + 0.07 * h) + h * 7.0) * 1.5 - 0.15; float fx = fract(uv.x * 46.0) - 0.5;
			float hilo = smoothstep(0.32, 0.10, abs(fx + sin(uv.y * 24.0 + h * 9.0) * 0.12)) * step(uv.y, baja) * step(0.52, h); float gota = smoothstep(0.042, 0.02, length(vec2(fx / 46.0 * 1.7778, (uv.y - baja) * 0.7) * vec2(2.0, 1.0))) * step(0.52, h);
			float s = max(hilo * smoothstep(baja - 0.75, baja, uv.y), gota) * uFuerza; vec3 c = cam(uv + vec2(fx * 0.02 * s, 0.03 * s)); float l = lum(c);
			float cor = smoothstep(0.16, 0.62, l); float roj = clamp((c.r - max(c.g, c.b)) * 2.4, 0.0, 1.0);
			col = mix(vec3(cor) * vec3(0.90, 0.84, 0.80), vec3(0.86, 0.03, 0.04) * (0.25 + cor), clamp(roj + 0.35, 0.0, 1.0)); col = mix(c, col, 0.74);
			col = mix(col, vec3(0.38, 0.0, 0.015) + vec3(0.6, 0.2, 0.2) * smoothstep(0.05, 0.16, fx) * 0.3, s * 0.86); col *= 1.0 - 0.7 * smoothstep(0.45, 1.05, length(p));
			float cu = smoothstep(0.035, 0.0, uv.y - 0.045 - 0.05 * fbm(vec2(uv.x * 7.0, uTime * 0.06))); col = mix(col, vec3(0.28, 0.0, 0.01), cu * uFuerza);
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Fire: la película arde desde los bordes y nieva ceniza. **/
class CenizaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			vec2 q = uv + (vec2(noise(uv * 14.0 + vec2(0.0, uTime * 3.0)), noise(uv * 14.0 + vec2(9.0, uTime * 3.0))) - 0.5) * 0.012 * (1.0 + uBeat) * uv.y; vec3 c = cam(q); float l = lum(c);
			col = mix(c, mix(vec3(0.10, 0.04, 0.03), vec3(1.0, 0.72, 0.36), l), 0.66);
			float bor = min(min(uv.x, 1.0 - uv.x) * 1.4, min(uv.y, 1.0 - uv.y)); float qu = bor * 3.6 + (fbm(p * 6.0 + vec2(0.0, uTime * 0.12)) - 0.5) * 0.85 - 0.10 * uBeat;
			col = mix(col, vec3(0.03, 0.015, 0.01), smoothstep(0.24, 0.12, qu) * uFuerza); col += vec3(1.0, 0.38, 0.05) * smoothstep(0.07, 0.0, abs(qu - 0.24)) * (0.9 + 0.6 * uBeat) * uFuerza; col += vec3(1.0, 0.85, 0.4) * smoothstep(0.02, 0.0, abs(qu - 0.26)) * uFuerza;
			float ll = fbm(vec2(p.x * 5.0, p.y * 2.6 + uTime * 1.5)); float alt = smoothstep(0.50, 1.25, ll + uv.y * 1.05 - 0.40); col += mix(vec3(0.9, 0.12, 0.0), vec3(1.0, 0.75, 0.2), alt) * alt * 0.55;
			for (int i = 0; i < 3; i++) { float fi = float(i); vec2 g = uv * (11.0 + fi * 7.0) * vec2(1.7778, 1.0) + vec2(sin(uTime + fi) * 0.7, -uTime * (0.9 + fi * 0.4)); vec2 id = floor(g); float h = hash(id + fi * 13.0); col = mix(col, vec3(0.62, 0.58, 0.55), step(0.86, h) * smoothstep(0.13, 0.05, length((fract(g) - 0.5) * vec2(1.0, 1.7) + (h - 0.93) * 3.0)) * 0.75); }
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Destresa: dibujo a carboncillo, a tirones, donde solo sobrevive el rojo. **/
class PanicoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float t = floor(uTime * 9.0); vec2 j = (vec2(hash(vec2(t, 1.0)), hash(vec2(t, 2.0))) - 0.5) * 0.010 * uFuerza * (1.0 + uBeat * 2.0); vec2 q = uv + j + (vec2(noise(uv * 22.0 + t), noise(uv * 22.0 + t + 40.0)) - 0.5) * 0.006;
			vec2 e = vec2(1.6 / 1280.0, 1.6 / 720.0); float a = lum(cam(q + vec2(e.x, 0.0))); float b = lum(cam(q - vec2(e.x, 0.0))); float c1 = lum(cam(q + vec2(0.0, e.y))); float d = lum(cam(q - vec2(0.0, e.y)));
			float bo = smoothstep(0.05, 0.28, length(vec2(a - b, c1 - d))); vec3 c = cam(q); float l = lum(c);
			vec2 h = uv * vec2(1.7778, 1.0) + (vec2(noise(uv * 9.0 + t), noise(uv * 9.0 - t)) - 0.5) * 0.030; float gr = noise(uv * vec2(420.0, 240.0) + t); float r1 = smoothstep(0.30, 0.80, sin((h.x * 0.55 + h.y) * 300.0) * 0.5 + 0.5 + (gr - 0.5) * 0.9); float r2 = smoothstep(0.35, 0.85, sin((h.x - h.y * 0.22) * 170.0) * 0.5 + 0.5 + (gr - 0.5) * 1.1);
			float tr = 1.0 - smoothstep(0.52, 0.16, l) * (0.34 + 0.34 * r1) - smoothstep(0.20, 0.03, l) * 0.26 * r2; vec3 pa = vec3(0.86, 0.82, 0.76) * (0.88 + 0.16 * fbm(uv * 60.0)); vec3 dib = pa * tr * (1.0 - bo * 0.92);
			float roj = smoothstep(0.10, 0.38, c.r - max(c.g, c.b) * 1.05); dib = mix(dib, vec3(0.72, 0.02, 0.03) * (0.45 + 0.8 * l), roj); col = mix(c, dib, 0.86 * uFuerza);
			float ta = fbm(vec2(p.x * 3.0 + t * 0.3, p.y * 9.0)); col *= mix(1.0, 0.18, smoothstep(0.42, 0.95, length(p) + ta * 0.30));
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Devil: solarizado, con sigilos que giran y halos de más. **/
class NegativoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float r = length(p - vec2(0.0, -0.05)); vec2 di = normalize(p + 0.0001); vec3 c = cam(uv); vec3 su = vec3(0.0); for (int i = 1; i < 6; i++) su += cam(uv - di * vec2(0.5625, 1.0) * float(i) * 0.011 * (0.6 + uBeat) * r); su /= 5.0; c = mix(c, su, 0.55);
			vec3 s = abs(c - 0.52) * 1.9; float l = lum(s); float eb = abs(lum(cam(uv + vec2(0.0016, 0.0))) - lum(cam(uv - vec2(0.0016, 0.0)))) + abs(lum(cam(uv + vec2(0.0, 0.0028))) - lum(cam(uv - vec2(0.0, 0.0028)))); vec3 inv = mix(vec3(0.05, 0.0, 0.10), vec3(0.98, 0.90, 0.78), smoothstep(0.08, 0.95, l)); inv = mix(inv, vec3(0.75, 0.02, 0.10), smoothstep(0.20, 0.55, c.r - c.g) * 0.85); inv *= 1.0 - 0.9 * smoothstep(0.03, 0.22, eb); inv = mix(inv, vec3(0.85, 0.02, 0.06), smoothstep(0.45, 0.95, l) * smoothstep(0.05, 0.16, c.r - c.b)); col = mix(c, inv, 0.66 * uFuerza);
			float sig = 0.0; for (int i = 0; i < 3; i++) { float fi = float(i); float R = 0.30 + 0.17 * fi + 0.012 * uBeat; float an = atan(p.y + 0.05, p.x) + uTime * (0.16 - 0.10 * fi); sig += smoothstep(0.003, 0.0, abs(r - R)); float k = 7.0 + fi * 6.0; float cu = abs(fract(an / 6.28318 * k) - 0.5) * 2.0; sig += smoothstep(0.004, 0.0, abs(r - R - 0.045 * cu)) * step(R, r) * 0.8; }
			col = mix(col, vec3(1.0, 0.16, 0.10), clamp(sig, 0.0, 1.0) * (0.16 + 0.55 * uBeat) * uFuerza); col *= smoothstep(1.20, 0.40, length(p)) * 1.05; col += (hash(uv * 700.0 + fract(uTime)) - 0.5) * 0.09;
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** You kill: visión nocturna de una cámara de seguridad que falla. **/
class VigilanciaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float t = floor(uTime * 12.0); float co = step(0.90, hash(vec2(floor(uTime * 1.3), 5.0))); vec2 q = uv; float re = floor(uv.y * 18.0); q.x += (hash(vec2(re, t)) - 0.5) * 0.16 * co * step(0.72, hash(vec2(re, t + 3.0))) * uFuerza;
			vec2 z = (q - 0.5) * (1.0 + 0.16 * dot(p, p)) + 0.5; vec3 c = cam(z); float l = lum(c); vec3 br = (cam(z + vec2(0.006, 0.0)) + cam(z - vec2(0.006, 0.0)) + cam(z + vec2(0.0, 0.01)) + cam(z - vec2(0.0, 0.01))) * 0.25; l = pow(clamp(l * 0.85 + lum(br) * 0.45, 0.0, 1.0), 0.80);
			col = mix(c, vec3(0.10, 1.0, 0.36) * l + vec3(0.6, 0.75, 0.6) * smoothstep(0.78, 1.0, l), 0.80 * uFuerza); col += (hash(vec2(floor(uv.x * 520.0), floor(uv.y * 300.0)) + t) - 0.5) * 0.20; col *= 0.80 + 0.20 * sin(uv.y * 1100.0 + uTime * 6.0);
			col *= smoothstep(0.94, 0.70, length(p * vec2(0.80, 1.05))); vec2 m = abs(uv - 0.5); float es = step(0.43, m.x) * step(m.x, 0.45) * step(0.30, m.y) * step(m.y, 0.42) + step(0.395, m.y) * step(m.y, 0.42) * step(0.37, m.x) * step(m.x, 0.45); col = mix(col, vec3(0.6, 1.0, 0.7), es * 0.75);
			col = mix(col, vec3(1.0, 0.05, 0.05), smoothstep(0.013, 0.009, length(p - vec2(-0.70, -0.33))) * step(0.5, fract(uTime)));
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Misery: cine negro, lluvia en el cristal y ni un color. **/
class LluviaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			vec2 of = vec2(0.0); float agua = 0.0;
			for (int i = 0; i < 2; i++) { float fi = float(i); vec2 g = uv * vec2(24.0, 7.0) * (1.0 + fi * 0.8); float cx = floor(g.x); g.y -= uTime * (0.35 + 0.5 * hash(vec2(cx, fi))) ; g.x += sin(uv.y * 18.0 + cx) * 0.16; vec2 id = floor(g); vec2 f = fract(g) - 0.5; float h = hash(id + fi * 31.0); vec2 d = (f - vec2((h - 0.5) * 0.5, 0.2)) * vec2(1.0, 2.6); float go = smoothstep(0.26, 0.10, length(d)) * step(0.45, h); float es = smoothstep(0.10, 0.02, abs(f.x - (h - 0.5) * 0.5)) * step(f.y, 0.2) * step(0.45, h) * (f.y + 0.5); of += d * go * 0.10; agua += go + es * 0.35; }
			vec3 c = cam(uv + of * uFuerza); vec3 b = (cam(uv + vec2(0.006, 0.004)) + cam(uv - vec2(0.006, 0.004)) + cam(uv + vec2(-0.005, 0.007)) + cam(uv - vec2(-0.005, 0.007))) * 0.25; c = mix(b, c, clamp(agua, 0.35, 1.0)); float l = smoothstep(0.03, 0.88, lum(c)); l = l * l * (3.0 - 2.0 * l);
			col = vec3(l) * vec3(0.86, 0.93, 1.04); float ro = smoothstep(0.24, 0.55, c.r - max(c.g, c.b)); col = mix(col, vec3(0.62, 0.0, 0.03), ro * 0.9); col = mix(cam(uv), col, 0.90 * uFuerza);
			col += agua * 0.06; float ra = step(0.975, hash(vec2(floor(uTime * 0.8), 3.0))) * step(0.4, fract(uTime * 9.0)); col += vec3(0.55, 0.62, 0.75) * ra * 0.7 * uFuerza; col += (hash(uv * 800.0 + fract(uTime)) - 0.5) * 0.10; col *= smoothstep(1.15, 0.30, length(p));
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Marea muerta: el agua sube por la pantalla y lo deforma todo. **/
class AhogoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float sup = 1.0 - uNivel + 0.012 * sin(uv.x * 14.0 + uTime * 2.0) + 0.008 * sin(uv.x * 31.0 - uTime * 2.7); float den = smoothstep(sup - 0.004, sup + 0.004, uv.y);
			vec2 on = vec2(sin(uv.y * 22.0 + uTime * 1.7) + sin(uv.y * 9.0 - uTime), cos(uv.x * 17.0 + uTime * 1.3)) * 0.0055 * uFuerza * (1.0 + uBeat); vec2 q = uv + on * den; vec3 c = vec3(cam(q + vec2(0.004, 0.0) * den).r, cam(q).g, cam(q - vec2(0.004, 0.0) * den).b);
			float pr = clamp((uv.y - sup) * 1.3 + 0.25, 0.0, 1.0); vec3 hu = c * vec3(0.38, 0.92, 0.86) + vec3(0.0, 0.05, 0.06); hu = mix(hu, vec3(0.0, 0.07, 0.09), pr * 0.45); col = mix(c * 0.95, hu, den);
			vec2 k = p * 6.0; float ca = 0.0; for (int i = 0; i < 3; i++) { k += vec2(cos(uTime * 0.8 + k.y * 1.3), sin(uTime * 0.7 - k.x * 1.2)) * 0.7; ca += 0.10 / (0.10 + abs(sin(k.x + k.y * 0.6))); } col += vec3(0.4, 1.0, 0.85) * pow(ca / 3.0, 3.0) * 0.40 * den;
			col += vec3(0.6, 1.0, 0.95) * smoothstep(0.008, 0.0, abs(uv.y - sup)) * 0.7; float ma = smoothstep(0.60, 0.78, fbm(vec2(p.x * 3.5, p.y * 2.0 - uTime * 0.10))); col = mix(col, vec3(0.0, 0.02, 0.03), ma * 0.38 * uFuerza); col *= smoothstep(1.2, 0.42, length(p));
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Hora trece: un juguete óptico quemado; cada fotograma deja un fantasma. **/
class ZootropoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			float t = floor(uTime * 13.0); vec2 q = uv + (vec2(hash(vec2(t, 1.0)), hash(vec2(t, 6.0))) - 0.5) * vec2(0.003, 0.007) * uFuerza; vec3 c = cam(q); vec3 gh = vec3(0.0);
			for (int i = 1; i < 5; i++) { float a = float(i) * 0.030 * (0.45 + uBeat) * uFuerza; vec2 w = p - vec2(0.0, -0.17); w = mat2(cos(a), sin(a), -sin(a), cos(a)) * w + vec2(0.0, -0.17); gh = max(gh, cam(w / vec2(1.7778, 1.0) + 0.5) * (0.80 - 0.15 * float(i))); }
			c = max(c, gh * 0.62); float l = lum(c); l = smoothstep(0.02, 0.95, l); vec3 se = mix(vec3(0.09, 0.03, 0.02), vec3(1.0, 0.86, 0.58), l); se = mix(se, vec3(0.75, 0.05, 0.03), smoothstep(0.30, 0.60, c.r - c.g) * 0.7); col = mix(c, se, 0.78);
			float fl = 0.86 + 0.18 * hash(vec2(t, 9.0)); col *= fl; float ra = step(0.55, hash(vec2(t, 20.0))) * smoothstep(0.0012, 0.0, abs(uv.x - hash(vec2(floor(t / 3.0), 21.0)) - 0.002 * sin(uv.y * 30.0))); col += ra * 0.45; col -= smoothstep(0.012, 0.005, length((uv - vec2(hash(vec2(t, 30.0)), hash(vec2(t, 31.0)))) * vec2(1.7778, 1.0))) * 0.7;
			float ra2 = smoothstep(0.93, 0.99, sin(p.x * 11.0 - uTime * 3.2)); col *= 1.0 - ra2 * 0.55 * uFuerza; vec2 m = abs(uv - 0.5); float ma = max(m.x - 0.455, m.y - 0.455); float ro = length(max(m - 0.40, 0.0)) - 0.065; col *= smoothstep(0.006, -0.006, ro); col *= smoothstep(1.15, 0.40, length(p));
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Reflejo: la pantalla es el espejo, y está rota. **/
class RotoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uFuerza;
		uniform float uOscuro;
		uniform float uPausa;
		uniform float uSusto;
		uniform float uNivel;
		uniform vec2 uCentro;
		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
		vec3 cam(vec2 u) { return flixel_texture2D(bitmap, clamp(u, 0.001, 0.999)).rgb; }
		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0); vec3 col;
			vec2 g = p * 2.4 + 1.7; vec2 i0 = floor(g); vec2 f = fract(g); float a = 9.0; float b = 9.0; vec2 id = vec2(0.0); for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 c0 = i0 + o; float d = length(o + vec2(hash(c0), hash(c0 + 5.7)) - f); if (d < a) { b = a; a = d; id = c0; } else if (d < b) b = d; }
			float h = hash(id + 0.5); float ro = smoothstep(0.30, 0.78, length(p)); float an = (h - 0.5) * 0.22 * uFuerza * ro * (1.0 + uBeat); vec2 w = mat2(cos(an), sin(an), -sin(an), cos(an)) * p; vec2 q = w / vec2(1.7778, 1.0) + 0.5 + (vec2(h, hash(id + 8.0)) - 0.5) * 0.09 * uFuerza * ro; if (h > 0.76) q.x = mix(q.x, 1.0 - q.x, step(0.75, ro)); if (h < 0.12) q.y = mix(q.y, 1.0 - q.y, step(0.85, ro));
			vec3 c = vec3(cam(q + vec2(0.005, 0.0) * (1.0 + uBeat * 2.0)).r, cam(q).g, cam(q - vec2(0.005, 0.0) * (1.0 + uBeat * 2.0)).b); col = c * (0.78 + 0.42 * h); float bl = step(0.94, hash(vec2(floor(uv.y * 26.0), floor(uTime * 14.0)))) * uBeat; col = mix(col, cam(q + vec2(0.12 * (h - 0.5), 0.0)).brg, bl);
			float ju = smoothstep(0.030, 0.0, b - a); col = mix(col, vec3(0.02, 0.0, 0.03), ju * 0.85 * ro); col += vec3(1.0, 0.75, 0.85) * smoothstep(0.045, 0.030, b - a) * (1.0 - ju) * 0.40 * ro; col *= smoothstep(1.25, 0.45, length(p)) * 1.04;
			// linterna: fuera del circulo no se ve nada
			float vela = 0.92 + 0.08 * noise(vec2(uTime * 9.0, 1.0));
			float foco = smoothstep(0.62 * vela, 0.12, length(p - vec2(sin(uTime * 0.7) * 0.25, cos(uTime * 0.53) * 0.12)));
			col *= mix(1.0, 0.025 + foco * 1.05, uOscuro);
			// pausa: la imagen se cierra sobre el que canta
			col = mix(col, vec3(lum(col)) * vec3(0.72, 0.62, 0.66), uPausa * 0.55);
			col *= 1.0 + uPausa * 0.95 * smoothstep(0.60, 0.08, length((p - uCentro) * vec2(1.0, 0.7)));
			col *= 1.0 - uPausa * smoothstep(0.30, 1.10, length((p - uCentro) * vec2(1.0, 0.8))) * 0.95;
			// susto
			vec3 neg = vec3(step(0.42, 1.0 - lum(cam(uv + (hash(vec2(floor(uv.y * 40.0), floor(uTime * 30.0))) - 0.5) * 0.12)))) * vec3(1.0, 0.06, 0.05);
			col = mix(col, neg, uSusto);
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}
