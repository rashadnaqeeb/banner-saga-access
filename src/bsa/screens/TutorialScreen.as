package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.loc.Reword;
   import bsa.input.Keymap;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.core.locale.LocaleCategory;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.events.Event;
   import flash.utils.Dictionary;
   import flash.utils.getTimer;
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
    * The game words these for the mouse; Reword gives the mod's wording.
    */
   public class TutorialScreen extends Screen
   {
      /** The last hint read out. */
      private var said:TutorialTooltip;

      /** The last hint's text and when it was read, in ms. */
      private var saidText:String;

      private var saidAt:int;

      /** The same text again this soon is the same hint put up again. */
      private static const REPEAT_MS:int = 2000;

      /** Hints read out, so one taken away isn't read again. */
      private var heard:Dictionary = new Dictionary(true);

      /** When each hint was put up, in ms. */
      private var added:Dictionary = new Dictionary(true);

      /** The game's tutorial layer, watched for hints it takes away unseen. */
      private var watched:TutorialLayer;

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
         watch();
         var t:TutorialTooltip = tooltip(false);
         if (t == said)
            return;
         said = t;
         if (t)
         {
            heard[t] = true;
            // The game sometimes puts the same hint up twice in a row.
            var text:String = textOf(t);
            if (text == saidText && getTimer() - saidAt < REPEAT_MS)
               return;
            saidText = text;
            saidAt = getTimer();
            Speech.say(text, true);
         }
      }

      override public function dispose():void
      {
         if (watched)
         {
            watched.removeEventListener(Event.ADDED, put);
            watched.removeEventListener(Event.REMOVED, removed);
         }
         watched = null;
      }

      private function watch():void
      {
         var layer:TutorialLayer = Game.config ? Game.config.tutorialLayer : null;
         if (layer == watched)
            return;
         dispose();
         watched = layer;
         if (layer)
         {
            layer.addEventListener(Event.ADDED, put);
            layer.addEventListener(Event.REMOVED, removed);
         }
      }

      private function put(e:Event):void
      {
         if (e.target is TutorialTooltip)
            added[e.target] = getTimer();
      }

      /**
       * The game sometimes takes a hint away the moment it shows it, before
       * a poll could see it: the deploy tip, as placing the party clears it.
       * The game counts it as shown (once per save), so read it now.
       */
      private function removed(e:Event):void
      {
         var t:TutorialTooltip = e.target as TutorialTooltip;
         // Only one gone at once: hints left waiting unseen are just cleared away.
         if (!t || t.mouseChildren || heard[t] || !(t in added) || getTimer() - added[t] > 1000)
            return;
         heard[t] = true;
         var text:String = textOf(t);
         if (text)
            Speech.say(text, true);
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
         return Reword.text(parts.join(" "));
      }
   }
}
