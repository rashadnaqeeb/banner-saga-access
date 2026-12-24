package bsa.ui
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.core.UpdateCheck;
   import bsa.input.Action;
   import bsa.input.KeyNames;
   import bsa.input.Keymap;
   import bsa.loc.Loc;
   import bsa.screens.DialogScreen;
   import bsa.screens.HelpScreen;
   import bsa.screens.ModMenuScreen;
   import bsa.screens.Screen;
   import bsa.screens.ScreenManager;
   import flash.display.Stage;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.utils.Dictionary;
   import flash.utils.getTimer;

   /**
    * The mod's keyboard navigation, independent of the game's gamepad and
    * mouse handling. Polls for the active screen, rebuilds it, keeps focus on
    * the same control by identity, and speaks each focus change once. Keys
    * reach it as actions (see Keymap).
    */
   public class Navigator
   {
      /** Frames between polls (the game runs at up to 100 frames a second). */
      private static const POLL_FRAMES:int = 6;

      /** A screen coming up this soon after a key press is the player's doing. */
      private static const KEY_MS:int = 300;

      /** When a key was last pressed (getTimer). */
      private var lastKey:int = -KEY_MS;

      /** Polls to wait for a radio button's selection to land after activating it. */
      private static const SELECT_POLLS:int = 20;

      /** A held key repeats within this many milliseconds; later, its release was missed. */
      private static const REPEAT_MS:int = 1000;

      private var stage:Stage;

      private var screens:ScreenManager;

      private var screen:Screen;

      /** The screen's instance when it was entered. */
      private var instance:Object;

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

      /** A control that leaves (Control.leaves), activated by the last key press. */
      private var leaving:Object;

      /** The key held down, or 0, and when it last reported. */
      private var heldKey:uint = 0;

      private var heldAt:int = 0;

      /** Keys whose key-down has been seen, until they come up. */
      private var down:Object = {};

      /** The last key-up handled: the same event reaches both listeners. */
      private var lastUp:KeyboardEvent;

      public function Navigator(stage:Stage, screens:ScreenManager)
      {
         this.stage = stage;
         this.screens = screens;
         stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true, 900);
         stage.addEventListener(KeyboardEvent.KEY_UP, onKeyUp, true, 900);
         stage.addEventListener(KeyboardEvent.KEY_UP, onKeyUp, false, 900);
         stage.addEventListener(Event.ENTER_FRAME, onFrame);
      }

      public function dispose():void
      {
         stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
         stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyUp, true);
         stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyUp, false);
         stage.removeEventListener(Event.ENTER_FRAME, onFrame);
         hover(false);
         screens.dispose();
      }

      public function get current():Control
      {
         if (gi < groups.length && ci < groups[gi].controls.length)
            return groups[gi].controls[ci];
         return null;
      }

      /** Where focus is, for the log (development). */
      public function get where():String
      {
         return "screen=" + (screen ? screen.key : "none") + " group=" + gi + "/" + groups.length + " control=" + ci;
      }

      private function onFrame(e:Event):void
      {
         if (++frames < POLL_FRAMES)
            return;
         frames = 0;
         try
         {
            Loc.tick();
            refresh();
            screens.tick();
            UpdateCheck.tick(screen != null);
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
      private function refresh():Boolean
      {
         var active:Screen = screens.active();
         if (active != screen || (active && active.instance != instance))
         {
            enter(active);
            return true;
         }
         if (!screen)
            return false;
         var before:Object = focusId;
         groups = screen.build();
         locate();
         if (screen.focusRequest != null)
         {
            follow();
            return false;
         }
         screen.focused = focusId;
         // What was just picked is gone because it was picked: what comes
         // next is announced when it arrives, not the neighbour.
         if (leaving != null && before == leaving && focusId != before)
         {
            leaving = null;
            hover(true);
         }
         else if (focusId != before && current)
         {
            hover(true);
            say(false);
         }
         else if (pendingSelect && current && current.id == pendingSelect.id && current.selected != null)
         {
            if (current.selected())
            {
               Speech.say(Loc.t("state.selected"));
               pendingSelect = null;
            }
            else if (--pendingPolls <= 0)
               pendingSelect = null;
         }
         return false;
      }

      /** Goes where the screen asked to. */
      private function follow():void
      {
         var id:Object = screen.focusRequest;
         var quiet:Boolean = screen.focusQuietly;
         screen.focusRequest = null;
         screen.focusQuietly = false;
         if (has(id))
         {
            var from:int = gi;
            hover(false);
            focusId = id;
            locate();
            hover(true);
            // Behind anything the same key press has already said.
            if (!quiet && current)
               Speech.say(announce(gi != from), true);
         }
         screen.focused = focusId;
      }

      private function enter(next:Screen):void
      {
         var previous:Screen = screen;
         if (screen && focusId != null)
            memory[screen.key] = focusId;
         var answered:Boolean = previous && previous.prompt && next && !next.prompt;
         if (next && !next.remembersFocus && !(screen is DialogScreen) && !answered)
            delete memory[next.key];
         hover(false);
         screen = next;
         instance = screen ? screen.instance : null;
         pendingSelect = null;
         leaving = null;
         focusId = screen ? memory[screen.key] : null;
         gi = ci = 0;
         groups = screen ? screen.build() : new Vector.<Group>();
         // Asked for while another screen was up.
         if (screen && screen.focusRequest != null && has(screen.focusRequest))
            focusId = screen.focusRequest;
         if (!has(focusId))
            focusId = null;
         if (focusId == null && screen)
            focusId = screen.initialFocus(groups);
         if (focusId == null)
            focusId = defaultFocus();
         locate();
         Log.info("screen: " + (screen ? screen.key : "none"));
         // A dialog without buttons opens on its message, which is its title.
         var title:String = screen && !answered ? screen.title : null;
         if (screen)
         {
            screen.focused = focusId;
            screen.focusRequest = null;
            screen.focusQuietly = false;
         }
         if (!screen || screen.announces(previous))
         {
            // One the player opened cuts in; one that comes up by itself
            // (loading, the map) waits for what's being read.
            // Back from a question: behind what the answer said.
            var queue:Boolean = screen && (screen.queues || answered || getTimer() - lastKey > KEY_MS);
            Speech.say(Loc.list([title, current && current.label() != title ? announce(!answered) : null]), queue);
         }
         hover(true);
      }

      private function has(id:Object):Boolean
      {
         for each (var g:Group in groups)
            for each (var c:Control in g.controls)
               if (c.id == id)
                  return true;
         return false;
      }

      /** Where a screen opens by default: its selected option, else its first available control. */
      private function defaultFocus():Object
      {
         var g:Group;
         var c:Control;
         for each (g in groups)
            for each (c in g.controls)
               if (c.isSelected())
                  return c.id;
         for each (g in groups)
            for each (c in g.controls)
               if (c.role != Role.TEXT && c.isEnabled())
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

      private function onKeyUp(e:KeyboardEvent):void
      {
         if (e == lastUp)
            return;
         lastUp = e;
         // The runtime never delivers key-downs of D and E (real or made up),
         // only their key-ups: those stand in for the press.
         if (!down[e.keyCode] && (e.keyCode == Keyboard.D || e.keyCode == Keyboard.E))
            onKeyDown(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, true, e.charCode, e.keyCode, e.keyLocation,
               e.ctrlKey, e.altKey, e.shiftKey));
         delete down[e.keyCode];
         if (e.keyCode == heldKey)
            heldKey = 0;
      }

      private function onKeyDown(e:KeyboardEvent):void
      {
         down[e.keyCode] = true;
         lastKey = getTimer();
         var now:int = getTimer();
         var repeated:Boolean = e.keyCode == heldKey && now - heldAt < REPEAT_MS;
         heldKey = e.keyCode;
         heldAt = now;
         KeyNames.learn(e);
         if (screen && screen.takesKeys)
         {
            swallow(e);
            if (!repeated)
               capture(e);
            return;
         }
         // Typing in one of the game's text boxes: every key goes to it
         // except the ones that leave it.
         var input:TextField = stage.focus as TextField;
         if (input && input.type == TextFieldType.INPUT)
         {
            if (Keymap.leavesTextBox(e))
            {
               stage.focus = stage;
               swallow(e);
               if (current)
                  say(false);
            }
            return;
         }
         var overlay:String = Keymap.global(e);
         if (overlay)
         {
            swallow(e);
            if (!repeated)
               toggle(overlay);
            return;
         }
         var action:String = screen ? screen.action(e) || Keymap.nav(e) : Keymap.nav(e);
         if (!action)
            return;
         if (repeated && Keymap.once(action))
         {
            swallow(e);
            return;
         }
         Speech.keyPressed();
         leaving = null;
         try
         {
            // A screen that changed under the key has been announced, and
            // the key was meant for the old one.
            if (refresh())
            {
               if (action != Action.BACK || screen && screen.keepsKeys)
                  swallow(e);
               return;
            }
            if (perform(action) || screen && screen.keepsKeys)
               swallow(e);
         }
         catch (err:Error)
         {
            Log.error("key handling failed", err);
         }
      }

      private function capture(e:KeyboardEvent):void
      {
         Speech.keyPressed();
         try
         {
            screen.pressed(e);
            refresh();
         }
         catch (err:Error)
         {
            Log.error("key capture failed", err);
         }
      }

      private static function swallow(e:KeyboardEvent):void
      {
         e.stopImmediatePropagation();
         e.preventDefault();
      }

      /** Opens or closes the F1 help or the mod menu, or says what the scene looks like (F2), over whatever is showing. */
      private function toggle(action:String):void
      {
         Speech.keyPressed();
         try
         {
            if (action == Action.DESCRIBE || action == Action.DESCRIBE_SPEAKER)
            {
               Speech.say(action == Action.DESCRIBE ? screens.description() : screens.speakerDescription());
               return;
            }
            if (action == Action.HELP)
               HelpScreen.sections = HelpScreen.sections ? null : help();
            else
            {
               ModMenuScreen.open = !ModMenuScreen.open;
               HelpScreen.sections = null;
            }
            refresh();
         }
         catch (err:Error)
         {
            Log.error("overlay failed", err);
         }
      }

      /** The keys that work now: the screen's own, the list keys, and the ones that work everywhere. */
      private function help():Array
      {
         var out:Array = screen ? screen.help() : [];
         if (!screen || screen.listKeys)
         {
            var lines:Array = [];
            var c:Control = current;
            var filled:int = 0;
            for each (var g:Group in groups)
               if (g.controls.length)
                  filled++;
            if (c && groups[gi].controls.length > 1)
               lines.push(Loc.t("help.up_down"), Loc.t("help.home_end"));
            if (filled > 1)
               lines.push(Loc.t("help.tab"));
            if (c && c.activate != null)
               lines.push(Loc.t("help.enter"));
            if (c && c.adjust != null)
               lines.push(Loc.t("help.left_right"));
            if (c && screen && screen.spaceActivates)
               lines.push(Loc.t("help.space"));
            if (c && c.remove != null)
               lines.push(c.removeHelp || Loc.t("help.delete"));
            lines.push(Loc.t("help.escape"));
            out.push({name: Loc.t("help.menus"), lines: lines});
         }
         out.push({name: Loc.t("help.everywhere"), lines: [Loc.t("help.f1"), Loc.t("help.f2"), Loc.t("help.ctrl_m")]});
         return out;
      }

      /** Runs an action from the dev command file, as a key press would. */
      public function run(action:String):Boolean
      {
         if (action == Action.HELP || action == Action.MOD_MENU || action == Action.DESCRIBE || action == Action.DESCRIBE_SPEAKER)
         {
            toggle(action);
            return true;
         }
         Speech.keyPressed();
         if (refresh())
            return true;
         if (perform(action))
            return true;
         return [Action.NEXT, Action.PREV, Action.NEXT_GROUP, Action.PREV_GROUP, Action.FIRST, Action.LAST,
            Action.DECREASE, Action.INCREASE, Action.ACTIVATE, Action.SPACE, Action.DELETE, Action.BACK, Action.MOVE_UP, Action.MOVE_DOWN,
            Action.PAGE_NEXT, Action.PAGE_PREV].indexOf(action) >= 0;
      }

      /** Returns false when the action is left to the game. */
      private function perform(action:String):Boolean
      {
         if (screen && screen.perform(action))
         {
            refresh();
            return true;
         }
         switch (action)
         {
            case Action.NEXT:
            case Action.MOVE_DOWN: move(1); return true;
            case Action.PREV:
            case Action.MOVE_UP: move(-1); return true;
            case Action.NEXT_GROUP: group(1); return true;
            case Action.PREV_GROUP: group(-1); return true;
            case Action.FIRST: jump(0); return true;
            case Action.LAST: jump(int.MAX_VALUE); return true;
            case Action.DECREASE: return adjust(-1);
            case Action.INCREASE: return adjust(1);
            case Action.ACTIVATE: activate(); return true;
            case Action.SPACE:
               if (!screen || !screen.spaceActivates)
                  return false;
               activate();
               return true;
            case Action.DELETE: return remove();
            case Action.BACK:
               if (!screen || !screen.back())
                  return false;
               refresh();
               return true;
         }
         return false;
      }

      private function move(step:int):void
      {
         if (!current)
         {
            empty();
            return;
         }
         var n:int = ci + step;
         if (n < 0 || n >= groups[gi].controls.length)
         {
            // At the edge: say where we are again rather than wrapping.
            say(false);
            return;
         }
         focus(gi, n, false);
      }

      /** Nothing to move to: say why, as silence would sound like the game had stopped. */
      private function empty():void
      {
         if (screen && screen.emptyText != null)
            Speech.say(screen.emptyText);
         else
            Speech.say(screen && screen.loading || UiScan.loading() ? Loc.t("nav.loading") : Loc.t("nav.empty"));
      }

      private function jump(index:int):void
      {
         if (!current)
         {
            empty();
            return;
         }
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
            say(false);
         else
            empty();
      }

      private function focus(g:int, c:int, withGroup:Boolean):void
      {
         hover(false);
         gi = g;
         ci = c;
         focusId = current.id;
         hover(true);
         say(withGroup);
      }

      /** Left/Right on an adjustable control; false (key left to the game) on anything else. */
      private function adjust(step:int):Boolean
      {
         var c:Control = current;
         if (!c || c.adjust == null)
            return false;
         if (!c.isEnabled())
         {
            Speech.say(Loc.t("state.unavailable"));
            return true;
         }
         c.adjust(step);
         if (c.adjusted != null)
            Speech.say(c.adjusted());
         else if (c.value != null)
            Speech.say(c.value());
         else
            say(false);
         return true;
      }

      /** Delete; false (key left to the game) on anything that can't be deleted. */
      private function remove():Boolean
      {
         var c:Control = current;
         if (!c || c.remove == null)
            return false;
         Log.info("delete " + c.label());
         c.remove();
         return true;
      }

      private function activate():void
      {
         var c:Control = current;
         if (!c || c.activate == null)
            return;
         if (!c.isEnabled())
         {
            Speech.say(Loc.t("state.unavailable"));
            return;
         }
         Log.info("activate " + c.label());
         if (c.leaves)
            leaving = c.id;
         c.activate();
         // Speak the new state of controls that stay put when activated.
         if (c.role == Role.EDIT)
            Speech.say(Loc.t("state.editing"));
         else if ((c.role == Role.CHECKBOX || c.role == Role.SLIDER) && c.value != null)
            Speech.say(c.value());
         else if (c.role == Role.RADIO && c.selected != null)
         {
            if (c.selected())
               Speech.say(Loc.t("state.selected"));
            else
            {
               pendingSelect = c;
               pendingPolls = SELECT_POLLS;
            }
         }
      }

      private function announce(withGroup:Boolean):String
      {
         var g:Group = groups[gi];
         return Announce.control(current, withGroup ? g.name : null, ci, g.controls.length);
      }

      private function say(withGroup:Boolean):void
      {
         if (current)
            Speech.say(announce(withGroup));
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
