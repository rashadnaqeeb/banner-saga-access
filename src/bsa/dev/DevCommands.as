package bsa.dev
{
   import bsa.core.Log;
   import flash.events.TimerEvent;
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;
   import flash.utils.Timer;

   /**
    * Development only: lets tools drive the mod without sending keystrokes to
    * the desktop. Polls bsa_cmd.txt in the application storage directory (next
    * to bsa.log); each line is a command, run in order, and the file is
    * deleted once read. "wait <ms>" pauses before the following commands.
    */
   public class DevCommands
   {
      private var file:File;

      private var timer:Timer;

      private var handler:Function;

      private var queue:Array = [];

      private var resumeAt:Number = 0;

      public function DevCommands(handler:Function)
      {
         this.handler = handler;
         file = File.applicationStorageDirectory.resolvePath("bsa_cmd.txt");
         timer = new Timer(100);
         timer.addEventListener(TimerEvent.TIMER, tick);
         timer.start();
      }

      public function dispose():void
      {
         timer.stop();
         timer.removeEventListener(TimerEvent.TIMER, tick);
      }

      private function tick(e:TimerEvent):void
      {
         try
         {
            if (file.exists)
            {
               var stream:FileStream = new FileStream();
               stream.open(file, FileMode.READ);
               var text:String = stream.readUTFBytes(stream.bytesAvailable);
               stream.close();
               file.deleteFile();
               for each (var line:String in text.split(/\r?\n/))
                  if (line.replace(/\s+/g, ""))
                     queue.push(line.replace(/^\s+|\s+$/g, ""));
            }
            while (queue.length && new Date().time >= resumeAt)
            {
               var cmd:String = queue.shift();
               var m:Array = cmd.match(/^wait\s+(\d+)$/);
               if (m)
               {
                  resumeAt = new Date().time + int(m[1]);
                  continue;
               }
               Log.info("cmd: " + cmd);
               if (!handler(cmd))
                  Log.error("unknown command: " + cmd);
               // A command can unload the mod (reload); stop if it did.
               if (!timer.running)
                  return;
            }
         }
         catch (err:Error)
         {
            Log.error("command failed", err);
         }
      }
   }
}
