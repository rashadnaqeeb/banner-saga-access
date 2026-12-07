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
    * Lists what's on the board without walking it, nearest first, in
    * categories and subcategories (after the Songs of Conquest mod). Every
    * command scans afresh. The list is ordered from where the cursor was when
    * the player last moved it themselves; jumping to a result keeps the order.
    */
   public class Scanner
   {
      private var cursor:Cursor;

      private var category:int = 0;

      private var sub:int = 0;

      /** The current result's key, or null before the first one. */
      private var current:String;

      private var originX:int;

      private var originY:int;

      /** Where the last jump put the cursor, and where it came from. */
      private var jumped:Object;

      public function Scanner(cursor:Cursor)
      {
         this.cursor = cursor;
      }

      public function item(step:int):void
      {
         anchor();
         var list:Array = results();
         if (!list.length && !switchCategory(1))
         {
            Speech.say(Loc.t("battle.scan_empty"));
            return;
         }
         list = results();
         var i:int = indexOf(list);
         i = i < 0 ? (step > 0 ? 0 : list.length - 1) : (i + step + list.length) % list.length;
         say(list, i, null);
      }

      public function nextCategory(step:int):void
      {
         originX = cursor.x;
         originY = cursor.y;
         jumped = null;
         if (!switchCategory(step))
         {
            Speech.say(Loc.t("battle.scan_empty"));
            return;
         }
         current = null;
         say(results(), 0, categories()[category].name);
      }

      public function nextSub(step:int):void
      {
         originX = cursor.x;
         originY = cursor.y;
         jumped = null;
         var subs:Array = categories()[category].subs;
         for (var i:int = 0; i < subs.length; i++)
         {
            sub = (sub + step + subs.length) % subs.length;
            if (results().length)
            {
               current = null;
               say(results(), 0, subs[sub].name);
               return;
            }
         }
         Speech.say(Loc.t("battle.scan_empty"));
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

      public function where():void
      {
         var r:Object = result();
         Speech.say(r ? Loc.list([r.label, Grid.directions(cursor.x, cursor.y, r.x, r.y)]) : Loc.t("battle.scan_none"));
      }

      private function result():Object
      {
         var list:Array = results();
         var i:int = indexOf(list);
         return i < 0 ? null : list[i];
      }

      /** Starts over from the cursor if the player has moved it since. */
      private function anchor():void
      {
         if (originX == cursor.x && originY == cursor.y || jumped && jumped.x == cursor.x && jumped.y == cursor.y)
            return;
         originX = cursor.x;
         originY = cursor.y;
         jumped = null;
         current = null;
      }

      private function say(list:Array, i:int, heading:String):void
      {
         var r:Object = list[i];
         current = r.key;
         Speech.say(Loc.list([heading, r.label, Grid.directions(cursor.x, cursor.y, r.x, r.y),
            Loc.t("nav.position", {index: i + 1, count: list.length})]));
      }

      private function indexOf(list:Array):int
      {
         for (var i:int = 0; i < list.length; i++)
            if (list[i].key == current)
               return i;
         return -1;
      }

      private function switchCategory(step:int):Boolean
      {
         var count:int = categories().length;
         for (var i:int = 0; i < count; i++)
         {
            category = (category + step + count) % count;
            sub = 0;
            if (results().length)
               return true;
         }
         return false;
      }

      private function results():Array
      {
         var subs:Array = categories()[category].subs;
         var list:Array = subs[Math.min(sub, subs.length - 1)].items();
         for each (var r:Object in list)
            r.distance = Math.abs(r.x - originX) + Math.abs(r.y - originY);
         list.sortOn(["distance", "key"], [Array.NUMERIC, 0]);
         return list;
      }

      private function categories():Array
      {
         return [
            {name: Loc.t("scan.units"), subs: [
               {name: Loc.t("scan.all"), items: function():Array { return units(true, true); }},
               {name: Loc.t("scan.enemies"), items: function():Array { return units(false, true); }},
               {name: Loc.t("scan.allies"), items: function():Array { return units(true, false); }}]},
            {name: Loc.t("scan.targets"), subs: [
               {name: Loc.t("scan.targets"), items: targets}]},
            {name: Loc.t("scan.ground"), subs: [
               {name: Loc.t("scan.all"), items: function():Array { return marks().concat(hazards(), things(), walls()); }},
               {name: Loc.t("scan.marked"), items: marks},
               {name: Loc.t("scan.hazards"), items: hazards},
               {name: Loc.t("scan.obstacles"), items: function():Array { return things().concat(walls()); }}]}];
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

      private function targets():Array
      {
         var out:Array = [];
         if (Battle.canStrike)
            for each (var e:IBattleEntity in Battle.inRange())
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
