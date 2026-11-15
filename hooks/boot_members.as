// Boot loader members, merged into the game's main class (GameMainDesktop)
// by scripts/build.py. This is the only mod code compiled into the game's SWF:
// FFDec can replace a class but not add one, so the loader lives as extra
// members of a class we already replace. Every name is prefixed with bsa to
// stay clear of the game's own members.
//
// It loads the mod's SWF (bsa/BannerSagaAccess.swf in the application
// directory) into a child application domain: the mod sees every game class
// through the parent domain, and its own classes are fresh on every load, so
// the mod can be rebuilt and reloaded without restarting the game. The mod's
// document class provides bsaInit(main, reload) and bsaShutdown().
//
// @imports
import flash.display.DisplayObjectContainer;
import flash.display.Loader;
import flash.events.ErrorEvent;
import flash.events.Event;
import flash.events.IOErrorEvent;
import flash.events.UncaughtErrorEvent;
import flash.filesystem.File;
import flash.filesystem.FileMode;
import flash.filesystem.FileStream;
import flash.system.ApplicationDomain;
import flash.system.LoaderContext;
import flash.utils.ByteArray;
// @members
public static const BSA_MOD_PATH:String = "bsa/BannerSagaAccess.swf";

private static var bsaMain:DisplayObjectContainer;

private static var bsaLoader:Loader;

private static var bsaMod:Object;

public static function bsaBoot(param1:DisplayObjectContainer) : void
{
   bsaMain = param1;
   try
   {
      bsaLoad();
   }
   catch(e:Error)
   {
      bsaLog("boot failed: " + e.getStackTrace());
   }
}

public static function bsaReload() : void
{
   bsaUnload();
   bsaLoad();
}

private static function bsaUnload() : void
{
   if(bsaMod)
   {
      try
      {
         bsaMod.bsaShutdown();
      }
      catch(e:Error)
      {
         bsaLog("shutdown failed: " + e.getStackTrace());
      }
   }
   bsaMod = null;
   if(bsaLoader)
   {
      bsaLoader.unloadAndStop(true);
      bsaLoader = null;
   }
}

private static function bsaLoad() : void
{
   var file:File = File.applicationDirectory.resolvePath(BSA_MOD_PATH);
   if(!file.exists)
   {
      bsaLog("mod not found at " + file.nativePath);
      return;
   }
   var bytes:ByteArray = new ByteArray();
   var stream:FileStream = new FileStream();
   stream.open(file,FileMode.READ);
   stream.readBytes(bytes);
   stream.close();
   var context:LoaderContext = new LoaderContext(false,new ApplicationDomain(ApplicationDomain.currentDomain));
   context.allowCodeImport = true;
   bsaLoader = new Loader();
   bsaLoader.contentLoaderInfo.addEventListener(Event.COMPLETE,bsaOnLoaded);
   bsaLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR,bsaOnLoadError);
   bsaLoader.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR,bsaOnModError);
   bsaLoader.loadBytes(bytes,context);
}

private static function bsaOnLoaded(param1:Event) : void
{
   bsaMod = bsaLoader.content;
   try
   {
      bsaMod.bsaInit(bsaMain,bsaReload);
   }
   catch(e:Error)
   {
      bsaLog("init failed: " + e.getStackTrace());
   }
}

private static function bsaOnLoadError(param1:IOErrorEvent) : void
{
   bsaLog("load failed: " + param1.text);
}

private static function bsaOnModError(param1:UncaughtErrorEvent) : void
{
   var err:* = param1.error;
   bsaLog("uncaught mod error: " + (err is Error ? Error(err).getStackTrace() : (err is ErrorEvent ? ErrorEvent(err).text : String(err))));
   param1.preventDefault();
}

public static function bsaLog(param1:String) : void
{
   try
   {
      var stream:FileStream = new FileStream();
      stream.open(File.applicationStorageDirectory.resolvePath("bsa.log"),FileMode.APPEND);
      stream.writeUTFBytes("[boot] " + param1 + "\n");
      stream.close();
   }
   catch(e:Error)
   {
   }
}
