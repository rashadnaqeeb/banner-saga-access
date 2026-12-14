package bsa.screens
{
   import bsa.core.Text;
   import bsa.input.Action;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.text.TextField;
   import flash.ui.Keyboard;
   import game.gui.page.FlashPage;

   /**
    * A full-screen slide: the opening story pages and chapter titles. Its
    * text is read; the game moves on by itself or on Escape, and Enter and
    * Space do the same here.
    */
   public class FlashScreen extends Screen
   {
      public function FlashScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "slide";
      }

      override public function get priority():int
      {
         return 5;
      }

      private function get page():FlashPage
      {
         return UiScan.activeLayer(stage) as FlashPage;
      }

      override public function isActive():Boolean
      {
         return page != null;
      }

      /** Each slide is announced. */
      override public function get instance():Object
      {
         var t:Vector.<TextField> = texts;
         return t.length ? t[0] : null;
      }

      private function get texts():Vector.<TextField>
      {
         var p:FlashPage = page;
         return p ? UiScan.texts(p) : new Vector.<TextField>();
      }

      override public function build():Vector.<Group>
      {
         var g:Group = new Group();
         for each (var tf:TextField in texts)
            g.add(line(tf));
         var groups:Vector.<Group> = new Vector.<Group>();
         groups.push(g);
         return groups;
      }

      private static function line(tf:TextField):Control
      {
         return Control.text(tf, function():String
         {
            return Text.clean(tf.text);
         });
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return groups.length && groups[0].controls.length ? groups[0].controls[0].id : null;
      }

      override public function get loading():Boolean
      {
         return true;
      }

      /** Enter and Space: the game's own key for moving on, Escape. */
      override public function get listKeys():Boolean
      {
         return false;
      }

      override public function help():Array
      {
         return [{name: Loc.t("help.screen"), lines: [Loc.t("help.next_slide")]}];
      }

      override public function perform(action:String):Boolean
      {
         if (action != Action.ACTIVATE && action != Action.SPACE)
            return false;
         stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, 0, Keyboard.ESCAPE));
         stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, 0, Keyboard.ESCAPE));
         return true;
      }
   }
}
