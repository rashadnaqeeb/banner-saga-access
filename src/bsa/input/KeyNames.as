package bsa.input
{
   import bsa.core.Settings;
   import bsa.loc.Loc;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * What keys are called. A key that types a character goes by the one it
    * types in the player's keyboard layout, which the runtime only tells
    * when a key is pressed: each is remembered as it's first seen, and
    * until then goes by its US name.
    */
   public class KeyNames
   {
      /** Keys that type nothing, or something without a sound: their "key." strings. */
      private static const NAMED:Object = {8: "backspace", 9: "tab", 12: "numpad5", 13: "enter", 19: "pause", 27: "escape", 32: "space",
         33: "page_up", 34: "page_down", 35: "end", 36: "home", 37: "left", 38: "up", 39: "right", 40: "down",
         45: "insert", 46: "delete", 93: "menu",
         96: "numpad0", 97: "numpad1", 98: "numpad2", 99: "numpad3", 100: "numpad4", 101: "numpad5", 102: "numpad6",
         103: "numpad7", 104: "numpad8", 105: "numpad9", 106: "numpad_multiply", 107: "numpad_plus", 108: "numpad_enter",
         109: "numpad_minus", 110: "numpad_period", 111: "numpad_divide"};

      /** What the punctuation keys type on a US keyboard. */
      private static const US:Object = {186: ";", 187: "=", 188: ",", 189: "-", 190: ".", 191: "/", 192: "`",
         219: "[", 220: "\\", 221: "]", 222: "'"};

      /** Punctuation as words, which a screen reader might not say: their "sign." strings. */
      private static const SIGNS:Object = {"-": "minus", "=": "equals", ",": "comma", ".": "period", "/": "slash", "\\": "backslash",
         ";": "semicolon", "'": "apostrophe", "`": "grave", "[": "left_bracket", "]": "right_bracket", "+": "plus", "*": "asterisk",
         "#": "hash", "<": "less", ">": "greater", "^": "caret", "\u00b4": "acute", "\u00a8": "diaeresis", "~": "tilde",
         ":": "colon", "@": "at", "\"": "double_quote", "!": "exclamation", "$": "dollar", "_": "underscore", "\u00a5": "yen",
         "(": "left_parenthesis", ")": "right_parenthesis", "\u00b2": "superscript_two", "\u00a7": "section",
         "\u00ba": "masculine_ordinal", "\u00a1": "inverted_exclamation"};

      private static const SETTING:String = "layout";

      /** Remembers what a key types in the player's layout. */
      public static function learn(e:KeyboardEvent):void
      {
         if (e.shiftKey || e.ctrlKey || e.altKey || !types(e.keyCode))
            return;
         // Control characters and the private codes the Mac gives keys that type nothing.
         if (e.charCode <= 32 || e.charCode == 127 || e.charCode >= 0xE000 && e.charCode <= 0xF8FF)
            return;
         var typed:String = String.fromCharCode(e.charCode).toUpperCase();
         var known:Object = Settings.read(SETTING) || {};
         if (known[e.keyCode] == typed)
            return;
         known[e.keyCode] = typed;
         Settings.put(SETTING, known);
      }

      /** A key by its code, as spoken. */
      public static function name(code:int):String
      {
         if (code in NAMED)
            return Loc.t("key." + NAMED[code]);
         if (code >= Keyboard.F1 && code <= Keyboard.F15)
            return "F" + (code - Keyboard.F1 + 1);
         // The digit row is digits in every layout, also where they need Shift.
         if (code >= Keyboard.NUMBER_0 && code <= Keyboard.NUMBER_9)
            return String(code - Keyboard.NUMBER_0);
         var known:Object = Settings.read(SETTING);
         var typed:String = String(known && known[code] || US[code] || (letter(code) ? String.fromCharCode(code) : ""));
         if (!typed)
            return Loc.t("key.other", {code: code});
         return typed in SIGNS ? Loc.t("sign." + SIGNS[typed]) : typed;
      }

      /** Whether a key types a character that depends on the layout. */
      private static function types(code:int):Boolean
      {
         return letter(code) || code >= 186 && code <= 192 || code >= 219 && code <= 226;
      }

      private static function letter(code:int):Boolean
      {
         return code >= Keyboard.A && code <= Keyboard.Z;
      }
   }
}
