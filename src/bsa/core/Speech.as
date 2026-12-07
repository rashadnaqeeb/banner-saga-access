package bsa.core
{
   import flash.desktop.NativeProcess;
   import flash.desktop.NativeProcessStartupInfo;
   import flash.events.NativeProcessExitEvent;
   import flash.events.ProgressEvent;
   import flash.filesystem.File;
   import flash.system.Capabilities;

   /**
    * Speech output through the bsa_speech helper process (see
    * speech/bsa_speech.c), which wraps Prism. One command per line on the
    * helper's standard input.
    */
   public class Speech
   {
      /** Development: log speech without speaking it (see DevMute). */
      public static var muted:Boolean;

      private static var process:NativeProcess;

      /** The player has pressed a key since anything was said. */
      private static var keyed:Boolean;

      public static function start():void
      {
         if (process && process.running)
            return;
         if (!NativeProcess.isSupported)
         {
            Log.error("NativeProcess not supported; no speech");
            return;
         }
         var windows:Boolean = Capabilities.os.indexOf("Windows") >= 0; // loc-ok: an OS name, not speech
         var exe:File = File.applicationDirectory.resolvePath("bsa/" + (windows ? "bsa_speech.exe" : "bsa_speech"));
         if (!exe.exists)
         {
            Log.error("speech helper not found at " + exe.nativePath);
            return;
         }
         var info:NativeProcessStartupInfo = new NativeProcessStartupInfo();
         info.executable = exe;
         info.workingDirectory = exe.parent;
         process = new NativeProcess();
         process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, onOutput);
         process.addEventListener(NativeProcessExitEvent.EXIT, onExit);
         try
         {
            process.start(info);
         }
         catch (e:Error)
         {
            Log.error("speech helper failed to start", e);
            process = null;
         }
      }

      public static function stop():void
      {
         if (process && process.running)
         {
            process.closeInput();
            process.exit(true);
         }
         process = null;
      }

      /** A key was pressed: the next thing said interrupts, queued or not. */
      public static function keyPressed():void
      {
         keyed = true;
      }

      /** Speaks text, interrupting current speech unless queue is true. */
      public static function say(text:String, queue:Boolean = false):void
      {
         if (!text)
            return;
         if (keyed)
            queue = keyed = false;
         Log.info((queue ? "say (queued): " : "say: ") + text);
         send((queue ? "Q" : "S") + text.replace(/[\r\n]+/g, " "));
      }

      public static function silence():void
      {
         send("X");
      }

      private static function send(line:String):void
      {
         if (muted || !process || !process.running)
            return;
         try
         {
            process.standardInput.writeUTFBytes(line + "\n");
         }
         catch (e:Error)
         {
            Log.error("speech write failed", e);
         }
      }

      private static function onOutput(e:ProgressEvent):void
      {
         var out:String = process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
         Log.info("speech: " + out.replace(/\s+$/, ""));
      }

      private static function onExit(e:NativeProcessExitEvent):void
      {
         Log.info("speech helper exited with code " + e.exitCode);
      }
   }
}
