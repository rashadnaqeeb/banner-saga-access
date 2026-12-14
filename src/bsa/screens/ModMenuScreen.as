package bsa.screens
{
   import bsa.core.Settings;
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;

   /**
    * The mod's settings, over anything, on Ctrl+M; Ctrl+M or Escape closes
    * them. One group per kind of setting.
    */
   public class ModMenuScreen extends Screen
   {
      public static var open:Boolean;

      public function ModMenuScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "mod_menu";
      }

      override public function get priority():int
      {
         return 1000;
      }

      override public function get title():String
      {
         return Loc.t("mod_menu.title");
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function isActive():Boolean
      {
         return open;
      }

      /** Every key stays with the menu while it's open. */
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
         var announce:Group = new Group(Loc.t("mod_menu.announce"));
         for each (var key:String in Settings.ANNOUNCE)
            announce.add(toggle(key));
         var battle:Group = new Group(Loc.t("mod_menu.battle"));
         for each (key in Settings.BATTLE)
            battle.add(toggle(key));
         return Vector.<Group>([announce, battle]);
      }

      private function toggle(key:String):Control
      {
         var c:Control = new Control("setting_" + key, function():String
         {
            return Loc.t("setting." + key);
         });
         c.role = Role.CHECKBOX;
         c.value = function():String
         {
            return Settings.on(key) ? Loc.t("value.checked") : Loc.t("value.not_checked");
         };
         c.activate = function():void
         {
            Settings.toggle(key);
         };
         return c;
      }

      override public function back():Boolean
      {
         open = false;
         return true;
      }
   }
}
