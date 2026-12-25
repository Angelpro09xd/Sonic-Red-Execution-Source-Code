package redui;

/**
 * Idioma de la historia: subtítulos, conversaciones y narrador. Los textos se escriben en español y
 * `data/ingles.json` guarda su traducción, frase a frase; lo que no esté ahí se enseña tal cual.
 */
class Idioma
{
	public static inline var ES:String = 'Español';
	public static inline var EN:String = 'English';

	static var dic:haxe.DynamicAccess<String> = null;

	public static inline function ingles():Bool return ClientPrefs.idioma == EN;

	/** Texto de la interfaz, escrito ya en los dos idiomas. **/
	public static inline function d(es:String, en:String):String return ingles() ? en : es;

	public static function t(s:String):String
	{
		if (s == null || s == '' || !ingles()) return s;
		if (dic == null) {
			dic = {};
			var r = ruta('data/ingles.json');
			#if sys
			if (r != null) try { dic = haxe.Json.parse(sys.io.File.getContent(r)); } catch (e:Dynamic) { trace('ingles.json no válido: ' + e); }
			#end
		}
		var v = dic.get(s);
		return v == null ? s : v;
	}

	/** Grabación del narrador para esa frase, o null si no hay. **/
	public static function voz(nombre:String):openfl.media.Sound
	{
		return sonido('cine/' + (ingles() ? 'en' : 'es') + '/' + nombre);
	}

	/** Un sonido que puede no existir. **/
	public static function sonido(k:String):openfl.media.Sound
	{
		return ruta('sounds/' + k + '.' + Paths.SOUND_EXT) == null ? null : Paths.sound(k);
	}

	static function ruta(f:String):String
	{
		#if sys
		for (r in [#if MODS_ALLOWED Paths.modFolders(f), #end Paths.getPreloadPath(f)]) if (sys.FileSystem.exists(r)) return r;
		#end
		return null;
	}
}
