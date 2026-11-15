package bsa.ui.screens
{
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
            g.add(Control.fromButton(close, "Close"));
         groups.push(g);
         return groups;
      }

      /**
       * The subtitles toggle: an unlabeled button whose toggled state means
       * subtitles OFF (the game stores option_cc = !toggled).
       */
      private function subtitles(b:ButtonWithIndex):Control
      {
         var c:Control = Control.fromButton(b, "Subtitles");
         c.value = function():String
         {
            return b.toggled ? "off" : "on";
         };
         return c;
      }

      private function busControl(bus:*):Control
      {
         var mute:ButtonWithIndex = bus._button_mute;
         var c:Control = new Control(bus.container, function():String
         {
            return UiScan.clean(bus._text_name.text) || bus.name;
         });
         c.role = Control.SLIDER;
         c.value = function():String
         {
            var level:String = bus._chits.activeChitIndex + " of 10";
            return mute.toggled ? level + ", muted" : level;
         };
         c.adjust = function(step:int):void
         {
            ButtonWithIndex(step > 0 ? bus._button_up : bus._button_down).press();
         };
         c.activate = function():void
         {
            mute.press();
         };
         c.tooltip = function():String
         {
            return "Left and Right change the volume, Enter mutes or unmutes.";
         };
         return c;
      }
   }
}
