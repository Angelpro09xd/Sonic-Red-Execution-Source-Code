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
