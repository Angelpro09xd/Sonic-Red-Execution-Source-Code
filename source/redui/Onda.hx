package redui;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.system.FlxSound;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/** La forma de onda de verdad de una canción, leída del sonido ya cargado. **/
@:access(flixel.system.FlxSound._sound)
@:access(openfl.media.Sound.__buffer)
class Onda extends FlxSprite
{
	public function new(s:FlxSound, w:Int, h:Int, paso:Int = 5)
	{
		super();
		var bmp = new BitmapData(w, h, true, 0);
		var n = Std.int(w / paso);
		var picos = mide(s, n);
		var tope = .05;
		for (p in picos) if (p > tope) tope = p;
		for (i in 0...n) {
			var a = Math.max(2, Math.pow(picos[i] / tope, 1.4) * h);
			bmp.fillRect(new Rectangle(i * paso, (h - a) / 2, paso - 2, a), 0xFFFFFFFF);
		}
		loadGraphic(FlxGraphic.fromBitmapData(bmp, false, null, false));
	}

	static function mide(s:FlxSound, n:Int):Array<Float>
	{
		#if sys
		if (s != null && s._sound != null && s._sound.__buffer != null && s._sound.__buffer.data != null && s._sound.__buffer.bitsPerSample == 16) {
			var data = s._sound.__buffer.data;
			var cuadro = s._sound.__buffer.channels * 2;
			var total = Std.int(data.length / cuadro);
			var r = [];
			for (i in 0...n) {
				var suma = 0.;
				var de = i / n * total; var salto = total / n / 48;
				for (k in 0...48) {
					var p = Std.int(de + k * salto) * cuadro;
					if (p + 1 >= data.length) break;
					var v:Int = data[p] | (data[p + 1] << 8);
					if (v > 32767) v -= 65536;
					suma += Math.abs(v) / 32768;
				}
				r.push(suma / 48);
			}
			return r;
		}
		#end
		return [for (i in 0...n) .4 + .3 * Math.sin(i * .7) * Math.sin(i * .13)];
	}
}
