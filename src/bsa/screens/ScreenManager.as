package bsa.screens
{
   import bsa.core.Log;
   import bsa.story.CaravanWatch;
   import bsa.story.Cinema;
   import bsa.story.Road;
   import flash.display.Stage;
   import game.gui.GuiSagaOptionsDifficulty;

   /**
    * Every screen the mod knows, and which one is showing: the first active
    * one by priority. New screens are registered here.
    */
   public class ScreenManager
   {
      private var screens:Vector.<Screen> = new Vector.<Screen>();

      /** Says what changes in the caravan, whatever the screen. */
      private var caravan:CaravanWatch = new CaravanWatch();

      /** Describes the story's in-engine scenes and reads its speech bubbles. */
      private var cinema:Cinema = new Cinema();

      /** Describes the land the caravan crosses. */
      private var road:Road = new Road();

      public function ScreenManager(stage:Stage)
      {
         register(new GenericScreen(stage));
         register(new StartScreen(stage));
         register(new SceneScreen(stage));
         register(new FlashScreen(stage));
         register(new VideoScreen(stage));
         register(new MapScreen(stage));
         register(new MapInfoScreen(stage));
         register(new HeroesScreen(stage));
         register(new HeroDetailsScreen(stage));
         register(new AbilitiesScreen(stage));
         register(new BioScreen(stage));
         register(new PromotionScreen(stage));
         register(new MarketScreen(stage));
         register(new OptionsScreen(stage));
         register(new AudioOptionsScreen(stage));
         register(new PanelScreen(stage, GuiSagaOptionsDifficulty, "options_difficulty", "$difficulty"));
         register(new LanguageScreen(stage));
         register(new CreditsScreen(stage));
         register(new HeraldryScreen(stage));
         register(new SaveProfileScreen(stage));
         register(new SaveLoadScreen(stage));
         var battle:BattleScreen = new BattleScreen(stage);
         register(battle);
         register(new BattleAttackScreen(stage, battle));
         register(new BattleUnitScreen(stage, battle));
         register(new BattleResultScreen(stage));
         register(new BattleEndScreen(stage));
         register(new ConvoScreen(stage));
         register(new TutorialScreen(stage));
         register(new LoadingScreen(stage));
         register(new DialogScreen(stage));
         register(new ModMenuScreen(stage));
         register(new HelpScreen(stage));
      }

      public function register(s:Screen):void
      {
         screens.push(s);
         screens.sort(function(a:Screen, b:Screen):Number
         {
            return b.priority - a.priority;
         });
      }

      public function tick():void
      {
         try
         {
            caravan.tick();
         }
         catch (e:Error)
         {
            Log.error("caravan watch failed", e);
         }
         try
         {
            cinema.tick();
         }
         catch (e:Error)
         {
            Log.error("cinema failed", e);
         }
         try
         {
            var showing:Screen = active();
            road.tick(showing != null && showing.key == "scene");
         }
         catch (e:Error)
         {
            Log.error("road failed", e);
         }
         for each (var s:Screen in screens)
         {
            try
            {
               s.tick();
            }
            catch (e:Error)
            {
               Log.error("screen tick failed: " + s.key, e);
            }
         }
      }

      public function dispose():void
      {
         cinema.dispose();
         for each (var s:Screen in screens)
            s.dispose();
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
