package bsa.battle
{
   import bsa.core.Game;
   import bsa.loc.Loc;
   import engine.battle.ability.def.BattleAbilityTargetRule;
   import engine.battle.board.model.BattleBoard;
   import engine.battle.board.model.IBattleEntity;
   import engine.battle.wave.BattleWaves;
   import engine.battle.wave.def.BattleWaveDef;
   import engine.battle.board.def.BattleDeploymentAreas;
   import engine.battle.board.model.BattleBoard_SpawnConstants;
   import engine.tile.def.TileRect;
   import engine.battle.fsm.BattleFsm;
   import engine.battle.fsm.BattleFsmConfig;
   import engine.battle.fsm.BattleTurn;
   import engine.battle.fsm.IBattleStateUserDeploying;
   import engine.battle.fsm.state.BattleStateTurnLocal;
   import engine.battle.fsm.state.BattleStateWaveRedeploy_Assemble;
   import engine.battle.fsm.state.BattleStateWave_Base;
   import engine.battle.fsm.state.BattleStateWaveRespawn;
   import engine.battle.fsm.state.BattleStateWaveRespawn_ResetCamera;
   import engine.battle.fsm.state.BattleStateWaveRespawn_Complete;
   import engine.battle.fsm.state.IBattleStateWaveRedeploy_Prepare;
   import engine.battle.board.model.BattleBoard_Redeploy;
   import engine.entity.def.IEntityDef;
   import engine.entity.def.IEntityListDef;
   import engine.battle.sim.IBattleParty;
   import engine.gui.BattleHudConfig;
   import engine.scene.SceneControllerConfig;
   import engine.tile.Tile;
   import game.cfg.GameConfig;
   import game.gui.page.BattleHudPage;
   import game.gui.page.ScenePage;

   /**
    * The battle being fought: the game's objects for it, whose turn it is and
    * what the player may do right now. Read live on every call.
    */
   public class Battle
   {
      public static function get page():ScenePage
      {
         var c:GameConfig = Game.config;
         return c && c.pageManager ? c.pageManager.currentPage as ScenePage : null;
      }

      public static function get hud():BattleHudPage
      {
         var p:ScenePage = page;
         return p && p.battleHandler ? p.battleHandler.hud : null;
      }

      public static function get fsm():BattleFsm
      {
         var h:BattleHudPage = hud;
         return h ? h.fsm : null;
      }

      public static function get board():BattleBoard
      {
         var f:BattleFsm = fsm;
         var b:BattleBoard = f ? f.board as BattleBoard : null;
         return b && !b.cleanedup && b.tiles ? b : null;
      }

      public static function get turn():BattleTurn
      {
         var f:BattleFsm = fsm;
         return f ? f._turn : null;
      }

      /** A battle is on the board and its results aren't out yet. */
      public static function get running():Boolean
      {
         var f:BattleFsm = fsm;
         return board != null && !f.cleanedup && !f.battleFinished && !f.finishedData
            && (f.turn != null || f.current is IBattleStateUserDeploying || betweenWaves(f));
      }

      /** The game resting the party, or bringing in the next wave. */
      private static function betweenWaves(f:BattleFsm):Boolean
      {
         return f.current is BattleStateWave_Base || f.current is BattleStateWaveRespawn
            || f.current is BattleStateWaveRespawn_ResetCamera || f.current is BattleStateWaveRespawn_Complete;
      }

      /** Placing units before the battle. */
      public static function get deploying():Boolean
      {
         var f:BattleFsm = fsm;
         if (!f || f._turn || !(f.current is IBattleStateUserDeploying))
            return false;
         var p:IBattleParty = party;
         return p && !p.deployed;
      }

      /** The player's own party. */
      public static function get party():IBattleParty
      {
         var b:BattleBoard = board;
         var f:BattleFsm = fsm;
         return b && f.session && f.session.credentials ? b.getPartyById(f.session.credentials.userId.toString()) : null;
      }

      /** The unit whose turn it is, or null. */
      public static function get actor():IBattleEntity
      {
         var t:BattleTurn = turn;
         return t ? t.entity : null;
      }

      /** It's the turn of a unit the player commands. */
      public static function get myTurn():Boolean
      {
         var t:BattleTurn = turn;
         return t && t.entity && t.entity.playerControlled && fsm.current is BattleStateTurnLocal;
      }

      /** The player can give an order now: their turn, nothing under way. */
      public static function get canAct():Boolean
      {
         if (!myTurn || !BattleFsmConfig.guiHudEnabled || !BattleFsmConfig.guiTilesEnabled)
            return false;
         var t:BattleTurn = turn;
         return !t.committed && !t.complete && t.entity.battleHudIndicatorVisible && t.entity.tile != null
            && !(t.move.committed && !t.move.executed) && !(t._ability && (t._ability.executing || t._ability.executed))
            && board.abilityManager.numIncompleteAbilities == 0 && !board.isUsingEntity;
      }

      public static function get canMove():Boolean
      {
         return canAct && !turn.move.committed;
      }

      /** The acting unit still has its attack or ability. */
      public static function get canStrike():Boolean
      {
         return canAct && turn._numAbilities == 0;
      }

      public static function get hudConfig():BattleHudConfig
      {
         return Game.config.battleHudConfig;
      }

      /** Scripted tutorial battles allow only the step they're teaching. */
      public static function get restricted():Boolean
      {
         var c:SceneControllerConfig = SceneControllerConfig.instance;
         return c && c.restrictInput;
      }

      /** The tile a tutorial wants the acting unit moved to, or null. */
      public static function get markedTile():Tile
      {
         return restricted ? SceneControllerConfig.instance.allowMoveTile : null;
      }

      /** A tutorial wants this unit chosen. */
      public static function marked(e:IBattleEntity):Boolean
      {
         return restricted && SceneControllerConfig.instance.allowEntities.indexOf(e) >= 0;
      }

      public static function mayChoose(e:IBattleEntity):Boolean
      {
         return !restricted || marked(e);
      }

      /** Makes a unit the one the player is dealing with, as clicking it does. */
      public static function choose(e:IBattleEntity):void
      {
         fsm.interact = null;
         fsm.interact = e;
      }

      /** Everything standing on the board the player can see, the dead left out. */
      public static function entities():Vector.<IBattleEntity>
      {
         var out:Vector.<IBattleEntity> = new Vector.<IBattleEntity>();
         var b:BattleBoard = board;
         if (b)
            for each (var e:IBattleEntity in b.entities)
               if (e.alive && present(e))
                  out.push(e);
         return out;
      }

      /** On the board and in sight, alive or not. */
      public static function present(e:IBattleEntity):Boolean
      {
         return e.enabled && e.active && e.tile != null && (e.isPlayer || e.visibleToPlayer);
      }

      /** A fighter rather than a thing on the ground. */
      public static function isUnit(e:IBattleEntity):Boolean
      {
         return e.mobile && e.party != null && e.party.id != "prop";
      }

      public static function isEnemy(e:IBattleEntity):Boolean
      {
         var p:IBattleParty = party;
         return isUnit(e) && p && e.team != p.team;
      }

      /** In a battle fought in waves, which wave and the turns left in it ("Wave 1 of 3, 30 turns left"), else null. */
      public static function waveText():String
      {
         var b:BattleBoard = board;
         var w:BattleWaves = b ? b.waves : null;
         if (!w || !w.wave || !w.def)
            return null;
         if (waveChoice || assembling)
            return Loc.list([Loc.t("battle.wave_next", {number: w.waveNumber + 1, count: w.def.numWaves}), arrival(w)]);
         return Loc.list([Loc.t("battle.wave", {number: w.waveNumber, count: w.def.numWaves}), turnsLeft()]);
      }

      /** Where the next wave will appear, which the game marks with red arrows: "from the north-west, 0, 12 to 4, 15". */
      private static function arrival(w:BattleWaves):String
      {
         var next:BattleWaveDef = w.previewNextWave();
         if (!next || !next.bucket)
            return null;
         var id:String = next.bucket.deploymentId || BattleBoard_SpawnConstants.DEFAULT_BUCKET_DEPLOYMENT_ID;
         var areas:BattleDeploymentAreas = board.def.getDeploymentAreasById(id, null);
         var r:TileRect = areas && areas.area ? areas.area.rect : null;
         if (!r)
            return null;
         Grid.measure();
         // Thirds of the board: north, middle or south, and west, middle or east.
         var cx:Number = (r.left + r.right - 1) / 2;
         var cy:Number = (r.front + r.back - 1) / 2;
         var w3:Number = (Grid.right - Grid.left + 1) / 3;
         var h3:Number = (Grid.bottom - Grid.top + 1) / 3;
         var ns:String = cy < Grid.top + h3 ? "n" : cy >= Grid.bottom + 1 - h3 ? "s" : ""; // loc-ok: internal key
         var ew:String = cx < Grid.left + w3 ? "w" : cx >= Grid.right + 1 - w3 ? "e" : ""; // loc-ok: internal key
         return Loc.t("battle.wave_from", {side: Loc.t("battle.side_" + (ns + ew || "middle")),
            from: Grid.coords(r.left, r.back - 1), to: Grid.coords(r.right - 1, r.front)});
      }

      /** "30 turns left" in the current wave, else null. */
      public static function turnsLeft():String
      {
         var b:BattleBoard = board;
         var w:BattleWaves = b ? b.waves : null;
         return w && w.wave ? Loc.t("battle.turns_left", {count: w.wave.turnsRemaining}) : null;
      }

      /** Between waves, while the player chooses to fight on or flee. */
      public static function get waveChoice():Boolean
      {
         var f:BattleFsm = fsm;
         return f && f.current is IBattleStateWaveRedeploy_Prepare;
      }

      /** Between waves, after choosing to fight: heroes can be swapped in from the roster. */
      public static function get assembling():Boolean
      {
         var f:BattleFsm = fsm;
         var r:BattleBoard_Redeploy = redeploy;
         return f && f.current is BattleStateWaveRedeploy_Assemble && f.waveDeploymentEnabled && r && r.enabled;
      }

      public static function get redeploy():BattleBoard_Redeploy
      {
         var b:BattleBoard = board;
         return b ? b.redeploy : null;
      }

      /** Living heroes in the party, not counting what they summoned. */
      public static function partySize():int
      {
         var n:int = 0;
         var p:IBattleParty = party;
         for (var i:int = 0; p && i < p.numMembers; i++)
         {
            var e:IBattleEntity = p.getMember(i);
            if (e && e.alive && !e.spawnedCaster)
               n++;
         }
         return n;
      }

      /** The roster heroes who could be swapped in between waves, as the game's roster panel lists them. */
      public static function reserves():Vector.<IEntityDef>
      {
         var out:Vector.<IEntityDef> = new Vector.<IEntityDef>();
         var r:BattleBoard_Redeploy = redeploy;
         var p:IBattleParty = party;
         if (!r || !r.roster || !p)
            return out;
         var list:IEntityListDef = r.roster;
         var survival:Boolean = Game.config.saga && Game.config.saga.isSurvival;
         for (var i:int = 0; i < list.numCombatants; i++)
         {
            var who:IEntityDef = list.getCombatantAt(i);
            if (!who || survival && (!who.isSurvivalRecruited || who.isSurvivalDead) || p.getMemberByDefId(who.id))
               continue;
            var e:IBattleEntity = reserveEntity(who);
            if (!e || e.alive)
               out.push(who);
         }
         return out;
      }

      /** The unit a roster hero was in an earlier wave, if they fought in one. */
      public static function reserveEntity(who:IEntityDef):IBattleEntity
      {
         var r:BattleBoard_Redeploy = redeploy;
         if (!r)
            return null;
         return r.getBattleEntity(who) || r.board.getEntityByDefId(who.id, null, true);
      }

      /** Living units in turn order, the acting one first. */
      public static function order():Vector.<IBattleEntity>
      {
         var out:Vector.<IBattleEntity> = new Vector.<IBattleEntity>();
         var e:IBattleEntity;
         if (deploying)
         {
            for (var i:int = 0; i < party.numMembers; i++)
               if (present(party.getMember(i)))
                  out.push(party.getMember(i));
         }
         else if (fsm && fsm.order && turn)
            for each (e in fsm.order.aliveOrder)
               if (present(e))
                  out.push(e);
         return out;
      }

      /** The acting unit has a walk laid out, by waypoints or the mouse, and hasn't set off. */
      public static function get planning():Boolean
      {
         return turn && turn.move && !turn.move.committed && turn.move.numSteps > 1;
      }

      /**
       * Whether a unit is in range of the acting one's attacks, or of the
       * ability being aimed. The game measures from the end of a planned
       * walk, but attacking drops the plan, so then it's measured from where
       * the unit stands.
       */
      public static function hits(e:IBattleEntity):Boolean
      {
         if (turn._ability || !planning)
            return turn._inRange[e] != null;
         return e.alive && e.attackable && e.team != actor.team && e.rect && Grid.strikes(actor, actor.rect, e.rect);
      }

      /**
       * The ability being aimed is for the fallen. Otherwise they're nothing:
       * units walk over them, so the cursor leaves them out.
       */
      public static function get aimingAtFallen():Boolean
      {
         var t:BattleTurn = turn;
         return t && t._ability && t._ability.def.targetRule == BattleAbilityTargetRule.DEAD;
      }

      /** What's in sight and in range (see hits), nearest first. */
      public static function inRange():Vector.<IBattleEntity>
      {
         var out:Vector.<IBattleEntity> = new Vector.<IBattleEntity>();
         var t:BattleTurn = turn;
         var from:IBattleEntity = actor;
         if (!t || !from || !from.tile)
            return out;
         // The board's own list: an ability can be for the fallen.
         for each (var e:IBattleEntity in board.entities)
            if (hits(e) && present(e) && (!restricted || marked(e)))
               out.push(e);
         return out.sort(function(a:IBattleEntity, b:IBattleEntity):Number
         {
            return Grid.range(from, a) - Grid.range(from, b) || a.numericId - b.numericId;
         });
      }
   }
}
