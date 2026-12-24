package
{
   import flash.display.DisplayObjectContainer;
   import flash.display.Loader;
   import flash.display.MovieClip;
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
   import flash.utils.Endian;

   /**
    * The boot loader: the SWF the game's application descriptor names in place
    * of the game's own (`<content>bsa/boot.swf</content>`), so the game's SWF
    * is never modified.
    *
    * It loads the game's SWF into this application domain with the game's root
    * class unbound, which defines every game class without starting the game.
    * The game's main class can't simply be constructed then: its constructor
    * (GuiApplication's) uses `stage`, which a display object only has in its
    * constructor when it is placed by a timeline. So build.py adds a second
    * frame to this SWF placing a symbol bound to GameMainDesktop, and this
    * class moves to that frame once the game's classes exist.
    *
    * Then it loads the mod (bsa/BannerSagaAccess.swf) into a child application
    * domain: the mod sees every game class through the parent domain, and its
    * own classes are fresh on every load, so the mod can be rebuilt and
    * reloaded without restarting the game. The mod's document class provides
    * bsaInit(main, reload, first) and bsaShutdown(); first is false on a reload.
    */
   public class BsaBoot extends MovieClip
   {
      public static const MOD_PATH:String = "bsa/BannerSagaAccess.swf";

      private static const GAME_SWF:RegExp = /^app\.game-saga\d\.air\.swf$/;

      private static const MAIN_CLASS:String = "GameMainDesktop";

      private var gameLoader:Loader;

      private var main:DisplayObjectContainer;

      private var modLoader:Loader;

      private var mod:Object;

      /** The mod has been loaded once this launch. */
      private var loaded:Boolean;

      public function BsaBoot()
      {
         stop();
         addFrameScript(1, onGameFrame);
         try
         {
            loadGame();
         }
         catch(e:Error)
         {
            log("game load failed: " + e.getStackTrace());
         }
      }

      private function loadGame():void
      {
         var game:File = null;
         for each(var f:File in File.applicationDirectory.getDirectoryListing())
         {
            if(GAME_SWF.test(f.name))
            {
               game = f;
            }
         }
         if(!game)
         {
            log("no game SWF in " + File.applicationDirectory.nativePath);
            return;
         }
         var context:LoaderContext = new LoaderContext(false, ApplicationDomain.currentDomain);
         context.allowCodeImport = true;
         gameLoader = new Loader();
         gameLoader.contentLoaderInfo.addEventListener(Event.INIT, onGameLoaded);
         gameLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, onLoadError);
         gameLoader.loadBytes(withoutRootClass(read(game)), context);
      }

      private function onGameLoaded(e:Event):void
      {
         if(!ApplicationDomain.currentDomain.hasDefinition(MAIN_CLASS))
         {
            log(MAIN_CLASS + " not found in the game SWF");
            return;
         }
         gotoAndStop(2);
      }

      private function onGameFrame():void
      {
         main = numChildren ? getChildAt(0) as DisplayObjectContainer : null;
         if(!main)
         {
            log("the game did not start");
            return;
         }
         try
         {
            loadMod();
         }
         catch(e:Error)
         {
            log("mod load failed: " + e.getStackTrace());
         }
      }

      private function reload():void
      {
         unloadMod();
         loadMod();
      }

      private function unloadMod():void
      {
         if(mod)
         {
            try
            {
               mod.bsaShutdown();
            }
            catch(e:Error)
            {
               log("shutdown failed: " + e.getStackTrace());
            }
         }
         mod = null;
         if(modLoader)
         {
            modLoader.unloadAndStop(true);
            modLoader = null;
         }
      }

      private function loadMod():void
      {
         var file:File = File.applicationDirectory.resolvePath(MOD_PATH);
         if(!file.exists)
         {
            log("mod not found at " + file.nativePath);
            return;
         }
         var context:LoaderContext = new LoaderContext(false, new ApplicationDomain(ApplicationDomain.currentDomain));
         context.allowCodeImport = true;
         modLoader = new Loader();
         modLoader.contentLoaderInfo.addEventListener(Event.COMPLETE, onModLoaded);
         modLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, onLoadError);
         modLoader.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onModError);
         modLoader.loadBytes(read(file), context);
      }

      private function onModLoaded(e:Event):void
      {
         mod = modLoader.content;
         try
         {
            var first:Boolean = !loaded;
            loaded = true;
            mod.bsaInit(main, reload, first);
         }
         catch(err:Error)
         {
            log("init failed: " + err.getStackTrace());
         }
      }

      private function onLoadError(e:IOErrorEvent):void
      {
         log("load failed: " + e.text);
      }

      private function onModError(e:UncaughtErrorEvent):void
      {
         var err:* = e.error;
         log("uncaught mod error: " + (err is Error ? Error(err).getStackTrace() : (err is ErrorEvent ? ErrorEvent(err).text : String(err))));
         e.preventDefault();
      }

      private static function read(file:File):ByteArray
      {
         var bytes:ByteArray = new ByteArray();
         var stream:FileStream = new FileStream();
         stream.open(file, FileMode.READ);
         stream.readBytes(bytes);
         stream.close();
         return bytes;
      }

      /**
       * The SWF uncompressed, with symbol 0 (the root) dropped from its
       * SymbolClass tags, so loading it defines its classes but constructs
       * only a plain MovieClip as its root.
       */
      private static function withoutRootClass(src:ByteArray):ByteArray
      {
         var signature:String = String.fromCharCode(src[0], src[1], src[2]);
         var version:int = src[3];
         var body:ByteArray = new ByteArray();
         body.writeBytes(src, 8);
         src.clear();
         if(signature == "CWS")
         {
            body.uncompress();
         }
         else if(signature != "FWS")
         {
            throw new Error("unsupported SWF signature " + signature);
         }
         body.endian = Endian.LITTLE_ENDIAN;
         var out:ByteArray = new ByteArray();
         out.endian = Endian.LITTLE_ENDIAN;
         out.writeUTFBytes("FWS");
         out.writeByte(version);
         out.writeUnsignedInt(0);
         // Frame size (a RECT of 5 + 4 * nbits bits), frame rate, frame count.
         var headerLength:int = Math.ceil((5 + 4 * (body[0] >> 3)) / 8) + 4;
         out.writeBytes(body, 0, headerLength);
         body.position = headerLength;
         while(body.bytesAvailable > 0)
         {
            var start:uint = body.position;
            var codeAndLength:uint = body.readUnsignedShort();
            var code:uint = codeAndLength >> 6;
            var length:uint = codeAndLength & 0x3f;
            if(length == 0x3f)
            {
               length = body.readUnsignedInt();
            }
            var dataStart:uint = body.position;
            if(code == 76)
            {
               var count:uint = body.readUnsignedShort();
               var kept:ByteArray = new ByteArray();
               kept.endian = Endian.LITTLE_ENDIAN;
               var keptCount:uint = 0;
               for(var i:uint = 0; i < count; i++)
               {
                  var id:uint = body.readUnsignedShort();
                  var nameStart:uint = body.position;
                  while(body.readUnsignedByte() != 0)
                  {
                  }
                  if(id != 0)
                  {
                     kept.writeShort(id);
                     kept.writeBytes(body, nameStart, body.position - nameStart);
                     keptCount++;
                  }
               }
               out.writeShort(76 << 6 | 0x3f);
               out.writeUnsignedInt(kept.length + 2);
               out.writeShort(keptCount);
               out.writeBytes(kept);
            }
            else
            {
               out.writeBytes(body, start, dataStart - start + length);
            }
            body.position = dataStart + length;
         }
         body.clear();
         out.position = 4;
         out.writeUnsignedInt(out.length);
         out.position = 0;
         return out;
      }

      public static function log(message:String):void
      {
         try
         {
            var stream:FileStream = new FileStream();
            stream.open(File.applicationStorageDirectory.resolvePath("bsa.log"), FileMode.APPEND);
            stream.writeUTFBytes("[boot] " + message + "\n");
            stream.close();
         }
         catch(e:Error)
         {
         }
      }
   }
}
