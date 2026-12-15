package bsa.screens
{
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.Stage;
   import flash.text.TextField;
   import flash.utils.Dictionary;
   import flash.utils.getTimer;
   import game.gui.GuiDarknessTransition;
   import game.gui.GuiTallyTotal;

   /**
    * The darkness tally (game 3, Arberrang): what the caravan and each
    * deed bought, counted into hours and days the city holds. Each line is
    * spoken once its number stops counting, then the message and Continue.
    */
   public class TallyScreen extends PanelScreen
   {
      private static const CONTINUE:String = "tally_continue";
      /** How long a line's number must hold before it is read. */
      private static const SETTLE_MS:int = 600;

      private var lines:Dictionary = new Dictionary(true);
      private var heard:Dictionary = new Dictionary(true);
      private var seen:GuiDarknessTransition;
      private var messageSaid:String;
      private var sentToContinue:Boolean;

      public function TallyScreen(stage:Stage)
      {
         super(stage, GuiDarknessTransition, "tally", null, 40);
      }

      private function get gui():GuiDarknessTransition
      {
         return panel as GuiDarknessTransition;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var t:GuiDarknessTransition = gui;
         if (!t)
            return groups;
         var g:Group = new Group();
         for each (var total:GuiTallyTotal in totals(t))
            if (heard[total])
               g.add(line(total));
         var message:TextField = t.getChildByName("message_text_field") as TextField;
         if (message && message.visible && Text.clean(message.text))
            g.add(Control.text("tally_message", function():String
            {
               return Text.clean(message.text);
            }));
         var button:IGuiGpNavButton = t.getChildByName("button$continue") as IGuiGpNavButton;
         if (UiScan.shown(button as DisplayObject))
         {
            var c:Control = Control.fromButton(button);
            c.id = CONTINUE;
            g.add(c);
         }
         groups.push(g);
         return groups;
      }

      private static function totals(t:GuiDarknessTransition):Array
      {
         var out:Array = [];
         for (var i:int = 0; i < t.numChildren; i++)
         {
            var total:GuiTallyTotal = t.getChildAt(i) as GuiTallyTotal;
            if (total && total.visible)
               out.push(total);
         }
         // Top to bottom, as they stack up.
         out.sortOn("y", Array.NUMERIC);
         return out;
      }

      private static function text(total:GuiTallyTotal):String
      {
         return Text.clean(Text.clean(total.title.text) + " " + Text.clean(total.value.text));
      }

      private static function line(total:GuiTallyTotal):Control
      {
         var c:Control = Control.text(total, function():String
         {
            return text(total);
         });
         c.role = Role.TEXT;
         return c;
      }

      /** Reads each line once it has landed and stopped counting. */
      override public function tick():void
      {
         var t:GuiDarknessTransition = gui;
         if (!t || !isActive())
            return;
         if (t != seen)
         {
            seen = t;
            lines = new Dictionary(true);
            heard = new Dictionary(true);
            messageSaid = null;
            sentToContinue = false;
         }
         var now:int = getTimer();
         var anyHeard:Boolean = false;
         for (var k:Object in heard)
            anyHeard = true;
         for each (var total:GuiTallyTotal in totals(t))
         {
            // Only lines at their final place: the counted total, or a deed's days.
            if (!total.title || total.title.name != "title_final")
               continue;
            var shown:String = text(total);
            var was:Object = lines[total];
            if (!was || was.text != shown)
               lines[total] = {text: shown, since: now};
            else if (!heard[total] && now - was.since >= SETTLE_MS)
            {
               // The first line is announced as focus lands on it.
               if (anyHeard)
                  Speech.say(shown, true);
               heard[total] = true;
               anyHeard = true;
            }
         }
         var message:TextField = t.getChildByName("message_text_field") as TextField;
         var said:String = message && message.visible ? Text.clean(message.text) : null;
         if (said && said != messageSaid)
         {
            messageSaid = said;
            Speech.say(said, true);
         }
         var button:IGuiGpNavButton = t.getChildByName("button$continue") as IGuiGpNavButton;
         if (!sentToContinue && button && UiScan.shown(button as DisplayObject))
         {
            sentToContinue = true;
            focusRequest = CONTINUE;
         }
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         return null;
      }
   }
}
