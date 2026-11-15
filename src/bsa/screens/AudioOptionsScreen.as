package bsa.screens
{
   import bsa.ui.Role;
   import bsa.loc.Loc;
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiOptionsAudio;

   /**
    * Audio options. Each mixer bus is drawn as a mute toggle, down and up
    * buttons and a row of chits; here it's one slider: Left/Right press the
    * game's down/up buttons, Enter toggles mute, the value is the chit level.
    * The bus class is private to the game's file, so buses are read untyped.
    */
   public class AudioOptionsScreen extends PanelScreen
   {
      /** The game's volume steps run 0 to 10. */
      private static const MAX_LEVEL:int = 10;

      public function AudioOptionsScreen(stage:Stage)
      {
         super(stage, GuiOptionsAudio, "options_audio", "$opt_audio");
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var audio:GuiOptionsAudio = panel as GuiOptionsAudio;
         if (!audio)
            return groups;
         var g:Group = new Group();
         for each (var bus:* in audio.busses)
            g.add(busControl(bus));
         if (audio.cc_button && audio.cc_button.visible)
            g.add(subtitles(audio.cc_button));
         var close:IGuiGpNavButton = closeButton;
         if (close && close.visible)
            g.add(Control.close(close));
         groups.push(g);
         return groups;
      }

      /**
       * The subtitles toggle: an unlabeled button whose toggled state means
       * subtitles OFF (the game stores option_cc = !toggled).
       */
      private function subtitles(b:ButtonWithIndex):Control
      {
         var c:Control = Control.fromButton(b, function():String
         {
            return Loc.game("opt_subtitles");
         });
         c.value = function():String
         {
            return Loc.t(b.toggled ? "value.off" : "value.on");
         };
         return c;
      }

      private function busControl(bus:*):Control
      {
         var mute:ButtonWithIndex = bus._button_mute;
         var c:Control = new Control(bus.container, function():String
         {
            return Text.clean(bus._text_name.text) || bus.name;
         });
         c.role = Role.SLIDER;
         c.value = function():String
         {
            var level:String = Loc.t("audio.level", {level: bus._chits.activeChitIndex, max: MAX_LEVEL});
            return Loc.list([level, mute.toggled ? Loc.t("value.muted") : null]);
         };
         c.adjust = function(step:int):void
         {
            ButtonWithIndex(step > 0 ? bus._button_up : bus._button_down).press();
         };
         c.activate = function():void
         {
            mute.press();
         };
         return c;
      }
   }
}
