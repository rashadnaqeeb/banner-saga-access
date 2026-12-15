package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.achievement.AchievementDef;
   import engine.achievement.AchievementListDef;
   import engine.gui.IGuiGpNavButton;
   import engine.saga.Saga;
   import engine.saga.SagaSurvivalDef_ScoreData;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.pages.GuiSagaSurvivalWin;
   import game.gui.pages.GuiSagaSurvivalWin_Trio;

   /**
    * The end of a Survival run, won or lost: each score line, the total, the
    * leaderboard rank and the achievements earned. The page counts its
    * numbers up one after another; the scores are read from the run itself,
    * so they are whole at once. The rank and Close come at the end.
    */
   public class SurvivalWinScreen extends PanelScreen
   {
      private static const SCORES:Array = ["kills", "deaths", "time", "reloads", "recruits", "damage_done", "damage_taken"];

      private var told:GuiSagaSurvivalWin;

      public function SurvivalWinScreen(stage:Stage)
      {
         super(stage, GuiSagaSurvivalWin, "survival_win");
      }

      private function get gui():GuiSagaSurvivalWin
      {
         return panel as GuiSagaSurvivalWin;
      }

      private static function get saga():Saga
      {
         return Game.config.saga;
      }

      private static function get won():Boolean
      {
         var s:Saga = saga;
         return s && s.survivalProgress >= s.survivalTotal;
      }

      override public function get title():String
      {
         var w:GuiSagaSurvivalWin = gui;
         if (!w)
            return "";
         return Text.clean((won ? w._$ss_win_victory : w._$ss_win_defeat).text);
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var w:GuiSagaSurvivalWin = gui;
         if (!w || !saga)
            return groups;
         var g:Group = new Group(Text.clean(w._$ss_win_score.text));
         for each (var name:String in SCORES)
         {
            var trio:GuiSagaSurvivalWin_Trio = w._trios[name];
            if (trio)
               g.add(score(trio));
         }
         g.add(line("survival_total", function():String
         {
            return Loc.list([Text.clean(w._$ss_win_total_score.text), String(saga.getVarInt("survival_win_score"))]);
         }));
         if (w._rank.visible)
            g.add(line("survival_rank", function():String
            {
               return rank(w);
            }));
         groups.push(g);
         var earned:Group = achievements(w);
         if (earned.controls.length)
            groups.push(earned);
         if (w._button$close.visible)
         {
            var close:Group = new Group();
            close.add(Control.close(w._button$close));
            groups.push(close);
         }
         return groups;
      }

      /** "Kills: 45, scores 450", with how the line scores as its tooltip. */
      private static function score(trio:GuiSagaSurvivalWin_Trio):Control
      {
         var c:Control = line("survival_" + trio.name, function():String
         {
            var s:Saga = saga;
            return Loc.list([Text.clean(trio.label.text), String(s.getVarInt("survival_win_" + trio.name + "_num")),
               Loc.t("survival.points", {count: s.getVarInt("survival_win_" + trio.name + "_score")})]);
         });
         c.tooltip = function():String
         {
            var s:Saga = saga;
            var data:SagaSurvivalDef_ScoreData = s && s.survival ? s.survival.def.getScoreData(trio.name) : null;
            if (!data)
               return "";
            var rule:String = Text.clean(data.getDisplayString(s.locale));
            // Lines that count what you avoided only score when you win.
            return Loc.list([rule, data.descending && !won ? Text.clean(Loc.game("ss_win_score_not_on_defeat")) : null]);
         };
         return c;
      }

      private static function rank(w:GuiSagaSurvivalWin):String
      {
         return Loc.list([Text.clean(w._$ss_win_lb_rank.text), Text.clean(w._rank.text),
            w._rank_delta.visible ? Text.clean(w._rank_delta.text) : null]);
      }

      private static function achievements(w:GuiSagaSurvivalWin):Group
      {
         var g:Group = new Group(Text.clean(w._$ss_win_acv.text));
         var list:AchievementListDef = saga && saga.def ? saga.def.achievements : null;
         if (!list)
            return g;
         for each (var id:String in w.unlockedAcvIds)
         {
            var a:AchievementDef = list.fetch(id);
            if (a)
               g.add(achievement(a));
         }
         return g;
      }

      private static function achievement(a:AchievementDef):Control
      {
         var c:Control = line(a.id, function():String
         {
            return Text.plain(a.name);
         });
         c.tooltip = function():String
         {
            return Text.plain(a.description);
         };
         return c;
      }

      private static function line(id:Object, text:Function):Control
      {
         var c:Control = Control.text(id, text);
         c.role = Role.TEXT;
         return c;
      }

      /** When the counting ends: the total and rank, once. */
      override public function tick():void
      {
         var w:GuiSagaSurvivalWin = gui;
         if (!w || w == told || !w._button$close.visible || !isActive())
            return;
         told = w;
         Speech.say(Loc.list([Text.clean(w._$ss_win_total_score.text), String(saga.getVarInt("survival_win_score")),
            w._rank.visible ? rank(w) : null]), true);
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         var w:GuiSagaSurvivalWin = gui;
         return w ? w._button$close : null;
      }
   }
}
