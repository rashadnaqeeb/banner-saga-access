package bsa.battle
{
   import bsa.core.Speech;
   import bsa.loc.Loc;
   import engine.battle.board.def.BattleDeploymentAreas;
   import engine.battle.board.model.IBattleBoardTrigger;
   import engine.battle.board.model.IBattleEntity;
   import engine.tile.Tile;
   import engine.tile.def.TileLocation;
   import engine.tile.def.TileRect;

   /**
    * Lists what's on the board without walking it, nearest first: your units,
    * the enemies, and things on the ground, each list on its own key. Every
    * press scans afresh. The lists are ordered from where the cursor was when
    * the player last moved it themselves; jumping to a result keeps the order.
    */
   public class Scanner
   {
      public static const ALLIES:String = "allies";

      public static const ENEMIES:String = "enemies";

      public static const GROUND:String = "ground";

      private var cursor:Cursor;

      /** The list last read. */
      private var list:String;

      /** Each list's current result key, by list. */
      private var current:Object = {};

      private var originX:int;

      private var originY:int;

      /** Where the last jump put the cursor, and where it came from. */
      private var jumped:Object;

      public function Scanner(cursor:Cursor)
      {
         this.cursor = cursor;
      }

      /** Reads the next or previous result of a list. */
      public function item(which:String, step:int):void
      {
         anchor();
         list = which;
         var found:Array = results();
         if (!found.length)
         {
            Speech.say(Loc.t("battle.scan_empty"));
            return;
         }
         var i:int = indexOf(found);
         i = i < 0 ? (step > 0 ? 0 : found.length - 1) : (i + step + found.length) % found.length;
         var r:Object = found[i];
         current[list] = r.key;
         Speech.say(Loc.list([r.label, Grid.directions(cursor.x, cursor.y, r.x, r.y),
            Loc.t("nav.position", {index: i + 1, count: found.length})]));
      }

      /** Moves the cursor to the current result. */
      public function jump():void
      {
         var r:Object = result();
         if (!r)
         {
            Speech.say(Loc.t("battle.scan_none"));
            return;
         }
         jumped = {x: r.x, y: r.y, fromX: cursor.x, fromY: cursor.y};
         cursor.move(r.x, r.y);
      }

      /** Puts the cursor back where it was before the last jump. */
      public function back():void
      {
         if (!jumped)
         {
            Speech.say(Loc.t("battle.scan_none"));
            return;
         }
         var to:Object = jumped;
         jumped = {x: to.fromX, y: to.fromY, fromX: cursor.x, fromY: cursor.y};
         cursor.move(to.fromX, to.fromY);
      }

      private function result():Object
      {
         if (!list)
            return null;
         var found:Array = results();
         var i:int = indexOf(found);
         return i < 0 ? null : found[i];
      }

      /** Starts over from the cursor if the player has moved it since. */
      private function anchor():void
      {
         if (originX == cursor.x && originY == cursor.y || jumped && jumped.x == cursor.x && jumped.y == cursor.y)
            return;
         originX = cursor.x;
         originY = cursor.y;
         jumped = null;
         current = {};
      }

      private function indexOf(found:Array):int
      {
         for (var i:int = 0; i < found.length; i++)
            if (found[i].key == current[list])
               return i;
         return -1;
      }

      private function results():Array
      {
         var found:Array = list == ALLIES ? units(true, false)
            : list == ENEMIES ? units(false, true)
            : marks().concat(hazards(), things(), walls());
         for each (var r:Object in found)
            r.distance = Math.abs(r.x - originX) + Math.abs(r.y - originY);
         found.sortOn(["distance", "key"], [Array.NUMERIC, 0]);
         return found;
      }

      private function entry(key:String, label:String, r:TileRect):Object
      {
         // The nearest of the tiles it covers.
         var x:int = Math.max(r.left, Math.min(r.right - 1, originX));
         var y:int = Math.max(r.front, Math.min(r.back - 1, originY));
         return {key: key, label: label, x: x, y: y};
      }

      private function units(allies:Boolean, enemies:Boolean):Array
      {
         var out:Array = [];
         for each (var e:IBattleEntity in Battle.entities())
            if (Battle.isUnit(e) && (Battle.isEnemy(e) ? enemies : allies))
               out.push(entry(e.id, Loc.list([Units.sided(e), Units.condition(e)]), e.rect));
         return out;
      }

      private function marks():Array
      {
         var t:Tile = Battle.markedTile;
         if (t)
            return [entry("mark", Loc.t("battle.marked"), t.rect)];
         var out:Array = [];
         if (Battle.deploying)
         {
            var areas:BattleDeploymentAreas = Grid.deployment(Battle.party.getMember(0));
            var free:int = 0;
            var near:TileLocation = null;
            for each (var l:TileLocation in areas.area.locations)
            {
               if (Grid.at(l.x, l.y))
                  continue;
               free++;
               if (!near || Math.abs(l.x - originX) + Math.abs(l.y - originY) < Math.abs(near.x - originX) + Math.abs(near.y - originY))
                  near = l;
            }
            if (near)
               out.push({key: "deploy", label: Loc.t("battle.deploy_tiles", {count: free}), x: near.x, y: near.y});
         }
         return out;
      }

      private function hazards():Array
      {
         var out:Array = [];
         for each (var t:IBattleBoardTrigger in Battle.board.triggers.triggers)
            if (Grid.showing(t))
               out.push(entry("trigger" + t.id, Units.trigger(t) || Loc.t("battle.trigger"), t.rect));
         return out;
      }

      private function things():Array
      {
         var out:Array = [];
         for each (var e:IBattleEntity in Battle.entities())
            if (!Battle.isUnit(e) && (e.collidable || e.interactable))
               out.push(entry(e.id, Loc.list([Units.name(e), Units.condition(e)]), e.rect));
         return out;
      }

      /** Runs of tiles nothing can stand on, each one result at its nearest tile. */
      private function walls():Array
      {
         var out:Array = [];
         var seen:Object = {};
         for (var x:int = Grid.left; x <= Grid.right; x++)
            for (var y:int = Grid.top; y <= Grid.bottom; y++)
            {
               if (seen[x + "," + y] || !wall(x, y))
                  continue;
               var queue:Array = [[x, y]];
               var best:Object = {key: "wall" + x + "," + y, x: x, y: y};
               var size:int = 0;
               seen[x + "," + y] = true;
               while (queue.length)
               {
                  var c:Array = queue.pop();
                  size++;
                  if (Math.abs(c[0] - originX) + Math.abs(c[1] - originY) < Math.abs(best.x - originX) + Math.abs(best.y - originY))
                  {
                     best.x = c[0];
                     best.y = c[1];
                  }
                  for each (var d:Array in [[1, 0], [-1, 0], [0, 1], [0, -1]])
                  {
                     var nx:int = c[0] + d[0];
                     var ny:int = c[1] + d[1];
                     if (!seen[nx + "," + ny] && wall(nx, ny))
                     {
                        seen[nx + "," + ny] = true;
                        queue.push([nx, ny]);
                     }
                  }
               }
               best.label = size > 1 ? Loc.t("battle.blocked_tiles", {count: size}) : Loc.t("battle.blocked");
               out.push(best);
            }
         return out;
      }

      private static function wall(x:int, y:int):Boolean
      {
         if (!Grid.contains(x, y))
            return false;
         var t:Tile = Grid.tile(x, y);
         return !t || !t.getWalkableFor(null);
      }
   }
}
