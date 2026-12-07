package bsa.screens
{
   import bsa.ui.Group;
   import flash.display.Stage;

   /**
    * One of the game's screens, as the mod presents it. The navigator polls
    * isActive on every registered screen (highest priority first) and builds
    * the first active one. build is immediate mode: declare groups and
    * controls fresh from live game state on every call, nothing retained.
    */
   public class Screen
   {
      protected var stage:Stage;

      public function Screen(stage:Stage)
      {
         this.stage = stage;
      }

      /** Stable identity, also used to remember focus while the screen is covered. */
      public function get key():String
      {
         return "screen";
      }

      /** Spoken when the screen comes up, already localized; empty for nothing. */
      public function get title():String
      {
         return "";
      }

      /**
       * What the screen is showing, when one screen can stand for several in
       * a row (dialogs): a change is announced as a new screen.
       */
      public function get instance():Object
      {
         return null;
      }

      /**
       * Whether the screen reopens where it was left. Coming back to it from
       * a dialog always does.
       */
      public function get remembersFocus():Boolean
      {
         return true;
      }

      /** Whether Space activates the focused control here, rather than going to the game. */
      public function get spaceActivates():Boolean
      {
         return false;
      }

      /** Checked before lower ones; overlays and panels rank above what they cover. */
      public function get priority():int
      {
         return 0;
      }

      /**
       * The id of the control the screen opens on, or null for the default
       * (the first selected option, else the first available control). Called
       * after build.
       */
      public function initialFocus(groups:Vector.<Group>):Object
      {
         return null;
      }

      public function isActive():Boolean
      {
         return false;
      }

      public function build():Vector.<Group>
      {
         return new Vector.<Group>();
      }

      /** Escape. Return false to let the game handle the key. */
      public function back():Boolean
      {
         return false;
      }
   }
}
