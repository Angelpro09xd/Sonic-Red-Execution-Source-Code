package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.util.FlxColor;
import santuario.SantuarioEclipse;

/** Un mundo vivo para los menús: cielo con su shader y cinco capas que pueden correr sin fin. **/
@:access(santuario.SantuarioEclipse)
class Vista extends FlxGroup
{
	static var CAPAS:Array<Array<Float>> = [[90, 2.0, .14], [60, 1.75, .32], [140, 1.85, .72], [1205, 1.5, 1], [520, 1.75, 1.35]];
	static var LUZ:Map<String, String> = ['santuario' => 'rojo', 'forja' => 'alarma', 'hundida' => 'marea', 'torre' => 'laton', 'espejo' => 'cristal'];

	public var mundo:String = '';
	public var x:Float = 0;
	public var y:Float = 330;
	public var z:Float = .42;
	/** Camino recorrido: las capas se repiten en espejo. **/
	public var rueda:Float = 0;
	public var brillo:Float = 1;
	/** Entre las capas de fondo y el primer término. **/
	public var medio:FlxGroup = new FlxGroup();

	var cielo:FlxSprite;
	var sh:Dynamic;
	var act:Array<Float>;
	var tiempo:Float = 0;
	var espectro:MusicSpectrum;
	var piezas:Array<{a:FlxSprite, b:FlxSprite, d:Array<Float>}> = [];

	public function new(mundo:String, espectro:MusicSpectrum)
	{
		super();
		this.espectro = espectro;
		cielo = new FlxSprite(); cielo.scrollFactor.set(); add(cielo);
		for (i in 0...5) {
			if (i == 4) add(medio);
			var s = [for (k in 0...2) { var q = new FlxSprite(); q.scrollFactor.set(); q.antialiasing = ClientPrefs.globalAntialiasing; q.flipX = k == 1; add(q); q; }];
			piezas.push({a: s[0], b: s[1], d: CAPAS[i]});
		}
		pon(mundo);
	}

	public function pon(m:String):Void
	{
		if (m == mundo) return;
		mundo = m;
		act = SantuarioEclipse.AMBIENTES.get(LUZ.exists(m) ? LUZ.get(m) : m + '2');
		if (act == null) act = SantuarioEclipse.NEGRO;
		if (ClientPrefs.shaders) {
			if (cielo.graphic == null) cielo.makeGraphic(1280, 720, FlxColor.WHITE, false, 'santuario_cielo');
			sh = SantuarioEclipse.nuevoCielo(m); cielo.shader = sh;
		} else cielo.loadGraphic(Paths.image(m + '/cielo_fijo'));
		for (i in 0...5) for (s in [piezas[i].a, piezas[i].b]) s.loadGraphic(Paths.image('viaje/' + m + '_' + i));
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		tiempo += dt;
		var golpe = espectro == null ? 0. : espectro.pulse;
		if (sh != null) {
			inline function v3(i:Int):Array<Float> return [act[i], act[i + 1], act[i + 2]];
			sh.uTime.value = [tiempo + 20]; sh.uBeat.value = [golpe * .8];
			sh.uTop.value = v3(0); sh.uHorizon.value = v3(3); sh.uNebula.value = v3(6); sh.uLight.value = v3(9);
			sh.uCorona.value = [act[15]]; sh.uAurora.value = [act[16]]; sh.uStars.value = [act[17]];
			sh.uWarp.value = [act[18]]; sh.uReveal.value = [act[19]]; sh.uNight.value = [act[20] * brillo];
		} else cielo.color = FlxColor.fromRGBFloat(brillo, brillo, brillo);
		var l = brillo * (.94 + .1 * golpe);
		var col = FlxColor.fromRGBFloat(Math.min(1, l), Math.min(1, l), Math.min(1, l));
		for (p in piezas) {
			var e = p.d[1] * z / .45; var sf = p.d[2];
			var w = p.a.frameWidth * e - 2;
			var o = (x + rueda) * sf * z; o -= Math.floor(o / (2 * w)) * 2 * w;
			var c = 640 - o; if (o > w) c += 2 * w;
			var py = 360 + (p.d[0] - 330 - (y - 330) * sf) * z - p.a.frameHeight / 2;
			for (s in [p.a, p.b]) { s.scale.set(e, e); s.color = col; s.y = py; }
			p.a.x = c - p.a.frameWidth / 2;
			p.b.x = c + (c < 640 ? w : -w) - p.a.frameWidth / 2;
		}
	}
}
