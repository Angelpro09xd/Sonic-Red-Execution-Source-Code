package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.input.keyboard.FlxKey;
import flixel.addons.transition.FlxTransitionableState;
import flixel.input.gamepad.FlxGamepad;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import redui.*;
import lime.app.Application;

using StringTools;
class TitleState extends MusicBeatState
{
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	public static var initialized:Bool = false;

	var mustUpdate:Bool = false;

	public static var updateVersion:String = '';

	override public function create():Void
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		#if LUA_ALLOWED
		Paths.pushGlobalMods();
		#end
		// Just to load a mod on start up if ya got one. For mods that change the menu music and bg
		WeekData.loadTheFirstEnabledMod();

		//trace(path, FileSystem.exists(path));

		/*#if (polymod && !html5)
		if (sys.FileSystem.exists('mods/')) {
			var folders:Array<String> = [];
			for (file in sys.FileSystem.readDirectory('mods/')) {
				var path = haxe.io.Path.join(['mods/', file]);
				if (sys.FileSystem.isDirectory(path)) {
					folders.push(file);
				}
			}
			if(folders.length > 0) {
				polymod.Polymod.init({modRoot: "mods", dirs: folders});
			}
		}
		#end*/

		FlxG.game.focusLostFramerate = 60;
		FlxG.sound.muteKeys = muteKeys;
		FlxG.sound.volumeDownKeys = volumeDownKeys;
		FlxG.sound.volumeUpKeys = volumeUpKeys;
		FlxG.keys.preventDefaultKeys = [TAB];

		PlayerSettings.init();

		super.create();

		FlxG.save.bind('funkin', 'ninjamuffin99');

		ClientPrefs.loadPrefs();

		#if CHECK_FOR_UPDATES
		if(ClientPrefs.checkForUpdates && !closedState) {
			trace('checking for update');
			var http = new haxe.Http("https://raw.githubusercontent.com/ShadowMario/FNF-PsychEngine/main/gitVersion.txt");

			http.onData = function (data:String)
			{
				updateVersion = data.split('\n')[0].trim();
				var curVersion:String = MainMenuState.psychEngineVersion.trim();
				trace('version online: ' + updateVersion + ', your version: ' + curVersion);
				if(updateVersion != curVersion) {
					trace('versions arent matching!');
					mustUpdate = true;
				}
			}

			http.onError = function (error) {
				trace('error: $error');
			}

			http.request();
		}
		#end

		Highscore.load();

		if(!initialized)
		{
			if(FlxG.save.data != null && FlxG.save.data.fullscreen)
			{
				FlxG.fullscreen = FlxG.save.data.fullscreen;
				//trace('LOADED FULLSCREEN SETTING!!');
			}
			persistentUpdate = true;
			persistentDraw = true;
		}

		if (FlxG.save.data.weekCompleted != null)
		{
			StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;
		}

		FlxG.mouse.visible = false;
		#if FREEPLAY
		MusicBeatState.switchState(new FreeplayState());
		#elseif CHARTING
		MusicBeatState.switchState(new ChartingState());
		#else
		if(FlxG.save.data.idioma == null) {
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new redui.IdiomaState());
		} else if(FlxG.save.data.flashing == null && !FlashingState.leftState) {
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new FlashingState());
		} else {
			#if desktop
			if (!DiscordClient.isInitialized)
			{
				DiscordClient.initialize();
				Application.current.onExit.add (function (exitCode) {
					DiscordClient.shutdown();
				});
			}
			#end

			if (!initialized && ForcedRestart.resume())
				initialized = true;
			else if (initialized)
				startIntro();
			else
			{
				new FlxTimer().start(1, function(tmr:FlxTimer)
				{
					startIntro();
				});
			}
		}
		#end
	}

	var spectrum:MusicSpectrum;
	var vista:Vista;
	var cinta:Cinta;
	var logo:FlxSprite;
	/** Las dos oes del logo son bobinas y giran con la música. **/
	var oes:Array<FlxSprite> = [];
	var titleText:FlxText;
	var lema:FlxText;
	var blackScreen:FlxSprite;
	var filtro:Pletina.PletinaShader;

	/** Centro del logo en pantalla, su escala y dónde caen las bobinas dentro del dibujo. **/
	static inline var LX:Float = 640;
	static inline var LY:Float = 300;
	static inline var ESCALA:Float = .53;
	static var OES:Array<Float> = [607.9, 885.9];
	static inline var OY:Float = 279.5;

	var started:Bool = false;
	var transitioning:Bool = false;
	var skippedIntro:Bool = false;
	/** De 1 a 0 mientras el logo cae en su sitio. **/
	var slam:Float = 1;
	/** De 0 a 1 mientras la cámara se mete en la bobina. **/
	public var dentro:Float = 0;
	var time:Float = 0;
	var giro:Float = 0;

	public static var closedState:Bool = false;

	function startIntro()
	{
		persistentUpdate = true;
		RedUI.playMusic('freakyMenu1', initialized ? 0.7 : 0);
		if (!initialized)
			FlxG.sound.music.fadeIn(3, 0, 0.7);
		Pletina.suelta();

		spectrum = new MusicSpectrum(40);
		vista = new Vista('cinta', spectrum); add(vista);
		var velo = RedUI.image('vignette'); add(velo);
		cinta = new Cinta([], spectrum);
		cinta.cy = 330; cinta.alto = 330; cinta.largo = 470; cinta.retuerce = 1.7;
		add(cinta);
		var sombra = new FlxSprite().makeGraphic(1, 1, RedUI.INK); sombra.origin.set(); sombra.scale.set(1280, 720); sombra.alpha = .34; add(sombra);

		logo = new FlxSprite().loadGraphic(Paths.image('cinta/logo'));
		logo.antialiasing = ClientPrefs.globalAntialiasing; logo.visible = false;
		add(logo);
		for (i in 0...2) { var o = new FlxSprite().loadGraphic(Paths.image('cinta/bobina')); o.antialiasing = logo.antialiasing; o.visible = false; oes.push(o); add(o); }

		lema = RedUI.text(0, 512, Idioma.d('LA CINTA NO OLVIDA', 'THE TAPE DOES NOT FORGET'), 34, false, RedUI.EMBER);
		lema.screenCenter(X); lema.visible = false; add(lema);
		titleText = RedUI.text(0, 606, Idioma.d('PULSA ENTER PARA METER LA CINTA', 'PRESS ENTER TO INSERT THE TAPE'), 38);
		titleText.setBorderStyle(OUTLINE, 0xF0070204, 3);
		titleText.screenCenter(X);
		titleText.visible = false;
		add(titleText);

		blackScreen = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		add(blackScreen);
		if (ClientPrefs.shaders) { filtro = new Pletina.PletinaShader(); FlxG.camera.setFilters([new openfl.filters.ShaderFilter(filtro)]); }

		started = true;
		colocar(0);
		if (initialized)
			skipIntro();
		else
		{
			initialized = true;
			FlxTween.tween(blackScreen, {alpha: 0.4}, 1.2, {ease: FlxEase.quadOut});
			new FlxTimer().start(1.6, function(tmr:FlxTimer) skipIntro());
		}
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
			Conductor.songPosition = FlxG.sound.music.time;

		if (started)
		{
			spectrum.update(elapsed);
			var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;
			#if mobile
			for (touch in FlxG.touches.list) if (touch.justPressed) pressedEnter = true;
			#end
			var gamepad:FlxGamepad = FlxG.gamepads.lastActive;
			if (gamepad != null)
			{
				if (gamepad.justPressed.START) pressedEnter = true;
				#if switch
				if (gamepad.justPressed.B) pressedEnter = true;
				#end
			}
			if (pressedEnter && !skippedIntro) skipIntro();
			else if (pressedEnter && !transitioning) begin();
		}
		super.update(elapsed);
		if (started) colocar(elapsed);
	}

	function colocar(dt:Float):Void
	{
		time += dt;
		slam += (0 - slam) * RedUI.ease(dt, 9);
		// la cinta de detrás no para nunca; al entrar se acelera
		cinta.meta += dt * (.35 + dentro * 9);
		Pletina.update(dt, dentro * 8);
		vista.rueda += dt * (30 + dentro * 1400);
		var z = Math.pow(26, dentro * dentro);
		var e = ESCALA * (1 + slam * 1.1 + spectrum.pulse * .03) * z;
		// la cámara se mete por el centro de la primera bobina
		var fx = (OES[0] - logo.frameWidth / 2) * ESCALA * dentro; var fy = (OY - logo.frameHeight / 2) * ESCALA * dentro;
		var px = LX - fx * z / Math.max(1, 1) + (640 - LX) * dentro; var py = LY - fy * z + (360 - LY) * dentro;
		var ang = Math.sin(time * .9) * 1.1 * (1 - dentro);
		logo.scale.set(e, e); logo.angle = ang;
		logo.setPosition(px - logo.frameWidth / 2, py - logo.frameHeight / 2);
		giro += dt * (50 + spectrum.bass * 190 + dentro * 1500) ;
		var r = ang * Math.PI / 180;
		for (i in 0...2) {
			var dx = (OES[i] - logo.frameWidth / 2) * e; var dy = (OY - logo.frameHeight / 2) * e;
			var o = oes[i]; var k = e * 142 / 210; o.scale.set(k, k); o.angle = giro * (i == 0 ? 1 : 1.13);
			o.setPosition(px + dx * Math.cos(r) - dy * Math.sin(r) - o.frameWidth / 2, py + dx * Math.sin(r) + dy * Math.cos(r) - o.frameHeight / 2);
		}
		titleText.alpha = transitioning ? Math.max(0, 1 - dentro * 6) : .68 + .32 * Math.sin(time * 3.4);
		lema.alpha = transitioning ? titleText.alpha : .85;
		if (filtro != null) { filtro.uTime.value = [time % 100]; filtro.uVel.value = [.02 + slam * .5 + dentro * .9]; filtro.uGiro.value = [0.]; filtro.uBeat.value = [spectrum.pulse]; filtro.uCara.value = [0.]; }
	}

	function begin()
	{
		transitioning = true;
		Pletina.ruido('clac', .9);
		new FlxTimer().start(.12, function(_) Pletina.ruido('arranca', .8));
		FlxG.camera.flash(ClientPrefs.flashing ? 0x88FF2A2A : 0x33FFFFFF, 0.6);
		FlxTween.tween(this, {dentro: 1}, 1.05, {ease: FlxEase.quadIn});

		new FlxTimer().start(0.95, function(tmr:FlxTimer)
		{
			Pletina.suelta();
			if (mustUpdate) MusicBeatState.switchState(new OutdatedState());
			else MusicBeatState.switchState(new MainMenuState());
			closedState = true;
		});
	}

	function skipIntro():Void
	{
		if (skippedIntro)
			return;

		skippedIntro = true;
		FlxTween.cancelTweensOf(blackScreen);
		remove(blackScreen);
		FlxG.sound.play(Paths.sound('red/impact'), 0.8);
		for (s in [logo, oes[0], oes[1], cast(titleText, FlxSprite), cast(lema, FlxSprite)]) s.visible = true;
		slam = 1;
		FlxG.camera.flash(ClientPrefs.flashing ? FlxColor.WHITE : 0x4CFFFFFF, 0.9);
		if (ClientPrefs.flashing)
			FlxG.camera.shake(0.008, 0.25);
	}

	override function destroy() { Pletina.suelta(); super.destroy(); }
}
