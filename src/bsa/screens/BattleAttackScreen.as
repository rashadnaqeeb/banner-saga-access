package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.battle.Cursor;
   import bsa.battle.Units;
   import bsa.core.Speech;
   import bsa.loc.Loc;
   import bsa.input.Keymap;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import engine.battle.ability.def.BattleAbilityTag;
   import engine.battle.board.model.IBattleEntity;
   import engine.gui.BattleHudConfig;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import game.gui.page.BattleHudPage;

   /**
    * The choice the game shows over a targeted enemy: attack its strength or
    * break its armor, each with willpower added by Left and Right. Enter
    * attacks, Escape goes back to the board.
    */
   public class BattleAttackScreen extends Screen
   {
      private var battle:BattleScreen;

      /** Willpower added to each attack, by ability tag name. */
      private var stars:Object = {};

      /** The target and turn the willpower was added for: another attacker starts afresh. */
      private var starsFor:IBattleEntity;

      private var starsTurn:Object;

      public function BattleAttackScreen(stage:Stage, battle:BattleScreen)
      {
         super(stage);
         this.battle = battle;
      }

      override public function get key():String
      {
         return "battle_attack";
      }

      override public function get title():String
      {
         return Loc.list([Units.name(battle.target), Units.condition(battle.target)]);
      }

      override public function get priority():int
      {
         return 20;
      }

      override public function get instance():Object
      {
         return battle.target;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      /** A tutorial that opens the menu itself is still saying what to do in it. */
      override public function get queues():Boolean
      {
         return true;
      }

      override public function get spaceActivates():Boolean
      {
         return true;
      }

      override public function announces(previous:Screen):Boolean
      {
         return !(previous is TutorialScreen);
      }

      override public function isActive():Boolean
      {
         if (!battle.target)
            return false;
         if (!battle.isActive())
            return false;
         if (!Battle.canStrike || !battle.target.alive || Battle.turn.turnInteract != battle.target)
         {
            battle.target = null;
            return false;
         }
         return true;
      }

      /** The game's own arrow keys and Space would pick units and start the battle. */
      override public function get keepsKeys():Boolean
      {
         return true;
      }

      /** The board's keys do nothing here, and the game mustn't get them. */
      override public function action(e:KeyboardEvent):String
      {
         return Keymap.battle(e);
      }

      override public function perform(action:String):Boolean
      {
         return Keymap.battleOnly(action);
      }

      override public function build():Vector.<Group>
      {
         if (starsFor != battle.target || starsTurn != Battle.turn)
         {
            starsFor = battle.target;
            starsTurn = Battle.turn;
            stars = {};
         }
         var g:Group = new Group();
         g.add(option(BattleAbilityTag.ATTACK_STR));
         g.add(option(BattleAbilityTag.ATTACK_ARM));
         var groups:Vector.<Group> = new Vector.<Group>();
         groups.push(g);
         return groups;
      }

      private function option(tag:BattleAbilityTag):Control
      {
         var target:IBattleEntity = battle.target;
         var base:Object = Units.attack(tag, target);
         if (!base)
            return null;
         var added:int = int(stars[tag.name]);
         var most:int = Battle.hudConfig.enemyPopupStars ? Math.min(BattleHudPage.calculateRemainingTurnMaxStars(Battle.turn), base.max) : 0;
         var c:Control = new Control("attack_" + tag.name, function():String
         {
            return Units.attackText(tag, Units.attack(tag, target, int(stars[tag.name])) || base);
         });
         c.value = function():String
         {
            return Cursor.willpower(int(stars[tag.name])) || (most ? Loc.t("battle.no_willpower", {max: most}) : null);
         };
         c.adjust = function(step:int):void
         {
            stars[tag.name] = Math.max(0, Math.min(most, int(stars[tag.name]) + step));
         };
         c.adjusted = function():String
         {
            return Loc.list([c.value(), c.label()]);
         };
         c.enabled = function():Boolean
         {
            return allowed(tag);
         };
         if (allowed(tag) && Battle.hudConfig.enemyPopupMinStars > added)
            c.tooltip = function():String
            {
               return Loc.t("battle.needs_willpower", {count: Battle.hudConfig.enemyPopupMinStars});
            };
         c.activate = function():void
         {
            if (Battle.hudConfig.enemyPopupMinStars > int(stars[tag.name]))
            {
               Speech.say(Loc.t("battle.needs_willpower", {count: Battle.hudConfig.enemyPopupMinStars}));
               return;
            }
            battle.target = null;
            Battle.hud.guiEnemyPopupExecute(base.id, int(stars[tag.name]));
         };
         return c;
      }

      /** Tutorials open one attack at a time. */
      private static function allowed(tag:BattleAbilityTag):Boolean
      {
         var c:BattleHudConfig = Battle.hudConfig;
         return c.enemyPopup && (tag == BattleAbilityTag.ATTACK_STR ? c.enemyPopupStrength : c.enemyPopupArmor);
      }

      override public function back():Boolean
      {
         // A tutorial that has got this far has no way back.
         if (Battle.restricted)
            return true;
         battle.target = null;
         Battle.turn.attackMode = false;
         Battle.fsm.interact = Battle.actor;
         battle.cursor.say();
         return true;
      }
   }
}
