package redui;

import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Lista de opciones inclinada, como las tarjetas de título de Sonic.
 * La opción elegida va sobre una losa roja desgarrada.
 **/
class RedMenuList extends FlxGroup
{
	public var x:Float;
	public var y:Float;
	public var spacing:Float;
	/** Píxeles que se desplaza cada fila hacia la izquierda, siguiendo la inclinación del panel. **/
	public var slant:Float = 16;
	/** Si es true, la lista se desplaza y la opción elegida queda fija en `y`. **/
	public var scrolling:Bool;
	/** Ancho máximo de un texto; los más largos se encogen. **/
	public var maxWidth:Float = 470;
	public var tint:FlxColor = RedUI.BLOOD;
	public var selected(default, null):Int = 0;
	public var labels(default, null):Array<FlxText> = [];

	var slab:FlxSprite;
	var position:Float = 0;
	var intro:Array<Float> = [];
	var grow:Array<Float> = [];
	var leaving:Bool = false;
	var blink:Float = 0;

	public function new(x:Float, y:Float, options:Array<String>, size:Int = 60, spacing:Float = 80, scrolling:Bool = false)
	{
		super();
		this.x = x;
		this.y = y;
		this.spacing = spacing;
		this.scrolling = scrolling;

		slab = RedUI.image('slab');
		slab.origin.set(0, slab.frameHeight / 2);
		add(slab);

		for (i in 0...options.length)
		{
			var label:FlxText = RedUI.text(0, 0, options[i].toUpperCase(), size);
			label.updateHitbox();
			label.origin.set(0, label.frameHeight / 2);
			labels.push(label);
			intro.push(-420 - Math.min(i, 8) * 110);
			grow.push(0);
			add(label);
		}
		place(0);
	}

	public function select(index:Int, instant:Bool = false):Void
	{
		selected = index;
		if (instant)
		{
			position = index;
			place(0);
		}
	}

	/** Las demás opciones salen de pantalla y la elegida parpadea. **/
	public function confirm():Void
	{
		leaving = true;
		blink = ClientPrefs.flashing ? 1 : 0;
	}

	public function labelOf(index:Int):FlxText
		return labels[index];

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		place(elapsed);
	}

	function place(elapsed:Float):Void
	{
		if (labels.length < 1)
		{
			slab.visible = false;
			return;
		}

		position += (selected - position) * RedUI.ease(elapsed, 16);
		if (blink > 0)
			blink -= elapsed;

		for (i in 0...labels.length)
		{
			var label:FlxText = labels[i];
			var chosen:Bool = i == selected;
			grow[i] += ((chosen ? 1 : 0) - grow[i]) * RedUI.ease(elapsed, 14);
			intro[i] += ((leaving && !chosen ? -900 : 0) - intro[i]) * RedUI.ease(elapsed, leaving ? 7 : 9);

			var row:Float = scrolling ? i - position : i;
			label.visible = Math.abs(row) < 6 || !scrolling;
			var fit:Float = Math.min(1, maxWidth / label.frameWidth);
			var size:Float = fit * (0.76 + 0.24 * grow[i]);
			label.scale.set(size, size);
			label.setPosition(x - row * slant + grow[i] * 30 + intro[i], y + row * spacing - label.frameHeight / 2);
			var far:Float = scrolling ? Math.max(0, 1 - Math.abs(row) * 0.2) : 1;
			label.alpha = (0.62 + 0.38 * grow[i]) * far;
		}

		var chosen:FlxText = labels[selected];
		var row:Float = scrolling ? 0 : position;
		slab.setPosition(x - row * slant - 34 + intro[selected], y + row * spacing - slab.frameHeight / 2);
		// el ancho persigue al del texto para que la losa se estire al cambiar
		var wide:Float = (Math.min(maxWidth, chosen.frameWidth) + 165) / slab.frameWidth;
		slab.scale.x += (wide - slab.scale.x) * (elapsed <= 0 ? 1 : RedUI.ease(elapsed, 16));
		slab.scale.y = spacing * 0.98 / slab.frameHeight;
		slab.color = blink > 0 && Std.int(blink * 16) % 2 == 0 ? RedUI.DEEP : tint;
	}
}
