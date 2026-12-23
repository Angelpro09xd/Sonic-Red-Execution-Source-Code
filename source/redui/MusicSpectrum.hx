package redui;

import flixel.FlxG;
import flixel.system.FlxSound;
import haxe.ds.Vector;

/**
 * Analiza en directo la canción que está sonando (FFT sobre el PCM ya decodificado).
 * No necesita datos precalculados: funciona con cualquier canción del mod.
 * En web no hay acceso al PCM, así que se imita el movimiento con el pulso del Conductor.
 **/
@:access(flixel.system.FlxSound._sound)
@:access(openfl.media.Sound.__buffer)
class MusicSpectrum
{
	static inline var SIZE:Int = 1024;
	static inline var BITS:Int = 10;

	/** Nivel de cada banda, de graves a agudos, entre 0 y 1. **/
	public var bands:Array<Float> = [];
	/** Energía de los graves, entre 0 y 1. **/
	public var bass:Float = 0;
	/** Vale 1 en cada golpe y decae enseguida. **/
	public var pulse:Float = 0;
	/** Verdadero solo en el frame en que se detecta un golpe. **/
	public var kick:Bool = false;

	/** Sonido a analizar; si es null se usa la música del juego. **/
	public var sound:FlxSound;

	var targets:Array<Float> = [];
	var re:Vector<Float>;
	var im:Vector<Float>;
	var window:Vector<Float>;
	var cosT:Vector<Float>;
	var sinT:Vector<Float>;
	var peak:Float = 0.02;
	var bassAverage:Float = 0;
	var cooldown:Float = 0;
	var wait:Float = 0;

	public function new(bandCount:Int = 32, ?sound:FlxSound)
	{
		this.sound = sound;
		for (i in 0...bandCount)
		{
			bands.push(0);
			targets.push(0);
		}

		re = new Vector<Float>(SIZE);
		im = new Vector<Float>(SIZE);
		window = new Vector<Float>(SIZE);
		cosT = new Vector<Float>(SIZE >> 1);
		sinT = new Vector<Float>(SIZE >> 1);
		for (i in 0...SIZE)
			window[i] = 0.5 - 0.5 * Math.cos(2 * Math.PI * i / (SIZE - 1));
		for (i in 0...(SIZE >> 1))
		{
			cosT[i] = Math.cos(2 * Math.PI * i / SIZE);
			sinT[i] = -Math.sin(2 * Math.PI * i / SIZE);
		}
	}

	public function update(elapsed:Float):Void
	{
		kick = false;
		cooldown -= elapsed;
		wait -= elapsed;

		var snd:FlxSound = sound != null ? sound : FlxG.sound.music;
		if (snd == null || !snd.playing)
		{
			for (i in 0...targets.length)
				targets[i] = 0;
		}
		else if (wait <= 0)
		{
			// 60 análisis por segundo bastan aunque el juego vaya a 240 FPS
			wait = 1 / 60;
			if (!analyse(snd))
				imitate(snd.time);
		}

		var up:Float = RedUI.ease(elapsed, 38);
		var down:Float = RedUI.ease(elapsed, 9);
		var low:Float = 0;
		var lowCount:Int = Std.int(Math.max(1, bands.length / 6));
		for (i in 0...bands.length)
		{
			bands[i] += (targets[i] - bands[i]) * (targets[i] > bands[i] ? up : down);
			if (i < lowCount)
				low += targets[i] / lowCount;
		}
		bass += (low - bass) * (low > bass ? up : down);

		if (low > bassAverage + 0.09 && low > 0.3 && cooldown <= 0)
		{
			kick = true;
			pulse = 1;
			cooldown = 0.24;
		}
		bassAverage += (low - bassAverage) * RedUI.ease(elapsed, 5);
		pulse *= Math.exp(-elapsed * 6.5);
	}

	function analyse(snd:FlxSound):Bool
	{
		#if sys
		if (snd._sound == null || snd._sound.__buffer == null || snd._sound.__buffer.data == null)
			return false;

		var buffer = snd._sound.__buffer;
		if (buffer.bitsPerSample != 16)
			return false;

		var data = buffer.data;
		var frame:Int = buffer.channels * 2;
		// un frame de cada dos: el doble de resolución en graves con el mismo coste
		var stride:Int = frame * 2;
		var start:Int = Std.int(snd.time / 1000 * buffer.sampleRate) * frame - (SIZE >> 1) * stride;
		var length:Int = data.length;

		for (i in 0...SIZE)
		{
			var pos:Int = start + i * stride;
			var value:Int = 0;
			if (pos >= 0 && pos + 1 < length)
			{
				value = data[pos] | (data[pos + 1] << 8);
				if (value > 32767)
					value -= 65536;
			}
			re[reverse(i)] = value / 32768 * window[i];
			im[i] = 0;
		}
		transform();

		var nyquist:Float = buffer.sampleRate / 4;
		var lowHz:Float = 45;
		var ratio:Float = Math.min(9500, nyquist * 0.95) / lowHz;
		var top:Float = 0;
		var binHz:Float = nyquist / (SIZE >> 1);
		for (b in 0...targets.length)
		{
			var from:Int = Std.int(Math.max(1, Math.floor(lowHz * Math.pow(ratio, b / targets.length) / binHz)));
			var to:Int = Std.int(Math.max(from + 1, Math.ceil(lowHz * Math.pow(ratio, (b + 1) / targets.length) / binHz)));
			var best:Float = 0;
			for (k in from...Std.int(Math.min(to, SIZE >> 1)))
			{
				var mag:Float = Math.sqrt(re[k] * re[k] + im[k] * im[k]);
				if (mag > best)
					best = mag;
			}
			// los agudos llevan menos energía: se compensan para que el anillo quede equilibrado
			best = best / (SIZE / 4) * (1 + 5 * b / targets.length);
			targets[b] = best;
			if (best > top)
				top = best;
		}

		// ganancia automática: una canción suave llena el anillo igual que una fuerte
		peak = Math.max(top, Math.max(0.02, peak * 0.997));
		// escala en decibelios (42 dB de rango), que es como percibe el oído
		for (b in 0...targets.length)
			targets[b] = Math.max(0, 1 + 20 * Math.log(Math.max(targets[b] / peak, 0.0001)) / Math.log(10) / 42);
		return true;
		#else
		return false;
		#end
	}

	function imitate(time:Float):Void
	{
		var beat:Float = time / Conductor.crochet;
		var hit:Float = Math.exp(-(beat - Math.floor(beat)) * 4);
		for (b in 0...targets.length)
		{
			var pos:Float = b / targets.length;
			var wave:Float = 0.5 + 0.5 * Math.sin(time * 0.004 * (1 + pos * 2) + b * 1.7);
			targets[b] = hit * (1 - pos) * 0.8 + wave * (0.2 + 0.35 * pos);
		}
	}

	static inline function reverse(value:Int):Int
	{
		var out:Int = 0;
		for (i in 0...BITS)
		{
			out = (out << 1) | (value & 1);
			value >>= 1;
		}
		return out;
	}

	function transform():Void
	{
		var half:Int = 1;
		while (half < SIZE)
		{
			var step:Int = Std.int((SIZE >> 1) / half);
			var base:Int = 0;
			while (base < SIZE)
			{
				for (k in 0...half)
				{
					var c:Float = cosT[k * step];
					var s:Float = sinT[k * step];
					var a:Int = base + k;
					var b:Int = a + half;
					var tr:Float = re[b] * c - im[b] * s;
					var ti:Float = re[b] * s + im[b] * c;
					re[b] = re[a] - tr;
					im[b] = im[a] - ti;
					re[a] += tr;
					im[a] += ti;
				}
				base += half * 2;
			}
			half *= 2;
		}
	}
}
