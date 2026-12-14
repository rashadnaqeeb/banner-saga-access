package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.battle.Cursor;
   import bsa.battle.Grid;
   import bsa.battle.Narrator;
   import bsa.battle.Orders;
   import bsa.battle.Scanner;
   import bsa.battle.Units;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import game.gui.page.ScenePage;
   import engine.landscape.view.ILandscapeView;
   import engine.landscape.def.LandscapeSpriteDef;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.battle.ability.def.BattleAbilityDef;
   import engine.battle.board.model.BattleObjective;
   import engine.battle.board.model.IBattleEntity;
   import engine.tile.Tile;
   import engine.tile.def.TileRect;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import game.view.TutorialLayer;

   /**
    * A battle. The board is one control whose label is the tile under the
    * cursor; the arrow keys move the cursor anywhere on the board, whatever
    * the acting unit can reach. Tab goes on to the actions, the turn order,
    * the objectives and the log. The menus for attacks and unit details are
    * screens of their own (BattleAttackScreen, BattleUnitScreen).
    */
   public class BattleScreen extends Screen
   {
      public static const BOARD:String = "battle_board";

      private static const ORDER:String = "battle_order_0";

      public var cursor:Cursor = new Cursor();

      /** The enemy whose attack menu is open, or null. */
      public var target:IBattleEntity;

      /** The unit whose details are open, or null. */
      public var inspected:IBattleEntity;

      private var orders:Orders;

      private var scanner:Scanner;

      private var narrator:Narrator;

      /** The board last announced, so coming back to it from a menu is quiet. */
      private var announced:Object;

      public function BattleScreen(stage:Stage)
      {
         super(stage);
         scanner = new Scanner(cursor);
         orders = new Orders(cursor, function(e:IBattleEntity):void
         {
            target = e;
         }, function():void
         {
            focusRequest = actions().controls[0].id;
         });
         narrator = new Narrator(function(e:IBattleEntity):void
         {
            cursor.sync();
            cursor.place(e);
            target = null;
            if (focused != BOARD)
            {
               focusRequest = BOARD;
               focusQuietly = true;
            }
         });
      }

      override public function dispose():void
      {
         narrator.dispose();
      }

      override public function tick():void
      {
         narrator.poll();
         // A tutorial can target an enemy by itself.
         if (!target && Battle.restricted && Battle.canStrike && !Battle.turn._ability)
         {
            var e:IBattleEntity = Battle.turn.turnInteract;
            if (e && Battle.isEnemy(e) && Battle.turn._inRange[e] && Battle.hudConfig.enemyPopup)
               target = e;
         }
      }

      override public function get key():String
      {
         return "battle";
      }

      override public function get title():String
      {
         return Loc.t("screen.battle");
      }

      override public function get priority():int
      {
         return 10;
      }

      override public function get instance():Object
      {
         return Battle.board;
      }

      /** Only its first appearance and coming back from outside the battle are announced. */
      override public function announces(previous:Screen):Boolean
      {
         var first:Boolean = announced != Battle.board;
         announced = Battle.board;
         return first || !(previous is BattleAttackScreen || previous is BattleUnitScreen || previous is TutorialScreen);
      }

      override public function get queues():Boolean
      {
         return true;
      }

      override public function isActive():Boolean
      {
         if (!Battle.running)
            return false;
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         return layer == Battle.page || layer is TutorialLayer;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return BOARD;
      }

      override public function build():Vector.<Group>
      {
         cursor.sync();
         var groups:Vector.<Group> = new Vector.<Group>();
         var board:Group = new Group(Loc.t("battle.board"));
         board.add(Control.text(BOARD, cursor.describe));
         groups.push(board);
         groups.push(actions());
         groups.push(turnOrder());
         groups.push(tutorial());
         groups.push(objectives());
         var log:Group = new Group(Loc.t("battle.log"));
         for each (var line:Object in narrator.log)
            log.add(logLine(line));
         groups.push(log);
         return groups.filter(function(g:Group, i:int, v:*):Boolean
         {
            return g.controls.length > 0;
         });
      }

      private static function logLine(line:Object):Control
      {
         return Control.text(line, function():String
         {
            return line.text;
         });
      }

      private function actions():Group
      {
         var g:Group = new Group(Loc.t("battle.actions"));
         if (Battle.myTurn)
         {
            for each (var d:BattleAbilityDef in Units.specials(Battle.actor))
               g.add(abilityControl(d));
            g.add(button("battle_attack", Loc.game("attack"), function():void
            {
               orders.nextTarget(1);
               focusRequest = BOARD;
               focusQuietly = true;
            }, function():Boolean { return Battle.canStrike; }));
         }
         if (Battle.myTurn || Battle.deploying)
            g.add(button("battle_end", orders.endName(), orders.end, function():Boolean { return orders.canEnd; }));
         if (Battle.myTurn && orders.hasHorn)
         {
            var horn:Control = button("battle_horn", Loc.t("battle.horn"), orders.horn, function():Boolean { return Battle.canAct; });
            horn.value = function():String
            {
               return Loc.t("battle.horn_stars", {count: orders.hornStars});
            };
            g.add(horn);
         }
         for each (var def:LandscapeSpriteDef in clickables())
            g.add(clickable(def));
         g.add(button("battle_options", Loc.game("options"), function():void
         {
            Game.config.pageManager.showOptions();
         }, null));
         return g;
      }

      private function abilityControl(d:BattleAbilityDef):Control
      {
         var c:Control = button("battle_" + d.id, Text.plain(d.name), function():void
         {
            orders.startAbility(d);
            if (Battle.turn && Battle.turn._ability)
            {
               focusRequest = BOARD;
               focusQuietly = true;
            }
         }, null);
         c.value = function():String
         {
            return orders.unavailable(d);
         };
         c.tooltip = function():String
         {
            return Text.plain(d.descriptionBrief);
         };
         return c;
      }

      private static function button(id:String, label:String, activate:Function, enabled:Function):Control
      {
         var c:Control = new Control(id, function():String
         {
            return label;
         });
         c.activate = activate;
         c.enabled = enabled;
         return c;
      }

      private function turnOrder():Group
      {
         var g:Group = new Group(Loc.t(Battle.deploying ? "battle.party" : "battle.order"));
         var n:int = 0;
         for each (var e:IBattleEntity in Battle.order())
            g.add(orderControl(e, n++));
         return g;
      }

      private function orderControl(e:IBattleEntity, index:int):Control
      {
         // A unit can stand in the order more than once.
         var c:Control = new Control("battle_order_" + index, function():String
         {
            return Loc.list([e == Battle.actor ? Loc.t("battle.acting") : null, Units.sided(e), Units.condition(e),
               Grid.toward(cursor.x, cursor.y, e.rect)]);
         });
         c.role = Role.TEXT;
         c.activate = function():void
         {
            cursor.go(e);
            focusRequest = BOARD;
            focusQuietly = true;
         };
         return c;
      }

      private static function tutorial():Group
      {
         var g:Group = new Group(Loc.t("battle.tutorial"));
         var text:String = TutorialScreen.hint();
         if (text)
            g.add(Control.text("battle_tutorial", function():String
            {
               return text;
            }));
         return g;
      }

      private static function objectives():Group
      {
         var g:Group = new Group(Loc.game("training_objectives"));
         if (Battle.board._scenario)
            for each (var o:BattleObjective in Battle.board._scenario.objectives)
               g.add(objective(o));
         return g;
      }

      /**
       * What the battle's scene lets you click besides the board: in training
       * battles, the trainer, who ends the training.
       */
      private static function clickables():Vector.<LandscapeSpriteDef>
      {
         var out:Vector.<LandscapeSpriteDef> = new Vector.<LandscapeSpriteDef>();
         var p:ScenePage = Battle.page;
         var v:ILandscapeView = p && p.view ? p.view.landscapeView : null;
         if (v)
            for each (var def:LandscapeSpriteDef in v.clickableDefs)
               if (def && v.isClickableEnabled(def))
                  out.push(def);
         return out;
      }

      private static function clickable(def:LandscapeSpriteDef):Control
      {
         var c:Control = new Control(def, function():String
         {
            return def.nameId == "click_human" ? Loc.game("training_exit") : SceneScreen.placeName(def);
         });
         c.activate = function():void
         {
            Battle.page.controller.landscapeController.performLandscapeClick(def);
         };
         return c;
      }

      private static function objective(o:BattleObjective):Control
      {
         return Control.text(o, function():String
         {
            return Loc.list([Narrator.objective(o), o._complete ? Loc.t("battle.complete") : null, Narrator.objectiveText(o)]);
         });
      }

      /** The game's own arrow keys and Space would pick units and start the battle. */
      override public function get keepsKeys():Boolean
      {
         return true;
      }

      override public function action(e:KeyboardEvent):String
      {
         return Keymap.battle(e);
      }

      override public function perform(action:String):Boolean
      {
         cursor.sync();
         if (action != Action.END_TURN && !(action == Action.ACTIVATE && focused == "battle_end"))
            orders.forget();
         if (action != Action.ABILITY)
            orders.forgetFailed();
         if (focused == BOARD && boardAction(action))
            return true;
         if (action == Action.BLOCKED)
            return true;
         if (!anywhere(action))
            return false;
         // These speak for themselves and put the player on the board.
         if (focused != BOARD && focusRequest == null && action != Action.END_TURN && action != Action.HORN
            && !(action == Action.INSPECT && listed()))
         {
            focusRequest = BOARD;
            focusQuietly = true;
         }
         return true;
      }

      /** Keys that mean something else in the lists. */
      private function boardAction(action:String):Boolean
      {
         switch (action)
         {
            case Action.PREV: cursor.step(0, -1); return true;
            case Action.NEXT: cursor.step(0, 1); return true;
            case Action.DECREASE: cursor.step(-1, 0); return true;
            case Action.INCREASE: cursor.step(1, 0); return true;
            case Action.FIRST: scanner.jump(); return true;
            case Action.LAST: scanner.where(); return true;
            case Action.DELETE: scanner.back(); return true;
            case Action.ACTIVATE: orders.act(); return true;
         }
         return false;
      }

      private function anywhere(action:String):Boolean
      {
         switch (action)
         {
            case Action.SKIP_UP: cursor.skip(0, -1); return true;
            case Action.SKIP_DOWN: cursor.skip(0, 1); return true;
            case Action.SKIP_LEFT: cursor.skip(-1, 0); return true;
            case Action.SKIP_RIGHT: cursor.skip(1, 0); return true;
            case Action.SPACE: actor(); return true;
            case Action.NEXT_ALLY: cycle(false, 1); return true;
            case Action.PREV_ALLY: cycle(false, -1); return true;
            case Action.NEXT_ENEMY: cycle(true, 1); return true;
            case Action.PREV_ENEMY: cycle(true, -1); return true;
            case Action.NEXT_TARGET: orders.nextTarget(1); return true;
            case Action.PREV_TARGET: orders.nextTarget(-1); return true;
            case Action.ABILITY: orders.nextAbility(); return true;
            case Action.RANK_UP: orders.rank(1); return true;
            case Action.RANK_DOWN: orders.rank(-1); return true;
            case Action.WAYPOINT: orders.walk(false); return true;
            case Action.END_TURN: orders.end(); return true;
            case Action.HORN: orders.horn(); return true;
            case Action.THREAT: threat(); return true;
            case Action.INSPECT: inspect(); return true;
            case Action.TURN_ORDER: focusRequest = ORDER; return true;
            case Action.SCAN_NEXT: scanner.item(1); return true;
            case Action.SCAN_PREV: scanner.item(-1); return true;
            case Action.SCAN_NEXT_CATEGORY: scanner.nextCategory(1); return true;
            case Action.SCAN_PREV_CATEGORY: scanner.nextCategory(-1); return true;
            case Action.SCAN_NEXT_SUB: scanner.nextSub(1); return true;
            case Action.SCAN_PREV_SUB: scanner.nextSub(-1); return true;
            case Action.SCAN_JUMP: scanner.jump(); return true;
         }
         return false;
      }

      private function actor():void
      {
         var e:IBattleEntity = Battle.deploying ? Battle.fsm.interact : Battle.actor;
         if (e && Battle.present(e))
            cursor.go(e);
         else
            cursor.say();
      }

      /** Goes through one side's units in turn order, starting from the one under the cursor. */
      private function cycle(enemies:Boolean, step:int):void
      {
         var list:Array = [];
         var e:IBattleEntity;
         for each (e in Battle.order())
            if (Battle.isEnemy(e) == enemies && list.indexOf(e) < 0)
               list.push(e);
         for each (e in Battle.entities())
            if (Battle.isUnit(e) && Battle.isEnemy(e) == enemies && list.indexOf(e) < 0)
               list.push(e);
         if (!list.length)
         {
            Speech.say(Loc.t("battle.scan_empty"));
            return;
         }
         var i:int = list.indexOf(Grid.at(cursor.x, cursor.y));
         cursor.go(list[i < 0 ? (step > 0 ? 0 : list.length - 1) : (i + step + list.length) % list.length]);
      }

      /** Who could attack the unit under the cursor, of either side, or the acting one if it stood there. */
      private function threat():void
      {
         var e:IBattleEntity = Grid.at(cursor.x, cursor.y);
         var t:Tile = Grid.landing(cursor.x, cursor.y) || Grid.tile(cursor.x, cursor.y);
         if (!t || Grid.blocked(cursor.x, cursor.y))
         {
            Speech.say(Loc.t("battle.blocked"));
            return;
         }
         var rect:TileRect = e ? e.rect : Grid.landing(cursor.x, cursor.y) ? Grid.rectAt(Battle.actor, t) : t.rect;
         var found:Object = Grid.threats(rect, !(e && Battle.isEnemy(e)));
         if (found.far.length && !found.near.length)
         {
            Speech.say(Loc.t("battle.threats_far_only", {names: Units.names(found.far)}));
            return;
         }
         Speech.say(Loc.list([
            found.near.length ? Loc.t("battle.threats", {names: Units.names(found.near)}) : null,
            found.far.length ? Loc.t("battle.threats_far", {names: Units.names(found.far)}) : null]) || Loc.t("battle.no_threats"));
      }

      /** The unit on focus in the turn order, or null. */
      public function listed():IBattleEntity
      {
         var m:Array = String(focused).match(/^battle_order_(\d+)$/);
         var list:Vector.<IBattleEntity> = Battle.order();
         return m && int(m[1]) < list.length ? list[int(m[1])] : null;
      }

      /** Opens the details of the unit on focus in the turn order, else of the one under the cursor. */
      private function inspect():void
      {
         var e:IBattleEntity = listed() || Grid.at(cursor.x, cursor.y);
         if (e && Battle.isUnit(e))
            inspected = e;
         else
            cursor.say();
      }

      override public function back():Boolean
      {
         if (focused != BOARD)
         {
            focusRequest = BOARD;
            return true;
         }
         if (!orders.cancel())
            Game.config.pageManager.showOptions();
         return true;
      }
   }
}
