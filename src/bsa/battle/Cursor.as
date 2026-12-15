package bsa.battle
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.loc.Loc;
   import engine.battle.ability.def.BattleAbilityTag;
   import engine.battle.board.def.BattleDeploymentAreas;
   import engine.battle.board.model.BattleBoard;
   import engine.battle.board.model.IBattleBoardTrigger;
   import engine.battle.board.model.IBattleEntity;
   import engine.battle.board.IsoBattleRectangleUtils;
   import engine.battle.board.view.BattleBoardView;
   import engine.landscape.view.DisplayObjectWrapper;
   import flash.geom.Point;
   import engine.battle.fsm.BattleTurn;
   import engine.tile.Tile;
   import engine.tile.def.TileRect;

   /** The tile the player is on, how it moves and how the tile is spoken. */
   public class Cursor
   {
      public var x:int;

      public var y:int;

      /** The board the cursor is on; a new one starts it afresh. */
      private var board:BattleBoard;

      /**
       * The cursor's tile on screen, for anyone watching: a copy of the
       * game's own hover-tile graphic, which it only shows in gamepad mode.
       */
      private var marker:DisplayObjectWrapper;

      /** The board view the marker is drawn on. */
      private var markerView:BattleBoardView;

      /** The last jump: where it landed, where it came from, and whether Backspace has been pressed since. */
      private var jumped:Object;

      /** Puts the cursor on a new board: on the acting unit, else the first of the player's. */
      public function sync():void
      {
         Grid.measure();
         if (board == Battle.board)
            return;
         board = Battle.board;
         if (!board)
            return;
         x = (Grid.left + Grid.right) / 2;
         y = (Grid.top + Grid.bottom) / 2;
         var start:Vector.<IBattleEntity> = Battle.order();
         if (start.length)
            place(start[0]);
      }

      /** Moves to a unit without speaking; stays put if already on one of its tiles. */
      public function place(e:IBattleEntity):void
      {
         if (!e || !e.rect)
            return;
         // Even staying put is a new start for the scanner (a new turn).
         moves++;
         if (e.rect.contains(x, y))
            return;
         x = e.rect.left;
         y = e.rect.front;
      }

      public function go(e:IBattleEntity):void
      {
         place(e);
         look();
         say();
      }

      /** Goes to a unit, remembering where from for Backspace. */
      public function jumpTo(e:IBattleEntity):void
      {
         var fromX:int = x;
         var fromY:int = y;
         place(e);
         jumpFrom(fromX, fromY);
         look();
         say();
      }

      /** Goes to a tile, remembering where from for Backspace. */
      /** How often the cursor has been moved, or put on a unit (a new turn): the scanner starts over after each. */
      public var moves:int;

      public function jump(toX:int, toY:int):void
      {
         var fromX:int = x;
         var fromY:int = y;
         x = toX;
         y = toY;
         moves++;
         jumpFrom(fromX, fromY);
         look();
         say();
      }

      /** Jumps in a row go back to where the first one started. */
      private function jumpFrom(fromX:int, fromY:int):void
      {
         if (jumped && !jumped.returned && jumped.x == fromX && jumped.y == fromY)
         {
            fromX = jumped.fromX;
            fromY = jumped.fromY;
         }
         jumped = {x: x, y: y, fromX: fromX, fromY: fromY, returned: false};
      }

      /** Back to where the cursor was before the last jump; again, back to the jump. */
      public function back():void
      {
         if (!jumped)
         {
            Speech.say(Loc.t("battle.scan_none"));
            return;
         }
         var to:Object = jumped;
         jumped = {x: to.fromX, y: to.fromY, fromX: x, fromY: y, returned: true};
         move(to.fromX, to.fromY);
      }

      public function move(toX:int, toY:int):void
      {
         x = toX;
         y = toY;
         moves++;
         look();
         say();
      }

      public function step(dx:int, dy:int):void
      {
         if (!Grid.contains(x + dx, y + dy))
         {
            Speech.say(Loc.t("battle.edge"));
            return;
         }
         move(x + dx, y + dy);
      }

      public function say():void
      {
         Speech.say(describe());
      }

      /** Shows the tile on screen too, for anyone watching: centered and marked. */
      private function look():void
      {
         try
         {
            if (Grid.tile(x, y) && BattleBoardView.instance)
               BattleBoardView.instance.centerOnBoardPoint(x + 0.5, y + 0.5);
            mark();
         }
         catch (e:Error)
         {
            Log.error("board camera failed", e);
         }
      }

      private function mark():void
      {
         var v:BattleBoardView = BattleBoardView.instance;
         if (v != markerView)
            unmark();
         if (!v || !v.isoOverlay || !Grid.tile(x, y))
         {
            if (marker)
               marker.visible = false;
            return;
         }
         if (!marker)
         {
            var asset:String = v.board.assets.mouse_hover_tile;
            // The game keeps one of these for its own hover; room for ours too.
            v.bitmapPool.addPool(asset, 1, 2);
            marker = v.bitmapPool.pop(asset);
            if (!marker)
               return;
            marker.name = "bsa_cursor";
            markerView = v;
            v.isoOverlay.addChild(marker);
         }
         marker.visible = true;
         var p:Point = IsoBattleRectangleUtils.getIsoPointScreenPoint(v.units, x + 0.5, y + 0.5);
         marker.x = int(p.x - marker.width / 2);
         marker.y = int(p.y - marker.height / 2);
      }

      /** Takes the marker off the board. */
      public function dispose():void
      {
         unmark();
      }

      private function unmark():void
      {
         if (!marker)
            return;
         try
         {
            marker.removeFromParent();
            // Gone with its board when a battle ended under the marker.
            if (markerView && markerView.bitmapPool)
               markerView.bitmapPool.reclaim(marker);
         }
         catch (e:Error)
         {
            Log.error("cursor marker cleanup failed", e);
         }
         marker = null;
         markerView = null;
      }

      /** An ability is being aimed at tiles, and this one is in its range. */
      private static function aimed(x:int, y:int):Boolean
      {
         var t:BattleTurn = Battle.turn;
         var tile:Tile = Grid.tile(x, y);
         return t && t._ability && t._ability.def.targetRule.isTile && tile && t.hasInRangeTile(tile);
      }

      private static function deployable(x:int, y:int):Boolean
      {
         if (!Battle.deploying || !Grid.tile(x, y))
            return false;
         var areas:BattleDeploymentAreas = Grid.deployment(Battle.party.getMember(0));
         return areas && areas.area.hasTile(Grid.tile(x, y).location);
      }

      public function describe():String
      {
         if (!Battle.board)
            return "";
         var aiming:Boolean = Battle.turn && Battle.turn._ability != null;
         var e:IBattleEntity = Grid.at(x, y, Battle.aimingAtFallen);
         var parts:Array = [];
         if (e && Battle.marked(e) || !e && standsMarked(x, y))
            parts.push(Loc.t("battle.marked"));
         if (e)
            parts.push(occupant(e, aiming));
         else if (Grid.blocked(x, y))
            parts.push(Loc.t("battle.blocked"));
         else
            parts.push(ground(aiming));
         for each (var g:IBattleBoardTrigger in Grid.triggers(x, y))
            parts.push(Units.trigger(g));
         var text:String = Loc.list(parts);
         return text ? Loc.t("battle.at", {tile: text, where: Grid.coords(x, y)}) : Grid.coords(x, y);
      }

      /** A tutorial's marked tile, or one of those a large unit moving there would cover. */
      private static function standsMarked(x:int, y:int):Boolean
      {
         var t:Tile = Battle.markedTile;
         return t && Battle.actor && Battle.actor.rect && Grid.rectAt(Battle.actor, t).contains(x, y);
      }

      private function occupant(e:IBattleEntity, aiming:Boolean):String
      {
         var parts:Array = [];
         if (e == Battle.actor)
            parts.push(Loc.t("battle.acting"));
         if (Battle.deploying && e == Battle.fsm.interact)
            parts.push(Loc.t("battle.held"));
         if (!e.alive)
            parts.push(Loc.t("battle.fallen"));
         parts.push(Units.sided(e), Units.condition(e), Loc.list(Units.effects(e)));
         if (!Battle.canStrike)
            return Loc.list(parts);
         if (aiming)
         {
            if (Battle.turn._ability.targetSet.hasTarget(e))
               parts.push(Loc.t("battle.targeted"));
            else if (Battle.turn._inRange[e] || aimed(x, y))
               parts.push(Loc.t("battle.in_range"));
         }
         else if (e.attackable && e.team != Battle.actor.team)
         {
            parts.push(reachText(e));
            if (Battle.hits(e))
               for each (var tag:BattleAbilityTag in [BattleAbilityTag.ATTACK_STR, BattleAbilityTag.ATTACK_ARM])
               {
                  var a:Object = Units.attack(tag, e);
                  if (a)
                     parts.push(Units.attackText(tag, a));
               }
         }
         return Loc.list(parts);
      }

      /**
       * Whether the acting unit can attack an enemy: "in range" from where
       * it stands, "in reach" with the willpower a walk there costs, or null.
       */
      public static function reachText(e:IBattleEntity):String
      {
         if (!Battle.canStrike || !e.attackable || !Battle.actor || e.team == Battle.actor.team)
            return null;
         if (Battle.hits(e))
            return Loc.t("battle.in_range");
         var cost:int = Grid.reach(e);
         return cost >= 0 ? Loc.list([Loc.t("battle.in_reach"), willpower(cost)]) : null;
      }

      private function ground(aiming:Boolean):String
      {
         var parts:Array = [];
         if (aiming)
         {
            var here:Tile = Grid.tile(x, y);
            if (Battle.turn._ability.targetSet.hasTile(here))
               parts.push(Loc.t("battle.targeted"));
            else if (aimed(x, y))
               parts.push(Loc.t("battle.in_range"));
            return Loc.list(parts);
         }
         if (deployable(x, y))
            parts.push(Loc.t("battle.deploy_tile"));
         var t:Tile = Grid.landing(x, y);
         if (!t)
            return Loc.list(parts);
         if (t == Battle.turn.move.wayPointTile)
            parts.push(Loc.t("battle.waypoint"));
         parts.push(Loc.t("battle.reachable"), willpower(Grid.moveCost(Battle.actor, Grid.steps(t))), spans(t));
         if (Battle.canStrike)
         {
            var near:Vector.<IBattleEntity> = Grid.targetsFrom(t);
            if (near.length)
               parts.push(Loc.t("battle.can_attack", {names: Units.names(near)}));
         }
         return Loc.list(parts);
      }

      public static function willpower(cost:int):String
      {
         return cost > 0 ? Loc.t("battle.willpower_cost", {count: cost}) : null;
      }

      /** Which corner of a large unit this tile would be, when not the usual north-west. */
      private function spans(landing:Tile):String
      {
         if (landing.x == x && landing.y == y)
            return null;
         var r:TileRect = Grid.rectAt(Battle.actor, landing);
         var south:Boolean = y > r.front;
         var east:Boolean = x > r.left;
         if (south)
            return east ? Loc.t("battle.corner_se") : Loc.t("battle.corner_sw");
         return east ? Loc.t("battle.corner_ne") : Loc.t("battle.corner_nw");
      }
   }
}
