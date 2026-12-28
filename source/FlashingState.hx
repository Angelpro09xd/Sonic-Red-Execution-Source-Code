package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.effects.FlxFlicker;
import lime.app.Application;
import flixel.addons.transition.FlxTransitionableState;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

class FlashingState extends MusicBeatState
{
	public static var leftState:Bool = false;

	var warnText:FlxText;
	override function create()
	{
		super.create();

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFF7A0A12;
		bg.screenCenter();
		add(bg);

		var titulo:FlxText = redui.RedUI.text(0, 190, redui.Idioma.d('ANTES DE METER LA CINTA', 'BEFORE THE TAPE GOES IN'), 64);
		titulo.screenCenter(X);
		add(titulo);
		warnText = redui.RedUI.text(0, 300, redui.Idioma.d(
			'Este juego tiene luces que parpadean, sustos y sangre.\nSi eres sensible a los destellos, puedes quitarlos en Opciones.\n\nENTER PARA EMPEZAR',
			'This game has flashing lights, scares and blood.\nIf you are sensitive to flashes, you can turn them off in Options.\n\nPRESS ENTER TO BEGIN'), 36, false);
		warnText.alignment = CENTER;
		warnText.screenCenter(X);
		add(warnText);
	}

	override function update(elapsed:Float)
	{
		if(!leftState) {
			var back:Bool = controls.BACK;
			if (controls.ACCEPT || back) {
				leftState = true;
				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;
				if(!back) {
					ClientPrefs.flashing = true;
					ClientPrefs.saveSettings();
					FlxG.sound.play(Paths.sound('red/confirm'));
					FlxFlicker.flicker(warnText, 1, 0.1, false, true, function(flk:FlxFlicker) {
						new FlxTimer().start(0.5, function (tmr:FlxTimer) {
							MusicBeatState.switchState(new TitleState());
						});
					});
				} else {
					FlxG.sound.play(Paths.sound('red/cancel'));
					FlxTween.tween(warnText, {alpha: 0}, 1, {
						onComplete: function (twn:FlxTween) {
							MusicBeatState.switchState(new TitleState());
						}
					});
				}
			}
		}
		super.update(elapsed);
	}
}
