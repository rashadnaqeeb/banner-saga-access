package
{
   import bsa.core.Log;
   import bsa.core.DevCommands;
   import bsa.core.Speech;
   import bsa.ui.UiNav;
   import flash.display.DisplayObjectContainer;
   import flash.display.Sprite;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * The mod's document class. The boot loader compiled into the game's SWF
    * (hooks/bsa/boot/BsaBoot.as) calls bsaInit after loading this SWF and
    * bsaShutdown before unloading it.
    */
   public class BannerSagaAccess extends Sprite
   {
      private var main:DisplayObjectContainer;

      private var reload:Function;

      private var stage_:Stage;

      private var nav:UiNav;

      private var commands:DevCommands;

      public function bsaInit(main:DisplayObjectContainer, reload:Function):void
      {
         this.main = main;
         this.reload = reload;
         stage_ = main.stage;
         Log.info("Banner Saga Access loaded");
         Speech.start();
         Speech.say("Banner Saga Access loaded");
         stage_.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true, 1000);
         nav = new UiNav(stage_);
         commands = new DevCommands(command);
      }

      public function bsaShutdown():void
      {
         if (commands)
            commands.dispose();
         commands = null;
         if (nav)
            nav.dispose();
         nav = null;
         if (stage_)
            stage_.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
         Speech.stop();
         Log.info("Banner Saga Access unloaded");
      }

      /** Development command file handler (see DevCommands). */
      private function command(name:String):Boolean
      {
         if (name == "reload")
         {
            reload();
            return true;
         }
         return nav.command(name);
      }

      private function onKeyDown(e:KeyboardEvent):void
      {
         // Ctrl+Shift+R: reload the mod from disk (development).
         if (e.ctrlKey && e.shiftKey && e.keyCode == Keyboard.R)
         {
            e.stopImmediatePropagation();
            reload();
         }
      }
   }
}
