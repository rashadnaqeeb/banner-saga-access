package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.ui.UiScan;
   import flash.display.Stage;

   /**
    * The moments between a battle's end and its results, when only the
    * game's floating numbers are on the board: nothing to say or do.
    */
   public class BattleEndScreen extends Screen
   {
      public function BattleEndScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "battle_end";
      }

      override public function get priority():int
      {
         return 9;
      }

      override public function isActive():Boolean
      {
         return Battle.board != null && !Battle.running && Battle.page && UiScan.activeLayer(stage) == Battle.page;
      }

      override public function announces(previous:Screen):Boolean
      {
         return false;
      }

      override public function get loading():Boolean
      {
         return true;
      }
   }
}
