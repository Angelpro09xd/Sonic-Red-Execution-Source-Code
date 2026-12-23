package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;

/** Marco de los menús: viñeta y dos filas de dientes que muerden con cada golpe. **/
class JawFrame extends FlxGroup
{
	/** Cuánto asoma cada fila, en píxeles. **/
	public var showTop:Float;
	public var showBottom:Float;

	var spectrum:MusicSpectrum;
	var top:Array<FlxSprite> = [];
	var bottom:Array<FlxSprite> = [];

	public function new(spectrum:MusicSpectrum, showTop:Float = 78, showBottom:Float = 104)
	{
		super();
		this.spectrum = spectrum;
		this.showTop = showTop;
		this.showBottom = showBottom;

		add(RedUI.image('vignette'));
		for (i in 0...2)
		{
			var up:FlxSprite = RedUI.image('teeth', i * 1280);
			up.velocity.x = -14;
			top.push(up);
			add(up);

			var down:FlxSprite = RedUI.image('teeth', i * 1280);
			down.flipY = true;
			down.velocity.x = -22;
			bottom.push(down);
			add(down);
		}
		place();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		place();
	}

	function place():Void
	{
		var bite:Float = spectrum.pulse * 9;
		for (row in [top, bottom])
			for (spr in row)
				if (spr.x <= -spr.width)
					spr.x += spr.width * 2;
		for (spr in top)
			spr.y = showTop - spr.height + bite;
		for (spr in bottom)
			spr.y = FlxG.height - showBottom - bite;
	}
}
