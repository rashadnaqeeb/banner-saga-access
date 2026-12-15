package bsa.screens
{
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import engine.gui.IGuiGpNavButton;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.GuiSagaNewGame;

   /**
    * Starting a new game in the second and third games: import a save from
    * the game before, or choose Rook or Alette to carry on without one. The
    * heroes are radio buttons whose description is the game's own text for
    * each, which it only shows once one is chosen; Confirm appears then.
    */
   public class NewGameScreen extends PanelScreen
   {
      public function NewGameScreen(stage:Stage)
      {
         super(stage, GuiSagaNewGame, "new_game");
      }

      private function get gui():GuiSagaNewGame
      {
         return panel as GuiSagaNewGame;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:GuiSagaNewGame = gui;
         if (!p || !p._button$confirm)
            return groups;
         var g:Group = new Group();
         if (p._button$newgame_import_save.visible)
            g.add(Control.fromButton(p._button$newgame_import_save));
         g.add(hero(p, p._button$newgame_choose_rook, "hero_rook", p._description$newgame_desc_rook));
         g.add(hero(p, p._button$newgame_choose_alette, "hero_alette", p._description$newgame_desc_alette));
         if (p._button$confirm.visible)
            g.add(Control.fromButton(p._button$confirm));
         if (p._buttonClose.visible)
            g.add(Control.close(p._buttonClose));
         groups.push(g);
         return groups;
      }

      private static function hero(p:GuiSagaNewGame, b:ButtonWithIndex, id:String, desc:TextField):Control
      {
         var c:Control = Control.fromButton(b);
         c.role = Role.RADIO;
         c.selected = function():Boolean
         {
            return p.selection == id;
         };
         c.tooltip = function():String
         {
            return desc ? Text.clean(desc.text) : "";
         };
         return c;
      }

      /** Escape: the close button, which is only there for the mouse; it leaves without a choice either way. */
      override public function back():Boolean
      {
         var p:GuiSagaNewGame = gui;
         if (!p || !p._buttonClose)
            return false;
         p._buttonClose.press();
         return true;
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         var p:GuiSagaNewGame = gui;
         return p ? p._buttonClose : null;
      }
   }
}
