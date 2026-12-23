package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.addons.transition.FlxTransitionableState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import lime.app.Application;
import Achievements;
import editors.MasterEditorMenu;
import flixel.input.keyboard.FlxKey;
import redui.*;

using StringTools;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '0.6.3'; //This is also used for Discord RPC
	public static var curSelected:Int = 0;

	private var camGame:FlxCamera;
	private var camAchievement:FlxCamera;

	var optionShit:Array<String> = [
		'story_mode',
		'freeplay',
		#if ACHIEVEMENTS_ALLOWED 'awards', #end
		'credits',
		'options'
	];

	var debugKeys:Array<FlxKey>;

	var spectrum:MusicSpectrum;
	var backdrop:RedBackdrop;
	var ring:RingVisualizer;
	var sonic:FlxSprite;
	var eye:FlxSprite;
	var menuItems:RedMenuList;

	// Centro de Sonic en pantalla y posición de su ojo dentro del dibujo
	static inline var SONIC_X:Float = 905;
	static inline var SONIC_Y:Float = 372;
	static inline var EYE_X:Float = 387;
	static inline var EYE_Y:Float = 237;

	var time:Float = 0;
	var enter:Float = 1;

	override function create()
	{
		#if MODS_ALLOWED
		Paths.pushGlobalMods();
		#end
		WeekData.loadTheFirstEnabledMod();

		#if desktop
		// Updating Discord Rich Presence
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

		if (curSelected >= optionShit.length) curSelected = 0;

		spectrum = new MusicSpectrum(36);
		backdrop = new RedBackdrop(spectrum);
		add(backdrop);

		ring = new RingVisualizer(SONIC_X, 338, 500, spectrum);
		add(ring);

		sonic = RedUI.image('sonic');
		add(sonic);

		eye = RedUI.image('glow');
		eye.blend = ADD;
		eye.color = 0xFFFF1A1A;
		add(eye);

		add(backdrop.foreground('thorns', 70));

		var panel:FlxSprite = RedUI.image('panel', -60);
		panel.color = RedUI.INK;
		panel.alpha = 0.78;
		add(panel);

		var logo:FlxSprite = RedUI.image('logo', 92, 62);
		logo.setGraphicSize(270);
		logo.updateHitbox();

		add(new JawFrame(spectrum));
		add(logo);

		var names:Array<String> = [for (option in optionShit) option.replace('_', ' ')];
		menuItems = new RedMenuList(92, 322, names, 66, 72);
		add(menuItems);

		var version:FlxText = RedUI.text(24, FlxG.height - 30, 'Psych Engine v' + psychEngineVersion + '   |   Friday Night Funkin\' v' + Application.current.meta.get('version'), 18, false);
		version.alpha = 0.6;
		add(version);

		changeItem();
		menuItems.select(curSelected, true);
		placeSonic();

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
		redui.RedBackdrop.estalla();
		FlxG.sound.play(Paths.sound('red/confirm'), 0.7);
		trace('Giving achievement "friday_night_play"');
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
		enter += (0 - enter) * RedUI.ease(elapsed, 5);
		spectrum.update(elapsed);

		if (!selectedSomethin)
		{
			if (controls.UI_UP_P)
			{
				FlxG.sound.play(Paths.sound('red/scroll'));
				changeItem(-1);
			}

			if (controls.UI_DOWN_P)
			{
				FlxG.sound.play(Paths.sound('red/scroll'));
				changeItem(1);
			}

			if (FlxG.mouse.wheel != 0)
			{
				FlxG.sound.play(Paths.sound('red/scroll'), 0.4);
				changeItem(FlxG.mouse.wheel > 0 ? -1 : 1);
			}

			if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('red/cancel'));
				MusicBeatState.switchState(new TitleState());
			}
			else if (controls.ACCEPT)
			{
				selectItem();
			}
			#if desktop
			else if (FlxG.keys.anyJustPressed(debugKeys))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);
		placeSonic();
	}

	function placeSonic()
	{
		var beat:Float = spectrum.pulse;
		var size:Float = 0.98 + Math.sin(time * 1.3) * 0.008 + beat * 0.02;
		var lean:Float = (curSelected - (optionShit.length - 1) / 2) * 5;
		var x:Float = SONIC_X + Math.sin(time * 0.7) * 5 + enter * 260;
		var y:Float = SONIC_Y + Math.sin(time * 1.3) * 7 + lean;

		sonic.scale.set(size, size);
		sonic.setPosition(x - sonic.frameWidth / 2, y - sonic.frameHeight / 2);
		sonic.alpha = 1 - enter;

		// El ojo brilla con los graves
		var shine:Float = 0.16 + spectrum.bass * 0.2 + beat * 0.12;
		eye.scale.set(shine, shine);
		eye.alpha = (0.55 + spectrum.bass * 0.45) * (1 - enter);
		eye.setPosition(x + (EYE_X - sonic.frameWidth / 2) * size - eye.frameWidth / 2, y + (EYE_Y - sonic.frameHeight / 2) * size - eye.frameHeight / 2);
	}

	function selectItem()
	{
		selectedSomethin = true;
		redui.RedBackdrop.estalla();
		FlxG.sound.play(Paths.sound('red/confirm'));
		menuItems.confirm();
		if(ClientPrefs.flashing) FlxG.camera.flash(0x66FF2A2A, 0.5);

		// La cámara se lanza hacia el ojo y las fauces se cierran
		FlxTween.tween(ring, {reach: 260, diameter: 640}, 0.9, {ease: FlxEase.quadIn});
		FlxTween.tween(FlxG.camera, {zoom: 1.12}, 1.1, {ease: FlxEase.quadIn});

		new FlxTimer().start(0.75, function(tmr:FlxTimer)
		{
			switch (optionShit[curSelected])
			{
				case 'story_mode':
					MusicBeatState.switchState(new StoryMenuState());
				case 'freeplay':
					MusicBeatState.switchState(new FreeplayState());
				case 'awards':
					MusicBeatState.switchState(new AchievementsMenuState());
				case 'credits':
					MusicBeatState.switchState(new CreditsState());
				case 'options':
					LoadingState.loadAndSwitchState(new options.OptionsState());
			}
		});
	}

	function changeItem(huh:Int = 0)
	{
		curSelected += huh;

		if (curSelected >= optionShit.length)
			curSelected = 0;
		if (curSelected < 0)
			curSelected = optionShit.length - 1;

		menuItems.select(curSelected);
		backdrop.lookY = (curSelected / Math.max(1, optionShit.length - 1)) * 2 - 1;
		backdrop.lookX = backdrop.lookY * 0.5;
	}
}
