package redui;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

typedef Linea = {q:String, t:String, ?t0:String, ?golpe:Bool}
typedef Historia = {?antes:Array<Linea>, ?despues:Array<Linea>, ?voces:Array<Array<Dynamic>>, ?bpm:Float, ?desfase:Float, ?libre:Bool}

/**
 * La historia del mod. Cada canción la cuenta en `data/<cancion>/historia.json`:
 * `antes` y `despues` son conversaciones del modo historia; `voces`, frases durante la canción
 * ([compás, quién, texto, compases que dura]).
 * ACEPTAR avanza, ATRÁS salta la escena.
 */
class Cronica extends FlxGroup
{
	/** Nombre en pantalla, icono y color de cada voz. **/
	static var REPARTO:Map<String, Array<Dynamic>> = [
		'tails' => ['TAILS', 'tails', 0xFFFFC83A],
		'sonic' => ['SONIC', 'sonic', 0xFF4F7DFF],
		'guardian' => ['EL GUARDIÁN', 'guardian', 0xFF35BED6],
		'carmesi' => ['EL GUARDIÁN CARMESÍ', 'guardian-carmesi', 0xFFFF4A3C],
		'nucleo' => ['NÚCLEO-0', 'nucleo', 0xFFFF9A2E],
		'nerea' => ['NEREA', 'nerea', 0xFF4FE3C0],
		'trece' => ['TRECE', 'trece', 0xFFE8C15A],
		'eco' => ['ECO', 'eco', 0xFFFF3B6B],
		'nana' => ['NANA', 'nana', 0xFFF2A7C3],
		'maestro' => ['EL MAESTRO', 'maestro', 0xFFE9D27A],
		'espantajo' => ['EL ESPANTAJO', 'espantajo', 0xFFFF8A2B],
		'locutor' => ['EL LOCUTOR', 'locutor', 0xFF7FE9FF],
		'rey' => ['EL REY HUECO', 'rey', 0xFFE6DDBE],
		'legion' => ['LEGIÓN', 'legion', 0xFFFF3B3B],
		'' => ['', '', 0xFFF1E6DA]
	];

	public static function leer(cancion:String):Historia
	{
		#if sys
		var ruta:String = 'data/' + Paths.formatToSongPath(cancion) + '/historia.json';
		for (r in [#if MODS_ALLOWED Paths.modFolders(ruta), #end Paths.getPreloadPath(ruta)])
			if (sys.FileSystem.exists(r)) {
				try { return haxe.Json.parse(sys.io.File.getContent(r)); }
				catch (e:Dynamic) { trace('historia.json no válido: ' + e); }
			}
		#end
		return null;
	}

	/** Derrotas de toda la partida guardada: hay quien las recuerda. **/
	public static function caidas():Int
		return FlxG.save.data.caidas == null ? 0 : FlxG.save.data.caidas;

	public static function anotarCaida():Void
	{
		FlxG.save.data.caidas = caidas() + 1;
		FlxG.save.flush();
	}

	var lineas:Array<Linea>;
	var alAcabar:Void->Void;
	var i:Int = -1;
	var letras:Float = 0;
	var texto:String = '';
	var cerrando:Bool = false;
	var tiempo:Float = 0;
	var temblor:Float = 0;

	var velo:FlxSprite;
	var caja:FlxSprite;
	var filo:FlxSprite;
	var retrato:FlxSprite;
	var nombre:FlxText;
	var cuerpo:FlxText;
	var ayuda:FlxText;
	var quien:String = null;
	var izquierda:Bool = true;
	/** Prefijo de las grabaciones: `hist-<cancion>-<antes|despues>`. **/
	var clave:String;
	/** Nadie está a los mandos: las frases pasan solas. **/
	var solo:Bool;
	var habla:flixel.system.FlxSound = null;
	var prisa:Float = 46;
	var espera:Float = 0;
	var carrete:FlxSprite;
	var base:Float = 0;

	public function new(lineas:Array<Linea>, cam:FlxCamera, alAcabar:Void->Void, clave:String = '', solo:Bool = false)
	{
		super();
		this.lineas = lineas;
		this.alAcabar = alAcabar;
		this.clave = clave; this.solo = solo;
		velo = panel(0, 0, FlxG.width, FlxG.height, RedUI.INK);
		retrato = new FlxSprite();
		retrato.visible = false;
		add(retrato);
		caja = new FlxSprite(0, 500).loadGraphic(Paths.image('cinta/lisa'));
		caja.origin.set(); caja.scale.set(FlxG.width / caja.frameWidth, 220 / caja.frameHeight); caja.color = 0xFF6A4A4E; add(caja);
		filo = panel(0, 497, FlxG.width, 3, FlxColor.WHITE);
		velo.alpha = caja.alpha = filo.alpha = 0;
		filo.origin.x = 0;
		filo.scale.x = 0;
		carrete = new FlxSprite(0, 0).loadGraphic(Paths.image('cinta/carrete')); carrete.antialiasing = ClientPrefs.globalAntialiasing; carrete.scale.set(.42, .42); carrete.setPosition(640 - carrete.frameWidth / 2, 498 - carrete.frameHeight / 2); add(carrete);
		nombre = RedUI.text(0, 514, '', 34);
		cuerpo = RedUI.text(0, 562, '', 32, false);
		ayuda = RedUI.text(0, 690, Idioma.ingles() ? 'ENTER  NEXT      ESC  SKIP' : 'ENTER  SEGUIR      ESC  SALTAR', 18, false);
		ayuda.x = FlxG.width - ayuda.width - 26;
		ayuda.alpha = .55;
		for (t in [nombre, cuerpo, ayuda]) add(t);
		for (m in members) m.cameras = [cam];
		FlxTween.tween(velo, {alpha: .74}, .5);
		FlxTween.tween(caja, {alpha: .93}, .4);
		FlxTween.tween(filo, {alpha: 1, 'scale.x': 1}, .7, {ease: FlxEase.quartOut});
		siguiente();
	}

	function panel(x:Float, y:Float, w:Int, h:Int, c:FlxColor):FlxSprite
	{
		var s = new FlxSprite(x, y).makeGraphic(w, h, c);
		s.scrollFactor.set();
		add(s);
		return s;
	}

	function siguiente():Void
	{
		i++;
		if (i >= lineas.length) { cerrar(); return; }
		var l = lineas[i];
		var q:Array<Dynamic> = REPARTO.exists(l.q) ? REPARTO.get(l.q) : REPARTO.get('');
		var primera = caidas() == 0 && l.t0 != null;
		texto = Idioma.t(primera ? l.t0 : l.t);
		calla();
		espera = 0; prisa = 46;
		var v = clave == '' ? null : Idioma.voz(clave + '-' + i + (primera ? '-0' : ''));
		if (v != null) {
			habla = new flixel.system.FlxSound().loadEmbedded(v);
			FlxG.sound.list.add(habla);
			habla.play();
			// la frase se escribe al paso de la voz; la grabación acaba con cola de sala
			prisa = texto.length / Math.max(.6, habla.length / 1000 - 1.5);
		}
		texto = StringTools.replace(texto, '{caidas}', Std.string(caidas()));
		letras = 0;
		cuerpo.text = '';
		var color:FlxColor = q[2];
		nombre.text = Idioma.t(q[0]);
		nombre.color = color;
		filo.color = color;
		var hay:Bool = q[1] != '';
		izquierda = l.q == 'tails';
		if (l.q != quien) {
			quien = l.q;
			retrato.visible = hay;
			if (hay) {
				// figura entera si la hay; si no, el icono en grande
				var entera = RECORTES.contains(q[1]);
				var g = Paths.image(entera ? 'cine/c-' + q[1] : 'icons/icon-' + q[1]);
				if (g == null) retrato.visible = false;
				else {
					retrato.loadGraphic(g, true, entera ? g.width : Std.int(g.width / 2), g.height);
					retrato.animation.add('a', [0], 0, false);
					retrato.animation.play('a');
					retrato.antialiasing = ClientPrefs.globalAntialiasing;
					base = entera ? 700 / g.height : 2;
					retrato.scale.set(base, base);
					retrato.updateHitbox();
					retrato.scrollFactor.set();
					retrato.flipX = izquierda && !entera;
					// la figura asoma por detrás de la caja, de las rodillas para arriba
					retrato.y = entera ? 34 : 504 - retrato.height;
					var fin:Float = izquierda ? (entera ? -190 : 40) : FlxG.width - retrato.width + (entera ? 170 : -40);
					retrato.x = fin + (izquierda ? -160 : 160);
					retrato.alpha = 0;
					FlxTween.cancelTweensOf(retrato);
					FlxTween.tween(retrato, {x: fin, alpha: 1}, .4, {ease: FlxEase.quartOut});
				}
			}
		}
		// el narrador va centrado y sin retrato
		nombre.fieldWidth = cuerpo.fieldWidth = 1120;
		nombre.x = cuerpo.x = 80;
		nombre.alignment = !hay ? CENTER : izquierda ? LEFT : RIGHT;
		cuerpo.alignment = nombre.alignment;
		if (l.golpe == true) { temblor = 1; FlxG.sound.play(Paths.sound('red/latido'), .9); }
	}

	/** De quién hay dibujo de cuerpo entero. **/
	static var RECORTES:Array<String> = ['nana', 'maestro', 'espantajo', 'locutor', 'rey', 'legion', 'nerea', 'trece', 'eco', 'nucleo', 'guardian-carmesi', 'tails', 'sonic', 'guardian'];

	function calla():Void
	{
		if (habla != null) { habla.stop(); FlxG.sound.list.remove(habla, true); habla.destroy(); habla = null; }
	}

	function cerrar():Void
	{
		if (cerrando) return;
		cerrando = true;
		calla();
		for (m in members) {
			var s:FlxSprite = cast m;
			FlxTween.cancelTweensOf(s);
			FlxTween.tween(s, {alpha: 0}, .35);
		}
		// un poco después, para que la misma pulsación no abra el menú de pausa
		new flixel.util.FlxTimer().start(.4, function(_) {
			kill();
			if (alAcabar != null) alAcabar();
		});
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		if (cerrando) return;
		tiempo += dt;
		temblor *= Math.exp(-dt * 5);
		retrato.offset.y = Math.sin(tiempo * 2.2) * 5 - (retrato.height - retrato.frameHeight) * .5;
		cuerpo.offset.set(FlxG.random.float(-6, 6) * temblor, FlxG.random.float(-5, 5) * temblor);
		var antes:Int = Std.int(letras);
		letras = Math.min(texto.length, letras + dt * prisa);
		var n:Int = Std.int(letras);
		if (n != antes) {
			cuerpo.text = texto.substr(0, n);
			if (habla == null && n % 3 == 0) FlxG.sound.play(Paths.sound('dialogue'), .28);
		}
		var suena = habla != null && habla.playing;
		carrete.angle += dt * (n < texto.length ? 260 : 40);
		if (retrato.visible) { var b = base * (1 + (suena && n < texto.length ? Math.abs(Math.sin(tiempo * 13)) * .022 : 0)); retrato.scale.set(b, b); }
		// con voz (o sin nadie a los mandos) la conversación avanza sola
		if (n >= texto.length && !suena && (habla != null || solo)) { espera += dt; if (espera > (habla != null ? .15 : .8 + texto.length * .02)) { siguiente(); return; } }
		ayuda.alpha = n >= texto.length ? .55 + .35 * Math.sin(tiempo * 5) : .3;

		var c = PlayerSettings.player1.controls;
		if (c.BACK) cerrar();
		else if (c.ACCEPT) {
			if (n < texto.length) { letras = texto.length; cuerpo.text = texto; }
			else siguiente();
		}
	}
}

/** Frases que los personajes sueltan durante la canción. **/
class Voces extends FlxGroup
{
	var frases:Array<Array<Dynamic>>;
	var compas:Float;
	var desfase:Float;
	var fondo:FlxSprite;
	var txt:FlxText;
	var actual:Int = -1;

	public function new(h:Historia, bpm:Float, cam:FlxCamera)
	{
		super();
		frases = h.voces;
		compas = 240000 / (h.bpm != null ? h.bpm : bpm);
		desfase = h.desfase != null ? h.desfase : 0;
		fondo = new FlxSprite(0, 540).makeGraphic(1, 46, RedUI.INK);
		txt = RedUI.text(0, 543, '', 30, false);
		txt.setBorderStyle(OUTLINE, 0xE0070204, 2);
		for (s in [fondo, cast(txt, FlxSprite)]) { s.scrollFactor.set(); s.cameras = [cam]; s.alpha = 0; add(s); }
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		var b:Float = (Conductor.songPosition - desfase) / compas;
		var toca:Int = -1;
		for (i in 0...frases.length) if (b >= frases[i][0] && b < frases[i][0] + frases[i][3]) toca = i;
		if (toca != actual && toca >= 0) {
			var q = @:privateAccess Cronica.REPARTO.get(frases[toca][1]);
			txt.text = Idioma.t(frases[toca][2]);
			txt.color = q == null ? RedUI.BONE : q[2];
			txt.screenCenter(X);
			fondo.setGraphicSize(Std.int(txt.width) + 44, 46);
			fondo.updateHitbox();
			fondo.screenCenter(X);
			txt.y = 553;
		}
		actual = toca;
		var k = RedUI.ease(dt, 11);
		txt.alpha += ((toca >= 0 ? 1 : 0) - txt.alpha) * k;
		fondo.alpha += ((toca >= 0 ? .62 : 0) - fondo.alpha) * k;
		txt.y += (543 - txt.y) * k;
	}
}
