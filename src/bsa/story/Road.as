package bsa.story
{
   import bsa.content.Content;
   import bsa.core.Game;
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.loc.Loc;
   import engine.saga.Saga;

   /**
    * Describes the land the caravan crosses (Content.ROADS), by how far it has
    * come along the road (saga.travelLocator.travel_position), never by
    * time: the caravan stops for events and camps, and its speed changes.
    *
    * A landmark line is said as the caravan passes its point. Arriving
    * mid-road (a load, leaving camp or a town, a chapter starting mid-road)
    * says the landmark passed whose stop is still ahead, else the stretch
    * line ("region") the caravan is in. Every line is said once per game
    * loaded, so opening the map or camping and coming back repeats nothing;
    * F2 says the line for where the caravan is at any time. Nothing is said while another screen (a pop-up, a
    * battle) covers the road; passed lines wait for it to close.
    */
   public class Road
   {
      /** A jump this far between polls is a placement, not travel. */
      private static const JUMP:Number = 400;

      private var saga:Saga;

      /** The Content.ROADS name of the road showing, or null. */
      private var road:String;

      private var last:Number = -1;

      private var pending:Array = [];

      /** The line to say on arriving, if not heard yet. */
      private var arrival:String;

      /** Lines said, by road and key, for the game loaded. */
      private var said:Object = {};

      public function tick(sceneShowing:Boolean):void
      {
         var s:Saga = Game.config ? Game.config.saga : null;
         if (s != saga)
         {
            saga = s;
            said = {};
            leave();
         }
         var name:String = s ? roadOf(s.sceneUrl) : null;
         if (name != road)
            leave();
         // Placement and loading happen behind other screens: start tracking
         // only once the road itself is showing.
         if (!name || !sceneShowing)
            return;
         var pos:Number = s.travelLocator ? s.travelLocator.travel_position : -1;
         if (pos < 0)
            return;
         var lines:Array = Content.ROADS[name];
         if (road == null || Math.abs(pos - last) > JUMP)
         {
            road = name;
            arrive(lines, pos);
         }
         else if (pos > last)
         {
            for each (var line:Array in lines)
               if (line[0] > last && line[0] <= pos)
                  pending.push(line[1]);
         }
         last = Math.max(last, pos);
         if (arrival)
            say(arrival);
         arrival = null;
         for each (var key:String in pending)
            say(key);
         pending = [];
      }

      /** On the road at pos: what's coming into view, else the stretch it's in. */
      private function arrive(lines:Array, pos:Number):void
      {
         Log.info("road: " + road + " at " + int(pos));
         last = pos;
         pending = [];
         arrival = where(lines, pos);
      }

      /** The landmark passed whose stop is still ahead, else the stretch's line. */
      private static function where(lines:Array, pos:Number):String
      {
         var region:Array = null;
         var ahead:Array = null;
         for each (var line:Array in lines)
            if (line[0] <= pos)
            {
               if (line[2] == "region")
                  region = line;
               else if (line[2] is Number && pos < line[2])
                  ahead = line;
            }
         var here:Array = ahead || region;
         return here ? here[1] : null;
      }

      /** F2 on the road: the line for where the caravan is, or null. */
      public function get text():String
      {
         if (!road || last < 0)
            return null;
         var key:String = where(Content.ROADS[road], last);
         return key ? Loc.t("cine." + key) : null;
      }

      private function say(key:String):void
      {
         var id:String = road + ":" + key;
         if (said[id])
            return;
         said[id] = true;
         Speech.say(Loc.t("cine." + key), true);
      }

      private function leave():void
      {
         road = null;
         last = -1;
         pending = [];
         arrival = null;
      }

      private static function roadOf(url:String):String
      {
         if (!url)
            return null;
         for (var name:String in Content.ROADS)
            if (url.indexOf("/" + name + ".") >= 0)
               return name;
         return null;
      }
   }
}
