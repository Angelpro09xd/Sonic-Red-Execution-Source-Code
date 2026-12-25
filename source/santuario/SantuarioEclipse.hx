package santuario;

import flixel.FlxG;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import santuario.SantuarioShaders;

/**
 * Escenario por capas con shaders: el santuario del eclipse o la forja orbital.
 * Cada canción define sus ambientes y golpes en `data/<cancion>/escena.json` (en compases).
 * Todo se calcula a partir de la posición de la canción (en compases), así que
 * aguanta pausas, saltos de tiempo y reinicios sin desincronizarse.
 */
@:access(PlayState)
class SantuarioEclipse
{
	var compas:Float = 1200; // ms que dura un compás de 4/4
	var desfase:Float = 50; // ms hasta el primer tiempo de la canción
	static inline var CAM_Y:Float = 330;
	static inline var ZOOM_MIN:Float = 0.33;

	// Ambientes: cielo(3) horizonte(3) nebulosa(3) luz(3) runas(3) | corona aurora estrellas tunel revelar noche | brillo rayos saturacion vineta calor | luzPersonajes zoom
	static var NEGRO = [.02,.02,.06, .03,.05,.10, .10,.12,.25, .5,.8,1., .2,.9,.9,  0.,.0,.7,0,0,.35,  .5,0.,.8,1.,0,  .10,.40];
	static var OCASO = [.05,.04,.16, .12,.22,.38, .25,.30,.60, .55,.85,1., .25,.95,.90, .45,1.,1.,0,0,1.,  .7,.5,1.05,.7,0,  .62,.40];
	static var VACIO = [.01,.01,.03, .03,.02,.06, .06,.04,.14, .5,.45,.9, .20,.95,.90,  .30,0,.7,0,0,.75,  .8,.35,.85,.9,0,  .24,.46];
	static var BRASA = [.07,.00,.03, .34,.03,.06, .40,.04,.09, 1.,.30,.20, 1.,.35,.25,  .7,0,.5,0,0,.8,  .8,.6,.95,1.,.4,  .40,.44];
	static var ROJO  = [.10,.00,.03, .55,.05,.07, .60,.05,.10, 1.,.32,.20, 1.,.38,.28,  1.05,0,.5,0,0,1.,  .8,.75,1.1,.75,.35,  .90,.42];
	static var SUBE  = [.12,.01,.14, .70,.14,.22, .65,.12,.34, 1.,.50,.30, 1.,.62,.35,  1.1,.2,.7,.35,0,1.,  .85,.85,1.1,.8,.5,  .92,.46];
	static var CORO  = [.13,.02,.22, .85,.25,.32, .70,.20,.50, 1.,.72,.35, 1.,.80,.42,  1.15,.3,.9,.35,0,1.,  .9,1.,1.15,.6,.1,  1.,.385];
	static var SUENO = [.02,.05,.14, .08,.30,.38, .14,.34,.46, .60,1.,.92, .35,1.,.90,  .7,1.25,1.2,0,0,1.,  .9,.7,1.05,.7,0,  .72,.44];
	static var GOLPE = [.02,.00,.02, .20,.00,.03, .24,.00,.04, 1.,.12,.12, 1.,.20,.20,  .85,0,.2,0,0,.85,  1.,1.,.45,1.2,.6,  .75,.47];
	static var COSMOS= [.03,.01,.12, .30,.10,.60, .35,.20,.90, .75,.80,1., .55,.95,1.,  1.25,1.1,1.3,1.,0,1.,  1.,1.1,1.2,.6,.1,  1.,.37];
	static var ALBA  = [.16,.24,.48, 1.,.60,.42, .50,.32,.36, 1.,.82,.55, 1.,.90,.60,  1.15,.25,.35,0,1.,1.,  1.,1.2,1.1,.45,0,  1.,.40];

	static var ORBITA = [.02,.04,.12, .15,.42,.85, .12,.20,.50, 1.,.62,.25, 1.,.68,.32,  .55,1.,1.2,0,0,1.,  .7,.4,1.05,.6,0,  .74,.40];
	static var ALARMA = [.08,.02,.03, .75,.20,.10, .50,.12,.08, 1.,.42,.12, 1.,.45,.18,  1.1,0,.5,0,0,1.,  .85,.8,1.1,.75,.35,  .92,.42];
	static var FUNDIR = [.09,.03,.02, .95,.45,.12, .60,.28,.08, 1.,.70,.25, 1.,.75,.35,  1.2,.2,.8,.3,0,1.,  .9,1.,1.15,.6,.4,  1.,.39];
	static var HIPER  = [.05,.02,.16, .45,.25,1., .40,.20,.80, .55,.85,1., .55,.92,1.,  1.3,1.,1.2,1.,0,1.,  1.,1.1,1.2,.6,.1,  1.,.37];

	static var HONDO  = [.00,.05,.10, .02,.20,.28, .05,.22,.30, .55,.95,.90, .30,1.,.86,  .6,.7,.9,0,0,1.,  .8,.6,1.05,.75,.05,  .66,.42];
	static var MAREA  = [.00,.07,.18, .02,.38,.52, .05,.40,.55, .45,1.,.95, .35,1.,.90,  1.1,1.15,1.2,.55,0,1.,  .95,.9,1.15,.6,.12,  .96,.385];
	static var CORAL  = [.10,.03,.20, .45,.16,.42, .60,.18,.45, 1.,.62,.72, 1.,.60,.75,  1.2,1.2,1.2,.35,1.,1.,  1.,1.,1.18,.55,.05,  1.,.37];
	static var FOSA   = [.00,.01,.04, .01,.05,.12, .02,.06,.14, .30,.55,.85, .25,.90,1.,  .22,.25,.9,0,.6,.8,  .9,.25,.75,1.,.15,  .34,.46];
	static var MINUTERO=[.05,.03,.09, .22,.13,.22, .16,.09,.18, 1.,.80,.45, 1.,.80,.40,  .55,.2,.8,0,0,1.,  .75,.5,1.,.8,0,  .66,.43];
	static var LATON  = [.10,.04,.12, .50,.24,.16, .36,.15,.20, 1.,.78,.36, 1.,.80,.36,  .95,.5,.6,0,0,1.,  .85,.75,1.1,.65,.05,  .92,.41];
	static var FERIA  = [.18,.02,.14, .78,.20,.16, .55,.10,.22, 1.,.74,.32, 1.,.76,.30,  1.2,.9,.7,1.,0,1.,  1.,1.,1.18,.6,.10,  1.,.38];
	static var MADRUGADA=[.02,.04,.14, .14,.18,.40, .10,.12,.30, .72,.82,1., .75,.85,1.,  .6,.3,1.2,0,1.,1.,  .85,.6,.85,.75,0,  .68,.45];
	static var CRISTAL= [.03,.03,.10, .14,.15,.38, .20,.14,.40, .62,.72,1., .70,.80,1.,  .7,.7,1.1,.1,0,1.,  .85,.55,1.,.75,0,  .74,.42];
	static var ROTO   = [.10,.00,.05, .48,.03,.16, .50,.04,.24, 1.,.24,.40, 1.,.30,.46,  1.15,1.1,.8,.7,1.,1.,  1.,.85,1.12,.7,.3,  .94,.385];
	static var DOBLE  = [.01,.05,.12, .05,.30,.42, .10,.26,.44, .32,.95,1., .40,.95,1.,  1.05,1.2,1.,.35,0,1.,  .95,.75,1.1,.65,.15,  .92,.41];
	static var INFINITO=[.08,.02,.16, .50,.12,.55, .50,.12,.60, 1.,.45,.85, 1.,.55,.90,  1.3,1.3,1.3,1.,.5,1.,  1.05,1.1,1.25,.5,.12,  1.,.365];

	/** Escenario de cada `curStage`: carpeta de imágenes. **/
	static var MUNDOS:Map<String, String> = [
		'santuario-eclipse' => 'santuario', 'forja-orbital' => 'forja', 'catedral-hundida' => 'hundida', 'torre-trece' => 'torre', 'sala-espejos' => 'espejo',
		'orfanato' => 'orfanato', 'teatro' => 'teatro', 'trigal' => 'trigal', 'canal' => 'canal', 'osario' => 'osario', 'cinta' => 'cinta',
		'puente' => 'puente', 'cementerio' => 'cementerio', 'diluvio' => 'diluvio'
	];

	/** Qué capas mueve el aire: altura de la raíz (1 = nace abajo; negativo = cuelga desde arriba), amplitud y velocidad. **/
	static var VIENTO:Map<String, Array<Float>> = [
		'puente/cristales' => [.36, .010, 1.3], 'puente/frente' => [.95, .020, 1.1], 'cementerio/cristales' => [.72, .006, 1.], 'cementerio/frente' => [.6, .012, .9],
		'diluvio/cristales' => [.95, .008, 1.7], 'diluvio/ruinas' => [.95, .006, 1.5], 'diluvio/frente' => [.95, .016, 1.6],
		'trigal/cristales' => [1, .007, 1.5], 'trigal/ruinas' => [1, .007, 1.3], 'trigal/frente' => [1, .018, 1.7],
		'cinta/cristales' => [-1, .012, .9], 'cinta/ruinas' => [1, .006, .8], 'cinta/frente' => [1, .024, 1.1], 'canal/frente' => [.7, .014, .8],
		'hundida/frente' => [.95, .020, .7], 'teatro/ruinas' => [-1, .005, .7], 'teatro/frente' => [1, .008, 2.], 'torre/ruinas' => [-1, .004, .7], 'orfanato/ruinas' => [-1, .004, .6]
	];
	/** Capas que flotan enteras. **/
	static var FLOTAN:Array<String> = ['espejo/cristales', 'espejo/frente', 'santuario/cristales', 'santuario/ruinas'];

	public static function viento(mundo:String, capa:String):VientoShader
	{
		var d = VIENTO.get(mundo + '/' + capa);
		if (d == null || !ClientPrefs.shaders) return null;
		var v = new VientoShader();
		v.uRaiz.value = [d[0]]; v.uAmp.value = [d[1]]; v.uVel.value = [d[2]]; v.uTime.value = [0.]; v.uBeat.value = [0.];
		return v;
	}

	public static function existe(stage:String):Bool return MUNDOS.exists(stage);

	static var AMBIENTES:Map<String, Array<Float>> = [
		'negro' => NEGRO, 'ocaso' => OCASO, 'vacio' => VACIO, 'brasa' => BRASA, 'rojo' => ROJO, 'sube' => SUBE, 'coro' => CORO, 'sueno' => SUENO,
		'golpe' => GOLPE, 'cosmos' => COSMOS, 'alba' => ALBA, 'orbita' => ORBITA, 'alarma' => ALARMA, 'fundir' => FUNDIR, 'hiper' => HIPER,
		'hondo' => HONDO, 'marea' => MAREA, 'coral' => CORAL, 'fosa' => FOSA, 'minutero' => MINUTERO, 'laton' => LATON, 'feria' => FERIA, 'madrugada' => MADRUGADA,
		'cristal' => CRISTAL, 'roto' => ROTO, 'doble' => DOBLE, 'infinito' => INFINITO,
		// Cara B: cada mundo tiene sus intensidades, de calma (0) a clímax (3)
		'orfanato0' => [0.028, 0.022, 0.055, 0.11, 0.065, 0.12, 0.1, 0.055, 0.11, 0.833, 0.612, 0.697, 1., 0.6, 0.74, 0.42, 0.35, 0.9, 0., 0., 0.92, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'orfanato1' => [0.05, 0.04, 0.1, 0.22, 0.13, 0.24, 0.2, 0.11, 0.22, 0.98, 0.72, 0.82, 1., 0.6, 0.74, 0.8, 0.75, 0.9, 0.08, 0., 1., 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'orfanato2' => [0.06, 0.048, 0.12, 0.275, 0.163, 0.3, 0.24, 0.132, 0.264, 0.98, 0.72, 0.82, 1., 0.6, 0.74, 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'orfanato3' => [0.16, 0.01, 0.07, 0.55, 0.08, 0.22, 0.45, 0.05, 0.2, 1., 0.5, 0.62, 1., 0.35, 0.52, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'teatro0' => [0.039, 0.011, 0.017, 0.15, 0.045, 0.035, 0.13, 0.05, 0.035, 0.85, 0.68, 0.391, 1., 0.8, 0.42, 0.42, 0.35, 0.9, 0., 0., 0.92, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'teatro1' => [0.07, 0.02, 0.03, 0.3, 0.09, 0.07, 0.26, 0.1, 0.07, 1., 0.8, 0.46, 1., 0.8, 0.42, 0.8, 0.75, 0.9, 0.08, 0., 1., 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'teatro2' => [0.084, 0.024, 0.036, 0.375, 0.112, 0.088, 0.312, 0.12, 0.084, 1., 0.8, 0.46, 1., 0.8, 0.42, 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'teatro3' => [0.2, 0.01, 0.02, 0.66, 0.07, 0.05, 0.55, 0.08, 0.06, 1., 0.62, 0.34, 1., 0.52, 0.28, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'trigal0' => [0.066, 0.017, 0.017, 0.28, 0.1, 0.035, 0.18, 0.05, 0.025, 0.85, 0.476, 0.17, 1., 0.52, 0.18, 0.42, 0.35, 0.9, 0., 0., 0.92, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'trigal1' => [0.12, 0.03, 0.03, 0.56, 0.2, 0.07, 0.36, 0.1, 0.05, 1., 0.56, 0.2, 1., 0.52, 0.18, 0.8, 0.75, 0.9, 0.08, 0., 1., 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'trigal2' => [0.144, 0.036, 0.036, 0.7, 0.25, 0.088, 0.432, 0.12, 0.06, 1., 0.56, 0.2, 1., 0.52, 0.18, 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'trigal3' => [0.22, 0.01, 0.01, 0.8, 0.16, 0.03, 0.6, 0.07, 0.03, 1., 0.36, 0.12, 1., 0.32, 0.12, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'canal0' => [0.006, 0.017, 0.044, 0.025, 0.08, 0.14, 0.03, 0.08, 0.14, 0.408, 0.748, 0.85, 0.46, 0.9, 1., 0.42, 0.35, 0.9, 0., 0., 0.92, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'canal1' => [0.01, 0.03, 0.08, 0.05, 0.16, 0.28, 0.06, 0.16, 0.28, 0.48, 0.88, 1., 0.46, 0.9, 1., 0.8, 0.75, 0.9, 0.08, 0., 1., 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'canal2' => [0.012, 0.036, 0.096, 0.062, 0.2, 0.35, 0.072, 0.192, 0.336, 0.48, 0.88, 1., 0.46, 0.9, 1., 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'canal3' => [0.08, 0.01, 0.12, 0.1, 0.22, 0.5, 0.42, 0.05, 0.32, 0.55, 0.95, 1., 1., 0.28, 0.55, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'osario0' => [0.028, 0.022, 0.022, 0.12, 0.085, 0.06, 0.1, 0.065, 0.05, 0.85, 0.629, 0.34, 1., 0.72, 0.36, 0.42, 0.35, 0.9, 0., 0., 0.92, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'osario1' => [0.05, 0.04, 0.04, 0.24, 0.17, 0.12, 0.2, 0.13, 0.1, 1., 0.74, 0.4, 1., 0.72, 0.36, 0.8, 0.75, 0.9, 0.08, 0., 1., 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'osario2' => [0.06, 0.048, 0.048, 0.3, 0.213, 0.15, 0.24, 0.156, 0.12, 1., 0.74, 0.4, 1., 0.72, 0.36, 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'osario3' => [0.14, 0.03, 0.01, 0.55, 0.22, 0.08, 0.45, 0.12, 0.05, 1., 0.6, 0.24, 1., 0.46, 0.2, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'cinta0' => [0.033, 0.006, 0.017, 0.16, 0.025, 0.04, 0.13, 0.02, 0.04, 0.85, 0.255, 0.238, 1., 0.28, 0.26, 0.42, 0.35, 0.9, 0., 0., 0.92, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'cinta1' => [0.06, 0.01, 0.03, 0.32, 0.05, 0.08, 0.26, 0.04, 0.08, 1., 0.3, 0.28, 1., 0.28, 0.26, 0.8, 0.75, 0.9, 0.08, 0., 1., 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'cinta2' => [0.072, 0.012, 0.036, 0.4, 0.062, 0.1, 0.312, 0.048, 0.096, 1., 0.3, 0.28, 1., 0.28, 0.26, 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'cinta3' => [0.05, 0., 0.06, 0.26, 0.01, 0.1, 0.22, 0.01, 0.16, 1., 0.34, 0.34, 1., 0.22, 0.3, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'cinta4' => [0.26, 0.34, 0.62, 1., 0.7, 0.5, 0.95, 0.62, 0.6, 1., 0.9, 0.7, 1., 0.88, 0.62, 1., 0.35, 0.5, 0.05, 0., 1.05, 0.95, 0.9, 1.08, 0.35, 0.02, 1., 0.4],
		'puente0' => [0.2, 0.12, 0.34, 1., 0.46, 0.34, 0.85, 0.38, 0.42, 1., 0.74, 0.42, 1., 0.74, 0.38, 0.72, 0.6, 1., 0., 0., 1., 0.55, 0.5, 1., 0.75, 0.05, 0.78, 0.42],
		'puente1' => [0.2, 0.12, 0.34, 1., 0.46, 0.34, 0.85, 0.38, 0.42, 1., 0.74, 0.42, 1., 0.74, 0.38, 0.6, 0.75, 0.9, 0.08, 0., 1., 0.6, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'puente2' => [0.24, 0.144, 0.408, 1.25, 0.575, 0.425, 1.02, 0.456, 0.504, 1., 0.74, 0.42, 1., 0.74, 0.38, 1.1, 1.05, 1., 0.45, 0.25, 1., 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'puente3' => [0.14, 0.01, 0.1, 0.75, 0.08, 0.16, 0.6, 0.05, 0.18, 1., 0.36, 0.24, 1., 0.3, 0.26, 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'cementerio0' => [0.017, 0.022, 0.066, 0.06, 0.065, 0.15, 0.07, 0.06, 0.16, 0.595, 0.663, 0.85, 0.62, 0.72, 1., 0.42, 0.35, 0.9, 0., 0., 1.25, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'cementerio1' => [0.03, 0.04, 0.12, 0.12, 0.13, 0.3, 0.14, 0.12, 0.32, 0.7, 0.78, 1., 0.62, 0.72, 1., 0.8, 0.75, 0.9, 0.08, 0., 1.25, 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'cementerio2' => [0.036, 0.048, 0.144, 0.15, 0.163, 0.375, 0.168, 0.144, 0.384, 0.7, 0.78, 1., 0.62, 0.72, 1., 1.1, 1.05, 1., 0.45, 0.25, 1.35, 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'cementerio3' => [0.1, 0., 0.03, 0.4, 0.03, 0.09, 0.36, 0.02, 0.1, 1., 0.4, 0.42, 1., 0.22, 0.28, 1.3, 1.25, 1.2, 1., 1., 1.35, 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37],
		'diluvio0' => [0.017, 0.039, 0.061, 0.065, 0.13, 0.165, 0.07, 0.125, 0.165, 0.629, 0.782, 0.85, 0.62, 0.9, 1., 0.42, 0.35, 0.9, 0., 0., 1.5, 0.7, 0.25, 0.85, 0.95, 0.02, 0.58, 0.45],
		'diluvio1' => [0.03, 0.07, 0.11, 0.13, 0.26, 0.33, 0.14, 0.25, 0.33, 0.74, 0.92, 1., 0.62, 0.9, 1., 0.8, 0.75, 0.9, 0.08, 0., 1.5, 0.82, 0.6, 1., 0.75, 0.05, 0.78, 0.42],
		'diluvio2' => [0.036, 0.084, 0.132, 0.163, 0.325, 0.413, 0.168, 0.3, 0.396, 0.74, 0.92, 1., 0.62, 0.9, 1., 1.1, 1.05, 1., 0.45, 0.25, 1.35, 0.95, 0.9, 1.12, 0.6, 0.12, 0.94, 0.395],
		'diluvio3' => [0.03, 0.03, 0.1, 0.16, 0.16, 0.42, 0.22, 0.16, 0.44, 0.9, 0.88, 1., 0.8, 0.76, 1., 1.3, 1.25, 1.2, 1., 1., 1., 1.03, 1.1, 1.2, 0.55, 0.22, 1., 0.37]
	];

	var linea:Array<{b:Float, m:Array<Float>, d:Float, n:String}> = [];
	var grandes:Array<Float> = [];
	var medianos:Array<Float> = [];
	var golpes:Array<Float> = [];
	var focos:Array<Array<Float>> = [];
	var intro:Float = 4;
	var fin:Float = 9999;
	var despierta:Float = 0;
	var asciende:Array<Float> = [];
	var nombre:String = '';
	var lema:String = '';
	var carpeta:String = 'santuario';

	public var fondo:FlxGroup = new FlxGroup();
	public var frente:FlxGroup = new FlxGroup();

	/** Quien canta sin ser rival ni jugador: `invitado` en escena.json, y sus versos en versos.json. **/
	var invitado:Character;
	var inv:Dynamic;
	var invVersos:Array<redui.Versos.Verso> = [];

	var game:PlayState;
	var cielo:Dynamic;
	var nubes:Array<NubesShader> = [];
	var lente:LenteShader;
	var luces:Array<FlxSprite> = [];
	var capas:Array<{s:FlxSprite, y:Float, sube:Float, flota:Bool, tinte:Float}> = [];
	var chispas:Array<{s:FlxSprite, x:Float, y:Float, v:Float, f:Float, e:Float}> = [];
	var rocas:Array<{s:FlxSprite, a:Float, r:Float, y:Float, v:Float, z:Float}> = [];
	var impactos:Array<FlxSprite> = [];
	public var actores:Actores;
	var vientos:Array<VientoShader> = [];
	var sombraBf:FlxSprite;
	var sombraDad:FlxSprite;
	var bandas:Array<FlxSprite> = [];
	var titulo:FlxGroup;

	var act:Array<Float>;
	var tiempo:Float = 0;
	var pulso:Float = 0;
	var onda:Float = 9;
	var ondaFuerza:Float = 0;
	var destello:Float = 0;
	var ultimo:Float = -99;
	var subida:Float = 0;
	var dadY:Float = 0;
	var dadX:Float = 0;
	var empujeX:Float = 0;
	var empujeY:Float = 0;
	var turnoDad:Bool = false;
	var duo:Float = 0;
	var ultDad:Float = -99999;
	var ultBf:Float = -99999;
	var listo:Bool = false;
	var tituloVisto:Bool = false;

	public function new(game:PlayState)
	{
		this.game = game;
		act = NEGRO.copy();
		leerEscena(MUNDOS.exists(PlayState.curStage) ? MUNDOS.get(PlayState.curStage) : 'santuario');
		var simple:Bool = ClientPrefs.lowQuality;

		var c:FlxSprite = new FlxSprite();
		if (ClientPrefs.shaders) {
			c.makeGraphic(1280, 720, FlxColor.WHITE, false, 'santuario_cielo');
			var f = nuevoCielo(carpeta);
			cielo = f; c.shader = f;
		} else c.loadGraphic(Paths.image(carpeta + '/cielo_fijo'));
		c.scale.set(1 / ZOOM_MIN, 1 / ZOOM_MIN);
		c.scrollFactor.set();
		fondo.add(c);

		capa(fondo, 'islas', 0, 90, 2.0, .14, 520);
		var niebla:Bool = carpeta == 'santuario';
		if (!simple && niebla) nube(fondo, 760, .22, 520);
		capa(fondo, 'cristales', 0, 60, 1.75, .32, 620);
		if (niebla) nube(fondo, 1130, .5, 900);
		if (!simple) capa(fondo, 'ruinas', 0, 140, 1.85, .72, 0);
		if (!simple) for (i in 0...12) roca(fondo, i, false);
		capa(fondo, 'arena', 0, 1205, 1.5, 1, 0);
		if (inv != null) {
			var lib = redui.Versos.leer(PlayState.SONG.song);
			if (lib != null) invVersos = lib.versos.filter(function(v) return v.q == inv.voz);
			sombra(inv.x, 935, 1.1);
			invitado = new Character(0, 0, inv.quien);
			if (inv.escala != null) invitado.scale.scale(inv.escala);
			invitado.x = inv.x - invitado.frameWidth / 2; // sin updateHitbox: la escala sale del centro
			invitado.y = inv.pies - invitado.frameHeight * (1 + invitado.scale.y) / 2;
			invitado.alpha = 0;
			frente.add(invitado);
		}
		sombraBf = sombra(-800, 935, 1.25);
		sombraDad = sombra(720, 960, 1.9);

		for (i in 0...4) {
			var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image(carpeta + '/impacto'));
			s.blend = ADD; s.alpha = 0; s.antialiasing = ClientPrefs.globalAntialiasing;
			impactos.push(s); frente.add(s);
		}
		if (!simple) for (i in 0...5) roca(frente, i + 20, true);
		for (i in 0...(simple ? 20 : 64)) chispa(i);
		if (!simple) capa(frente, 'frente', 0, 520, 1.75, 1.35, 0);
	}

	/** El shader de cielo de cada mundo. **/
	public static function nuevoCielo(mundo:String):flixel.system.FlxAssets.FlxShader
	{
		return switch (mundo) {
			case 'forja': new ForjaShader();
			case 'hundida': new HundidaShader();
			case 'torre': new TorreShader();
			case 'espejo': new EspejoShader();
			case 'orfanato': new OrfanatoShader();
			case 'teatro': new TeatroShader();
			case 'trigal': new TrigalShader();
			case 'canal': new CanalShader();
			case 'osario': new OsarioShader();
			case 'cinta': new CintaShader();
			case 'puente': new PuenteShader();
			case 'cementerio': new CementerioShader();
			case 'diluvio': new DiluvioShader();
			default: new CieloShader();
		};
	}

	function leerEscena(mundo:String):Void
	{
		carpeta = mundo;
		nombre = PlayState.SONG.song;
		compas = 240000 / PlayState.SONG.bpm;
		var d:Dynamic = null;
		#if sys
		var ruta:String = 'data/' + Paths.formatToSongPath(PlayState.SONG.song) + '/escena.json';
		for (r in [#if MODS_ALLOWED Paths.modFolders(ruta), #end Paths.getPreloadPath(ruta)])
			if (d == null && sys.FileSystem.exists(r)) {
				try { d = haxe.Json.parse(sys.io.File.getContent(r)); }
				catch (e:Dynamic) { trace('escena.json no válido: ' + e); }
			}
		#end
		if (d == null) {
			var base:Array<Array<Float>> = switch (mundo) {
				case 'forja': [ORBITA, ALARMA];
				case 'hundida': [HONDO, MAREA];
				case 'torre': [MINUTERO, FERIA];
				case 'espejo': [CRISTAL, ROTO];
				default: AMBIENTES.exists(mundo + '1') ? [AMBIENTES.get(mundo + '0'), AMBIENTES.get(mundo + '1')] : [OCASO, ROJO];
			};
			linea = [{b: 0, m: base[0], d: 4, n: ''}, {b: 8, m: base[1], d: 1, n: ''}];
			return;
		}
		compas = 240000 / d.bpm;
		desfase = d.desfase;
		if (d.titulo != null) nombre = d.titulo;
		if (d.lema != null) lema = d.lema;
		if (d.intro != null) intro = d.intro;
		if (d.fin != null) fin = d.fin;
		if (d.despierta != null) despierta = d.despierta;
		if (d.asciende != null) asciende = d.asciende;
		if (d.grandes != null) grandes = d.grandes;
		if (d.medianos != null) medianos = d.medianos;
		if (d.golpes != null) golpes = d.golpes;
		if (d.focos != null) focos = d.focos;
		inv = d.invitado;
		var l:Array<Dynamic> = d.linea;
		for (e in l) if (AMBIENTES.exists(e[1])) linea.push({b: e[0], m: AMBIENTES.get(e[1]), d: Math.max(.05, e[2]), n: e[1]});
	}

	inline function img(s:FlxSprite, n:String):FlxSprite
	{
		s.loadGraphic(Paths.image(carpeta + '/' + n));
		s.antialiasing = ClientPrefs.globalAntialiasing;
		return s;
	}

	/** Coloca un sprite para que quede centrado en (cx, cy) cuando la cámara está en reposo, sea cual sea su parallax. **/
	function poner(s:FlxSprite, cx:Float, cy:Float, esc:Float, sf:Float):Void
	{
		s.scale.set(esc, esc);
		s.scrollFactor.set(sf, sf);
		s.x = cx - s.frameWidth / 2 + (0 - FlxG.width / 2) * (sf - 1);
		s.y = cy - s.frameHeight / 2 + (CAM_Y - FlxG.height / 2) * (sf - 1);
	}

	function capa(g:FlxGroup, n:String, cx:Float, cy:Float, esc:Float, sf:Float, sube:Float):Void
	{
		var s = img(new FlxSprite(), n);
		poner(s, cx, cy, esc, sf);
		g.add(s);
		var l = img(new FlxSprite(), n + '_luz');
		poner(l, cx, cy, esc, sf);
		l.blend = ADD;
		g.add(l);
		luces.push(l);
		var v = viento(carpeta, n);
		if (v != null) { s.shader = v; l.shader = v; vientos.push(v); }
		capas.push({s: s, y: s.y, sube: sube, flota: FLOTAN.indexOf(carpeta + '/' + n) >= 0, tinte: n == 'arena' ? 1.25 : n == 'cristales' ? .8 : 1});
		capas.push({s: l, y: l.y, sube: sube, flota: FLOTAN.indexOf(carpeta + '/' + n) >= 0, tinte: 0});
	}

	function nube(g:FlxGroup, cy:Float, sf:Float, sube:Float):Void
	{
		if (!ClientPrefs.shaders) return;
		var s:FlxSprite = new FlxSprite().makeGraphic(1280, 360, FlxColor.WHITE, false, 'santuario_nubes');
		poner(s, 0, cy, 3.9, sf);
		var sh = new NubesShader();
		s.shader = sh;
		nubes.push(sh);
		g.add(s);
		capas.push({s: s, y: s.y, sube: sube, flota: false, tinte: 0});
	}

	function sombra(x:Float, y:Float, e:Float):FlxSprite
	{
		var s = img(new FlxSprite(), 'sombra');
		poner(s, x, y, e, 1);
		fondo.add(s);
		return s;
	}

	function roca(g:FlxGroup, i:Int, delante:Bool):Void
	{
		var s = img(new FlxSprite(), 'roca' + (i % 3));
		s.scale.set(FlxG.random.float(.5, 1.25), 0);
		s.scale.y = s.scale.x;
		g.add(s);
		rocas.push({s: s, a: i * 2.4, r: FlxG.random.float(1500, 2050), y: FlxG.random.float(-350, 1050), v: FlxG.random.float(.05, .13), z: delante ? 1 : -1});
	}

	function chispa(i:Int):Void
	{
		var s = img(new FlxSprite(), 'chispa');
		s.blend = ADD;
		frente.add(s);
		chispas.push({s: s, x: FlxG.random.float(-2300, 2300), y: FlxG.random.float(-900, 1500), v: FlxG.random.float(60, 260), f: FlxG.random.float(0, 6.28), e: FlxG.random.float(.25, .95)});
	}

	/** Se llama cuando los personajes y las cámaras ya existen. **/
	public function empezar():Void
	{
		if (inv != null && inv.rival != null) game.dad.x += inv.rival; // le hace sitio
		dadX = game.dad.x;
		dadY = game.dad.y;
		if (ClientPrefs.shaders) {
			lente = new LenteShader();
			var filtro:ShaderFilter = new ShaderFilter(lente);
			filtro.blendMode = NORMAL; // si queda en null, OpenFL lo lee como ADD y el HUD pierde los negros
			game.camGame.setFilters([filtro]);
		}
		for (i in 0...2) {
			var b:FlxSprite = new FlxSprite(0, i == 0 ? 0 : FlxG.height - 84).makeGraphic(FlxG.width, 84, FlxColor.BLACK);
			b.cameras = [game.camOther];
			b.scrollFactor.set();
			bandas.push(b);
			game.add(b);
		}
		game.camHUD.alpha = 0;
		game.snapCamFollowToPos(0, -250);
		actores = new Actores(this, game);
		listo = true;
		update(0);
	}

	function mostrarTitulo():Void
	{
		tituloVisto = true;
		titulo = new FlxGroup();
		game.add(titulo);
		var datos:Array<Dynamic> = [[nombre.toUpperCase(), 92, 425, 0xFFFFFFFF], [lema.toUpperCase(), 32, 535, FlxColor.fromRGBFloat(act[12], act[13], act[14])]];
		for (i in 0...datos.length) {
			var t:FlxText = new FlxText(0, datos[i][2], FlxG.width, datos[i][0]);
			t.setFormat(Paths.font('BarlowCondensed-BlackItalic.ttf'), datos[i][1], datos[i][3], CENTER, OUTLINE, 0xCC05020E);
			t.borderSize = 3;
			t.cameras = [game.camOther];
			t.scrollFactor.set();
			t.antialiasing = ClientPrefs.globalAntialiasing;
			t.alpha = 0;
			t.x = i == 0 ? -90 : 90;
			titulo.add(t);
			FlxTween.tween(t, {x: 0, alpha: 1}, 1.1, {ease: FlxEase.quartOut, startDelay: i * .18});
			FlxTween.tween(t, {x: i == 0 ? 70 : -70, alpha: 0}, .9, {ease: FlxEase.quartIn, startDelay: 3.6 + i * .1, onComplete: function(_) { t.kill(); }});
		}
	}

	inline function f(v:Float):Array<Float> return [v];

	function ambiente(bar:Float, dt:Float):Void
	{
		var de = NEGRO; var a = NEGRO; var k = 1.0;
		for (e in linea) {
			if (bar < e.b) break;
			de = a; a = e.m; k = FlxMath.bound((bar - e.b) / e.d, 0, 1);
		}
		k = k * k * (3 - 2 * k);
		for (i in 0...act.length) act[i] = de[i] + (a[i] - de[i]) * k;
	}

	function golpe(fuerza:Float, x:Float = .5, y:Float = .5):Void
	{
		onda = 0;
		ondaFuerza = fuerza;
		if (lente != null) lente.uWaveAt.value = [x, y];
		if (ClientPrefs.camZooms) {
			game.camGame.zoom += .035 * fuerza;
			game.camHUD.zoom = Math.min(1.05, game.camHUD.zoom + .03 * fuerza);
		}
		game.camGame.shake(.006 * fuerza, .16 + .12 * fuerza);
	}

	/** Eventos que ocurren una vez al cruzar cierto punto de la canción. **/
	function eventos(ant:Float, bar:Float):Void
	{
		inline function cruza(p:Float):Bool return ant < p && bar >= p;
		for (g in grandes) if (cruza(g)) { golpe(1.7); destello = ClientPrefs.flashing ? .85 : .12; }
		for (m in medianos) if (cruza(m)) { golpe(.8); destello = Math.max(destello, ClientPrefs.flashing ? .28 : .05); }
		for (m in golpes) if (cruza(m)) { golpe(.9, .68, .62); destello = Math.max(destello, ClientPrefs.flashing ? .18 : 0); }
		var t0T:Float = Math.min(4, intro * .35);
		if (!tituloVisto && bar >= t0T && bar < t0T + 2) mostrarTitulo();

		// latido
		var t0 = Math.floor(ant * 4); var t1 = Math.floor(bar * 4);
		if (t1 != t0 && bar >= 0) {
			var fuerte:Bool = act[26] > .85;
			var calma:Bool = act[26] < .8 || bar < intro;
			if (!calma) pulso = (t1 % 2 == 0 || act[18] > .2) ? 1 : .45;
			else if (t1 % 4 == 0) pulso = .5;
			if (ClientPrefs.camZooms && t1 % 4 == 0 && fuerte && bar >= intro && bar < fin) {
				game.camGame.zoom += .010;
				game.camHUD.zoom += .018;
			}
		}
	}

	public function update(dt:Float):Void
	{
		if (!listo) return;
		tiempo += dt;
		var bar:Float = (Conductor.songPosition - desfase) / compas;
		ambiente(bar, dt);
		if (bar > ultimo && bar - ultimo < 1.5) eventos(ultimo, bar);
		ultimo = bar;

		var vel:Float = game.playbackRate;
		pulso *= Math.exp(-dt * 6.5 * vel);
		destello *= Math.exp(-dt * 5.5);
		onda += dt * 1.55;
		ondaFuerza *= Math.exp(-dt * 1.9);
		empujeX *= Math.exp(-dt * 5);
		empujeY *= Math.exp(-dt * 5);

		var meta:Float = asciende.length > 1 && bar >= asciende[0] && bar < asciende[1] ? 1 : 0;
		subida += (meta - subida) * (1 - Math.exp(-dt * 1.6));

		camara(bar);
		personajes(bar, dt);
		decorado(dt);
		if (invitado != null) acompanar(bar);
		sombreadores();
	}

	function acompanar(bar:Float):Void
	{
		invitado.alpha = FlxMath.bound((bar - inv.desde) / 1.5, 0, 1);
		invitado.color = game.boyfriend.color;
		var canta:Bool = false;
		for (v in invVersos) if (bar >= v.b && bar < v.f) {
			canta = true;
			for (i in 0...v.p.length) if (invUlt < v.p[i] && bar >= v.p[i]) invitado.playAnim(['singLEFT', 'singUP', 'singRIGHT', 'singDOWN'][(i + Std.int(v.b)) % 4], true);
		}
		if (!canta && Math.floor(bar * 2) != Math.floor(invUlt * 2)) invitado.dance();
		invUlt = bar;
	}

	var invUlt:Float = 0;

	function camara(bar:Float):Void
	{
		var x:Float = 0; var y:Float = CAM_Y; var z:Float = act[27];
		var ahora = Conductor.songPosition;
		var ambos:Bool = ahora - ultDad < 900 && ahora - ultBf < 900;
		duo += ((ambos ? 1 : 0) - duo) * .04;
		var foco:Array<Float> = null;
		for (q in focos) if (bar >= q[0] && bar < q[1]) foco = q;
		if (bar < intro) { // descenso desde el cielo hasta la arena
			var k = FlxEase.sineInOut(FlxMath.bound((bar - 1) / Math.max(1, intro - 2), 0, 1));
			y = -300 + (CAM_Y + 300) * k;
			z = .60 + (.41 - .60) * k;
		} else if (foco != null) { // [desde, hasta, x, y, zoom, x final, zoom final]
			var k = FlxEase.quadInOut(FlxMath.bound((bar - foco[0]) / (foco[1] - foco[0]), 0, 1));
			x = foco[2] + (foco[5] - foco[2]) * k; y = foco[3]; z = foco[4] + (foco[6] - foco[4]) * k;
		} else if (bar >= fin) { y = 120; z = .40; }
		else {
			x = (turnoDad ? 250 : -210) * (1 - duo);
			y = CAM_Y + (turnoDad ? -20 : 50) * (1 - duo);
			z += (turnoDad ? .012 : .02) * (1 - duo);
		}
		game.camFollow.set(x + empujeX, y + empujeY);
		game.defaultCamZoom = Math.max(z, ZOOM_MIN + .02);
		if (bar > -4) game.camZooming = true;

		var hud:Float = FlxMath.bound((bar - intro + 2) / 1.5, 0, 1);
		if (bar >= fin) hud = 1 - FlxMath.bound((bar - fin) * 1.2, 0, 1);
		game.camHUD.alpha = hud;
		var cine:Float = (bar < intro || bar >= fin || foco != null || act[26] > .7 && act[26] < .73) ? 1 : 0;
		for (i in 0...bandas.length) {
			var fuera:Float = i == 0 ? -86 : FlxG.height + 2;
			var dentro:Float = i == 0 ? (hud > 0 ? -34 : 0) : FlxG.height - (hud > 0 ? 50 : 84);
			bandas[i].y += ((cine > 0 ? dentro : fuera) - bandas[i].y) * .07;
		}
	}

	function personajes(bar:Float, dt:Float):Void
	{
		var dad = game.dad; var bf = game.boyfriend;
		var luz = act[26];
		// el guardián duerme hundido hasta que el riff lo despierta
		var duerme:Float = despierta > 0 ? 1 - FlxEase.quartInOut(FlxMath.bound((bar - despierta) / 5, 0, 1)) : 0;
		if (bar >= fin) duerme = FlxEase.sineInOut(FlxMath.bound((bar - fin) / 2.6, 0, 1)) * .35;
		dad.y = dadY + duerme * 420 + Math.sin(tiempo * 1.9) * 22;
		dad.x = dadX + Math.sin(tiempo * 1.1) * 12;
		dad.alpha = despierta > 0 ? FlxMath.bound((bar - despierta) / 4, 0, 1) : 1;
		sombraDad.alpha = dad.alpha * .8;
		sombraDad.scale.x = 1.9 - Math.sin(tiempo * 1.9) * .1;
		var r = FlxMath.lerp(act[9], 1, .72); var g = FlxMath.lerp(act[10], 1, .72); var b = FlxMath.lerp(act[11], 1, .72);
		var cb = FlxColor.fromRGBFloat(Math.min(1, r * luz), Math.min(1, g * luz), Math.min(1, b * luz));
		bf.color = cb;
		var ld = Math.max(luz, luz < .5 ? .34 + .2 * pulso : luz);
		dad.color = FlxColor.fromRGBFloat(Math.min(1, r * ld), Math.min(1, g * ld), Math.min(1, b * ld));
		if (actores != null) actores.update(bar, dt);
	}

	function decorado(dt:Float):Void
	{
		for (v in vientos) { v.uTime.value = f(tiempo); v.uBeat.value = f(pulso); }
		var runa = FlxColor.fromRGBFloat(act[12], act[13], act[14]);
		for (i in 0...luces.length) {
			luces[i].color = runa;
			luces[i].alpha = FlxMath.bound(.52 + .10 * Math.sin(tiempo * 1.3 + i * 1.7) + pulso * .48, 0, 1);
		}
		// la piedra y los cristales toman el color del ambiente
		var br:Float = act[20] * (.35 + .5 * act[26]);
		var tr = Math.min(1, br * (.42 + .62 * act[9])); var tg = Math.min(1, br * (.42 + .62 * act[10])); var tb = Math.min(1, br * (.46 + .62 * act[11]));
		for (c in capas) {
			var flota:Float = c.flota ? Math.sin(tiempo * .8 + c.y) * 16 : 0;
			if (c.sube != 0 || c.flota) c.s.y = c.y + subida * c.sube + flota;
			if (c.tinte > 0) c.s.color = FlxColor.fromRGBFloat(Math.min(1, tr * c.tinte), Math.min(1, tg * c.tinte), Math.min(1, tb * c.tinte));
		}

		for (p in chispas) {
			p.y -= p.v * dt * (1 + 2.2 * act[18] + pulso * .8);
			if (p.y < -1000) { p.y = 1450; p.x = FlxG.random.float(-2300, 2300); }
			var pr = p.e;
			p.s.scrollFactor.set(.7 + pr * .6, .7 + pr * .6);
			p.s.x = p.x + Math.sin(tiempo * .8 + p.f) * 70;
			p.s.y = p.y;
			var e = p.e * (1.1 + .35 * pulso);
			p.s.scale.set(e, e * (1 + 2.4 * act[18]));
			p.s.color = runa;
			p.s.alpha = (.35 + .35 * Math.sin(tiempo * 2.2 + p.f * 3)) * Math.min(1, act[20] + .1);
		}
		for (q in rocas) {
			q.a += q.v * dt * (1 + 3 * act[18]);
			q.s.x = Math.cos(q.a) * q.r - 60;
			q.s.y = q.y + Math.sin(tiempo * .9 + q.a * 3) * 34 - pulso * 16 - 60;
			q.s.angle += q.v * dt * 90;
			q.s.visible = q.z > 0 ? Math.sin(q.a) > 0 && Math.abs(q.s.x) > 1050 : true;
			q.s.color = FlxColor.fromRGBFloat(.45 + .55 * act[26], .45 + .55 * act[26], .5 + .5 * act[26]);
		}
		for (s in impactos) if (s.alpha > 0) {
			s.alpha = Math.max(0, s.alpha - dt * 3.4);
			s.scale.x += dt * 4.2;
			s.scale.y = s.scale.x;
			s.angle += dt * 60;
		}
	}

	function v3(i:Int):Array<Float> return [act[i], act[i + 1], act[i + 2]];

	function sombreadores():Void
	{
		if (cielo == null) return;
		cielo.uTime.value = f(tiempo); cielo.uBeat.value = f(pulso);
		cielo.uTop.value = v3(0); cielo.uHorizon.value = v3(3); cielo.uNebula.value = v3(6); cielo.uLight.value = v3(9);
		cielo.uCorona.value = f(act[15]); cielo.uAurora.value = f(act[16]); cielo.uStars.value = f(act[17]);
		cielo.uWarp.value = f(act[18]); cielo.uReveal.value = f(act[19]); cielo.uNight.value = f(act[20]);
		for (i in 0...nubes.length) {
			var n = nubes[i];
			n.uTime.value = f(tiempo + i * 31); n.uBeat.value = f(pulso); n.uShift.value = f(i * 2.7); n.uDense.value = f(1);
			n.uDark.value = [(act[0] * .7 + .02) * act[20], (act[1] * .7 + .015) * act[20], (act[2] * .7 + .03) * act[20]];
			n.uLight.value = [for (c in 0...3) (act[9 + c] * .55 + act[3 + c] * .4) * act[20]];
		}
		if (lente == null) return;
		var z = game.camGame.zoom / ZOOM_MIN;
		lente.uTime.value = f(tiempo);
		lente.uAberr.value = f(.16 + pulso * .28 + act[25] * .35 + destello * 1.4);
		lente.uBloom.value = f(act[21] * (.75 + .35 * pulso)); lente.uRays.value = f(act[22] * (.6 + .3 * pulso));
		lente.uSat.value = f(act[23]); lente.uVig.value = f(act[24]);
		lente.uHeat.value = f(act[25]); lente.uFlash.value = f(destello);
		lente.uWave.value = f(onda); lente.uWaveAmp.value = f(ondaFuerza);
		if (lente.uWaveAt.value == null) lente.uWaveAt.value = [.5, .5];
		lente.uSun.value = [.5, .5 - .17 * z];
		lente.uTint.value = v3(9);
	}

	public function turno(esDad:Bool):Void turnoDad = esDad;

	public function nota(esDad:Bool, dir:Int, larga:Bool):Void
	{
		if (!listo) return;
		if (esDad) ultDad = Conductor.songPosition; else ultBf = Conductor.songPosition;
		if (actores != null) actores.nota(esDad, dir, larga);
		if (larga) return;
		var fz = esDad ? 46 : 34;
		empujeX = dir == 0 ? -fz : dir == 3 ? fz : 0;
		empujeY = dir == 2 ? -fz : dir == 1 ? fz : 0;
		if (!esDad) return;
		// chispazo donde golpea el puño
		var s = impactos.shift();
		impactos.push(s);
		var px = [-960, -560, -690, 690][dir]; var py = [-20, 560, -420, -160][dir];
		s.setPosition(720 + px - 256, 250 + py - 256);
		s.scale.set(.35, .35);
		s.alpha = .8;
		s.color = FlxColor.fromRGBFloat(act[12], act[13], act[14]);
	}
}
