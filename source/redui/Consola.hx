package redui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/** Lo que la pletina escribe sobre la imagen: contador, cara, estado del motor, agujas y las dos bobinas. **/
class Consola extends FlxGroup
{
	public var estado:String = 'PLAY';
	public var cuenta:Float = 0;
	public var cara:String = 'A';
	public var giro:Float = 0;
	public var bobinas:Array<FlxSprite> = [];

	var txtEstado:FlxText;
	var txtCuenta:FlxText;
	var txtCara:FlxText;
	var agujas:Array<FlxSprite> = [];
	var espectro:MusicSpectrum;
	var tiempo:Float = 0;

	public function new(espectro:MusicSpectrum, conBobinas:Bool = true)
	{
		super();
		this.espectro = espectro;
		if (conBobinas) for (i in 0...2) {
			var b = new FlxSprite().loadGraphic(Paths.image('cinta/bobina'));
			b.antialiasing = ClientPrefs.globalAntialiasing; b.scale.set(.62, .62);
			b.setPosition((i == 0 ? 4 : 1276) - b.frameWidth / 2, 700 - b.frameHeight / 2);
			bobinas.push(b); add(b);
		}
		txtEstado = RedUI.text(0, 26, '', 30); add(txtEstado);
		txtCuenta = RedUI.text(0, 60, '', 46); txtCuenta.color = RedUI.EMBER; add(txtCuenta);
		txtCara = RedUI.text(0, 112, '', 22, false); txtCara.alpha = .8; add(txtCara);
		for (i in 0...16) {
			var a = new FlxSprite(1246 - i * 12, 146).makeGraphic(8, 6, FlxColor.WHITE);
			agujas.push(a); add(a);
		}
		for (t in [txtEstado, txtCuenta, txtCara]) t.setBorderStyle(OUTLINE, 0xC0070204, 2);
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		tiempo += dt;
		for (b in bobinas) { b.angle += (46 * Pletina.tono + giro * 210) * dt; }
		var e = Math.abs(giro) > .6 ? (giro > 0 ? 'FF  >>' : '<<  REW') : estado == 'PLAY' ? 'PLAY  >' : estado;
		if (txtEstado.text != e) txtEstado.text = e;
		txtEstado.x = 1254 - txtEstado.width;
		txtEstado.alpha = estado == 'REC' ? (Math.sin(tiempo * 6) > 0 ? 1 : .25) : 1;
		var n = Std.int(Math.abs(cuenta) * 100) % 10000;
		txtCuenta.text = StringTools.lpad(Std.string(n), '0', 4);
		txtCuenta.x = 1254 - txtCuenta.width;
		txtCara.text = Idioma.d('CARA ', 'SIDE ') + cara;
		txtCara.x = 1254 - txtCara.width;
		for (i in 0...agujas.length) {
			var on = espectro.bass * agujas.length > i;
			agujas[i].color = on ? (i > 11 ? 0xFFFF2A2A : i > 8 ? 0xFFFFA040 : RedUI.BONE) : 0xFF3A2428;
		}
	}
}
