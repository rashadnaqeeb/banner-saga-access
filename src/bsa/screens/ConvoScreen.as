package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.story.Scenery;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.saga.convo.Convo;
   import engine.saga.convo.def.ConvoOptionDef;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiConvoBase;
   import game.gui.GuiPoppeningChoice;

   /**
    * A conversation: the full-screen ones with portraits (ConvoPage) and the
    * pop-up ones on the travel screen (PoppeningPage), both a GuiConvoBase.
    * One list that reads like a transcript: what has been said in this
    * conversation, the current line, then the answers or Continue. Each new
    * line is spoken as it appears and focus rests on it silently, so Down
    * reaches the answers and Up reads back.
    */
   public class ConvoScreen extends Screen
   {
      /** Lines said so far in this conversation, oldest first: {text}. */
      private var lines:Array = [];

      private var convo:Convo;

      /** The text last seen in the conversation's text box. */
      private var shown:String;

      /** The answer last recorded, so it's recorded once. */
      private var answered:ConvoOptionDef;

      /** Continue was pressed and its button is gone: focus waits there for what comes next. */
      private var advancing:Boolean;

      /** Answers were showing at the last build. */
      private var offering:Boolean;

      /** What this conversation's painted backdrop looks like, for F2, or null. */
      public var backdrop:String;

      private static const ADVANCE:Object = {};

      /** Heads the answers, and takes focus when they come up. */
      private static const CHOICE:Object = {};

      /** How many answers the game's number keys reach. */
      private static const KEYED_ANSWERS:int = 6;

      public function ConvoScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "convo";
      }

      override public function get priority():int
      {
         return 30;
      }

      /** The conversation's box, when it's on the top layer with a conversation running. */
      private function get gui():GuiConvoBase
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         if (!layer)
            return null;
         var g:GuiConvoBase = layer is GuiConvoBase ? GuiConvoBase(layer) : UiScan.find(layer, GuiConvoBase) as GuiConvoBase;
         if (!g || !UiScan.shown(g) || !g.convo)
            return null;
         return g;
      }

      /** Ended, but the box is still fading out: nothing more to say. */
      private function get ended():Boolean
      {
         var g:GuiConvoBase = gui;
         return !g || g.convo.finished || g.convo.readyToFinish;
      }

      override public function get loading():Boolean
      {
         return ended;
      }

      /** Before the first line and after the last, keys have nothing to say. */
      override public function get emptyText():String
      {
         return "";
      }

      override public function isActive():Boolean
      {
         return gui != null;
      }

      override public function get instance():Object
      {
         var g:GuiConvoBase = gui;
         return g ? g.convo : null;
      }

      /** Lines are spoken as they appear (update), not by the navigator. */
      override public function announces(previous:Screen):Boolean
      {
         return false;
      }

      override public function help():Array
      {
         return [{name: Loc.t("help.screen"), lines: [Loc.t("help.answer_number")]}];
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function tick():void
      {
         if (!ended)
            update(gui);
      }

      /**
       * Records what the conversation box shows now: a new line is spoken
       * and focused, an answer just chosen is kept in the transcript.
       */
      private function update(g:GuiConvoBase):void
      {
         if (!g)
            return;
         if (g.convo != convo)
         {
            convo = g.convo;
            lines = [];
            shown = null;
            answered = null;
            offering = false;
            describeBackdrop();
         }
         var chosen:ConvoOptionDef = convo.selectedOption;
         if (chosen && chosen != answered)
         {
            answered = chosen;
            var answer:Object = {text: optionText(chosen), answer: true};
            lines.push(answer);
            focusRequest = answer;
            focusQuietly = true;
         }
         var text:String = g._text && g._text.visible ? Text.clean(g._text.text) : "";
         if (!text || text == shown)
            return;
         shown = text;
         advancing = false;
         // The game shows the chosen answer in the box for a moment.
         if (chosen && text == optionText(chosen))
            return;
         // Pop-ups are narration: the game shows a name only for a speaker.
         var speaker:String = g._textName && g._textName.visible ? Text.clean(g._textName.text) : "";
         var line:Object = {text: speaker ? Loc.t("convo.line", {speaker: speaker, text: text}) : text};
         lines.push(line);
         Speech.say(line.text, true);
         focusRequest = line;
         focusQuietly = true;
      }

      /**
       * The scene behind a full-screen conversation ("backdrop.<scene id>"),
       * for F2; said first only if it opens a chapter (Scenery.AUTO). Pop-ups
       * have none.
       */
      private function describeBackdrop():void
      {
         var id:String = Scenery.idOf(convo.sceneUrl);
         backdrop = id && Loc.has("backdrop." + id) ? Loc.t("backdrop." + id) : null;
         if (backdrop && Scenery.AUTO.indexOf(id) >= 0)
            Speech.say(backdrop, true);
      }

      private function optionText(o:ConvoOptionDef):String
      {
         return Text.plain(o.getOptionText(convo.def, convo.suffix));
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return lines.length ? lines[lines.length - 1] : null;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var g:GuiConvoBase = gui;
         if (!g || ended)
            return groups;
         update(g);
         // Nothing until the first line is up, so it's heard first.
         if (!lines.length)
            return groups;
         var list:Group = new Group();
         for each (var line:Object in lines)
            list.add(transcriptLine(line));
         var current:Object = lines.length ? lines[lines.length - 1] : null;
         var next:ButtonWithIndex = advanceButton(g);
         // Enter on the current line moves on when there's nothing to choose.
         if (current && !current.answer && next && list.controls.length)
            list.controls[list.controls.length - 1].activate = function():void
            {
               advancing = true;
               next.press();
            };
         var first:Control;
         var i:int;
         var answers:int = 0;
         for (i = 0; i < g.choiceCount; i++)
            if (g.choices[i].visible)
               answers++;
         if (!convo.selectedOption)
            for (i = 0; i < g.choiceCount; i++)
            {
               var choice:GuiPoppeningChoice = g.choices[i];
               if (choice.visible)
               {
                  // With only one answer there's nothing to pick wrongly.
                  if (!first && answers > 1)
                     list.add(Control.text(CHOICE, function():String
                     {
                        return Loc.t("convo.choice");
                     }));
                  // Not "first ||= list.add(...)": that skips the add once first is set.
                  var added:Control = list.add(choiceControl(choice, i));
                  first ||= added;
               }
            }
         // Answers came up (with a new line, after Continue, Enter on the
         // line, or the game's own key): focus goes to "Choice" above them,
         // read behind the line, so an Enter meant to move on picks nothing.
         var heard:Boolean = g._text && g._text.visible && Text.clean(g._text.text) == shown;
         if (first && !offering && heard)
         {
            advancing = false;
            focusRequest = answers > 1 ? CHOICE : first.id;
            focusQuietly = false;
         }
         offering = first != null;
         if (next || advancing)
         {
            // End does what Continue does, and can lead on to more.
            var c:Control = new Control(ADVANCE, function():String
            {
               return Loc.game("continue");
            });
            if (next)
            {
               c.button = next;
               c.activate = function():void
               {
                  advancing = true;
                  next.press();
               };
            }
            list.add(c);
         }
         groups.push(list);
         return groups;
      }

      /** Continue or End, whichever is showing. */
      private static function advanceButton(g:GuiConvoBase):ButtonWithIndex
      {
         if (g._buttonNext && g._buttonNext.visible)
            return g._buttonNext;
         if (g._buttonEnd && g._buttonEnd.visible)
            return g._buttonEnd;
         return null;
      }

      private static function transcriptLine(line:Object):Control
      {
         return Control.text(line, function():String
         {
            return line.answer ? Loc.t("convo.chose", {text: line.text}) : line.text;
         });
      }

      /**
       * An answer, with the number the game's own keys pick it by: answers
       * are laid out in the order of the cursor's options, and 1 to 6
       * (ConvoKeyboardHelper) select the option at that place.
       */
      private function choiceControl(choice:GuiPoppeningChoice, index:int):Control
      {
         var opt:ConvoOptionDef = choice.opt;
         var c:Control = Control.fromButton(choice, function():String
         {
            if (!opt)
               return Text.clean(choice._text.text);
            if (index >= KEYED_ANSWERS)
               return optionText(opt);
            return Loc.t("convo.answer", {number: index + 1, text: optionText(opt)});
         });
         c.id = opt || choice;
         c.tooltip = null;
         return c;
      }
   }
}
