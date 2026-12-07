package bsa.input
{
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * Which key does what, in one place.
    *
    *   Up / Down          previous / next control in the group
    *   Tab / Shift+Tab    next / previous group
    *   Home / End         first / last control in the group
    *   Left / Right       adjust the focused control (sliders)
    *   Enter              activate
    *   Space              activate, in dialogs only
    *   Delete / Backspace delete the focused item (saves)
    *   Escape             back
    *   Ctrl+Shift+R       reload the mod (development)
    *   Ctrl+Shift+D       log the screen (development)
    */
   public class Keymap
   {
      /** The navigation action for a key press, or null. */
      public static function nav(e:KeyboardEvent):String
      {
         if (e.ctrlKey || e.altKey)
            return null;
         switch (e.keyCode)
         {
            case Keyboard.DOWN: return Action.NEXT;
            case Keyboard.UP: return Action.PREV;
            case Keyboard.TAB: return e.shiftKey ? Action.PREV_GROUP : Action.NEXT_GROUP;
            case Keyboard.HOME: return Action.FIRST;
            case Keyboard.END: return Action.LAST;
            case Keyboard.LEFT: return Action.DECREASE;
            case Keyboard.RIGHT: return Action.INCREASE;
            case Keyboard.ENTER: return Action.ACTIVATE;
            case Keyboard.SPACE: return Action.SPACE;
            case Keyboard.DELETE: return Action.DELETE;
            case Keyboard.BACKSPACE: return Action.DELETE;
            case Keyboard.ESCAPE: return Action.BACK;
         }
         return null;
      }

      /** The development action for a key press, or null. */
      public static function dev(e:KeyboardEvent):String
      {
         if (!e.ctrlKey || !e.shiftKey || e.altKey)
            return null;
         switch (e.keyCode)
         {
            case Keyboard.R: return Action.RELOAD;
            case Keyboard.D: return Action.DUMP;
         }
         return null;
      }

      /** Keys that leave a text box the player is typing in. */
      public static function leavesTextBox(e:KeyboardEvent):Boolean
      {
         return e.keyCode == Keyboard.ENTER || e.keyCode == Keyboard.ESCAPE || e.keyCode == Keyboard.TAB;
      }
   }
}
