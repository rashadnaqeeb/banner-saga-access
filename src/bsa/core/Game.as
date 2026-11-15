package bsa.core
{
   import engine.core.locale.Locale;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.cfg.GameConfig;
   import game.view.GameWrapper;

   /**
    * Entry points into the running game: its wrapper (the root of every
    * game screen), configuration and current locale.
    */
   public class Game
   {
      private static var stage:Stage;

      private static var _wrapper:GameWrapper;

      public static function init(s:Stage):void
      {
         stage = s;
         _wrapper = null;
      }

      /** The GameWrapper, two levels under the stage (stage, overlay sprite, wrapper). */
      public static function get wrapper():GameWrapper
      {
         if (_wrapper && _wrapper.stage)
            return _wrapper;
         _wrapper = stage ? findWrapper(stage) : null;
         return _wrapper;
      }

      public static function get config():GameConfig
      {
         var w:GameWrapper = wrapper;
         return w ? w.config : null;
      }

      /** The game's current locale, or null while it's still loading. */
      public static function get locale():Locale
      {
         var c:GameConfig = config;
         return c && c.context ? c.context.locale : null;
      }

      private static function findWrapper(node:DisplayObjectContainer):GameWrapper
      {
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var child:DisplayObjectContainer = node.getChildAt(i) as DisplayObjectContainer;
            if (!child)
               continue;
            if (child is GameWrapper)
               return GameWrapper(child);
            if (node is Stage)
            {
               var found:GameWrapper = findWrapper(child);
               if (found)
                  return found;
            }
         }
         return null;
      }
   }
}
