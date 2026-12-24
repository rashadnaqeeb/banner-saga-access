package bsa.core
{
   import bsa.loc.Loc;
   import flash.events.Event;
   import flash.events.HTTPStatusEvent;
   import flash.events.IOErrorEvent;
   import flash.events.SecurityErrorEvent;
   import flash.net.URLLoader;
   import flash.net.URLRequest;
   import flash.utils.getTimer;

   /**
    * Once per launch, asks GitHub for the mod's latest release and says
    * whether the installer should be run (modelled on Stormwatcher). Nobody
    * pressed a key for it, so the line queues. A failure is only logged.
    *
    * Silent development runs (DevMute) and mod reloads never ask by
    * themselves; the dev command "update" asks for real, and
    * "update <version>" plays an answer.
    */
   public class UpdateCheck
   {
      /** The mod's version, from the VERSION file (build.py). A release's tag is "v" and this. */
      public static const VERSION:String = CONFIG::VERSION;

      private static const URL:String = "https://api.github.com/repos/rashadnaqeeb/banner-saga-access/releases/latest";

      private static const TIMEOUT_MS:int = 10000;

      /** The first screen's own speech goes first. */
      private static const DELAY_MS:int = 3000;

      /** Waiting for the first screen to ask. */
      private static var due:Boolean;

      private static var loader:URLLoader;

      private static var readyAt:int;

      /** The latest release's version, until tick has spoken about it. */
      private static var latest:String;

      /** Asks once the first screen is up, if the player wants it. */
      public static function schedule():void
      {
         due = true;
      }

      /** Per Navigator poll; screenUp once any screen is there. */
      public static function tick(screenUp:Boolean):void
      {
         if (due && screenUp)
         {
            due = false;
            if (Settings.on(Settings.CHECK_UPDATES))
               start();
         }
         if (latest == null || getTimer() < readyAt)
            return;
         var found:String = latest;
         latest = null;
         var a:Array = parse(found);
         var b:Array = parse(VERSION);
         if (!a || !b)
            Log.error("update: cannot compare version " + found + " with " + VERSION);
         else
            Speech.say(newer(a, b) ? Loc.t("update.available") : Loc.t("update.current"), true);
      }

      public static function start():void
      {
         stop();
         readyAt = getTimer() + DELAY_MS;
         var request:URLRequest = new URLRequest(URL);
         request.userAgent = "BannerSagaAccess"; // loc-ok: GitHub refuses a request without one
         request.idleTimeout = TIMEOUT_MS;
         request.useCache = false;
         request.manageCookies = false;
         loader = new URLLoader();
         loader.addEventListener(Event.COMPLETE, onAnswer);
         loader.addEventListener(HTTPStatusEvent.HTTP_STATUS, onStatus);
         loader.addEventListener(IOErrorEvent.IO_ERROR, onFailed);
         loader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onFailed);
         try
         {
            loader.load(request);
         }
         catch (e:Error)
         {
            Log.error("update: check failed", e);
            stop();
         }
      }

      /** Drops a question still open and an answer not spoken yet. */
      public static function stop():void
      {
         due = false;
         latest = null;
         if (!loader)
            return;
         loader.removeEventListener(Event.COMPLETE, onAnswer);
         loader.removeEventListener(HTTPStatusEvent.HTTP_STATUS, onStatus);
         loader.removeEventListener(IOErrorEvent.IO_ERROR, onFailed);
         loader.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, onFailed);
         try
         {
            loader.close();
         }
         catch (e:Error)
         {
            // Nothing was open.
         }
         loader = null;
      }

      /** Takes the latest release's tag. */
      public static function receive(tag:String):void
      {
         Log.info("update: latest release " + tag + ", this is " + VERSION);
         latest = tag;
      }

      private static function onAnswer(e:Event):void
      {
         var text:String = String(loader.data);
         loader = null;
         try
         {
            var release:Object = JSON.parse(text);
            if (release && release.tag_name)
               receive(String(release.tag_name));
            else
               Log.info("update: no release in the answer");
         }
         catch (err:Error)
         {
            Log.error("update: answer unreadable", err);
         }
      }

      private static function onStatus(e:HTTPStatusEvent):void
      {
         if (e.status != 200)
            Log.info("update: HTTP status " + e.status);
      }

      private static function onFailed(e:Event):void
      {
         loader = null;
         Log.info("update: check failed: " + e);
      }

      /** "v1.2.3" as numbers; what follows a - or + is ignored. Null when it's no version. */
      private static function parse(version:String):Array
      {
         var m:Array = version.match(/^\s*v?(\d+(?:\.\d+)*)\s*(?:[-+].*)?$/i);
         return m ? String(m[1]).split(".") : null;
      }

      private static function newer(a:Array, b:Array):Boolean
      {
         for (var i:int = 0; i < Math.max(a.length, b.length); i++)
         {
            var x:int = i < a.length ? int(a[i]) : 0;
            var y:int = i < b.length ? int(b[i]) : 0;
            if (x != y)
               return x > y;
         }
         return false;
      }
   }
}
