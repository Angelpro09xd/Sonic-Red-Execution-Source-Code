package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

/** Transición entre pantallas: tiras de cinta que cruzan de lado a lado, tapan la imagen y se van por donde vinieron. **/
class CustomFadeTransition extends MusicBeatSubstate {
	public static var finishCallback:Void->Void;
	private var leTween:FlxTween = null;
	public static var nextCamera:FlxCamera;

	static inline var TIRAS:Int = 7;
	/** 0 = fuera, 1 = todo tapado. **/
	public var closed:Float;
	var tiras:Array<FlxSprite> = [];
	var izquierda:Float;
	var ancho:Float;
	var entra:Bool;

	public function new(duration:Float, isTransIn:Bool) {
		super();

		// Con la cámara alejada se ve más mundo que la pantalla: hay que cubrirlo todo
		var zoom:Float = CoolUtil.boundTo(FlxG.camera.zoom, 0.05, 1);
		ancho = FlxG.width / zoom;
		var alto:Float = FlxG.height / zoom;
		izquierda = (FlxG.width - ancho) / 2;
		entra = isTransIn;
		for (i in 0...TIRAS) {
			var t = new FlxSprite().loadGraphic(Paths.image('cinta/lisa'));
			t.antialiasing = ClientPrefs.globalAntialiasing;
			t.setGraphicSize(Std.int(ancho * 1.06), Std.int(alto / TIRAS + 8));
			t.updateHitbox();
			t.scrollFactor.set();
			t.y = (FlxG.height - alto) / 2 + i * alto / TIRAS - 4;
			t.color = i % 2 == 0 ? 0xFFFFFFFF : 0xFFC8A8A8;
			if (nextCamera != null) t.cameras = [nextCamera];
			tiras.push(t); add(t);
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
			FlxG.sound.play(Paths.sound('cinta/arranca'), 0.4);
			leTween = FlxTween.tween(this, {closed: 1}, duration, {
				onComplete: function(twn:FlxTween) {
					if(finishCallback != null) {
						finishCallback();
					}
				},
			ease: FlxEase.quartIn});
		}
	}

	function placeJaws() {
		for (i in 0...TIRAS) {
			// cada tira va un poco detrás de la anterior
			var k:Float = CoolUtil.boundTo(closed * 1.5 - i / TIRAS * .5, 0, 1);
			var lado = (i % 2 == 0) == entra ? 1 : -1;
			tiras[i].x = izquierda - ancho * .03 + (1 - k) * ancho * 1.08 * lado;
		}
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
