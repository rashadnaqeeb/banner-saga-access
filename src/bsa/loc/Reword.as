package bsa.loc
{
   import bsa.core.Game;
   import bsa.core.Text;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;

   /**
    * The game's instructions are worded for the mouse ("click the tile",
    * "drag the icons"). The ones that matter have the mod's own wording,
    * "tutorial.<token>" in the string table, the token being from the game's
    * TUTORIAL or GUI table, which all three games share: text the game shows
    * is matched against each token's translation and replaced.
    */
   public class Reword
   {
      /** The mod's wording of text the game shows, or the text itself. */
      public static function text(shown:String):String
      {
         var l:Locale = Game.locale;
         if (!l || !shown)
            return shown;
         var s:String = squash(shown);
         for each (var token:String in Loc.keys("tutorial."))
            if (squash(Text.plain(l.translate(LocaleCategory.TUTORIAL, token, true))) == s
               || squash(Text.plain(l.translate(LocaleCategory.GUI, token, true))) == s)
               return Loc.t("tutorial." + token);
         return shown;
      }

      /** Letters only: the game re-wraps the text it shows. */
      private static function squash(s:String):String
      {
         return s ? s.replace(/\s+/g, "") : "";
      }
   }
}
