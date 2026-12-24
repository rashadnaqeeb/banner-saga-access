package bsa.screens
{
   import bsa.core.Speech;
   import bsa.input.KeyNames;
   import bsa.input.Keys;
   import bsa.loc.Loc;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * Waits for the key an action is to have; Escape cancels. A key another
    * action has is refused once with that action's name; pressing it again
    * takes it.
    */
   public class KeyCaptureScreen extends Screen
   {
      /** Command, Shift, Control, Alt, the locks and the Windows keys. */
      private static const MODIFIERS:Array = [0, 15, 16, 17, 18, 20, 91, 92, 144, 145];

      /** The action waiting for a key, or null. */
      private static var target:String;

      private static var adding:Boolean;

      /** The taken key the player has been told about. */
      private static var warned:String;

      public function KeyCaptureScreen(stage:Stage)
      {
         super(stage);
      }

      public static function open(action:String, add:Boolean):void
      {
         target = action;
         adding = add;
         warned = null;
      }

      override public function get key():String
      {
         return "key_capture";
      }

      override public function get priority():int
      {
         return 1003;
      }

      override public function get title():String
      {
         return Loc.t("rebind.prompt", {action: Keys.label(target), escape: KeyNames.name(Keyboard.ESCAPE)});
      }

      override public function get prompt():Boolean
      {
         return true;
      }

      override public function get emptyText():String
      {
         return "";
      }

      override public function isActive():Boolean
      {
         return target != null;
      }

      override public function get takesKeys():Boolean
      {
         return true;
      }

      override public function pressed(e:KeyboardEvent):void
      {
         if (!target || MODIFIERS.indexOf(int(e.keyCode)) >= 0)
            return;
         if (e.keyCode == Keyboard.ESCAPE)
         {
            target = null;
            Speech.say(Loc.t("rebind.cancelled"));
            return;
         }
         var chord:String = Keys.chord(e);
         var name:String = Keys.chordName(chord);
         if (Keys.reserved(target, e))
         {
            Speech.say(Loc.t("rebind.fixed", {key: name}));
            return;
         }
         var owners:Array = Keys.owners(target, chord);
         for each (var owner:String in owners)
            if (Keys.isLast(owner, chord))
            {
               Speech.say(Loc.t("rebind.last", {key: name, other: Keys.label(owner)}));
               return;
            }
         if (owners.length && warned != chord)
         {
            warned = chord;
            Speech.say(Loc.t("rebind.taken", {key: name, other: Keys.label(owners[0])}));
            return;
         }
         Keys.assign(target, chord, adding);
         target = null;
      }
   }
}
