package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxColor;

/** El mismo espectro, pero en fila a lo ancho de la pantalla. `y` es la línea de suelo. **/
class SpectrumStrip extends FlxSprite
{
	public var spectrum:MusicSpectrum;
	public var reach:Float = 150;
	public var tint:FlxColor = RedUI.BLOOD;

	public function new(floorY:Float, spectrum:MusicSpectrum)
	{
		super(0, floorY);
		this.spectrum = spectrum;
		loadGraphic(Paths.image('redmenu/bar'));
		antialiasing = ClientPrefs.globalAntialiasing;
		scrollFactor.set();
		origin.set(frameWidth / 2, frameHeight);
	}

	override function draw():Void
	{
		var floorY:Float = y;
		var total:Int = spectrum.bands.length * 2;
		var gap:Float = FlxG.width / total;
		color = tint;
		for (i in 0...total)
		{
			var level:Float = spectrum.bands[i < spectrum.bands.length ? spectrum.bands.length - 1 - i : i - spectrum.bands.length];
			scale.set(gap * 0.6 / frameWidth, (6 + level * reach) / frameHeight);
			setPosition((i + 0.5) * gap - origin.x, floorY - origin.y);
			super.draw();
		}
		setPosition(0, floorY);
	}
}
