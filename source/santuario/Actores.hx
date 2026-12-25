package santuario;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;

typedef Cuerpo = {c:Character, rival:Bool, x:Float, y:Float, b:Float, q:Float, v:Float, g:Float, gv:Float, paso:Float, canto:Float, haciendo:String, desde:Float};

/**
 * Dirige a los personajes durante la canción. Lee las notas, busca los huecos en los que alguien calla y
 * coloca ahí lo que hace: atacar, reír, gritar, encajar un golpe, esquivar, asustarse o celebrar.
 * Además da peso a cada nota (se encogen y se estiran), los hace avanzar en su turno y bailar en su sitio.
 * Nunca pisa el canto: si entra una nota, la animación de cantar manda.
 */
@:access(santuario.SantuarioEclipse)
class Actores
{
	var game:PlayState;
	var mundo:SantuarioEclipse;
	var yo:Cuerpo;
	var el:Cuerpo;
	var plan:Array<{t:Float, rival:Bool, a:String}> = null;
	var sombras:Array<FlxSprite> = [];
	var turnoSombra:Int = 0;
	var reloj:Float = 0;
	var proxima:Float = 0;
	var pasoAnt:Int = -99;

	public function new(m:SantuarioEclipse, g:PlayState)
	{
		mundo = m; game = g;
		yo = cuerpo(g.boyfriend, false);
		el = cuerpo(g.dad, true);
		if (!ClientPrefs.lowQuality) for (i in 0...6) {
			var s = new FlxSprite();
			s.alpha = 0; s.blend = ADD; s.antialiasing = ClientPrefs.globalAntialiasing;
			sombras.push(s); mundo.fondo.add(s);
		}
	}

	function cuerpo(c:Character, r:Bool):Cuerpo
		return {c: c, rival: r, x: c.x, y: c.y, b: c.scale.x, q: 0, v: 0, g: 0, gv: 0, paso: 0, canto: -99999, haciendo: '', desde: 0};

	/** Reparte las acciones por los silencios de cada uno. **/
	function planear():Void
	{
		plan = [];
		var N:Array<Array<Array<Float>>> = [[], []];
		for (n in game.unspawnNotes) if (!n.isSustainNote) N[n.mustPress ? 1 : 0].push([n.strumTime, n.strumTime + n.sustainLength]);
		for (l in N) l.sort(function(a, b) return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0);
		var K = mundo.compas; var D = mundo.desfase;
		var fin = D + mundo.fin * K;
		function libre(i:Int, a:Float, b:Float):Bool { for (n in N[i]) if (n[1] > a - 60 && n[0] < b) return false; return true; }
		function huecos(i:Int):Array<{a:Float, b:Float, n:Int}> {
			var r = []; var a = D + Math.max(0, mundo.intro - 1) * K; var k = 0;
			for (n in N[i]) { if (n[0] - a > 1000) { r.push({a: a, b: n[0], n: k}); k = 0; } k++; if (n[1] > a) a = n[1]; }
			if (fin - a > 1000) r.push({a: a, b: fin, n: k});
			return r;
		}
		var ult = -99999.; var k = 0;
		for (h in huecos(0)) {
			var usado = false;
			for (g in mundo.grandes) { // el gran golpe de la canción es suyo
				var t = D + g * K;
				if (t - 200 > h.a && t + 420 < h.b && t - ult > 1.5 * K) {
					var solo = libre(1, t - 260, t + 750);
					plan.push({t: solo ? t - 190 : t - 60, rival: true, a: solo ? 'ataque' : 'grito'});
					if (solo) plan.push({t: t - 30, rival: false, a: 'esquiva'});
					ult = t; usado = true;
				}
			}
			var t = h.a + 170;
			if (usado || t - ult < 2.2 * K) continue;
			if (libre(1, t, t + 1000) && h.b - t > 750) {
				var ataca = k % 2 == 0;
				plan.push({t: t, rival: true, a: ataca ? 'ataque' : 'grito'});
				plan.push({t: t + (ataca ? 160 : 120), rival: false, a: ataca ? 'esquiva' : 'miedo'});
			}
			else { // canta Tails: se ríe de él, o acusa el golpe al terminar su frase
				var ultima = -1.; var cuantas = 0;
				for (n in N[1]) if (n[0] > h.a && n[0] < h.b - 600) { ultima = n[0]; cuantas++; }
				if (k % 3 != 0 && cuantas >= 8) t = ultima + 40;
				plan.push({t: t, rival: true, a: k % 3 != 0 && cuantas >= 8 ? 'golpe' : 'risa'});
			}
			ult = t; k++;
		}
		ult = -99999.;
		for (h in huecos(1)) if (h.n >= 12 && h.a > D + mundo.fin * K * .45 && h.a - ult > 6 * K) {
			var ocupado = false;
			for (p in plan) if (!p.rival && Math.abs(p.t - h.a) < 1500) ocupado = true;
			if (!ocupado) { plan.push({t: h.a + 130, rival: false, a: 'triunfo'}); ult = h.a; }
		}
		plan.sort(function(a, b) return a.t < b.t ? -1 : a.t > b.t ? 1 : 0);
	}

	/** Lanza una acción ya; la usa también `Terror` cuando se falla o se logra una esquiva. **/
	public function hacer(rival:Bool, a:String):Void
	{
		var p = rival ? el : yo;
		if (p.c == null || p.c.animation.getByName(a) == null) return;
		p.c.playAnim(a, true);
		p.c.specialAnim = true;
		p.c.holdTimer = 0;
		p.haciendo = a; p.desde = reloj;
		switch (a) {
			case 'grito': mundo.golpe(.75, rival ? .66 : .34, .5);
			case 'golpe': p.v -= 1.6; if (rival) mundo.destello = Math.max(mundo.destello, ClientPrefs.flashing ? .16 : 0);
			case 'triunfo': p.v += .8;
		}
	}

	/** El rival se abalanza justo antes de una esquiva, si no está cantando. **/
	public function amago():Void
		if (Conductor.songPosition - el.canto > 350 && el.haciendo != 'ataque' || reloj - el.desde > 1.2 && Conductor.songPosition - el.canto > 350) hacer(true, 'ataque');

	public function nota(rival:Bool, dir:Int, larga:Bool):Void
	{
		var p = rival ? el : yo;
		p.canto = Conductor.songPosition;
		if (larga) return;
		p.v += dir == 1 ? -1.25 : dir == 2 ? 1.35 : .7;
		p.gv += dir == 0 ? -30 : dir == 3 ? 30 : 0;
	}

	public function update(bar:Float, dt:Float):Void
	{
		reloj += dt;
		if (plan == null) { if (@:privateAccess game.generatedMusic && game.unspawnNotes.length > 0) planear(); }
		else while (plan.length > 0 && Conductor.songPosition >= plan[0].t) {
			var e = plan.shift();
			if (Conductor.songPosition - e.t < 260) hacer(e.rival, e.a);
		}
		var golpeN = Math.floor(bar * 4);
		var nuevo = golpeN != pasoAnt && bar >= 0; pasoAnt = golpeN;
		for (p in [el, yo]) mueve(p, bar, Math.min(dt, .04), nuevo);
		for (s in sombras) if (s.alpha > 0) s.alpha = Math.max(0, s.alpha - dt * 2.4);
	}

	function mueve(p:Cuerpo, bar:Float, dt:Float, golpeN:Bool):Void
	{
		var c = p.c; if (c == null) return;
		var canta = Conductor.songPosition - p.canto < 650;
		if (golpeN && !canta) { p.v -= .42; p.gv += (Math.floor(bar * 4) % 2 == 0 ? 9 : -9); }
		// muelles: aplastarse y ladearse
		p.v += (-300 * p.q - 15 * p.v) * dt; p.q = FlxMath.bound(p.q + p.v * dt, -.12, .12);
		p.gv += (-170 * p.g - 13 * p.gv) * dt; p.g = FlxMath.bound(p.g + p.gv * dt, -5, 5);
		p.paso += ((canta ? 1 : 0) - p.paso) * (1 - Math.exp(-dt * 5));
		var lado = p.rival ? -1 : 1;
		var X = p.paso * 62 * lado; var Y = 0.;
		var t = reloj - p.desde;
		if (c.animation.curAnim != null && c.animation.curAnim.name == p.haciendo) switch (p.haciendo) {
			case 'ataque': // coge aire, se abalanza y vuelve
				var k = t < .17 ? -.16 * FlxEase.sineOut(t / .17) : t < .30 ? -.16 + 1.16 * FlxEase.quartOut((t - .17) / .13) : t < .48 ? 1 : 1 - FlxEase.quadInOut(FlxMath.bound((t - .48) / .3, 0, 1));
				X += 330 * k * lado;
				if (t > .17 && t < .42) sombra(p);
				if (t >= .24 && t - FlxG.elapsed < .24) { mundo.golpe(.85, p.rival ? .45 : .55, .5); if (ClientPrefs.camZooms) game.camGame.zoom += .03; }
			case 'grito': X += FlxG.random.float(-1, 1) * 7; Y += FlxG.random.float(-1, 1) * 5; if (t < .3) sombra(p);
			case 'risa': Y -= Math.abs(Math.sin(t * 12)) * 16;
			case 'golpe': X -= 70 * lado * Math.exp(-t * 5);
			case 'miedo': X -= 34 * lado * Math.min(1, t * 6); 
			case 'esquiva': if (t < .3) sombra(p);
		}
		var pie = c.height * (p.rival ? .36 : .38);
		c.scale.set(p.b * (1 - .55 * p.q), p.b * (1 + p.q));
		c.angle = p.g;
		if (p.rival) { c.x += X; c.y += Y - p.q * pie; } // SantuarioEclipse ya lo ha puesto en su sitio este fotograma
		else { c.x = p.x + X; c.y = p.y + Y - p.q * pie; }
	}

	/** Estela: copias del fotograma actual que se apagan. **/
	function sombra(p:Cuerpo):Void
	{
		if (sombras.length == 0 || reloj < proxima) return;
		proxima = reloj + .045;
		var s = sombras[turnoSombra++ % sombras.length]; var c = p.c;
		if (s.frames != c.frames) s.frames = c.frames;
		s.frame = c.frame;
		s.flipX = c.flipX; s.setPosition(c.x, c.y); s.scale.copyFrom(c.scale); s.offset.copyFrom(c.offset); s.origin.copyFrom(c.origin); s.scrollFactor.copyFrom(c.scrollFactor);
		s.angle = c.angle; s.alpha = .42;
		s.color = p.rival ? flixel.util.FlxColor.fromRGBFloat(mundo.act[12], mundo.act[13], mundo.act[14]) : 0xFFFFC24A;
	}
}
