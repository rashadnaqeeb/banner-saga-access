package bsa.screens
{
   import bsa.core.Settings;
   import bsa.core.Speech;
   import bsa.core.UpdateCheck;
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.input.Keys;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;

   /**
    * The mod's settings, over anything, on Ctrl+M; Ctrl+M or Escape closes
    * them. One group per kind of setting, then the update check and the mod's version.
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
         var keys:Group = new Group(Loc.t("help.title"));
         for each (var action:String in Keys.ALL)
            keys.add(binding(action));
         var all:Control = new Control("keys_reset", function():String
         {
            return Loc.t("keys.reset_all");
         });
         all.activate = resetAll;
         keys.add(all);
         var about:Group = new Group();
         about.add(toggle(Settings.CHECK_UPDATES));
         about.add(Control.text("mod_version", function():String
         {
            return Loc.t("mod.version", {version: UpdateCheck.VERSION});
         }));
         return Vector.<Group>([announce, battle, keys, about]);
      }

      /** An action and its keys: Enter gives it a new one, Delete offers the rest. */
      private function binding(action:String):Control
      {
         var c:Control = new Control("key_" + action, function():String
         {
            return Keys.label(action);
         });
         c.value = function():String
         {
            return Keys.all(action);
         };
         c.activate = function():void
         {
            KeyCaptureScreen.open(action, false);
         };
         c.remove = function():void
         {
            ChoiceScreen.open(Keys.label(action), [
               {label: Loc.t("keys.add"), act: function():void { KeyCaptureScreen.open(action, true); }},
               {label: Loc.t("keys.clear"), act: function():void { clear(action); }},
               {label: Loc.t("keys.reset"), act: function():void { Keys.reset(action); }}]);
         };
         c.removeHelp = Loc.t("help.key_options");
         return c;
      }

      private static function clear(action:String):void
      {
         if (Keys.essential(action))
            Speech.say(Loc.t("rebind.needed", {action: Keys.label(action)}));
         else
            Keys.clear(action);
      }

      private static function resetAll():void
      {
         var changed:Array = Keys.changed();
         if (!changed.length)
         {
            Speech.say(Loc.t("keys.nothing_changed"));
            return;
         }
         ChoiceScreen.open(Loc.t("keys.reset_list", {names: Loc.list(changed.map(function(id:String, i:int, a:Array):String
         {
            return Keys.label(id);
         }))}), [{label: Loc.t("keys.reset_all"), act: Keys.resetAll}]);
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
