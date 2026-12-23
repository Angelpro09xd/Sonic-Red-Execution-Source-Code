package redui;

import flixel.system.FlxAssets.FlxShader;

/** Barra de vida: dos plasmas que chocan en el punto donde está la vida. **/
class VidaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uSplit;
		uniform float uBeat;
		uniform float uDanger;
		uniform float uAlpha;
		uniform vec3 uRival;
		uniform vec3 uJugador;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 p = openfl_TextureCoordv * vec2(660.0, 44.0);
			float y = p.y - 22.0; float x = p.x + y * 0.55;
			float dx = max(16.0 - x, x - 644.0); float d = max(dx, abs(y) - 9.0);
			float body = smoothstep(0.8, -0.8, d);
			float frame = smoothstep(4.8, 3.2, d);
			float s = 16.0 + 628.0 * uSplit;
			float edge = x - s + (noise(vec2(y * 0.22, uTime * 7.0)) - 0.5) * 12.0;
			float side = smoothstep(-1.5, 1.5, edge);
			float dir = side * 2.0 - 1.0;
			float n = fbm(vec2(x * 0.022 + dir * uTime * 1.3, y * 0.11 + uTime * 0.25));
			float vein = pow(1.0 - abs(n * 2.0 - 1.0), 4.0);
			vec3 c = mix(uRival, uJugador, side);
			c = c * (0.45 + 0.75 * n) + mix(c, vec3(1.0), 0.5) * vein * (0.45 + 0.4 * uBeat);
			c *= 0.75 + 0.45 * smoothstep(9.0, -9.0, y);
			c += vec3(1.0) * smoothstep(2.6, 0.0, abs(y + 5.5)) * 0.22;
			c = mix(c, vec3(1.0, 0.1, 0.08) * (0.5 + n), side * uDanger);
			vec3 col = mix(vec3(0.03, 0.005, 0.01) + 0.55 * vec3(0.95, 0.88, 0.82) * smoothstep(1.3, 0.0, abs(d - 2.6)), c, body);
			float clash = exp(-abs(edge) * 0.16);
			float spark = clash * (0.65 + 0.7 * uBeat) * body + exp(-length(vec2(x - s, y * 1.5)) * 0.13) * (0.4 + 0.6 * uBeat);
			vec3 glow = vec3(1.0, 0.93, 0.82) * spark + mix(uRival, uJugador, side) * exp(-max(d, 0.0) * 0.22) * (1.0 - frame) * (0.18 + 0.3 * uBeat);
			glow *= smoothstep(22.0, 15.0, abs(y));
			gl_FragColor = vec4(min(col * frame + glow, 1.0), frame) * uAlpha;
		}')
	public function new() { super(); }
}

/** Fuego de los menús. Sale con alfa 0, así que se suma a lo que hay debajo. **/
class FuegoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBass;
		uniform float uPulse;
		uniform float uGolpe;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			float h = 1.0 - uv.y;
			vec2 q = vec2(p.x * 3.2, h * 2.2 - uTime * 0.55);
			float f = fbm(q + vec2(fbm(q * 1.4 + uTime * 0.2) * 1.3, 0.0));
			float fl = smoothstep(0.0, 0.75, f - h * (1.75 - 0.75 * uBass) + 0.12);
			vec3 col = vec3(1.0, 0.13, 0.06) * fl + vec3(1.0, 0.55, 0.2) * pow(fl, 3.0) * 1.3;

			vec2 e = p - vec2(0.0, -0.62); float a = atan(e.x, e.y); float l = length(e);
			float ray = noise(vec2(a * 9.0, uTime * 0.25)) * noise(vec2(a * 21.0 + 4.0, -uTime * 0.18));
			col += vec3(0.95, 0.12, 0.09) * ray * exp(-l * 1.5) * (0.55 + 0.9 * uPulse);

			float r = length(p); float w = (1.0 - uGolpe) * 1.5;
			float ring = exp(-abs(r - w) * 20.0) * uGolpe * step(0.001, uGolpe);
			col += (vec3(1.0, 0.32, 0.18) + vec3(0.4) * uGolpe) * ring * (0.7 + 0.6 * noise(vec2(atan(p.y, p.x) * 8.0, uTime * 4.0)));
			gl_FragColor = vec4(clamp(col, 0.0, 1.0) * 0.8, 0.0);
		}')
	public function new() { super(); }
}

/** Fondo de la derrota: un ojo de sangre que late y se cierra. **/
class DerrotaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uAbre;
		uniform float uLatido;
		uniform float uLuz;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 p = (openfl_TextureCoordv - vec2(0.5, 0.46)) * vec2(1.7778, 1.0);
			float r = length(p); float a = atan(p.y, p.x);
			float n = fbm(p * 2.6 + vec2(0.0, uTime * 0.12)); float sm = fbm(p * 3.0 + vec2(n * 2.0, -uTime * 0.2));
			vec3 col = vec3(0.16, 0.006, 0.014) * sm * 1.4;
			float R = 0.34 + 0.012 * uLatido;
			float fib = noise(vec2(cos(a) * 14.0 + 20.0, sin(a) * 14.0 + r * 5.0 - uTime * 0.5));
			float iris = smoothstep(R, R - 0.03, r);
			col += vec3(0.85, 0.05, 0.05) * iris * (0.2 + 0.8 * fib) * smoothstep(0.08, 0.32, r) * (0.7 + 0.5 * uLatido);
			col += vec3(1.0, 0.2, 0.1) * exp(-abs(r - R) * 26.0) * (0.55 + 0.6 * uLatido);
			col += vec3(0.8, 0.05, 0.05) * exp(-max(r - R, 0.0) * 4.5) * 0.35 * (0.6 + uLatido) * (0.5 + fib);
			float k = abs(fbm(p * 5.0) * 2.0 - 1.0);
			col += vec3(1.0, 0.12, 0.07) * smoothstep(0.035, 0.0, k) * 0.45 * smoothstep(0.3, 0.8, r) * (0.4 + uLatido);
			float lid = abs(p.y) - uAbre * 0.62 * sqrt(max(1.0 - p.x * p.x * 0.85, 0.0)) + (sm - 0.5) * 0.05;
			col = mix(col, vec3(0.012, 0.0, 0.003) + vec3(0.9, 0.08, 0.05) * exp(-abs(lid) * 45.0), smoothstep(-0.004, 0.004, lid));
			gl_FragColor = vec4(clamp(col + uLuz, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Quema un personaje: uQuema 0 = entero, 1 = ceniza. **/
class QuemaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uQuema;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv; vec2 px = uv * openfl_TextureSize;
			float corte = step(0.965, hash(vec2(floor(px.y / 14.0), floor(uTime * 11.0))));
			vec4 c = flixel_texture2D(bitmap, uv + vec2(corte * 14.0 / openfl_TextureSize.x, 0.0));
			float n = fbm(px / 58.0) * 1.15 - 0.08 - uQuema;
			float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
			vec3 col = mix(c.rgb, vec3(g * 1.15, g * 0.16, g * 0.15), min(uQuema * 2.6, 0.92));
			col += vec3(1.0, 0.42, 0.12) * exp(-max(n, 0.0) * 26.0) * c.a * step(0.004, uQuema) * 1.4;
			gl_FragColor = vec4(min(col, vec3(c.a)), c.a) * smoothstep(0.0, 0.012, n);
		}')
	public function new() { super(); }
}
