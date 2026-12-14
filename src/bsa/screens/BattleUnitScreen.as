package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.battle.Units;
   import bsa.core.Speech;
   import bsa.input.Keymap;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import engine.battle.board.model.IBattleEntity;
   import engine.entity.def.IEntityDef;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;

   /** A unit's details, one line each, opened with I on the board; Escape closes it. */
   public class BattleUnitScreen extends Screen
   {
      private var battle:BattleScreen;

      public function BattleUnitScreen(stage:Stage, battle:BattleScreen)
      {
         super(stage);
         this.battle = battle;
      }

      override public function get key():String
      {
         return "battle_unit";
      }

      override public function get title():String
      {
         return Units.sided(battle.inspected);
      }

      override public function get priority():int
      {
         return 20;
      }

      override public function get instance():Object
      {
         return battle.inspected;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function isActive():Boolean
      {
         if (battle.inspected && (!Battle.running || !battle.inspected.alive || battle.inspected.cleanedup))
            battle.inspected = null;
         return battle.inspected != null && battle.isActive();
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return "unit_0";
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
         var g:Group = new Group();
         var n:int = 0;
         for each (var line:String in Units.details(battle.inspected))
            g.add(text("unit_" + n++, line));
         var groups:Vector.<Group> = new Vector.<Group>();
         groups.push(g);
         return groups;
      }

      private static function text(id:String, line:String):Control
      {
         return Control.text(id, function():String
         {
            return line;
         });
      }

      override public function get subject():IEntityDef
      {
         return battle.inspected ? battle.inspected.def : null;
      }

      override public function back():Boolean
      {
         var e:IBattleEntity = battle.listed();
         battle.inspected = null;
         // Back to the turn order if it was opened from there.
         if (e)
            Speech.say(Loc.list([Units.sided(e), Units.condition(e)]));
         else
            battle.cursor.say();
         return true;
      }
   }
}
