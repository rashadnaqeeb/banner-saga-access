package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Log;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;
   import engine.landscape.def.LandscapeSpriteDef;
   import engine.landscape.def.LandscapeSplineDef;
   import engine.landscape.view.ILandscapeView;
   import engine.saga.Saga;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import game.gui.page.MapCampPage;
   import game.gui.pages.GuiMapInfo;
   import game.gui.ButtonWithIndex;
   import game.gui.travel.GuiMapCamp;

   /**
    * The world map, which is there for its lore: every location opens a
    * title and description (MapInfoScreen). One list: where the caravan is,
    * then the locations nearest first, each with its direction and distance
    * from the caravan.
    */
   public class MapScreen extends Screen
   {
      /** Map units to a spoken distance step. */
      private static const STEP:Number = 100;

      private static const CARAVAN:Object = {};

      public function MapScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "map";
      }

      override public function get priority():int
      {
         return 3;
      }

      override public function get title():String
      {
         return Loc.game("map");
      }

      private function get page():MapCampPage
      {
         return UiScan.activeLayer(stage) as MapCampPage;
      }

      override public function isActive():Boolean
      {
         var p:MapCampPage = page;
         return p != null && p.scene && !UiScan.shown(UiScan.find(p, GuiMapInfo));
      }

      /** Quiet while the map loads, then announced once it's ready. */
      override public function get instance():Object
      {
         var p:MapCampPage = page;
         return p && p.scene && p.scene.ready ? p.scene : null;
      }

      override public function get loading():Boolean
      {
         var p:MapCampPage = page;
         return !p || !p.scene || !p.scene.ready;
      }

      override public function announces(previous:Screen):Boolean
      {
         return !loading;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return CARAVAN;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:MapCampPage = page;
         if (!p || !p.view || !p.view.landscapeView || !p.scene.ready)
            return groups;
         var v:ILandscapeView = p.view.landscapeView;
         var here:Point = caravanPoint(p);
         var found:Array = [];
         for each (var def:LandscapeSpriteDef in v.clickableDefs)
            if (def && v.isClickableEnabled(def))
               found.push({def: def, at: center(def)});
         for each (var f:Object in found)
         {
            f.d = here ? Point.distance(here, f.at) : 0;
            f.name = name(f.def);
         }
         // Nearest first; alphabetical if the caravan isn't on the map.
         if (here)
            found.sortOn("d", Array.NUMERIC);
         else
            found.sortOn("name", Array.CASEINSENSITIVE);
         var g:Group = new Group();
         if (here && found.length)
         {
            var nearest:Object = found[0];
            g.add(Control.text(CARAVAN, function():String
            {
               return Loc.t("map.caravan", {place: name(nearest.def)});
            }));
         }
         for each (var item:Object in found)
            g.add(location(p, item, here));
         var exit:ButtonWithIndex = exitButton;
         if (exit)
            g.add(Control.fromButton(exit, function():String
            {
               return Loc.game("exit");
            }));
         groups.push(g);
         return groups;
      }

      /**
       * Back to travel or the camp. The game hides the button once it takes
       * the keyboard for a gamepad (and presses it hidden for the gamepad's
       * Back), so it counts whenever the map allows leaving.
       */
      private function get exitButton():ButtonWithIndex
      {
         var p:MapCampPage = page;
         var gui:GuiMapCamp = p ? UiScan.find(p, GuiMapCamp) as GuiMapCamp : null;
         return gui && gui._buttonExit && gui.guiMapCampEnabled && UiScan.shown(gui) ? gui._buttonExit : null;
      }

      override public function back():Boolean
      {
         var exit:ButtonWithIndex = exitButton;
         if (!exit || !exit.enabled)
            return false;
         exit.press();
         return true;
      }

      private static function location(p:MapCampPage, item:Object, here:Point):Control
      {
         var def:LandscapeSpriteDef = item.def;
         var c:Control = new Control(def, function():String
         {
            return name(def);
         });
         if (here)
            c.value = function():String
            {
               return way(here, item.at);
            };
         c.activate = function():void
         {
            p.controller.landscapeController.performLandscapeClick(def);
         };
         return c;
      }

      /** "north-east, 12", in steps of the map; "here" when close. */
      private static function way(from:Point, to:Point):String
      {
         var dx:Number = to.x - from.x;
         var dy:Number = to.y - from.y;
         var steps:int = Math.round(Math.sqrt(dx * dx + dy * dy) / STEP);
         if (steps < 1)
            return Loc.t("map.here");
         // Screen y grows downward: north is up.
         var angle:Number = Math.atan2(-dy, dx) * 180 / Math.PI;
         var octant:int = (Math.round(angle / 45) + 8) % 8;
         var dir:String = Loc.t("map.dir" + octant);
         return Loc.t("map.away", {direction: dir, count: steps});
      }

      /** The location's name from the lore table, as the game's info window shows it. */
      private static function name(def:LandscapeSpriteDef):String
      {
         var l:Locale = Game.locale;
         var id:String = def.nameId.replace(/^click_/, "");
         var s:String = l ? Text.plain(l.translate(LocaleCategory.LORE, id + "_name", true)) : "";
         return s || SceneScreen.placeName(def);
      }

      private static function center(def:LandscapeSpriteDef):Point
      {
         var r:Rectangle = def.getScaledRect_p();
         var off:Point = def.layer ? def.layer.offset : new Point();
         return new Point(r.x + r.width / 2 + off.x, r.y + r.height / 2 + off.y);
      }

      /** Where the caravan's marker is, in the same space as the locations. */
      private static function caravanPoint(p:MapCampPage):Point
      {
         var saga:Saga = Game.config ? Game.config.saga : null;
         if (!saga || !saga.caravan || !p.scene || !p.scene._def)
            return null;
         var spline:LandscapeSplineDef = p.scene._def.landscape.getSplineDef(saga.caravan.map_spline_id);
         if (!spline)
            return null;
         var pt:Point = new Point();
         try
         {
            Saga.getMapSplinePoint(saga, pt, p.scene._def);
         }
         catch (e:Error)
         {
            Log.error("map: no caravan point", e);
            return null;
         }
         if (spline.layer)
            pt = pt.add(spline.layer.offset);
         return pt;
      }
   }
}
