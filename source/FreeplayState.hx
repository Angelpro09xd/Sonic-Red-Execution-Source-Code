package;

#if desktop
import Discord.DiscordClient;
#end
import editors.ChartingState;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxStringUtil;
import flixel.util.FlxTimer;
import flixel.system.FlxSound;
import openfl.filters.ShaderFilter;
import WeekData;
import redui.*;
import redui.Pletina.PletinaShader;

using StringTools;

/**
 * Sesiones: una estantería de casetes. Con ESPACIO la cinta entra en la pletina y quien la grabó aparece
 * y la canta en directo con su chart de verdad; con Q y E se arrastra la cinta como un DJ.
 */
class FreeplayState extends MusicBeatState
{
	var songs:Array<SongMetadata> = [];

	private static var curSelected:Int = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = '';

	static inline var FILAS:Int = 9;
	static inline var CX:Float = 912;

	var spectrum:MusicSpectrum;
	var vista:Vista;
	var consola:Consola;
	var casete:Casete;
	var filtro:PletinaShader;
	var lomos:Array<FlxSprite> = [];
	var nombres:Array<FlxText> = [];
	var iconos:Array<HealthIcon> = [];
	var puestos:Array<Int> = [];
	var pos:Float = 0;
	var scoreText:FlxText;
	var diffText:FlxText;
	var hints:FlxText;
	var onda:Onda = null;
	var ondaYa:Onda = null;
	var aguja:FlxSprite;
	var ondaY:Float = 604;

	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;
	var intendedColor:FlxColor;

	/** Quien canta la cinta puesta. **/
	var cantante:Character = null;
	var partitura:Array<Array<Float>> = [];
	var sigue:Int = 0;
	var ultimoPulso:Int = -1;
	var dentro:Float = 0;
	var arrastre:Float = 0;
	var grano:Float = 0;
	var metiendo:Bool = false;
	var saliendo:Bool = false;
	var time:Float = 0;
	var cambio:Float = 1;
	var mundoDe:String = '';

	override function create()
	{
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if desktop
		DiscordClient.changePresence("In the Menus", null);
		#end

		for (i in 0...WeekData.weeksList.length) {
			if(weekIsLocked(WeekData.weeksList[i])) continue;

			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			var leSongs:Array<String> = [];
			var leChars:Array<String> = [];

			for (j in 0...leWeek.songs.length)
			{
				leSongs.push(leWeek.songs[j][0]);
				leChars.push(leWeek.songs[j][1]);
			}

			WeekData.setDirectoryFromWeek(leWeek);
			for (song in leWeek.songs)
			{
				var colors:Array<Int> = song[2];
				if(colors == null || colors.length < 3)
				{
					colors = [146, 113, 253];
				}
				addSong(song[0], i, song[1], FlxColor.fromRGB(colors[0], colors[1], colors[2]));
			}
		}
		WeekData.loadTheFirstEnabledMod();

		if(curSelected >= songs.length) curSelected = 0;
		if(FlxG.sound.music == null || !FlxG.sound.music.playing)
			RedUI.playMusic('freakyMenu2');
		Pletina.suelta();

		spectrum = new MusicSpectrum(48);
		mundoDe = mundo();
		vista = new Vista(mundoDe, spectrum);
		add(vista);
		add(new FlxSprite().loadGraphic(Paths.image('cinta/velo')));

		casete = new Casete();
		add(casete);
		intendedColor = casete.tinte = RedUI.songColor(songs[curSelected].color);

		pos = curSelected;
		for (i in 0...FILAS) {
			var l = new FlxSprite().loadGraphic(Paths.image('cinta/lomo')); l.antialiasing = ClientPrefs.globalAntialiasing; l.origin.set(0, l.frameHeight / 2);
			var n = RedUI.text(0, 0, '', 42); n.setBorderStyle(OUTLINE, 0xE0070204, 3);
			var h = new HealthIcon('face');
			lomos.push(l); nombres.push(n); iconos.push(h); puestos.push(-1);
			add(l); add(n); add(h);
		}

		consola = new Consola(spectrum, false); add(consola);
		add(RedUI.text(56, 20, Idioma.d('SESIONES', 'SESSIONS'), 54));

		aguja = new FlxSprite().makeGraphic(4, 1, RedUI.BONE); aguja.scale.y = 92; aguja.visible = false;
		scoreText = RedUI.text(0, 540, '', 34); scoreText.setBorderStyle(OUTLINE, 0xF0070204, 3); add(scoreText);
		diffText = RedUI.text(0, 500, '', 34, true, RedUI.EMBER); diffText.setBorderStyle(OUTLINE, 0xF0070204, 3); add(diffText);
		hints = RedUI.text(0, 692, '', 19, false); hints.alpha = .8; add(hints);
		add(aguja);

		if (ClientPrefs.shaders) { filtro = new PletinaShader(); FlxG.camera.setFilters([new ShaderFilter(filtro)]); }

		if(lastDifficultyName == '') lastDifficultyName = CoolUtil.defaultDifficulty;
		curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(lastDifficultyName)));
		changeSelection(0, false);
		changeDiff();
		colocar(0);
		super.create();
	}

	override function closeSubState() {
		changeSelection(0, false);
		changeDiff();
		persistentUpdate = true;
		super.closeSubState();
	}

	public function addSong(songName:String, weekNum:Int, songCharacter:String, color:Int)
	{
		songs.push(new SongMetadata(songName, weekNum, songCharacter, color));
	}

	function weekIsLocked(name:String):Bool {
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore)));
	}

	inline function mundo():String return StoryMenuState.mundoDe(WeekData.weeksList[songs[curSelected].week]);

	/** Cara A: las canciones de esta historia. Cara B: las del mod original. **/
	function cara(i:Int):Int return StoryMenuState.enViaje(WeekData.weeksList[songs[i].week]) ? 0 : 1;

	var instPlaying:Int = -1;
	public static var vocals:FlxSound = null;
	var holdTime:Float = 0;

	override function update(elapsed:Float)
	{
		time += elapsed;
		spectrum.update(elapsed);
		Conductor.songPosition = FlxG.sound.music.time;
		if (FlxG.sound.music.volume < 0.7 && !metiendo && !saliendo) FlxG.sound.music.volume += 0.5 * FlxG.elapsed;

		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 24, 0, 1)));
		lerpRating = FlxMath.lerp(lerpRating, intendedRating, CoolUtil.boundTo(elapsed * 12, 0, 1));
		if (Math.abs(lerpScore - intendedScore) <= 10) lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01) lerpRating = intendedRating;
		scoreText.text = Idioma.d('MARCA ', 'SCORE ') + lerpScore + '   ' + Highscore.floorDecimal(lerpRating * 100, 2) + '%';

		if (!metiendo && !saliendo) mandos(elapsed);
		super.update(elapsed);
		cantar();
		colocar(elapsed);
	}

	function mandos(elapsed:Float):Void
	{
		var shiftMult:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;
		var d = 0;
		if (controls.UI_UP_P) { d = -shiftMult; holdTime = 0; }
		if (controls.UI_DOWN_P) { d = shiftMult; holdTime = 0; }
		if (controls.UI_DOWN || controls.UI_UP) {
			holdTime += elapsed;
			if (holdTime > .5) { holdTime -= .1; d = controls.UI_UP ? -shiftMult : shiftMult; }
		}
		if (FlxG.mouse.wheel != 0) d = -shiftMult * FlxG.mouse.wheel;
		if (d != 0) { changeSelection(d); changeDiff(); }
		else if (FlxG.keys.justPressed.TAB) {
			var c = cara(curSelected);
			for (i in 0...songs.length) if (cara(i) != c) {
				Pletina.ruido('vuelta', .8);
				changeSelection(i - curSelected, false); changeDiff();
				break;
			}
		}
		if (controls.UI_LEFT_P) changeDiff(-1);
		else if (controls.UI_RIGHT_P) changeDiff(1);

		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('red/cancel'));
			if (instPlaying >= 0) { sacar(); return; } // primero sale la cinta
			persistentUpdate = false;
			saliendo = true;
			MusicBeatState.switchState(new MainMenuState());
		}
		else if (FlxG.keys.justPressed.CONTROL)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if (FlxG.keys.justPressed.SPACE) { if (instPlaying != curSelected) meter(); else sacar(); }
		else if (controls.ACCEPT) empezar();
		else if (controls.RESET)
		{
			persistentUpdate = false;
			openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
			FlxG.sound.play(Paths.sound('red/scroll'));
		}
		else if (instPlaying >= 0) rascar(elapsed);
	}

	/** Q y E: la mano en la cinta. **/
	function rascar(dt:Float):Void
	{
		var quiere = FlxG.keys.pressed.Q ? -1. : FlxG.keys.pressed.E ? 1. : 0.;
		arrastre += (quiere - arrastre) * RedUI.ease(dt, 10);
		if (Math.abs(arrastre) < .04) { if (arrastre != 0) sincroniza(); arrastre = 0; return; }
		grano += dt;
		if (grano < .055) return;
		var m = FlxG.sound.music;
		m.time = FlxMath.bound(m.time + arrastre * grano * 9000, 0, m.length - 200);
		grano = 0;
		sincroniza();
		buscar();
	}

	function sincroniza():Void if (vocals != null && vocals.length > 0) vocals.time = Math.min(FlxG.sound.music.time, vocals.length - 1);

	function buscar():Void
	{
		sigue = 0;
		while (sigue < partitura.length && partitura[sigue][0] < FlxG.sound.music.time) sigue++;
	}

	/** La cinta entra en la pletina y suena la canción entera, con voces. **/
	function meter():Void
	{
		#if PRELOAD_ALL
		metiendo = true;
		var n = curSelected;
		Pletina.ruido('clac', .9);
		FlxG.sound.music.volume = 0;
		destroyFreeplayVocals();
		quitarCantante();
		new FlxTimer().start(.05, function(_) {
			Paths.currentModDirectory = songs[n].folder;
			var bajo = songs[n].songName.toLowerCase();
			PlayState.SONG = Song.loadFromJson(Highscore.formatSong(bajo, curDifficulty), bajo);
			var S = PlayState.SONG;
			vocals = S.needsVoices ? new FlxSound().loadEmbedded(Paths.voices(S.song)) : new FlxSound();
			FlxG.sound.list.add(vocals);
			FlxG.sound.playMusic(Paths.inst(S.song), .7);
			vocals.play(); vocals.persist = true; vocals.looped = true; vocals.volume = .7;
			Conductor.changeBPM(S.bpm);
			partitura = [];
			for (sec in S.notes) for (q in sec.sectionNotes) {
				var dir:Int = Std.int(q[1]);
				if (dir < 0 || (dir < 4) == sec.mustHitSection) continue;
				partitura.push([q[0], dir % 4, q[2]]);
			}
			partitura.sort(function(a, b) return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0);
			sigue = 0; ultimoPulso = -1;
			cantante = new Character(0, 0, S.player2);
			var e = 470 / Math.max(1, cantante.frameHeight * cantante.scale.y);
			medidas = [cantante.scale.x * e, cantante.scale.x];
			cantante.scale.set(medidas[0], medidas[0]);
			vista.medio.add(cantante);
			quitarOnda();
			onda = new Onda(FlxG.sound.music, 560, 76); onda.color = 0xFF5A2A30; onda.alpha = .9;
			ondaYa = new Onda(FlxG.sound.music, 560, 76); ondaYa.color = RedUI.songColor(songs[n].color);
			onda.setPosition(CX - 280, ondaY); ondaYa.setPosition(CX - 280, ondaY);
			insert(members.indexOf(aguja), onda); insert(members.indexOf(aguja), ondaYa);
			instPlaying = n; metiendo = false;
			FlxTween.cancelTweensOf(this);
			FlxTween.tween(this, {dentro: 1}, .7, {ease: FlxEase.backOut});
			pistas();
			Pletina.ruido('arranca', .4);
		});
		#end
	}

	var medidas:Array<Float> = [1, 1];

	function sacar():Void
	{
		destroyFreeplayVocals();
		Pletina.ruido('para', .7);
		instPlaying = -1;
		quitarOnda();
		FlxTween.cancelTweensOf(this);
		FlxTween.tween(this, {dentro: 0}, .5, {ease: FlxEase.quintOut, onComplete: function(_) quitarCantante()});
		RedUI.playMusic('freakyMenu2');
		pistas();
	}

	function quitarOnda():Void
	{
		for (o in [onda, ondaYa]) if (o != null) { remove(o, true); o.destroy(); }
		onda = ondaYa = null;
	}

	function quitarCantante():Void
	{
		if (cantante == null) return;
		var g = cantante.graphic;
		vista.medio.remove(cantante, true);
		cantante.destroy(); cantante = null; partitura = [];
		Paths.suelta(g);
	}

	/** Las notas del chart mueven a quien canta. **/
	function cantar():Void
	{
		if (cantante == null || instPlaying < 0) return;
		var t = FlxG.sound.music.time;
		if (sigue > 0 && sigue <= partitura.length && partitura[sigue - 1][0] > t + 500) buscar(); // la canción ha vuelto a empezar
		while (sigue < partitura.length && partitura[sigue][0] <= t) {
			var a = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'][Std.int(partitura[sigue][1])];
			if (cantante.animOffsets.exists(a)) cantante.playAnim(a, true);
			cantante.holdTimer = -partitura[sigue][2] / 1000;
			sigue++;
		}
		var p = Math.floor(t / Conductor.crochet);
		if (p != ultimoPulso) {
			ultimoPulso = p;
			var c = cantante.animation.curAnim;
			if (p % 2 == 0 && (c == null || !c.name.startsWith('sing') || cantante.holdTimer > Conductor.stepCrochet * .001 * cantante.singDuration)) cantante.dance();
		}
	}

	function empezar():Void
	{
		saliendo = true;
		persistentUpdate = true;
		Pletina.ruido('clac', .9);
		FlxG.sound.play(Paths.sound('red/confirm'), 0.7);
		consola.estado = 'REC';
		if (ClientPrefs.flashing) FlxG.camera.flash(0x55FF2A2A, .4);
		var charting = FlxG.keys.pressed.SHIFT;
		var songLowercase:String = Paths.formatToSongPath(songs[curSelected].songName);
		PlayState.SONG = Song.loadFromJson(Highscore.formatSong(songLowercase, curDifficulty), songLowercase);
		PlayState.isStoryMode = false;
		PlayState.storyDifficulty = curDifficulty;
		Pletina.meta = 0;
		FlxTween.cancelTweensOf(this);
		FlxTween.tween(this, {zoom: 1}, .7, {ease: FlxEase.quintIn});
		new FlxTimer().start(.7, function(_) {
			Pletina.suelta();
			LoadingState.loadAndSwitchState(charting ? new ChartingState() : new PlayState());
			FlxG.sound.music.volume = 0;
			destroyFreeplayVocals();
		});
	}

	var zoom:Float = 0;

	function colocar(dt:Float):Void
	{
		var antes = pos;
		pos += (curSelected - pos) * RedUI.ease(dt, 11);
		var v = dt > 0 ? (pos - antes) / dt : 0;
		cambio += (0 - cambio) * RedUI.ease(dt, 7);
		var m = FlxG.sound.music;
		Pletina.update(dt, Math.abs(arrastre) > .04 ? arrastre * 6 : v * .25);
		if (vocals != null) Pletina.velocidad(vocals, Pletina.tono);
		var suena = instPlaying >= 0;
		consola.giro = arrastre * 5; consola.cara = cara(curSelected) == 0 ? 'A' : 'B';
		consola.cuenta = suena ? m.time / 1000 : curSelected + 1;
		if (!saliendo) consola.estado = suena ? 'PLAY' : 'STOP';

		// mundo de la semana de esta cinta
		var w = mundo();
		if (w != mundoDe) { if (vista.brillo < .08) { vista.pon(w); mundoDe = w; } }
		vista.brillo += ((w != mundoDe ? 0 : .5 + .5 * dentro) - vista.brillo) * RedUI.ease(dt, w != mundoDe ? 14 : 5);
		vista.rueda += dt * (10 + arrastre * 900);
		vista.z = .43 + spectrum.pulse * .006 + zoom * .2;

		// estantería: la elegida sale de la fila
		var centro = Math.round(pos);
		for (i in 0...FILAS) {
			var k = centro + i - 4;
			var l = lomos[i]; var n = nombres[i]; var h = iconos[i];
			var hay = k >= 0 && k < songs.length;
			l.visible = n.visible = h.visible = hay;
			if (!hay) continue;
			if (puestos[i] != k) { puestos[i] = k; n.text = songs[k].songName.toUpperCase(); l.color = RedUI.songColor(songs[k].color); Paths.currentModDirectory = songs[k].folder; h.changeIcon(songs[k].songCharacter); }
			var s = k - pos; var ab = Math.abs(s); var on = Math.max(0, 1 - ab);
			var x = 24 - s * s * 5.5 + on * 40 - zoom * 700; var y = 372 + s * 74 + (s > 0 ? 1 : -1) * Math.min(1, ab) * 10;
			var e = 1 - ab * .045 + on * .08 + on * spectrum.bass * .02; var luz = FlxMath.bound(1.05 - ab * .2, .2, 1);
			l.scale.set(e * .92, e); l.setPosition(x, y - l.frameHeight / 2); l.alpha = luz; l.angle = -s * .7;
			var t = Math.min(1, 350 / Math.max(1, n.frameWidth)) * e;
			n.scale.set(t, t); n.origin.set(0, n.frameHeight / 2); n.setPosition(x + 96, y - n.frameHeight / 2 - 2); n.alpha = luz; n.angle = l.angle;
			h.scale.set(e * .5, e * .5); h.setPosition(x + 50 - h.frameWidth / 2 + h.offset.x, y - 4 - h.frameHeight / 2 + h.offset.y); h.alpha = luz; h.angle = l.angle;
		}
		Paths.currentModDirectory = songs[curSelected].folder;

		// la cinta: grande en la mano, pequeña cuando ya está dentro
		casete.tinte = FlxColor.interpolate(casete.tinte, intendedColor, RedUI.ease(dt, 6));
		var g = FlxMath.lerp(.60, .30, dentro) * (1 + spectrum.pulse * .012) * (1 + zoom * 5);
		casete.escala = g;
		casete.x = FlxMath.lerp(CX, 1130, dentro) + cambio * 90; casete.y = FlxMath.lerp(292, 270, dentro) + Math.sin(time * 1.2) * 5 * (1 - dentro) + cambio * 30;
		casete.parte = suena ? m.time / Math.max(1, m.length) : 0;
		casete.vel = suena ? 1 * Pletina.tono + arrastre * 7 : v * .4;
		if (cantante != null) {
			cantante.setPosition(860 - cantante.frameWidth / 2, 590 + (1 - dentro) * 640 - cantante.frameHeight / 2 - 470 / 2 * (1 + zoom));
			// los desplazamientos de las poses están pensados para el tamaño del juego
			var o = cantante.animOffsets.get(cantante.animation.curAnim == null ? '' : cantante.animation.curAnim.name);
			var r = cantante.animOffsets.get(cantante.animOffsets.exists('idle') ? 'idle' : 'danceLeft');
			var k = medidas[0] / medidas[1];
			cantante.origin.set(cantante.frameWidth / 2, cantante.frameHeight / 2);
			if (o != null && r != null) cantante.offset.set((o[0] - r[0]) * k, (o[1] - r[1]) * k);
		}
		aguja.visible = onda != null;
		if (onda != null) {
			var p = m.time / Math.max(1, m.length);
			ondaYa.clipRect = new flixel.math.FlxRect(0, 0, 560 * p, 76);
			aguja.setPosition(CX - 280 + 560 * p - 2, ondaY + 38);
		}
		scoreText.x = CX - scoreText.width / 2; diffText.x = CX - diffText.width / 2;
		var sy = onda != null ? 1 : 0;
		diffText.y += ((sy == 1 ? 520 : 506) - diffText.y) * RedUI.ease(dt, 8); scoreText.y = diffText.y + 40;
		if (filtro != null) { filtro.uTime.value = [time % 100]; filtro.uVel.value = [FlxMath.bound(arrastre * .55 + zoom * .8 + cambio * .10, -1, 1)]; filtro.uGiro.value = [0.]; filtro.uBeat.value = [spectrum.pulse]; filtro.uCara.value = [cara(curSelected) * .8]; }
	}

	public static function destroyFreeplayVocals() {
		if(vocals != null) {
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;
	}

	function pistas():Void
	{
		hints.text = instPlaying >= 0
			? Idioma.d('ESPACIO  SACAR     Q / E  ARRASTRAR LA CINTA     ENTER  GRABAR ENCIMA', 'SPACE  EJECT     Q / E  SCRATCH THE TAPE     ENTER  RECORD OVER IT')
			: Idioma.d('ESPACIO  PONER     ENTER  GRABAR     TAB  OTRA CARA     CTRL  MODIFICADORES     RESET  BORRAR MARCA', 'SPACE  PLAY     ENTER  RECORD     TAB  OTHER SIDE     CTRL  MODIFIERS     RESET  CLEAR SCORE');
		hints.x = 1254 - hints.width;
	}

	function changeDiff(change:Int = 0)
	{
		if(change != 0 && CoolUtil.difficulties.length > 1) FlxG.sound.play(Paths.sound('red/tick'), 0.6);
		curDifficulty += change;
		if (curDifficulty < 0) curDifficulty = CoolUtil.difficulties.length-1;
		if (curDifficulty >= CoolUtil.difficulties.length) curDifficulty = 0;
		lastDifficultyName = CoolUtil.difficulties[curDifficulty];

		#if !switch
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		#end
		PlayState.storyDifficulty = curDifficulty;
		diffText.text = CoolUtil.difficulties.length > 1 ? '<  ' + CoolUtil.difficultyString() + '  >' : CoolUtil.difficultyString();
	}

	function changeSelection(change:Int = 0, playSound:Bool = true)
	{
		if(playSound) Pletina.ruido('paso', .45);
		curSelected += change;
		if (curSelected < 0) { curSelected = songs.length - 1; pos = curSelected; }
		if (curSelected >= songs.length) { curSelected = 0; pos = 0; }
		if (change != 0) cambio = 1;

		intendedColor = RedUI.songColor(songs[curSelected].color);
		casete.etiqueta(songs[curSelected].songName.toUpperCase(), Idioma.t(WeekData.weeksLoaded.get(WeekData.weeksList[songs[curSelected].week]).weekName));
		Paths.currentModDirectory = songs[curSelected].folder;
		PlayState.storyWeek = songs[curSelected].week;
		pistas();

		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		var diffStr:String = WeekData.getCurrentWeek().difficulties;
		if(diffStr != null) diffStr = diffStr.trim(); //Fuck you HTML5

		if(diffStr != null && diffStr.length > 0)
		{
			var diffs:Array<String> = diffStr.split(',');
			var i:Int = diffs.length - 1;
			while (i > 0)
			{
				if(diffs[i] != null)
				{
					diffs[i] = diffs[i].trim();
					if(diffs[i].length < 1) diffs.remove(diffs[i]);
				}
				--i;
			}

			if(diffs.length > 0 && diffs[0].length > 0)
			{
				CoolUtil.difficulties = diffs;
			}
		}
		
		if(CoolUtil.difficulties.contains(CoolUtil.defaultDifficulty))
		{
			curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(CoolUtil.defaultDifficulty)));
		}
		else
		{
			curDifficulty = 0;
		}

		var newPos:Int = CoolUtil.difficulties.indexOf(lastDifficultyName);
		//trace('Pos of ' + lastDifficultyName + ' is ' + newPos);
		if(newPos > -1)
		{
			curDifficulty = newPos;
		}
	}

	override function destroy() { Pletina.suelta(); super.destroy(); }
}

class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";

	public function new(song:String, week:Int, songCharacter:String, color:Int)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Paths.currentModDirectory;
		if(this.folder == null) this.folder = '';
	}
}