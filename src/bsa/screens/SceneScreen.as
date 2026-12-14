package bsa.screens
{
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.story.CaravanWatch;
   import game.gui.ButtonWithIndex;
   import bsa.core.Text;
   import flash.utils.Dictionary;
   import game.gui.GuiSpeechBubble;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;
   import engine.core.locale.Localizer;
   import engine.gui.IGuiGpNavButton;
   import engine.landscape.def.LandscapeSpriteDef;
   import engine.landscape.view.ILandscapeView;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.page.ScenePage;
   import game.gui.page.TravelPage;
   import game.gui.IGuiCharacterIconSlot;
   import engine.entity.def.IEntityDef;
   import engine.saga.SagaVar;
   import engine.saga.vars.IVariable;
   import game.gui.travel.GuiTravelTop;

   /**
    * A story scene outside battle and conversation: a town, the camp, or the
    * caravan on the road. The places the scene lets you click (the market
    * tent, the road out) are the first group, then the caravan's status from
    * the travel bar, then the bar's buttons (Camp, Map, Options).
    */
   public class SceneScreen extends Screen
   {
      public function SceneScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "scene";
      }

      override public function get priority():int
      {
         return 1;
      }

      private function get page():ScenePage
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         return layer as ScenePage;
      }

      private function get view():ILandscapeView
      {
         var p:ScenePage = page;
         return p && p.view ? p.view.landscapeView : null;
      }

      private function get top():GuiTravelTop
      {
         var p:ScenePage = page;
         return p ? UiScan.find(p, GuiTravelTop) as GuiTravelTop : null;
      }

      override public function isActive():Boolean
      {
         var p:ScenePage = page;
         // Any story scene, even a cutscene with nothing to choose: it stays quiet.
         return p != null && !Battle.running && p.scene != null;
      }

      /** Speech bubbles already read out. */
      private var bubbles:Dictionary = new Dictionary(true);

      /** Reads what characters say in bubbles over their heads, outside battles (Narrator has those). */
      override public function tick():void
      {
         var p:ScenePage = page;
         if (!p || Battle.board)
            return;
         for (var i:int = 0; i < p.numChildren; i++)
         {
            var b:GuiSpeechBubble = p.getChildAt(i) as GuiSpeechBubble;
            if (!b || bubbles[b] || !b.visible)
               continue;
            bubbles[b] = true;
            var parts:Array = [];
            for each (var tf:TextField in UiScan.texts(b))
               parts.push(Text.clean(tf.text));
            var who:IEntityDef = b._icon && b._icon.visible ? b._icon.character : null;
            var said:String = Loc.list(parts);
            if (said)
               Speech.say(who ? Loc.t("convo.line", {speaker: Text.clean(who.name), text: said}) : said, true);
         }
      }

      override public function get loading():Boolean
      {
         var p:ScenePage = page;
         return p && (!p.scene || !p.scene.ready || p.wiping);
      }

      /**
       * Announced only when there's somewhere to go or someone to talk to;
       * on the road, scenes change often and the status is there to review.
       */
      override public function announces(previous:Screen):Boolean
      {
         var p:ScenePage = page;
         return p != null && (places().length > 0 || talkies(p).length > 0);
      }

      /** A cutscene: nothing to choose until it ends, and nothing said for the keys. */
      override public function get emptyText():String
      {
         return loading ? null : "";
      }

      /**
       * Silent while the scene loads, then announced afresh once it's ready.
       * A town's places are switched on a moment after it's ready (Skogr), so
       * their coming is a new instance too: the scene is announced then, on
       * the first place, rather than on the caravan's status before them.
       */
      override public function get instance():Object
      {
         var p:ScenePage = page;
         if (!p || !p.scene || !p.scene.ready)
            return null;
         return places().length || talkies(p).length ? p.scene : p;
      }

      /** The scene's clickable places, enabled ones only. */
      private function places():Vector.<LandscapeSpriteDef>
      {
         var out:Vector.<LandscapeSpriteDef> = new Vector.<LandscapeSpriteDef>();
         var v:ILandscapeView = view;
         if (!v)
            return out;
         // talk_ sprites are where heroes' Talk icons go (talkies), not places.
         for each (var def:LandscapeSpriteDef in v.clickableDefs)
            if (def && v.isClickableEnabled(def) && def.nameId.indexOf("talk_") != 0)
               out.push(def);
         return out;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return groups.length && groups[0].controls.length ? groups[0].controls[0].id : null;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:ScenePage = page;
         if (!p || !p.scene || !p.scene.ready)
            return groups;
         var where:Group = new Group();
         for each (var def:LandscapeSpriteDef in places())
            where.add(place(p, def));
         for each (var slot:IGuiCharacterIconSlot in talkies(p))
            where.add(talkie(p, slot));
         if (where.controls.length)
            groups.push(where);
         var t:GuiTravelTop = top;
         if (t)
         {
            groups.push(status(t));
            var bar:Group = new Group();
            for each (var b:IGuiGpNavButton in UiScan.buttonsIn(t))
               if (!t._button_morale.contains(DisplayObject(b)))
                  bar.add(Control.fromButton(b));
            if (bar.controls.length)
               groups.push(bar);
         }
         return groups;
      }

      private static function place(p:ScenePage, def:LandscapeSpriteDef):Control
      {
         var c:Control = new Control(def, function():String
         {
            return placeName(def);
         });
         c.activate = function():void
         {
            p.controller.landscapeController.performLandscapeClick(def);
         };
         c.leaves = true;
         return c;
      }

      /** The heroes with something to say: their Talk icons, named talkie_<id>. */
      private static function talkies(p:ScenePage):Vector.<IGuiCharacterIconSlot>
      {
         var out:Vector.<IGuiCharacterIconSlot> = new Vector.<IGuiCharacterIconSlot>();
         var travel:TravelPage = UiScan.find(p, TravelPage) as TravelPage;
         if (!travel)
            return out;
         for (var i:int = 0; i < travel.numChildren; i++)
         {
            var slot:IGuiCharacterIconSlot = travel.getChildAt(i) as IGuiCharacterIconSlot;
            if (slot && slot.character && UiScan.shown(DisplayObject(slot)) && DisplayObject(slot).name.indexOf("talkie_") == 0)
               out.push(slot);
         }
         return out;
      }

      /** Does what clicking the icon does (TravelPageTalkies.talkieClickHandler). */
      private static function talkie(p:ScenePage, slot:IGuiCharacterIconSlot):Control
      {
         var who:IEntityDef = slot.character;
         var c:Control = new Control(slot, function():String
         {
            return Loc.t("scene.talk", {name: Text.clean(who.name)});
         });
         c.activate = function():void
         {
            if (p.wiping || !p.scene || !p.scene.ready)
               return;
            var talk:IVariable = who.vars.fetch(SagaVar.VAR_UNIT_TALK, null);
            if (talk)
               talk.asAny = 0;
            Game.config.saga.triggerTalk(who.id);
         };
         c.leaves = true;
         return c;
      }

      /**
       * The place's name: its tooltip or label when it has one. Most places
       * have their name painted into the scene, so otherwise the game's
       * strings for its id: the CLICK table ("click_market" is MARKET), then
       * shorter endings of the id ("click_strand_marketplace" finds the GUI's
       * "marketplace"). Failing all that, the id's words.
       */
      public static function placeName(def:LandscapeSpriteDef):String
      {
         var l:Locale = Game.locale;
         var s:String;
         if (l && def.tooltip && def.tooltip.text)
            s = Text.plain(l.translateEncodedToken(def.tooltip.text, false));
         if (!s && l && def.label)
            s = Text.plain(l.translate(LocaleCategory.GUI, def.label, true));
         var words:Array = def.nameId.replace(/^click_/, "").split("_");
         for (var i:int = 0; !s && l && i < words.length; i++)
         {
            var rest:String = words.slice(i).join("_");
            s = clickName(l, rest) || Loc.gameOrNull(rest);
         }
         // A shortened id: "hall" for the great hall.
         var id:String = words.join("");
         if (!s && l && id.length >= 4)
         {
            clickName(l, id);
            for (var key:String in clickTokens)
               if (key.length > id.length && key.substr(key.length - id.length) == id)
               {
                  s = clickName(l, key);
                  break;
               }
         }
         return s ? titleCase(s) : words.join(" ");
      }

      private static var clickLocale:Locale;

      /** CLICK tokens by their words run together ("meadhouse" for click_mead_house). */
      private static var clickTokens:Object;

      private static function clickName(l:Locale, id:String):String
      {
         if (l != clickLocale)
         {
            clickLocale = l;
            clickTokens = {};
            var lz:Localizer = l.getLocalizer(LocaleCategory.CLICK);
            if (lz)
               for (var token:String in lz.tokens)
                  clickTokens[token.replace(/^click_/, "").replace(/_/g, "")] = token;
         }
         var found:String = clickTokens[id.replace(/_/g, "")];
         return found ? Text.plain(l.translate(LocaleCategory.CLICK, found, true)) : null;
      }

      /** The scene's labels are in capitals ("MEAD HOUSE"); spoken as "Mead House". */
      private static function titleCase(s:String):String
      {
         if (s != s.toUpperCase())
            return s;
         return s.toLowerCase().replace(/(^|\s)(\S)/g, function(m:String, sp:String, c:String, ... rest):String
         {
            return sp + c.toUpperCase();
         });
      }

      /**
       * The caravan as it stands: the day, supplies and how many days they
       * last (the travel bar's number), renown, people and morale.
       */
      private static function status(t:GuiTravelTop):Group
      {
         var g:Group = new Group(Loc.t("scene.caravan"));
         g.add(Control.text("days", function():String
         {
            return Loc.t("caravan.day", {day: CaravanWatch.day()});
         }));
         for each (var key:String in [SagaVar.VAR_SUPPLIES, SagaVar.VAR_SUPPLY_DAYS, SagaVar.VAR_RENOWN, SagaVar.VAR_NUM_PEASANTS,
               SagaVar.VAR_NUM_FIGHTERS, SagaVar.VAR_NUM_VARL])
            g.add(variable(key));
         var morale:IGuiGpNavButton = UiScan.buttonsIn(t._button_morale)[0];
         var m:Control = Control.text(SagaVar.VAR_MORALE, function():String
         {
            return Loc.list([Loc.t("scene.stat", {name: CaravanWatch.name(SagaVar.VAR_MORALE), value: CaravanWatch.value(SagaVar.VAR_MORALE)}),
               CaravanWatch.moraleName()]);
         });
         if (morale is ButtonWithIndex)
            m.tooltip = function():String
            {
               return Text.plain(ButtonWithIndex(morale).buttonTooltipText);
            };
         g.add(m);
         return g;
      }

      private static function variable(key:String):Control
      {
         return Control.text(key, function():String
         {
            var name:String = key == SagaVar.VAR_SUPPLY_DAYS ? Loc.game("supply_days") : CaravanWatch.name(key);
            return Loc.t("scene.stat", {name: name, value: CaravanWatch.value(key)});
         });
      }

   }
}
