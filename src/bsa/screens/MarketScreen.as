package bsa.screens
{
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.saga_market.GuiSagaMarket;
   import game.gui.pages.saga_market.GuiSagaMarketTabItem;

   /**
    * A town's market. Supplies first: a slider for how many to buy (Left
    * and Right are the game's minus and plus, in steps of one renown),
    * Confirm, and the totals as they'd be after buying. Then the items for
    * sale with their rank and price; Enter asks the game to buy one, which
    * confirms with its description. Close last.
    */
   public class MarketScreen extends Screen
   {
      private static const BUY:Object = {};

      public function MarketScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "market";
      }

      override public function get priority():int
      {
         return 20;
      }

      override public function get title():String
      {
         return Loc.game("marketplace");
      }

      private function get market():GuiSagaMarket
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         var m:GuiSagaMarket = layer ? UiScan.find(layer, GuiSagaMarket) as GuiSagaMarket : null;
         return UiScan.shown(m) ? m : null;
      }

      override public function isActive():Boolean
      {
         return market != null;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return BUY;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var m:GuiSagaMarket = market;
         if (!m)
            return groups;
         var supplies:Group = new Group(Loc.game("supplies"));
         supplies.add(buy(m));
         if (m._button_confirm.visible)
            supplies.add(Control.fromButton(m._button_confirm, function():String
            {
               return Loc.game("confirm");
            }));
         supplies.add(line(m, "$mkt_renown_pfx", m._textTotalRenown));
         supplies.add(line(m, "$mkt_supplies_pfx", m._textTotalSupplies));
         supplies.add(line(m, "$mkt_days_worth_pfx", m._textTotalDays));
         supplies.add(line(m, "$mkt_total_available_pfx", m._textSuppliesAvailable));
         supplies.add(line(m, "$mkt_1_renown_gets_pfx", m._textSuppliesPerRenown));
         groups.push(supplies);
         var items:Group = new Group(Loc.game("items"));
         for each (var tab:GuiSagaMarketTabItem in m._item_tabs.tabs)
            if (tab.itemDef && UiScan.shown(tab))
               items.add(item(tab));
         if (items.controls.length)
            groups.push(items);
         var close:Group = new Group();
         if (m._button_close.visible)
            close.add(Control.close(m._button_close));
         groups.push(close);
         return groups;
      }

      /** How many supplies to buy, and for how much renown. */
      private static function buy(m:GuiSagaMarket):Control
      {
         var c:Control = new Control(BUY, function():String
         {
            return Loc.t("market.buy");
         });
         c.role = Role.SLIDER;
         c.value = function():String
         {
            var add:int = int(m._textSuppliesAdd.text);
            var per:int = Math.max(1, int(m._textSuppliesPerRenown.text));
            return Loc.t("market.amount", {supplies: add, renown: Math.round(add / per)});
         };
         // At either end, the reason replaces the value.
         var refused:String;
         c.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? m._button_minus : m._button_plus;
            refused = null;
            if (b.visible && b.enabled)
               b.press();
            else
               refused = step < 0 ? Loc.t("market.none") : Loc.t("market.no_more");
         };
         c.adjusted = function():String
         {
            return refused || c.value();
         };
         return c;
      }

      /** "Renown: 19", the game's own label and number. */
      private static function line(m:GuiSagaMarket, label:String, value:TextField):Control
      {
         var tf:TextField = m.getChildByName(label) as TextField;
         return Control.text(value, function():String
         {
            return Loc.t("market.line", {label: tf ? Text.clean(tf.text) : "", value: Text.clean(value.text)});
         });
      }

      private static function item(tab:GuiSagaMarketTabItem):Control
      {
         var c:Control = Control.fromButton(tab, function():String
         {
            return Text.plain(tab.itemDef.name);
         });
         c.value = function():String
         {
            return Loc.list([Loc.t("details.item_rank", {rank: tab.itemDef.rank}), Loc.t("market.price", {price: tab.itemDef.price})]);
         };
         c.tooltip = function():String
         {
            return Loc.list([Text.plain(tab.itemDef.description), Text.plain(tab.itemDef.brief)]);
         };
         return c;
      }

      override public function back():Boolean
      {
         var m:GuiSagaMarket = market;
         if (!m || !m._button_close.visible)
            return false;
         m._button_close.press();
         return true;
      }
   }
}
