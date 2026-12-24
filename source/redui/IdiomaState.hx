package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.effects.FlxFlicker;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

/** Lo primero que se ve al estrenar el juego: en qué idioma se cuenta la historia. Luego se cambia en Opciones. **/
class IdiomaState extends MusicBeatState
{
	static var LENGUAS:Array<Array<String>> = [
		[Idioma.ES, 'La historia, narrada en español'],
		[Idioma.EN, 'The story, narrated in English']
	];

	var spectrum:MusicSpectrum;
	var filas:Array<{fondo:FlxSprite, filo:FlxSprite, nombre:FlxText, lema:FlxText, k:Float}> = [];
	var sel:Int = 0;
	var hecho:Bool = false;
	var reloj:Float = 0;
	var musica:FlxSound;

	override function create():Void
	{
		super.create();
		spectrum = new MusicSpectrum(36);
		add(new RedBackdrop(spectrum));
		add(tapa(.55));
		centrado(118, 'IDIOMA  /  LANGUAGE', 54, true);
		for (i in 0...2) {
			var x = 640 - 490 + i * 510;
			var fondo = new FlxSprite(x, 270).makeGraphic(470, 200, RedUI.INK);
			var filo = new FlxSprite(x, 464).makeGraphic(470, 6, FlxColor.WHITE);
			filo.color = RedUI.EMBER;
			var nombre = RedUI.text(0, 310, LENGUAS[i][0].toUpperCase(), 62, true);
			nombre.x = x + (470 - nombre.width) / 2;
			var lema = RedUI.text(0, 398, LENGUAS[i][1], 22, false);
			lema.x = x + (470 - lema.width) / 2;
			for (s in [fondo, filo, cast(nombre, FlxSprite), cast(lema, FlxSprite)]) add(s);
			filas.push({fondo: fondo, filo: filo, nombre: nombre, lema: lema, k: i == 0 ? 1 : 0});
		}
		centrado(548, 'ENTER  ELEGIR / CHOOSE', 24, false);
		centrado(590, 'Se puede cambiar en Opciones   ·   You can change it in Options', 19, false).alpha = .6;
		musica = new FlxSound().loadEmbedded(Paths.music('cine/encima'), true);
		FlxG.sound.list.add(musica);
		musica.volume = 0;
		musica.play();
		musica.fadeIn(1.5, 0, .45);
		FlxG.mouse.visible = true;
	}

	function tapa(a:Float):FlxSprite
	{
		var s = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		s.alpha = a;
		return s;
	}

	function centrado(y:Float, t:String, n:Int, g:Bool):FlxText
	{
		var x = RedUI.text(0, y, t, n, g);
		x.screenCenter(X);
		add(x);
		return x;
	}

	function mover(i:Int):Void
	{
		if (i == sel) return;
		sel = i;
		FlxG.sound.play(Paths.sound('red/scroll'));
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		spectrum.update(dt);
		reloj += dt;
		if (!hecho) {
			if (controls.UI_LEFT_P || controls.UI_RIGHT_P) mover(1 - sel);
			var clic = false;
			for (i in 0...2) if (FlxG.mouse.overlaps(filas[i].fondo)) {
				if (FlxG.mouse.justMoved) mover(i);
				if (FlxG.mouse.justPressed) { mover(i); clic = true; }
			}
			if (reloj > .4 && (controls.ACCEPT || clic)) elegir();
		}
		for (i in 0...2) {
			var f = filas[i];
			f.k += ((i == sel ? 1 : 0) - f.k) * RedUI.ease(dt, 12);
			f.fondo.alpha = .45 + .4 * f.k;
			f.filo.scale.x = f.k;
			f.nombre.color = FlxColor.interpolate(0xFF8A7C76, RedUI.BONE, f.k);
			f.nombre.scale.set(1 + .06 * f.k, 1 + .06 * f.k);
			f.lema.alpha = .35 + .65 * f.k;
		}
	}

	function elegir():Void
	{
		hecho = true;
		ClientPrefs.idioma = LENGUAS[sel][0];
		FlxG.save.data.idioma = ClientPrefs.idioma;
		FlxG.save.flush();
		FlxG.sound.play(Paths.sound('red/confirm'), .7);
		FlxFlicker.flicker(filas[sel].nombre, .8, .08, true);
		musica.fadeOut(1.9, 0);
		var v = Idioma.voz('elegido');
		if (v != null) FlxG.sound.play(v);
		new FlxTimer().start(2, function(_) {
			musica.stop();
			FlxG.mouse.visible = false;
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new TitleState());
		});
	}
}
