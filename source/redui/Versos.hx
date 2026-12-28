package redui;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

typedef Verso = {b:Float, t:String, es:String, p:Array<Float>, f:Float, q:String, c:String}
typedef Libreto = {bpm:Float, desfase:Float, versos:Array<Verso>}

/**
 * La letra se lee mientras se canta. `data/<cancion>/versos.json`: cada verso lleva el compás en que
 * empieza cada palabra (`p`), así que se encienden una a una; debajo, la traducción.
 */
class Versos extends FlxGroup
{
	public static function leer(cancion:String):Libreto
	{
		#if sys
		var ruta:String = 'data/' + Paths.formatToSongPath(cancion) + '/versos.json';
		for (r in [#if MODS_ALLOWED Paths.modFolders(ruta), #end Paths.getPreloadPath(ruta)])
			if (sys.FileSystem.exists(r)) {
				try { return haxe.Json.parse(sys.io.File.getContent(r)); }
				catch (e:Dynamic) { trace('versos.json no válido: ' + e); }
			}
		#end
		return null;
	}

	var d:Libreto;
	var compas:Float;
	var cam:FlxCamera;
	var vivos:Array<Renglon> = [];
	var ultimo:Float = -99;

	public function new(d:Libreto, cam:FlxCamera)
	{
		super();
		this.d = d;
		this.cam = cam;
		compas = 240000 / d.bpm;
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		var b:Float = PlayState.instance.endingSong ? -99 : (Conductor.songPosition - d.desfase) / compas;
		var antes:Float = 260 / compas; // aparece un poco antes de que lo canten
		if (Math.abs(b - ultimo) < 1.5) for (v in d.versos) if (ultimo < v.b - antes && b >= v.b - antes) {
			var ocupado:Bool = false;
			for (r in vivos) if (!r.sale && r.fila == 0) { if (r.v.f <= v.b + .3) r.sale = true; else ocupado = true; }
			var r = new Renglon(v, compas, ocupado ? 1 : 0, cam);
			vivos.push(r);
			add(r);
		}
		ultimo = b;
		var i = vivos.length;
		while (i-- > 0) {
			var r = vivos[i];
			if (b >= r.v.f + .12 || b < r.v.b - 1.5) r.sale = true;
			r.mover(b, dt);
			if (r.sale && r.luz < .02) { vivos.remove(r); remove(r, true); r.destroy(); }
		}
	}
}

class Renglon extends FlxGroup
{
	public var v:Verso;
	public var fila:Int;
	public var sale:Bool = false;
	public var luz:Float = 0;

	var compas:Float;
	var fondo:FlxSprite;
	var filo:FlxSprite;
	var es:FlxText;
	var palabras:Array<FlxText> = [];
	var y0:Float;
	var tam:Int;
	var color:FlxColor;

	public function new(v:Verso, compas:Float, fila:Int, cam:FlxCamera)
	{
		super();
		this.v = v; this.compas = compas; this.fila = fila;
		color = FlxColor.fromString(v.c);
		// el voto de cada voz: grande si el verso es corto, ajustado si es largo
		tam = v.t.length < 26 ? 50 : v.t.length < 38 ? 42 : 34;
		y0 = ClientPrefs.downScroll ? 128 + fila * 92 : 520 - fila * 92;
		fondo = new FlxSprite().makeGraphic(1, 1, RedUI.INK);
		filo = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		filo.color = color;
		add(fondo); add(filo);
		var x:Float = 0;
		for (w in v.t.split(' ')) {
			var t = RedUI.text(x, y0, w, tam, true);
			t.setBorderStyle(OUTLINE, 0xF0060103, 3);
			add(t); palabras.push(t);
			x += t.width + tam * .2;
		}
		var ancho = x - tam * .2;
		var dx = (FlxG.width - ancho) / 2;
		for (t in palabras) t.x += dx;
		es = RedUI.text(0, y0 + tam + 8, Idioma.ingles() ? '' : v.es, 22, false, 0xFFD9CCC4);
		es.setBorderStyle(OUTLINE, 0xD0060103, 2);
		es.x = (FlxG.width - es.width) / 2;
		add(es);
		var an = Math.max(ancho, es.width) + 70;
		fondo.setGraphicSize(Std.int(an), tam + 46); fondo.updateHitbox();
		fondo.setPosition((FlxG.width - an) / 2, y0 - 6);
		filo.origin.set(0, 0); filo.offset.set(0, 0); filo.scale.set(1, 3);
		filo.setPosition(dx, y0 + tam + 5);
		filo.scale.x = 1;
		for (m in members) { m.cameras = [cam]; var s:FlxSprite = cast m; s.scrollFactor.set(); s.alpha = 0; }
		anchoTotal = ancho;
	}

	var anchoTotal:Float;

	public function mover(b:Float, dt:Float):Void
	{
		luz += ((sale ? 0 : 1) - luz) * RedUI.ease(dt, sale ? 11 : 13);
		fondo.alpha = luz * .58;
		es.alpha = luz * .85;
		var hecho:Float = 0;
		for (i in 0...palabras.length) {
			var t = palabras[i]; var en = v.p[i];
			var canta:Bool = b >= en;
			var k = canta ? Math.exp(-(b - en) * compas / 240) : 0; // golpe al empezar la palabra
			t.color = canta ? FlxColor.interpolate(color, FlxColor.WHITE, k) : 0xFFB9ACA8;
			t.alpha = luz * (canta ? 1 : .62);
			t.scale.set(1 + k * .13, 1 + k * .13);
			t.y = y0 - k * 7 + (1 - luz) * (sale ? -12 : 14);
			var sig = i + 1 < v.p.length ? v.p[i + 1] : v.f;
			var q = Math.max(0, Math.min(1, (b - en) / Math.max(.01, sig - en)));
			if (q > 0) hecho = t.x + t.width * q - filo.x;
		}
		filo.alpha = luz * .9;
		filo.scale.x = Math.max(1, Math.min(anchoTotal, hecho));
	}
}
