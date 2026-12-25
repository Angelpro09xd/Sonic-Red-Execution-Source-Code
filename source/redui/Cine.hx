package redui;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import openfl.filters.ShaderFilter;
import santuario.SantuarioEclipse;
import terror.Filtros;

/** `anda`: pasos por compás. `salta`: altura del arco. `vibra`: temblor. `quien`: mueve la boca cuando habla ese personaje. `haz`: animación (ataque, risa, grito, golpe, miedo…) en el compás `cuando` del plano. **/
/** Quién sale en un plano. `i`: personaje, o `*imagen`. Posición y escala van de `x,y,e` a `x2,y2,e2`. **/
typedef Actor = {i:String, x:Float, y:Float, ?e:Float, ?x2:Float, ?y2:Float, ?e2:Float, ?a:Float, ?a2:Float, ?g:Float, ?g2:Float, ?canta:Float, ?pose:Int, ?negro:Bool, ?de:Float, ?tras:Bool, ?flip:Bool, ?anda:Float, ?salta:Float, ?vibra:Float, ?ease:String, ?quien:String, ?haz:String, ?cuando:Float}

/** Un plano: dura `d` compases. `z`,`x`,`y`: cámara de principio a fin. `s`: subtítulos [compás, quién, texto, compases]. `solo`: sin primer término. `viaje`: el mundo pasa de largo a tantas unidades por compás, en espejo y sin fin. **/
typedef Plano = {d:Float, ?m:String, ?amb:String, ?z:Array<Float>, ?x:Array<Float>, ?y:Array<Float>, ?p:Array<Actor>, ?s:Array<Array<Dynamic>>, ?fx:String, ?flash:Float, ?tiembla:Float, ?titulo:Array<String>, ?oscuro:Float, ?funde:Float, ?abre:Float, ?ease:String, ?solo:Bool, ?part:String, ?viaje:Float}
typedef Pelicula = {musica:String, bpm:Float, planos:Array<Plano>}

/**
 * Cinemáticas hechas con el propio motor: los mundos, sus shaders y los personajes, montados sobre una pieza
 * de orquesta. `data/<cancion>/cine.json` tiene `antes` y `despues`. Todo se mide en compases de la música,
 * de modo que cada corte cae en su golpe. ENTER o ESC la saltan.
 */
@:access(santuario.SantuarioEclipse)
class Cine extends FlxGroup
{
	public static function leer(cancion:String):{?viaje:Pelicula, ?antes:Pelicula, ?despues:Pelicula}
	{
		#if sys
		var ruta:String = 'data/' + Paths.formatToSongPath(cancion) + '/cine.json';
		for (r in [#if MODS_ALLOWED Paths.modFolders(ruta), #end Paths.getPreloadPath(ruta)])
			if (sys.FileSystem.exists(r)) {
				try { return haxe.Json.parse(sys.io.File.getContent(r)); }
				catch (e:Dynamic) { trace('cine.json no válido: ' + e); }
			}
		#end
		return null;
	}

	/** Capas de un mundo: imagen, centro, escala y parallax; las mismas que en la partida. **/
	static var CAPAS:Array<Array<Dynamic>> = [['islas', 90, 2.0, .14], ['cristales', 60, 1.75, .32], ['ruinas', 140, 1.85, .72], ['arena', 1205, 1.5, 1]];
	static var DELANTE:Array<Array<Dynamic>> = [['frente', 520, 1.75, 1.35]];

	var d:Pelicula;
	var alAcabar:Void->Void;
	var musica:FlxSound;
	var tiempo:Float = 0;
	var reloj:Float = 0;
	var n:Int = -1;
	var inicio:Float = 0;
	var total:Float = 0;
	var cerrando:Float = -1;
	var golpe:Float = 0;
	var pulso:Float = 0;

	var camara:FlxCamera;
	var camTexto:FlxCamera;
	var filtro:Dynamic;
	var cielo:Dynamic;
	var plano:Plano;
	var mundo:FlxGroup = new FlxGroup();
	var vientos:Array<santuario.SantuarioShaders.VientoShader> = [];
	var piezas:Array<{s:FlxSprite, cy:Float, e:Float, sf:Float, luz:Bool, k:Int}> = [];
	var actores:Array<{s:FlxSprite, d:Actor, base:Float, ult:Int, hizo:Bool, corre:Bool}> = [];
	/** Lluvia, ceniza u hojas del plano. **/
	var motas:Array<{s:FlxSprite, x:Float, y:Float, vx:Float, vy:Float, g:Float}> = [];
	var act:Array<Float>;
	var destello:FlxSprite;
	var velo:FlxSprite;
	var sub:FlxText;
	var quien:FlxText;
	var subAct:Int = -1;
	/** Lo que dice el narrador, por plano y subtítulo. **/
	var voces:Map<String, openfl.media.Sound> = [];
	var habla:FlxSound;
	/** Efectos del lugar: viento, puertas, cuervos, el clic de la cinta. **/
	var ambiente:FlxSound;
	var grande:FlxText;
	var lema:FlxText;
	var salto:FlxText;

	/** `nombre`: prefijo de las grabaciones, `<cancion>-antes` o `<cancion>-despues`. **/
	public function new(d:Pelicula, nombre:String, alAcabar:Void->Void)
	{
		super();
		this.d = d;
		this.alAcabar = alAcabar;
		for (p in d.planos) total += p.d;
		camara = new FlxCamera(); camara.bgColor = FlxColor.BLACK;
		camTexto = new FlxCamera(); camTexto.bgColor.alpha = 0;
		FlxG.cameras.add(camara, false);
		FlxG.cameras.add(camTexto, false);
		mundo.cameras = [camara];
		add(mundo);
		destello = tapa(FlxColor.WHITE); velo = tapa(FlxColor.BLACK);
		for (i in 0...2) { var b = new FlxSprite(0, i == 0 ? 0 : FlxG.height - 78).makeGraphic(FlxG.width, 78, FlxColor.BLACK); b.cameras = [camTexto]; add(b); }
		quien = letra(560, 22, true); sub = letra(586, 34, false);
		grande = letra(262, 120, true); lema = letra(398, 34, false);
		salto = letra(676, 17, false); salto.text = Idioma.ingles() ? 'ENTER  SKIP' : 'ENTER  SALTAR'; salto.x = FlxG.width - salto.width - 24; salto.y = 686; salto.alpha = 0;
		precargar();
		for (i in 0...d.planos.length) if (d.planos[i].s != null) for (j in 0...d.planos[i].s.length) {
			var v = Idioma.voz(nombre + '-' + i + '-' + j);
			if (v != null) voces.set(i + '-' + j, v);
		}
		habla = new FlxSound();
		FlxG.sound.list.add(habla);
		var amb = Idioma.sonido('cine/ambiente/' + nombre);
		if (amb != null) { ambiente = new FlxSound().loadEmbedded(amb); FlxG.sound.list.add(ambiente); }
		musica = new FlxSound();
		musica.loadEmbedded(Paths.music('cine/' + d.musica));
		FlxG.sound.list.add(musica);
		FlxG.sound.defaultMusicGroup.add(musica);
		if (FlxG.sound.music != null) FlxG.sound.music.pause();
		musica.play();
		if (ambiente != null) ambiente.play();
		siguiente();
	}

	function tapa(c:FlxColor):FlxSprite
	{
		var s = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, c);
		s.cameras = [camTexto]; s.alpha = 0; add(s);
		return s;
	}

	function letra(y:Float, n:Int, g:Bool):FlxText
	{
		var t = RedUI.text(0, y, '', n, g);
		t.setBorderStyle(OUTLINE, 0xF0040103, 3);
		t.cameras = [camTexto]; add(t);
		return t;
	}

	/** Todo en memoria antes de empezar: un tirón a mitad rompería el montaje. **/
	function precargar():Void
	{
		for (p in d.planos) {
			if (p.m != null) for (c in CAPAS.concat(DELANTE)) for (l in ['', '_luz']) Paths.image(p.m + '/' + c[0] + l);
			if (p.p != null) for (a in p.p) if (a.i.charAt(0) == '*') Paths.image(a.i.substr(1)) else new Character(0, 0, a.i).destroy();
		}
	}

	function limpiar():Void
	{
		mundo.forEach(function(b) b.destroy());
		mundo.clear();
		piezas = []; vientos = []; actores = []; motas = []; cielo = null;
	}

	function siguiente():Void
	{
		if (n >= 0) inicio += d.planos[n].d;
		n++;
		if (n >= d.planos.length) { if (cerrando < 0) cerrando = 0; n--; inicio -= d.planos[n].d; return; }
		var viejo = plano;
		plano = d.planos[n];
		limpiar();
		subAct = -1;
		golpe = plano.tiembla != null ? plano.tiembla : 0;
		if (plano.flash != null) destello.alpha = plano.flash * (ClientPrefs.flashing ? 1 : .15);
		act = SantuarioEclipse.AMBIENTES.exists(plano.amb) ? SantuarioEclipse.AMBIENTES.get(plano.amb) : SantuarioEclipse.NEGRO;
		if (plano.p != null) for (a in plano.p) if (a.tras == true && plano.m == null) actor(a);
		if (plano.m != null) {
			var c = new FlxSprite();
			if (ClientPrefs.shaders) {
				c.makeGraphic(1280, 720, FlxColor.WHITE, false, 'santuario_cielo');
				var f = SantuarioEclipse.nuevoCielo(plano.m);
				cielo = f; c.shader = f;
			} else c.loadGraphic(Paths.image(plano.m + '/cielo_fijo'));
			mundo.add(c);
			for (c in CAPAS) {
				capa(plano.m, c);
				if (c[0] == 'cristales' && plano.p != null) for (a in plano.p) if (a.tras == true) actor(a);
			}
		}
		if (plano.p != null) for (a in plano.p) if (a.tras != true) actor(a);
		if (plano.m != null && plano.solo != true) for (c in DELANTE) capa(plano.m, c);
		if (plano.part != null) particulas(plano.part);
		if (ClientPrefs.shaders) {
			if (viejo == null || viejo.fx != plano.fx) {
				filtro = plano.fx == null ? null : Filtros.crear(plano.fx);
				if (filtro == null) camara.setFilters([]);
				else { sombrear(); var f = new ShaderFilter(filtro); f.blendMode = NORMAL; camara.setFilters([f]); }
			}
		}
		grande.text = plano.titulo != null ? Idioma.t(plano.titulo[0]) : '';
		lema.text = plano.titulo != null ? Idioma.t(plano.titulo[1]) : '';
		grande.screenCenter(X); lema.screenCenter(X);
	}

	function capa(m:String, c:Array<Dynamic>):Void
	{
		var v = SantuarioEclipse.viento(m, c[0]);
		if (v != null) vientos.push(v);
		// de viaje hacen falta tres copias de cada capa para que nunca se vea el borde
		for (k in (plano.viaje == null ? [0] : [-1, 0, 1])) for (luz in [false, true]) {
			var s = new FlxSprite().loadGraphic(Paths.image(m + '/' + c[0] + (luz ? '_luz' : '')));
			s.antialiasing = ClientPrefs.globalAntialiasing;
			if (luz) s.blend = ADD;
			mundo.add(s);
			if (v != null) s.shader = v;
			piezas.push({s: s, cy: c[1], e: c[2], sf: c[3], luz: luz, k: k});
		}
	}

	function actor(a:Actor):Void
	{
		var s:FlxSprite; var base:Float = 1;
		if (a.i.charAt(0) == '*') { s = new FlxSprite().loadGraphic(Paths.image(a.i.substr(1))); s.antialiasing = ClientPrefs.globalAntialiasing; }
		else { var c = new Character(0, 0, a.i); base = c.jsonScale; s = c; if (a.pose != null) c.playAnim(POSES[a.pose], true); }
		if (a.flip == true) s.flipX = !s.flipX;
		if (a.negro == true) s.color = 0xFF050204;
		mundo.add(s);
		var corre = a.anda != null && a.anda >= 6 && a.x2 != null && Std.isOfType(s, Character) && cast(s, Character).animation.getByName('corre') != null;
		actores.push({s: s, d: a, base: base, ult: -1, hizo: false, corre: corre});
	}

	function particulas(tipo:String):Void
	{
		var lluvia = tipo == 'lluvia';
		for (i in 0...(ClientPrefs.lowQuality ? 24 : lluvia ? 110 : 60)) {
			var f:Float = FlxG.random.float(.4, 1);
			var s = new FlxSprite();
			switch (tipo) {
				case 'lluvia': s.makeGraphic(3, 46, 0xFFBFE4F2); s.angle = 9; s.alpha = .35 * f;
				case 'hojas': s.makeGraphic(16, 9, FlxG.random.bool() ? 0xFFE09A3C : 0xFFB8442E); s.alpha = .9 * f;
				case 'chispas': s.makeGraphic(6, 6, 0xFFFFB45A); s.blend = ADD; s.alpha = f;
				default: s.makeGraphic(6, 6, 0xFFB8AFC0); s.alpha = .6 * f;
			}
			s.scale.set(f, f);
			mundo.add(s);
			var v:Array<Float> = switch (tipo) { case 'lluvia': [-260, 1700, 0]; case 'hojas': [-190, 130, 160]; case 'chispas': [40, -260, 90]; default: [-30, 60, 25]; };
			motas.push({s: s, x: FlxG.random.float(0, 1340), y: FlxG.random.float(-40, 760), vx: v[0] * f, vy: v[1] * f, g: v[2] * f});
		}
	}

	/** Quién habla ahora mismo y si en este instante está sonando una sílaba. **/
	var hablando:String = null;
	var labios:Array<Float> = null;
	var silaba:Int = -1;

	static var POSES:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
	static inline function va(a:Float, b:Null<Float>, k:Float):Float return b == null ? a : a + (b - a) * k;
	static function par(v:Array<Float>, d:Float, k:Float):Float return v == null ? d : v.length < 2 ? v[0] : v[0] + (v[1] - v[0]) * k;
	static inline function o(v:Null<Float>, d:Float):Float return v == null ? d : v;

	override function update(dt:Float):Void
	{
		super.update(dt);
		tiempo += dt;
		// el reloj es la música; entre dos lecturas avanza solo para que no vaya a saltos
		reloj += dt * 1000;
		if (musica.playing && Math.abs(musica.time - reloj) > 45) reloj = musica.time;
		var compas:Float = 240000 / d.bpm;
		var b:Float = reloj / compas;
		while (cerrando < 0 && b >= inicio + plano.d) siguiente();
		var q = FlxMath.bound((b - inicio) / plano.d, 0, 1);
		var k = switch (plano.ease) { case 'entra': FlxEase.quartIn(q); case 'sale': FlxEase.quartOut(q); case 'recta': q; default: FlxEase.sineInOut(q); };
		var t = b - inicio;
		pulso = Math.exp(-(b * 4 - Math.floor(b * 4)) * compas / 4 / 190);
		golpe *= Math.exp(-dt * 3.2);

		var z = par(plano.z, .42, k);
		var cx = par(plano.x, 0, k) + FlxG.random.float(-1, 1) * golpe * 46 + Math.sin(tiempo * .7) * 7;
		var cy = par(plano.y, 250, k) + FlxG.random.float(-1, 1) * golpe * 34 + Math.cos(tiempo * .53) * 6;
		var runa = FlxColor.fromRGBFloat(act[12], act[13], act[14]);
		var br = act[20] * (.35 + .5 * act[26]);
		for (v in vientos) { v.uTime.value = [tiempo]; v.uBeat.value = [pulso]; }
		for (p in piezas) {
			var e = p.e * z; p.s.scale.set(e, e);
			if (plano.viaje == null) p.s.x = 640 - cx * p.sf * z - p.s.frameWidth / 2;
			else {
				var ancho = p.s.frameWidth * p.e;
				var va = (cx + plano.viaje * t) * p.sf;
				var k = Math.round(va / ancho) + p.k;
				p.s.flipX = k % 2 != 0;
				p.s.x = 640 + (k * ancho - va) * z - p.s.frameWidth / 2;
			}
			p.s.y = 360 + (p.cy - 330 - (cy - 330) * p.sf) * z - p.s.frameHeight / 2;
			if (p.luz) { p.s.color = runa; p.s.alpha = FlxMath.bound(.55 + .4 * pulso, 0, 1); }
			else p.s.color = FlxColor.fromRGBFloat(Math.min(1, br * (.42 + .62 * act[9])), Math.min(1, br * (.42 + .62 * act[10])), Math.min(1, br * (.46 + .62 * act[11])));
		}
		for (a in actores) {
			var w = a.d; var s = a.s; var de = o(w.de, 0); s.visible = t >= de;
			var ks = switch (w.ease) { case 'recta': q; case 'entra': FlxEase.quartIn(q); case 'sale': FlxEase.quartOut(q); case 'cae': q * q; default: k; };
			var ka = de > 0 ? FlxEase.quartOut(FlxMath.bound((t - de) / Math.max(.05, plano.d - de), 0, 1)) : ks;
			var e = va(o(w.e, 1), w.e2, ka) * a.base * z; s.scale.set(e, e);
			s.x = 640 + (va(w.x, w.x2, ka) - cx) * z - s.frameWidth / 2;
			s.y = 360 + (va(w.y, w.y2, ka) - cy + Math.sin(tiempo * 1.8 + w.x) * 8) * z - s.frameHeight / 2;
			s.offset.set(0, 0); s.origin.set(s.frameWidth / 2, s.frameHeight / 2);
			if (w.anda != null) { // pasos: sube, baja y se balancea
				var paso = (t - de) * w.anda * Math.PI;
				s.y -= Math.abs(Math.sin(paso)) * (a.corre ? 7 : 34) * z;
				s.x += Math.sin(paso) * 6 * z;
			}
			if (w.salta != null) s.y -= Math.sin(ka * Math.PI) * w.salta * z;
			if (w.vibra != null) { s.x += FlxG.random.float(-1, 1) * w.vibra * z; s.y += FlxG.random.float(-1, 1) * w.vibra * z; }
			s.alpha = va(o(w.a, 1), w.a2, k); s.angle = va(o(w.g, 0), w.g2, ka) + (w.anda != null && !a.corre ? Math.sin((t - de) * w.anda * Math.PI) * 3.5 : 0);
			if (Std.isOfType(s, Character)) {
				var c:Character = cast s;
				if (w.haz != null && !a.hizo && t >= de + o(w.cuando, .3)) { a.hizo = true; if (c.animation.getByName(w.haz) != null) { c.playAnim(w.haz, true); c.specialAnim = true; } }
				if (a.corre && !c.specialAnim) { if (c.animation.curAnim == null || c.animation.curAnim.name != 'corre') c.playAnim('corre', true); continue; }
				if (c.specialAnim) { a.ult = -2; continue; }
			}
			if (w.quien != null && Std.isOfType(s, Character)) {
				var c:Character = cast s;
				if (hablando == w.quien && habla.playing) {
					if (silaba != a.ult) { a.ult = silaba; c.playAnim(POSES[(silaba * 7 + n) % 4], true); }
				}
				else if (a.ult != -1 || c.animation.curAnim == null) { a.ult = -1; c.dance(); }
				else if (c.animation.curAnim.finished) c.dance();
			}
			if (w.canta != null && w.canta > 0 && Std.isOfType(s, Character)) {
				var i = Std.int((t - de) / w.canta);
				if (i != a.ult && t >= de) { a.ult = i; cast(s, Character).playAnim(POSES[(i * 7 + n * 3) % 4], true); }
			}
		}

		for (m in motas) {
			m.x += m.vx * dt; m.y += m.vy * dt;
			if (m.y > 770) { m.y = -50; m.x = FlxG.random.float(0, 1500); }
			if (m.y < -60) { m.y = 760; m.x = FlxG.random.float(0, 1280); }
			if (m.x < -60) m.x += 1400;
			m.s.x = m.x + Math.sin(tiempo * 2 + m.y * .01) * m.g * .2; m.s.y = m.y;
			if (m.g > 0) m.s.angle += dt * m.g;
		}
		if (labios != null) {
			var pos = habla.time / 1000; var i = -1;
			for (x in labios) if (pos >= x) i++;
			silaba = i;
		}

		// subtítulos
		var cual:Int = -1;
		if (plano.s != null) for (i in 0...plano.s.length) if (t >= plano.s[i][0] && t < plano.s[i][0] + plano.s[i][3]) cual = i;
		if (cual != subAct) {
			subAct = cual;
			if (cual >= 0) {
				var r:Array<Dynamic> = @:privateAccess Cronica.REPARTO.get(plano.s[cual][1]);
				if (r == null) r = ['', '', RedUI.BONE];
				var v = voces.get(n + '-' + cual);
				if (v != null) { habla.stop(); habla.loadEmbedded(v); habla.volume = 1; habla.play(); }
				hablando = plano.s[cual][1]; silaba = -1;
				labios = plano.s[cual][Idioma.ingles() ? 5 : 4];
				quien.text = Idioma.t(r[0]); quien.color = r[2]; quien.screenCenter(X);
				sub.text = Idioma.t(plano.s[cual][2]); sub.screenCenter(X); sub.alpha = 0;
			}
		}
		sub.alpha += ((cual >= 0 && cerrando < 0 ? 1 : 0) - sub.alpha) * RedUI.ease(dt, 9);
		quien.alpha = sub.alpha;
		grande.alpha = lema.alpha = FlxMath.bound(Math.min(t / .25, (plano.d - t) / .35), 0, 1);
		grande.scale.set(1 + .05 * q, 1 + .05 * q);
		salto.alpha = FlxMath.bound(1.6 - tiempo * .35, 0, .6);

		// la orquesta se aparta mientras alguien habla
		if (cerrando < 0) musica.volume += ((habla.playing ? .42 : 1) - musica.volume) * RedUI.ease(dt, habla.playing ? 8 : 2.5);

		destello.alpha *= Math.exp(-dt * 4.5);
		var v:Float = o(plano.oscuro, 0);
		if (plano.abre != null) v = Math.max(v, 1 - t / plano.abre);
		if (plano.funde != null) v = Math.max(v, 1 - (plano.d - t) / plano.funde);
		sombrear();

		var c = PlayerSettings.player1.controls;
		if (cerrando < 0 && tiempo > .4 && (c.ACCEPT || c.BACK)) cerrando = 0;
		if (cerrando >= 0) {
			cerrando += dt * 2.4;
			v = Math.max(v, cerrando);
			musica.volume = Math.min(musica.volume, Math.max(0, 1 - cerrando));
			habla.volume = Math.max(0, 1 - cerrando);
			if (ambiente != null) ambiente.volume = habla.volume;
			if (cerrando >= 1.05) { acabar(); return; }
		}
		velo.alpha = FlxMath.bound(v, 0, 1);
	}

	function sombrear():Void
	{
		inline function f(v:Float):Array<Float> return [v];
		inline function v3(i:Int):Array<Float> return [act[i], act[i + 1], act[i + 2]];
		if (cielo != null) {
			cielo.uTime.value = f(tiempo + 20); cielo.uBeat.value = f(pulso * .8);
			cielo.uTop.value = v3(0); cielo.uHorizon.value = v3(3); cielo.uNebula.value = v3(6); cielo.uLight.value = v3(9);
			cielo.uCorona.value = f(act[15]); cielo.uAurora.value = f(act[16]); cielo.uStars.value = f(act[17]);
			cielo.uWarp.value = f(act[18]); cielo.uReveal.value = f(act[19]); cielo.uNight.value = f(act[20]);
		}
		if (filtro != null) {
			filtro.uTime.value = f(tiempo); filtro.uBeat.value = f(pulso * (ClientPrefs.flashing ? .7 : .25)); filtro.uFuerza.value = f(1); filtro.uOscuro.value = f(0);
			filtro.uPausa.value = f(0); filtro.uSusto.value = f(0); filtro.uNivel.value = f(.2); filtro.uCentro.value = [0.0, 0.0];
		}
	}

	function acabar():Void
	{
		limpiar();
		musica.stop();
		FlxG.sound.list.remove(musica, true);
		musica.destroy();
		habla.stop();
		FlxG.sound.list.remove(habla, true);
		habla.destroy();
		if (ambiente != null) { ambiente.stop(); FlxG.sound.list.remove(ambiente, true); ambiente.destroy(); }
		FlxG.cameras.remove(camara);
		FlxG.cameras.remove(camTexto);
		active = visible = false;
		alive = exists = false;
		if (alAcabar != null) alAcabar();
	}
}
