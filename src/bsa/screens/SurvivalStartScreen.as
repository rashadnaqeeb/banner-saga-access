package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Text;
   import engine.saga.Saga;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.achievement.AchievementDef;
   import engine.achievement.AchievementListDef;
   import engine.saga.SagaAchievements;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.GuiSagaSurvivalStart;

   /**
    * Survival Mode's first page (games 2 and 3): the welcome the first time,
    * then the difficulty and Start or Resume, how far each difficulty has
    * gone, and the Survival achievements.
    */
   public class SurvivalStartScreen extends PanelScreen
   {
      private static const WELCOME:Object = {};

      public function SurvivalStartScreen(stage:Stage)
      {
         super(stage, GuiSagaSurvivalStart, "survival_start", "$ss_title");
      }

      private function get gui():GuiSagaSurvivalStart
      {
         var p:GuiSagaSurvivalStart = panel as GuiSagaSurvivalStart;
         // Its leaderboards open inside it, with their own screen.
         return p && !UiScan.shown(p._leaderboards) ? p : null;
      }

      override public function isActive():Boolean
      {
         return gui != null;
      }

      override public function get instance():Object
      {
         var p:GuiSagaSurvivalStart = gui;
         return p && p.isWelcoming ? welcomeText(p) : p;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         var p:GuiSagaSurvivalStart = gui;
         return p && p.isWelcoming ? WELCOME : super.initialFocus(groups);
      }

      override public function get title():String
      {
         var p:GuiSagaSurvivalStart = gui;
         return p && p.isWelcoming ? field(p, "$ss_welcome_title") : super.title;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:GuiSagaSurvivalStart = gui;
         if (!p)
            return groups;
         var g:Group = new Group();
         if (p.isWelcoming)
         {
            g.add(Control.text(WELCOME, function():String
            {
               return welcomeText(p);
            }));
            g.add(Control.fromButton(p._button$ss_continue));
            groups.push(g);
            return groups;
         }
         for each (var b:ButtonWithIndex in [p._button_diff$easy, p._button_diff$normal, p._button_diff$hard, p._button$ss_start, p._button$ss_resume])
            if (UiScan.shown(b))
               g.add(Control.fromButton(b));
         groups.push(g);
         groups.push(progress(p));
         groups.push(achievements(p));
         g = new Group();
         if (UiScan.shown(p._button$ss_lb))
            g.add(Control.fromButton(p._button$ss_lb));
         g.add(Control.close(p._buttonClose));
         groups.push(g);
         return groups;
      }

      /** The welcome page showing, without its heading. */
      private static function welcomeText(p:GuiSagaSurvivalStart):String
      {
         var welcome:DisplayObjectContainer = p.getChildByName("welcome") as DisplayObjectContainer;
         var lines:Array = [];
         for each (var tf:TextField in UiScan.texts(welcome))
            if (tf.visible && !(tf.parent is ButtonWithIndex) && tf.name != "$ss_welcome_title" && Text.clean(tf.text))
               lines.push(Text.clean(tf.text));
         return lines.join(" ");
      }

      /** Each difficulty's best run: "Easy, 12 battles won", or completed, or none. */
      private static function progress(p:GuiSagaSurvivalStart):Group
      {
         var g:Group = new Group(Text.clean(p._$ss_battles_won.text));
         var names:Array = [p._$easy, p._$normal, p._$hard];
         for (var i:int = 0; i < 3; i++)
         {
            var name:String = Text.clean(TextField(names[i]).text);
            var count:TextField = p.getChildByName("text_d" + (i + 1)) as TextField;
            var crown:DisplayObject = p.getChildByName("crown_d" + (i + 1));
            var won:String = crown && crown.visible ? Loc.t("survival.completed")
               : count && count.visible ? Loc.t("survival.won", {count: Text.clean(count.text)}) : Loc.t("survival.none");
            g.add(line(Loc.list([name, won])));
         }
         return g;
      }

      /** The achievements, unlocked or not, with what each asks. */
      private static function achievements(p:GuiSagaSurvivalStart):Group
      {
         var g:Group = new Group(Text.clean(p._$ss_achievements.text));
         var saga:Saga = Game.config.saga;
         var list:AchievementListDef = saga && saga.def ? saga.def.achievements : null;
         if (!list)
            return g;
         for each (var a:AchievementDef in list.defs)
            g.add(achievement(a));
         return g;
      }

      private static function achievement(a:AchievementDef):Control
      {
         var state:String = SagaAchievements.isUnlocked(a.id) ? Loc.t("survival.unlocked") : Loc.t("survival.locked");
         var c:Control = line(Loc.list([Text.plain(a.name), state]));
         c.tooltip = function():String
         {
            return Text.plain(a.description);
         };
         return c;
      }

      private static function line(text:String):Control
      {
         var c:Control = Control.text(text, function():String
         {
            return text;
         });
         c.role = Role.TEXT;
         return c;
      }

      private static function field(p:DisplayObjectContainer, name:String):String
      {
         var welcome:DisplayObjectContainer = p.getChildByName("welcome") as DisplayObjectContainer;
         var tf:TextField = (p.getChildByName(name) || (welcome ? welcome.getChildByName(name) : null)) as TextField;
         return tf ? Text.clean(tf.text) : "";
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         var p:GuiSagaSurvivalStart = gui;
         return p && !p.isWelcoming ? p._buttonClose : null;
      }
   }
}
