package;

import flixel.FlxG;
import flixel.addons.transition.FlxTransitionableState;
import flixel.util.FlxTimer;

/**
 * Al terminar "old friend" el juego se cierra solo; al volver a abrirlo
 * empieza directamente "one friend one enemy", sin pasar por el título.
 **/
class ForcedRestart
{
	static inline var TRIGGER:String = 'old-friend';
	static inline var NEXT:String = 'one friend one enemy';

	/** Se llama al acabar una canción. Devuelve true si el juego se va a cerrar. **/
	public static function songEnded():Bool
	{
		#if sys
		if (Paths.formatToSongPath(PlayState.SONG.song) != TRIGGER)
			return false;

		// En modo historia la lista ya viene sin la canción terminada
		var playlist:Array<String> = PlayState.isStoryMode ? PlayState.storyPlaylist.copy() : [];
		if (playlist.length < 1)
			playlist = [NEXT];

		FlxG.save.data.forcedRestart = {
			playlist: playlist,
			story: PlayState.isStoryMode,
			week: PlayState.storyWeek,
			difficulties: CoolUtil.difficulties.copy(),
			difficulty: PlayState.storyDifficulty,
			score: PlayState.campaignScore,
			misses: PlayState.campaignMisses
		};
		FlxG.save.flush();

		// Las mandíbulas se cierran y, cuando acaba el mordisco, se cierra el juego
		CustomFadeTransition.finishCallback = function()
		{
			new FlxTimer().start(0.6, function(tmr:FlxTimer)
			{
				#if desktop
				Discord.DiscordClient.shutdown();
				#end
				Sys.exit(0);
			});
		};
		CustomFadeTransition.nextCamera = PlayState.instance.camOther;
		FlxG.state.openSubState(new CustomFadeTransition(0.6, false));
		return true;
		#else
		return false;
		#end
	}

	/** Se llama al arrancar. Devuelve true si había una canción pendiente y ya se está cargando. **/
	public static function resume():Bool
	{
		var pending:Dynamic = FlxG.save.data.forcedRestart;
		if (pending == null)
			return false;

		// Se borra antes de nada: si algo falla, el próximo arranque es normal
		FlxG.save.data.forcedRestart = null;
		FlxG.save.flush();

		try
		{
			var playlist:Array<String> = pending.playlist;
			PlayState.isStoryMode = pending.story;
			WeekData.reloadWeekFiles(PlayState.isStoryMode);
			PlayState.storyWeek = pending.week;
			WeekData.setDirectoryFromWeek(WeekData.getCurrentWeek());

			CoolUtil.difficulties = pending.difficulties;
			PlayState.storyDifficulty = pending.difficulty;
			PlayState.storyPlaylist = playlist;
			PlayState.campaignScore = pending.score;
			PlayState.campaignMisses = pending.misses;

			var song:String = Paths.formatToSongPath(playlist[0]);
			PlayState.SONG = Song.loadFromJson(song + CoolUtil.getDifficultyFilePath(), song);
		}
		catch (e:Dynamic)
		{
			trace('No se pudo reanudar: ' + e);
			WeekData.loadTheFirstEnabledMod();
			return false;
		}

		#if ACHIEVEMENTS_ALLOWED
		Achievements.loadAchievements();
		#end
		// PlayState da por hecho que FlxG.sound.music existe durante la cuenta atrás
		if (FlxG.sound.music == null)
			FlxG.sound.playMusic(Paths.music('freakyMenu1'), 0);

		FlxTransitionableState.skipNextTransIn = true;
		LoadingState.loadAndSwitchState(new PlayState());
		return true;
	}
}
