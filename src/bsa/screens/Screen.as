package bsa.screens
{
   import engine.entity.def.IEntityDef;
   import bsa.ui.Group;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;

   /**
    * One of the game's screens, as the mod presents it. The navigator polls
    * isActive on every registered screen (highest priority first) and builds
    * the first active one. build is immediate mode: declare groups and
    * controls fresh from live game state on every call, nothing retained.
    */
   public class Screen
   {
      protected var stage:Stage;

      /** The id of the focused control, set by the navigator. */
      public var focused:Object;

      /** Set to a control's id to have the navigator move focus there. */
      public var focusRequest:Object;

      /** Makes that move silent, when the screen has spoken already. */
      public var focusQuietly:Boolean;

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

      /**
       * Whether this is a question over one of the mod's own screens:
       * closing it goes back to the control it came from, and only that is said.
       */
      public function get prompt():Boolean
      {
         return false;
      }

      /** Whether every key press goes to pressed, before anything else sees it. */
      public function get takesKeys():Boolean
      {
         return false;
      }

      public function pressed(e:KeyboardEvent):void
      {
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

      /** Whether coming to the screen from another is announced at all. */
      public function announces(previous:Screen):Boolean
      {
         return true;
      }

      /** Whether the screen's announcement waits for what's being said. */
      public function get queues():Boolean
      {
         return false;
      }

      /** Called on every poll, whether or not the screen is showing. */
      public function tick():void
      {
      }

      /** The mod is unloading: remove anything hooked into the game. */
      public function dispose():void
      {
      }

      /** The screen's own action for a key, or null for the usual one. */
      public function action(e:KeyboardEvent):String
      {
         return null;
      }

      /** Keeps the mod's keys from the game even when the screen has no use for them. */
      public function get keepsKeys():Boolean
      {
         return false;
      }

      /** Handles an action before the navigator does; false to leave it to the navigator. */
      public function perform(action:String):Boolean
      {
         return false;
      }

      /** Whether the screen is still loading, so an empty one says so rather than "nothing here". */
      public function get loading():Boolean
      {
         return false;
      }

      /** The hero this screen is about, whose portrait F2 describes, or null. */
      public function get subject():IEntityDef
      {
         return null;
      }

      /** What to say when the screen has nothing to move to (empty for silence), or null for the usual. */
      public function get emptyText():String
      {
         return null;
      }

      /**
       * The screen's own keys for the F1 help, as sections of already
       * localized lines: [{name, lines}]. The usual list keys are added
       * after them unless listKeys is false.
       */
      public function help():Array
      {
         return [];
      }

      /** Whether the usual list keys (Up and Down, Tab, Enter...) apply here, for the F1 help. */
      public function get listKeys():Boolean
      {
         return true;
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
