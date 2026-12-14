package bsa.core
{
   import com.stoicstudio.platform.PlatformInput;
   import engine.core.gp.GpSource;
   import engine.core.gp.KeyboardGpDevice;
   import flash.events.Event;

   /**
    * Keeps the game in mouse mode. The game treats the keyboard as a gamepad:
    * any key it sees switches it to gamepad mode, which hides Close, Exit and
    * Options buttons on many screens and words tutorials for the gamepad. The
    * mod's keys are the player's way in, so a switch made by the keyboard is
    * undone; a real gamepad still switches.
    */
   public class MouseMode
   {
      public static function start():void
      {
         PlatformInput.dispatcher.addEventListener(PlatformInput.EVENT_LAST_INPUT, onChange);
         onChange(null);
      }

      public static function stop():void
      {
         PlatformInput.dispatcher.removeEventListener(PlatformInput.EVENT_LAST_INPUT, onChange);
      }

      private static function onChange(e:Event):void
      {
         if (PlatformInput.lastInputGp && (!GpSource.primaryDevice || GpSource.primaryDevice is KeyboardGpDevice))
         {
            Log.info("keyboard took for a gamepad: back to mouse mode");
            PlatformInput.touchInputMouse();
         }
      }
   }
}
