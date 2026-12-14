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
    *   Shift+Up / Down    move the focused item earlier / later (the battle party)
    *   Page Down / Up     next / previous (the hero in the details page)
    *   Escape             back
    *
    * In battles, on the board:
    *   Arrows             move the cursor
    *   Enter              move there, attack, choose a target, open the acting unit's actions
    *   Backspace          go back to where the cursor was before the last jump (J, Space, A, the turn order)
    * and anywhere in the battle:
    *   , . /              scanner: your units, enemies, things on the ground, nearest
    *                      first; with Shift, the previous one
    *   J                  jump the cursor to the scanner's result
    *   Space              the acting unit
    *   A                  next target in range; with Shift, previous
    *   Q                  use an ability (again: the next one); - and = change its rank
    *   W                  set a waypoint
    *   E                  rest, end the turn, or start the battle; press twice
    *   H                  blow the horn
    *   S                  who could attack this tile
    *   I                  the unit's details
    *   T                  the turn order
    * The game's own number keys and Ctrl+Left / Right are blocked.
    *
    * Everywhere:
    *   F1                 the keys that work here
    *   F2                 what the scene, battlefield or conversation backdrop looks like,
    *                      and in conversations who stands where
    *   Shift+F2           what the character speaking looks like
    *   Ctrl+M             the mod's settings
    *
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
            case Keyboard.DOWN: return e.shiftKey ? Action.MOVE_DOWN : Action.NEXT;
            case Keyboard.UP: return e.shiftKey ? Action.MOVE_UP : Action.PREV;
            case Keyboard.PAGE_DOWN: return Action.PAGE_NEXT;
            case Keyboard.PAGE_UP: return Action.PAGE_PREV;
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

      /** The battle action for a key press, or null to treat it as navigation. */
      public static function battle(e:KeyboardEvent):String
      {
         if (e.altKey)
            return null;
         if (e.ctrlKey)
            // The game's keys for choosing one of your units.
            return e.keyCode == Keyboard.LEFT || e.keyCode == Keyboard.RIGHT ? Action.BLOCKED : null;
         switch (e.keyCode)
         {
            case Keyboard.COMMA: return e.shiftKey ? Action.PREV_ALLY : Action.NEXT_ALLY;
            case Keyboard.PERIOD: return e.shiftKey ? Action.PREV_ENEMY : Action.NEXT_ENEMY;
            case Keyboard.SLASH: return e.shiftKey ? Action.PREV_GROUND : Action.NEXT_GROUND;
            case Keyboard.A: return e.shiftKey ? Action.PREV_TARGET : Action.NEXT_TARGET;
            case Keyboard.Q: return Action.ABILITY;
            case Keyboard.EQUAL: return Action.RANK_UP;
            case Keyboard.MINUS: return Action.RANK_DOWN;
            case Keyboard.W: return Action.WAYPOINT;
            case Keyboard.E: return Action.END_TURN;
            case Keyboard.H: return Action.HORN;
            case Keyboard.S: return Action.THREAT;
            case Keyboard.I: return Action.INSPECT;
            case Keyboard.T: return Action.TURN_ORDER;
            case Keyboard.J: return Action.SCAN_JUMP;
            // The game's own battle keys.
            case Keyboard.NUMBER_0:
            case Keyboard.NUMBER_1:
            case Keyboard.NUMBER_2:
            case Keyboard.NUMBER_3:
            case Keyboard.NUMBER_4:
            case Keyboard.NUMPAD_1:
            case Keyboard.NUMPAD_2:
            case Keyboard.NUMPAD_3:
            case Keyboard.NUMPAD_4: return Action.BLOCKED;
         }
         return null;
      }

      /** Whether an action exists only on the battle board, not in lists and menus. */
      public static function battleOnly(action:String):Boolean
      {
         return [Action.NEXT, Action.PREV, Action.NEXT_GROUP, Action.PREV_GROUP, Action.FIRST, Action.LAST, Action.DECREASE,
            Action.INCREASE, Action.ACTIVATE, Action.SPACE, Action.DELETE, Action.BACK, Action.MOVE_UP, Action.MOVE_DOWN,
            Action.PAGE_NEXT, Action.PAGE_PREV].indexOf(action) < 0;
      }

      /** Whether holding an action's key down mustn't do it again: it would confirm itself. */
      public static function once(action:String):Boolean
      {
         return [Action.ACTIVATE, Action.SPACE, Action.END_TURN, Action.HORN].indexOf(action) >= 0;
      }

      /** The mod's own keys that work over any screen, or null. */
      public static function global(e:KeyboardEvent):String
      {
         if (e.altKey)
            return null;
         if (e.keyCode == Keyboard.F1 && !e.ctrlKey && !e.shiftKey)
            return Action.HELP;
         if (e.keyCode == Keyboard.F2 && !e.ctrlKey)
            return e.shiftKey ? Action.DESCRIBE_SPEAKER : Action.DESCRIBE;
         if (e.keyCode == Keyboard.M && e.ctrlKey && !e.shiftKey)
            return Action.MOD_MENU;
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
