package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import openfl.media.Sound;

/** Paleta, tipografía y música compartidas por todos los menús de Sonic Red Execution. **/
@:access(flixel.system.FlxSound._sound)
class RedUI
{
	public static inline var BLOOD:FlxColor = 0xFFC8101A;
	public static inline var DEEP:FlxColor = 0xFF3A0407;
	public static inline var EMBER:FlxColor = 0xFFFF3B2E;
	public static inline var BONE:FlxColor = 0xFFF1E6DA;
	public static inline var INK:FlxColor = 0xFF070204;

	/** Color por defecto del editor de semanas; las canciones que lo tengan usan el rojo del mod. **/
	static inline var EDITOR_DEFAULT:Int = 0xFF9271FD;

	/** Tempo medido de cada tema del menú, para que `beatHit` caiga donde toca. **/
	static var musicBPM:Map<String, Float> = ['freakyMenu1' => 180, 'freakyMenu2' => 162];

	static var menuSound:Sound = null;
	static var menuTrack:String = '';

	public static function image(name:String, x:Float = 0, y:Float = 0):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('redmenu/' + name));
		spr.antialiasing = ClientPrefs.globalAntialiasing;
		spr.scrollFactor.set();
		return spr;
	}

	/** Texto con la tipografía del mod. `heavy` para títulos, normal para etiquetas. **/
	public static function text(x:Float, y:Float, str:String, size:Int, heavy:Bool = true, color:FlxColor = BONE):FlxText
	{
		var txt:FlxText = new FlxText(x, y, 0, str, size);
		txt.setFormat(Paths.font(heavy ? 'BarlowCondensed-BlackItalic.ttf' : 'BarlowCondensed-SemiBoldItalic.ttf'), size, color, LEFT);
		txt.antialiasing = ClientPrefs.globalAntialiasing;
		txt.scrollFactor.set();
		return txt;
	}

	public static function songColor(color:Int):FlxColor
		return (color | 0xFF000000) == EDITOR_DEFAULT ? BLOOD : (color | 0xFF000000);

	/** Factor de interpolación independiente de los FPS. **/
	public static inline function ease(elapsed:Float, speed:Float):Float
		return 1 - Math.exp(-elapsed * speed);

	/** Pone un tema de menú. Si ya está sonando, no lo reinicia. **/
	public static function playMusic(track:String, volume:Float = 0.7):Void
	{
		var music = FlxG.sound.music;
		if (music == null || !music.playing || menuTrack != track || menuSound == null || music._sound != menuSound)
		{
			FreeplayState.destroyFreeplayVocals();
			menuSound = Paths.music(track);
			menuTrack = track;
			FlxG.sound.playMusic(menuSound, volume);
		}
		if (musicBPM.exists(track))
			Conductor.changeBPM(musicBPM.get(track));
	}
}
