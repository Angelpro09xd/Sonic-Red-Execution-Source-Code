import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.group.FlxSpriteGroup;
import flixel.util.FlxColor;
import flixel.text.FlxText;

using StringTools;

class Achievements {
	public static var achievementsStuff:Array<Dynamic> = [ //Name, Description, Achievement save tag, Hidden achievement, Nombre, Descripción
		["Night Shift", "Play on a Friday night.", 'friday_night_play', true, "Turno de noche", "Juega un viernes por la noche."],
		["Week 1", "Beat week 1 with no misses.", 'week1_nomiss', true, "Semana 1", "Acaba la semana 1 sin fallos."],
		["Week 2", "Beat week 2 with no misses.", 'week2_nomiss', true, "Semana 2", "Acaba la semana 2 sin fallos."],
		["Week 3", "Beat week 3 with no misses.", 'week3_nomiss', true, "Semana 3", "Acaba la semana 3 sin fallos."],
		["Week 4", "Beat week 4 with no misses.", 'week4_nomiss', true, "Semana 4", "Acaba la semana 4 sin fallos."],
		["Week 5", "Beat week 5 with no misses.", 'week5_nomiss', true, "Semana 5", "Acaba la semana 5 sin fallos."],
		["Week 6", "Beat week 6 with no misses.", 'week6_nomiss', true, "Semana 6", "Acaba la semana 6 sin fallos."],
		["Week 7", "Beat week 7 with no misses.", 'week7_nomiss', true, "Semana 7", "Acaba la semana 7 sin fallos."],
		["Unlistenable", "Finish a song with a rating below 20%.", 'ur_bad', false, "Inaudible", "Acaba una canción por debajo del 20%."],
		["Clean Take", "Finish a song with a rating of 100%.", 'ur_good', false, "Toma limpia", "Acaba una canción con el 100%."],
		["Roadkill", "Watch the henchmen fall over 100 times.", 'roadkill_enthusiast', true, "Atropello", "Mira caer a los esbirros más de 100 veces."],
		["Out of Breath", "Hold a note for 10 seconds.", 'oversinging', false, "Sin aliento", "Aguanta una nota 10 segundos."],
		["Never Still", "Finish a song without standing still.", 'hype', false, "Ni un respiro", "Acaba una canción sin quedarte quieto."],
		["Two Fingers", "Finish a song pressing only two keys.", 'two_keys', false, "Dos dedos", "Acaba una canción con solo dos teclas."],
		["Worn Tape", "Play with everything on minimum.", 'toastie', false, "Cinta gastada", "Juega con todo al mínimo."],
		["Debugger", "Beat the \"Test\" stage from the chart editor.", 'debugger', true, "Depurador", "Supera la canción «Test» desde el editor."]
	];

	public static function nombre(id:Int):String return redui.Idioma.d(achievementsStuff[id][4], achievementsStuff[id][0]);
	public static function descripcion(id:Int):String return redui.Idioma.d(achievementsStuff[id][5], achievementsStuff[id][1]);	public static var achievementsMap:Map<String, Bool> = new Map<String, Bool>();

	public static var henchmenDeath:Int = 0;
	public static function unlockAchievement(name:String):Void {
		FlxG.log.add('Completed achievement "' + name +'"');
		achievementsMap.set(name, true);
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
	}

	public static function isAchievementUnlocked(name:String) {
		if(achievementsMap.exists(name) && achievementsMap.get(name)) {
			return true;
		}
		return false;
	}

	public static function getAchievementIndex(name:String) {
		for (i in 0...achievementsStuff.length) {
			if(achievementsStuff[i][2] == name) {
				return i;
			}
		}
		return -1;
	}

	public static function loadAchievements():Void {
		if(FlxG.save.data != null) {
			if(FlxG.save.data.achievementsMap != null) {
				achievementsMap = FlxG.save.data.achievementsMap;
			}
			if(henchmenDeath == 0 && FlxG.save.data.henchmenDeath != null) {
				henchmenDeath = FlxG.save.data.henchmenDeath;
			}
		}
	}
}

class AttachedAchievement extends FlxSprite {
	public var sprTracker:FlxSprite;
	private var tag:String;
	public function new(x:Float = 0, y:Float = 0, name:String) {
		super(x, y);

		changeAchievement(name);
		antialiasing = ClientPrefs.globalAntialiasing;
	}

	public function changeAchievement(tag:String) {
		this.tag = tag;
		reloadAchievementImage();
	}

	public function reloadAchievementImage() {
		if(Achievements.isAchievementUnlocked(tag)) {
			loadGraphic(Paths.image('achievements/' + tag));
		} else {
			loadGraphic(Paths.image('achievements/lockedachievement'));
		}
		scale.set(0.7, 0.7);
		updateHitbox();
	}

	override function update(elapsed:Float) {
		if (sprTracker != null)
			setPosition(sprTracker.x - 130, sprTracker.y + 25);

		super.update(elapsed);
	}
}

class AchievementObject extends FlxSpriteGroup {
	public var onFinish:Void->Void = null;
	var alphaTween:FlxTween;
	var bobina:FlxSprite;

	override function update(elapsed:Float) {
		super.update(elapsed);
		bobina.angle -= elapsed * 70;
	}

	public function new(name:String, ?camera:FlxCamera = null)
	{
		super(x, y);
		ClientPrefs.saveSettings();

		var id:Int = Achievements.getAchievementIndex(name);
		// la etiqueta de una cinta: bobina, título y qué has hecho
		var fondo:FlxSprite = new FlxSprite(44, 40).makeGraphic(470, 116, 0xF2120204);
		var filo:FlxSprite = new FlxSprite(44, 40).makeGraphic(470, 4, redui.RedUI.BLOOD);
		bobina = new FlxSprite().loadGraphic(Paths.image('cinta/bobina'));
		bobina.setGraphicSize(92);
		bobina.updateHitbox();
		bobina.setPosition(56, 40 + (120 - bobina.height) / 2);
		bobina.antialiasing = ClientPrefs.globalAntialiasing;
		var titulo:FlxText = redui.RedUI.text(164, 54, Achievements.nombre(id), 36);
		var texto:FlxText = redui.RedUI.text(164, 104, Achievements.descripcion(id), 23, false);
		var piezas:Array<FlxSprite> = [fondo, filo, bobina, titulo, texto];
		for (p in piezas) { p.scrollFactor.set(); add(p); }

		var cam:Array<FlxCamera> = FlxCamera.defaultCameras;
		if(camera != null) {
			cam = [camera];
		}
		alpha = 0;
		for (p in piezas) p.cameras = cam;
		alphaTween = FlxTween.tween(this, {alpha: 1}, 0.5, {onComplete: function (twn:FlxTween) {
			alphaTween = FlxTween.tween(this, {alpha: 0}, 0.5, {
				startDelay: 2.5,
				onComplete: function(twn:FlxTween) {
					alphaTween = null;
					remove(this);
					if(onFinish != null) onFinish();
				}
			});
		}});
	}

	override function destroy() {
		if(alphaTween != null) {
			alphaTween.cancel();
		}
		super.destroy();
	}
}