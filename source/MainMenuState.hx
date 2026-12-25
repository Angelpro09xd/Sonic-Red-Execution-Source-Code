package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.addons.transition.FlxTransitionableState;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import lime.app.Application;
import Achievements;
import editors.MasterEditorMenu;
import flixel.input.keyboard.FlxKey;
import openfl.filters.ShaderFilter;
import redui.*;
import redui.Pletina.PletinaShader;

using StringTools;

typedef Pista = {id:String, es:String, en:String, notaEs:String, notaEn:String, mundo:String, quien:String};

/**
 * Menú principal de BLOODTAPE. Las opciones son fotogramas de una cinta: izquierda y derecha la rebobinan
 * (y arrastran la música), y al acabarse una cara el casete se da la vuelta y sigue por la otra.
 */
class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '0.6.3'; //This is also used for Discord RPC
	public static var curSelected:Int = 0;

	static var PISTAS:Array<Pista> = [
		{id: 'story_mode', es: 'EL VIAJE', en: 'THE JOURNEY', notaEs: 'La historia, de la primera nota al clic.', notaEn: 'The story, from the first note to the click.', mundo: 'puente', quien: ''},
		{id: 'freeplay', es: 'SESIONES', en: 'SESSIONS', notaEs: 'Ponles la cinta y míralos cantar.', notaEn: 'Play them the tape and watch them sing.', mundo: 'canal', quien: 'cine/c-locutor'},
		{id: 'archivo', es: 'ARCHIVO', en: 'ARCHIVE', notaEs: 'Todo lo que ha quedado grabado.', notaEn: 'Everything that was left on tape.', mundo: 'orfanato', quien: 'cine/c-nana'},
		#if ACHIEVEMENTS_ALLOWED
		{id: 'awards', es: 'MARCAS', en: 'SCARS', notaEs: 'Lo que la cinta recuerda de ti.', notaEn: 'What the tape remembers about you.', mundo: 'osario', quien: 'cine/c-rey'},
		#end
		{id: 'credits', es: 'VOCES', en: 'VOICES', notaEs: 'Quién está detrás de la grabación.', notaEn: 'Who is behind the recording.', mundo: 'teatro', quien: 'cine/c-maestro'},
		{id: 'options', es: 'AJUSTES', en: 'SETTINGS', notaEs: 'Cabezal, volumen, idioma y teclas.', notaEn: 'Head, volume, language and keys.', mundo: 'forja', quien: 'cine/c-nucleo'}
	];
	static inline var CARA:Int = 3;

	private var camGame:FlxCamera;
	private var camAchievement:FlxCamera;
	var debugKeys:Array<FlxKey>;

	var spectrum:MusicSpectrum;
	var vista:Vista;
	var cinta:Cinta;
	var consola:Consola;
	var monstruo:FlxSprite;
	var titulo:FlxText;
	var eco:FlxText;
	var nota:FlxText;
	var recuerdo:FlxText;
	var ayuda:FlxText;
	var filtro:PletinaShader;
	var giro:Float = 0;
	var girando:Bool = false;
	var caraB:Float = 0;
	var cambio:Float = 1;
	var pendiente:Bool = false;
	var time:Float = 0;
	var mantenido:Float = 0;
	var temblor:Float = 0;

	override function create()
	{
		#if MODS_ALLOWED
		Paths.pushGlobalMods();
		#end
		WeekData.loadTheFirstEnabledMod();

		#if desktop
		DiscordClient.changePresence("In the Menus", null);
		#end
		debugKeys = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));

		camGame = new FlxCamera();
		camAchievement = new FlxCamera();
		camAchievement.bgColor.alpha = 0;
		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camAchievement, false);
		FlxG.cameras.setDefaultDrawTarget(camGame, true);

		transIn = FlxTransitionableState.defaultTransIn;
		transOut = FlxTransitionableState.defaultTransOut;
		persistentUpdate = persistentDraw = true;

		RedUI.playMusic('freakyMenu2');
		Pletina.suelta();
		if (curSelected >= PISTAS.length) curSelected = 0;

		spectrum = new MusicSpectrum(36);
		vista = new Vista(PISTAS[curSelected].mundo, spectrum);
		add(vista);

		monstruo = new FlxSprite();
		monstruo.antialiasing = ClientPrefs.globalAntialiasing;
		vista.medio.add(monstruo);

		add(new FlxSprite().loadGraphic(Paths.image('cinta/velo')));

		var haz = new FlxSprite().loadGraphic(Paths.image('cinta/haz'));
		haz.blend = ADD; haz.setPosition(640 - 450, -120); haz.alpha = .55;
		add(haz);

		cinta = new Cinta([for (p in PISTAS) 'viaje/mini_' + p.mundo], spectrum);
		cinta.pos = cinta.meta = curSelected;
		add(cinta);

		var cabezal = new FlxSprite().loadGraphic(Paths.image('cinta/cabezal'));
		cabezal.antialiasing = ClientPrefs.globalAntialiasing;
		cabezal.setPosition(640 - 280, 648);
		add(cabezal);

		consola = new Consola(spectrum);
		add(consola);

		eco = RedUI.text(60, 116, '', 128, true, RedUI.EMBER); eco.alpha = .45; eco.blend = ADD; add(eco);
		titulo = RedUI.text(60, 116, '', 128); titulo.setBorderStyle(OUTLINE, 0xF0070204, 4); add(titulo);
		nota = RedUI.text(66, 262, '', 32, false); add(nota);
		recuerdo = RedUI.text(66, 312, '', 22, false, RedUI.EMBER); recuerdo.alpha = .85; add(recuerdo);

		var logo = new FlxSprite(52, 22).loadGraphic(Paths.image('cinta/logo_chico'));
		logo.antialiasing = ClientPrefs.globalAntialiasing;
		add(logo);

		ayuda = RedUI.text(146, 694, Idioma.d('< >  REBOBINAR     ENTER  PONER     TAB  DAR LA VUELTA', '< >  WIND     ENTER  PLAY     TAB  FLIP THE TAPE'), 19, false);
		ayuda.alpha = .75; add(ayuda);
		var version = RedUI.text(0, 695, 'Psych Engine v' + psychEngineVersion + '  |  FNF v' + Application.current.meta.get('version'), 17, false);
		version.x = 1128 - version.width; version.alpha = .45; add(version);

		if (ClientPrefs.shaders) {
			filtro = new PletinaShader();
			camGame.setFilters([new ShaderFilter(filtro)]);
		}
		caraB = curSelected >= CARA ? 1 : 0;
		escribe();
		ponMonstruo();
		colocar(0);

		#if ACHIEVEMENTS_ALLOWED
		Achievements.loadAchievements();
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18) {
			var achieveID:Int = Achievements.getAchievementIndex('friday_night_play');
			if(!Achievements.isAchievementUnlocked(Achievements.achievementsStuff[achieveID][2])) { //It's a friday night. WEEEEEEEEEEEEEEEEEE
				Achievements.achievementsMap.set(Achievements.achievementsStuff[achieveID][2], true);
				giveAchievement();
				ClientPrefs.saveSettings();
			}
		}
		#end

		super.create();
	}

	#if ACHIEVEMENTS_ALLOWED
	// Unlocks "Freaky on a Friday Night" achievement
	function giveAchievement() {
		add(new AchievementObject('friday_night_play', camAchievement));
		FlxG.sound.play(Paths.sound('red/confirm'), 0.7);
	}
	#end

	var selectedSomethin:Bool = false;

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
		{
			Conductor.songPosition = FlxG.sound.music.time;
			if (FlxG.sound.music.volume < 0.8)
				FlxG.sound.music.volume += 0.5 * elapsed;
		}
		time += elapsed;
		spectrum.update(elapsed);

		if (!selectedSomethin && !girando)
		{
			var izq = controls.UI_LEFT_P || controls.UI_UP_P;
			var der = controls.UI_RIGHT_P || controls.UI_DOWN_P;
			// manteniendo pulsado, la cinta sigue corriendo
			if (controls.UI_LEFT || controls.UI_RIGHT || controls.UI_UP || controls.UI_DOWN) {
				mantenido += elapsed;
				if (mantenido > .42) { mantenido -= .16; if (controls.UI_LEFT || controls.UI_UP) izq = true; else der = true; }
			} else mantenido = 0;
			if (FlxG.mouse.wheel != 0) { izq = FlxG.mouse.wheel > 0; der = !izq; }

			if (izq) mover(-1);
			else if (der) mover(1);
			else if (FlxG.keys.justPressed.TAB) mover(curSelected < CARA ? CARA - curSelected : PISTAS.length - curSelected);
			else if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('red/cancel'));
				MusicBeatState.switchState(new TitleState());
			}
			else if (controls.ACCEPT) selectItem();
			#if desktop
			else if (FlxG.keys.anyJustPressed(debugKeys))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);
		colocar(elapsed);
	}

	function mover(d:Int):Void
	{
		var n = PISTAS.length;
		var antes = curSelected;
		curSelected = ((curSelected + d) % n + n) % n;
		cinta.meta += d;
		Pletina.ruido('paso', .5);
		cambio = 1; pendiente = true;
		escribe();
		if ((antes < CARA) != (curSelected < CARA)) darVuelta();
	}

	/** Se acaba la cara: el casete entero gira en el aire. **/
	function darVuelta():Void
	{
		girando = true;
		Pletina.ruido('vuelta', .9);
		FlxTween.tween(this, {giro: Math.PI}, .62, {ease: FlxEase.quadInOut, onUpdate: function(_) if (giro > Math.PI / 2) caraB = curSelected >= CARA ? 1 : 0,
			onComplete: function(_) { giro = 0; girando = false; temblor = 1; }});
	}

	function escribe():Void
	{
		var p = PISTAS[curSelected];
		titulo.text = eco.text = Idioma.d(p.es, p.en);
		nota.text = Idioma.d(p.notaEs, p.notaEn);
		recuerdo.text = recuerda(p.id);
	}

	/** La cinta no olvida: cada opción enseña algo que has hecho de verdad. **/
	function recuerda(id:String):String
	{
		var hechas = Lambda.count(StoryMenuState.weekCompleted, function(b) return b);
		var h = Date.now();
		if (h.getHours() == 3 && h.getMinutes() == 13) return Idioma.d('Son las 03:13. No deberías estar escuchando esto.', 'It is 03:13. You should not be listening to this.');
		return switch (id) {
			case 'story_mode': hechas == 0 ? Idioma.d('Cinta sin estrenar. De momento.', 'Unplayed tape. For now.') : Idioma.d('Semanas grabadas: ' + hechas, 'Weeks recorded: ' + hechas);
			case 'freeplay': var n = Lambda.count(Highscore.songScores, function(v) return v > 0); Idioma.d('Canciones con tu voz dentro: ' + n, 'Songs with your voice inside: ' + n);
			case 'archivo': Idioma.d('Cinemáticas recuperadas: ', 'Recovered films: ') + ArchivoState.vistas() + ' / ' + ArchivoState.total();
			case 'awards': Idioma.d('Veces que has caído: ', 'Times you have fallen: ') + Cronica.caidas();
			case 'credits': Idioma.d('Ninguna de estas voces pidió quedarse.', 'None of these voices asked to stay.');
			default: Idioma.d('No toques el botón rojo.', 'Do not touch the red button.');
		};
	}

	function ponMonstruo():Void
	{
		var p = PISTAS[curSelected];
		var q = p.quien != '' ? p.quien : 'redmenu/sonic';
		monstruo.loadGraphic(Paths.image(q));
	}

	function colocar(dt:Float):Void
	{
		var v = cinta.vel;
		Pletina.update(dt, selectedSomethin ? 0 : v);
		consola.giro = v; consola.cuenta = cinta.pos + 6; consola.cara = caraB > .5 ? 'B' : 'A';
		cambio += (0 - cambio) * RedUI.ease(dt, 7);
		temblor *= Math.exp(-dt * 7);
		// el mundo se apaga mientras corre la cinta y se enciende al parar
		if (pendiente && (Math.abs(cinta.meta - cinta.pos) < .22 || cambio < .12)) {
			pendiente = false;
			vista.pon(PISTAS[curSelected].mundo);
			ponMonstruo();
			vista.brillo = 0;
		}
		vista.brillo += ((pendiente ? 0 : 1) - vista.brillo) * RedUI.ease(dt, pendiente ? 14 : 5);
		vista.rueda += v * dt * 520 + dt * 9;
		vista.x = Math.sin(time * .23) * 60;
		vista.z = .43 + Math.sin(time * .31) * .008 + spectrum.pulse * .004;
		var son = PISTAS[curSelected].quien == '';
		var e = (son ? .86 : .70) * (1 + Math.sin(time * 1.5) * .008 + spectrum.bass * .018) + (1 - vista.brillo) * .12;
		monstruo.scale.set(e, e * (1 + Math.sin(time * 1.5) * .006));
		monstruo.setPosition(930 - monstruo.frameWidth / 2 + (1 - vista.brillo) * 160 + Math.sin(time * .7) * 7, (son ? 300 : 372) - monstruo.frameHeight / 2 + Math.sin(time * 1.1) * 6);
		monstruo.angle = Math.sin(time * .6) * 1.1;
		monstruo.alpha = vista.brillo;
		var sx = 60 - cambio * 130;
		titulo.setPosition(sx, 116 + FlxG.random.float(-6, 6) * temblor); eco.setPosition(sx + 7 + cambio * 60 + Math.sin(time * 9) * 1.5, 121);
		titulo.alpha = 1 - cambio * .8;
		nota.x = 66 - cambio * 70; nota.alpha = 1 - cambio; recuerdo.x = 66 - cambio * 40; recuerdo.alpha = (1 - cambio) * .85;
		if (filtro != null) {
			filtro.uTime.value = [time % 100]; filtro.uVel.value = [FlxMath.bound(v * .12, -1, 1)]; filtro.uGiro.value = [giro]; filtro.uBeat.value = [spectrum.pulse]; filtro.uCara.value = [caraB];
		}
	}

	function selectItem()
	{
		selectedSomethin = true;
		Pletina.ruido('clac', .9);
		FlxG.sound.play(Paths.sound('red/confirm'), .7);
		consola.estado = 'REC';
		if (pendiente) { pendiente = false; vista.pon(PISTAS[curSelected].mundo); ponMonstruo(); }
		Pletina.meta = 0;
		new FlxTimer().start(.18, function(_) Pletina.ruido('para', .55));
		// el fotograma sale de la cinta y se traga la pantalla
		remove(cinta, true); add(cinta);
		if (ClientPrefs.flashing) camGame.flash(0x55FF2A2A, .4);
		FlxTween.tween(cinta, {abre: 1}, .8, {ease: FlxEase.quintInOut});
		new FlxTimer().start(0.85, function(tmr:FlxTimer)
		{
			Pletina.suelta();
			switch (PISTAS[curSelected].id)
			{
				case 'story_mode': MusicBeatState.switchState(new StoryMenuState());
				case 'freeplay': MusicBeatState.switchState(new FreeplayState());
				case 'archivo': MusicBeatState.switchState(new ArchivoState());
				#if ACHIEVEMENTS_ALLOWED
				case 'awards': MusicBeatState.switchState(new AchievementsMenuState());
				#end
				case 'credits': MusicBeatState.switchState(new CreditsState());
				case 'options': LoadingState.loadAndSwitchState(new options.OptionsState());
			}
		});
	}

	override function destroy()
	{
		Pletina.suelta();
		super.destroy();
	}
}
