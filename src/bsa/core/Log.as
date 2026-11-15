package bsa.core
{
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;

   /**
    * The mod's log: bsa.log in the game's application storage directory
    * (macOS: ~/Library/Application Support/TheBannerSaga/Local Store/;
    * Windows: %APPDATA%\TheBannerSaga\Local Store\). The boot loader writes
    * to the same file with a [boot] prefix.
    */
   public class Log
   {
      private static var file:File;

      public static function info(msg:String):void
      {
         write("[info] " + msg);
      }

      public static function error(msg:String, e:Error = null):void
      {
         write("[error] " + msg + (e ? " " + e.getStackTrace() : ""));
      }

      private static function write(line:String):void
      {
         try
         {
            if (!file)
               file = File.applicationStorageDirectory.resolvePath("bsa.log");
            var stream:FileStream = new FileStream();
            stream.open(file, FileMode.APPEND);
            stream.writeUTFBytes(stamp() + " " + line + "\n");
            stream.close();
         }
         catch (e:Error)
         {
         }
      }

      private static function stamp():String
      {
         var d:Date = new Date();
         return pad(d.hours) + ":" + pad(d.minutes) + ":" + pad(d.seconds);
      }

      private static function pad(n:int):String
      {
         return n < 10 ? "0" + n : String(n);
      }
   }
}
