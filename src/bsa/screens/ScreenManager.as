package bsa.screens
{
   import flash.display.Stage;
   import game.gui.GuiSagaOptionsDifficulty;

   /**
    * Every screen the mod knows, and which one is showing: the first active
    * one by priority. New screens are registered here.
    */
   public class ScreenManager
   {
      private var screens:Vector.<Screen> = new Vector.<Screen>();

      public function ScreenManager(stage:Stage)
      {
         register(new GenericScreen(stage));
         register(new StartScreen(stage));
         register(new OptionsScreen(stage));
         register(new AudioOptionsScreen(stage));
         register(new PanelScreen(stage, GuiSagaOptionsDifficulty, "options_difficulty", "$difficulty"));
         register(new LanguageScreen(stage));
         register(new CreditsScreen(stage));
         register(new HeraldryScreen(stage));
         register(new SaveProfileScreen(stage));
         register(new SaveLoadScreen(stage));
         register(new DialogScreen(stage));
      }

      public function register(s:Screen):void
      {
         screens.push(s);
         screens.sort(function(a:Screen, b:Screen):Number
         {
            return b.priority - a.priority;
         });
      }

      /** The screen showing now, or null. */
      public function active():Screen
      {
         for each (var s:Screen in screens)
            if (s.isActive())
               return s;
         return null;
      }
   }
}
