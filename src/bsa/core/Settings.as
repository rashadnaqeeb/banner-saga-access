package bsa.core
{
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;

   /**
    * The player's mod settings, kept in bsa_settings.json next to bsa.log.
    * Settings are on unless listed in OFF, until the player changes them.
    */
   public class Settings
   {
      /** The parts of a control's announcement the player can silence, in the order they're spoken. */
      public static const ROLE:String = "role";

      public static const VALUE:String = "value";

      public static const SELECTED:String = "selected";

      public static const UNAVAILABLE:String = "unavailable";

      public static const POSITION:String = "position";

      public static const DESCRIPTION:String = "description";

      public static const ANNOUNCE:Array = [ROLE, VALUE, SELECTED, UNAVAILABLE, POSITION, DESCRIPTION];

      /** Battle directions as words ("3 north") rather than letters ("3 N"). */
      public static const LONG_DIRECTIONS:String = "long_directions";

      public static const BATTLE:Array = [LONG_DIRECTIONS];

      /** Ask GitHub for a newer release when the game starts (see UpdateCheck). */
      public static const CHECK_UPDATES:String = "check_updates";

      /** Settings that start off. */
      private static const OFF:Array = [LONG_DIRECTIONS];

      private static var values:Object = {};

      private static function get file():File
      {
         return File.applicationStorageDirectory.resolvePath("bsa_settings.json");
      }

      public static function load():void
      {
         values = {};
         if (!file.exists)
            return;
         try
         {
            var stream:FileStream = new FileStream();
            stream.open(file, FileMode.READ);
            var text:String = stream.readUTFBytes(stream.bytesAvailable);
            stream.close();
            values = JSON.parse(text) || {};
         }
         catch (e:Error)
         {
            Log.error("settings unreadable", e);
            values = {};
         }
      }

      public static function on(key:String):Boolean
      {
         return key in values ? values[key] == true : OFF.indexOf(key) < 0;
      }

      public static function toggle(key:String):void
      {
         values[key] = !on(key);
         save();
      }

      /** Something other than a switch the mod keeps (the player's keys), or null. */
      public static function read(key:String):Object
      {
         return values[key];
      }

      public static function put(key:String, value:Object):void
      {
         values[key] = value;
         save();
      }

      private static function save():void
      {
         try
         {
            var stream:FileStream = new FileStream();
            stream.open(file, FileMode.WRITE);
            stream.writeUTFBytes(JSON.stringify(values));
            stream.close();
         }
         catch (e:Error)
         {
            Log.error("settings not saved", e);
         }
      }
   }
}
