package bsa.core
{
   import flash.desktop.NativeApplication;
   import flash.desktop.NativeProcess;
   import flash.desktop.NativeProcessStartupInfo;
   import flash.events.Event;
   import flash.events.TimerEvent;
   import flash.filesystem.File;
   import flash.system.Capabilities;
   import flash.utils.Timer;

   /**
    * On macOS the game never finishes quitting: it asks to exit, AppKit
    * waits for an answer that never comes, and the window stays up with the
    * game stuck (it does this without the mod too). Once the game has had
    * time to clean up, this ends the process.
    */
   public class ExitGuard
   {
      /** The game waits half a second before it asks to exit; this leaves it plenty more. */
      private static const GRACE_MS:int = 2000;

      private static var timer:Timer;

      public static function start():void
      {
         if (Capabilities.os.indexOf("Mac") < 0) // loc-ok: an OS name, not speech
            return;
         NativeApplication.nativeApplication.addEventListener(Event.EXITING, onExiting);
      }

      public static function stop():void
      {
         NativeApplication.nativeApplication.removeEventListener(Event.EXITING, onExiting);
         if (timer)
            timer.stop();
         timer = null;
      }

      private static function onExiting(e:Event):void
      {
         if (timer)
            return;
         Log.info("game exiting; ending it in " + GRACE_MS + " ms");
         timer = new Timer(GRACE_MS, 1);
         timer.addEventListener(TimerEvent.TIMER_COMPLETE, end);
         timer.start();
      }

      /** Kills the game's own process: the shell's parent. */
      private static function end(e:TimerEvent):void
      {
         Log.info("game still up after exiting; ending it");
         Speech.stop();
         try
         {
            var info:NativeProcessStartupInfo = new NativeProcessStartupInfo();
            info.executable = new File("/bin/sh");
            info.arguments = Vector.<String>(["-c", "kill -9 $PPID"]);
            new NativeProcess().start(info);
         }
         catch (err:Error)
         {
            Log.error("couldn't end the game", err);
         }
      }
   }
}
