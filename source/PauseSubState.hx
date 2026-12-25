package;

import Controls.Control;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.addons.transition.FlxTransitionableState;
import flixel.input.keyboard.FlxKey;
import flixel.system.FlxSound;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.FlxCamera;
import flixel.util.FlxStringUtil;
import redui.*;

/**
 * La pausa para la cinta. Abajo está la canción entera en su onda de verdad, con cada fallo tuyo marcado,
 * y el cabezal se puede llevar hacia atrás para repetir desde ahí.
 */
class PauseSubState extends MusicBeatSubstate
{
	var menuList:RedMenuList;
	var spectrum:MusicSpectrum;
	var panel:FlxSprite;
	var consola:Consola;
	var bobinas:Array<FlxSprite> = [];
	var frena:Float = 1;
	var onda:Onda = null;
	var ondaYa:Onda = null;
	var cabeza:FlxSprite;
	var ahora:FlxSprite;
	var largo:Float = 1;
	var rebobinando:Bool = false;
	static inline var OX:Float = 60;
	static inline var OW:Int = 1160;
	static inline var OY:Float = 566;

	var menuItems:Array<String> = [];
	var menuItemsOG:Array<String> = ['Resume', 'Rewind', 'Restart Song', 'Change Difficulty', 'Exit to menu'];
	var difficultyChoices = [];
	var curSelected:Int = 0;

	var pauseMusic:FlxSound;
	var practiceText:FlxText;
	var skipTimeText:FlxText;
	var curTime:Float = Math.max(0, Conductor.songPosition);
	//var botplayText:FlxText;

	public static var songName:String = '';

	public function new(x:Float, y:Float)
	{
		super();
		if(CoolUtil.difficulties.length < 2) menuItemsOG.remove('Change Difficulty'); //No need to change difficulty if there is only one!

		// antes de que suene la canción no hay nada que rebobinar
		var suena = !PlayState.instance.startingSong && FlxG.sound.music != null;
		if (!suena) menuItemsOG.remove('Rewind');
		else largo = Math.max(1, FlxG.sound.music.length);
		if(PlayState.chartingMode)
		{
			menuItemsOG.insert(2, 'Leave Charting Mode');
			
			menuItemsOG.insert(3, 'End Song');
			menuItemsOG.insert(4, 'Toggle Practice Mode');
			menuItemsOG.insert(5, 'Toggle Botplay');
		}
		menuItems = menuItemsOG;

		for (i in 0...CoolUtil.difficulties.length) {
			var diff:String = '' + CoolUtil.difficulties[i];
			difficultyChoices.push(diff);
		}
		difficultyChoices.push('BACK');


		pauseMusic = new FlxSound();
		if(songName != null) {
			pauseMusic.loadEmbedded(Paths.music(songName), true, true);
		} else if (songName != 'None') {
			pauseMusic.loadEmbedded(Paths.music(Paths.formatToSongPath(ClientPrefs.pauseMusic)), true, true);
		}
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));

		FlxG.sound.list.add(pauseMusic);

		Pletina.ruido('para', .7);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);

		spectrum = new MusicSpectrum(40, pauseMusic);
		panel = RedUI.image('panel', -700);
		panel.color = RedUI.INK;
		panel.alpha = 0.9;
		add(panel);

		// las bobinas se van parando
		for (i in 0...2) {
			var b = new FlxSprite().loadGraphic(Paths.image('cinta/bobina'));
			b.antialiasing = ClientPrefs.globalAntialiasing; b.scale.set(.72, .72); b.alpha = 0;
			b.setPosition(822 + i * 322 - b.frameWidth / 2, 350 - b.frameHeight / 2);
			FlxTween.tween(b, {alpha: 1}, .3);
			bobinas.push(b); add(b);
		}
		consola = new Consola(spectrum, false); consola.estado = Idioma.d('PAUSA  ||', 'PAUSE  ||'); add(consola);

		if (suena) {
			var tira = new FlxSprite(-20, OY - 22).loadGraphic(Paths.image('cinta/lisa')); tira.origin.set(); tira.scale.set(1320 / tira.frameWidth, 124 / tira.frameHeight); add(tira);
			onda = new Onda(FlxG.sound.music, OW, 80); onda.color = 0xFF7A3A40; onda.setPosition(OX, OY); add(onda);
			ondaYa = new Onda(FlxG.sound.music, OW, 80); ondaYa.color = RedUI.BONE; ondaYa.setPosition(OX, OY); add(ondaYa);
			for (f in PlayState.instance.fallos) {
				var m = new FlxSprite(OX + f / largo * OW - 1.5, OY - 12).makeGraphic(3, 104, 0xFFFF1A2A); m.alpha = .75; add(m);
			}
			ahora = new FlxSprite().makeGraphic(3, 112, 0xFFFFFFFF); ahora.alpha = .5; ahora.setPosition(OX + curTime / largo * OW - 1, OY - 16); add(ahora);
			cabeza = new FlxSprite().makeGraphic(7, 124, RedUI.EMBER); add(cabeza);
			var n = PlayState.instance.fallos.length;
			var pie = RedUI.text(OX, 674, n == 0 ? Idioma.d('Ni un fallo todavía.', 'Not a single miss yet.') : Idioma.d('FALLOS: ' + n + '   Cada marca roja es uno.', 'MISSES: ' + n + '   Every red mark is one.'), 22, false); pie.alpha = .85; add(pie);
			skipTimeText = RedUI.text(0, 0, '', 34); skipTimeText.setBorderStyle(OUTLINE, 0xF0070204, 3); add(skipTimeText);
		}

		var levelInfo:FlxText = RedUI.text(40, 30, PlayState.SONG.song.toUpperCase(), 54);
		levelInfo.updateHitbox();
		if (levelInfo.width > 500) {
			levelInfo.setGraphicSize(500);
			levelInfo.updateHitbox();
		}
		add(levelInfo);

		var levelDifficulty:FlxText = RedUI.text(42, 94, CoolUtil.difficultyString() + Idioma.d('     Caídas: ', '     Falls: ') + PlayState.deathCounter, 26, false);
		add(levelDifficulty);

		practiceText = RedUI.text(0, 170, Idioma.d('MODO PRÁCTICA', 'PRACTICE MODE'), 32, true, RedUI.EMBER);
		practiceText.x = FlxG.width - (practiceText.width + 24);
		practiceText.visible = PlayState.instance.practiceMode;
		add(practiceText);

		var chartingText:FlxText = RedUI.text(0, 210, 'CHARTING MODE', 32, true, RedUI.EMBER);
		chartingText.x = FlxG.width - (chartingText.width + 24);
		chartingText.visible = PlayState.chartingMode;
		add(chartingText);

		levelDifficulty.alpha = 0;
		levelInfo.alpha = 0;

		FlxTween.tween(bg, {alpha: 0.72}, 0.4, {ease: FlxEase.quartInOut});
		FlxTween.tween(panel, {x: 0}, 0.35, {ease: FlxEase.quartOut});
		FlxTween.tween(levelInfo, {alpha: 1}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.2});
		FlxTween.tween(levelDifficulty, {alpha: 0.85}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});

		regenMenu();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}

	var holdTime:Float = 0;
	var tic:Float = 0;
	var tope:Float = Math.max(0, Conductor.songPosition);
	var cantUnpause:Float = 0.1;
	override function update(elapsed:Float)
	{
		cantUnpause -= elapsed;
		if (pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		spectrum.update(elapsed);
		super.update(elapsed);
		frena += ((rebobinando ? -9 : 0) - frena) * RedUI.ease(elapsed, rebobinando ? 6 : 2.2);
		for (b in bobinas) b.angle += frena * 260 * elapsed;
		consola.cuenta = curTime / 1000; consola.giro = frena < -1 ? frena : 0;
		if (rebobinando) return;

		var upP = controls.UI_UP_P;
		var downP = controls.UI_DOWN_P;
		var accepted = controls.ACCEPT;

		if (upP)
		{
			changeSelection(-1);
		}
		if (downP)
		{
			changeSelection(1);
		}

		var daSelected:String = menuItems[curSelected];
		switch (daSelected)
		{
			case 'Rewind':
				var d = controls.UI_LEFT_P ? -1 : controls.UI_RIGHT_P ? 1 : 0;
				if (d != 0) { curTime += d * 1000; holdTime = 0; Pletina.ruido('muesca', .4); }
				if (controls.UI_LEFT || controls.UI_RIGHT)
				{
					holdTime += elapsed;
					if (holdTime > .35) {
						var s = controls.UI_LEFT ? -1 : 1;
						curTime += Math.min(60000, 14000 + holdTime * 16000) * elapsed * s;
						frena = s * 2.4;
						tic += elapsed; if (tic > .09) { tic = 0; Pletina.ruido('muesca', .22); }
					}
				}
				// hacia delante solo se puede en el editor
				curTime = FlxMath.bound(curTime, 0, PlayState.chartingMode ? largo - 1000 : tope);
		}
		coloca();

		if (accepted && (cantUnpause <= 0 || !ClientPrefs.controllerMode))
		{
			if (menuItems == difficultyChoices)
			{
				if(menuItems.length - 1 != curSelected && difficultyChoices.contains(daSelected)) {
					var name:String = PlayState.SONG.song;
					var poop = Highscore.formatSong(name, curSelected);
					PlayState.SONG = Song.loadFromJson(poop, name);
					PlayState.storyDifficulty = curSelected;
					MusicBeatState.resetState();
					FlxG.sound.music.volume = 0;
					PlayState.changedDifficulty = true;
					PlayState.chartingMode = false;
					return;
				}

				menuItems = menuItemsOG;
				regenMenu();
			}

			switch (daSelected)
			{
				case "Resume":
					close();
				case 'Change Difficulty':
					menuItems = difficultyChoices;
					regenMenu();
				case 'Toggle Practice Mode':
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					practiceText.visible = PlayState.instance.practiceMode;
				case "Restart Song":
					restartSong();
				case "Leave Charting Mode":
					restartSong();
					PlayState.chartingMode = false;
				case 'Rewind':
					if (curTime < tope - 200) rebobina();
					else if (PlayState.chartingMode && curTime > tope + 200) {
						PlayState.instance.clearNotesBefore(curTime);
						PlayState.instance.setSongTime(curTime);
						close();
					}
					else Pletina.ruido('engancha', .5);
				case "End Song":
					close();
					PlayState.instance.finishSong(true);
				case 'Toggle Botplay':
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
				case "Exit to menu":
					PlayState.deathCounter = 0;
					PlayState.seenCutscene = false;

					WeekData.loadTheFirstEnabledMod();
					if(PlayState.isStoryMode) {
						MusicBeatState.switchState(new StoryMenuState());
					} else {
						MusicBeatState.switchState(new FreeplayState());
					}
					PlayState.cancelMusicFadeTween();
					FlxG.sound.playMusic(Paths.music('freakyMenu'));
					PlayState.changedDifficulty = false;
					PlayState.chartingMode = false;
			}
		}
	}

	/** La cinta vuelve atrás de verdad y la canción sigue desde el punto elegido. **/
	function rebobina():Void
	{
		rebobinando = true;
		consola.estado = '<<  REW';
		Pletina.ruido('rebobina', .6); Pletina.ruido('clac', .8);
		var a = curTime;
		curTime = tope;
		FlxTween.tween(this, {curTime: a}, .75, {ease: FlxEase.quadInOut, onUpdate: function(_) coloca(), onComplete: function(_) {
			PlayState.startOnTime = Math.max(1, a);
			restartSong(true);
		}});
	}

	function coloca():Void
	{
		if (onda == null) return;
		var p = curTime / largo;
		cabeza.setPosition(OX + p * OW - 3, OY - 22);
		ondaYa.clipRect = new flixel.math.FlxRect(0, 0, p * OW, 80);
		var on = menuItems[curSelected] == 'Rewind' || rebobinando;
		cabeza.scale.x = on ? 1 : .5;
		var h = FlxStringUtil.formatTime(Math.floor(curTime / 1000), false);
		skipTimeText.text = on ? (curTime < tope - 200 ? Idioma.d('REPETIR DESDE ', 'REPLAY FROM ') + h + Idioma.d('  (no guarda marca)', '  (score not saved)') : '<  ' + h) : h;
		skipTimeText.x = FlxMath.bound(cabeza.x - skipTimeText.width / 2, 20, 1260 - skipTimeText.width);
		skipTimeText.y = OY - 66;
	}

	public static function restartSong(noTrans:Bool = false)
	{
		PlayState.instance.paused = true; // For lua
		FlxG.sound.music.volume = 0;
		PlayState.instance.vocals.volume = 0;

		if(noTrans)
		{
			FlxTransitionableState.skipNextTransOut = true;
			FlxG.resetState();
		}
		else
		{
			MusicBeatState.resetState();
		}
	}

	override function destroy()
	{
		pauseMusic.destroy();

		super.destroy();
	}

	function changeSelection(change:Int = 0):Void
	{
		curSelected += change;

		if(change != 0) FlxG.sound.play(Paths.sound('red/scroll'), 0.4);

		if (curSelected < 0)
			curSelected = menuItems.length - 1;
		if (curSelected >= menuItems.length)
			curSelected = 0;

		menuList.select(curSelected);
		curTime = tope;
		coloca();
	}

	function regenMenu():Void {
		if(menuList != null) {
			remove(menuList, true);
			menuList.destroy();
		}

		// Con pocas opciones caben todas; con más (modo charting) la lista se desplaza
		var scrolls:Bool = menuItems.length > 5;
		menuList = new RedMenuList(scrolls ? 70 : 88, scrolls ? 330 : 176, [for (m in menuItems) nombre(m)], 54, 68, scrolls);
		menuList.maxWidth = 400;
		add(menuList);

		curSelected = 0;
		changeSelection();
	}

	static function nombre(m:String):String return switch (m) {
		case 'Resume': Idioma.d('Seguir', 'Resume');
		case 'Rewind': Idioma.d('Rebobinar', 'Rewind');
		case 'Restart Song': Idioma.d('Desde el principio', 'From the top');
		case 'Change Difficulty': Idioma.d('Dificultad', 'Difficulty');
		case 'Exit to menu': Idioma.d('Sacar la cinta', 'Eject the tape');
		case 'BACK': Idioma.d('Volver', 'Back');
		default: m;
	};
}
