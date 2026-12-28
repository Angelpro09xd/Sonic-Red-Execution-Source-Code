package terror;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import redui.RedUI;

typedef Pausa = {de:Float, a:Float, ?color:String, lineas:Array<{b:Float, t:String, p:Array<Float>, f:Float}>}
typedef Mecanica = {tipo:String, de:Float, a:Float, ?en:Array<Float>, ?modo:String, ?fuerza:Float}
typedef Pesadilla = {filtro:String, bpm:Float, desfase:Float, ?pausas:Array<Pausa>, ?mecanicas:Array<Mecanica>, ?sustos:Array<Float>}

/**
 * La capa de terror de cada canción, descrita en `data/<cancion>/terror.json` (tiempos en compases).
 * - `filtro`: el shader de pantalla propio de la canción.
 * - `pausas`: la música se aparta y el enemigo canta su historia. Si te mueves, te oye.
 * - `mecanicas`: `oxigeno`, `esquiva`, `oscuridad`, `silencio` (pulsar sin nota hace daño),
 *   `interferencia` (las notas lejanas se pierden) y `baile` (las flechas se mueven: `ola`, `cuna`, `cruce`, `giro`, `temblor`).
 */
@:access(PlayState)
class Terror extends FlxGroup
{
	public static function leer(cancion:String):Pesadilla
	{
		#if sys
		var ruta:String = 'data/' + Paths.formatToSongPath(cancion) + '/terror.json';
		for (r in [#if MODS_ALLOWED Paths.modFolders(ruta), #end Paths.getPreloadPath(ruta)])
			if (sys.FileSystem.exists(r)) {
				try { return haxe.Json.parse(sys.io.File.getContent(r)); }
				catch (e:Dynamic) { trace('terror.json no válido: ' + e); }
			}
		#end
		return null;
	}

	static inline var VENTANA:Float = 190; // ms a cada lado para esquivar

	var game:PlayState;
	var d:Pesadilla;
	var compas:Float;
	var filtro:Dynamic = null;
	var tiempo:Float = 0;
	var pulso:Float = 0;
	var susto:Float = 0;
	var oscuro:Float = 0;
	var pausa:Float = 0;
	var nivel:Float = .16;
	var ultimo:Float = -99;
	var aire:Float = 1;
	var castigo:Float = 0;
	var mirando:Bool = false;
	var centro:flixel.math.FlxPoint = new flixel.math.FlxPoint();

	var letra:FlxTypedGroup<FlxText>;
	var lineaAct:String = '';
	var palabras:Array<{t:FlxText, b:Float}> = [];
	var aviso:FlxText;
	var barra:FlxSprite;
	var barraFondo:FlxSprite;
	var barraTxt:FlxText;
	var anillo:FlxSprite;
	var diana:FlxSprite;
	var tecla:FlxText;
	var esquivado:Map<Int, Bool> = new Map();
	var callar:Bool = false;
	var nieve:Float = 0;
	var bases:Array<Array<Float>> = null;
	var pasos:Map<String, Float> = new Map();

	public function new(game:PlayState, d:Pesadilla)
	{
		super();
		this.game = game;
		this.d = d;
		compas = 240000 / d.bpm;
		for (n in ['terror/susto', 'terror/aire', 'terror/aviso', 'terror/esquiva', 'red/latido']) Paths.sound(n); // en memoria antes de empezar
		if (d.pausas == null) d.pausas = [];
		if (d.mecanicas == null) d.mecanicas = [];
		if (d.sustos == null) d.sustos = [];

		barraFondo = panel(26, 190, 26, 340, 0xFF05080A);
		barra = panel(30, 194, 18, 332, FlxColor.WHITE);
		barra.origin.y = barra.height;
		barraTxt = texto(0, 536, '', 20, false);
		anillo = circulo(230, 10);
		diana = circulo(96, 7);
		tecla = texto(0, 0, 'SPACE', 26, true);
		aviso = texto(0, 96, '', 54, true);
		letra = new FlxTypedGroup<FlxText>();
		add(letra);
		for (s in [barraFondo, barra, barraTxt, anillo, diana, tecla, aviso]) cast(s, FlxSprite).alpha = 0;
	}

	function panel(x:Float, y:Float, w:Int, h:Int, c:FlxColor):FlxSprite
	{
		var s = new FlxSprite(x, y).makeGraphic(w, h, c);
		s.scrollFactor.set(); s.cameras = [game.camOther]; add(s);
		return s;
	}

	function texto(x:Float, y:Float, t:String, n:Int, g:Bool):FlxText
	{
		var s = RedUI.text(x, y, t, n, g);
		s.setBorderStyle(OUTLINE, 0xF0050103, 3);
		s.cameras = [game.camOther]; add(s);
		return s;
	}

	function circulo(r:Int, g:Int):FlxSprite
	{
		var s = new FlxSprite().makeGraphic(r + 8, r + 8, FlxColor.TRANSPARENT, true);
		flixel.util.FlxSpriteUtil.drawCircle(s, -1, -1, r / 2 - g / 2, FlxColor.TRANSPARENT, {thickness: g, color: FlxColor.WHITE});
		s.antialiasing = ClientPrefs.globalAntialiasing;
		s.scrollFactor.set(); s.cameras = [game.camOther]; s.screenCenter(X); s.y = 372 - s.height / 2; add(s);
		return s;
	}

	/** Se añade después del filtro del escenario, si lo hay. **/
	public function empezar():Void
	{
		if (!ClientPrefs.shaders) return;
		filtro = Filtros.crear(d.filtro);
		if (filtro == null) return;
		mandar();
		var f = new ShaderFilter(filtro);
		f.blendMode = NORMAL;
		var otros:Array<BitmapFilter> = @:privateAccess game.camGame._filters;
		game.camGame.setFilters(otros == null ? [f] : otros.concat([f]));
	}

	function mandar():Void
	{
		if (filtro == null) return;
		var fijos:Bool = !ClientPrefs.flashing;
		filtro.uTime.value = [tiempo]; filtro.uBeat.value = [pulso * (fijos ? .35 : 1)]; filtro.uFuerza.value = [1.0]; filtro.uOscuro.value = [oscuro];
		filtro.uPausa.value = [pausa]; filtro.uSusto.value = [fijos ? 0.0 : susto]; filtro.uNivel.value = [nivel]; filtro.uCentro.value = [centro.x, centro.y];
	}

	public function enPausa(ms:Float):Bool
	{
		var b = (ms - d.desfase) / compas;
		for (p in d.pausas) if (b >= p.de && b < p.a) return true;
		return false;
	}

	/** Una pulsación sin nota mientras canta: te ha oído. **/
	public function ruido():Void
	{
		if ((pausa < .6 && !callar) || castigo > 0 || game.cpuControlled) return;
		castigo = .8;
		dolor(.22, 'IT HEARD YOU');
	}

	function dolor(v:Float, t:String):Void
	{
		game.health -= v;
		if (v > .2 && game.escenario != null && game.escenario.actores != null) game.escenario.actores.hacer(false, 'golpe');
		asustar(1);
		aviso.text = t;
		aviso.color = 0xFFFF2A2A;
		aviso.screenCenter(X);
		aviso.alpha = 1.4;
	}

	public function asustar(f:Float):Void
	{
		susto = Math.max(susto, f);
		FlxG.sound.play(Paths.sound('terror/susto'), .75 * f);
		game.camGame.shake(.018 * f, .28);
		game.camHUD.shake(.007 * f, .22);
	}

	override function update(dt:Float):Void
	{
		super.update(dt);
		tiempo += dt;
		var b:Float = game.endingSong ? -99 : (Conductor.songPosition - d.desfase) / compas; // acabada la canción, nada puede hacer daño
		if (Math.floor(b * 4) != Math.floor(ultimo * 4)) pulso = 1;
		pulso *= Math.exp(-dt * 6);
		susto = susto < .02 ? 0 : susto * Math.exp(-dt * 7);
		castigo -= dt;
		aviso.alpha *= Math.exp(-dt * 1.6);
		if (ultimo < b && b - ultimo < 1.5) for (s in d.sustos) if (ultimo < s && b >= s) asustar(.8);

		var hayAire:Bool = false; var os:Float = 0; var ni:Float = 0; var antesCallar = callar;
		callar = false;
		var espacio:Bool = FlxG.keys.justPressed.SPACE && !game.paused && !game.endingSong;
		var mostrarAnillo:Bool = false;
		for (m in d.mecanicas) {
			var dentro:Bool = b >= m.de && b < m.a;
			switch (m.tipo) {
				case 'oscuridad': if (dentro) os = 1;
				case 'silencio': if (dentro) callar = true;
				case 'interferencia': if (dentro) ni = 1;
				case 'oxigeno': if (dentro) { hayAire = true; respira(dt, espacio); }
				case 'esquiva': for (i in 0...m.en.length) if (esquiva(b, m.en[i], Std.int(m.de * 100) + i, espacio)) mostrarAnillo = true;
			}
		}
		if (callar && !antesCallar) avisar('DO NOT MAKE A SOUND', 0xFFF1E6DA);
		nieve += (ni - nieve) * RedUI.ease(dt, 4);
		bailar(b, dt);
		oscuro += (os - oscuro) * RedUI.ease(dt, 2.5);
		if (!hayAire) { aire = 1; nivel += (.16 - nivel) * RedUI.ease(dt, 1.5); }
		var k = RedUI.ease(dt, 6);
		for (s in [barraFondo, barra]) s.alpha += ((hayAire ? .95 : 0) - s.alpha) * k;
		barraTxt.alpha = barra.alpha;
		var ka = RedUI.ease(dt, 18);
		for (s in [anillo, diana, cast(tecla, FlxSprite)]) s.alpha += ((mostrarAnillo ? 1 : 0) - s.alpha) * ka;

		cantar(b, dt);
		if (oscuro > .02 || pausa > .02 || nieve > .02) for (n in game.notes) {
			var lejos = Math.abs(n.y - game.playerStrums.members[0].y);
			n.multAlpha = (n.isSustainNote ? .6 : 1) * FlxMath.lerp(1, FlxMath.bound(1.25 - lejos / 330, 0, 1), oscuro);
			// la señal se corta a ratos, pero nunca cerca de la línea
			if (nieve > .02 && lejos > 210 && Math.sin(Math.floor(tiempo * 9) * 12.9 + Math.floor(lejos / 120) * 4.1) > .15) n.multAlpha *= 1 - .85 * nieve;
		}
		ultimo = b;
		mandar();
	}

	function avisar(t:String, c:FlxColor):Void
	{
		FlxG.sound.play(Paths.sound('terror/aviso'), .6);
		aviso.text = t;
		aviso.color = c;
		aviso.screenCenter(X);
		aviso.alpha = 1.8;
	}

	/** Mueve las flechas. Las notas siguen a su flecha, así que el ritmo no cambia. **/
	function bailar(b:Float, dt:Float):Void
	{
		var hay:Bool = false;
		for (m in d.mecanicas) if (m.tipo == 'baile') {
			var k = pasos.exists(m.modo) ? pasos.get(m.modo) : 0;
			var otro:Bool = false;
			for (o in d.mecanicas) if (o.tipo == 'baile' && o.modo == m.modo && b >= o.de && b < o.a) otro = true;
			if (m == primera(m.modo)) pasos.set(m.modo, Math.abs(k) < .001 && !otro ? 0 : k + ((otro ? 1 : 0) - k) * RedUI.ease(dt, 3.2));
			if (pasos.get(m.modo) > 0) hay = true;
		}
		if (!hay && bases == null) return;
		var fl = game.strumLineNotes.members;
		if (bases == null) { if (fl.length < 8) return; bases = [for (s in fl) [s.x, s.y]]; }
		for (i in 0...fl.length) {
			var x = bases[i][0]; var y = bases[i][1]; var lado = i < 4 ? 0 : 4;
			for (modo in pasos.keys()) {
				var k = pasos.get(modo); if (k <= 0) continue;
				var f = primera(modo).fuerza; if (f == null) f = 1; k *= f;
				switch (modo) {
					case 'ola': y += Math.sin(b * Math.PI * 2 + (i - lado) * .9) * 24 * k;
					case 'cuna': x += Math.sin(b * Math.PI) * 52 * k; y += Math.abs(Math.sin(b * Math.PI)) * 14 * k * (ClientPrefs.downScroll ? -1 : 1);
					case 'cruce': if (!ClientPrefs.middleScroll && i + 4 - lado * 2 < bases.length) x += (bases[i + 4 - lado * 2][0] - bases[i][0]) * FlxEase.quadInOut(Math.min(1, k));
					case 'giro': var c = (bases[lado][0] + bases[lado + 3][0]) / 2; x = c + (x - c) * (1 - k * .5 * (1 - Math.cos(b * Math.PI))) ; y += Math.sin(b * Math.PI) * (i - lado - 1.5) * 14 * k;
					case 'temblor': x += FlxG.random.float(-1, 1) * (3 + 9 * pulso) * k; y += FlxG.random.float(-1, 1) * (2 + 6 * pulso) * k;
				}
			}
			fl[i].x = x; fl[i].y = y;
		}
		if (!hay) bases = null;
	}

	function primera(modo:String):Mecanica
	{
		for (m in d.mecanicas) if (m.tipo == 'baile' && m.modo == modo) return m;
		return null;
	}

	/** El aire se gasta solo; ESPACIO lo recupera a bocanadas. **/
	function respira(dt:Float, espacio:Bool):Void
	{
		aire -= dt * .115;
		if (espacio || (game.cpuControlled && aire < .45)) { aire = Math.min(1, aire + .17); FlxG.sound.play(Paths.sound('terror/aire'), .5); }
		if (aire <= .22) {
			game.health -= dt * .32;
			if (Std.int(tiempo * 2) != Std.int((tiempo - dt) * 2)) FlxG.sound.play(Paths.sound('red/latido'), .8);
		}
		if (aire <= 0) aire = 0;
		nivel += ((1.12 - aire * .92) - nivel) * RedUI.ease(dt, 2.2);
		barra.scale.y = Math.max(.001, aire);
		barra.color = aire > .22 ? 0xFF7FF5E4 : (Std.int(tiempo * 8) % 2 == 0 ? 0xFFFF3030 : 0xFFFFFFFF);
		barraTxt.text = aire > .22 ? 'SPACE' : 'BREATHE';
		barraTxt.x = 18;
	}

	/** El anillo se cierra; hay que pulsar ESPACIO cuando toca el centro. **/
	function esquiva(b:Float, cuando:Float, id:Int, espacio:Bool):Bool
	{
		if (esquivado.exists(id)) { if (b < cuando - 2) esquivado.remove(id); return false; }
		var ms:Float = (b - cuando) * compas;
		var antes:Float = Math.min(1500, compas * 1.1);
		if (ms < -antes || ms > 1200) return false;
		if (ultimo < b && (ultimo - cuando) * compas < -antes) FlxG.sound.play(Paths.sound('terror/aviso'), .8);
		if (ms >= -190 && (ultimo - cuando) * compas < -190 && game.escenario != null && game.escenario.actores != null) game.escenario.actores.amago();
		var q:Float = FlxMath.bound(-ms / antes, 0, 1);
		var e:Float = .42 + q * 1.5;
		anillo.scale.set(e, e);
		anillo.color = Math.abs(ms) < VENTANA ? 0xFFFFFFFF : 0xFFFF2A2A;
		diana.color = 0xFFF1E6DA;
		tecla.x = (FlxG.width - tecla.width) / 2; tecla.y = 372 - tecla.height / 2;
		if ((espacio && ms > -VENTANA * 1.6) || (game.cpuControlled && ms >= -10)) {
			esquivado.set(id, true);
			if (Math.abs(ms) <= VENTANA || game.cpuControlled) {
				FlxG.sound.play(Paths.sound('terror/esquiva'), .8);
				if (game.escenario != null && game.escenario.actores != null) game.escenario.actores.hacer(false, 'esquiva');
				if (game.escenario != null) @:privateAccess game.escenario.golpe(.7, .3, .6);
			} else dolor(.45, 'TOO EARLY');
			return false;
		}
		if (ms > VENTANA) { esquivado.set(id, true); dolor(.55, 'IT TOUCHED YOU'); return false; }
		return true;
	}

	function cantar(b:Float, dt:Float):Void
	{
		var act:Pausa = null;
		for (p in d.pausas) if (b >= p.de - .25 && b < p.a) act = p;
		pausa += ((act != null ? 1 : 0) - pausa) * RedUI.ease(dt, 3);
		// no hay notas: el cuerpo del enemigo sigue cada palabra
		if (act != null && ultimo < b && game.dad != null) {
			if (ultimo < act.de - .25 || !mirando) { mirando = true; game.moveCamera(true); }
			for (l in act.lineas) for (i in 0...l.p.length) if (ultimo < l.p[i] && b >= l.p[i]) {
				game.dad.playAnim(['singLEFT', 'singUP', 'singRIGHT', 'singDOWN'][(i + Std.int(l.b)) % 4], true);
				game.dad.holdTimer = 0;
				pulso = 1;
			}
		}
		else if (act == null) mirando = false;
		if (game.dad != null) {
			var o = game.dad.getScreenPosition(null, game.camGame);
			var z = game.camGame.zoom;
			var cx = (o.x + game.dad.width * .5 - FlxG.width * .5) * z / FlxG.height;
			var cy = (o.y + game.dad.height * .38 - FlxG.height * .5) * z / FlxG.height;
			centro.x += (FlxMath.bound(cx, -.62, .62) - centro.x) * RedUI.ease(dt, 5);
			centro.y += (FlxMath.bound(cy, -.3, .2) - centro.y) * RedUI.ease(dt, 5);
			o.put();
		}
		if (pausa > .01) for (g in [game.playerStrums, game.opponentStrums]) for (s in g) s.alpha = Math.min(s.alpha, 1 - pausa * .88);
		else if (pausa > .002) for (g in [game.playerStrums, game.opponentStrums]) for (s in g) if (g == game.playerStrums || ClientPrefs.opponentStrums) s.alpha = ClientPrefs.middleScroll && g == game.opponentStrums ? .35 : 1;
		var toca = null;
		if (act != null) for (l in act.lineas) if (b >= l.b - .06 && b < l.f) toca = l;
		var id = toca == null ? '' : toca.b + toca.t;
		if (id != lineaAct) {
			lineaAct = id;
			for (t in letra) { var v = t; FlxTween.tween(v, {alpha: 0, y: v.y - 26}, .3, {onComplete: function(_) { letra.remove(v, true); v.destroy(); }}); }
			palabras = [];
			if (toca != null && ClientPrefs.karaoke) escribir(toca, act.color != null ? FlxColor.fromString(act.color) : 0xFFFF3B2E);
		}
		for (w in palabras) {
			var canta = b >= w.b;
			w.t.alpha += ((canta ? 1 : .16) - w.t.alpha) * RedUI.ease(dt, canta ? 22 : 5);
			var e = canta ? 1 + .16 * Math.exp(-(b - w.b) * compas / 130) : 1;
			w.t.scale.set(e, e);
			w.t.offset.set(FlxG.random.float(-1.4, 1.4), FlxG.random.float(-1.4, 1.4));
		}
	}

	function escribir(l:Dynamic, color:FlxColor):Void
	{
		var ws:Array<String> = l.t.split(' ');
		var x:Float = 0; var fila:Array<FlxText> = [];
		for (i in 0...ws.length) {
			var t = RedUI.text(x, 318, ws[i], 74, true, color);
			t.setBorderStyle(OUTLINE, 0xFF050103, 4);
			t.cameras = [game.camOther];
			t.alpha = 0;
			letra.add(t); fila.push(t);
			palabras.push({t: t, b: l.p[i]});
			x += t.width + 16;
		}
		var dx = (FlxG.width - x + 16) / 2;
		for (t in fila) t.x += dx;
	}
}
