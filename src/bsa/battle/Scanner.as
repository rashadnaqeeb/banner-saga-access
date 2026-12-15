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
    * press scans afresh. The lists are ordered from where the cursor is: any
    * move (arrows, jumping to a result, Space to the acting unit, a new turn
    * putting it on the next unit) starts them over. Enemies say whether the
    * acting unit can reach them.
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

      /** The cursor's moves count when the lists were last ordered. */
      private var moves:int;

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
         cursor.jump(r.x, r.y);
      }

      private function result():Object
      {
         if (!list)
            return null;
         var found:Array = results();
         var i:int = indexOf(found);
         return i < 0 ? null : found[i];
      }

      /** Starts the lists over from where the cursor is now (Space, on the acting unit). */
      public function reset():void
      {
         originX = cursor.x;
         originY = cursor.y;
         moves = cursor.moves;
         current = {};
      }

      /** Starts over from the cursor if it has moved since, even back onto the same tile, or a turn began. */
      private function anchor():void
      {
         if (cursor.moves == moves)
            return;
         reset();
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
               out.push(entry(e.id, Loc.list([Units.sided(e), Units.condition(e), enemies ? Cursor.reachText(e) : null]), e.rect));
         return out;
      }

      private function marks():Array
      {
         var t:Tile = Battle.markedTile;
         if (t)
            return [entry("mark", Loc.t("battle.marked"), t.rect)];
         var out:Array = [];
         if (!Battle.deploying)
            return out;
         // Each patch of the deployment area, free or not, is its own
         // result, at its nearest free tile.
         var areas:BattleDeploymentAreas = Grid.deployment(Battle.party.getMember(0));
         var left:Object = {};
         for each (var l:TileLocation in areas.area.locations)
            left[l.x + "," + l.y] = [l.x, l.y];
         for (var start:String in left)
         {
            var tile:Array = left[start];
            if (!tile)
               continue;
            var queue:Array = [tile];
            delete left[start];
            var best:Array = null;
            var nearest:Array = tile;
            // Named by its north-west tile, the same however the patch is walked.
            var first:Array = tile;
            var free:int = 0;
            while (queue.length)
            {
               var c:Array = queue.pop();
               if (c[1] < first[1] || c[1] == first[1] && c[0] < first[0])
                  first = c;
               if (distance(c) < distance(nearest))
                  nearest = c;
               if (!Grid.at(c[0], c[1]))
               {
                  free++;
                  if (!best || distance(c) < distance(best))
                     best = c;
               }
               for each (var d:Array in [[1, 0], [-1, 0], [0, 1], [0, -1]])
               {
                  var k:String = (c[0] + d[0]) + "," + (c[1] + d[1]);
                  if (left[k])
                  {
                     queue.push(left[k]);
                     delete left[k];
                  }
               }
            }
            best ||= nearest;
            out.push({key: "deploy" + first[0] + "," + first[1], label: Loc.t("battle.deploy_tiles", {count: free}), x: best[0], y: best[1]});
         }
         return out;
      }

      private function distance(tile:Array):int
      {
         return Math.abs(tile[0] - originX) + Math.abs(tile[1] - originY);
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
