package bsa.ui
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import flash.display.Stage;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.ui.Keyboard;
   import flash.utils.Dictionary;

   /**
    * The mod's keyboard navigation, independent of the game's gamepad and
    * mouse handling. Polls the registered screens for the active one,
    * rebuilds it, keeps focus on the same control by identity, and speaks
    * each focus change once.
    *
    *   Up / Down          previous / next control in the group
    *   Tab / Shift+Tab    next / previous group
    *   Home / End         first / last control in the group
    *   Left / Right       adjust the focused control (sliders)
    *   Enter              activate
    *   Escape             back, when the screen defines it
    */
   public class Navigator
   {
      /** Frames between polls (the game runs at up to 100 frames a second). */
      private static const POLL_FRAMES:int = 6;

      private var stage:Stage;

      private var screens:Vector.<Screen> = new Vector.<Screen>();

      private var screen:Screen;

      private var groups:Vector.<Group> = new Vector.<Group>();

      private var gi:int = 0;

      private var ci:int = 0;

      private var focusId:Object;

      /** Focus each screen had when it was last left, by screen key. */
      private var memory:Dictionary = new Dictionary();

      private var frames:int = 0;

      /** A radio button just activated whose selection may land a moment later. */
      private var pendingSelect:Control;

      private var pendingPolls:int = 0;

      public function Navigator(stage:Stage)
      {
         this.stage = stage;
         stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true, 900);
         stage.addEventListener(Event.ENTER_FRAME, onFrame);
      }

      public function dispose():void
      {
         stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
         stage.removeEventListener(Event.ENTER_FRAME, onFrame);
         hover(false);
      }

      public function register(s:Screen):void
      {
         screens.push(s);
         screens.sort(function(a:Screen, b:Screen):Number
         {
            return b.priority - a.priority;
         });
      }

      public function get current():Control
      {
         if (gi < groups.length && ci < groups[gi].controls.length)
            return groups[gi].controls[ci];
         return null;
      }

      private function onFrame(e:Event):void
      {
         if (++frames < POLL_FRAMES)
            return;
         frames = 0;
         try
         {
            refresh(true);
         }
         catch (err:Error)
         {
            Log.error("navigator refresh failed", err);
         }
      }

      /**
       * Finds the active screen, rebuilds it and reconciles focus; speaks what
       * changed. Returns true when the screen itself changed.
       */
      private function refresh(speak:Boolean):Boolean
      {
         var active:Screen = null;
         for each (var s:Screen in screens)
         {
            if (s.isActive())
            {
               active = s;
               break;
            }
         }
         if (active != screen)
         {
            if (screen)
               memory[screen.key] = focusId;
            hover(false);
            screen = active;
            focusId = screen ? memory[screen.key] : null;
            gi = ci = 0;
            groups = screen ? screen.build() : new Vector.<Group>();
            if (focusId == null && screen)
               focusId = screen.initialFocus(groups);
            if (focusId == null)
               focusId = initialFocus();
            locate();
            Log.info("screen: " + (screen ? screen.key : "none"));
            if (speak)
            {
               var parts:Array = [];
               if (screen && screen.title)
                  parts.push(screen.title);
               if (current)
                  parts.push(describe(current, true));
               if (parts.length)
                  Speech.say(parts.join(", "));
            }
            hover(true);
            return true;
         }
         if (!screen)
            return false;
         var before:Object = focusId;
         groups = screen.build();
         locate();
         if (speak && focusId != before && current)
         {
            hover(true);
            Speech.say(describe(current, true));
         }
         else if (pendingSelect && current && current.id == pendingSelect.id && current.selected != null)
         {
            if (current.selected())
            {
               Speech.say("selected");
               pendingSelect = null;
            }
            else if (--pendingPolls <= 0)
               pendingSelect = null;
         }
         return false;
      }

      /** Where a screen opens: its selected option, else its first available control. */
      private function initialFocus():Object
      {
         var g:Group;
         var c:Control;
         for each (g in groups)
            for each (c in g.controls)
               if (c.selected != null && c.selected())
                  return c.id;
         for each (g in groups)
            for each (c in g.controls)
               if (c.role != Control.TEXT && c.isEnabled())
                  return c.id;
         return null;
      }

      /**
       * Points gi/ci at focusId. When that control is gone, keeps the same
       * position (clamped) so focus lands on a neighbour.
       */
      private function locate():void
      {
         if (focusId != null)
         {
            for (var g:int = 0; g < groups.length; g++)
            {
               var list:Vector.<Control> = groups[g].controls;
               for (var c:int = 0; c < list.length; c++)
               {
                  if (list[c].id == focusId)
                  {
                     gi = g;
                     ci = c;
                     return;
                  }
               }
            }
         }
         // Drop empty groups from consideration by clamping to a populated one.
         if (!groups.length)
         {
            gi = ci = 0;
            focusId = null;
            return;
         }
         gi = Math.min(gi, groups.length - 1);
         while (gi > 0 && !groups[gi].controls.length)
            gi--;
         ci = Math.max(0, Math.min(ci, groups[gi].controls.length - 1));
         focusId = current ? current.id : null;
      }

      private function onKeyDown(e:KeyboardEvent):void
      {
         if (e.ctrlKey && e.shiftKey && e.keyCode == Keyboard.D)
         {
            DevDump.dump(stage);
            e.stopImmediatePropagation();
            return;
         }
         if (e.ctrlKey || e.altKey)
            return;
         // Typing in one of the game's text boxes: every key goes to it
         // except Enter, Escape and Tab, which leave it.
         var input:TextField = stage.focus as TextField;
         if (input && input.type == TextFieldType.INPUT)
         {
            if (e.keyCode == Keyboard.ENTER || e.keyCode == Keyboard.ESCAPE || e.keyCode == Keyboard.TAB)
            {
               stage.focus = stage;
               e.stopImmediatePropagation();
               e.preventDefault();
               if (current)
                  Speech.say(describe(current, false));
            }
            return;
         }
         var handled:Boolean = true;
         try
         {
            if (refresh(true))
            {
               // The screen changed under the key; it's been announced, and
               // the key was meant for the old one.
               if (isNavKey(e.keyCode))
               {
                  e.stopImmediatePropagation();
                  e.preventDefault();
               }
               return;
            }
            switch (e.keyCode)
            {
               case Keyboard.DOWN:
                  move(1);
                  break;
               case Keyboard.UP:
                  move(-1);
                  break;
               case Keyboard.TAB:
                  group(e.shiftKey ? -1 : 1);
                  break;
               case Keyboard.HOME:
                  jump(0);
                  break;
               case Keyboard.END:
                  jump(int.MAX_VALUE);
                  break;
               case Keyboard.LEFT:
                  handled = adjust(-1);
                  break;
               case Keyboard.RIGHT:
                  handled = adjust(1);
                  break;
               case Keyboard.ENTER:
                  activate();
                  break;
               case Keyboard.ESCAPE:
                  handled = screen != null && screen.back();
                  break;
               default:
                  handled = false;
            }
         }
         catch (err:Error)
         {
            Log.error("key handling failed", err);
         }
         if (handled)
         {
            e.stopImmediatePropagation();
            e.preventDefault();
         }
      }

      private static function isNavKey(code:uint):Boolean
      {
         return [Keyboard.DOWN, Keyboard.UP, Keyboard.TAB, Keyboard.HOME, Keyboard.END, Keyboard.LEFT,
            Keyboard.RIGHT, Keyboard.ENTER].indexOf(code) >= 0;
      }

      /** Runs a navigation action by name; used by the development command file. */
      public function command(name:String):Boolean
      {
         if (refresh(true) && name != "dump" && name != "tree" && name != "where")
            return true;
         switch (name)
         {
            case "next": move(1); return true;
            case "prev": move(-1); return true;
            case "tab": group(1); return true;
            case "shifttab": group(-1); return true;
            case "home": jump(0); return true;
            case "end": jump(int.MAX_VALUE); return true;
            case "left": adjust(-1); return true;
            case "right": adjust(1); return true;
            case "press": activate(); return true;
            case "escape": if (!screen || !screen.back()) Speech.say("no back action"); return true;
            case "dump": DevDump.dump(stage); return true;
            case "tree": DevDump.tree(stage, 0, 4); return true;
            case "where": Log.info("screen=" + (screen ? screen.key : "none") + " group=" + gi + "/" + groups.length + " control=" + ci); return true;
         }
         return false;
      }

      private function move(step:int):void
      {
         if (!current)
         {
            Speech.say("Nothing here");
            return;
         }
         var n:int = ci + step;
         if (n < 0 || n >= groups[gi].controls.length)
         {
            // At the edge: say where we are again rather than wrapping.
            Speech.say(describe(current, false));
            return;
         }
         focus(gi, n, false);
      }

      private function jump(index:int):void
      {
         if (!current)
            return;
         focus(gi, Math.min(index, groups[gi].controls.length - 1), false);
      }

      private function group(step:int):void
      {
         var count:int = groups.length;
         for (var i:int = 1; i <= count; i++)
         {
            var g:int = ((gi + step * i) % count + count) % count;
            if (groups[g].controls.length)
            {
               focus(g, 0, true);
               return;
            }
         }
         if (current)
            Speech.say(describe(current, false));
      }

      private function focus(g:int, c:int, withGroup:Boolean):void
      {
         hover(false);
         gi = g;
         ci = c;
         focusId = current.id;
         hover(true);
         Speech.say(describe(current, withGroup));
      }

      /** Left/Right on an adjustable control; false (key left to the game) on anything else. */
      private function adjust(step:int):Boolean
      {
         var c:Control = current;
         if (!c || c.adjust == null)
            return false;
         if (!c.isEnabled())
         {
            Speech.say("unavailable");
            return true;
         }
         c.adjust(step);
         Speech.say(c.value != null ? c.value() : describe(c, false));
         return true;
      }

      private function activate():void
      {
         var c:Control = current;
         if (!c || c.activate == null)
            return;
         if (!c.isEnabled())
         {
            Speech.say("unavailable");
            return;
         }
         Log.info("activate " + c.label());
         c.activate();
         if (c.role == Control.EDIT)
         {
            Speech.say("editing");
            return;
         }
         // Speak the new state of controls that stay put when activated.
         if ((c.role == Control.CHECKBOX || c.role == Control.SLIDER) && c.value != null)
            Speech.say(c.value());
         else if (c.role == Control.RADIO && c.selected != null)
         {
            if (c.selected())
               Speech.say("selected");
            else
            {
               pendingSelect = c;
               pendingPolls = 20;
            }
         }
      }

      /** "group, label, role, value, selected, unavailable, n of m, description". */
      private function describe(c:Control, withGroup:Boolean):String
      {
         var parts:Array = [];
         if (withGroup && groups[gi].name)
            parts.push(groups[gi].name);
         parts.push(c.label() || "unlabeled");
         if (c.role)
            parts.push(c.role);
         var v:String = c.value != null ? c.value() : null;
         if (v)
            parts.push(v);
         if (c.selected != null && c.selected())
            parts.push("selected");
         if (!c.isEnabled())
            parts.push("unavailable");
         var n:int = groups[gi].controls.length;
         if (n > 1)
            parts.push((ci + 1) + " of " + n);
         var tip:String = c.tooltip != null ? c.tooltip() : null;
         if (tip && tip != parts[0])
            parts.push(tip);
         return parts.join(", ");
      }

      private function hover(on:Boolean):void
      {
         var c:Control = current;
         if (!c || !c.button)
            return;
         try
         {
            c.button.setHovering(on);
         }
         catch (e:Error)
         {
         }
      }
   }
}
