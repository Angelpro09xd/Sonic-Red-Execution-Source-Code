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
			case 'cuna': new CunaShader();
			case 'sonambulo': new SonambuloShader();
			case 'butaca': new ButacaShader();
			case 'tijera': new TijeraShader();
			case 'cosecha': new CosechaShader();
			case 'cuervos': new CuervosShader();
			case 'sinsenal': new SinsenalShader();
			case 'estatica': new EstaticaShader();
			case 'vela': new VelaShader();
			case 'trono': new TronoShader();
			case 'carab': new CarabShader();
			case 'muchos': new MuchosShader();
			case 'alba': new AlbaShader();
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
			vec3 c = cam(uv); float l = lum(c); col = mix(vec3(l) * vec3(0.62, 0.66, 0.88), c, 0.72) * 1.18;
			float bor = smoothstep(0.50, 1.02, length(p * vec2(0.86, 1.1))) ; float cre = bor * (1.05 + 0.25 * uBeat) * uFuerza;
			float v = 1.0 - abs(fbm(p * 5.0 + fbm(p * 3.0) * 1.6) * 2.0 - 1.0); float fina = 1.0 - abs(fbm(p * 11.0 + 4.0) * 2.0 - 1.0);
			float ven = smoothstep(0.90 - 0.10 * cre, 0.985, v) + 0.6 * smoothstep(0.94, 0.99, fina); ven *= smoothstep(0.15, 0.75, cre);
			col = mix(col, vec3(0.32, 0.0, 0.03) * (0.6 + 0.9 * uBeat), clamp(ven, 0.0, 1.0)); col *= 1.0 - 0.60 * bor;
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

/** Hush: visto entre los barrotes de una cuna, con el aliento empañando el cristal. **/
class CunaShader extends FlxShader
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
			vec2 q = uv; q.y += sin(uTime * 0.9) * 0.004; q.x += sin(uTime * 0.45) * 0.006; vec3 c = cam(q); float l = lum(c); col = mix(c, vec3(l) * vec3(1.02, 0.80, 0.90), 0.45);
			float bor = smoothstep(0.45, 1.0, length(p)); float va = fbm(p * 4.0 + vec2(0.0, -uTime * 0.08)) * (0.55 + 0.45 * sin(uTime * 0.9)); vec3 bl = (cam(q + vec2(0.006, 0.0)) + cam(q - vec2(0.006, 0.0)) + cam(q + vec2(0.0, 0.009)) + cam(q - vec2(0.0, 0.009))) * 0.25;
			col = mix(col, bl * vec3(0.92, 0.76, 0.84) + 0.10, clamp(va * bor * 1.7, 0.0, 0.85) * uFuerza);
			float x = p.x + sin(uTime * 0.45) * 0.05; float ba = fract(x * 3.1 + 0.5) - 0.5; float ro = smoothstep(0.085, 0.060, abs(ba)) * smoothstep(0.52, 0.74, abs(p.x)); col = mix(col, vec3(0.10, 0.06, 0.08) * (0.6 + 1.6 * smoothstep(0.06, -0.06, ba)), ro * 0.92);
			col *= 1.22 * (1.0 - 0.45 * bor);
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

/** Cradle fall: la cama cae; doble visión y párpados que pesan. **/
class SonambuloShader extends FlxShader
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
			float t = uTime * 1.3; float zz = 1.0 - 0.022 * (0.5 + 0.5 * sin(t)) - 0.03 * uBeat; vec2 q = (uv - 0.5) * zz + 0.5; vec2 k = vec2(0.012 * sin(t * 0.7), 0.010 * cos(t * 0.6)) * (1.0 + uBeat); vec3 a = cam(q + k); vec3 b = cam((q - 0.5) * 0.965 + 0.5 - k); col = max(a * vec3(1.0, 0.72, 0.80), b * vec3(0.62, 0.70, 1.0));
			vec3 ra = vec3(0.0); for (int i = 1; i < 6; i++) ra += cam(q + vec2(0.0, -0.012 * float(i))) / 5.0; col = mix(col, max(col, ra), 0.42 * uFuerza);
			float pa = pow(0.5 + 0.5 * sin(uTime * 0.55), 14.0) * 0.36; float ar = 0.50 - pa - 0.34 * p.x * p.x; float bo = noise(vec2(p.x * 60.0, 1.0)) * 0.02; col *= smoothstep(0.0, 0.05, ar - abs(p.y) + bo + 0.05); col = mix(col, vec3(lum(col)), 0.18);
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

/** Overture: película de teatro antiguo, con prismáticos y polvo dorado. **/
class ButacaShader extends FlxShader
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
			vec2 q = uv + vec2(sin(uTime * 13.0) * 0.0007, (hash(vec2(floor(uTime * 18.0), 1.0)) - 0.5) * 0.003); vec3 c = cam(q); float l = lum(c); vec3 du = mix(vec3(0.10, 0.02, 0.03), vec3(1.05, 0.82, 0.52), smoothstep(0.02, 0.85, l)); col = mix(c, du, 0.46 * uFuerza); col = (col - 0.5) * 1.16 + 0.5;
			float d1 = length(p - vec2(-0.36, 0.0)); float d2 = length(p - vec2(0.36, 0.0)); float bi = min(d1, d2); col *= mix(0.10, 1.0, smoothstep(0.66, 0.585, bi)); col += vec3(1.0, 0.72, 0.36) * smoothstep(0.012, 0.0, abs(bi - 0.60)) * (0.18 + 0.4 * uBeat);
			vec2 g = vec2(p.x + sin(uTime * 0.3) * 0.1, p.y + uTime * 0.03) * 16.0; vec2 id = floor(g); float h = hash(id); col += vec3(1.0, 0.80, 0.45) * smoothstep(0.07, 0.0, length(fract(g) - 0.5 - 0.3 * vec2(sin(uTime + h * 9.0), cos(uTime * 0.8 + h * 7.0)))) * step(0.70, h) * 0.38;
			col *= 0.94 + 0.06 * hash(vec2(floor(uTime * 18.0), 4.0)); col += step(0.9975, hash(vec2(floor(uv.x * 300.0), floor(uTime * 12.0)))) * 0.10;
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

/** Encore: la pantalla está cosida con hilo; cada golpe abre los puntos. **/
class TijeraShader extends FlxShader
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
			float cy = 0.18 * sin(p.x * 2.6 + 0.6) + 0.05 * sin(p.x * 7.0); float s = p.y - cy; float ab = (0.004 + 0.020 * uBeat + 0.012 * uNivel) * uFuerza; float lado = sign(s); vec3 c = cam(uv + vec2(0.006 * lado, -lado * ab * 0.7)); float l = lum(c); col = mix(c, vec3(l) * vec3(1.12, 0.60, 0.48), 0.34);
			float he = smoothstep(ab + 0.003, ab, abs(s)); col = mix(col, vec3(0.30, 0.0, 0.02) * (0.5 + noise(p * 60.0)), he * smoothstep(0.10, 0.45, abs(p.x)));
			float pu = fract(p.x * 11.0) - 0.5; float hi = smoothstep(0.10, 0.05, abs(pu + s * 3.0 * sign(sin(floor(p.x * 11.0) * 3.0 + 1.0)))) * step(abs(s), 0.042); col = mix(col, vec3(0.03, 0.01, 0.01), hi * 0.92 * smoothstep(0.10, 0.45, abs(p.x)));
			for (int i = 0; i < 2; i++) { float f = float(i) * 2.0 - 1.0; float x = p.x - f * 0.70 - 0.03 * sin(p.y * 6.0); float q2 = fract(p.y * 9.0) - 0.5; col = mix(col, vec3(0.03, 0.01, 0.01), max(smoothstep(0.004, 0.002, abs(x)), smoothstep(0.10, 0.05, abs(q2 + x * 4.0)) * step(abs(x), 0.032)) * 0.85); }
			col *= 1.2; col *= 1.0 - 0.55 * smoothstep(0.55, 1.05, length(p));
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

/** Harvest: calor de agosto, fotografía quemada y espigas en los bordes. **/
class CosechaShader extends FlxShader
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
			vec2 q = uv; q.x += (noise(vec2(uv.y * 34.0 - uTime * 3.0, uTime * 0.5)) - 0.5) * 0.010 * smoothstep(0.25, 0.95, uv.y) * uFuerza; vec3 c = cam(q); float l = lum(c); col = c * vec3(1.18, 0.92, 0.62) + vec3(0.05, 0.015, 0.0); col = mix(col, vec3(l * 1.25, l * 0.72, l * 0.24), 0.32);
			float bu = fbm(p * 3.2 + 2.0) * 0.45 + length(p * vec2(0.80, 1.05)) * 0.78; float ed = smoothstep(0.74 - 0.05 * uBeat, 0.92, bu); col = mix(col, vec3(0.05, 0.015, 0.0), ed); col += vec3(1.0, 0.36, 0.05) * smoothstep(0.05, 0.0, abs(bu - 0.76 + 0.05 * uBeat)) * (0.30 + 0.35 * noise(p * 20.0 + uTime * 2.0));
			vec2 g = p * vec2(20.0, 11.0) + vec2(sin(uTime * 0.8) * 0.6, -uTime * 0.8); vec2 id = floor(g); vec2 f = fract(g) - 0.5; float a = hash(id) * 6.28 + uTime; f = mat2(cos(a), sin(a), -sin(a), cos(a)) * f; col = mix(col, vec3(1.0, 0.78, 0.32), smoothstep(0.05, 0.02, abs(f.y)) * step(abs(f.x), 0.20) * step(0.82, hash(id + 4.0)) * 0.7);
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

/** Crows: sombras de alas cruzan la pantalla y arrancan pedazos de imagen. **/
class CuervosShader extends FlxShader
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
			vec3 c = cam(uv); float l = lum(c); col = mix(c, vec3(smoothstep(0.10, 0.62, l)) * vec3(1.05, 0.56, 0.26), 0.36 * uFuerza); float so = 0.0;
			for (int i = 0; i < 7; i++) { float f = float(i); float t = fract(uTime * (0.22 + 0.05 * mod(f, 3.0)) + f * 0.37); float h = hash(vec2(f, floor(uTime * (0.22 + 0.05 * mod(f, 3.0)) + f * 0.37))); vec2 o = vec2(-1.3 + 2.6 * t, (h - 0.5) * 1.1 + 0.18 * sin(t * 6.0 + f)); if (mod(f, 2.0) > 0.5) o.x = -o.x; vec2 q = (p - o) * (3.6 + 3.0 * h); float al = 0.55 * sin(uTime * 13.0 + f * 2.0); float ax = abs(q.x); float ala = smoothstep(0.02, -0.02, abs(q.y - al * ax + 0.25 * ax * ax) - 0.17 * (1.0 - ax) - 0.035 * step(0.5, fract(ax * 7.0))) * step(ax, 0.95); float cu = smoothstep(0.02, -0.02, min(length(q * vec2(1.15, 0.62)) - 0.17, length((q - vec2(0.0, -0.24)) * vec2(1.0, 0.9)) - 0.12)); so = max(so, max(ala, cu)); }
			col = mix(col, vec3(0.020, 0.008, 0.010), so * 0.88 * (0.55 + 0.45 * smoothstep(0.12, 0.45, length(p))));
			float ra = smoothstep(0.985, 1.0, noise(vec2(p.x * 7.0 + p.y * 26.0, floor(uTime * 3.0) * 5.0))) * uBeat; col = mix(col, vec3(1.0, 0.86, 0.70), ra); col *= 1.0 - 0.6 * smoothstep(0.50, 1.05, length(p));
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

/** Dead air: televisor de tubo curvado con el piloto de EN DIRECTO. **/
class SinsenalShader extends FlxShader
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
			vec2 q = p * (1.0 + 0.10 * dot(p, p)); vec2 u = q / vec2(1.7778, 1.0) + 0.5; float fu = step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0); float ro = smoothstep(0.10, 0.0, abs(fract(u.y + uTime * 0.09) - 0.5)); u.x += ro * 0.010 * sin(u.y * 90.0 + uTime * 20.0) * uFuerza;
			col = vec3(cam(u + vec2(0.0028, 0.0)).r, cam(u).g, cam(u - vec2(0.0028, 0.0)).b); vec3 gl = cam(u - vec2(0.022, 0.0)); col += gl * vec3(0.05, 0.12, 0.16); col = mix(col, lum(col) * vec3(0.70, 1.02, 1.16), 0.38);
			float ma = mod(floor(u.x * 640.0), 3.0); col *= 0.80 + 0.32 * vec3(step(ma, 0.5), step(abs(ma - 1.0), 0.5), step(1.5, ma)); col *= 0.82 + 0.18 * sin(u.y * 1100.0); col *= 1.18; col += (hash(floor(u * vec2(400.0, 225.0)) + floor(uTime * 24.0)) - 0.5) * (0.07 + 0.35 * ro);
			col *= fu * smoothstep(1.12, 0.45, length(q)); col += vec3(1.0, 0.05, 0.03) * smoothstep(0.014, 0.010, length(p - vec2(0.79, -0.43))) * step(0.5, fract(uTime * 0.7));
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

/** Static: la señal se cae a pedazos; bloques que se quedan congelados. **/
class EstaticaShader extends FlxShader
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
			float t = floor(uTime * 12.0); vec2 b = floor(uv * vec2(20.0, 12.0)); float h = hash(b + floor(t * 0.5) * 1.7); float ro = step(0.93 - 0.17 * uBeat * uFuerza, h); vec2 q = uv + ro * (vec2(hash(b + 2.0), hash(b + 5.0)) - 0.5) * 0.16; q.x += (hash(vec2(floor(uv.y * 90.0), t)) - 0.5) * 0.05 * step(0.94, hash(vec2(floor(uv.y * 22.0), t + 3.0)));
			float s = 0.004 + 0.014 * uBeat; col = vec3(cam(q + vec2(s, 0.0)).r, cam(q).g, cam(q - vec2(s, 0.0)).b); col = mix(col, floor(col * 5.0 + 0.5) / 5.0, 0.55); col = mix(col, col.brg, ro * 0.7); col = mix(col, vec3(0.05, 0.85, 1.0) * lum(col) * 1.5, 0.16); col = mix(col, vec3(1.0, 0.10, 0.45) * lum(col) * 1.7, step(0.5, hash(vec2(floor(uv.y * 6.0), t * 0.25))) * 0.20);
			float ni = hash(floor(uv * vec2(320.0, 180.0)) + t); float fr = smoothstep(0.62, 1.05, length(p) + 0.12 * uBeat); col = mix(col, vec3(ni) * vec3(0.75, 0.95, 1.0), fr * 0.75); col *= 0.90 + 0.10 * step(0.5, fract(uv.y * 180.0));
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

/** Kneel: solo alumbran las velas, y la cera chorrea por la imagen. **/
class VelaShader extends FlxShader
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
			vec3 c = cam(uv); float l = lum(c); float vi = 0.85 + 0.15 * noise(vec2(uTime * 6.0, 1.0)) + 0.12 * uBeat; col = mix(c, vec3(l) * vec3(1.15, 0.80, 0.46), 0.42 * uFuerza); float lu = 0.0; for (int i = 0; i < 4; i++) { float f = float(i); vec2 o = vec2(-0.80 + f * 0.533, 0.52 + 0.03 * sin(f * 2.0)); lu += 0.10 / (0.06 + dot(p - o, p - o) * (0.8 + 0.3 * noise(vec2(uTime * 5.0, f * 7.0)))); } col *= 0.42 + 0.62 * min(lu, 1.6) * vi; col *= 1.10;
			float x = p.x * 7.0; float ix = floor(x); float h = hash(vec2(ix, 3.0)); float la = (0.05 + 0.20 * h) * smoothstep(0.25, 0.95, abs(p.x)) + 0.015 * sin(uTime * 0.3 + h * 20.0); float fx = abs(fract(x) - 0.5); float ce = smoothstep(0.012, 0.0, (p.y + 0.5) - la * (1.0 - fx * fx * 2.6)); col = mix(col, vec3(0.86, 0.74, 0.52) * (0.35 + 0.75 * (1.0 - fx * 1.6)) * vi, ce * 0.92);
			col += vec3(1.0, 0.55, 0.18) * step(0.985, hash(floor(vec2(p.x * 40.0 + sin(p.y * 9.0 + uTime), p.y * 40.0 + uTime * 9.0)))) * 0.35 * uBeat;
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

/** Bone throne: grabado antiguo en hueso, oro y sangre. **/
class TronoShader extends FlxShader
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
			vec2 px = vec2(1.0 / 1280.0, 1.0 / 720.0); vec3 c = cam(uv); float l = lum(c); float gx = lum(cam(uv + vec2(px.x * 1.5, 0.0))) - lum(cam(uv - vec2(px.x * 1.5, 0.0))); float gy = lum(cam(uv + vec2(0.0, px.y * 1.5))) - lum(cam(uv - vec2(0.0, px.y * 1.5))); float bo = smoothstep(0.10, 0.42, length(vec2(gx, gy)));
			float a = p.x * 0.8 + p.y; float tr = smoothstep(0.30, 0.62, abs(fract(a * 105.0 + 0.6 * noise(p * 9.0)) - 0.5) * 2.0 + l * 0.95); vec3 hu = mix(vec3(0.07, 0.02, 0.02), mix(vec3(0.52, 0.16, 0.06), vec3(1.0, 0.86, 0.58), smoothstep(0.20, 0.72, l)), smoothstep(0.03, 0.30, l)); col = mix(c, hu * (0.72 + 0.28 * tr), 0.58 * uFuerza); col = mix(col, vec3(0.03, 0.0, 0.0), bo * 0.35);
			col += vec3(1.0, 0.70, 0.25) * bo * uBeat * 0.55; float ra = abs(fract(atan(p.x, p.y + 0.17) * 7.0 / 3.1416 + uTime * 0.05) - 0.5); col += vec3(1.0, 0.42, 0.10) * smoothstep(0.36, 0.5, ra) * smoothstep(0.25, 0.9, length(p)) * (0.05 + 0.20 * uBeat); col *= 1.0 - 0.55 * smoothstep(0.60, 1.08, length(p));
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

/** Side B: la imagen se estira y se arruga como una cinta masticada. **/
class CarabShader extends FlxShader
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
			float t = uTime * 0.6; float ar = noise(vec2(uv.y * 5.0 - t, 1.0)); float pl = smoothstep(0.62, 0.86, ar) * uFuerza; vec2 q = uv; q.x += (noise(vec2(uv.y * 28.0, t * 3.0)) - 0.5) * 0.060 * pl + sin(uv.y * 5.0 + t) * 0.004; q.y += (noise(vec2(uv.y * 12.0, t)) - 0.5) * 0.05 * pl;
			vec3 a = cam(q); vec3 e1 = cam(q + vec2(0.030, 0.004)); vec3 e2 = cam(q + vec2(0.062, 0.010)); col = max(a, max(e1 * vec3(0.62, 0.10, 0.12), e2 * vec3(0.34, 0.04, 0.10))); col = mix(col, vec3(lum(col)) * vec3(1.18, 0.62, 0.58), 0.30); col *= 1.0 - 0.45 * pl * abs(sin(uv.y * 160.0)); col += vec3(0.9, 0.3, 0.25) * pl * smoothstep(0.7, 1.0, noise(vec2(uv.y * 60.0, t * 4.0))) * 0.35;
			float pe = step(0.44, abs(p.y)); float ho = smoothstep(0.30, 0.26, abs(fract(p.x * 9.0 + uTime * (0.5 + uBeat * 0.2)) - 0.5)) * step(0.455, abs(p.y)) * step(abs(p.y), 0.488); col = mix(col, vec3(0.05, 0.015, 0.012), pe * 0.90); col = mix(col, vec3(0.75, 0.30, 0.22), ho * 0.55); col += (hash(floor(uv * vec2(500.0, 280.0)) + floor(uTime * 24.0)) - 0.5) * 0.10; col *= 1.0 - 0.4 * smoothstep(0.6, 1.05, length(p));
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

/** Legion: muchos ojos miran a la vez; la imagen se multiplica en cada golpe. **/
class MuchosShader extends FlxShader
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
			vec3 c = cam(uv); col = c * 1.06; float gi = uTime * 0.25; for (int i = 0; i < 5; i++) { float a = gi + float(i) * 1.2566; vec2 o = vec2(cos(a), sin(a) * 1.4) * (0.003 + 0.016 * uBeat * uFuerza); vec3 q = cam((uv - 0.5) * (1.0 - 0.03 * uBeat) + 0.5 + o); vec3 ti = 0.5 + 0.5 * cos(vec3(0.0, 2.2, 4.1) + float(i) * 1.2566); col = max(col, q * mix(vec3(0.9, 0.25, 0.25), ti, 0.35) * (0.42 + 0.30 * uBeat)); }
			float l = lum(col); col = mix(col, l * vec3(1.25, 0.42, 0.40), 0.10); float bor = smoothstep(0.56, 1.06, length(p)); vec2 g = p * 6.5; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 id = floor(g); vec2 f = fract(g) - 0.5; float h = hash(id); float ab = smoothstep(0.05, 0.4, sin(uTime * (0.5 + h) + h * 50.0) + 0.5 + uBeat); float oj = smoothstep(0.03, 0.0, abs(f.y) - 0.21 * ab * (1.0 - pow(abs(f.x) / 0.40, 2.0))) * step(abs(f.x), 0.40); vec2 mi = f + normalize(p + 0.001) * 0.10; vec3 ir = mix(vec3(0.80, 0.70, 0.62), 0.5 + 0.45 * cos(vec3(0.2, 2.4, 4.4) + h * 6.0), smoothstep(0.16, 0.14, length(mi))); ir = mix(ir, vec3(0.0), smoothstep(0.075, 0.06, length(mi)));
			col = mix(col, mix(vec3(0.10, 0.0, 0.01), ir * 0.75, oj), bor * bor * 0.85 * uFuerza); float ve = smoothstep(0.93, 0.99, 1.0 - abs(fbm(p * 6.0) * 2.0 - 1.0)); col = mix(col, vec3(0.45, 0.0, 0.02), ve * bor * 0.8);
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

/** Last breath: la cinta se borra; grano suave, halos y luz de mañana. **/
class AlbaShader extends FlxShader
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
			vec3 c = cam(uv); vec3 b = vec3(0.0); for (int i = 0; i < 10; i++) { float a = float(i) * 2.399; float r = 0.006 + 0.0035 * float(i); vec3 q = cam(uv + vec2(cos(a), sin(a) * 1.7778) * r); b += q * smoothstep(0.35, 0.95, lum(q)); } b /= 10.0; col = c + b * (0.70 + 0.45 * uBeat) * vec3(1.0, 0.86, 0.68); col = mix(col, col * vec3(1.10, 1.0, 0.86) + vec3(0.035, 0.02, 0.02), 0.8);
			float ha = pow(max(0.0, 1.0 - length(p - vec2(0.45, -0.55)) * 0.75), 2.0); col += vec3(1.0, 0.72, 0.42) * ha * 0.34; float ra = noise(vec2(atan(p.x - 0.45, p.y + 0.62) * 13.0, uTime * 0.12)); col += vec3(1.0, 0.82, 0.55) * ha * smoothstep(0.45, 0.9, ra) * 0.34;
			vec2 g = vec2(p.x + 0.05 * sin(uTime * 0.4 + p.y * 4.0), p.y + uTime * 0.035) * 13.0; vec2 id = floor(g); col += vec3(1.0, 0.92, 0.74) * smoothstep(0.09, 0.0, length(fract(g) - 0.5)) * step(0.80, hash(id)) * (0.35 + 0.35 * sin(uTime * 2.0 + hash(id) * 30.0)) * uFuerza; col += (hash(uv * 700.0 + fract(uTime)) - 0.5) * 0.045; col = mix(col, vec3(1.0, 0.97, 0.90), smoothstep(0.75, 1.35, length(p)) * 0.55);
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
