package redui;

import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/** Un casete entero: carcasa, etiqueta escrita a mano y dos carretes cuya cinta pasa de uno a otro. **/
class Casete extends FlxGroup
{
	public var x:Float = 0;
	public var y:Float = 0;
	public var escala:Float = 1;
	/** Parte de la canción que ya ha pasado. **/
	public var parte:Float = 0;
	public var vel:Float = 0;
	public var tinte:FlxColor = 0xFF7A0E18;

	var caja:FlxSprite;
	var rollos:Array<FlxSprite> = [];
	var ejes:Array<FlxSprite> = [];
	var titulo:FlxText;
	var linea:FlxText;
	var fondo:FlxSprite;

	public function new()
	{
		super();
		fondo = new FlxSprite().makeGraphic(1, 1, 0xFF0A0406); add(fondo);
		for (i in 0...2) { var r = pieza('rollo'); rollos.push(r); }
		for (i in 0...2) { var r = pieza('carrete'); ejes.push(r); }
		caja = pieza('casete');
		titulo = RedUI.text(0, 0, '', 84, true, 0xFF1A0A0C); titulo.setBorderStyle(NONE); add(titulo);
		linea = RedUI.text(0, 0, '', 38, false, 0xFF7A0E18); linea.setBorderStyle(NONE); add(linea);
	}

	function pieza(n:String):FlxSprite
	{
		var s = new FlxSprite().loadGraphic(Paths.image('cinta/' + n));
		s.antialiasing = ClientPrefs.globalAntialiasing; add(s); return s;
	}

	public function etiqueta(a:String, b:String):Void { titulo.text = a; linea.text = b; }

	inline function en(s:FlxSprite, px:Float, py:Float, e:Float):Void
	{
		s.scale.set(e * escala, e * escala);
		s.setPosition(x + (px - 500) * escala - s.frameWidth / 2, y + (py - 320) * escala - s.frameHeight / 2);
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		fondo.scale.set(550 * escala, 214 * escala); fondo.setPosition(x - .5, y + 18 * escala - .5);
		for (i in 0...2) {
			// el área de cinta es lo que se conserva, no el radio
			var q = i == 0 ? 1 - parte : parte;
			var r = Math.sqrt(48 * 48 + q * (138 * 138 - 48 * 48));
			en(rollos[i], 366 + i * 268, 338, r / 148); rollos[i].color = tinte;
			en(ejes[i], 366 + i * 268, 338, .62);
			var g = vel * 5200 / r * dt;
			rollos[i].angle += g; ejes[i].angle += g;
		}
		en(caja, 500, 320, 1);
		var k = Math.min(1, 730 / Math.max(1, titulo.frameWidth));
		titulo.scale.set(k * escala, k * escala); titulo.setPosition(x - titulo.frameWidth / 2, y - 206 * escala - titulo.frameHeight / 2);
		k = Math.min(1, 730 / Math.max(1, linea.frameWidth));
		linea.scale.set(k * escala, k * escala); linea.setPosition(x - linea.frameWidth / 2, y - 130 * escala - linea.frameHeight / 2);
	}
}
