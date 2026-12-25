package santuario;

import flixel.system.FlxAssets.FlxShader;

/** Cielo: nebulosa, estrellas, aurora y eclipse con corona. Todo sale de matemáticas, sin texturas. **/
class CieloShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) {
			float v = 0.0; float a = 0.5;
			for (int i = 0; i < 5; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; }
			return v;
		}
		float stars(vec2 p, float s, float th) {
			vec2 g = p * s; vec2 id = floor(g); float h = hash(id);
			vec2 o = vec2(hash(id + 3.1), hash(id + 9.7)) * 0.6 + 0.2;
			float d = length(fract(g) - o);
			return step(th, h) * smoothstep(0.11, 0.0, d) * (0.55 + 0.45 * sin(uTime * (1.0 + h * 4.0) + h * 60.0));
		}
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17);
			float d = length(e);
			float ang = atan(e.y, e.x);

			vec3 col = mix(uTop, uHorizon, smoothstep(-0.05, 0.85, uv.y));
			vec2 q = p * 1.5 + vec2(uTime * 0.012, 0.0);
			float w = fbm(q + fbm(q * 1.4 - uTime * 0.03) * 1.3);
			float w2 = fbm(q * 2.3 + w * 2.0 + 4.0);
			col += uNebula * pow(w, 2.0) * 1.7 * (0.55 + 0.6 * w2);
			col = mix(col, uTop * 0.45, smoothstep(0.45, 0.85, w2) * 0.45);

			float st = stars(p, 26.0, 0.80) + stars(p + 5.0, 48.0, 0.82) * 0.7 + stars(p + 9.0, 90.0, 0.86) * 0.45;
			col += st * uStars * (1.0 - 0.6 * w) * vec3(0.95, 0.96, 1.0);

			// tunel de estrellas
			float k = floor(ang * 34.0); float r1 = hash(vec2(k, 2.0));
			float z = fract(0.35 / (d + 0.08) * (0.35 + r1) + uTime * (0.7 + r1) + r1 * 9.0);
			float str = smoothstep(0.86, 1.0, z) * smoothstep(0.5, 0.08, abs(fract(ang * 34.0) - 0.5)) * step(0.45, r1);
			col += str * uWarp * smoothstep(0.12, 0.7, d) * mix(uLight, vec3(1.0), 0.5);

			// aurora
			for (int i = 0; i < 3; i++) {
				float fi = float(i);
				float x = p.x * (1.3 + fi * 0.35) + fi * 3.7;
				float c = -0.28 + fi * 0.11 + 0.13 * sin(x * 1.7 + uTime * (0.22 + fi * 0.07)) + 0.07 * sin(x * 4.1 - uTime * 0.31);
				float h = c - p.y + 0.12;
				float curtain = smoothstep(-0.012, 0.03, h) * exp(-max(h, 0.0) * 6.5);
				float rays = 0.45 + 0.55 * noise(vec2(x * 13.0 + sin(uTime * 0.4 + x) * 1.5, uTime * 0.5 + fi));
				vec3 ac = mix(vec3(0.15, 1.0, 0.75), mix(uLight, vec3(0.75, 0.3, 1.0), 0.5), clamp(h * 3.4 + fi * 0.2, 0.0, 1.0));
				col += ac * curtain * rays * uAurora * (0.5 + 0.18 * uBeat);
			}

			// corona del eclipse
			float R = 0.155 + 0.006 * uBeat;
			float o = max(d - R, 0.0);
			float ry = noise(vec2(ang * 3.0 + 11.0, uTime * 0.18)) * 0.6 + noise(vec2(ang * 9.0, uTime * 0.3 + 5.0)) * 0.4;
			float seam = smoothstep(3.1416, 2.7, abs(ang)); ry = mix(0.5, ry, seam);
			float cor = exp(-o * (15.0 - 7.0 * ry - 3.0 * uBeat)) * (0.65 + 0.7 * ry);
			col += uLight * cor * uCorona * (1.0 + 0.5 * uBeat);
			col += vec3(1.0, 0.95, 0.9) * exp(-o * 85.0) * uCorona * 0.95;
			vec2 m = e - vec2(uReveal * 0.26, -uReveal * 0.14);
			vec3 disc = mix(uTop * 0.12, uTop * 0.3, fbm(e * 14.0)) ;
			float inside = smoothstep(R, R - 0.004, d);
			float moon = smoothstep(R, R - 0.004, length(m));
			col = mix(col, vec3(1.0, 0.93, 0.74) * 1.2, inside * uReveal);
			col = mix(col, disc, moon * max(inside, 1.0 - uReveal) * min(1.0, uCorona * 4.0));
			vec2 dr = e - vec2(0.7071, -0.7071) * R;
			float fl = 0.0025 / (dot(dr, dr) + 0.0009) + 0.0018 / (abs(dr.x) + 0.004) * exp(-abs(dr.y) * 60.0) * 0.6 + 0.0018 / (abs(dr.y) + 0.004) * exp(-abs(dr.x) * 60.0) * 0.6;
			col += mix(uLight, vec3(1.0), 0.7) * fl * 0.33 * uCorona * (0.45 + 0.8 * uBeat);

			col *= uNight;
			col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Mar de nubes con bordes iluminados por el eclipse. **/
class NubesShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uShift;
		uniform float uDense;
		uniform vec3 uDark;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) {
			float v = 0.0; float a = 0.5;
			for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 11.7; a *= 0.5; }
			return v;
		}
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec4 acc = vec4(0.0);
			for (int i = 0; i < 4; i++) {
				float fi = float(i);
				float sc = 5.5 - fi * 0.95;
				float x = uv.x * sc + uTime * (0.05 + 0.035 * fi) + uShift * (0.4 + fi * 0.35) + fi * 8.3;
				float base = 0.13 + fi * 0.17;
				float top = base + (0.5 - fbm(vec2(x, fi * 5.0 + uTime * 0.03))) * 0.36;
				float puff = (abs(noise(vec2(x * 4.0, fi + uTime * 0.08)) - 0.5) * 0.17 + abs(noise(vec2(x * 11.0 + 3.0, fi * 2.0 - uTime * 0.06)) - 0.5) * 0.09) * (0.6 + fi * 0.2) - 0.05;
				float h = uv.y - top - puff;
				float a = smoothstep(0.0, 0.035, h);
				float lit = exp(-max(h, 0.0) * 13.0) * (0.35 + 0.9 * exp(-pow((uv.x - 0.5) * 2.6, 2.0)));
				vec3 c = mix(uDark * (0.5 + fi * 0.13), uLight, clamp(lit * (0.75 + 0.3 * uBeat), 0.0, 1.0));
				c += uLight * 0.14 * fbm(vec2(x * 2.0, uv.y * 7.0 + fi));
				acc.rgb = mix(acc.rgb, c, a); acc.a = max(acc.a, a);
			}
			acc.a *= uDense * smoothstep(0.0, 0.05, uv.x) * smoothstep(1.0, 0.95, uv.x);
			gl_FragColor = vec4(acc.rgb * acc.a, acc.a);
		}')
	public function new() { super(); }
}

/** Posproceso de la cámara: brillo, rayos de luz, onda de choque, aberración y color. **/
class LenteShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uAberr;
		uniform float uBloom;
		uniform float uRays;
		uniform float uWave;
		uniform float uWaveAmp;
		uniform float uSat;
		uniform float uVig;
		uniform float uHeat;
		uniform float uFlash;
		uniform vec2 uSun;
		uniform vec2 uWaveAt;
		uniform vec3 uTint;

		vec3 tex(vec2 p) { return texture2D(bitmap, clamp(p, vec2(0.001), vec2(0.999))).rgb; }
		vec3 bright(vec2 p) { vec3 c = tex(p); float l = max(c.r, max(c.g, c.b)); return c * smoothstep(0.62, 1.0, l); }
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 asp = vec2(1.7778, 1.0);
			vec2 v = (uv - uWaveAt) * asp; float d = length(v);
			float ring = exp(-pow((d - uWave) * 11.0, 2.0)) * uWaveAmp * smoothstep(0.02, 0.3, d);
			uv -= normalize(v + 0.0001) / asp * ring * 0.055;
			uv.x += sin(uv.y * 38.0 + uTime * 5.0) * 0.0014 * uHeat;
			uv.y += sin(uv.x * 31.0 - uTime * 4.0) * 0.0014 * uHeat;

			vec2 c = uv - 0.5;
			vec2 ab = c * dot(c, c) * (uAberr + ring * 2.0) * 0.085;
			vec3 col = vec3(tex(uv + ab).r, tex(uv).g, tex(uv - ab).b);

			vec3 b = vec3(0.0);
			for (int i = 0; i < 12; i++) {
				float a = float(i) * 2.399963; float r = sqrt(float(i) + 0.5) * 0.0062;
				b += bright(uv + vec2(cos(a), sin(a)) * r / asp);
			}
			col += b / 12.0 * uBloom;

			vec3 g = vec3(0.0); float wgt = 0.0; vec2 stp = (uSun - uv) / 15.0;
			float j = fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
			for (int i = 0; i < 14; i++) {
				float w = 1.0 - float(i) / 16.0;
				g += bright(uv + stp * (float(i) + j)) * w; wgt += w;
			}
			col += g / wgt * uRays * uTint * smoothstep(1.1, 0.0, length((uSun - uv) * asp));

			col = col / (1.0 + max(max(col.r, max(col.g, col.b)) - 0.85, 0.0) * 0.55);
			float l = dot(col, vec3(0.299, 0.587, 0.114));
			col = clamp(mix(vec3(l), col, uSat), 0.0, 1.0);
			col = mix(col, col * col * (3.0 - 2.0 * col), 0.25);
			col *= 1.0 - uVig * smoothstep(0.25, 0.95, length(c * vec2(1.25, 1.1)) * 1.25);
			col += uTint * uFlash;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Cielo de la forja: reactor de plasma, planeta con atmósfera y luces de ciudad. Usa los mismos parámetros que CieloShader. **/
class ForjaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }
		float stars(vec2 p, float s, float th) {
			vec2 g = p * s; vec2 id = floor(g); float h = hash(id); vec2 o = vec2(hash(id + 3.1), hash(id + 9.7)) * 0.6 + 0.2;
			return step(th, h) * smoothstep(0.11, 0.0, length(fract(g) - o)) * (0.55 + 0.45 * sin(uTime * (1.0 + h * 4.0) + h * 60.0));
		}
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float ang = atan(e.y, e.x);
			float w = fbm(p * 1.7 + vec2(uTime * 0.01, 3.0));
			vec3 col = uTop + uNebula * pow(w, 2.4) * 1.5;
			col += (stars(p, 30.0, 0.78) + stars(p + 5.0, 60.0, 0.82) * 0.7) * uStars * vec3(0.9, 0.95, 1.0);

			// hiperespacio
			float k = floor(ang * 40.0); float r1 = hash(vec2(k, 2.0));
			float z = fract(0.4 / (d + 0.07) * (0.4 + r1) + uTime * (1.0 + r1 * 1.4) + r1 * 9.0);
			col += smoothstep(0.8, 1.0, z) * smoothstep(0.5, 0.1, abs(fract(ang * 40.0) - 0.5)) * step(0.35, r1) * uWarp * smoothstep(0.1, 0.6, d) * mix(uLight, vec3(1.0), 0.4);

			// planeta: curva del limbo abajo, con atmosfera y ciudades
			vec2 q = p - vec2(0.0, 1.62); float R = 1.42; float dp = length(q);
			float inside = smoothstep(R + 0.002, R - 0.002, dp);
			float depth = clamp((R - dp) / 0.5, 0.0, 1.0);
			vec2 m = vec2(atan(q.x, -q.y) * 3.0 + uTime * 0.012, depth * 2.2);
			float land = smoothstep(0.46, 0.56, fbm(m * 2.4));
			vec3 pl = mix(uHorizon * 0.22, uHorizon * 0.42, land) + uHorizon * smoothstep(0.52, 0.75, fbm(m * 4.0 + uTime * 0.02)) * 0.5;
			float city = land * step(0.72, noise(m * 90.0)) * step(0.5, noise(m * 14.0));
			pl += city * vec3(1.0, 0.72, 0.35) * 0.9 * (0.7 + 0.3 * uBeat);
			pl += uLight * exp(-abs(q.x) * 2.2) * exp(-depth * 3.0) * 0.55 * uCorona * (0.7 + 0.5 * uBeat);
			col = mix(col, pl, inside);
			col += uHorizon * exp(-abs(dp - R) * 26.0) * 1.1 + vec3(1.0) * exp(-abs(dp - R) * 170.0) * 0.35;

			// auroras del planeta
			float au = exp(-max(R + 0.1 - dp, 0.0) * 14.0) * step(R, dp) * exp(-(dp - R) * 13.0);
			col += mix(vec3(0.2, 1.0, 0.8), uLight, 0.4) * au * (0.4 + 0.6 * noise(vec2(q.x * 16.0 + uTime * 0.4, uTime * 0.3))) * uAurora * 1.3;

			// reactor
			float Rr = 0.15 + 0.008 * uBeat; float o = max(d - Rr, 0.0);
			float ry = noise(vec2(cos(ang) * 4.0 + 9.0, sin(ang) * 4.0 + uTime * 0.7));
			col += uLight * exp(-o * (13.0 - 6.0 * ry - 3.0 * uBeat)) * (0.7 + 0.6 * ry) * uCorona * (0.85 + 0.6 * uBeat);
			float sph = sqrt(max(1.0 - d * d / (Rr * Rr), 0.0));
			vec2 s = e / Rr / (0.55 + sph * 0.75);
			float pz = fbm(s * 2.6 + vec2(uTime * 0.35, -uTime * 0.2) + fbm(s * 3.0 - uTime * 0.5) * 1.7);
			float vein = pow(1.0 - abs(pz * 2.0 - 1.0), 5.0);
			vec3 core = mix(uLight * 0.22, uLight * 1.1, pz) + vec3(1.0, 0.95, 0.85) * vein * (0.8 + 0.7 * uBeat) + uLight * pow(1.0 - sph, 3.0) * 1.4;
			core = mix(core, vec3(1.0, 0.98, 0.92), uReveal * 0.8);
			col = mix(col, core * (0.35 + 0.75 * min(uCorona, 1.2)), smoothstep(Rr, Rr - 0.004, d));

			// aros de contencion
			for (int i = 0; i < 3; i++) {
				float fi = float(i); float tl = 0.32 + 0.16 * fi; float a = uTime * (0.35 + 0.2 * fi) * (i == 1 ? -1.0 : 1.0) + fi * 1.1;
				vec2 c = mat2(cos(fi * 1.05 + 0.4), sin(fi * 1.05 + 0.4), -sin(fi * 1.05 + 0.4), cos(fi * 1.05 + 0.4)) * e; c.y /= tl;
				float rr = 0.225 + 0.035 * fi; float rd = abs(length(c) - rr); float front = step(0.0, c.y) + step(Rr, d); front = min(front, 1.0);
				float seg = smoothstep(0.1, 0.14, abs(fract((atan(c.y, c.x) + a) * 1.2732) - 0.5));
				float body = smoothstep(0.013, 0.010, rd) * front * seg;
				col = mix(col, uTop * 0.8 + vec3(0.05, 0.07, 0.1) + uLight * 0.35 * (0.6 + 0.4 * uBeat), body);
				col += mix(uLight, vec3(1.0), 0.5) * smoothstep(0.004, 0.001, rd) * front * seg * (0.5 + 0.7 * uBeat) * min(uCorona, 1.0);
			}
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Catedral hundida: la luna vista desde el fondo, haces de luz, corrientes y una sombra enorme que pasa. **/
class HundidaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			p.x += sin(p.y * 9.0 + uTime * 0.7) * 0.006 * (1.0 + uWarp * 2.0);
			vec2 e = p - vec2(0.0, -0.17);
			vec3 col = mix(uHorizon, uTop, smoothstep(-0.5, 0.45, p.y));
			float n = fbm(p * 2.2 + vec2(uTime * 0.05, -uTime * 0.03));
			col += uNebula * pow(n, 2.0) * 0.9;

			// haces desde la superficie
			float a = atan(p.x, p.y + 1.15);
			float r = noise(vec2(a * 9.0 + uTime * 0.12, uTime * 0.16)) * noise(vec2(a * 23.0 - uTime * 0.2, 3.0));
			col += uLight * pow(r, 1.3) * smoothstep(0.55, -0.5, p.y) * (0.75 + 0.5 * uBeat) * uAurora;

			// luna deformada por las olas
			vec2 m = e + vec2(noise(e * 9.0 + uTime * 0.6) - 0.5, noise(e * 9.0 - uTime * 0.5 + 8.0) - 0.5) * 0.035;
			float d = length(m); float R = 0.165 + 0.01 * uBeat;
			float luna = smoothstep(R + 0.006, R - 0.006, d);
			float crater = 0.72 + 0.4 * fbm(m * 11.0 + 2.0);
			vec3 cara = mix(uLight, vec3(1.0), 0.55) * crater;
			// al revelarse, la luna es una campana agrietada
			float gr = smoothstep(0.012, 0.0, abs(m.x + 0.05 * sin(m.y * 34.0) + 0.02 * sin(m.y * 90.0))) * uReveal;
			cara = mix(cara, uTop * 0.4, gr);
			col = mix(col, cara, luna * min(uCorona, 1.0));
			col += uLight * exp(-max(d - R, 0.0) * 8.5) * uCorona * (0.5 + 0.4 * uBeat) * (1.0 - luna);
			col += uLight * smoothstep(0.010, 0.0, abs(d - R - 0.05 - 0.05 * uBeat)) * 0.35 * uCorona;

			// causticas
			vec2 c = p * 5.0; float t = uTime * 0.7; float k = 0.0;
			for (int i = 0; i < 3; i++) { float f = float(i); c += vec2(cos(t + c.y * 1.3 + f), sin(t - c.x * 1.2 + f * 2.0)) * 0.7; k += 0.12 / (0.12 + abs(sin(c.x + c.y * 0.6))); }
			col += uLight * pow(k / 3.0, 3.0) * 0.55 * uAurora * smoothstep(0.6, -0.35, p.y);

			// un gigante cruza despacio por detras
			vec2 w = p - vec2(mod(uTime * 0.045, 3.4) - 1.7, 0.02 + sin(uTime * 0.25) * 0.03);
			float cuerpo = length(vec2(w.x / 0.42, w.y / (0.085 * smoothstep(-0.5, 0.25, w.x) + 0.012)));
			float cola = length(vec2((w.x + 0.44) / 0.05, (w.y - 0.02 * sin(uTime)) / 0.10));
			float sombra = max(smoothstep(1.06, 0.94, cuerpo), smoothstep(1.1, 0.9, cola));
			col = mix(col, uTop * 0.55, sombra * 0.62);

			// nieve marina y corriente
			for (int i = 0; i < 3; i++) {
				float f = float(i); vec2 g = p * (9.0 + f * 8.0) + vec2(uTime * (0.10 + uWarp * 1.6), uTime * (0.32 - f * 0.05)); vec2 id = floor(g); float h = hash(id + f * 17.0);
				vec2 q = fract(g) - vec2(hash(id + 3.1), hash(id + 9.7)) * 0.6 - 0.2; q.x /= 1.0 + uWarp * 5.0;
				col += uLight * step(0.72, h) * smoothstep(0.09, 0.0, length(q)) * uStars * (0.5 - f * 0.1);
			}
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Torre de las trece: esfera gigante con una hora de más, engranajes al contraluz y cielo de tormenta. **/
class TorreShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		float rueda(vec2 p, float r, float n, float g) {
			float a = atan(p.y, p.x) + g; float d = length(p);
			float dien = r * (1.0 + 0.09 * smoothstep(-0.25, 0.25, sin(a * n)));
			float aro = smoothstep(dien + 0.003, dien - 0.003, d) * smoothstep(r * 0.70 - 0.003, r * 0.70 + 0.003, d);
			float rad = smoothstep(0.10, 0.06, abs(fract(a * 0.9549 + 0.5) - 0.5) * d / r * 1.6) * step(d, r * 0.8);
			return max(max(aro, rad), smoothstep(r * 0.24, r * 0.22, d));
		}
		float aguja(vec2 p, float a, float l, float w) {
			vec2 q = mat2(cos(a), -sin(a), sin(a), cos(a)) * p; float y = -q.y;
			float g = w * (1.0 - y / l) + w * 1.3 * smoothstep(0.035, 0.0, abs(y - l * 0.62));
			return smoothstep(0.002, -0.002, abs(q.x) - g) * step(-0.03, y) * step(y, l);
		}
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float ang = atan(e.x, -e.y);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));
			float n = fbm(vec2(p.x * 1.6 + uTime * 0.03, p.y * 3.4) + fbm(p * 2.0 - uTime * 0.02));
			col = mix(col, uNebula, smoothstep(0.35, 0.85, n) * 0.8);
			vec2 g0 = p * 34.0; vec2 id = floor(g0); float h = hash(id);
			col += step(0.86, h) * smoothstep(0.10, 0.0, length(fract(g0) - 0.5)) * uStars * (0.5 + 0.5 * sin(uTime * 2.0 + h * 50.0)) * smoothstep(0.2, -0.3, p.y);

			// rayos de luz girando con el segundero
			float haz = pow(0.5 + 0.5 * sin(ang * 13.0 + uTime * 0.25), 5.0);
			col += uLight * haz * exp(-d * 2.4) * (0.22 + 0.5 * uAurora) * (0.6 + 0.6 * uBeat);
			// feria: bandas de carpa
			col += uLight * smoothstep(0.0, 0.05, sin(ang * 13.0 - uTime * 0.6)) * uWarp * 0.17 * smoothstep(0.2, 0.7, d);

			// un salto por tiempo, como un segundero de verdad
			float tic = floor(uTime * 2.2) + pow(fract(uTime * 2.2), 0.25);
			float s = 0.0;
			s = max(s, rueda(p - vec2(-0.47, -0.12), 0.20, 18.0, tic * 0.12));
			s = max(s, rueda(p - vec2(0.50, -0.28), 0.17, 16.0, -tic * 0.14));
			s = max(s, rueda(p - vec2(0.42, 0.13), 0.24, 22.0, tic * 0.10));
			s = max(s, rueda(p - vec2(-0.30, 0.22), 0.13, 12.0, -tic * 0.18));
			col = mix(col, uTop * 0.35 + uLight * 0.06, s * 0.92);

			// esfera
			float R = 0.215;
			col += uLight * exp(-max(d - R, 0.0) * 9.0) * uCorona * (0.55 + 0.45 * uBeat);
			vec3 cara = mix(uLight, vec3(1.0, 0.95, 0.85), 0.45) * (0.78 + 0.3 * fbm(e * 12.0)) * (1.05 - d * 1.4) * (0.55 + 0.55 * min(uCorona, 1.2));
			vec3 oscuro = uTop * 0.35;
			float a13 = fract(ang / 6.28318 * 13.0 + 0.5) - 0.5;
			float marca = smoothstep(0.075, 0.055, abs(a13)) * step(0.160, d) * step(d, 0.190);
			float a65 = fract(ang / 6.28318 * 65.0 + 0.5) - 0.5;
			marca = max(marca, smoothstep(0.12, 0.08, abs(a65)) * step(0.178, d) * step(d, 0.190));
			marca = max(marca, smoothstep(0.003, 0.001, abs(d - 0.198)));
			cara = mix(cara, oscuro, marca);
			cara = mix(cara, vec3(0.95, 0.12, 0.10), smoothstep(0.10, 0.07, abs(ang) * 2.0) * step(0.150, d) * step(d, 0.194));
			float loco = uWarp * uTime * 2.4;
			float ag = max(aguja(e, 0.55 + uTime * 0.02 + loco * 0.3, 0.115, 0.011), aguja(e, tic * 0.0966 + loco, 0.170, 0.007));
			cara = mix(cara, oscuro, max(ag, smoothstep(0.016, 0.014, d)));
			cara = mix(cara, vec3(0.95, 0.12, 0.10), aguja(e, tic * 0.4833 - loco, 0.185, 0.0022));
			// revelada: la esfera se raja y deja pasar la noche
			float gr = smoothstep(0.010, 0.0, abs(e.x - 0.03 * sin(e.y * 40.0) - 0.4 * e.y)) * uReveal;
			cara = mix(cara, vec3(1.0), gr);
			col = mix(col, cara, smoothstep(R, R - 0.004, d));
			float aro = smoothstep(0.018, 0.014, abs(d - R - 0.012));
			col = mix(col, mix(uLight * 0.30, uLight, 0.5 + 0.5 * sin(ang + 2.4)) * (0.7 + 0.3 * uBeat), aro);
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Sala de los espejos: pasillo infinito de marcos rotos con un iris al fondo que mira hacia fuera. **/
class EspejoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		vec2 celda(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0;
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(i + g), hash(i + g + 5.7)); float d = length(g + o - f);
				if (d < a) { b = a; a = d; } else if (d < b) b = d;
			}
			return vec2(a, b - a);
		}
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17);
			// cada esquirla refleja con otro angulo
			vec2 v = celda(p * 2.6 + 3.0); float id = floor(v.x * 6.0);
			float corte = smoothstep(0.03, 0.0, v.y);
			vec2 q = e + (vec2(hash(floor(p * 2.6 + 3.0)), hash(floor(p * 2.6 + 9.0))) - 0.5) * 0.05 * uAurora * smoothstep(0.1, 0.4, length(e));
			float d = length(q); float ang = atan(q.y, q.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(0.75, 0.1, d));
			col += uNebula * pow(fbm(vec2(ang * 1.2, 0.5 / (d + 0.1)) + uTime * 0.05), 2.0);

			// pasillo: marcos octogonales que vienen hacia ti
			float giro = uTime * 0.05 * (1.0 + uWarp * 3.0);
			for (int i = 0; i < 9; i++) {
				float z = fract(float(i) / 9.0 + uTime * (0.035 + 0.11 * uWarp)); float esc = 0.07 / (1.02 - z) ;
				float a = giro * (0.4 + z) + z * 0.5 * uAurora; vec2 w = mat2(cos(a), sin(a), -sin(a), cos(a)) * q;
				vec2 m = abs(w); float o = max(max(m.x, m.y), (m.x + m.y) * 0.7071);
				float g = abs(o - esc * 1.8); float gr = 0.0025 + 0.010 * esc;
				float linea = smoothstep(gr, gr * 0.4, g);
				vec3 tono = mix(uLight, vec3(0.35, 0.95, 1.0), step(0.5, fract(float(i) * 0.5)) * 0.8);
				col = mix(col, tono * (0.35 + 0.75 * z) * (0.6 + 0.7 * uBeat), linea * min(z * 3.0, 1.0) * uCorona);
				col += tono * exp(-g * (60.0 - 30.0 * z)) * 0.13 * z * uCorona;
			}
			// motas
			vec2 g0 = p * 24.0; vec2 c = floor(g0); float h = hash(c);
			col += step(0.88, h) * smoothstep(0.12, 0.0, length(fract(g0) - 0.5)) * uStars * (0.4 + 0.6 * sin(uTime * 3.0 + h * 40.0));

			// iris
			float R = 0.15 + 0.012 * uBeat; float de = length(e); float an = atan(e.y, e.x);
			col += uLight * exp(-max(de - R, 0.0) * 10.0) * uCorona * (0.5 + 0.5 * uBeat);
			float fib = noise(vec2(an * 14.0, de * 9.0 - uTime * 0.6)) * 0.6 + noise(vec2(an * 38.0, de * 22.0)) * 0.5;
			vec3 iris = mix(uLight * 0.25, mix(uLight, vec3(1.0), 0.25), fib) * smoothstep(R, R * 0.55, de) * 1.35 + uLight * 0.25;
			float par = smoothstep(0.96, 1.0, sin(uTime * 0.9)); // parpadeo
			vec2 mira = e - vec2(sin(uTime * 0.6), cos(uTime * 0.43) * 0.6) * 0.022;
			float pup = smoothstep(0.004, -0.004, length(mira / vec2(0.42 + 0.35 * uReveal, 1.0)) - R * 0.70);
			iris = mix(iris, vec3(0.01, 0.0, 0.02), pup);
			iris += vec3(1.0) * smoothstep(0.022, 0.012, length(e + vec2(0.045, 0.05)));
			float dentro = smoothstep(R, R - 0.004, de) * step(abs(e.y), R * (1.0 - par) + 0.002);
			col = mix(col, iris * (0.4 + 0.6 * min(uCorona, 1.2)), dentro);
			// juntas del cristal
			col += mix(uLight, vec3(1.0), 0.5) * corte * (0.10 + 0.32 * uBeat) * uAurora;
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Orfanato: noche de lluvia, una luna que respira y caras dormidas en las nubes. **/
class OrfanatoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		float cara(vec2 q, float ab) {
			float o = smoothstep(0.030, 0.018, length((q - vec2(-0.075, -0.03)) * vec2(0.8, 1.6))) + smoothstep(0.030, 0.018, length((q - vec2(0.075, -0.03)) * vec2(0.8, 1.6)));
			return o + smoothstep(0.05, 0.03, length((q - vec2(0.0, 0.10)) * vec2(1.3, 1.0 / (0.25 + ab))));
		}
		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float res = 0.5 + 0.5 * sin(uTime * 0.9);
			float n = fbm(p * 2.0 + vec2(uTime * 0.03, 0.0) + fbm(p * 3.0 - uTime * 0.02) * 0.6);
			col += uNebula * smoothstep(0.3, 0.8, n) * 0.9;
			// luna-cara: abre los ojos cuando se revela
			float R = 0.17 + 0.008 * res + 0.01 * uBeat;
			vec3 luna = mix(uLight, vec3(1.0), 0.55) * (0.70 + 0.35 * fbm(e * 10.0));
			luna = mix(luna, uTop * 0.4, clamp(cara(e, uReveal + 0.4 * uBeat), 0.0, 1.0) * (0.35 + 0.65 * uReveal));
			col = mix(col, luna, smoothstep(R + 0.004, R - 0.004, d) * min(uCorona, 1.0));
			col += uLight * exp(-max(d - R, 0.0) * 7.5) * uCorona * (0.35 + 0.35 * res + 0.3 * uBeat);
			// un movil de cuna gigante gira delante
			for (int i = 0; i < 6; i++) {
				float a = float(i) * 1.0472 + uTime * (0.22 + uWarp * 1.4); vec2 c = vec2(cos(a) * 0.52, -0.30 + sin(a) * 0.05); float z = 0.75 + 0.25 * sin(a);
				float h = smoothstep(0.0022, 0.0008, abs(p.x - c.x)) * step(p.y, c.y + 0.15 * z) * step(c.y, p.y);
				vec2 q = p - c - vec2(0.0, 0.18 * z); float es = smoothstep(0.036 * z, 0.032 * z, length(q)) * step(0.030 * z, length(q - vec2(0.018 * z, -0.006)));
				col = mix(col, uTop * 0.25 + uLight * 0.25 * z, max(h, es) * uAurora);
			}
			// nubes que son caras dormidas
			for (int i = 0; i < 4; i++) { float f = float(i); vec2 c = vec2(mod(f * 0.83 + uTime * 0.012, 2.4) - 1.2, 0.02 + 0.10 * sin(f * 2.3)); float en = smoothstep(0.24, 0.05, length((p - c) * vec2(0.85, 1.0))); col = mix(col, uNebula * 1.3 + uLight * 0.06, en * 0.35 * uAurora); col = mix(col, uTop * 0.3, clamp(cara((p - c) * 0.95, 0.3 + 0.7 * uWarp), 0.0, 1.0) * 0.55 * uAurora); }
			// lluvia
			for (int i = 0; i < 3; i++) { float f = float(i); vec2 g = vec2(p.x + p.y * 0.12, p.y) * vec2(38.0 + f * 22.0, 3.2); g.y -= uTime * (5.0 + f * 1.6); vec2 id = floor(g); vec2 q = fract(g) - vec2(hash(id), 0.5); col += uLight * smoothstep(0.06, 0.0, abs(q.x)) * smoothstep(0.5, 0.0, abs(q.y)) * step(0.62, hash(id + 5.0)) * 0.16 * uStars; }
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Teatro: focos que barren el humo y un patio de butacas infinito que parpadea. **/
class TeatroShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float hu = fbm(p * 2.4 + vec2(uTime * 0.06, -uTime * 0.03));
			col += uNebula * pow(hu, 2.0) * 0.8;
			// lampara de araña: anillos de velas
			for (int k = 0; k < 3; k++) { float f = float(k); float r = 0.30 - f * 0.085; float y = -0.30 + f * 0.055;
				for (int i = 0; i < 12; i++) { float a = float(i) * 0.5236 + uTime * 0.10 * (1.0 - f * 0.4) * (1.0 + uWarp * 5.0); vec2 c = vec2(cos(a) * r, y + sin(a) * r * 0.16); float q = length((p - c) * vec2(1.0, 0.55)); col += uLight * (0.00042 / (q * q + 0.0006)) * uCorona * (0.6 + 0.25 * noise(vec2(uTime * 7.0, float(i) + f * 9.0)) + 0.6 * uBeat); }
				float el = abs(length(vec2(p.x, (p.y - y) / 0.16)) - r); col = mix(col, uTop * 0.3 + uLight * 0.16, smoothstep(0.007, 0.002, el)); }
			// focos
			for (int i = 0; i < 4; i++) { float f = float(i); vec2 o = vec2(-0.95 + f * 0.633, -0.62); float a = (sin(uTime * (0.35 + f * 0.09) * (1.0 + uWarp * 2.0) + f * 1.9) * 0.55 - o.x * 0.45); vec2 q = p - o; float g = atan(q.x, q.y) - a; float cono = smoothstep(0.11, 0.02, abs(g)); col += mix(uLight, vec3(1.0, 0.2, 0.15), uReveal * step(0.5, fract(f * 0.5))) * cono * (0.30 + 0.5 * hu) * uAurora * exp(-length(q) * 0.9) * (0.75 + 0.5 * uBeat); }
			// ojos en la oscuridad
			vec2 g = p * vec2(15.0, 24.0); g.x += step(1.0, mod(floor(g.y), 2.0)) * 0.5; vec2 id = floor(g); vec2 q = fract(g) - 0.5; float h = hash(id);
			float ab = smoothstep(0.10, 0.3, abs(sin(uTime * (0.3 + h * 0.6) + h * 60.0))); q.x = abs(q.x) - 0.17; float ojo = smoothstep(0.075, 0.03, length(q * vec2(1.0, 0.75 / (ab + 0.05))));
			col += mix(vec3(1.0, 0.85, 0.55), vec3(1.0, 0.08, 0.05), max(uReveal, uBeat * 0.4)) * ojo * step(0.38, h) * uStars * smoothstep(-0.32, 0.05, p.y) * 0.75;
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Trigal: un sol podrido que no termina de ponerse y miles de cuervos girando alrededor. **/
class TrigalShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			vec2 w = vec2(p.x * 1.2 + uTime * 0.05, p.y * 4.5); float n = fbm(w + fbm(w * 0.7 + uTime * 0.03) * 1.4);
			col = mix(col, uNebula, smoothstep(0.35, 0.75, n) * 0.85); col += uLight * pow(smoothstep(0.45, 0.85, n), 2.0) * 0.30 * smoothstep(0.7, 0.0, d);
			float R = 0.20 + 0.014 * uBeat; vec2 m = e; m.x += (noise(vec2(e.y * 26.0 - uTime * 2.0, 1.0)) - 0.5) * 0.030 * smoothstep(-0.05, 0.2, e.y);
			float dm = length(m); vec3 sol = mix(uLight, vec3(1.0, 0.88, 0.55), smoothstep(0.2, 0.0, dm)) * (0.85 + 0.35 * noise(m * 24.0 + uTime * 0.3));
			float mancha = smoothstep(0.50, 0.62, fbm(m * 9.0 + vec2(0.0, uTime * 0.05))); sol = mix(sol, uTop * 0.5, mancha * (0.35 + 0.6 * uReveal));
			col = mix(col, sol, smoothstep(R + 0.004, R - 0.004, dm) * min(uCorona, 1.0)); col += uLight * exp(-max(dm - R, 0.0) * 6.0) * uCorona * (0.42 + 0.4 * uBeat);
			// gotas de sol que caen
			for (int i = 0; i < 5; i++) { float f = float(i); float x = -0.14 + f * 0.07; float y = fract(uTime * 0.12 + f * 0.37); float g = smoothstep(0.010, 0.004, abs(m.x - x)) * step(sqrt(max(0.0, R * R - x * x)) - 0.02, m.y) * step(m.y, 0.12 + 0.34 * y); col = mix(col, uLight * 0.9, g * 0.8 * uAurora); }
			// remolino de cuervos
			for (int k = 0; k < 4; k++) { float f = float(k); float r0 = d * (5.0 + f * 2.0) ; float an2 = an + uTime * (0.30 - f * 0.05) * (1.0 + uWarp * 2.5) + d * 2.2; vec2 g = vec2(an2 * (5.0 + f * 3.0) / 3.14159 * 3.0, r0 * 2.0); vec2 id = floor(g); vec2 q = fract(g) - 0.5 - (vec2(hash(id), hash(id + 9.0)) - 0.5) * 0.4;
				float al = 0.10 + 0.16 * abs(sin(uTime * 9.0 + hash(id) * 40.0)); float ave = smoothstep(0.075, 0.03, abs(q.y + abs(q.x) * al * 3.0 - 0.05)) * step(abs(q.x), 0.30); col = mix(col, vec3(0.03, 0.01, 0.01), ave * step(0.55 - 0.25 * uWarp, hash(id + 3.0)) * uStars * smoothstep(0.16, 0.30, d)); }
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Canal muerto: la señal sale de una antena gigante y la nieve dibuja una cara. **/
class CanalShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float li = floor(p.y * 130.0); float gl = step(0.93 - 0.20 * uWarp, hash(vec2(li * 0.13, floor(uTime * 9.0)))); vec2 q = p; q.x += (hash(vec2(li, floor(uTime * 18.0))) - 0.5) * 0.10 * gl * uAurora;
			// barras de ajuste desvaidas
			float b = floor((q.x + 0.889) / 1.778 * 7.0); vec3 bar = vec3(step(0.5, mod(b, 2.0) + step(b, 1.0)), step(b, 3.0), step(0.5, mod(b + 1.0, 2.0))); col = mix(col, bar * uLight * 0.45, uReveal * 0.55 * smoothstep(0.15, -0.35, p.y));
			// ondas de emision
			vec2 c = q - vec2(0.0, -0.17); float dc = length(c); float on = pow(0.5 + 0.5 * sin(dc * 60.0 - uTime * 6.0 * (1.0 + uWarp)), 9.0); col += uLight * on * exp(-dc * 2.6) * uCorona * (0.35 + 0.6 * uBeat);
			// tubo: cara hecha de nieve
			float gr = hash(floor(q * 210.0) + floor(uTime * 24.0)); float R = 0.23; vec2 v = abs(c) / vec2(1.25, 1.0); float caja = max(v.x, v.y); float dentro = smoothstep(R, R - 0.006, caja);
			float ca = smoothstep(0.045, 0.035, length((c - vec2(-0.10, -0.06)) * vec2(1.0, 0.8))) + smoothstep(0.045, 0.035, length((c - vec2(0.10, -0.06)) * vec2(1.0, 0.8)));
			float bo = 0.018 + 0.055 * uBeat + 0.03 * sin(uTime * 7.0) * uWarp; ca += smoothstep(1.05, 0.95, length((c - vec2(0.0, 0.10)) / vec2(0.15, bo)));
			vec3 tv = uLight * (0.25 + 0.85 * gr) * (0.72 + 0.28 * sin(p.y * 700.0)); tv = mix(tv, vec3(0.0, 0.01, 0.02), clamp(ca, 0.0, 1.0) * (0.35 + 0.6 * max(uReveal, uBeat))); float ba = smoothstep(0.05, 0.0, abs(fract(c.y * 1.6 + uTime * 0.25) - 0.5)); tv += uLight * ba * 0.4;
			col = mix(col, tv * (0.5 + 0.5 * min(uCorona, 1.2)), dentro); col = mix(col, uTop * 0.2, smoothstep(R + 0.016, R + 0.012, caja) * (1.0 - dentro)); col += uLight * exp(-max(caja - R, 0.0) * 9.0) * 0.45 * uCorona * (1.0 - dentro);
			// lluvia de datos
			vec2 g = p * vec2(46.0, 26.0); g.y -= uTime * (2.0 + 5.0 * hash(vec2(floor(g.x), 1.0))) * (0.5 + uWarp); vec2 id = floor(g); vec2 k = fract(g); col += uLight * step(0.80, hash(id)) * step(0.45, hash(floor(k * vec2(3.0, 4.0)) + id)) * uStars * 0.22 * (1.0 - dentro);
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Osario: una cúpula de costillas sobre un pozo de almas que suben gritando. **/
class OsarioShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float r = max(d, 0.02); float tu = 0.32 / r; float hu = fbm(vec2(an * 1.6 + tu * 0.5, tu * 1.3 - uTime * 0.35));
			col = mix(col, uNebula, smoothstep(0.35, 0.8, hu) * 0.8);
			// costillas de la cupula
			float s = fract(an / 6.28318 * 16.0 + 0.06 * sin(tu * 3.0) + 0.5) - 0.5; float gro = 0.11 + 0.05 * sin(tu * 5.0); float co = smoothstep(gro, gro - 0.05, abs(s)) * smoothstep(0.17, 0.26, d); float vol = 0.35 + 0.65 * smoothstep(gro, -gro * 0.4, s);
			col = mix(col, mix(uHorizon, uLight, 0.35) * vol * (0.45 + 0.35 * uBeat * uAurora), co * 0.85);
			float an2 = smoothstep(0.06, 0.02, abs(fract(tu * 1.4) - 0.5)) * smoothstep(0.17, 0.3, d); col = mix(col, uTop * 0.35, an2 * 0.6);
			// pozo de luz
			float R = 0.15 + 0.012 * uBeat; col += uLight * exp(-max(d - R, 0.0) * 6.5) * uCorona * (0.55 + 0.5 * uBeat); float f1 = fbm(vec2(an * 3.0, d * 14.0 - uTime * 1.6)); col = mix(col, mix(uLight, vec3(1.0, 0.95, 0.8), f1) * (0.7 + 0.6 * f1), smoothstep(R, R - 0.03, d) * min(uCorona, 1.0));
			// al revelarse, el pozo es una boca
			float di = smoothstep(0.0, 0.03, d - R * 0.55 - 0.045 * abs(sin(an * 9.0))) * smoothstep(R, R - 0.006, d); col = mix(col, vec3(0.02, 0.0, 0.0), smoothstep(R * 0.8, R * 0.5, d) * uReveal); col = mix(col, vec3(1.0, 0.94, 0.78), di * uReveal * step(0.02, abs(sin(an * 9.0)) - 0.12));
			// almas
			for (int i = 0; i < 9; i++) { float f = float(i); float a = f * 2.399 + sin(uTime * 0.3 + f) * 0.4; float t = fract(uTime * (0.10 + 0.02 * mod(f, 3.0)) * (1.0 + uWarp * 1.8) + f * 0.271); vec2 c = vec2(cos(a), sin(a)) * (0.12 + t * 0.95); vec2 q = p - vec2(0.0, -0.17) - c; float e1 = 0.030 + 0.05 * t; float cu = smoothstep(e1, e1 * 0.4, length(q * vec2(1.0, 0.72))); float oj = smoothstep(e1 * 0.24, e1 * 0.14, length(vec2(abs(q.x) - e1 * 0.34, q.y + e1 * 0.2))) + smoothstep(e1 * 0.34, e1 * 0.2, length((q - vec2(0.0, e1 * 0.5)) * vec2(1.3, 0.75))); float al = sin(t * 3.1416) * uStars; col += uLight * cu * al * 0.42 * (1.0 - clamp(oj, 0.0, 1.0)); }
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Dentro de la cinta: un túnel de bobinas con la forma de onda de lo que estás cantando. **/
class CintaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float r = max(d, 0.015); float tu = 0.22 / r + uTime * (0.35 + 1.5 * uWarp); float es = an / 6.28318; float n = fbm(vec2(es * 8.0 + sin(tu), tu * 1.2));
			// cinta en espiral
			float sp = fract(tu * 2.0 + es * 2.0); float ci = smoothstep(0.08, 0.13, sp) * smoothstep(0.92, 0.87, sp); vec3 ti = mix(uTop, uHorizon, 0.35 + 0.65 * n) * (0.45 + 0.75 * smoothstep(0.1, 0.6, d)); ti += uLight * smoothstep(0.05, 0.0, abs(sp - 0.25)) * 0.20; col = mix(uTop * 0.25, ti, ci);
			// agujeros de arrastre
			float ho = fract(es * 26.0 + floor(tu * 2.0 + es * 2.0) * 0.37) - 0.5; col = mix(col, vec3(0.0), smoothstep(0.20, 0.14, abs(ho)) * smoothstep(0.07, 0.04, abs(sp - 0.80)) * 0.8);
			col += uNebula * pow(n, 2.0) * 0.6;
			// caras estiradas en la cinta
			vec2 ce = vec2(es * 10.0, tu * 1.0); vec2 id = floor(ce); vec2 q = fract(ce) - 0.5; float h = hash(id); float bo = smoothstep(0.10, 0.05, length(vec2(abs(q.x) - 0.15, (q.y + 0.10) * 1.4))) + smoothstep(0.13, 0.08, length((q - vec2(0.0, 0.18)) * vec2(1.2, 0.8 - 0.4 * uBeat))); col = mix(col, uTop * 0.1, clamp(bo, 0.0, 1.0) * step(0.55, h) * uAurora * 0.75 * smoothstep(0.12, 0.4, d));
			// onda circular
			float on = 0.0; for (int i = 0; i < 3; i++) { float f = float(i); float am = (0.010 + 0.045 * uBeat) * (noise(vec2(an * (6.0 + f * 5.0), uTime * (5.0 + f * 2.0))) - 0.5) * 2.0; on += smoothstep(0.006, 0.0, abs(d - 0.215 - f * 0.012 - am)); }
			col += mix(uLight, vec3(1.0), 0.35) * on * uCorona * 0.75; col += uLight * exp(-abs(d - 0.20) * 11.0) * uCorona * (0.25 + 0.4 * uBeat);
			// eje de la bobina: ojo cuando se revela
			float R = 0.165; vec3 ej = mix(vec3(0.05, 0.02, 0.03), uLight * 0.5, smoothstep(R, 0.0, d)); float a3 = an + uTime * (0.8 + 3.0 * uWarp); float k3 = cos(3.0 * a3); ej = mix(ej, vec3(0.0), smoothstep(0.35, 0.55, k3) * smoothstep(0.125, 0.115, d) * smoothstep(0.045, 0.055, d) * (1.0 - uReveal));
			vec3 iris = mix(uLight, vec3(1.0, 0.9, 0.7), noise(vec2(an * 16.0, d * 30.0))) * smoothstep(R, 0.05, d); iris = mix(iris, vec3(0.0), smoothstep(0.004, -0.004, length(e / vec2(0.32, 1.0)) - 0.105)); ej = mix(ej, iris, uReveal);
			col = mix(col, ej, smoothstep(R, R - 0.005, d)); vec2 g = p * 30.0; vec2 ig = floor(g); col += uLight * step(0.90, hash(ig + floor(uTime * 8.0))) * smoothstep(0.12, 0.0, length(fract(g) - 0.5)) * uStars * 0.5;
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** El último atardecer: un sol que es una bobina, nubes de verano y el mar debajo. **/
class PuenteShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float n = fbm(vec2(p.x * 1.6 + uTime * 0.02, p.y * 5.0) + fbm(p * 3.0 + uTime * 0.03));
			float R = 0.235 + 0.010 * uBeat;
			// el sol, con surcos de cinta que solo se ven cuando la cosa se descubre
			float sol = smoothstep(R + 0.004, R - 0.004, d); vec3 cs = mix(vec3(1.0, 0.93, 0.68), uLight, smoothstep(-0.2, 0.2, e.y));
			float su = smoothstep(0.35, 0.5, abs(fract(d * 38.0) - 0.5)); float g3 = cos(3.0 * (an + uTime * (0.5 + 3.0 * uWarp)));
			vec3 cb = mix(cs * 0.55, vec3(0.06, 0.0, 0.03), su * 0.8); cb = mix(cb, vec3(0.03, 0.0, 0.01), smoothstep(0.3, 0.5, g3) * smoothstep(0.17, 0.16, d) * smoothstep(0.05, 0.06, d));
			cs = mix(cs, cb, uReveal); col = mix(col, cs, sol * min(uCorona, 1.0));
			col += uLight * exp(-max(d - R, 0.0) * 5.0) * uCorona * (0.42 + 0.35 * uBeat);
			float ra = pow(0.5 + 0.5 * sin(an * 14.0 + uTime * 0.3), 3.0) * exp(-d * 2.2); col += uLight * ra * 0.30 * uAurora;
			float nu = smoothstep(0.48, 0.80, n) * smoothstep(0.42, -0.1, p.y); col = mix(col, uNebula * 1.2 + uLight * 0.45 * smoothstep(0.6, 0.0, d), nu * 0.75);
			// mar
			float m = smoothstep(0.17, 0.19, p.y); float w = noise(vec2(p.x * 9.0 / (p.y * 3.0 + 0.1), p.y * 90.0 - uTime * 2.2)); vec3 mar = mix(uHorizon, uTop, smoothstep(0.17, 0.5, p.y)) * 0.75 + uLight * smoothstep(0.58, 0.85, w) * exp(-abs(p.x) * 3.4) * 1.1; col = mix(col, mar, m);
			// gaviotas que, al final, son manos
			for (int i = 0; i < 6; i++) { float f = float(i); vec2 c = vec2(mod(f * 0.61 + uTime * (0.03 + 0.01 * f), 2.4) - 1.2, -0.34 + 0.05 * sin(f * 4.0 + uTime * 0.4) + f * 0.022); vec2 q = (p - c) * 26.0; float al = abs(q.y + abs(q.x) * (0.35 + 0.35 * sin(uTime * 6.0 + f)) - 0.4 * q.x * q.x); col = mix(col, uTop * 0.3, smoothstep(0.16, 0.05, al) * step(abs(q.x), 1.0) * uStars); }
			// tormenta de estatica
			float es = hash(floor(uv * vec2(320.0, 180.0)) + floor(uTime * 14.0)); col = mix(col, vec3(es) * uLight, uWarp * 0.16 * step(0.5, noise(vec2(uv.y * 20.0, uTime * 5.0))));
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** Dos lunas para dos sombras: una es la de verdad y la otra la sigue con la mirada. **/
class CementerioShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float n = fbm(p * 2.2 + vec2(uTime * 0.035, 0.0) + fbm(p * 2.6 - uTime * 0.02)); col += uNebula * smoothstep(0.35, 0.85, n) * 1.1;
			vec2 g = p * 34.0; vec2 ig = floor(g); float hs = hash(ig); col += vec3(0.8, 0.85, 1.0) * smoothstep(0.10, 0.0, length(fract(g) - 0.5)) * step(0.94, hs) * uStars * (0.5 + 0.5 * sin(uTime * 3.0 + hs * 40.0));
			float se = 0.34 + 0.05 * sin(uTime * 0.25) - 0.20 * uWarp;
			for (int i = 0; i < 2; i++) {
				float f = float(i); float l = f * 2.0 - 1.0; vec2 q = p - vec2(l * se, -0.20 + 0.02 * sin(uTime * 0.5 + f * 3.0)); float r = length(q); float R = 0.135 + 0.01 * uBeat;
				vec3 a = mix(vec3(0.78, 0.84, 1.0), vec3(1.0, 0.10, 0.12), f); vec3 lu = a * (0.55 + 0.6 * fbm(q * 13.0 + f * 9.0));
				vec2 mi = vec2(-l * 0.035, 0.0); float iris = smoothstep(0.075, 0.070, length(q - mi)); float pu = smoothstep(0.004, -0.004, length((q - mi) / vec2(0.35, 1.0)) - 0.062);
				vec3 oj = mix(lu, a * (0.25 + 0.5 * noise(vec2(atan(q.y, q.x) * 14.0, r * 40.0))), iris); oj = mix(oj, vec3(0.0), pu); lu = mix(lu, oj, clamp(uReveal + f * uAurora * 0.6, 0.0, 1.0));
				col = mix(col, lu, smoothstep(R + 0.003, R - 0.003, r) * min(1.0, uCorona)); col += a * exp(-max(r - R, 0.0) * 8.0) * uCorona * (0.30 + 0.30 * uBeat);
			}
			// puas que pasan por delante de las lunas
			for (int i = 0; i < 3; i++) { float f = float(i); float x = p.x * (3.0 + f) + uTime * (0.25 + 0.15 * f) * (1.0 + 3.0 * uWarp) + f * 7.0; float c = fract(x) - 0.5; float h = 0.30 - f * 0.07 - 0.30 * hash(vec2(floor(x), f)) * uAurora; float pa = smoothstep(0.02, -0.02, h - p.y + abs(c) * 0.75 - 0.18); col = mix(col, uTop * (0.35 + 0.3 * f) + uLight * 0.03, pa * 0.85); }
			float ni = fbm(vec2(p.x * 2.5 - uTime * 0.12, p.y * 6.0)); col = mix(col, uHorizon * 1.5, smoothstep(0.02, 0.45, p.y) * ni * 0.8);
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** El cielo llora sobre la tumba; en cada relámpago hay una cara que se parece a la suya. **/
class DiluvioShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uCorona;
		uniform float uAurora;
		uniform float uStars;
		uniform float uWarp;
		uniform float uReveal;
		uniform float uNight;
		uniform vec3 uTop;
		uniform vec3 uHorizon;
		uniform vec3 uNebula;
		uniform vec3 uLight;

		float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
		float noise(vec2 p) {
			vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
			return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
		}
		float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; } return v; }

		void main() {
			vec2 uv = openfl_TextureCoordv;
			vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
			vec2 e = p - vec2(0.0, -0.17); float d = length(e); float an = atan(e.y, e.x);
			vec3 col = mix(uTop, uHorizon, smoothstep(-0.5, 0.5, p.y));

			float n = fbm(p * vec2(1.8, 3.2) + vec2(uTime * 0.05, 0.0) + fbm(p * 3.0 + vec2(-uTime * 0.04, 2.0)) * 0.9);
			col = mix(col, uNebula, smoothstep(0.25, 0.8, n)); col *= 0.75 + 0.5 * n;
			float tt = uTime * 0.37; float ra = step(0.55, hash(vec2(floor(tt), 3.0))) * exp(-fract(tt) * 9.0) * (0.6 + 0.4 * sin(uTime * 60.0)); ra = max(ra, uBeat * uWarp * 0.55);
			col += uLight * ra * smoothstep(0.35, 0.8, n) * 0.9;
			// claro entre las nubes: la luz del recuerdo
			col += uLight * exp(-d * 5.0) * uCorona * (0.32 + 0.12 * sin(uTime * 0.8)); float ha = pow(0.5 + 0.5 * sin(p.x / (p.y + 0.75) * 16.0 + 1.0), 4.0) * smoothstep(-0.5, 0.4, p.y) * exp(-abs(p.x) * 2.5); col += uLight * ha * uAurora * 0.28;
			// la cara
			vec2 q = p - vec2(0.0, -0.16); float ce = smoothstep(0.42, 0.10, length(q * vec2(0.9, 1.2))); float oj = smoothstep(0.075, 0.055, length((vec2(abs(q.x) - 0.115, q.y + 0.02)) * vec2(0.95, 0.62))); float la = smoothstep(0.018, 0.0, abs(abs(q.x) - 0.115 - 0.01 * sin(q.y * 30.0 + uTime))) * step(0.0, q.y) * smoothstep(0.38, 0.05, q.y); float bo = smoothstep(0.012, 0.0, abs(q.y - 0.15 + q.x * q.x * 1.6)) * step(abs(q.x), 0.13);
			float fa = max(uReveal, ra * 0.7); col = mix(col, uNebula * 1.5 + uLight * 0.12, ce * fa * 0.6); col = mix(col, vec3(0.0), clamp(oj + la * 0.8 + bo, 0.0, 1.0) * fa); col += uLight * smoothstep(0.014, 0.006, length(vec2(abs(q.x) - 0.115, q.y + 0.02))) * fa * 1.4;
			for (int i = 0; i < 4; i++) { float f = float(i); vec2 g = vec2(p.x + p.y * (0.16 + 0.2 * uWarp), p.y) * vec2(30.0 + f * 20.0, 2.6); g.y -= uTime * (6.0 + f * 1.8); vec2 id = floor(g); vec2 r = fract(g) - vec2(hash(id), 0.5); col += mix(uLight, vec3(1.0), 0.3) * smoothstep(0.06, 0.0, abs(r.x)) * smoothstep(0.5, 0.0, abs(r.y)) * step(0.45, hash(id + 5.0)) * 0.17 * uStars; }
			col *= uNight; col += (hash(uv * 913.0 + fract(uTime)) - 0.5) / 160.0;
			gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
		}')
	public function new() { super(); }
}

/** El aire que mueve árboles, trigo, cintas y telones: dobla más cuanto más lejos de la raíz. **/
class VientoShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uBeat;
		uniform float uRaiz;
		uniform float uAmp;
		uniform float uVel;
		void main() {
			vec2 uv = openfl_TextureCoordv;
			float w = uRaiz > 0.0 ? clamp((uRaiz - uv.y) / uRaiz, 0.0, 1.0) : clamp(uv.y, 0.0, 1.0);
			w = pow(w, 1.4);
			float t = uTime * uVel;
			float d = sin(t + uv.x * 5.0) * 0.6 + sin(t * 2.3 + uv.x * 11.0 + uv.y * 4.0) * 0.28 + sin(t * 5.1 + uv.x * 23.0) * 0.12;
			uv.x += d * w * uAmp * (1.0 + 0.6 * uBeat);
			uv.y += abs(d) * w * w * uAmp * 0.25;
			gl_FragColor = (uv.x < 0.0 || uv.x > 1.0 || uv.y > 1.0) ? vec4(0.0) : flixel_texture2D(bitmap, uv);
		}
	')
	public function new() { super(); }
}
