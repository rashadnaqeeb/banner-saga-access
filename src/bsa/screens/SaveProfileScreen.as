package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import engine.saga.Saga;
   import engine.saga.save.GameSaveSynchronizer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.GuiSaveProfile;
   import game.gui.pages.GuiSaveProfileButton;

   /**
    * The five save profiles, for resuming, loading, or choosing one to start
    * over when all are taken. Delete on a used profile presses its delete
    * button, which asks first.
    */
   public class SaveProfileScreen extends PanelScreen
   {
      public function SaveProfileScreen(stage:Stage)
      {
         super(stage, GuiSaveProfile, "save_profile");
      }

      private function get gui():GuiSaveProfile
      {
         return panel as GuiSaveProfile;
      }

      /**
       * Whether the game is still checking for cloud saves, which it does on
       * every opening; until then the buttons show what they did last time.
       * The page listens for the end of the check for exactly that long.
       */
      private static function get checking():Boolean
      {
         return GameSaveSynchronizer.instance.hasEventListener(GameSaveSynchronizer.EVENT_PULL_COMPLETE);
      }

      /** Announced again once the profiles are in. */
      override public function get instance():Object
      {
         return checking ? null : panel;
      }

      override public function get title():String
      {
         var p:GuiSaveProfile = gui;
         if (!p || !p.buttons)
            return "";
         var used:Boolean = false;
         for each (var b:GuiSaveProfileButton in p.buttons)
            used = used || (!checking && b.visible && b.ss != null);
         return Loc.list([Text.clean(p._text_title.text), used ? Loc.t("saves.delete_help") : null]);
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:GuiSaveProfile = gui;
         if (!p || !p.buttons || checking)
            return groups;
         var g:Group = new Group();
         for (var i:int = 0; i < p.buttons.length; i++)
            if (p.buttons[i].visible)
               g.add(profile(p, p.buttons[i], p.deleteButtons[i]));
         var close:IGuiGpNavButton = closeButton;
         if (close && close.visible)
            g.add(Control.close(close));
         groups.push(g);
         return groups;
      }

      private static function profile(p:GuiSaveProfile, b:GuiSaveProfileButton, del:ButtonWithIndex):Control
      {
         var c:Control = Control.fromButton(b, function():String
         {
            return Loc.list([read(b._text_header), b.ss ? null : read(b._text$profile_empty), read(b._text_day), read(b._text_date)]);
         });
         // Survival: the game shows a run's progress, reloads, deaths and time on hover.
         var saga:Saga = Game.config.saga;
         if (b.ss && saga && saga.isSurvival)
            c.tooltip = function():String
            {
               p.setSaveProfileButtonHovering(b, true);
               return Loc.list(UiScan.columns(p._tooltip_survival));
            };
         if (b.ss)
            c.remove = function():void
            {
               del.press();
            };
         return c;
      }

      private static function read(tf:TextField):String
      {
         return tf ? Text.clean(tf.text) : "";
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         var p:GuiSaveProfile = gui;
         return p ? p._button_close : null;
      }
   }
}
