package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;

/** Ring Hill en capas, con niebla y brasas que reaccionan a la música. **/
class RedBackdrop extends FlxGroup
{
	/** Hacia dónde "mira" la escena, de -1 a 1; cada capa se mueve según su profundidad. **/
	public var lookX:Float = 0;
	public var lookY:Float = 0;

	static var actual:RedBackdrop = null;

	var spectrum:MusicSpectrum;
	var fuego:RedShaders.FuegoShader = null;
	var golpe:Float = 0;
	var layers:Array<{spr:FlxSprite, x:Float, y:Float, depth:Float}> = [];
	var fog:Array<FlxSprite> = [];
	var embers:Array<{spr:FlxSprite, speed:Float, phase:Float}> = [];
	var sky:FlxSprite;
	var curX:Float = 0;
	var curY:Float = 0;
	var time:Float = 0;

	public function new(spectrum:MusicSpectrum)
	{
		super();
		this.spectrum = spectrum;

		sky = layer('sky', 8);
		if (!ClientPrefs.lowQuality)
			addFog(190, 0.5, 26);
		layer('trees', 20);
		layer('ground', 32);

		actual = this;
		if (ClientPrefs.shaders)
		{
			fuego = new RedShaders.FuegoShader();
			var llamas:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFFFFFF, false, 'red-fuego');
			llamas.scrollFactor.set();
			llamas.shader = fuego;
			quemar();
			add(llamas);
		}

		if (!ClientPrefs.lowQuality)
		{
			addFog(330, 0.38, -44);
			for (i in 0...30)
			{
				var spr:FlxSprite = RedUI.image('ember');
				spr.blend = ADD;
				spr.color = i % 3 == 0 ? 0xFFFF8A4A : RedUI.EMBER;
				var size:Float = FlxG.random.float(0.18, 0.6);
				spr.scale.set(size, size);
				spr.setPosition(FlxG.random.float(0, FlxG.width), FlxG.random.float(0, FlxG.height));
				embers.push({spr: spr, speed: FlxG.random.float(25, 85), phase: FlxG.random.float(0, 6)});
				add(spr);
			}
		}
	}

	/** Onda de fuego por todo el menú al confirmar. **/
	public static function estalla():Void
	{
		if (actual != null) actual.golpe = 1;
	}

	override function destroy():Void
	{
		if (actual == this) actual = null;
		super.destroy();
	}

	function quemar():Void
	{
		fuego.uTime.value = [time];
		fuego.uBass.value = [spectrum.bass];
		fuego.uPulse.value = [spectrum.pulse];
		fuego.uGolpe.value = [golpe];
	}

	/** Capa del primer plano; se añade aparte para que quede por delante del contenido. **/
	public function foreground(name:String, depth:Float):FlxSprite
	{
		var spr:FlxSprite = layer(name, depth, false);
		return spr;
	}

	function layer(name:String, depth:Float, addIt:Bool = true):FlxSprite
	{
		var spr:FlxSprite = RedUI.image(name);
		layers.push({
			spr: spr,
			x: (FlxG.width - spr.width) / 2,
			y: (FlxG.height - spr.height) / 2,
			depth: depth
		});
		if (addIt)
			add(spr);
		return spr;
	}

	function addFog(y:Float, alpha:Float, speed:Float):Void
	{
		for (i in 0...2)
		{
			var spr:FlxSprite = RedUI.image('fog', 0, y);
			spr.setGraphicSize(1600, 460);
			spr.updateHitbox();
			spr.x = i * spr.width;
			spr.color = 0xFF9C0D14;
			spr.alpha = alpha;
			spr.velocity.x = speed;
			fog.push(spr);
			add(spr);
		}
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		time += elapsed;
		golpe = Math.max(0, golpe - elapsed * 1.5);
		if (fuego != null) quemar();

		curX += (lookX - curX) * RedUI.ease(elapsed, 4);
		curY += (lookY - curY) * RedUI.ease(elapsed, 4);
		var driftX:Float = curX + Math.sin(time * 0.35) * 0.25;
		var driftY:Float = curY + Math.cos(time * 0.28) * 0.2;
		for (l in layers)
			l.spr.setPosition(l.x - driftX * l.depth, l.y - driftY * l.depth * 0.6);

		// el cielo late con los graves
		var light:Int = Std.int(150 + 105 * spectrum.bass);
		sky.color = (0xFF << 24) | (light << 16) | (light << 8) | light;

		for (spr in fog)
		{
			if (spr.velocity.x > 0 && spr.x >= spr.width)
				spr.x -= spr.width * 2;
			else if (spr.velocity.x < 0 && spr.x <= -spr.width)
				spr.x += spr.width * 2;
		}

		for (e in embers)
		{
			e.spr.y -= e.speed * (1 + spectrum.pulse * 3) * elapsed;
			e.spr.x += Math.sin(time * 1.4 + e.phase) * 22 * elapsed;
			e.spr.alpha = 0.55 + 0.45 * Math.sin(time * 3 + e.phase);
			if (e.spr.y < -30)
				e.spr.setPosition(FlxG.random.float(0, FlxG.width), FlxG.height + 20);
		}
	}
}
