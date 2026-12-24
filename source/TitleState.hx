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
	var backdrop:RedBackdrop;
	var ring:RingVisualizer;
	var jaws:JawFrame;
	var logo:FlxSprite;
	var titleText:FlxText;
	var blackScreen:FlxSprite;

	static inline var LOGO_SCALE:Float = 0.72;

	var started:Bool = false;
	var transitioning:Bool = false;
	var skippedIntro:Bool = false;
	/** De 1 a 0 mientras el logo cae en su sitio. **/
	var slam:Float = 1;
	var time:Float = 0;

	public static var closedState:Bool = false;

	function startIntro()
	{
		persistentUpdate = true;

		// Al volver desde el menú se respeta el volumen; en el arranque entra poco a poco
		RedUI.playMusic('freakyMenu1', initialized ? 0.7 : 0);
		if (!initialized)
			FlxG.sound.music.fadeIn(3, 0, 0.7);

		spectrum = new MusicSpectrum(40);
		backdrop = new RedBackdrop(spectrum);
		add(backdrop);

		ring = new RingVisualizer(FlxG.width / 2, 318, 470, spectrum);
		ring.reach = 150;
		add(ring);

		logo = RedUI.image('logo');
		logo.setPosition((FlxG.width - logo.frameWidth) / 2, 318 - logo.frameHeight / 2);
		logo.visible = false;
		add(logo);

		add(backdrop.foreground('thorns', 70));
		jaws = new JawFrame(spectrum, 84, 84);
		add(jaws);

		titleText = RedUI.text(0, 596, 'PRESS ENTER TO BEGIN', 44);
		titleText.x = (FlxG.width - titleText.width) / 2;
		titleText.visible = false;
		add(titleText);

		blackScreen = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		add(blackScreen);

		started = true;
		if (initialized)
			skipIntro();
		else
		{
			initialized = true;
			// Solo se intuye el anillo hasta que la música rompe
			FlxTween.tween(blackScreen, {alpha: 0.55}, 1.2, {ease: FlxEase.quadOut});
			new FlxTimer().start(1.6, function(tmr:FlxTimer) skipIntro());
		}
	}

	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null)
			Conductor.songPosition = FlxG.sound.music.time;

		if (started)
		{
			time += elapsed;
			spectrum.update(elapsed);

			var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;

			#if mobile
			for (touch in FlxG.touches.list)
			{
				if (touch.justPressed)
				{
					pressedEnter = true;
				}
			}
			#end

			var gamepad:FlxGamepad = FlxG.gamepads.lastActive;
			if (gamepad != null)
			{
				if (gamepad.justPressed.START)
					pressedEnter = true;

				#if switch
				if (gamepad.justPressed.B)
					pressedEnter = true;
				#end
			}

			if (pressedEnter && !skippedIntro)
				skipIntro();
			else if (pressedEnter && !transitioning)
				begin();

			if (!transitioning)
			{
				slam += (0 - slam) * RedUI.ease(elapsed, 9);
				var size:Float = LOGO_SCALE * (1 + slam * 1.1 + spectrum.pulse * 0.035);
				logo.scale.set(size, size);
				logo.angle = Math.sin(time * 0.9) * 1.2;
				titleText.alpha = 0.72 + 0.28 * Math.sin(time * 3.4);
			}
			backdrop.lookX = Math.sin(time * 0.4) * 0.8;
		}

		super.update(elapsed);
	}

	function begin()
	{
		transitioning = true;
		titleText.alpha = 1;
		titleText.visible = true;
		redui.RedBackdrop.estalla();
		FlxG.sound.play(Paths.sound('red/confirm'), 0.7);
		FlxG.camera.flash(ClientPrefs.flashing ? 0xCCFF2A2A : 0x33FFFFFF, 0.8);

		// El anillo se abre y la cámara lo atraviesa
		FlxTween.tween(ring, {diameter: 1900, reach: 420}, 1.15, {ease: FlxEase.quintIn});
		FlxTween.tween(logo.scale, {x: 0.2, y: 0.2}, 1, {ease: FlxEase.backIn});
		FlxTween.tween(logo, {alpha: 0}, 0.35, {startDelay: 0.7});
		FlxTween.tween(titleText, {alpha: 0, y: titleText.y + 40}, 0.4, {startDelay: 0.35, ease: FlxEase.quadIn});

		new FlxTimer().start(0.7, function(tmr:FlxTimer)
		{
			if (mustUpdate) {
				MusicBeatState.switchState(new OutdatedState());
			} else {
				MusicBeatState.switchState(new MainMenuState());
			}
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
		logo.visible = true;
		titleText.visible = true;
		FlxG.camera.flash(ClientPrefs.flashing ? FlxColor.WHITE : 0x4CFFFFFF, 0.9);
		if (ClientPrefs.flashing)
			FlxG.camera.shake(0.008, 0.25);
	}
}
