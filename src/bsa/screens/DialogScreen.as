package bsa.screens
{
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.loc.Reword;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.GuiDialog;

   /**
    * The game's message box (confirmations, errors, "please wait"). Opens by
    * reading its title and message, then the first button; the message stays
    * in the list above the buttons. Some have no buttons and close themselves.
    */
   public class DialogScreen extends PanelScreen
   {
      public function DialogScreen(stage:Stage)
      {
         super(stage, GuiDialog, "dialog", null, 100);
      }

      /** One dialog can replace another directly; each is announced. */
      override public function get instance():Object
      {
         return panel;
      }

      override public function get title():String
      {
         return Loc.list([field("title"), Reword.text(field("body"))]);
      }

      /** A dialog can come up in a battle, where the game's own arrow keys pick units. */
      override public function get keepsKeys():Boolean
      {
         return true;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:DisplayObjectContainer = panel;
         if (!p)
            return groups;
         var g:Group = new Group();
         if (title)
            g.add(Control.text(p, function():String
            {
               return title;
            }));
         var close:IGuiGpNavButton = closeButton;
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(p))
            g.add(b == close ? Control.close(b) : Control.fromButton(b));
         groups.push(g);
         return groups;
      }

      /** The first button; with none, nothing, as the message has just been read. */
      override public function initialFocus(groups:Vector.<Group>):Object
      {
         for each (var g:Group in groups)
            for each (var c:Control in g.controls)
               if (c.role != Role.TEXT)
                  return c.id;
         return null;
      }

      /** The game gives Space to the first button whatever has focus here. */
      override public function get spaceActivates():Boolean
      {
         return true;
      }

      /** The game's own Escape: close, else the second button, else the only one. */
      override public function back():Boolean
      {
         var d:GuiDialog = panel as GuiDialog;
         if (!d)
            return false;
         d.pressEscape();
         return true;
      }

      private function field(name:String):String
      {
         var p:DisplayObjectContainer = panel;
         var tf:TextField = p ? p.getChildByName(name) as TextField : null;
         return tf ? Text.clean(tf.text) : "";
      }
   }
}
