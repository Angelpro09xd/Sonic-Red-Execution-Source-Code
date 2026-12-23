package redui;

import flixel.FlxSprite;
import flixel.util.FlxColor;

/**
 * El anillo rojo con el espectro de la canción saliendo de su borde.
 * `x` e `y` son el CENTRO del anillo; `diameter` es su tamaño en píxeles.
 **/
class RingVisualizer extends FlxSprite
{
	static inline var ART:Float = 560;

	public var spectrum:MusicSpectrum;
	public var diameter:Float;
	/** Largo máximo de las barras. **/
	public var reach:Float = 120;
	public var tint:FlxColor = RedUI.BLOOD;
	public var centerX:Float;
	public var centerY:Float;

	var bar:FlxSprite;
	var glow:FlxSprite;

	public function new(centerX:Float, centerY:Float, diameter:Float, spectrum:MusicSpectrum)
	{
		super();
		this.centerX = centerX;
		this.centerY = centerY;
		this.diameter = diameter;
		this.spectrum = spectrum;

		loadGraphic(Paths.image('redmenu/ring'));
		antialiasing = ClientPrefs.globalAntialiasing;
		scrollFactor.set();

		glow = RedUI.image('glow');
		glow.blend = ADD;
		bar = RedUI.image('bar');
		bar.origin.set(bar.frameWidth / 2, bar.frameHeight);
	}

	override function draw():Void
	{
		if (alpha <= 0)
			return;

		var size:Float = diameter * (1 + spectrum.pulse * 0.025);
		var radius:Float = size * 0.475;

		glow.color = tint;
		glow.alpha = alpha * (0.32 + spectrum.bass * 0.4);
		glow.scale.set(size * 1.95 / glow.frameWidth, size * 1.95 / glow.frameHeight);
		glow.setPosition(centerX - glow.frameWidth / 2, centerY - glow.frameHeight / 2);
		glow.draw();

		// espectro en espejo: los graves abajo, los agudos arriba
		var bands:Array<Float> = spectrum.bands;
		var total:Int = bands.length * 2;
		bar.alpha = alpha;
		var width:Float = Math.PI * 2 * radius / total * 0.62 / bar.frameWidth;
		for (i in 0...total)
		{
			var level:Float = bands[i < bands.length ? i : total - 1 - i];
			var turn:Float = Math.PI / 2 + (i + 0.5) / total * Math.PI * 2;
			bar.setPosition(centerX + Math.cos(turn) * radius - bar.origin.x, centerY + Math.sin(turn) * radius - bar.origin.y);
			bar.angle = turn * 180 / Math.PI + 90;
			bar.scale.set(width, (8 + level * reach) / bar.frameHeight);
			bar.color = FlxColor.interpolate(tint, FlxColor.WHITE, Math.max(0, level - 0.6) * 1.1);
			bar.draw();
		}

		scale.set(size / ART, size / ART);
		setPosition(centerX - frameWidth / 2, centerY - frameHeight / 2);
		super.draw();
	}

	override function destroy():Void
	{
		if (bar != null) bar.destroy();
		if (glow != null) glow.destroy();
		bar = null;
		glow = null;
		spectrum = null;
		super.destroy();
	}
}
