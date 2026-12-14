package bsa.story
{
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.loc.Loc;
   import bsa.screens.Screen;
   import engine.saga.Saga;

   /**
    * What a place or battlefield looks like: "place.<scene id>" for towns,
    * villages, godstones, camps and the map, "battlefield.<scene id>" for
    * battles. F2 reads the one showing (see ScreenManager.description).
    * A place listed in AUTO would also be said by itself, once a visit.
    */
   public class Scenery
   {
      /**
       * Said without F2: only the serpent's stage, which opens chapter 5 (a
       * conversation backdrop, see ConvoScreen). Settlements are F2 only:
       * they come back after every battle and visit.
       */
      public static const AUTO:Array = ["stg_snake"];

      /** The scene showing, by id, and whether it's a battle. */
      private var id:String;

      private var battle:Boolean;

      /** The scene showing, and whether it has been dealt with. */
      private var url:String;

      private var done:Boolean;

      /** The place last arrived at; leaving for anywhere but a battle ends the visit. */
      private var visit:String;

      public function tick(showing:Screen):void
      {
         battle = Battle.running && Battle.board != null;
         var s:Saga = Game.config ? Game.config.saga : null;
         // The saga doesn't record battle scenes; their board knows its own.
         var now:String = battle ? battleUrl() : s ? s.sceneUrl : null;
         id = idOf(now);
         if (now != url)
         {
            url = now;
            done = false;
         }
         if (done || !id || !showing || showing.loading || battle)
            return;
         if (showing.key != "scene" && showing.key != "map")
            return;
         done = true;
         if (id == visit)
            return;
         visit = id;
         if (AUTO.indexOf(id) >= 0 && text)
            Speech.say(text, true);
      }

      /** What the place or battlefield showing looks like, or null. */
      public function get text():String
      {
         if (!id)
            return null;
         if (battle)
            return Loc.has("battlefield." + id) ? Loc.t("battlefield." + id) : null;
         return Loc.has("place." + id) ? Loc.t("place." + id) : null;
      }

      /** "vlg_strand" from a scene's url. */
      public static function idOf(url:String):String
      {
         var m:Array = url ? url.match(/([a-z0-9_]+)\.json/) : null;
         return m ? m[1] : null;
      }

      private static function battleUrl():String
      {
         return Battle.board._scene && Battle.board._scene._def ? Battle.board._scene._def.url : null;
      }
   }
}
