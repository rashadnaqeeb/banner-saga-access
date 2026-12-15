package bsa.story
{
   import bsa.content.Content;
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
    * Unique places (towns, godstones) and battlefields are also said by
    * themselves the first time they come up in a launch; shared scenes
    * (camps, villages and wilds that stand for many) only on F2.
    */
   public class Scenery
   {
      /** Unique places and battlefields described this launch. */
      private var described:Object = {};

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
         if (done || !id || !showing || showing.loading)
            return;
         if (battle)
         {
            if (showing.key != "battle")
               return;
            done = true;
            if (!described[id] && Content.SHARED.indexOf(id) < 0 && text)
            {
               described[id] = true;
               Speech.say(text, true);
            }
            if (Content.BATTLE_INTROS[id])
               Speech.say(Loc.t("cine." + Content.BATTLE_INTROS[id]), true);
            return;
         }
         // A unique place, said once a launch: on arrival, or before the
         // conversation that some open with straight away.
         if (!described[id] && Content.SHARED.indexOf(id) < 0 && Loc.has("place." + id) && (showing.key == "scene" || showing.key == "convo"))
         {
            described[id] = true;
            Speech.say(text, true);
         }
         if (showing.key != "scene" && showing.key != "map")
            return;
         done = true;
         if (id == visit)
            return;
         visit = id;
         if (Content.AUTO.indexOf(id) >= 0 && text)
            Speech.say(text, true);
      }

      /** What the place or battlefield showing looks like, or null. */
      public function get text():String
      {
         if (!id)
            return null;
         if (battle)
            return Loc.has("battlefield." + id) ? Loc.t("battlefield." + id) : null;
         // The map darkens: in game 2 from the goodbyes at Fiskivik, in game 3 from chapter 20.
         var saga:Saga = Game.config.saga;
         if (id == "map_camp" && saga)
         {
            // Darker at chapters 13 and 15; nothing in play sets 14.
            var dark:int = Game.SAGA == 2 ? saga.getVarInt("map_s2") : 0;
            if (dark >= 15)
               return Loc.t("place." + id + "_s15");
            if (dark >= 13)
               return Loc.t("place." + id + "_s13");
            if (dark >= 12)
               return Loc.t("place." + id + "_s2");
            if (Game.SAGA == 3 && saga.getVarInt("curr_chapter") >= 20)
               return Loc.t("place." + id + "_late");
         }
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
