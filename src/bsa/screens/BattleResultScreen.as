package bsa.screens
{
   import flash.display.DisplayObject;
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import flash.display.DisplayObjectContainer;
   import game.gui.page.WarResolutionPage;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.battle.fsm.BattleRewardData;
   import engine.entity.def.IEntityDef;
   import engine.entity.def.Item;
   import engine.gui.IGuiGpNavButton;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.battle.GuiMatchResolution;

   /**
    * The page after a battle. The game plays it out as a slow animation, so
    * the mod reads what it's going to show at once; the game's Continue
    * button comes at the end, and is announced then.
    */
   public class BattleResultScreen extends Screen
   {
      /** The page whose Continue button has been announced. */
      private var ready:GuiMatchResolution;

      public function BattleResultScreen(stage:Stage)
      {
         super(stage);
      }

      /** A battle's results, on the battle's page, or a war's, on a page of its own. */
      private static function get page():DisplayObjectContainer
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(Game.wrapper.stage);
         return layer is WarResolutionPage ? layer : Battle.page;
      }

      private static function get gui():GuiMatchResolution
      {
         var p:DisplayObjectContainer = page;
         var g:GuiMatchResolution = p ? UiScan.find(p, GuiMatchResolution) : null;
         return g && g.victoryOrDefeatMovieClip && g.listener ? g : null;
      }

      override public function get key():String
      {
         return "battle_result";
      }

      override public function get title():String
      {
         return "";
      }

      override public function get priority():int
      {
         return 15;
      }

      override public function get instance():Object
      {
         return gui;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function get spaceActivates():Boolean
      {
         return true;
      }

      /** The last blow is still being told. */
      override public function get queues():Boolean
      {
         return true;
      }

      override public function isActive():Boolean
      {
         return gui != null && UiScan.activeLayer(stage) == page;
      }

      override public function tick():void
      {
         var g:GuiMatchResolution = gui;
         if (!g || !g.finished || g == ready || !isActive())
            return;
         ready = g;
         if (Game.eternalArena)
         {
            Speech.say(Loc.list(tally(g)), true);
            return;
         }
         if (focused == "result_all" || focused == "result_continue")
            focusRequest = "result_continue";
         else
            Speech.say(Loc.t("battle.continue"), true);
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return "result_all";
      }

      override public function build():Vector.<Group>
      {
         var group:Group = new Group();
         var g:GuiMatchResolution = gui;
         if (g)
         {
            group.add(Control.text("result_all", function():String
            {
               return gui ? Loc.list(summary(gui)) : "";
            }));
            for each (var b:IGuiGpNavButton in UiScan.buttonsIn(g))
            {
               // The found item's icon; the item is already in the summary.
               var shape:DisplayObject = b as DisplayObject;
               if (shape && shape.parent && shape.parent.name == "items")
                  continue;
               var c:Control = Control.fromButton(b);
               if (b == g._button$continue || shape && (shape.name == "button_survival$continue" || shape.name == "button_survival$mr_gameover_cap"))
                  c.id = "result_continue";
               group.add(c);
            }
         }
         var groups:Vector.<Group> = new Vector.<Group>();
         groups.push(group);
         return groups;
      }

      private static function text(id:String, line:String):Control
      {
         return Control.text(id, function():String
         {
            return line;
         });
      }

      private static function summary(g:GuiMatchResolution):Array
      {
         var out:Array = [];
         for each (var tf:TextField in fields(g))
            out.push(Text.clean(tf.text));
         if (Game.eternalArena)
            return out.concat(tally(g));
         var r:BattleRewardData = g.battleRewardData;
         if (r && r.total_renown)
            out.push(Loc.t("result.renown", {count: r.total_renown}));
         if (r)
            for each (var id:String in r.items)
            {
               var item:Item = Game.config.saga.caravan.legend.items.getItem(id);
               if (item)
                  out.push(Loc.t("result.item", {name: Text.plain(item.def.name), text: Text.plain(item.def.description)}));
            }
         var promoted:Array = names(g.unitsReadyToPromote);
         if (promoted.length)
            out.push(Loc.t("result.promotion", {names: Loc.andList(promoted)}));
         var injured:Array = names(g.unitsInjured);
         if (injured.length)
            out.push(Loc.t("result.injured", {names: Loc.andList(injured)}));
         if (g._guiWarOutcome && g._guiWarOutcome.visible)
            for each (tf in UiScan.texts(g._guiWarOutcome))
               out.push(Text.clean(tf.text));
         return out;
      }

      /** The arena's score instead of renown: "Total Score: 42,730", then what made it. Filled in as the screen settles. */
      private static function tally(g:GuiMatchResolution):Array
      {
         var out:Array = [];
         var holder:DisplayObjectContainer = g.getChildByName("ea_tally") as DisplayObjectContainer;
         if (!holder || !holder.visible)
            return out;
         for (var i:int = 0; i < holder.numChildren; i++)
         {
            var row:DisplayObjectContainer = holder.getChildAt(i) as DisplayObjectContainer;
            var label:TextField = row && row.visible ? row.getChildByName("text") as TextField : null;
            var score:TextField = row ? row.getChildByName("score") as TextField : null;
            if (label && score && label.text)
               out.push(Text.clean(label.text + " " + score.text));
         }
         return out;
      }

      /** The heading ("VICTORY") before its line, which the game lays out below it. */
      private static function fields(g:GuiMatchResolution):Vector.<TextField>
      {
         return UiScan.texts(g.victoryOrDefeatMovieClip).sort(function(a:TextField, b:TextField):Number
         {
            return a.text.length - b.text.length;
         });
      }

      private static function names(ids:Vector.<String>):Array
      {
         var out:Array = [];
         for each (var id:String in ids)
         {
            var d:IEntityDef = Game.config.saga.caravan.legend.roster.getEntityDefById(id);
            if (d)
               out.push(Text.plain(d.name));
         }
         return out;
      }
   }
}
