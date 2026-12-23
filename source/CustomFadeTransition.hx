package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

/** Transición entre pantallas: dos mandíbulas que se cierran de golpe y se vuelven a abrir. **/
class CustomFadeTransition extends MusicBeatSubstate {
	public static var finishCallback:Void->Void;
	private var leTween:FlxTween = null;
	public static var nextCamera:FlxCamera;

	var viewTop:Float;
	var viewHeight:Float;
	/** 0 = abiertas, 1 = cerradas. **/
	public var closed:Float;
	var topGum:FlxSprite;
	var topTeeth:FlxSprite;
	var bottomGum:FlxSprite;
	var bottomTeeth:FlxSprite;

	public function new(duration:Float, isTransIn:Bool) {
		super();

		// Con la cámara alejada se ve más mundo que la pantalla: hay que cubrirlo todo
		var zoom:Float = CoolUtil.boundTo(FlxG.camera.zoom, 0.05, 1);
		var width:Float = FlxG.width / zoom;
		viewHeight = FlxG.height / zoom;
		viewTop = (FlxG.height - viewHeight) / 2;
		var left:Float = (FlxG.width - width) / 2;

		topTeeth = makeTeeth(left, width, false);
		bottomTeeth = makeTeeth(left, width, true);
		topGum = makeGum(left, width);
		bottomGum = makeGum(left, width);

		if(nextCamera != null) {
			for (spr in [topGum, topTeeth, bottomGum, bottomTeeth])
				spr.cameras = [nextCamera];
		}
		nextCamera = null;

		closed = isTransIn ? 1 : 0;
		placeJaws();
		if(isTransIn) {
			FlxTween.tween(this, {closed: 0}, duration, {
				onComplete: function(twn:FlxTween) {
					close();
				},
			ease: FlxEase.cubeInOut});
		} else {
			// el chasquido del audio cae a los 0.55 s, justo al cerrarse
			FlxG.sound.play(Paths.sound('red/bite'), 0.55);
			leTween = FlxTween.tween(this, {closed: 1}, duration, {
				onComplete: function(twn:FlxTween) {
					if(finishCallback != null) {
						finishCallback();
					}
				},
			ease: FlxEase.quartIn});
		}
	}

	function makeTeeth(left:Float, width:Float, flip:Bool):FlxSprite {
		var spr:FlxSprite = redui.RedUI.image('teeth');
		spr.setGraphicSize(Std.int(width) + 4, Std.int(viewHeight * 0.26));
		spr.updateHitbox();
		spr.x = left - 2;
		spr.flipY = flip;
		add(spr);
		return spr;
	}

	function makeGum(left:Float, width:Float):FlxSprite {
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spr.color = 0xFF080204; // el mismo negro de los dientes, para que no se note la unión
		spr.setGraphicSize(Std.int(width) + 4, Std.int(viewHeight));
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.x = left - 2;
		add(spr);
		return spr;
	}

	function placeJaws() {
		// Cerradas, cada encía llega justo al centro y los dientes quedan tapados por la otra
		var travel:Float = viewHeight / 2 + topTeeth.height;
		var topEdge:Float = viewTop - topTeeth.height + travel * closed;
		var bottomEdge:Float = viewTop + viewHeight + bottomTeeth.height - travel * closed;
		topGum.y = topEdge - topGum.height + 1;
		topTeeth.y = topEdge;
		bottomGum.y = bottomEdge - 1;
		bottomTeeth.y = bottomEdge - bottomTeeth.height;
	}

	override function update(elapsed:Float) {
		super.update(elapsed);
		placeJaws();
	}

	override function destroy() {
		if(leTween != null) {
			finishCallback();
			leTween.cancel();
		}
		super.destroy();
	}
}
