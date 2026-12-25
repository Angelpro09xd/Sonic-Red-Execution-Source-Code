package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import openfl.filters.ShaderFilter;
import redui.*;
import redui.Pletina.PletinaShader;

using StringTools;

typedef Lata = {cancion:String, parte:String, mundo:String, dura:Float};

/** Archivo: todas las cinemáticas que ya has visto se quedan aquí grabadas y se pueden volver a poner. **/
class ArchivoState extends MusicBeatState
{
	static var latas:Array<Lata> = null;
	static var elegida:Int = 0;

	/** Recorre las semanas en orden y apunta qué películas hay. **/
	public static function lista():Array<Lata>
	{
		if (latas != null) return latas;
		latas = [];
		WeekData.reloadWeekFiles(true);
		for (w in WeekData.weeksList) for (s in WeekData.weeksLoaded.get(w).songs) {
			var c:Dynamic = Cine.leer(s[0]);
			if (c == null) continue;
			for (k in ['viaje', 'antes', 'despues']) {
				var p:Dynamic = Reflect.field(c, k);
				if (p == null) continue;
				var m = 'cinta'; var d = 0.;
				var planos:Array<Dynamic> = p.planos;
				for (q in planos) { if (q.m != null && m == 'cinta') m = q.m; d += q.d; }
				latas.push({cancion: s[0], parte: k, mundo: m, dura: d * 240 / p.bpm});
			}
		}
		return latas;
	}

	static function clave(c:String, k:String):String return Paths.formatToSongPath(c) + '-' + k;

	public static function apunta(nombre:String):Void
	{
		var v:Array<String> = FlxG.save.data.cineVistas;
		if (v == null) v = [];
		if (v.indexOf(nombre) < 0) { v.push(nombre); FlxG.save.data.cineVistas = v; FlxG.save.flush(); }
	}

	static function vista(l:Lata):Bool
	{
		var v:Array<String> = FlxG.save.data.cineVistas;
		return v != null && v.indexOf(clave(l.cancion, l.parte)) >= 0;
	}

	public static function vistas():Int return Lambda.count(lista(), vista);
	public static function total():Int return lista().length;

	var spectrum:MusicSpectrum;
	var fondo:Vista;
	var cinta:Cinta;
	var consola:Consola;
	var titulo:FlxText;
	var datos:FlxText;
	var sello:FlxText;
	var filtro:PletinaShader;
	var time:Float = 0;
	var poniendo:Bool = false;
	var saliendo:Bool = false;
	var mantenido:Float = 0;

	override function create()
	{
		persistentUpdate = persistentDraw = true;
		lista();
		if (FlxG.sound.music == null || !FlxG.sound.music.playing) RedUI.playMusic('freakyMenu2');
		spectrum = new MusicSpectrum(36);
		fondo = new Vista('cinta', spectrum); fondo.brillo = .45; add(fondo);
		if (elegida >= latas.length) elegida = 0;
		cinta = new Cinta([for (l in latas) 'viaje/mini_' + l.mundo], spectrum);
		cinta.cy = 360; cinta.alto = 380; cinta.largo = 640; cinta.retuerce = .6; cinta.da_vueltas = false;
		cinta.cerrados = function(i) return !vista(latas[i]);
		cinta.pos = cinta.meta = elegida;
		add(cinta);
		consola = new Consola(spectrum); add(consola);
		add(RedUI.text(56, 26, Idioma.d('ARCHIVO', 'ARCHIVE'), 54));
		var n = RedUI.text(58, 88, vistas() + ' / ' + total() + Idioma.d('  RECUPERADAS', '  RECOVERED'), 24, false, RedUI.EMBER); add(n);
		titulo = RedUI.text(0, 572, '', 56); titulo.setBorderStyle(OUTLINE, 0xF0070204, 4); add(titulo);
		datos = RedUI.text(0, 640, '', 26, false); datos.setBorderStyle(OUTLINE, 0xF0070204, 2); add(datos);
		sello = RedUI.text(0, 320, Idioma.d('SIN SEÑAL', 'NO SIGNAL'), 74, true, RedUI.EMBER); sello.screenCenter(X); sello.angle = -6; sello.setBorderStyle(OUTLINE, 0xF0070204, 4); add(sello);
		if (ClientPrefs.shaders) { filtro = new PletinaShader(); FlxG.camera.setFilters([new ShaderFilter(filtro)]); }
		cambia(0);
		super.create();
	}

	function cambia(d:Int):Void
	{
		var n = Std.int(Math.max(0, Math.min(latas.length - 1, elegida + d)));
		if (d != 0) Pletina.ruido(n == elegida ? 'muesca' : 'paso', .5);
		elegida = n; cinta.meta = n;
		var l = latas[n]; var on = vista(l);
		titulo.text = on ? l.cancion.toUpperCase() : '? ? ?'; titulo.screenCenter(X);
		var parte = switch (l.parte) { case 'viaje': Idioma.d('EL CAMINO', 'THE ROAD'); case 'antes': Idioma.d('ANTES', 'BEFORE'); default: Idioma.d('DESPUÉS', 'AFTER'); };
		datos.text = on ? parte + '     ' + Std.int(l.dura / 60) + ':' + Std.string(Std.int(l.dura % 60)).lpad('0', 2) + '     ENTER  ' + Idioma.d('PONER', 'PLAY') : Idioma.d('Juega el viaje para recuperar este trozo de cinta.', 'Play the journey to recover this piece of tape.');
		datos.screenCenter(X);
		sello.visible = !on;
	}

	override function update(dt:Float)
	{
		super.update(dt);
		if (poniendo) return;
		time += dt;
		spectrum.update(dt);
		if (FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;
		Pletina.update(dt, cinta.vel);
		consola.giro = cinta.vel; consola.cuenta = cinta.pos;
		fondo.rueda += cinta.vel * dt * 300 + dt * 12;
		if (filtro != null) { filtro.uTime.value = [time % 100]; filtro.uVel.value = [Math.max(-1, Math.min(1, cinta.vel * .1))]; filtro.uGiro.value = [0.]; filtro.uBeat.value = [spectrum.pulse]; filtro.uCara.value = [0.]; }
		if (saliendo) return;
		var izq = controls.UI_LEFT_P || controls.UI_UP_P; var der = controls.UI_RIGHT_P || controls.UI_DOWN_P;
		if (controls.UI_LEFT || controls.UI_RIGHT || controls.UI_UP || controls.UI_DOWN) { mantenido += dt; if (mantenido > .4) { mantenido -= .11; if (controls.UI_LEFT || controls.UI_UP) izq = true; else der = true; } } else mantenido = 0;
		if (FlxG.mouse.wheel != 0) { izq = FlxG.mouse.wheel > 0; der = !izq; }
		if (izq) cambia(-1); else if (der) cambia(1);
		else if (controls.BACK) { saliendo = true; FlxG.sound.play(Paths.sound('red/cancel')); MusicBeatState.switchState(new MainMenuState()); }
		else if (controls.ACCEPT) { if (vista(latas[elegida])) poner(); else Pletina.ruido('engancha', .6); }
	}

	function poner():Void
	{
		var l = latas[elegida];
		var p:Dynamic = Reflect.field(Cine.leer(l.cancion), l.parte);
		Pletina.suelta(); Pletina.ruido('clac', .9);
		poniendo = true;
		add(new Cine(p, clave(l.cancion, l.parte), function() {
			poniendo = false;
			if (FlxG.sound.music != null) FlxG.sound.music.resume();
			cambia(0);
		}));
	}

	override function destroy() { Pletina.suelta(); super.destroy(); }
}
