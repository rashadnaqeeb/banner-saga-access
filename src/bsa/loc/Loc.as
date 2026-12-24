package bsa.loc
{
   import bsa.core.Game;
   import bsa.core.Log;
   import bsa.core.Text;
   import bsa.input.Keys;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;
   import flash.utils.Dictionary;

   /**
    * Every string the mod speaks comes from here; no English in the code.
    *
    * Two sources:
    *   t(key)      the mod's own strings: bsa/locale/<lang>/ui.json in the game
    *               (assets/locale in the repo), a flat {"key": "text with {vars}"},
    *               plus the running game's own table, saga<n>.json beside it
    *               (what its places, scenes and people look like).
    *               English (en) is the complete set and the fallback for any
    *               key a translation lacks.
    *   game(token) the game's own GUI strings, already translated into every
    *               language the game ships. Prefer these when the game has the
    *               word ("close", "credits", "language").
    *
    * The language follows the game's (its locale id: en, de, pt-br ...),
    * polled by tick so a language change in Options applies at once.
    * Debug tooling (bsa.dev, log lines) is exempt.
    */
   public class Loc
   {
      public static const FALLBACK:String = "en";

      private static var fallback:Object = {};

      /** The current language's table, or null when it's English or has no translation. */
      private static var table:Object;

      private static var _language:String;

      private static var reported:Dictionary = new Dictionary();

      public static function init():void
      {
         fallback = load(FALLBACK) || {};
         table = null;
         _language = FALLBACK;
         reported = new Dictionary();
         tick();
      }

      public static function get language():String
      {
         return _language;
      }

      /** Picks up a change of the game's language. Cheap; called on every navigation poll. */
      public static function tick():void
      {
         var l:Locale = Game.locale;
         var id:String = l && l.id ? l.id.id : null;
         if (!id || id == _language)
            return;
         _language = id;
         table = id == FALLBACK ? null : load(id);
         Log.info("loc: language " + id + (id != FALLBACK && !table ? " (no translation, using " + FALLBACK + ")" : ""));
      }

      /** Whether the mod has a string for key, for keys built from game ids. */
      public static function has(key:String):Boolean
      {
         return (table && table[key] !== undefined) || fallback[key] !== undefined;
      }

      /** The keys of the mod's English strings that start with prefix, without it. */
      public static function keys(prefix:String):Array
      {
         var out:Array = [];
         for (var k:String in fallback)
            if (k.indexOf(prefix) == 0)
               out.push(k.substr(prefix.length));
         return out;
      }

      /**
       * A name from the game, with a raw token ("{ENTITY:juno_survival}"),
       * which the later games show where a string is missing, replaced by
       * the nearest string there is: the id, as a class and as an entity, then the id
       * without its last part ("juno", Juno's class).
       */
      public static function entity(name:String):String
      {
         var raw:Array = name ? name.match(/^\{\w+:(\w+)\}$/) : null;
         var l:Locale = Game.locale;
         if (!raw || !l)
            return name;
         var id:String = raw[1];
         while (id)
         {
            var own:String = l.translate(LocaleCategory.ENTITY, id, true) || l.translate(LocaleCategory.ENTITY, "ent_" + id, true);
            if (own)
               return own;
            var cut:int = id.lastIndexOf("_");
            id = cut > 0 ? id.substr(0, cut) : null;
         }
         return name;
      }

      /** A mod string, with {name} placeholders filled from vars and {key:action} ones with the player's keys. */
      public static function t(key:String, vars:Object = null):String
      {
         var s:* = table ? table[key] : undefined;
         if (s === undefined)
            s = fallback[key];
         if (s === undefined)
         {
            if (!reported[key])
            {
               reported[key] = true;
               Log.error("loc: missing string " + key);
            }
            s = key;
         }
         s = withKeys(String(s));
         return vars ? fill(s, vars) : s;
      }

      /** A string from the game's GUI table; logs and returns the token if the game lacks it. */
      public static function game(token:String):String
      {
         var s:String = gameOrNull(token);
         if (s)
            return s;
         if (!reported["game:" + token])
         {
            reported["game:" + token] = true;
            Log.error("loc: game has no string " + token);
         }
         return token;
      }

      /** A string from the game's GUI table, as plain text, or null when it has none. */
      public static function gameOrNull(token:String):String
      {
         var l:Locale = Game.locale;
         if (!l || !token)
            return null;
         return Text.plain(l.translateGui(token, true)) || null;
      }

      /**
       * Joins the non-empty parts with the list separator ("a, b, c"), or just
       * a space after a part that brings its own punctuation ("Quit? Yes").
       */
      public static function list(parts:Array):String
      {
         var out:String = "";
         for each (var p:* in nonEmpty(parts))
            out += (out ? (/[.!?:\u2026\u3002\uff01\uff1f]$/.test(out) ? " " : t("sep.list")) : "") + p;
         return out;
      }

      /** Joins the non-empty parts with "and" ("a and b"). */
      public static function andList(parts:Array):String
      {
         return nonEmpty(parts).join(t("sep.and"));
      }

      private static function nonEmpty(parts:Array):Array
      {
         return parts.filter(function(p:*, i:int, a:Array):Boolean
         {
            return p != null && String(p) != "";
         });
      }

      /** {key:jump} is the key the player has for that action. */
      private static function withKeys(s:String):String
      {
         return s.indexOf("{key:") < 0 ? s : s.replace(/\{key:(\w+)\}/g, function(m:String, action:String, ... rest):String
         {
            return Keys.key(action);
         });
      }

      private static function fill(s:String, vars:Object):String
      {
         return s.replace(/\{(\w+)\}/g, function(m:String, name:String, ... rest):String
         {
            return name in vars ? String(vars[name]) : m;
         });
      }

      /** The language's mod strings and this game's, as one table, or null when it has neither. */
      private static function load(lang:String):Object
      {
         var ui:Object = loadFile(lang, "ui");
         var saga:Object = loadFile(lang, "saga" + Game.SAGA);
         if (!saga)
            return ui;
         if (!ui)
            return saga;
         for (var k:String in saga)
            ui[k] = saga[k];
         return ui;
      }

      private static function loadFile(lang:String, name:String):Object
      {
         var file:File = File.applicationDirectory.resolvePath("bsa/locale/" + lang + "/" + name + ".json");
         if (!file.exists)
            return null;
         try
         {
            var stream:FileStream = new FileStream();
            stream.open(file, FileMode.READ);
            var text:String = stream.readUTFBytes(stream.bytesAvailable);
            stream.close();
            return JSON.parse(text);
         }
         catch (e:Error)
         {
            Log.error("loc: failed to load " + file.nativePath, e);
         }
         return null;
      }
   }
}
