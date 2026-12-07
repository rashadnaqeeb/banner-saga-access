package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.input.Keymap;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.core.locale.LocaleCategory;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.text.TextField;
   import game.view.TutorialLayer;
   import game.view.TutorialTooltip;

   /**
    * The game's tutorial pop-ups. One with a check mark is a screen: its text
    * and a Continue button (Enter or Space). One without asks for something
    * to be done on the screen below, so it's only read out (tick) and kept as
    * that screen's hint.
    *
    * The game words these for the mouse. The steps that matter have the mod's
    * own wording, tutorial.<token> in the string table.
    */
   public class TutorialScreen extends Screen
   {
      /** The game's texts the mod rewords. */
      private static const REWORDED:Array = ["tut_battle_intro_mode", "tut_battle_initiative_mode", "tut_battle_move_start_mode",
         "tut_battle_move_tiles_mode", "tut_move_click_mode", "tut_attack_target_mode", "tut_battle_attack_type_mode", "tut_battle_attack_confirm_mode",
         "tut_battle_warrior_move_click_mode", "tut_battle_warrior_special_click_mode", "tut_battle_warrior_self_popup_mode",
         "tut_battle_warrior_tempest_target_mode", "tut_battle_click_chieftain_mode", "tut_battle_popup_chieftain_mode",
         "tut_battle_vedrfell_ludin_waypoint_1", "tut_battle_vedrfell_ludin_waypoint_2", "tut_battle_vedrfell_ludin_move_confirm",
         "tut_battle_vedrfell_target_enemy", "tut_battle_vedrfell_str_attack", "tut_battle_vedrfell_horn", "tut_battle_rook_alette_deploy", "tut_battle_rook_alette_portrait",
         "tut_battle_rook_alette_attack"];

      /** The last hint read out. */
      private var said:TutorialTooltip;

      public function TutorialScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "tutorial";
      }

      override public function get title():String
      {
         return textOf(tooltip(true));
      }

      override public function get priority():int
      {
         return 50;
      }

      override public function get instance():Object
      {
         return tooltip(true);
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function get spaceActivates():Boolean
      {
         return true;
      }

      override public function get queues():Boolean
      {
         return true;
      }

      override public function isActive():Boolean
      {
         if (!tooltip(true))
            return false;
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         return layer is TutorialLayer || layer == Battle.page;
      }

      override public function tick():void
      {
         var t:TutorialTooltip = tooltip(false);
         if (t == said)
            return;
         said = t;
         if (t)
            Speech.say(textOf(t), true);
      }

      /** The game's own arrow keys and Space would pick units and start the battle. */
      override public function get keepsKeys():Boolean
      {
         return true;
      }

      /** The board's keys do nothing here, and the game mustn't get them. */
      override public function action(e:KeyboardEvent):String
      {
         return Keymap.battle(e);
      }

      override public function perform(action:String):Boolean
      {
         return Keymap.battleOnly(action);
      }

      override public function build():Vector.<Group>
      {
         var g:Group = new Group();
         var t:TutorialTooltip = tooltip(true);
         if (t)
         {
            g.add(Control.text("tutorial_text", function():String
            {
               return textOf(t);
            }));
            var c:Control = new Control("tutorial_continue", function():String
            {
               return Loc.t("battle.continue");
            });
            c.activate = function():void
            {
               t.buttonHandler(null);
            };
            g.add(c);
         }
         var groups:Vector.<Group> = new Vector.<Group>();
         groups.push(g);
         return groups;
      }

      override public function back():Boolean
      {
         Game.config.pageManager.showOptions();
         return true;
      }

      /** What a pop-up without a check mark is asking for, or null. */
      public static function hint():String
      {
         var t:TutorialTooltip = tooltip(false);
         return t ? textOf(t) : null;
      }

      /** The newest pop-up showing, with or without a check mark. */
      private static function tooltip(withButton:Boolean):TutorialTooltip
      {
         var layer:TutorialLayer = Game.config ? Game.config.tutorialLayer : null;
         var found:TutorialTooltip = null;
         if (layer && layer.parent && layer.hasTooltips)
            for each (var t:TutorialTooltip in layer.tooltips)
               // Only one with a check mark takes the mouse.
               if (t.canVisible && t.mouseChildren == withButton && (!found || t.id > found.id))
                  found = t;
         return found;
      }

      private static function textOf(t:TutorialTooltip):String
      {
         if (!t)
            return "";
         var parts:Array = [];
         for each (var tf:TextField in UiScan.texts(t))
            parts.push(Text.clean(tf.text));
         var text:String = parts.join(" ");
         for each (var token:String in REWORDED)
            if (squash(Text.plain(Game.locale.translate(LocaleCategory.TUTORIAL, token, true))) == squash(text))
               return Loc.t("tutorial." + token);
         return text;
      }

      /** Letters only: the game re-wraps the text it shows. */
      private static function squash(s:String):String
      {
         return s ? s.replace(/\s+/g, "") : "";
      }
   }
}
