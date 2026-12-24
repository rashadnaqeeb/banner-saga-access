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
      /** Which game this build is for: 1, 2 or 3 (The Banner Saga 1 to 3), set by build.py. */
      public static const SAGA:int = CONFIG::SAGA;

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

      /** The game's version number ("2.58.17"), or "" while it's still loading. */
      public static function get version():String
      {
         var c:GameConfig = config;
         if (!c || !c.context || !c.context.appInfo)
            return "";
         CONFIG::saga3
         {
            return c.context.appInfo.buildInfo.id.number;
         }
         CONFIG::saga1
         {
            return c.context.appInfo.buildVersion;
         }
         CONFIG::saga2
         {
            return c.context.appInfo.buildVersion;
         }
      }

      /** Playing Eternal Arena, Banner Saga 3's custom battles. */
      public static function get eternalArena():Boolean
      {
         CONFIG::saga3
         {
            var c:GameConfig = config;
            return c && c.saga && c.saga.isEternalArena;
         }
         return false;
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
