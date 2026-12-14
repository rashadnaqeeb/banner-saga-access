package bsa.battle
{
   import bsa.core.Settings;
   import bsa.loc.Loc;
   import engine.ability.def.AbilityDefLevel;
   import engine.battle.ability.def.BattleAbilityDef;
   import engine.battle.ability.def.BattleAbilityDefLevels;
   import engine.battle.ability.def.BattleAbilityTag;
   import engine.battle.board.def.BattleDeploymentAreas;
   import engine.battle.board.model.BattleBoard;
   import engine.battle.board.model.IBattleBoardTrigger;
   import engine.battle.board.model.IBattleEntity;
   import engine.battle.board.model.IBattleMove;
   import engine.battle.fsm.BattleMove;
   import engine.battle.fsm.BattleTurn;
   import engine.path.PathFloodSolver;
   import engine.path.PathFloodSolverNode;
   import engine.stat.def.StatType;
   import engine.tile.Tile;
   import engine.tile.def.TileLocation;
   import engine.tile.def.TileRect;
   import engine.tile.def.TileRectRange;
   import flash.utils.Dictionary;

   /**
    * The board as a flat grid. The game draws it turned 45 degrees, so the
    * mod straightens it: north (up) is the game's y - 1, the top right of the
    * screen, and east (right) its x + 1, the bottom right. Spoken coordinates
    * count from 0, 0 in the south-west corner.
    */
   public class Grid
   {
      private static var board:BattleBoard;

      public static var left:int;

      public static var right:int;

      public static var top:int;

      public static var bottom:int;

      /** Measures the board; cheap when it's the one already measured. */
      public static function measure():void
      {
         var b:BattleBoard = Battle.board;
         if (!b || b == board)
            return;
         board = b;
         left = top = int.MAX_VALUE;
         right = bottom = int.MIN_VALUE;
         for each (var t:Tile in b.tiles.tiles)
         {
            left = Math.min(left, t.x);
            right = Math.max(right, t.x);
            top = Math.min(top, t.y);
            bottom = Math.max(bottom, t.y);
         }
      }

      public static function contains(x:int, y:int):Boolean
      {
         return x >= left && x <= right && y >= top && y <= bottom;
      }

      public static function tile(x:int, y:int):Tile
      {
         var b:BattleBoard = Battle.board;
         return b ? b.tiles.getTile(x, y) : null;
      }

      public static function coords(x:int, y:int):String
      {
         return Loc.t("battle.coords", {x: x - left, y: bottom - y});
      }

      /** "2 N, 3 E", or "here". */
      public static function directions(fromX:int, fromY:int, x:int, y:int):String
      {
         var out:Array = [];
         var full:Boolean = Settings.on(Settings.LONG_DIRECTIONS);
         if (y < fromY)
            out.push(full ? Loc.t("battle.north_long", {count: fromY - y}) : Loc.t("battle.north", {count: fromY - y}));
         if (y > fromY)
            out.push(full ? Loc.t("battle.south_long", {count: y - fromY}) : Loc.t("battle.south", {count: y - fromY}));
         if (x > fromX)
            out.push(full ? Loc.t("battle.east_long", {count: x - fromX}) : Loc.t("battle.east", {count: x - fromX}));
         if (x < fromX)
            out.push(full ? Loc.t("battle.west_long", {count: fromX - x}) : Loc.t("battle.west", {count: fromX - x}));
         return out.length ? Loc.list(out) : Loc.t("battle.here");
      }

      /** The way to the nearest of a rectangle's tiles. */
      public static function toward(fromX:int, fromY:int, r:TileRect):String
      {
         return directions(fromX, fromY, Math.max(r.left, Math.min(r.right - 1, fromX)), Math.max(r.front, Math.min(r.back - 1, fromY)));
      }

      /** Who stands on a tile: the living first, then the fallen if asked. */
      public static function at(x:int, y:int, fallen:Boolean = false):IBattleEntity
      {
         var b:BattleBoard = Battle.board;
         var thing:IBattleEntity = null;
         if (b)
         {
            for each (var e:IBattleEntity in b.entities)
            {
               if (!(fallen || e.alive) || !Battle.present(e) || !e.rect || !e.rect.contains(x, y))
                  continue;
               if (e.alive && Battle.isUnit(e))
                  return e;
               thing = e;
            }
         }
         return thing;
      }

      /** Nothing can ever stand here: off the board, or a wall, rock or table. */
      public static function blocked(x:int, y:int):Boolean
      {
         var t:Tile = tile(x, y);
         if (!t || !t.getWalkableFor(null))
            return true;
         var e:IBattleEntity = at(x, y);
         return e != null && !Battle.isUnit(e) && e.collidable;
      }

      public static function triggers(x:int, y:int):Vector.<IBattleBoardTrigger>
      {
         var out:Vector.<IBattleBoardTrigger> = new Vector.<IBattleBoardTrigger>();
         var b:BattleBoard = Battle.board;
         if (b && b.triggers)
            for each (var t:IBattleBoardTrigger in b.triggers.triggers)
               if (showing(t) && t.rect.contains(x, y))
                  out.push(t);
         return out;
      }

      /** A trigger the game shows the player, by the rule of its own tooltip. */
      public static function showing(t:IBattleBoardTrigger):Boolean
      {
         return t.def && t.def.visible && t.enabled && !t.expired && t.rect != null
            && !(t.def.incorporeal && !(Battle.actor && Battle.actor.incorporeal));
      }

      public static function range(a:IBattleEntity, b:IBattleEntity):int
      {
         return a.rect && b.rect ? TileRectRange.computeRange(a.rect, b.rect) : int.MAX_VALUE;
      }

      /** Where a unit's tiles would be with its north-west one on a tile. */
      public static function rectAt(e:IBattleEntity, t:Tile):TileRect
      {
         var r:TileRect = e.rect.clone();
         r.setLocation(t.location);
         return r;
      }

      /**
       * The tile the acting unit's north-west corner would move to so that it
       * ends up standing on x, y, or null. A large unit stands with its
       * north-west tile there when it fits, else whichever way does.
       */
      public static function landing(x:int, y:int):Tile
      {
         if (!Battle.canMove)
            return null;
         var m:IBattleMove = Battle.turn.move;
         var flood:PathFloodSolver = m.flood;
         if (!flood)
            return null;
         // A tutorial's tile counts however the unit would cover it.
         var mark:Tile = Battle.markedTile;
         if (mark && (flood.hasResultKey(mark) || mark == m.wayPointTile) && rectAt(Battle.actor, mark).contains(x, y))
            return mark;
         return fit(Battle.actor, x, y, function(t:Tile):Boolean
         {
            return t != m.first && (flood.hasResultKey(t) || t == m.wayPointTile && m.wayPointSteps > 1);
         });
      }

      /** Where a unit being placed would stand to cover x, y, or null. */
      public static function placement(e:IBattleEntity, x:int, y:int):Tile
      {
         var areas:BattleDeploymentAreas = deployment(e);
         return areas ? fit(e, x, y, function(t:Tile):Boolean
         {
            return Battle.board.deploy.canDeployEitherWay(e, areas.getLocationFacing(t.location), areas.area, t.location);
         }) : null;
      }

      public static function deployment(e:IBattleEntity):BattleDeploymentAreas
      {
         return e && e.party ? Battle.board.def.getDeploymentAreasById(e.party.deployment, null) : null;
      }

      private static function fit(e:IBattleEntity, x:int, y:int, ok:Function):Tile
      {
         for (var dx:int = 0; dx < e.boardWidth; dx++)
            for (var dy:int = 0; dy < e.boardLength; dy++)
            {
               var t:Tile = tile(x - dx, y - dy);
               if (t && ok(t))
                  return t;
            }
         return null;
      }

      /** Steps the acting unit would walk in all to reach a landing tile. */
      public static function steps(landing:Tile):int
      {
         var m:IBattleMove = Battle.turn.move;
         if (landing == m.wayPointTile)
            return m.wayPointSteps - 1;
         var n:PathFloodSolverNode = m.flood.resultSet[landing];
         return n ? Math.max(0, m.wayPointSteps - 1) + int(n.g) : 0;
      }

      /** Willpower a walk of that many steps costs. */
      public static function moveCost(e:IBattleEntity, steps:int):int
      {
         var extra:int = steps - e.stats.getValue(StatType.MOVEMENT);
         return extra > 0 ? 1 + int((extra - 1) / Math.max(1, e.stats.getValue(StatType.WILLPOWER_MOVE, 1))) : 0;
      }

      /** Whether a unit standing at from could use one of its attacks on target. */
      public static function strikes(e:IBattleEntity, from:TileRect, target:TileRect):Boolean
      {
         var r:int = TileRectRange.computeRange(from, target);
         var defs:BattleAbilityDefLevels = e.def.attacks as BattleAbilityDefLevels;
         if (r <= 0 || !defs)
            return false;
         for each (var tag:BattleAbilityTag in [BattleAbilityTag.ATTACK_STR, BattleAbilityTag.ATTACK_ARM])
            for each (var l:AbilityDefLevel in defs.getAbilityDefLevelsByTag(tag))
            {
               var d:BattleAbilityDef = l.def as BattleAbilityDef;
               if (d && r >= d.rangeMin(e) && r <= d.rangeMax(e))
                  return true;
            }
         return false;
      }

      /** Enemies the acting unit could attack from a landing tile. */
      public static function targetsFrom(landing:Tile):Vector.<IBattleEntity>
      {
         var out:Vector.<IBattleEntity> = new Vector.<IBattleEntity>();
         var me:IBattleEntity = Battle.actor;
         var rect:TileRect = rectAt(me, landing);
         for each (var e:IBattleEntity in Battle.entities())
            if (Battle.isEnemy(e) && e.attackable && strikes(me, rect, e.rect))
               out.push(e);
         return out;
      }

      /** The least willpower the acting unit needs to walk into attack range of a target; -1 if it can't. */
      public static function reach(target:IBattleEntity):int
      {
         if (!Battle.canMove || !Battle.canStrike || !target.rect)
            return -1;
         var me:IBattleEntity = Battle.actor;
         var best:int = -1;
         var flood:PathFloodSolver = Battle.turn.move.flood;
         for (var k:* in flood.resultSet)
         {
            var t:Tile = k as Tile;
            if (!strikes(me, rectAt(me, t), target.rect))
               continue;
            var cost:int = moveCost(me, steps(t));
            if (best < 0 || cost < best)
               best = cost;
         }
         return best;
      }

      /**
       * Units of one side that could get to a unit standing on rect and attack
       * it on their next turn: "near" by walking, "far" only by spending willpower to go further.
       */
      public static function threats(rect:TileRect, byEnemies:Boolean):Object
      {
         var near:Array = [];
         var far:Array = [];
         for each (var e:IBattleEntity in Battle.entities())
         {
            if (!Battle.isUnit(e) || Battle.isEnemy(e) != byEnemies || !e.rect)
               continue;
            if (strikes(e, e.rect, rect))
            {
               near.push(e);
               continue;
            }
            var walk:int = e.stats.getValue(StatType.MOVEMENT);
            var best:Number = Number.MAX_VALUE;
            var m:BattleMove = new BattleMove(e);
            var results:Dictionary = m.flood.resultSet;
            for (var k:* in results)
            {
               var at:TileRect = rectAt(e, k as Tile);
               if (PathFloodSolverNode(results[k]).g < best && !at.testIntersectsRect(rect) && strikes(e, at, rect))
                  best = PathFloodSolverNode(results[k]).g;
            }
            m.cleanup();
            if (best <= walk)
               near.push(e);
            else if (best < Number.MAX_VALUE)
               far.push(e);
         }
         return {near: near, far: far};
      }
   }
}
