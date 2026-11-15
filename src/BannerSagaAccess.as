package
{
   import bsa.core.Log;
   import bsa.core.DevCommands;
   import bsa.core.Speech;
   import bsa.ui.Navigator;
   import bsa.ui.screens.AudioOptionsScreen;
   import bsa.ui.screens.CreditsScreen;
   import bsa.ui.screens.GenericScreen;
   import bsa.ui.screens.HeraldryScreen;
   import bsa.ui.screens.LanguageScreen;
   import bsa.ui.screens.OptionsScreen;
   import bsa.ui.screens.PanelScreen;
   import bsa.ui.screens.StartScreen;
   import game.gui.GuiSagaOptionsDifficulty;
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

      private var nav:Navigator;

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
         nav = new Navigator(stage_);
         nav.register(new GenericScreen(stage_));
         nav.register(new StartScreen(stage_));
         nav.register(new OptionsScreen(stage_));
         nav.register(new AudioOptionsScreen(stage_));
         nav.register(new PanelScreen(stage_, GuiSagaOptionsDifficulty, "options_difficulty", "$difficulty"));
         nav.register(new LanguageScreen(stage_));
         nav.register(new CreditsScreen(stage_));
         nav.register(new HeraldryScreen(stage_));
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
         // "key <name>": a key press inside the game, through the mod's and
         // the game's own keyboard handlers, as if typed.
         var m:Array = name.match(/^key (\w+)$/);
         if (m)
         {
            var code:* = Keyboard[String(m[1]).toUpperCase()];
            if (code === undefined)
               return false;
            var target:* = stage_.focus || stage_;
            target.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, 0, uint(code)));
            target.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, 0, uint(code)));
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
