package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import WeekData;
import redui.*;

using StringTools;

class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();

	var scoreText:FlxText;

	private static var lastDifficultyName:String = '';
	var curDifficulty:Int = 1;

	var txtWeekTitle:FlxText;
	var bgSprite:FlxSprite;

	private static var curWeek:Int = 0;

	var txtTracklist:FlxText;
	var tracksLabel:FlxText;
	var diffText:FlxText;
	var leftArrow:FlxText;
	var rightArrow:FlxText;
	var lockText:FlxText;

	var grpWeekCharacters:FlxTypedGroup<MenuCharacter>;
	/** Un anillo por semana; el de la elegida se enciende. **/
	var weekRings:Array<FlxSprite> = [];

	var spectrum:MusicSpectrum;
	var titleSlab:FlxSprite;
	var bgZoom:Float = 0;
	var slide:Float = 1;

	var loadedWeeks:Array<WeekData> = [];

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		if(curWeek >= WeekData.weeksList.length) curWeek = 0;
		persistentUpdate = persistentDraw = true;

		#if desktop
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		for (i in 0...WeekData.weeksList.length)
		{
			var weekFile:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			if(!weekIsLocked(WeekData.weeksList[i]) || !weekFile.hiddenUntilUnlocked)
				loadedWeeks.push(weekFile);
		}
		if(curWeek >= loadedWeeks.length) curWeek = 0;

		if(FlxG.sound.music == null || !FlxG.sound.music.playing)
			RedUI.playMusic('freakyMenu2');
		spectrum = new MusicSpectrum(40);

		bgSprite = new FlxSprite();
		bgSprite.antialiasing = ClientPrefs.globalAntialiasing;
		bgSprite.scrollFactor.set();
		add(bgSprite);

		WeekData.setDirectoryFromWeek(loadedWeeks[curWeek]);
		grpWeekCharacters = new FlxTypedGroup<MenuCharacter>();
		var charArray:Array<String> = loadedWeeks[curWeek].weekCharacters;
		for (char in 0...3)
		{
			var weekCharacterThing:MenuCharacter = new MenuCharacter((FlxG.width * 0.25) * (1 + char) + 160, charArray[char]);
			weekCharacterThing.y += 130;
			grpWeekCharacters.add(weekCharacterThing);
		}
		add(grpWeekCharacters);

		var strip:SpectrumStrip = new SpectrumStrip(FlxG.height - 40, spectrum);
		strip.alpha = 0.85;
		add(strip);

		var panel:FlxSprite = RedUI.image('panel');
		panel.color = RedUI.INK;
		panel.alpha = 0.86;
		add(panel);

		titleSlab = RedUI.image('slab', 40, 124);
		titleSlab.origin.set(0, 0);
		titleSlab.color = RedUI.BLOOD;
		add(titleSlab);
		txtWeekTitle = RedUI.text(84, 122, '', 104);
		add(txtWeekTitle);

		scoreText = RedUI.text(74, 262, '', 30, false);
		add(scoreText);

		tracksLabel = RedUI.text(64, 322, 'TRACKS', 26, false, RedUI.EMBER);
		add(tracksLabel);
		txtTracklist = RedUI.text(60, 352, '', 34);
		add(txtTracklist);

		leftArrow = RedUI.text(0, 560, '<', 50, true, RedUI.EMBER);
		add(leftArrow);
		diffText = RedUI.text(0, 560, '', 50);
		add(diffText);
		rightArrow = RedUI.text(0, 560, '>', 50, true, RedUI.EMBER);
		add(rightArrow);
		lockText = RedUI.text(50, 560, 'LOCKED', 50, true, RedUI.EMBER);
		add(lockText);

		add(new JawFrame(spectrum, 66, 76));
		add(RedUI.text(136, 6, 'STORY MODE', 40));

		for (i in 0...loadedWeeks.length)
		{
			var pip:FlxSprite = RedUI.image('ring');
			pip.setGraphicSize(46);
			pip.updateHitbox();
			pip.setPosition(FlxG.width - 78, 340 + (i - (loadedWeeks.length - 1) / 2) * Math.min(60, 480 / loadedWeeks.length));
			weekRings.push(pip);
			add(pip);
		}

		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		if(lastDifficultyName == '')
		{
			lastDifficultyName = CoolUtil.defaultDifficulty;
		}
		curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(lastDifficultyName)));

		changeWeek();
		changeDifficulty();

		super.create();
	}

	override function closeSubState() {
		persistentUpdate = true;
		changeWeek();
		super.closeSubState();
	}

	override function update(elapsed:Float)
	{
		spectrum.update(elapsed);
		if(FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;

		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 30, 0, 1)));
		if(Math.abs(intendedScore - lerpScore) < 10) lerpScore = intendedScore;

		scoreText.text = "WEEK SCORE   " + lerpScore;

		if (!movedBack && !selectedWeek)
		{
			var upP = controls.UI_UP_P;
			var downP = controls.UI_DOWN_P;
			if (upP)
			{
				changeWeek(-1);
				FlxG.sound.play(Paths.sound('red/scroll'));
			}

			if (downP)
			{
				changeWeek(1);
				FlxG.sound.play(Paths.sound('red/scroll'));
			}

			if(FlxG.mouse.wheel != 0)
			{
				FlxG.sound.play(Paths.sound('red/scroll'), 0.4);
				changeWeek(-FlxG.mouse.wheel);
				changeDifficulty();
			}

			rightArrow.alpha = controls.UI_RIGHT ? 1 : 0.7;
			leftArrow.alpha = controls.UI_LEFT ? 1 : 0.7;

			if (controls.UI_RIGHT_P)
				changeDifficulty(1);
			else if (controls.UI_LEFT_P)
				changeDifficulty(-1);
			else if (upP || downP)
				changeDifficulty();

			if(FlxG.keys.justPressed.CONTROL)
			{
				persistentUpdate = false;
				openSubState(new GameplayChangersSubstate());
			}
			else if(controls.RESET)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState('', curDifficulty, '', curWeek));
				//FlxG.sound.play(Paths.sound('red/scroll'));
			}
			else if (controls.ACCEPT)
			{
				selectWeek();
			}
		}

		if (controls.BACK && !movedBack && !selectedWeek)
		{
			FlxG.sound.play(Paths.sound('red/cancel'));
			movedBack = true;
			MusicBeatState.switchState(new MainMenuState());
		}

		super.update(elapsed);

		// Al cambiar de semana el texto entra deslizándose y el fondo da un golpe de zoom
		slide += (0 - slide) * RedUI.ease(elapsed, 9);
		bgZoom += ((selectedWeek ? 0.16 : 0) - bgZoom) * RedUI.ease(elapsed, selectedWeek ? 2.5 : 6);
		titleSlab.x = 40 - slide * 520;
		txtWeekTitle.x = 84 - slide * 700;
		txtTracklist.x = 60 - slide * 380;
		txtTracklist.alpha = 1 - slide;

		var size:Float = 1.02 + bgZoom + spectrum.pulse * 0.012;
		bgSprite.scale.set(size, size);
		bgSprite.alpha += (1 - bgSprite.alpha) * RedUI.ease(elapsed, 6);

		for (i in 0...weekRings.length)
		{
			var on:Bool = i == curWeek;
			var ringSize:Float = 46 / weekRings[i].frameWidth * (on ? 1.2 + spectrum.pulse * 0.2 : 0.75);
			weekRings[i].scale.set(ringSize, ringSize);
			weekRings[i].alpha = on ? 1 : 0.4;
		}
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
				redui.RedBackdrop.estalla();
				FlxG.sound.play(Paths.sound('red/confirm'));

				if(ClientPrefs.flashing) FlxG.camera.flash(0x88FF2A2A, 0.6);
				titleSlab.color = RedUI.EMBER;

				for (char in grpWeekCharacters.members)
				{
					if (char.character != '' && char.hasConfirmAnimation)
					{
						char.animation.play('confirm');
					}
				}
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
			PlayState.campaignScore = 0;
			PlayState.campaignMisses = 0;
			new FlxTimer().start(1, function(tmr:FlxTimer)
			{
				LoadingState.loadAndSwitchState(new PlayState(), true);
				FreeplayState.destroyFreeplayVocals();
			});
		} else {
			FlxG.sound.play(Paths.sound('red/cancel'));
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
		diffText.text = diff.toUpperCase();
		placeDifficulty();
		lastDifficultyName = diff;

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end
	}

	function placeDifficulty()
	{
		var several:Bool = CoolUtil.difficulties.length > 1;
		var unlocked:Bool = !weekIsLocked(loadedWeeks[curWeek].fileName);
		leftArrow.visible = rightArrow.visible = several && unlocked;
		diffText.visible = unlocked;
		lockText.visible = !unlocked;

		leftArrow.x = 50;
		diffText.x = several ? leftArrow.x + leftArrow.width + 20 : 50;
		rightArrow.x = diffText.x + diffText.width + 20;
	}

	var lerpScore:Int = 0;
	var intendedScore:Int = 0;

	function changeWeek(change:Int = 0):Void
	{
		curWeek += change;

		if (curWeek >= loadedWeeks.length)
			curWeek = 0;
		if (curWeek < 0)
			curWeek = loadedWeeks.length - 1;

		var leWeek:WeekData = loadedWeeks[curWeek];
		WeekData.setDirectoryFromWeek(leWeek);

		txtWeekTitle.text = leWeek.storyName.toUpperCase();
		txtWeekTitle.scale.set(1, 1);
		txtWeekTitle.updateHitbox();
		var fit:Float = Math.min(1, 440 / txtWeekTitle.width);
		txtWeekTitle.scale.set(fit, fit);
		txtWeekTitle.updateHitbox();
		txtWeekTitle.y = 124 + (122 - txtWeekTitle.height) / 2;
		titleSlab.setGraphicSize(Std.int(txtWeekTitle.width + 190), 122);
		slide = 1;

		var assetName:String = leWeek.weekBackground;
		bgSprite.visible = assetName != null && assetName.length > 0;
		if(bgSprite.visible) {
			bgSprite.loadGraphic(Paths.image('menubackgrounds/menu_' + assetName));
			bgSprite.setPosition(0, bgSprite.height > 500 ? 0 : 56);
			// el zoom sale del centro de la pantalla, no del de la imagen
			bgSprite.origin.set(FlxG.width / 2, FlxG.height / 2);
			bgSprite.alpha = 0;
			bgZoom = 0.08;
		}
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
		updateText();
	}

	function weekIsLocked(name:String):Bool {
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!weekCompleted.exists(leWeek.weekBefore) || !weekCompleted.get(leWeek.weekBefore)));
	}

	function updateText()
	{
		var weekArray:Array<String> = loadedWeeks[curWeek].weekCharacters;
		for (i in 0...grpWeekCharacters.length) {
			grpWeekCharacters.members[i].changeCharacter(weekArray[i]);
		}

		var leWeek:WeekData = loadedWeeks[curWeek];
		var stringThing:Array<String> = [];
		for (i in 0...leWeek.songs.length) {
			stringThing.push(leWeek.songs[i][0]);
		}

		if(leWeek.songs.length > 6) stringThing = stringThing.slice(0, 5).concat(['+' + (leWeek.songs.length - 5)]);

		txtTracklist.text = '';
		for (i in 0...stringThing.length)
		{
			txtTracklist.text += stringThing[i] + '\n';
		}

		txtTracklist.text = txtTracklist.text.toUpperCase();

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end
	}
}
