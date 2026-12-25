package redui;

import flixel.FlxG;
import flixel.system.FlxAssets.FlxShader;
import flixel.system.FlxSound;

/** El motor de la pletina: la música del juego frena, acelera y se para como una cinta de verdad. **/
@:access(flixel.system.FlxSound)
@:access(openfl.media.SoundChannel)
@:access(lime.media.AudioSource)
@:access(lime._internal.backend.native.NativeAudioSource)
class Pletina
{
	public static var tono(default, null):Float = 1;
	public static var meta:Float = 1;
	static var rebobina:FlxSound = null;

	public static function velocidad(s:FlxSound, v:Float):Void
	{
		#if (cpp || hl)
		if (s == null || s._channel == null || s._channel.__source == null) return;
		var b:Dynamic = s._channel.__source.__backend;
		if (b != null && b.handle != null) lime.media.openal.AL.sourcef(b.handle, lime.media.openal.AL.PITCH, Math.max(.02, v));
		#end
	}

	/** `giro`: velocidad de la cinta en fotogramas por segundo; negativa rebobina. **/
	public static function update(dt:Float, giro:Float = 0):Void
	{
		var quiere = meta;
		if (Math.abs(giro) > .25) quiere = giro > 0 ? 1 + Math.min(.55, giro * .07) : Math.max(.45, 1 + giro * .07);
		tono += (quiere - tono) * RedUI.ease(dt, quiere < .1 ? 5 : 9);
		velocidad(FlxG.sound.music, tono);
		var v = Math.min(1, Math.abs(giro) * .16);
		if (v > .05 && rebobina == null) { rebobina = FlxG.sound.play(Paths.sound('cinta/rebobina'), 0, true); if (rebobina != null) rebobina.persist = true; }
		if (rebobina != null) { rebobina.volume = v * .34; velocidad(rebobina, .7 + v * .9); }
	}

	/** Al salir de un menú: motor a velocidad normal y rebobinado callado. **/
	public static function suelta():Void
	{
		meta = 1; tono = 1;
		velocidad(FlxG.sound.music, 1);
		if (rebobina != null) { rebobina.stop(); rebobina.destroy(); rebobina = null; }
	}

	public static inline function ruido(n:String, vol:Float = .7):Void FlxG.sound.play(Paths.sound('cinta/' + n), vol);
}

/** Lo que ve la pletina: arrastre de imagen con la velocidad, colores separados, grano y la vuelta a la cara B. **/
class PletinaShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uVel;
		uniform float uGiro;
		uniform float uBeat;
		uniform float uCara;
		float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
		void main() {
			vec2 uv = openfl_TextureCoordv;
			float c = cos(uGiro), s = sin(uGiro);
			vec2 q = uv - 0.5;
			float k = 1.0 / max(abs(c), 0.03);
			q.x *= k; q.y *= 1.0 + q.x * s * 0.55 * sign(c) + s * 0.25;
			vec2 u = q + 0.5;
			float v = clamp(abs(uVel), 0.0, 1.0);
			float fila = floor(u.y * 180.0);
			float tira = smoothstep(0.90, 1.0, sin(u.y * 5.0 - uTime * (2.0 + v * 14.0)) * 0.5 + 0.5);
			u.x += (h(vec2(fila, floor(uTime * 30.0))) - 0.5) * (0.0006 + v * 0.030 * (0.25 + tira)) + sin(u.y * 40.0 + uTime * 30.0) * v * 0.0016;
			float a = 0.0011 + v * 0.0065 + uBeat * 0.0012;
			vec4 t = flixel_texture2D(bitmap, u);
			vec3 col = vec3(flixel_texture2D(bitmap, u + vec2(a, 0.0)).r, t.g, flixel_texture2D(bitmap, u - vec2(a, 0.0)).b);
			col += tira * v * 0.35 * h(vec2(u.x * 90.0 + uTime * 60.0, fila));
			col *= 0.955 + 0.045 * sin(u.y * 1130.0);
			col += (h(uv * 900.0 + fract(uTime)) - 0.5) * 0.045;
			col = mix(col, col.bgr * vec3(0.75, 0.9, 1.05), uCara * 0.42);
			vec2 e = uv - 0.5;
			col *= 1.0 - dot(e, e) * 0.85;
			float dentro = step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
			gl_FragColor = vec4(col * dentro * (0.35 + 0.65 * abs(c)), 1.0);
		}
	')
	public function new() { super(); }
}
