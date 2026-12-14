package bsa.screens
{
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;

   /**
    * F1: the keys that work where the player was, read when they asked, one
    * group per section. F1 or Escape closes it.
    */
   public class HelpScreen extends Screen
   {
      /** The sections ([{name, lines}]) while the help is open, else null. */
      public static var sections:Array;

      public function HelpScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "help";
      }

      override public function get priority():int
      {
         return 1001;
      }

      override public function get title():String
      {
         return Loc.t("help.title");
      }

      override public function get instance():Object
      {
         return sections;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function isActive():Boolean
      {
         return sections != null;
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
         var out:Vector.<Group> = new Vector.<Group>();
         if (!sections)
            return out;
         for (var i:int = 0; i < sections.length; i++)
         {
            var g:Group = new Group(sections[i].name);
            for (var j:int = 0; j < sections[i].lines.length; j++)
               g.add(Control.text("help_" + i + "_" + j, line(sections[i].lines[j])));
            out.push(g);
         }
         return out;
      }

      private static function line(text:String):Function
      {
         return function():String
         {
            return text;
         };
      }

      override public function back():Boolean
      {
         sections = null;
         return true;
      }
   }
}
