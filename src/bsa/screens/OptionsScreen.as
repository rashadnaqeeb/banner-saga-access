package bsa.screens
{
   import bsa.core.Text;
   import bsa.ui.Role;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.display.StageDisplayState;
   import flash.text.TextField;
   import game.gui.GuiSagaOptions;
   import game.gui.GuiSagaOptionsShare;

   /**
    * The Options menu: its own buttons, then the share panel (stats, share,
    * soundtrack) as a second group. Its sub-panels (audio, difficulty,
    * language) are screens of their own that rank above it.
    */
   public class OptionsScreen extends PanelScreen
   {
      public function OptionsScreen(stage:Stage)
      {
         super(stage, GuiSagaOptions, "options", "text$options", 10);
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:DisplayObjectContainer = panel;
         if (!p)
            return groups;
         var main:Group = new Group();
         var more:Group = new Group(Loc.t("options.more"));
         // The share panel's buttons, and anything else in its right-hand
         // column (the Gamepad button), form the second group.
         var share:DisplayObject = UiScan.find(p, GuiSagaOptionsShare) as DisplayObject;
         var column:Number = share ? share.getBounds(stage).x - 20 : Number.MAX_VALUE;
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(p))
         {
            var c:Control = Control.fromButton(b);
            if (DisplayObject(b).name == "button$fullscreen")
               fullscreen(c);
            if (DisplayObject(b).getBounds(stage).x >= column)
               more.add(c);
            else
               main.add(c);
         }
         groups.push(main);
         if (more.controls.length)
            groups.push(more);
         // Survival: the run's progress, reloads, deaths, recruits and time.
         var status:DisplayObjectContainer = p.getChildByName("tooltip_survival") as DisplayObjectContainer;
         if (status && UiScan.shown(status))
         {
            var title:TextField = status.getChildByName("text_title") as TextField;
            var run:Group = new Group(title ? Text.clean(title.text) : null);
            var rows:Array = UiScan.columns(status);
            for (var i:int = 0; i < rows.length; i++)
               run.add(row(i, status));
            groups.push(run);
         }
         return groups;
      }

      private static function row(i:int, status:DisplayObjectContainer):Control
      {
         return Control.text("survival_" + i, function():String
         {
            var rows:Array = UiScan.columns(status);
            return i < rows.length ? rows[i] : "";
         });
      }

      /** The Fullscreen button switches window mode; read it as a checkbox of that state. */
      private function fullscreen(c:Control):void
      {
         c.role = Role.CHECKBOX;
         c.value = function():String
         {
            return Loc.t(stage.displayState == StageDisplayState.NORMAL ? "value.off" : "value.on");
         };
      }

      /** Escape: Resume, which closes Options. */
      override protected function get closeButton():IGuiGpNavButton
      {
         var p:DisplayObjectContainer = panel;
         return p ? p.getChildByName("button$resume") as IGuiGpNavButton : null;
      }
   }
}
