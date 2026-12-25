package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import openfl.filters.ShaderFilter;
import WeekData;
import redui.*;
import redui.Pletina.PletinaShader;

using StringTools;

typedef Parada = {mundo:String, quien:String, es:String, en:String};

/**
 * El viaje: Tails corre por encima de la cinta de una zona a la siguiente. Cada fotograma es una semana y el
 * mundo de detrás es el de verdad; al llegar, quien espera allí sale a recibirlo. A la cinta sin grabar no se puede entrar.
 */
class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();

	/** Dónde está cada semana y cómo se llega hasta ella. **/
	static var PARADAS:Map<String, Parada> = [
		'Tails-Knuckles-Eggman' => {mundo: 'puente', quien: 'redmenu/sonic', es: 'Corriendo detrás de él, como siempre.', en: 'Running behind him, as always.'},
		'BF' => {mundo: 'diluvio', quien: '', es: 'De vuelta a la tumba, bajo la lluvia, con flores.', en: 'Back to the grave, in the rain, with flowers.'},
		'tres-voces' => {mundo: 'hundida', quien: 'cine/c-nerea', es: 'En avión, hasta que el motor se calló.', en: 'By plane, until the engine went quiet.'},
		'cara-b-4' => {mundo: 'orfanato', quien: 'cine/c-nana', es: 'Cayendo por dentro de la cinta. Al fondo, una puerta blanca.', en: 'Falling through the inside of the tape. At the bottom, a white door.'},
		'cara-b-5' => {mundo: 'teatro', quien: 'cine/c-maestro', es: 'A pie por el pasillo entre dos canciones. Fila uno, asiento uno.', en: 'On foot, down the corridor between two songs. Row one, seat one.'},
		'cara-b-6' => {mundo: 'trigal', quien: 'cine/c-espantajo', es: 'Dentro de la radio de un camión, de noche.', en: 'Inside the radio of a truck, at night.'},
		'cara-b-7' => {mundo: 'canal', quien: 'cine/c-locutor', es: 'Saltando de corte en corte, como piedras en un río.', en: 'Jumping from cut to cut, like stones across a river.'},
		'cara-b-8' => {mundo: 'osario', quien: 'cine/c-rey', es: 'Bajando la escalera hasta olvidar los números.', en: 'Down the stairs until he forgot the numbers.'},
		'cara-b-9' => {mundo: 'cinta', quien: 'cine/c-legion', es: 'Al fondo. Donde van a parar todas las voces.', en: 'The bottom. Where every voice ends up.'}
	];

	private static var lastDifficultyName:String = '';
	private static var curWeek:Int = 0;
	var curDifficulty:Int = 1;

	var spectrum:MusicSpectrum;
	var vista:Vista;
	var cinta:Cinta;
	var consola:Consola;
	var tails:Character;
	var rival:FlxSprite;
	var filtro:PletinaShader;
	var titulo:FlxText;
	var lema:FlxText;
	var camino:FlxText;
	var pistas:FlxText;
	var scoreText:FlxText;
	var diffText:FlxText;
	var candado:FlxText;
	var velo:FlxSprite;

	var loadedWeeks:Array<WeekData> = [];
	var cambio:Float = 1;
	var pendiente:Bool = false;
	var llega:Float = 0;
	var sacude:Float = 0;
	var time:Float = 0;
	var mira:Bool = true;
	var paso:Float = 0;
	var zoom:Float = 0;

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		if(curWeek >= WeekData.weeksList.length) curWeek = 0;
		persistentUpdate = persistentDraw = true;

		#if desktop
		DiscordClient.changePresence("In the Menus", null);
		#end

		for (i in 0...WeekData.weeksList.length)
		{
			var weekFile:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			if(!weekIsLocked(WeekData.weeksList[i]) || !weekFile.hiddenUntilUnlocked)
				loadedWeeks.push(weekFile);
		}
		if(curWeek >= loadedWeeks.length) curWeek = 0;

		RedUI.playMusic('freakyMenu2');
		Pletina.suelta();
		spectrum = new MusicSpectrum(40);

		vista = new Vista(parada().mundo, spectrum);
		add(vista);
		rival = new FlxSprite(); rival.antialiasing = ClientPrefs.globalAntialiasing;
		vista.medio.add(rival);

		velo = new FlxSprite().loadGraphic(Paths.image('cinta/velo')); add(velo);

		cinta = new Cinta([for (w in loadedWeeks) 'viaje/mini_' + de(w).mundo], spectrum);
		cinta.cy = 612; cinta.alto = 150; cinta.largo = 262; cinta.retuerce = .35; cinta.da_vueltas = false;
		cinta.cerrados = function(i) return weekIsLocked(loadedWeeks[i].fileName);
		cinta.pos = cinta.meta = curWeek;
		add(cinta);

		tails = new Character(0, 0, 'Tails-happy');
		tails.flipX = !tails.flipX;
		tails.scale.set(.52, .52); tails.updateHitbox();
		add(tails);

		consola = new Consola(spectrum); add(consola);

		add(RedUI.text(56, 24, Idioma.d('EL VIAJE', 'THE JOURNEY'), 34, true, RedUI.EMBER));
		titulo = RedUI.text(56, 62, '', 92); titulo.setBorderStyle(OUTLINE, 0xF0070204, 4); add(titulo);
		lema = RedUI.text(60, 170, '', 26, false, RedUI.EMBER); add(lema);
		camino = RedUI.text(60, 204, '', 26, false); camino.fieldWidth = 520; add(camino);
		pistas = RedUI.text(60, 286, '', 32); add(pistas);
		scoreText = RedUI.text(0, 178, '', 26, false); add(scoreText);
		diffText = RedUI.text(0, 212, '', 34); add(diffText);
		candado = RedUI.text(0, 250, Idioma.d('CINTA SIN GRABAR', 'BLANK TAPE'), 70, true, RedUI.EMBER); candado.setBorderStyle(OUTLINE, 0xF0070204, 4); candado.x = 850 - candado.width / 2 + 40; candado.angle = -5; add(candado);
		var ayuda = RedUI.text(146, 694, Idioma.d('< >  VIAJAR     ^ v  DIFICULTAD     ENTER  BAJAR AQUÍ     CTRL  MODIFICADORES     RESET  BORRAR MARCA', '< >  TRAVEL     ^ v  DIFFICULTY     ENTER  GET OFF HERE     CTRL  MODIFIERS     RESET  CLEAR SCORE'), 18, false);
		ayuda.alpha = .75; add(ayuda);

		if (ClientPrefs.shaders) { filtro = new PletinaShader(); FlxG.camera.setFilters([new ShaderFilter(filtro)]); }

		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		if(lastDifficultyName == '') lastDifficultyName = CoolUtil.defaultDifficulty;
		curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(lastDifficultyName)));

		changeWeek();
		changeDifficulty();
		llegar();
		colocar(0);
		super.create();
	}

	static function de(w:WeekData):Parada
	{
		var p = PARADAS.get(w.fileName);
		return p != null ? p : {mundo: 'cinta', quien: '', es: '', en: ''};
	}

	public static function mundoDe(semana:String):String return PARADAS.exists(semana) ? PARADAS.get(semana).mundo : 'cinta';
	public static function enViaje(semana:String):Bool return PARADAS.exists(semana);

	inline function parada():Parada return de(loadedWeeks[curWeek]);

	override function closeSubState() {
		persistentUpdate = true;
		changeWeek();
		super.closeSubState();
	}

	override function update(elapsed:Float)
	{
		time += elapsed;
		spectrum.update(elapsed);
		if(FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;

		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 30, 0, 1)));
		if(Math.abs(intendedScore - lerpScore) < 10) lerpScore = intendedScore;
		scoreText.text = Idioma.d('MARCA   ', 'SCORE   ') + lerpScore;

		if (!movedBack && !selectedWeek)
		{
			var izq = controls.UI_LEFT_P; var der = controls.UI_RIGHT_P;
			if (FlxG.mouse.wheel != 0) { izq = FlxG.mouse.wheel > 0; der = !izq; }
			if (izq || der) {
				var n = curWeek + (der ? 1 : -1);
				if (n < 0 || n >= loadedWeeks.length) { Pletina.ruido('muesca', .7); sacude = .5; } // tope de la cinta
				else { mira = der; Pletina.ruido('paso', .5); changeWeek(n - curWeek); changeDifficulty(); }
			}
			else if (controls.UI_UP_P) changeDifficulty(1);
			else if (controls.UI_DOWN_P) changeDifficulty(-1);
			else if(FlxG.keys.justPressed.CONTROL)
			{
				persistentUpdate = false;
				openSubState(new GameplayChangersSubstate());
			}
			else if(controls.RESET)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState('', curDifficulty, '', curWeek));
			}
			else if (controls.ACCEPT) selectWeek();
			else if (controls.BACK)
			{
				FlxG.sound.play(Paths.sound('red/cancel'));
				movedBack = true;
				MusicBeatState.switchState(new MainMenuState());
			}
		}

		super.update(elapsed);
		colocar(elapsed);
	}

	/** Se llega a la zona: cambia el mundo y sale quien espera. **/
	function llegar():Void
	{
		pendiente = false;
		var p = parada();
		vista.pon(p.mundo);
		rival.visible = p.quien != '';
		if (rival.visible) rival.loadGraphic(Paths.image(p.quien));
		vista.brillo = 0; llega = 0;
	}

	function colocar(dt:Float):Void
	{
		var v = cinta.vel;
		Pletina.update(dt, v);
		consola.giro = v; consola.cuenta = cinta.pos + 1;
		consola.cara = curWeek < 3 ? 'A' : 'B';
		cambio += (0 - cambio) * RedUI.ease(dt, 5.5);
		sacude *= Math.exp(-dt * 8);
		if (pendiente && Math.abs(cinta.meta - cinta.pos) < .3) llegar();
		var cerrada = weekIsLocked(loadedWeeks[curWeek].fileName);
		vista.brillo += ((pendiente ? .06 : cerrada ? .10 : 1) - vista.brillo) * RedUI.ease(dt, pendiente ? 9 : 4);
		vista.rueda += v * dt * 1500 + zoom * dt * 900;
		vista.z = .43 + spectrum.pulse * .004 + zoom * .12; vista.y = 330 + zoom * 60;
		llega += ((pendiente ? 0 : 1) - llega) * RedUI.ease(dt, 4.2);

		// Tails corre encima del fotograma; la cinta es el suelo
		var corre = Math.abs(v) > .35 || selectedWeek;
		var anim = tails.animation.curAnim == null ? '' : tails.animation.curAnim.name;
		if (corre) {
			if (anim != 'corre') tails.playAnim('corre', true);
			tails.flipX = v >= -.2;
			if (tails.animation.curAnim != null) tails.animation.curAnim.frameRate = Std.int(14 + Math.min(20, Math.abs(v) * 7));
		} else if (cerrada && !pendiente && anim != 'miedo') tails.playAnim('miedo', true);
		else if (!cerrada && anim != 'idle' || tails.animation.curAnim != null && tails.animation.curAnim.finished) { tails.playAnim(cerrada ? 'miedo' : 'idle', true); tails.flipX = true; }
		paso += Math.abs(v) * dt * 9;
		tails.setPosition(640 - tails.width / 2 + FlxMath.bound(v * 26, -150, 150) + zoom * 420, 556 - tails.height * .93 - Math.abs(Math.sin(paso)) * 9 + FlxG.random.float(-7, 7) * sacude);

		var son = parada().quien == 'redmenu/sonic';
		var e = (son ? .82 : .66) * (1 + Math.sin(time * 1.5) * .009 + spectrum.bass * .02) * (1 + zoom * .35);
		rival.scale.set(e, e * (1 + Math.sin(time * 1.5) * .006));
		rival.setPosition(1010 - rival.frameWidth / 2 + (1 - llega) * 520, (son ? 292 : 330) - rival.frameHeight / 2 + Math.sin(time * 1.1) * 6);
		rival.angle = Math.sin(time * .6) * 1.2;
		var o = cerrada ? .0 : .15 + .85 * llega;
		rival.color = FlxColor.fromRGBFloat(o, o, o);
		rival.alpha = cerrada ? llega * .9 : 1;

		titulo.x = 56 - cambio * 420; titulo.alpha = 1 - cambio;
		lema.x = 60 - cambio * 300; lema.alpha = 1 - cambio;
		camino.x = 60 - cambio * 180; camino.alpha = (1 - cambio) * .95;
		pistas.x = 60 - cambio * 90; pistas.alpha = 1 - cambio;
		scoreText.x = 1254 - scoreText.width; diffText.x = 1254 - diffText.width;
		scoreText.visible = diffText.visible = !cerrada;
		candado.visible = cerrada; candado.alpha = (1 - cambio) * (.75 + .25 * Math.sin(time * 5)); candado.angle = -5 + FlxG.random.float(-9, 9) * sacude;
		if (filtro != null) { filtro.uTime.value = [time % 100]; filtro.uVel.value = [FlxMath.bound(v * .10 + zoom * .5 + (cerrada && !pendiente ? .10 : 0), -1, 1)]; filtro.uGiro.value = [0.]; filtro.uBeat.value = [spectrum.pulse]; filtro.uCara.value = [0.]; }
	}

	function arrancar():Void
	{
		Pletina.ruido('clac', .9); Pletina.ruido('arranca', .6);
		FlxG.sound.play(Paths.sound('red/confirm'), .7);
		consola.estado = 'REC';
		Pletina.meta = 0;
		if(ClientPrefs.flashing) FlxG.camera.flash(0x55FF2A2A, 0.5);
		FlxTween.tween(this, {zoom: 1}, 1.2, {ease: FlxEase.quadIn});
	}

	var movedBack:Bool = false;
	var selectedWeek:Bool = false;
	var stopspamming:Bool = false;

	function selectWeek()
	{
		if (!weekIsLocked(loadedWeeks[curWeek].fileName))
		{
			if (stopspamming == false)
			{
				arrancar();

				if(ClientPrefs.flashing) FlxG.camera.flash(0x88FF2A2A, 0.6);
				stopspamming = true;
			}

			// We can't use Dynamic Array .copy() because that crashes HTML5, here's a workaround.
			var songArray:Array<String> = [];
			var leWeek:Array<Dynamic> = loadedWeeks[curWeek].songs;
			for (i in 0...leWeek.length) {
				songArray.push(leWeek[i][0]);
			}

			// Nevermind that's stupid lmao
			PlayState.storyPlaylist = songArray;
			PlayState.isStoryMode = true;
			selectedWeek = true;

			var diffic = CoolUtil.getDifficultyFilePath(curDifficulty);
			if(diffic == null) diffic = '';

			PlayState.storyDifficulty = curDifficulty;

			PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0].toLowerCase() + diffic, PlayState.storyPlaylist[0].toLowerCase());
			PlayState.semanaRebobinada = false;
			PlayState.campaignScore = 0;
			PlayState.campaignMisses = 0;
			new FlxTimer().start(1.25, function(tmr:FlxTimer)
			{
				Pletina.suelta();
				LoadingState.loadAndSwitchState(new PlayState(), true);
				FreeplayState.destroyFreeplayVocals();
			});
		} else {
			Pletina.ruido('engancha', .7);
			sacude = 1;
		}
	}

	function changeDifficulty(change:Int = 0):Void
	{
		if(change != 0 && CoolUtil.difficulties.length > 1) FlxG.sound.play(Paths.sound('red/tick'), 0.6);
		curDifficulty += change;

		if (curDifficulty < 0)
			curDifficulty = CoolUtil.difficulties.length-1;
		if (curDifficulty >= CoolUtil.difficulties.length)
			curDifficulty = 0;

		WeekData.setDirectoryFromWeek(loadedWeeks[curWeek]);

		var diff:String = CoolUtil.difficulties[curDifficulty];
		diffText.text = CoolUtil.difficulties.length > 1 ? '<  ' + diff.toUpperCase() + '  >' : diff.toUpperCase();
		lastDifficultyName = diff;

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end
	}

	var lerpScore:Int = 0;
	var intendedScore:Int = 0;

	function changeWeek(change:Int = 0):Void
	{
		curWeek += change;
		if (change != 0) { cambio = 1; pendiente = true; cinta.meta = curWeek; }

		var leWeek:WeekData = loadedWeeks[curWeek];
		WeekData.setDirectoryFromWeek(leWeek);
		var cerrada = weekIsLocked(leWeek.fileName);
		var p = parada();
		titulo.text = cerrada ? '? ? ?' : Idioma.t(leWeek.weekName).toUpperCase();
		titulo.scale.set(1, 1); titulo.updateHitbox();
		var fit:Float = Math.min(1, 620 / titulo.width);
		titulo.scale.set(fit, fit); titulo.updateHitbox();
		titulo.y = 62 + (108 - titulo.height) / 2;
		lema.text = Idioma.d('SEMANA ', 'WEEK ') + (curWeek + 1) + (weekCompleted.get(leWeek.fileName) == true ? Idioma.d('   ·   GRABADA', '   ·   RECORDED') : '');
		camino.text = cerrada ? Idioma.d('Todavía no se ha grabado cómo llegó hasta aquí.', 'How he got here has not been recorded yet.') : Idioma.d(p.es, p.en);
		pistas.text = cerrada ? '' : [for (s in leWeek.songs) (s[0] : String).toUpperCase()].join('\n');
		PlayState.storyWeek = curWeek;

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

	function weekIsLocked(name:String):Bool {
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!weekCompleted.exists(leWeek.weekBefore) || !weekCompleted.get(leWeek.weekBefore)));
	}
	override function destroy() { Pletina.suelta(); super.destroy(); }
}
