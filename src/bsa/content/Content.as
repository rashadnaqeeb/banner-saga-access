package bsa.content
{
   import bsa.core.Game;

   /**
    * What the mod knows about each game's content, from the running game's
    * own class (Saga1, Saga2 or Saga3). The text is in the string tables:
    * saga<n>.json for descriptions, ui.json for the mod's own wording.
    *
    * Scene descriptions: their text is "cine.<key>"; times are milliseconds.
    *
    * Videos: lines at times on the video's own clock.
    *
    * Scenes: a beat starts when an action of the given type (and id) starts
    * in the given happening, optionally only in a scene whose url contains
    * scene. Its lines are timed from that moment; a line with "when" is
    * said only if every saga variable named there has that value. Lines due
    * together are said as one. A beat with "once" is said once per launch.
    * Timed lines still waiting when the scene changes are dropped.
    */
   public class Content
   {
      private static const GAMES:Array = [null, Saga1, Saga2, Saga3];

      /** Keyed by a piece of the video's file name. */
      public static function get VIDEOS():Object
      {
         return game.VIDEOS;
      }

      /**
       * Travel scenes, keyed by the scene file's name: [distance along the
       * road, key, and either "region" for a line about a whole stretch, or
       * for a landmark the stop it leads to]. Distances are the game's road
       * locations (close_* stops, depart_* where the road resumes after
       * one). Landmarks come a little before their stop, as they come into
       * view, and arriving anywhere before the stop says them again. A
       * stretch starts between a stop and where the road resumes after it,
       * so coming back from the town or camp says the new stretch. A line
       * with neither (weather) is only said in passing. See Road.
       */
      public static function get ROADS():Object
      {
         return game.ROADS;
      }

      /** In-engine scenes: see above. */
      public static function get SCENES():Array
      {
         return game.SCENES;
      }

      /**
       * Scenes said without F2 on every visit, like the serpent's stage that
       * opens chapter 5 of the first game (a conversation backdrop, see
       * ConvoScreen).
       */
      public static function get AUTO():Array
      {
         return game.AUTO;
      }

      /** Scenes the game uses for many places, whose descriptions are generic: F2 only. */
      public static function get SHARED():Array
      {
         return game.SHARED;
      }

      /**
       * Story lines said once the battle screen is up (after loading and its
       * announcement), by battle scene, like Ludin's first sight of the dredge.
       */
      public static function get BATTLE_INTROS():Object
      {
         return game.BATTLE_INTROS;
      }

      /** Characters shown with another's portrait ("hero.<id>"), by id. */
      public static function get PORTRAITS():Object
      {
         return game.PORTRAITS;
      }


      private static function get game():Object
      {
         return GAMES[Game.SAGA];
      }
   }
}
