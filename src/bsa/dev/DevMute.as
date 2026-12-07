package bsa.dev
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;

   /**
    * Development only: silences the mod's speech (it's still logged) while
    * tools drive the game. Started by a bsa_mute file next to bsa.log, which
    * devcmd.py launch writes; the same launch turns the game's sound off. The
    * file is used up when the mod loads, so the next ordinary launch speaks;
    * a mod reload writes it again to stay silent.
    */
   public class DevMute
   {
      private static function get file():File
      {
         return File.applicationStorageDirectory.resolvePath("bsa_mute");
      }

      /** Call before anything is spoken. */
      public static function load():void
      {
         Speech.muted = file.exists;
         if (!Speech.muted)
            return;
         file.deleteFile();
         Log.info("speech muted");
      }

      /** Call when the mod unloads. */
      public static function keep():void
      {
         if (!Speech.muted)
            return;
         var stream:FileStream = new FileStream();
         stream.open(file, FileMode.WRITE);
         stream.close();
      }
   }
}
