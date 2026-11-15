package bsa.screens
{
   import bsa.ui.Role;
   import bsa.loc.Loc;
   import bsa.core.Text;
   import bsa.core.Log;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import com.adobe.crypto.MD5;
   import engine.heraldry.HeraldryDef;
   import engine.heraldry.HeraldryLoader;
   import engine.resource.ResourceManager;
   import engine.heraldry.HeraldrySystem;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.events.Event;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.GuiSagaHeraldry;
   import game.gui.pages.GuiSagaHeraldryTile;

   /**
    * Heraldry: picking the caravan's banner. The game shows a page of crest
    * tiles with category filters, a backer search box and prev/next paging.
    * Here every crest matching the filter and search is one list (the same
     * query the game runs), and choosing one selects it directly; Confirm
    * then applies it.
    *
    * Crests have no names in the game data: the base ones are named by their
    * symbol, backer crests (Kickstarter designs, findable by searching your
    * backer email, matched by MD5 hash) are read with their colour and
    * categories.
    */
   public class HeraldryScreen extends PanelScreen
   {
      private static const ALL_TAGS:int = 16777215;

      /** The base crests' symbol ids (as in the game's crest files), named in "heraldry.symbol.<id>". */
      private static const SYMBOLS:Array = ["axe", "cat", "dragon", "dredge0", "hound", "serpent", "sheild", "spear",
         "triangles", "yggdrasil"];

      /** Named colours a crest colour is matched to; names in "colour.<key>". */
      private static const COLOURS:Array = [
         ["black", 0x000000], ["white", 0xffffff], ["grey", 0x808080], ["red", 0xcc0000],
         ["dark_red", 0x660000], ["orange", 0xff8800], ["brown", 0x8b5a2b], ["yellow", 0xffee00],
         ["gold", 0xccaa00], ["green", 0x00aa00], ["dark_green", 0x005522], ["teal", 0x009999],
         ["cyan", 0x00ffff], ["light_blue", 0x88ccff], ["blue", 0x0044ff], ["dark_blue", 0x000066],
         ["purple", 0x7700aa], ["pink", 0xff66cc]
      ];

      public function HeraldryScreen(stage:Stage)
      {
         super(stage, GuiSagaHeraldry, "heraldry", null, 20);
      }

      override public function get title():String
      {
         return Loc.game("heraldry");
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var gui:GuiSagaHeraldry = panel as GuiSagaHeraldry;
         var system:HeraldrySystem = gui ? systemOf(gui) : null;
         if (!system)
            return groups;

         var crests:Group = new Group(Loc.t("heraldry.crests"));
         var defs:Vector.<HeraldryDef> = query(gui, system);
         for (var i:int = 0; i < defs.length; i++)
            crests.add(crest(gui, system, defs, i));
         groups.push(crests);

         var filters:Group = new Group(Loc.t("heraldry.categories"));
         for each (var f:ButtonWithIndex in gui.filterButtons)
            if (f.visible)
               filters.add(Control.fromButton(f));
         if (filters.controls.length)
            groups.push(filters);

         var actions:Group = new Group();
         var input:TextField = gui._text_input_search_crests;
         if (input && input.visible)
            actions.add(search(input));
         if (gui._button$confirm.visible)
            actions.add(Control.fromButton(gui._button$confirm));
         if (gui._button_close.visible)
            actions.add(Control.close(gui._button_close));
         groups.push(actions);
         return groups;
      }

      /** Opens in the crest list: on the current banner, else the first crest. */
      override public function initialFocus(groups:Vector.<Group>):Object
      {
         if (!groups.length || !groups[0].controls.length)
            return null;
         for each (var c:Control in groups[0].controls)
            if (c.selected())
               return c.id;
         return groups[0].controls[0].id;
      }

      /** Every loaded tile knows the heraldry system; take it from the first. */
      private static function systemOf(gui:GuiSagaHeraldry):HeraldrySystem
      {
         for (var i:int = 0; i < gui._tilesHolder.numChildren; i++)
         {
            var t:GuiSagaHeraldryTile = gui._tilesHolder.getChildAt(i) as GuiSagaHeraldryTile;
            if (t && t.loader && t.loader.system)
               return t.loader.system;
         }
         return null;
      }

      private static var cacheKey:String;

      private static var cacheDefs:Vector.<HeraldryDef>;

      /** The game's own query (GuiSagaHeraldry.doSearch): search text hash, category tags, unlocks. */
      private static function query(gui:GuiSagaHeraldry, system:HeraldrySystem):Vector.<HeraldryDef>
      {
         var search:RegExp = null;
         var text:String = gui._text_input_search_crests ? gui._text_input_search_crests.text : "";
         if (text)
            search = new RegExp(MD5.hash(text));
         var tags:int = ALL_TAGS;
         for each (var f:ButtonWithIndex in gui.filterButtons)
         {
            if (!f.toggled)
               continue;
            var name:String = f.name.replace(/^button\$/, "");
            if (name != "all")
               tags = int(system.tagsBitByName[name]);
         }
         for each (var exclude:String in HeraldrySystem.platformHeraldryExcludes)
         {
            var bit:uint = uint(system.tagsBitByName[exclude]);
            if (bit)
               tags ^= bit;
         }
         // The query runs every unlock expression over ~700 crests; only
         // rerun it when the search or filter changes.
         var key:String = text + "|" + tags + "|" + system.heraldryDefs.length;
         if (key != cacheKey)
         {
            cacheKey = key;
            cacheDefs = system.getHeraldryDefs(search, tags, gui.context.saga.expression);
         }
         return cacheDefs;
      }

      private function crest(gui:GuiSagaHeraldry, system:HeraldrySystem, defs:Vector.<HeraldryDef>, index:int):Control
      {
         var def:HeraldryDef = defs[index];
         var c:Control = new Control("heraldry:" + def.id, function():String
         {
            return describe(def, system);
         });
         c.role = Role.RADIO;
         // Selected: the crest picked in this visit, else the current banner,
         // so the screen opens on the banner you have.
         c.selected = function():Boolean
         {
            if (gui.selectedLoader)
               return gui.selectedLoader.def == def;
            var current:* = system.selectedHeraldry;
            return current && current.def && current.def.id == def.id;
         };
         c.value = function():String
         {
            var current:* = system.selectedHeraldry;
            return current && current.def && current.def.id == def.id ? Loc.t("heraldry.current") : null;
         };
         c.activate = function():void
         {
            select(gui, system, def);
         };
         return c;
      }

      /** "Dragon, gold, Animals" or "Backer crest, red, Weapons and Animals". */
      private static function describe(def:HeraldryDef, system:HeraldrySystem):String
      {
         var id:String = String(def._crestId || (def.crestDef ? def.crestDef.id : "")).replace(/^.*\//, "").replace(/^crest_/, "");
         var name:String;
         if (SYMBOLS.indexOf(id) >= 0)
            name = Loc.t("heraldry.symbol." + id);
         else if (String(def._crestId).indexOf("backer/") == 0)
            name = Loc.t("heraldry.backer");
         else
            name = Loc.t("heraldry.crest", {id: id});
         // Categories are tag bits, on the crest symbol or else on the
         // heraldry (as HeraldryDef's matching reads them). Their names are
         // the game's filter tokens, which it translates ("animals").
         var bits:uint = def.crestDef && def.crestDef.tags ? uint(def.crestDef.tags) : uint(def.tags);
         var tags:Array = [];
         for each (var tag:String in system.makeTagsArray(bits))
            if (HeraldrySystem.platformHeraldryExcludes.indexOf(tag) < 0)
               tags.push(Loc.gameOrNull(tag) || tag);
         return Loc.list([name, Loc.t("colour." + colourKey(def.crestColor)), Loc.andList(tags)]);
      }

      private static function colourKey(rgb:uint):String
      {
         var best:String = "";
         var bestDist:Number = Number.MAX_VALUE;
         for each (var entry:Array in COLOURS)
         {
            var c:uint = entry[1];
            var dr:Number = ((rgb >> 16) & 255) - ((c >> 16) & 255);
            var dg:Number = ((rgb >> 8) & 255) - ((c >> 8) & 255);
            var db:Number = (rgb & 255) - (c & 255);
            var d:Number = dr * dr * 0.3 + dg * dg * 0.59 + db * db * 0.11;
            if (d < bestDist)
            {
               bestDist = d;
               best = entry[0];
            }
         }
         return best;
      }

      /**
       * Picks a crest the way a tile click does (the tile handler sets the
       * panel's selectedLoader, which enables Confirm), without paging the
       * grid: paging quickly leaks the game's loading counter and stalls
       * every later image load.
       */
      private static function select(gui:GuiSagaHeraldry, system:HeraldrySystem, def:HeraldryDef):void
      {
         var resman:ResourceManager = null;
         for (var i:int = 0; i < gui._tilesHolder.numChildren && !resman; i++)
         {
            var t:GuiSagaHeraldryTile = gui._tilesHolder.getChildAt(i) as GuiSagaHeraldryTile;
            if (t && t.loader)
               resman = t.loader.resman;
         }
         if (!resman)
         {
            Log.error("heraldry: no resource manager");
            return;
         }
         // Select only once the crest is built: the loader fires COMPLETE
         // after each of its two images, and the panel's own handler gives up
         // after the first, leaving Confirm disabled.
         var loader:HeraldryLoader = new HeraldryLoader(resman, def, system);
         var done:Function = function(e:Event = null):void
         {
            if (!loader.heraldry)
               return;
            loader.removeEventListener(Event.COMPLETE, done);
            gui.selectedLoader = loader;
         };
         loader.addEventListener(Event.COMPLETE, done);
         loader.loadHeraldry();
         done();
      }

      /** The search box, labelled with the game's own placeholder ("Search Crests by Backer Email..."). */
      private function search(input:TextField):Control
      {
         var c:Control = new Control(input, function():String
         {
            return Loc.game("search_crests").replace(/(\.|\u2026)+$/, "");
         });
         c.role = Role.EDIT;
         c.value = function():String
         {
            return Text.clean(input.text) || Loc.t("value.blank");
         };
         c.tooltip = function():String
         {
            return Loc.t("edit.help");
         };
         c.activate = function():void
         {
            input.type = TextFieldType.INPUT;
            stage.focus = input;
         };
         return c;
      }
   }
}
