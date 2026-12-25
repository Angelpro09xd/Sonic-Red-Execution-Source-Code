package redui;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxTileFrames;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
import openfl.geom.ColorTransform;

/** Una imagen cortada en rebanadas que se dobla sobre cualquier superficie: `sitio(u, v, p)` dice dónde cae cada punto. **/
class Tira extends FlxSprite
{
	static var cortes:Map<String, Array<FlxFrame>> = new Map();

	public var sitio:(Float, Float, FlxPoint)->Void;
	public var luz:Float->Float;
	var trozos:Array<FlxFrame> = [];
	var n:Int;
	var m:FlxMatrix = new FlxMatrix();
	var ct:ColorTransform = new ColorTransform();
	var a:FlxPoint = new FlxPoint();
	var b:FlxPoint = new FlxPoint();
	var c:FlxPoint = new FlxPoint();
	var puesta:String = null;

	public function new(img:String, n:Int)
	{
		super();
		this.n = n;
		antialiasing = ClientPrefs.globalAntialiasing;
		pon(img);
	}

	public function pon(img:String):Void
	{
		if (img == puesta) return;
		puesta = img;
		loadGraphic(Paths.image(img));
		var w = Std.int(graphic.width / n);
		trozos = FlxTileFrames.fromGraphic(graphic, FlxPoint.get(w, graphic.height)).frames;
	}

	override function draw():Void
	{
		if (!visible || alpha <= 0 || sitio == null) return;
		for (cam in cameras) {
			if (!cam.visible || !cam.exists) continue;
			for (i in 0...n) {
				var f = trozos[i];
				var u = i / n;
				sitio(u, 0, a); sitio(u + 1 / n, 0, b); sitio(u, 1, c);
				if (Math.max(a.x, b.x) < -80 || Math.min(a.x, b.x) > cam.width + 80) continue;
				var w = f.frame.width; var h = f.frame.height;
				m.setTo((b.x - a.x) / w * 1.012, (b.y - a.y) / w, (c.x - a.x) / h, (c.y - a.y) / h, a.x, a.y);
				var l = luz == null ? 1. : luz(u);
				ct.redMultiplier = l * color.redFloat; ct.greenMultiplier = l * color.greenFloat; ct.blueMultiplier = l * color.blueFloat;
				ct.alphaMultiplier = alpha;
				cam.drawPixels(f, null, m, ct, blend, antialiasing);
			}
		}
	}
}
