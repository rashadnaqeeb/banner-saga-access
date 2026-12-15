package bsa.battle
{
   import bsa.core.Game;
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import engine.battle.ability.def.BattleAbilityDef;
   import engine.battle.ability.def.BattleAbilityTargetRule;
   import engine.battle.ability.model.BattleAbility;
   import engine.battle.ability.model.StatChangeData;
   import engine.battle.board.controller.BattleBoardController;
   import engine.battle.board.def.BattleDeploymentAreas;
   import engine.battle.board.model.IBattleEntity;
   import game.gui.ValkaSpearHelper;
   import engine.battle.board.model.IBattleMove;
   import engine.battle.fsm.BattleTurn;
   import engine.gui.BattleHudConfig;
   import engine.gui.PopupAbilityValidity;
   import engine.saga.Saga;
   import engine.stat.def.StatType;
   import engine.tile.Tile;
   import game.gui.page.BattleHudPage;

   /**
    * The player's orders, carried out through the functions the game's own
    * mouse and controller handling ends in. Each says why when it can't.
    */
   public class Orders
   {
      private var cursor:Cursor;

      /** Opens the attack menu on an enemy. */
      private var attackMenu:Function;

      /** Moves focus to the list of actions. */
      private var actionList:Function;

      /** What the ability being aimed was last pointed at; choosing it again confirms. */
      private var chosen:Object;

      /** The ability the ability key last tried in vain, and the turn that was in. */
      private var failed:Object;

      private var failedTurn:BattleTurn;

      /** End turn or Ready was pressed once and waits for the second press. */
      private var ending:Boolean;

      /** The battle in which the rank keys were last taught: once a battle. */
      private var rankTaught:Object;


      public function Orders(cursor:Cursor, attackMenu:Function, actionList:Function)
      {
         this.cursor = cursor;
         this.attackMenu = attackMenu;
         this.actionList = actionList;
      }

      /** Any other key takes back a first press of End turn. */
      public function forget():void
      {
         ending = false;
      }

      /** Any other key has the ability key start over from the first ability. */
      public function forgetFailed():void
      {
         failed = null;
      }

      /** Enter on the board. */
      public function act():void
      {
         if (Battle.deploying)
         {
            deploy();
            return;
         }
         if (!ready())
            return;
         var aiming:Boolean = Battle.turn._ability != null;
         var e:IBattleEntity = Grid.at(cursor.x, cursor.y, Battle.aimingAtFallen);
         if (aiming)
            aim(e);
         else if (!e)
            walk(true);
         else if (e == Battle.actor)
            chooseSelf();
         else if (e.attackable && e.team != Battle.actor.team)
            strike(e);
         else
            cursor.say();
      }

      private function ready():Boolean
      {
         if (Battle.canAct)
            return true;
         Speech.say(Loc.t(Battle.myTurn ? "battle.busy" : "battle.not_your_turn"));
         return false;
      }

      private function deploy():void
      {
         var e:IBattleEntity = Grid.at(cursor.x, cursor.y);
         var held:IBattleEntity = Battle.fsm.interact;
         if (e && e != held && e.party == Battle.party)
         {
            Battle.choose(e);
            Speech.say(Loc.t("battle.picked_up", {name: Units.name(e)}));
            return;
         }
         if (!held || held.party != Battle.party)
         {
            Speech.say(Loc.t("battle.pick_first"));
            return;
         }
         var t:Tile = Grid.placement(held, cursor.x, cursor.y);
         var areas:BattleDeploymentAreas = Grid.deployment(held);
         if (t && Battle.board.attemptDeploy(held, areas.getLocationFacing(t.location), areas.area, t.location))
         {
            sound("ui_movement_button");
            Speech.say(Loc.t("battle.placed", {name: Units.name(held), where: Grid.coords(t.x, t.y)}));
         }
         else
            Speech.say(Loc.t("battle.cant_place"));
      }

      /** Walks to the cursor, or just sets a waypoint there. */
      public function walk(go:Boolean):void
      {
         if (!ready())
            return;
         var turn:BattleTurn = Battle.turn;
         if (turn.move.committed)
         {
            Speech.say(Loc.t("battle.already_moved"));
            return;
         }
         var t:Tile = turn._ability ? null : Grid.landing(cursor.x, cursor.y);
         if (!t)
         {
            Speech.say(Loc.t("battle.cant_reach"));
            return;
         }
         if (Battle.restricted && t != Battle.markedTile)
         {
            Speech.say(Loc.t("battle.not_marked"));
            return;
         }
         var m:IBattleMove = turn.move;
         turn.attackMode = false;
         if (t != m.wayPointTile || m.wayPointSteps < 2)
         {
            m.process(t, false);
            if (m.last != t || m.pathEndBlocked)
            {
               m.trimStepsToWaypoint(true);
               Speech.say(Loc.t("battle.cant_reach"));
               return;
            }
            // A tutorial about waypoints holds the move back until it has them all.
            var held:Boolean = m.suppressCommit;
            m.setWayPoint(t);
            if (!go || held)
            {
               Speech.say(Loc.list([Loc.t("battle.waypoint_set"), Cursor.willpower(Grid.moveCost(turn.entity, m.wayPointSteps - 1))]));
               return;
            }
         }
         if (go)
            Battle.hud.guiMovePopupExecute();
         else
            Speech.say(Loc.t("battle.waypoint"));
      }

      private function chooseSelf():void
      {
         if (Battle.mayChoose(Battle.actor))
            Battle.choose(Battle.actor);
         actionList();
      }

      private function strike(e:IBattleEntity):void
      {
         if (!Battle.canStrike)
            Speech.say(Loc.t("battle.already_acted"));
         else if (!Battle.mayChoose(e))
            Speech.say(Loc.t("battle.not_marked"));
         else if (!Battle.hits(e))
            Speech.say(Loc.t("battle.out_of_range"));
         else
         {
            Battle.choose(e);
            attackMenu(e);
         }
      }

      /** Goes to the next enemy in attack range, or the next target of the ability being aimed. */
      public function nextTarget(step:int):void
      {
         if (!ready())
            return;
         var turn:BattleTurn = Battle.turn;
         if (!Battle.canStrike)
         {
            Speech.say(Loc.t("battle.already_acted"));
            return;
         }
         // Attack mode would drop waypoints, so not while there are any.
         var waypoints:Boolean = !turn.move.committed && turn.move.wayPointSteps > 1;
         if (!turn._ability && !turn.attackMode && !waypoints && Battle.hudConfig.selfPopupAttack && !turn.entity.isDisabledMove)
         {
            // The game's attack mode shows the range, and a tutorial waits for it.
            if (!turn.move.committed)
               turn.move.reset(turn.move.first);
            Battle.hud.selfAttackSelect();
            Battle.hud.selfPopupLastClicked = false;
         }
         var list:Vector.<IBattleEntity> = Battle.inRange();
         if (!list.length)
         {
            turn.attackMode = false;
            Speech.say(Loc.t("battle.no_targets"));
            return;
         }
         var i:int = list.indexOf(Grid.at(cursor.x, cursor.y, Battle.aimingAtFallen));
         cursor.jumpTo(list[i < 0 ? (step > 0 ? 0 : list.length - 1) : (i + step + list.length) % list.length]);
      }

      /** Why an ability can't be used now, in the game's words, or null when it can. */
      public function unavailable(d:BattleAbilityDef):String
      {
         var bhc:BattleHudConfig = Battle.hudConfig;
         if (!Battle.canStrike || !bhc.selfPopup || !bhc.selfPopupSpecial)
            return Loc.t("state.unavailable");
         var v:PopupAbilityValidity = PopupAbilityValidity.isAbilityInvalid(d, Battle.actor, Battle.hud.logger, null);
         return v.valid ? null : Loc.gameOrNull("ability_invalid_" + v.leastReason) || Loc.t("state.unavailable");
      }

      public function startAbility(d:BattleAbilityDef):void
      {
         if (!ready())
            return;
         var why:String = unavailable(d);
         if (why)
         {
            Speech.say(why);
            return;
         }
         var turn:BattleTurn = Battle.turn;
         // Choosing it again would start it over and drop its targets, which a tutorial can't recover from.
         if (turn._ability && turn._ability.def.root == d.root)
         {
            Speech.say(Loc.list([Text.plain(d.name), chosen ? aimedText()
               : Loc.t("battle.choose_target", {count: Battle.inRange().length})]));
            return;
         }
         var hud:BattleHudPage = Battle.hud;
         turn.attackMode = false;
         if (!turn.move.committed)
            turn.move.reset(turn.move.first);
         Battle.fsm.setInteractNoEvent(turn.entity);
         hud.selfAbilitySelect(d.id);
         hud.selfPopupLastClicked = false;
         aimStarted();
      }

      /** Says what the ability just chosen needs: a target, a tile, or nothing when it comes aimed. */
      private function aimStarted():void
      {
         var turn:BattleTurn = Battle.turn;
         var a:BattleAbility = turn._ability;
         if (!a)
         {
            Speech.say(Loc.t("state.unavailable"));
            return;
         }
         chosen = null;
         failed = null;
         var name:String = Text.plain(a.def.name);
         if (a.targetSet.targets.length)
         {
            // Abilities used on oneself come aimed.
            chosen = a.targetSet.targets[0];
            cursor.place(turn.entity);
            Speech.say(Loc.list([name, aimedText()]));
            return;
         }
         if (a.def.targetRule.isTile)
         {
            Speech.say(Loc.list([name, Loc.t("battle.choose_tile")]));
            return;
         }
         var list:Vector.<IBattleEntity> = Battle.inRange();
         if (!list.length && !Battle.restricted)
         {
            drop();
            Speech.say(Loc.list([name, Loc.t("battle.no_targets")]));
            return;
         }
         if (list.length)
            cursor.place(list[0]);
         Speech.say(Loc.list([name, Loc.t("battle.choose_target", {count: list.length}), cursor.describe()]));
      }

      /** The ability key: the first ability, or the one after the one being aimed or just found unusable. */
      public function nextAbility():void
      {
         if (!ready())
            return;
         var turn:BattleTurn = Battle.turn;
         var list:Vector.<BattleAbilityDef> = Units.specials(Battle.actor);
         var last:Object = failed && failedTurn == turn ? failed : turn._ability ? turn._ability.def.root : null;
         var i:int = -1;
         for (var n:int = 0; n < list.length; n++)
            if (last && last == list[n].root)
               i = n;
         if (list.length)
         {
            var d:BattleAbilityDef = list[(i + 1) % list.length];
            // Already aiming the only one: say where things stand.
            if (turn._ability && turn._ability.def.root == d.root)
            {
               failed = null;
               Speech.say(Loc.list([Text.plain(d.name), chosen ? aimedText()
                  : Loc.t("battle.choose_target", {count: Battle.inRange().length})]));
               return;
            }
            startAbility(d);
            failed = turn._ability && turn._ability.def.root == d.root ? null : d.root;
            failedTurn = turn;
         }
         else
            Speech.say(Loc.t("battle.no_abilities"));
      }

      private function aim(e:IBattleEntity):void
      {
         var turn:BattleTurn = Battle.turn;
         var rule:BattleAbilityTargetRule = turn._ability.def.targetRule;
         var controller:BattleBoardController = BattleBoardController.instance;
         if (rule.isTile)
         {
            var t:Tile = Grid.tile(cursor.x, cursor.y);
            if (chosen && chosen == t && (turn._ability.targetSet.tiles.length || turn._ability.targetSet.targets.length))
            {
               confirm();
               return;
            }
            if (!t || !turn.hasInRangeTile(t))
            {
               Speech.say(Loc.t("battle.out_of_range"));
               return;
            }
            controller.hilighted = null;
            controller.handleAbilityTileClick(t);
            chosen = t;
         }
         else
         {
            // Enter confirms only on the target just chosen; anywhere else it chooses.
            if (e && turn._ability.targetSet.hasTarget(e))
            {
               if (chosen == e)
               {
                  confirm();
                  return;
               }
               // A tutorial picks its targets itself: choosing one again would drop it.
               if (Battle.restricted)
               {
                  chosen = e;
                  Speech.say(aimedText());
                  return;
               }
            }
            if (!e || !turn._inRange[e])
            {
               Speech.say(Loc.t(e ? "battle.out_of_range" : "battle.no_target_here"));
               return;
            }
            if (!Battle.mayChoose(e))
            {
               Speech.say(Loc.t("battle.not_marked"));
               return;
            }
            Battle.choose(e);
            controller.handleAbilityClick();
            chosen = e;
         }
         if (turn._ability && (turn._ability.targetSet.targets.length || turn._ability.targetSet.tiles.length))
            Speech.say(aimedText());
         else
         {
            chosen = null;
            Speech.say(Loc.t("battle.invalid_target"));
         }
      }

      private function confirm():void
      {
         chosen = null;
         if (!Battle.hud.bhpAbilityPopup.handleConfirm())
            Speech.say(Loc.t("battle.busy"));
      }

      /**
       * "Targeting Raider 1, 4 damage, rank 1 of 2, 1 willpower, Enter again
       * to confirm", then the rank's description (what the game's pop-up
       * says it does).
       */
      private function aimedText():String
      {
         var a:BattleAbility = Battle.turn._ability;
         var targets:Array = [];
         for each (var e:IBattleEntity in a.targetSet.targets)
            targets.push(Units.name(e));
         for each (var t:Tile in a.targetSet.tiles)
            targets.push(Grid.coords(t.x, t.y));
         var best:BattleAbilityDef = Battle.actor.highestAvailableAbilityDef(a.def.id) as BattleAbilityDef;
         var more:int = (best ? best.targetCount : a.def.targetCount) - targets.length;
         // The rank keys, the first time in a battle there's a higher rank to choose.
         var teach:Boolean = canRankUp(a) && rankTaught != Battle.board;
         if (teach)
            rankTaught = Battle.board;
         return Loc.list([Loc.t("battle.targeting", {targets: Loc.andList(targets)}), damageText(a), rankText(),
            teach ? Loc.t("battle.rank_keys") : null,
            more > 0 && targets.length < Battle.turn.numInRange && a.def.targetRule != BattleAbilityTargetRule.SELF
               ? Loc.t("battle.more_targets", {count: more}) : null,
            Loc.t("battle.confirm"), a.def.descriptionRank ? Text.plain(a.def.descriptionRank) : null]);
      }

      /** The damage number the game shows on its ability pop-up, for the abilities it shows one for. */
      private function damageText(a:BattleAbility):String
      {
         if (!a.def.displayDamageUI || !a.targetSet.targets.length)
            return null;
         var change:StatChangeData = new StatChangeData();
         var last:IBattleEntity = a.targetSet.targets[a.targetSet.targets.length - 1];
         return BattleAbility.getStatChange(a.def, Battle.actor, StatType.STRENGTH, change, last, Battle.turn.move)
            ? Loc.t("battle.damage", {amount: change.amount}) : null;
      }

      /**
       * A higher rank can be chosen now: the game's ability pop-up offers a
       * star above the current rank (GuiAbilityPopup.show), counting only the
       * ranks the hero has and can afford.
       */
      private static function canRankUp(a:BattleAbility):Boolean
      {
         var d:BattleAbilityDef = a.def.suppressOptionalStars ? a.def
            : Battle.actor.highestAvailableAbilityDef(a.def.id) as BattleAbilityDef;
         return d && d.optionalStars - (a.lowestLevelAllowed - 1) > 0 && a.def.level < d.level;
      }

      private function rankText():String
      {
         var d:BattleAbilityDef = Battle.turn._ability.def;
         var best:BattleAbilityDef = Battle.actor.highestAvailableAbilityDef(d.id) as BattleAbilityDef;
         return Loc.list([best && best.level > 1 ? Loc.t("battle.rank", {rank: d.level, max: best.level}) : null,
            Cursor.willpower(d.getCost(StatType.WILLPOWER))]);
      }

      /** Minus and equals: a lower or higher rank of the aimed ability. */
      public function rank(step:int):void
      {
         if (!Battle.canAct || !Battle.turn._ability || !chosen)
         {
            Speech.say(Loc.t("battle.aim_first"));
            return;
         }
         rankTaught = Battle.board;
         Battle.hud.selfAbilityStarsMod(step);
         var d:BattleAbilityDef = Battle.turn._ability.def;
         Speech.say(Loc.list([rankText(), damageText(Battle.turn._ability), d.descriptionRank ? Text.plain(d.descriptionRank) : null]));
      }

      public function get canEnd():Boolean
      {
         return Battle.deploying ? !Battle.restricted : Battle.canAct && Battle.hudConfig.selfPopup && Battle.hudConfig.selfPopupEnd;
      }

      /** The game's word for ending the turn now: Ready, Rest or End Turn. */
      public function endName():String
      {
         if (Battle.deploying)
            return Loc.game("ready");
         var t:BattleTurn = Battle.turn;
         return Loc.game(t && !t.move.committed && t._numAbilities == 0 ? "rest" : "end_turn");
      }

      /** Ends the turn, rests, or starts the battle; the first press only asks. */
      public function end():void
      {
         if (!Battle.deploying && !ready())
            return;
         if (!canEnd)
         {
            Speech.say(Loc.t("state.unavailable"));
            return;
         }
         if (!ending)
         {
            ending = true;
            Speech.say(Loc.t("battle.press_again", {action: endName()}));
            return;
         }
         ending = false;
         if (Battle.deploying)
         {
            Battle.hud.guiBattleHudDeployReady();
            return;
         }
         Battle.turn.attackMode = false;
         if (!Battle.turn.move.committed)
            Battle.turn.move.reset(Battle.turn.move.first);
         Battle.hud.guiInitiativeEndTurn();
      }

      public function get hasHorn():Boolean
      {
         var saga:Saga = Game.config.saga;
         return Battle.turn && Battle.hud.artifactHelper && Battle.hud.artifactHelper.artifact
            && (spear || saga && saga.hudHornEnabled && Battle.hudConfig.showHorn && Battle.hudConfig.horn);
      }

      /** The battle has the Valka Spear in the horn's place: a lightning strike, aimed like an ability. */
      public function get spear():Boolean
      {
         return Battle.hud && Battle.hud.artifactHelper is ValkaSpearHelper;
      }

      /** "Valka Spear", or the horn. */
      public function get hornName():String
      {
         if (!spear)
            return Loc.t("battle.horn");
         var d:BattleAbilityDef = Battle.board.abilityManager.getFactory.fetch("abl_valka_spear") as BattleAbilityDef; // loc-ok: game id
         return d ? Text.plain(d.name) : Loc.t("battle.horn");
      }

      public function get hornStars():int
      {
         return Battle.hud.artifactHelper.artifact.count;
      }

      public function horn():void
      {
         if (!ready())
            return;
         var me:IBattleEntity = Battle.actor;
         if (!hasHorn)
            Speech.say(Loc.t("state.unavailable"));
         else if (spear)
         {
            if (hornStars <= 0)
               Speech.say(Loc.t("battle.spear_empty"));
            else
            {
               var turn:BattleTurn = Battle.turn;
               turn.attackMode = false;
               if (!turn.move.committed)
                  turn.move.reset(turn.move.first);
               Battle.fsm.setInteractNoEvent(turn.entity);
               Battle.hud.guiHornUse();
               aimStarted();
            }
         }
         else if (hornStars <= 0)
            Speech.say(Loc.game("horn_no_stars"));
         else if (me.stats.getValue(StatType.WILLPOWER) >= me.def.stats.getValue(StatType.WILLPOWER))
            Speech.say(Loc.game("horn_willpower_full"));
         else
            Battle.hud.guiHornUse();
      }

      /** Escape on the board: takes back what's being aimed or planned. False when there's nothing to take back. */
      public function cancel():Boolean
      {
         if (!Battle.canAct)
            return false;
         var turn:BattleTurn = Battle.turn;
         // A tutorial step can't be taken back; say so rather than open the options.
         if (Battle.restricted)
         {
            if (!turn._ability && (turn.move.committed || turn.move.wayPointSteps <= 1))
               return false;
            Speech.say(Loc.t("battle.cant_cancel"));
            return true;
         }
         if (turn._ability)
         {
            drop();
            Speech.say(Loc.t("battle.cancelled"));
            return true;
         }
         if (!turn.move.committed && turn.move.wayPointSteps > 1)
         {
            turn.move.reset(turn.move.first);
            // Has the turn work out again who's in range.
            turn.move.notifyPlanChanged();
            Speech.say(Loc.t("battle.waypoint_cleared"));
            return true;
         }
         if (turn.attackMode)
         {
            turn.attackMode = false;
            Battle.fsm.interact = turn.entity;
         }
         return false;
      }

      /** Stops aiming. */
      private function drop():void
      {
         chosen = null;
         Battle.turn.ability = null;
         Battle.fsm.interact = Battle.actor;
      }

      private static function sound(id:String):void
      {
         try
         {
            Game.config.gameGuiContext.playSound(id);
         }
         catch (e:Error)
         {
            Log.error("sound failed", e);
         }
      }
   }
}
