package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import redui.RedShaders;

/** HUD de las canciones: barra de plasma, destellos de nota, rachas, fallos y latido con poca vida. **/
class BattleHud extends FlxGroup
{
	static var COLORES:Array<FlxColor> = [0xFFD85BFF, 0xFF27D9FF, 0xFF3DFF5A, 0xFFFF4A4A];

	/** Va aparte para poder colocarla por debajo de los iconos. Es null si los shaders están apagados. **/
	public var barra:FlxSprite = null;

	/** La vida es cinta: lo que pierde un carrete se lo enrolla el otro. **/
	public var carretes:FlxGroup = new FlxGroup();
	var rollos:Array<FlxSprite> = [];
	var ejes:Array<FlxSprite> = [];
	var vidaVista:Float = 1;
	var tiron:Float = 0;

	var game:PlayState;
	var vida:VidaShader;
	var borde:FlxSprite;
	var racha:FlxText;
	var brillos:Array<FlxSprite> = [];
	var siguiente:Int = 0;
	var tiempo:Float = 0;
	var pulso:Float = 0;
	var dolor:Float = 0;
	var peligro:Float = 0;
	var ultimaRacha:Int = 0;

	public function new(game:PlayState)
	{
		super();
		this.game = game;

		if (ClientPrefs.shaders)
		{
			vida = new VidaShader();
			barra = new FlxSprite().makeGraphic(660, 44, FlxColor.WHITE, false, 'redhud-barra');
			barra.scrollFactor.set();
			barra.shader = vida;
			barra.cameras = [game.camHUD];
		}
		for (n in ['rollo', 'carrete']) for (i in 0...2) {
			var s = new FlxSprite().loadGraphic(Paths.image('cinta/' + n));
			s.antialiasing = ClientPrefs.globalAntialiasing; s.scrollFactor.set(); s.cameras = [game.camHUD];
			(n == 'rollo' ? rollos : ejes).push(s); carretes.add(s);
		}
		colores();

		borde = RedUI.image('sangre');
		borde.setGraphicSize(FlxG.width, FlxG.height);
		borde.updateHitbox();
		borde.alpha = 0;
		add(borde);

		if (!ClientPrefs.lowQuality)
			for (i in 0...10)
			{
				var b:FlxSprite = RedUI.image('glow');
				b.blend = ADD;
				b.alpha = 0;
				brillos.push(b);
				add(b);
			}

		racha = RedUI.text(0, 0, '', 84, true, RedUI.BONE);
		racha.setBorderStyle(OUTLINE, 0xFF1A0205, 4);
		racha.alpha = 0;
		add(racha);

		cameras = [game.camHUD];
	}

	public function colores():Void
	{
		var r = game.dad.healthColorArray;
		var j = game.boyfriend.healthColorArray;
		if (rollos.length > 1) { rollos[0].color = FlxColor.fromRGB(r[0], r[1], r[2]); rollos[1].color = FlxColor.fromRGB(j[0], j[1], j[2]); }
		if (vida == null) return;
		vida.uRival.value = [r[0] / 255, r[1] / 255, r[2] / 255];
		vida.uJugador.value = [j[0] / 255, j[1] / 255, j[2] / 255];
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		tiempo += elapsed;
		pulso *= Math.exp(-elapsed * 6);
		dolor *= Math.exp(-elapsed * 5);
		var meta:Float = game.health < .4 && !game.cpuControlled ? 1 - game.health / .4 * .6 : 0;
		peligro += (meta - peligro) * RedUI.ease(elapsed, 5);

		if (barra != null)
		{
			// la barra original no se dibuja, pero sigue mandando: los scripts pueden moverla u ocultarla
			var h = game.healthBar;
			h.update(elapsed);
			barra.setPosition(h.x + h.width / 2 - 330, h.y + h.height / 2 - 22);
			barra.visible = h.visible;
			barra.flipX = game.jugadorIzquierda;
			vida.uTime.value = [tiempo % 600];
			vida.uSplit.value = [1 - h.percent / 100];
			vida.uBeat.value = [pulso];
			vida.uDanger.value = [peligro * (.5 + .5 * pulso)];
			vida.uAlpha.value = [h.alpha];
		}

		var o = game.healthBar;
		var antes = vidaVista;
		vidaVista += (Math.max(0, Math.min(2, game.health)) / 2 - vidaVista) * RedUI.ease(elapsed, 9);
		tiron += ((vidaVista - antes) / Math.max(elapsed, .001) - tiron) * RedUI.ease(elapsed, 12);
		var corre = game.startingSong || game.paused ? 0 : 70;
		for (i in 0...2) {
			var q = i == 0 ? 1 - vidaVista : vidaVista;
			var r = Math.sqrt(24 * 24 + q * (52 * 52 - 24 * 24)) * (1 + pulso * .04);
			var lado = (i == 0) != game.jugadorIzquierda ? -1 : 1;
			var x = o.x + o.width / 2 + lado * (o.width / 2 + 34); var y = o.y + o.height / 2;
			var s = rollos[i]; s.scale.set(r / 148, r / 148); s.setPosition(x - s.frameWidth / 2, y - s.frameHeight / 2);
			var e = ejes[i]; e.scale.set(.34, .34); e.setPosition(x - e.frameWidth / 2, y - e.frameHeight / 2);
			s.angle += (corre + tiron * 900) * elapsed; e.angle = s.angle;
			s.visible = e.visible = o.visible; s.alpha = e.alpha = o.alpha;
		}

		borde.alpha = Math.min(1, dolor * .75 + peligro * (.25 + .5 * pulso));
		for (b in brillos)
			if (b.alpha > 0)
			{
				b.alpha = Math.max(0, b.alpha - elapsed * 4.5);
				var s:Float = b.scale.x + elapsed * 2.2;
				b.scale.set(s, s);
			}
	}

	public function beat():Void
	{
		pulso = 1;
		if (peligro > .3) FlxG.sound.play(Paths.sound('red/latido'), .35 + .4 * peligro);
	}

	/** Destello en la flecha, solo con las notas cortas o el inicio de las largas. **/
	public function nota(strum:FlxSprite, dir:Int, fuerza:Float):Void
	{
		if (brillos.length == 0 || strum == null || !strum.visible || ClientPrefs.hideHud) return;
		var b:FlxSprite = brillos[siguiente];
		siguiente = (siguiente + 1) % brillos.length;
		b.color = COLORES[dir % 4];
		b.scale.set(170 / b.frameWidth, 170 / b.frameWidth);
		b.setPosition(strum.x + strum.width / 2 - b.frameWidth / 2, strum.y + strum.height / 2 - b.frameHeight / 2);
		b.alpha = (ClientPrefs.flashing ? .85 : .3) * fuerza * strum.alpha;
	}

	public function combo(n:Int):Void
	{
		if (n < ultimaRacha) ultimaRacha = 0;
		if (n < 50 || n % 50 != 0 || n == ultimaRacha || ClientPrefs.hideHud) return;
		ultimaRacha = n;
		racha.text = n + ' COMBO';
		racha.updateHitbox();
		racha.screenCenter();
		racha.y -= 40;
		racha.angle = -4;
		FlxTween.cancelTweensOf(racha);
		FlxTween.cancelTweensOf(racha.scale);
		racha.scale.set(2.1, 2.1);
		racha.alpha = 1;
		FlxTween.tween(racha.scale, {x: 1, y: 1}, .28, {ease: FlxEase.backOut});
		FlxTween.tween(racha, {alpha: 0, y: racha.y - 34}, .45, {startDelay: .55, ease: FlxEase.quadIn});
		FlxG.sound.play(Paths.sound('red/racha'), .4);
		pulso = 1.6;
	}

	public function fallo():Void
	{
		dolor = 1;
		ultimaRacha = 0;
	}

	/** Golpe de entrada para "ready", "set" y "go". **/
	public function cuenta(spr:FlxSprite, fuerza:Float):Void
	{
		var x:Float = spr.scale.x;
		spr.scale.set(x * (1.6 + .5 * fuerza), x * (1.6 + .5 * fuerza));
		spr.angle = -6 * fuerza;
		FlxTween.tween(spr.scale, {x: x, y: x}, .22, {ease: FlxEase.backOut});
		FlxTween.tween(spr, {angle: 0}, .22, {ease: FlxEase.quadOut});
		pulso = 1.4;
	}
}
