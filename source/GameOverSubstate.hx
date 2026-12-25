package;

import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

class GameOverSubstate extends MusicBeatSubstate
{
	public var boyfriend:Boyfriend;
	var camFollow:FlxPoint;
	var camFollowPos:FlxObject;
	var updateCamera:Bool = false;
	var playingDeathSound:Bool = false;

	var stageSuffix:String = "";

	public static var characterName:String = 'bf-dead';
	public static var deathSoundName:String = 'fnf_loss_sfx';
	public static var loopSoundName:String = 'gameOver';
	public static var endSoundName:String = 'gameOverEnd';

	public static var instance:GameOverSubstate;

	// Pantalla propia del mod. Los personajes de derrota personalizados siguen usando la original.
	var propia:Bool = false;
	var ojo:FlxSprite;
	var ojoSh:redui.RedShaders.DerrotaShader;
	var caido:Character;
	var quemaSh:redui.RedShaders.QuemaShader;
	var titulo:flixel.text.FlxText;
	var aviso:flixel.text.FlxText;
	var reloj:Float = 0;
	var latido:Float = 0;
	var abre:Float = 0;
	var quema:Float = 0;
	var luz:Float = 0;

	// La cinta se ha atascado: con un lápiz, a mano, se puede volver un poco atrás
	var lapiz:FlxSprite;
	var bobina:FlxSprite;
	var bobina2:FlxSprite;
	var tira:FlxSprite;
	var relojito:flixel.text.FlxText;
	var muerte:Float = 0;
	var vuelve:Float = 0;
	var progreso:Float = 0;
	var girado:Float = 0;
	var ultimo:Int = 0;
	static inline var RETROCESO:Float = 14000;

	public static function resetVariables() {
		characterName = 'bf-dead';
		deathSoundName = 'fnf_loss_sfx';
		loopSoundName = 'gameOver';
		endSoundName = 'gameOverEnd';
	}

	override function create()
	{
		instance = this;
		PlayState.instance.callOnLuas('onGameOverStart', []);

		super.create();
	}

	public function new(x:Float, y:Float, camX:Float, camY:Float)
	{
		super();

		PlayState.instance.setOnLuas('inGameOver', true);

		muerte = Math.max(0, Conductor.songPosition);
		vuelve = Math.max(0, muerte - RETROCESO);
		Conductor.songPosition = 0;

		boyfriend = new Boyfriend(x, y, characterName);
		boyfriend.x += boyfriend.positionArray[0];
		boyfriend.y += boyfriend.positionArray[1];
		add(boyfriend);
		propia = characterName == 'bf-dead';
		if (propia) crearPropia();

		camFollow = new FlxPoint(boyfriend.getGraphicMidpoint().x, boyfriend.getGraphicMidpoint().y);

		FlxG.sound.play(Paths.sound(propia && deathSoundName == 'fnf_loss_sfx' ? 'red/muerte' : deathSoundName));
		if (propia) redui.Pletina.ruido('para', .6);
		Conductor.changeBPM(100);
		// FlxG.camera.followLerp = 1;
		// FlxG.camera.focusOn(FlxPoint.get(FlxG.width / 2, FlxG.height / 2));
		FlxG.camera.scroll.set();
		FlxG.camera.target = null;

		boyfriend.playAnim('firstDeath');

		camFollowPos = new FlxObject(0, 0, 1, 1);
		camFollowPos.setPosition(FlxG.camera.scroll.x + (FlxG.camera.width / 2), FlxG.camera.scroll.y + (FlxG.camera.height / 2));
		add(camFollowPos);
	}

	function crearPropia():Void
	{
		boyfriend.visible = false;
		var cam = PlayState.instance.camOther;
		cam.zoom = 1;

		ojo = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, ClientPrefs.shaders ? FlxColor.WHITE : 0xFF1C0206, false, 'red-derrota' + ClientPrefs.shaders);
		if (ClientPrefs.shaders) ojo.shader = ojoSh = new redui.RedShaders.DerrotaShader();
		add(ojo);

		var pj = PlayState.instance.boyfriend;
		caido = new Character(0, 0, pj.curCharacter, true);
		var pose:String = caido.animOffsets.exists('singDOWNmiss') ? 'singDOWNmiss' : 'singDOWN';
		if (caido.animOffsets.exists(pose)) caido.playAnim(pose, true);
		if (caido.animation.curAnim != null) caido.animation.finish();
		caido.setGraphicSize(0, 430);
		caido.updateHitbox();
		caido.screenCenter();
		caido.y -= 60;
		if (ClientPrefs.shaders) caido.shader = quemaSh = new redui.RedShaders.QuemaShader();
		else caido.color = 0xFFB03038;
		caido.active = false;
		add(caido);

		titulo = redui.RedUI.text(0, 0, redui.Idioma.d('LA CINTA SE HA ATASCADO', 'THE TAPE IS JAMMED'), 96);
		titulo.setBorderStyle(OUTLINE, 0xFF1A0205, 6);
		titulo.screenCenter(X);
		titulo.y = 398;
		titulo.alpha = 0;
		add(titulo);
		FlxTween.tween(titulo, {alpha: 1}, .15, {startDelay: .9});
		titulo.scale.set(2.4, 2.4);
		FlxTween.tween(titulo.scale, {x: 1, y: 1}, .4, {startDelay: .9, ease: FlxEase.expoIn, onComplete: function(_) {
			latido = 1.5;
			cam.shake(.012, .25);
			if (!isEnding) FlxG.sound.play(Paths.sound('red/impact'), .8);
		}});

		aviso = redui.RedUI.text(0, 682, vuelve > 0 ? redui.Idioma.d('< > < >  GIRAR EL LÁPIZ     |     ENTER  DESDE EL PRINCIPIO     |     ESC  SALIR', '< > < >  TURN THE PENCIL     |     ENTER  FROM THE TOP     |     ESC  LEAVE') : redui.Idioma.d('ENTER  OTRA VEZ     |     ESC  SALIR', 'ENTER  AGAIN     |     ESC  LEAVE'), 24, false);
		aviso.screenCenter(X);
		aviso.alpha = 0;
		add(aviso);

		tira = new FlxSprite(0, 560).loadGraphic(Paths.image('cinta/lisa'));
		bobina = new FlxSprite().loadGraphic(Paths.image('cinta/bobina'));
		bobina2 = new FlxSprite().loadGraphic(Paths.image('cinta/bobina'));
		lapiz = new FlxSprite().loadGraphic(Paths.image('cinta/lapiz'));
		relojito = redui.RedUI.text(0, 512, '', 34, true, redui.RedUI.EMBER);
		relojito.setBorderStyle(OUTLINE, 0xFF1A0205, 3);
		tira.origin.set(); tira.scale.set(640 / tira.frameWidth, 46 / tira.frameHeight); tira.x = 320;
		lapiz.origin.set(60, 600); lapiz.scale.set(.42, .42);
		for (b in [bobina, bobina2]) { b.scale.set(.42, .42); b.y = 583 - b.frameHeight / 2; b.antialiasing = ClientPrefs.globalAntialiasing; }
		bobina.x = 320 - bobina.frameWidth / 2; bobina2.x = 960 - bobina2.frameWidth / 2;
		lapiz.antialiasing = bobina.antialiasing;
		for (o in [tira, bobina, bobina2, lapiz, relojito]) { o.visible = vuelve > 0; o.alpha = 0; FlxTween.tween(o, {alpha: 1}, .4, {startDelay: 1.3}); add(o); }

		for (o in [ojo, caido, titulo, aviso, tira, bobina, bobina2, lapiz, relojito]) {
			o.scrollFactor.set();
			o.cameras = [cam];
		}
		actualizarPropia(0);
	}

	function actualizarPropia(elapsed:Float):Void
	{
		reloj += elapsed;
		var f:Float = redui.RedUI.ease(elapsed, isEnding ? 5 : 1.3);
		abre += ((isEnding ? 1.7 : 1) - abre) * redui.RedUI.ease(elapsed, 3.2);
		quema += ((isEnding ? 0 : .46) - quema) * f;
		latido *= Math.exp(-elapsed * 4);
		if (!isEnding && Std.int(reloj / 1.2) != Std.int((reloj - elapsed) / 1.2)) latido = 1;
		if (ojoSh != null) {
			ojoSh.uTime.value = [reloj];
			ojoSh.uAbre.value = [abre];
			ojoSh.uLatido.value = [latido];
			ojoSh.uLuz.value = [luz];
		}
		if (quemaSh != null) {
			quemaSh.uTime.value = [reloj];
			quemaSh.uQuema.value = [quema];
		}
		if (lapiz != null && vuelve > 0) {
			girar(elapsed);
			girado += (progreso * 1440 - girado) * redui.RedUI.ease(elapsed, 10);
			// atascada, la cinta tiembla; al girar cede
			var tira_ = isEnding ? 0 : (1 - progreso) * 2.5;
			bobina.angle = -girado + Math.sin(reloj * 31) * tira_; bobina2.angle = -girado * .9;
			lapiz.angle = 26 + Math.sin(girado * .035) * 24;
			lapiz.setPosition(320 - 60 + Math.cos(girado * .035) * 5, 583 - 600 + Math.sin(girado * .035) * 5);
			tira.y = 560 + Math.sin(reloj * 23) * tira_;
			relojito.text = flixel.util.FlxStringUtil.formatTime(Math.floor((muerte + (vuelve - muerte) * Math.min(1, progreso)) / 1000), false) + '   <<   ' + flixel.util.FlxStringUtil.formatTime(Math.floor(vuelve / 1000), false);
			relojito.x = 640 - relojito.width / 2;
		}
		if (aviso != null && !isEnding && reloj > 1.8) aviso.alpha = .65 + .35 * Math.sin(reloj * 3);
	}

	/** Izquierda y derecha por turnos: media vuelta de lápiz cada vez. **/
	function girar(dt:Float):Void
	{
		if (isEnding || reloj < 1.2) return;
		progreso = Math.max(0, progreso - dt * .07);
		var d = controls.UI_LEFT_P ? -1 : controls.UI_RIGHT_P ? 1 : 0;
		if (d == 0 || d == ultimo) return;
		ultimo = d;
		progreso += .085;
		redui.Pletina.ruido('muesca', .5 + progreso * .4);
		latido = .5;
		if (progreso < 1) return;
		progreso = 1;
		redui.Pletina.ruido('rebobina', .7);
		PlayState.startOnTime = Math.max(1, vuelve);
		endBullshit();
	}

	var isFollowingAlready:Bool = false;
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (propia) actualizarPropia(elapsed);

		PlayState.instance.callOnLuas('onUpdate', [elapsed]);
		if(updateCamera) {
			var lerpVal:Float = CoolUtil.boundTo(elapsed * 0.6, 0, 1);
			camFollowPos.setPosition(FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal), FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal));
		}

		if (controls.ACCEPT)
		{
			endBullshit();
		}

		if (controls.BACK)
		{
			FlxG.sound.music.stop();
			PlayState.deathCounter = 0;
			PlayState.seenCutscene = false;
			PlayState.chartingMode = false;

			WeekData.loadTheFirstEnabledMod();
			if (PlayState.isStoryMode)
				MusicBeatState.switchState(new StoryMenuState());
			else
				MusicBeatState.switchState(new FreeplayState());

			FlxG.sound.playMusic(Paths.music('freakyMenu'));
			PlayState.instance.callOnLuas('onGameOverConfirm', [false]);
		}

		if (boyfriend.animation.curAnim != null && boyfriend.animation.curAnim.name == 'firstDeath')
		{
			if(boyfriend.animation.curAnim.curFrame >= 12 && !isFollowingAlready)
			{
				FlxG.camera.follow(camFollowPos, LOCKON, 1);
				updateCamera = true;
				isFollowingAlready = true;
			}

			if (boyfriend.animation.curAnim.finished && !playingDeathSound)
			{
				if (PlayState.SONG.stage == 'tank')
				{
					playingDeathSound = true;
					coolStartDeath(0.2);
					
					var exclude:Array<Int> = [];
					//if(!ClientPrefs.cursing) exclude = [1, 3, 8, 13, 17, 21];

					FlxG.sound.play(Paths.sound('jeffGameover/jeffGameover-' + FlxG.random.int(1, 25, exclude)), 1, false, null, true, function() {
						if(!isEnding)
						{
							FlxG.sound.music.fadeIn(0.2, 1, 4);
						}
					});
				}
				else
				{
					coolStartDeath();
				}
				boyfriend.startedDeath = true;
			}
		}

		if (FlxG.sound.music.playing)
		{
			Conductor.songPosition = FlxG.sound.music.time;
		}
		PlayState.instance.callOnLuas('onUpdatePost', [elapsed]);
	}

	override function beatHit()
	{
		super.beatHit();

		//FlxG.log.add('beat');
	}

	var isEnding:Bool = false;

	function coolStartDeath(?volume:Float = 1):Void
	{
		FlxG.sound.playMusic(Paths.music(loopSoundName), volume);
	}

	function endBullshit():Void
	{
		if (!isEnding)
		{
			isEnding = true;
			boyfriend.playAnim('deathConfirm', true);
			FlxG.sound.music.stop();
			FlxG.sound.play(Paths.music(endSoundName));
			if (propia) {
				FlxG.sound.play(Paths.sound('red/revive'), .9);
				latido = 2;
				luz = ClientPrefs.flashing ? .55 : .1;
				FlxTween.tween(this, {luz: 0}, .6);
				FlxTween.cancelTweensOf(titulo);
				FlxTween.cancelTweensOf(titulo.scale);
				FlxTween.tween(titulo, {alpha: 0}, .4);
				FlxTween.tween(titulo.scale, {x: 1.5, y: 1.5}, .4, {ease: FlxEase.quadIn});
				aviso.alpha = 0;
			}
			new FlxTimer().start(0.7, function(tmr:FlxTimer)
			{
				if (propia) PlayState.instance.camOther.fade(FlxColor.BLACK, 1.4);
				FlxG.camera.fade(FlxColor.BLACK, propia ? 1.4 : 2, false, function()
				{
					MusicBeatState.resetState();
				});
			});
			PlayState.instance.callOnLuas('onGameOverConfirm', [true]);
		}
	}
}
