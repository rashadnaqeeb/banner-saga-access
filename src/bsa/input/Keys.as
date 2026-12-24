package bsa.input
{
   import bsa.core.Log;
   import bsa.core.Settings;
   import bsa.loc.Loc;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * The keys the player can change: which action has which, their defaults
    * and the rules for giving one a new key. The keys that move around menus
    * and the board (Keymap.nav) can't be changed.
    *
    * A key is written as a chord: its code, then the modifiers held with it
    * ("188", "188+shift", "77+ctrl"); modifiers must match exactly.
    *
    * - Two actions can't share a key. Giving one a key takes it from its owner.
    * - "Previous" actions follow their "next" (Shift with the same key) until
    *   the player gives them a key of their own.
    * - The mod's settings always keep a key, or there would be no way back to them.
    */
   public class Keys
   {
      /** Actions that work over any screen. */
      public static const GLOBAL:Array = [Action.HELP, Action.DESCRIBE, Action.DESCRIBE_SPEAKER, Action.MOD_MENU];

      public static const BATTLE:Array = [Action.NEXT_ALLY, Action.PREV_ALLY, Action.NEXT_ENEMY, Action.PREV_ENEMY,
         Action.NEXT_GROUND, Action.PREV_GROUND, Action.SCAN_JUMP, Action.NEXT_TARGET, Action.PREV_TARGET, Action.ABILITY,
         Action.RANK_DOWN, Action.RANK_UP, Action.WAYPOINT, Action.END_TURN, Action.HORN, Action.THREAT, Action.INSPECT,
         Action.TURN_ORDER];

      public static const ALL:Array = GLOBAL.concat(BATTLE);

      private static const SETTING:String = "keys";

      private static const SHIFT:String = "+shift";

      private static var defaults:Object;

      /** The action that goes the other way, by action. */
      private static var backwards:Object;

      /** Each action's chords. */
      private static var bound:Object;

      /** The defaults, then what the player has changed. After Settings.load. */
      public static function load():void
      {
         defaults = {};
         defaults[Action.HELP] = [Keyboard.F1 + ""];
         defaults[Action.DESCRIBE] = [Keyboard.F2 + ""];
         defaults[Action.DESCRIBE_SPEAKER] = [Keyboard.F2 + SHIFT];
         defaults[Action.MOD_MENU] = [Keyboard.M + "+ctrl"];
         defaults[Action.NEXT_ALLY] = [Keyboard.COMMA + ""];
         defaults[Action.PREV_ALLY] = [Keyboard.COMMA + SHIFT];
         defaults[Action.NEXT_ENEMY] = [Keyboard.PERIOD + ""];
         defaults[Action.PREV_ENEMY] = [Keyboard.PERIOD + SHIFT];
         defaults[Action.NEXT_GROUND] = [Keyboard.SLASH + ""];
         defaults[Action.PREV_GROUND] = [Keyboard.SLASH + SHIFT];
         defaults[Action.SCAN_JUMP] = [Keyboard.J + ""];
         defaults[Action.NEXT_TARGET] = [Keyboard.A + ""];
         defaults[Action.PREV_TARGET] = [Keyboard.A + SHIFT];
         defaults[Action.ABILITY] = [Keyboard.Q + ""];
         defaults[Action.RANK_DOWN] = [Keyboard.MINUS + ""];
         defaults[Action.RANK_UP] = [Keyboard.EQUAL + ""];
         defaults[Action.WAYPOINT] = [Keyboard.W + ""];
         defaults[Action.END_TURN] = [Keyboard.E + ""];
         defaults[Action.HORN] = [Keyboard.H + ""];
         defaults[Action.THREAT] = [Keyboard.S + ""];
         defaults[Action.INSPECT] = [Keyboard.I + ""];
         defaults[Action.TURN_ORDER] = [Keyboard.T + ""];
         backwards = {};
         backwards[Action.NEXT_ALLY] = Action.PREV_ALLY;
         backwards[Action.NEXT_ENEMY] = Action.PREV_ENEMY;
         backwards[Action.NEXT_GROUND] = Action.PREV_GROUND;
         backwards[Action.NEXT_TARGET] = Action.PREV_TARGET;
         bound = {};
         var saved:Object = Settings.read(SETTING) || {};
         var id:String;
         for each (id in ALL)
            bound[id] = (saved[id] is Array ? saved[id] : defaults[id]).concat();
         // A new version's default key gives way to what the player has put there.
         for each (id in ALL)
            if (!(saved[id] is Array) && id != Action.MOD_MENU)
               bound[id] = bound[id].filter(function(chord:String, i:int, a:Array):Boolean
               {
                  return !owners(id, chord).some(function(o:String, j:int, b:Array):Boolean
                  {
                     return saved[o] is Array;
                  });
               });
      }

      /** The chord of a key press. */
      public static function chord(e:KeyboardEvent):String
      {
         return e.keyCode + (e.ctrlKey ? "+ctrl" : "") + (e.shiftKey ? SHIFT : "") + (e.altKey ? "+alt" : "");
      }

      /** Which of these actions a key press is, or null. */
      public static function find(ids:Array, e:KeyboardEvent):String
      {
         var c:String = chord(e);
         for each (var id:String in ids)
            if (has(id, c))
               return id;
         return null;
      }

      /** An action's name in the list of keys. */
      public static function label(id:String):String
      {
         return Loc.t("bind." + id);
      }

      /** The key to tell the player to press for an action. */
      public static function key(id:String):String
      {
         return bound[id] && bound[id].length ? chordName(bound[id][0]) : Loc.t("key.none");
      }

      /** Every key an action has. */
      public static function all(id:String):String
      {
         return bound[id].length ? Loc.list(bound[id].map(function(c:String, i:int, a:Array):String
         {
            return chordName(c);
         })) : Loc.t("key.none");
      }

      /** A chord as spoken: "Shift+Comma". */
      public static function chordName(c:String):String
      {
         var parts:Array = c.split("+");
         var out:Array = [];
         for each (var modifier:String in parts.slice(1))
            out.push(Loc.t("key." + modifier));
         out.push(KeyNames.name(int(parts[0])));
         return out.join("+");
      }

      /** The other actions that have this key. */
      public static function owners(id:String, c:String):Array
      {
         return ALL.filter(function(other:String, i:int, a:Array):Boolean
         {
            return other != id && has(other, c);
         });
      }

      /** Whether a key can't be this action's: it moves around menus, answers in conversations, or is the mod's for development. */
      public static function reserved(id:String, e:KeyboardEvent):Boolean
      {
         return Keymap.nav(e) != null || Keymap.dev(e) != null
            || GLOBAL.indexOf(id) >= 0 && !e.ctrlKey && !e.altKey
               && (e.keyCode >= Keyboard.NUMBER_0 && e.keyCode <= Keyboard.NUMBER_9
                  || e.keyCode >= Keyboard.NUMPAD_0 && e.keyCode <= Keyboard.NUMPAD_9);
      }

      /** Whether an action must keep a key. */
      public static function essential(id:String):Boolean
      {
         return id == Action.MOD_MENU;
      }

      /** Whether this is the only key of an action that must keep one. */
      public static function isLast(id:String, c:String):Boolean
      {
         return essential(id) && bound[id].length == 1 && has(id, c);
      }

      /** Gives an action a key, in place of its own or beside them, taking it from its owner. */
      public static function assign(id:String, c:String, add:Boolean):void
      {
         for each (var owner:String in owners(id, c))
            take(owner, c);
         if (!add)
            change(id, [c]);
         else if (!has(id, c))
            change(id, bound[id].concat(c));
         save();
      }

      public static function clear(id:String):void
      {
         change(id, []);
         save();
      }

      public static function reset(id:String):void
      {
         restore(id);
         save();
      }

      public static function resetAll():void
      {
         for each (var id:String in ALL)
            bound[id] = defaults[id].concat();
         save();
      }

      /** The actions whose keys aren't their defaults. */
      public static function changed():Array
      {
         return ALL.filter(function(id:String, i:int, a:Array):Boolean
         {
            return !same(bound[id], defaults[id]);
         });
      }

      private static function has(id:String, c:String):Boolean
      {
         return bound[id].indexOf(c) >= 0;
      }

      private static function take(id:String, c:String):void
      {
         change(id, bound[id].filter(function(other:String, i:int, a:Array):Boolean
         {
            return other != c;
         }));
      }

      /** Back to an action's defaults, taken from whoever has them now. */
      private static function restore(id:String):void
      {
         change(id, defaults[id].concat());
         for each (var c:String in defaults[id])
            for each (var owner:String in owners(id, c))
            {
               take(owner, c);
               if (essential(owner) && !bound[owner].length)
                  restore(owner);
            }
      }

      /** Sets an action's keys; its "previous" goes along while it's still the same keys with Shift. */
      private static function change(id:String, chords:Array):void
      {
         var back:String = backwards[id];
         var follows:Boolean = back && same(bound[back], shifted(bound[id]));
         bound[id] = chords;
         if (follows)
            bound[back] = shifted(chords).filter(function(c:String, i:int, a:Array):Boolean
            {
               return !owners(back, c).length;
            });
      }

      /** The same keys with Shift, leaving out those that have it already. */
      private static function shifted(chords:Array):Array
      {
         var out:Array = [];
         for each (var c:String in chords)
            if (c.indexOf(SHIFT) < 0)
               out.push(c.indexOf("+alt") < 0 ? c + SHIFT : c.replace("+alt", SHIFT + "+alt"));
         return out;
      }

      private static function same(a:Array, b:Array):Boolean
      {
         return a.join() == b.join();
      }

      /** Keeps only what differs from the defaults, so a new default reaches players who never changed it. */
      private static function save():void
      {
         var out:Object = {};
         for each (var id:String in changed())
            out[id] = bound[id];
         Settings.put(SETTING, out);
         Log.info("keys: " + JSON.stringify(out));
      }
   }
}
