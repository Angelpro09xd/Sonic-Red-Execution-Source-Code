package redui;

import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;

/**
 * La cinta: todos los menús son fotogramas de una misma película que cruza la pantalla en perspectiva.
 * Se rebobina con inercia (`meta`), vibra con la música y el fotograma del centro puede abrirse hasta llenar la pantalla.
 */
class Cinta extends FlxGroup
{
	static inline var LADO:Int = 4;

	/** Fotograma que está bajo el cabezal; puede salirse de rango, las imágenes dan la vuelta. **/
	public var pos:Float = 0;
	public var meta:Float = 0;
	public var vel:Float = 0;
	public var cx:Float = 640;
	public var cy:Float = 540;
	public var largo:Float = 400;
	public var alto:Float = 236;
	public var abre:Float = 0;
	/** Cuánto se retuerce lejos del cabezal. **/
	public var retuerce:Float = 1;
	public var cerrados:Int->Bool = null;
	public var da_vueltas:Bool = true;

	var imgs:Array<String>;
	var base:Array<Tira> = [];
	var fotos:Array<Tira> = [];
	var tiempo:Float = 0;
	var espectro:MusicSpectrum;

	public function new(imgs:Array<String>, espectro:MusicSpectrum)
	{
		super();
		this.imgs = imgs; this.espectro = espectro;
		// de fuera hacia dentro, para que el centro quede encima
		var orden = [for (d in 0...LADO + 1) for (s in [-1, 1]) if (d > 0 || s > 0) s * (LADO - d)];
		for (j in orden) if (LADO - Math.abs(j) >= 0) pieza(j);
	}

	function pieza(j:Int):Void
	{
		if (Lambda.exists(base, function(b) return b.ID == j)) return;
		var t = new Tira('cinta/cinta', 16); t.ID = j;
		t.sitio = function(u, v, p) donde(j, u, v * 2 - 1, p, false);
		t.luz = function(u) return claro(j, u, .85);
		base.push(t); add(t);
		if (imgs.length == 0) return;
		var f = new Tira(imgs[0], 16); f.ID = j;
		f.sitio = function(u, v, p) donde(j, .05 + u * .9, (v * 2 - 1) * .70, p, j == 0);
		f.luz = function(u) return claro(j, u, 1) * (cerrados != null && cerrados(indice(j)) ? .16 : 1);
		fotos.push(f); add(f);
	}

	inline function indice(j:Int):Int
	{
		var k = Math.round(pos) + j;
		return ((k % imgs.length) + imgs.length) % imgs.length;
	}

	inline function banda(s:Float):Float
	{
		if (espectro == null) return 0;
		return espectro.bands[Std.int(Math.min(espectro.bands.length - 1, Math.abs(s) * 7))];
	}

	/** Curva en el espacio: se aleja y se retuerce a los lados del cabezal. **/
	function donde(j:Int, u:Float, v:Float, p:FlxPoint, crece:Bool):Void
	{
		var s:Float = j - (pos - Math.round(pos)) + u - .5;
		var ab = Math.abs(s);
		var x = s * largo;
		var z = s * s * 95 + Math.sin(s * 1.7 + tiempo * .7) * 26 * Math.min(1, ab);
		var y = -s * s * 13 + Math.sin(s * 1.25 - tiempo * .8) * 20 * Math.min(1, ab * 1.4) - banda(s) * 22 * Math.sin(s * 9 + tiempo * 6) * Math.min(1, ab * 1.6);
		var g = retuerce * (Math.sin(s * .85 + tiempo * .35) * .75 * Math.max(0, ab - .35) + s * .10) + FlxMath.bound(vel * .05, -.35, .35);
		var h = alto / 2 * (1 + espectro.pulse * .025);
		z += Math.sin(g) * v * h * .9;
		var f = 1000 / (1000 + z);
		p.x = cx + x * f + v * Math.sin(g) * 18; p.y = cy + (y + v * Math.cos(g) * h) * f;
		if (crece && abre > 0) { p.x += ((u - .05) / .9 * FlxG.width - p.x) * abre; p.y += ((v / .70 + 1) / 2 * FlxG.height - p.y) * abre; }
	}

	function claro(j:Int, u:Float, k:Float):Float
	{
		var s:Float = j - (pos - Math.round(pos)) + u - .5;
		var ab = Math.abs(s);
		var brillo = Math.exp(-Math.pow(s * 1.3 - Math.sin(tiempo * .5) * 1.6, 2) * 3) * .22;
		return k * (FlxMath.bound(1.08 - Math.max(0, ab - .42) * .42, .16, 1.08) + brillo);
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		tiempo += dt;
		var antes = pos;
		pos += (meta - pos) * RedUI.ease(dt, 8.5);
		if (Math.abs(meta - pos) < .0008) pos = meta;
		vel += ((pos - antes) / Math.max(dt, .001) - vel) * RedUI.ease(dt, 18);
		for (f in fotos) {
			if (!da_vueltas) { var k = Math.round(pos) + f.ID; f.visible = k >= 0 && k < imgs.length; if (!f.visible) continue; }
			f.pon(imgs[indice(f.ID)]);
		}
	}
}
