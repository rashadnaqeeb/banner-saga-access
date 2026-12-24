package bsa.screens
{
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;

   /** A few choices over the mod's settings. Picking one or Escape closes it. */
   public class ChoiceScreen extends Screen
   {
      private static var question:String;

      /** [{label, act}] while it's open, else null. */
      private static var choices:Array;

      public function ChoiceScreen(stage:Stage)
      {
         super(stage);
      }

      public static function open(question:String, choices:Array):void
      {
         ChoiceScreen.question = question;
         ChoiceScreen.choices = choices;
      }

      override public function get key():String
      {
         return "choice";
      }

      override public function get priority():int
      {
         return 1002;
      }

      override public function get title():String
      {
         return question;
      }

      override public function get prompt():Boolean
      {
         return true;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function isActive():Boolean
      {
         return choices != null;
      }

      override public function action(e:KeyboardEvent):String
      {
         return Keymap.nav(e) || Action.BLOCKED;
      }

      override public function get keepsKeys():Boolean
      {
         return true;
      }

      override public function build():Vector.<Group>
      {
         var g:Group = new Group("");
         for (var i:int = 0; choices && i < choices.length; i++)
            g.add(button(i, choices[i]));
         return Vector.<Group>([g]);
      }

      private function button(i:int, choice:Object):Control
      {
         var c:Control = new Control("choice_" + i, function():String
         {
            return choice.label;
         });
         c.activate = function():void
         {
            choices = null;
            choice.act();
         };
         return c;
      }

      override public function back():Boolean
      {
         choices = null;
         return true;
      }
   }
}
