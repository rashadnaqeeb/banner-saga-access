package bsa.story
{
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import engine.subtitle.Subtitle;
   import engine.subtitle.SubtitleManager;
   import game.cfg.GameConfig;

   /**
    * Reads the game's subtitles, in videos and for voiced narration in
    * scenes, as each line comes up. The game draws them as pictures
    * (GameSubtitlesAdapter), so they're read from the subtitle manager, which
    * holds the line already translated. Only when the voices aren't in the
    * game's language (they're all English) and the game's own subtitle option
    * is on, which the game turns on by itself in every other language.
    * Supertitles (place names over a few videos) aren't read: the videos'
    * descriptions say them.
    */
   public class Subtitles
   {
      /** The languages the voices are in. */
      private static const VOICED:Array = [Loc.FALLBACK];

      /** The line last seen up, so each is read once. */
      private var shown:Subtitle;

      public function tick():void
      {
         var c:GameConfig = Game.config;
         var m:SubtitleManager = c && c.ccs ? c.ccs.subtitle : null;
         var line:Subtitle = m && m.sequence ? m.sequence.current : null;
         if (line == shown)
            return;
         shown = line;
         if (!line || VOICED.indexOf(Loc.language) >= 0)
            return;
         if (!c.globalPrefs || !c.globalPrefs.getPref(GameConfig.PREF_OPTION_CC))
            return;
         Speech.say(Text.clean(m.current), true);
      }
   }
}
