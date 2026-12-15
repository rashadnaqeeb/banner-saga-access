package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.input.Action;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;
   import engine.entity.def.IEntityDef;
   import engine.entity.def.ILegend;
   import engine.entity.def.Item;
   import engine.stat.def.StatType;
   import flash.display.DisplayObjectContainer;
   import flash.display.MovieClip;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiCharacterStats;
   import game.gui.GuiPgStatDisplay;
   import game.gui.GuiStatButton;
   import game.gui.GuiHeroicTitles;
   import game.gui.GuiHeroicTitleTutorial;
   import game.gui.pages.GuiTitleRankChanger;
   import engine.gui.IGuiGpNavButton;
   import game.gui.GuiChitsGroup;
   import game.gui.pages.GuiPgTalents;
   import engine.talent.Talents;
   import game.gui.pages.GuiPgDetails;
   import game.gui.pages.GuiProvingGrounds;

   /**
    * One hero's page in the Heroes tent, as one list: who they are, kills
    * toward promotion, points to spend, each stat as a slider (Left and
    * Right spend or take back points, Confirm keeps them), then Abilities,
    * the item, Bio, Promote. Page Down and Page Up go to the next and
    * previous hero. Enter on the item lists every item to equip instead.
    */
   public class HeroDetailsScreen extends Screen
   {
      private static const WHO:Object = {};

      private static const KILLS:Object = {};

      private static const POINTS:Object = {};

      private static const ITEM:Object = {};

      private static const TALENTS:Object = {};

      private static const TITLES:Object = {};

      private static const TITLE:Object = {};

      private static const TITLE_RANK:Object = {};

      private static const TITLE_TUTORIAL:Object = {};

      private static const TALENT:Object = {};

      private static const RANKS:Object = {};

      private static const UNEQUIP:Object = {};

      /** Choosing an item for the hero, rather than the page itself. */
      private var picking:Boolean;

      /** Just back from choosing an item. */
      private var returning:Boolean;

      public function HeroDetailsScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return picking ? "hero_items" : "hero";
      }

      override public function get priority():int
      {
         return 21;
      }

      private function get details():GuiPgDetails
      {
         var p:GuiProvingGrounds = HeroesScreen.pg;
         if (!p || !p._details || p.rosterComponent.visible || !UiScan.shown(p._details))
            return null;
         return p._details;
      }

      private function get hero():IEntityDef
      {
         var d:GuiPgDetails = details;
         return d ? d.selectedCharacter : null;
      }

      override public function get subject():IEntityDef
      {
         return hero;
      }

      override public function isActive():Boolean
      {
         if (!details)
            picking = false;
         return hero != null;
      }

      /** Each hero is announced as they come up. */
      override public function get instance():Object
      {
         return picking ? ITEM : talents ? TALENTS : titles ? TITLES : titleTutorial ? TITLE_TUTORIAL : hero;
      }

      /** Games 2 and 3: choosing a heroic title, past rank 11. */
      private function get titles():GuiHeroicTitles
      {
         var d:GuiPgDetails = details;
         return d && UiScan.shown(d.guiHeroicTitles) ? d.guiHeroicTitles : null;
      }

      /** What heroic titles are, shown before the first choice. */
      private function get titleTutorial():GuiHeroicTitleTutorial
      {
         var d:GuiPgDetails = details;
         return d && UiScan.shown(d.guiHeroicTitleTutorial) ? d.guiHeroicTitleTutorial : null;
      }

      /** The talents panel, when a stat's button has opened it. */
      private function get talents():GuiPgTalents
      {
         var d:GuiPgDetails = details;
         var t:GuiPgTalents = d && d._characterStats ? d._characterStats._guiTalents : null;
         return t && t.visible ? t : null;
      }

      override public function get title():String
      {
         if (picking)
            return Loc.game("items");
         if (talents)
            return Loc.t("details.talents");
         if (titles || titleTutorial)
            return Loc.game("heroic_title");
         var who:IEntityDef = hero;
         return who ? HeroesScreen.describe(who) : "";
      }

      override public function get remembersFocus():Boolean
      {
         return picking;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         if (picking)
            return null;
         return talents ? TALENT : titles ? TITLE : titleTutorial ? groups[0].controls[0].id : KILLS;
      }

      /** Coming back from the items goes quietly to the item line, which has just been spoken. */
      override public function announces(previous:Screen):Boolean
      {
         var quiet:Boolean = returning;
         returning = false;
         return !quiet;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var d:GuiPgDetails = details;
         var who:IEntityDef = hero;
         if (!d || !who)
            return groups;
         var t:GuiPgTalents = talents;
         var tt:GuiHeroicTitles = titles;
         var tut:GuiHeroicTitleTutorial = titleTutorial;
         groups.push(picking ? items(who) : t ? talentPage(t, d._characterStats) : tt ? titlePage(tt)
            : tut ? tutorialPage(tut) : page(d, who));
         return groups;
      }

      private function page(d:GuiPgDetails, who:IEntityDef):Group
      {
         var g:Group = new Group();
         g.add(Control.text(WHO, function():String
         {
            return Loc.list([HeroesScreen.describe(who), d._text_title.visible ? Text.clean(d._text_title.text) : null]);
         }));
         // Eternal Arena sets every hero's rank; there are no kills to count.
         if (!Game.eternalArena)
            g.add(Control.text(KILLS, function():String
            {
               var rank:int = int(who.stats.getValue(StatType.RANK));
               var kills:int = int(who.stats.getValue(StatType.KILLS));
               var max:int = who.statRanges.getStatRange(StatType.RANK).max;
               if (rank >= max && rank > 1)
                  return Loc.t("details.kills", {kills: kills});
               return Loc.t("details.kills_to_promote", {kills: kills, needed: Game.config.gameGuiContext.statCosts.getKillsRequiredToPromote(rank)});
            }));
         var stats:GuiCharacterStats = d._characterStats;
         var points:MovieClip = stats.getChildByName("available_points") as MovieClip;
         if (points && points.visible)
            g.add(Control.text(POINTS, function():String
            {
               return Loc.list([field(points, "text"), field(points, "label_points")]);
            }));
         for each (var s:GuiPgStatDisplay in stats._statDisplays)
            if (s.statType)
               g.add(stat(s));
         if (stats.confirm_button.visible)
            g.add(Control.fromButton(stats.confirm_button, function():String
            {
               return Loc.game("confirm");
            }));
         if (stats.cancel_button.visible)
            g.add(Control.fromButton(stats.cancel_button, function():String
            {
               return Loc.game("cancel");
            }));
         if (stats._abilityButton && stats._abilityButton.visible)
            g.add(Control.fromButton(stats._abilityButton, function():String
            {
               return Loc.game("abilities");
            }));
         if (itemShown(d, who))
            g.add(itemLine(who));
         if (d._button$bio && d._button$bio.visible)
            g.add(Control.fromButton(d._button$bio, function():String
            {
               return Loc.t("details.bio");
            }));
         if (UiScan.shown(d._button$heroic_titles))
            g.add(Control.fromButton(d._button$heroic_titles, function():String
            {
               return Loc.game("heroic_title");
            }));
         // The banner itself promotes; its plus button only folds it away.
         if (UiScan.shown(d._promoteBanner))
         {
            var promote:Control = new Control(d._promoteBanner, function():String
            {
               return Loc.game("promote");
            });
            promote.activate = function():void
            {
               d._promoteBanner.doPress(false);
            };
            g.add(promote);
         }
         CONFIG::saga3
         {
            // Eternal Arena: hand back a hero's stat points.
            if (UiScan.shown(d._respecBanner))
            {
               var respec:Control = new Control(d._respecBanner, function():String
               {
                  var shown:Array = [];
                  for each (var tf:TextField in UiScan.texts(d._respecBanner))
                     if (tf.visible && Text.clean(tf.text))
                        shown.push(Text.clean(tf.text));
                  return Loc.list(shown);
               });
               respec.activate = function():void
               {
                  d._respecBanner.doPress(false);
               };
               g.add(respec);
            }
         }
         // Survival: recruit a hero with renown, or give a fallen one a funeral for renown back.
         if (UiScan.shown(d._button_survival_recruit_hero))
            g.add(Control.fromButton(d._button_survival_recruit_hero, function():String
            {
               return Loc.list([Text.clean(Loc.game("survival_recruit_hero")),
                  Loc.t("details.title_cost", {count: Text.clean(d._text_cost_survival_recruit_hero.text)})]);
            }));
         if (UiScan.shown(d._button$survival_funeral_hero))
            g.add(Control.fromButton(d._button$survival_funeral_hero, function():String
            {
               return Loc.list([Text.clean(Loc.game("survival_funeral_hero")),
                  Loc.t("details.funeral_gain", {count: Text.clean(d._text_button$survival_funeral_hero.text)})]);
            }));
         var town:ButtonWithIndex = HeroesScreen.pg.getChildByName("button_town") as ButtonWithIndex;
         if (town && town.visible)
            g.add(Control.fromButton(town, function():String
            {
               return Loc.game("roster");
            }));
         return g;
      }

      private static function field(c:DisplayObjectContainer, name:String):String
      {
         var tf:TextField = c.getChildByName(name) as TextField;
         return tf ? Text.clean(tf.text) : "";
      }

      /** "Armor 7, most 12": Left and Right press the game's minus and plus. */
      private static function stat(s:GuiPgStatDisplay):Control
      {
         var c:Control = new Control(s, function():String
         {
            return statName(s.statType);
         });
         c.role = Role.SLIDER;
         c.value = function():String
         {
            return numbers(s);
         };
         // At either end, the reason replaces the value.
         var refused:String;
         c.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? s._buttonMinus : s._buttonPlus;
            refused = null;
            if (b && b.visible && b.enabled)
               b.press();
            else
               refused = step < 0 ? Loc.t("details.no_less") : Loc.t("details.no_more");
         };
         c.adjusted = function():String
         {
            return refused || c.value();
         };
         // Games 2 and 3: the stat's own button opens its talents.
         if (s._buttonStat && s._buttonStat.visible && Talents.ENABLED)
            c.activate = function():void
            {
               s._buttonStat.press();
            };
         return c;
      }

      /** A stat's talents: which stat, the talent and its ranks, then Close. */
      private function talentPage(t:GuiPgTalents, stats:GuiCharacterStats):Group
      {
         var g:Group = new Group();
         for (var i:int = 0; i < t.numChildren; i++)
         {
            var b:GuiStatButton = t.getChildAt(i) as GuiStatButton;
            if (b && b.statType && b.visible)
               g.add(statTab(b));
         }
         var talent:Control = new Control(TALENT, function():String
         {
            return Loc.list([field(t, "text_name"), shownField(t, "text$talent_locked"), shownField(t, "text_item")]);
         });
         talent.role = Role.SLIDER;
         talent.value = function():String
         {
            var chits:GuiChitsGroup = t.getChildByName("chits") as GuiChitsGroup;
            return chits && chits.visible ? Loc.t("details.talent_of", {number: chits.activeChitIndex + 1, count: chits.numVisibleChits}) : null;
         };
         talent.tooltip = function():String
         {
            return field(t, "text_desc");
         };
         talent.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? t._button_left : t._button_right;
            if (b && b.visible && b.enabled)
               b.press();
         };
         talent.adjusted = function():String
         {
            return Loc.list([field(t, "text_name"), shownField(t, "text$talent_locked"), field(t, "text_desc")]);
         };
         g.add(talent);
         var ranks:Control = new Control(RANKS, function():String
         {
            return Loc.list([Loc.t("details.ranks"), Loc.t("details.points", {count: t._pointsAvailable})]);
         });
         // "Rank 1: 20% to resist 1 armor damage", one line a rank.
         ranks.tooltip = function():String
         {
            var tf:TextField = t.getChildByName("text_ranks") as TextField;
            return tf && tf.visible ? Loc.list(tf.text.split(/[\r\n]+/).map(function(line:String, ... rest):String
            {
               return Text.clean(line);
            })) : null;
         };
         ranks.role = Role.SLIDER;
         ranks.value = function():String
         {
            var n:DisplayObjectContainer = t.getChildByName("numbers") as DisplayObjectContainer;
            return n && n.visible ? Loc.t("details.of", {value: field(n, "numerator"), max: field(n, "denominator").replace("/", "")}) : null;
         };
         var refused:String;
         ranks.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? t._button_minus : t._button_plus;
            refused = null;
            if (b && b.visible && b.enabled)
               b.press();
            else
               refused = step < 0 ? Loc.t("details.no_less") : Loc.t("details.no_more");
         };
         ranks.adjusted = function():String
         {
            return refused || ranks.value();
         };
         g.add(ranks);
         if (stats.confirm_button.visible)
            g.add(Control.fromButton(stats.confirm_button, function():String
            {
               return Loc.game("confirm");
            }));
         if (stats.cancel_button.visible)
            g.add(Control.fromButton(stats.cancel_button, function():String
            {
               return Loc.game("cancel");
            }));
         g.add(Control.fromButton(t._button$close, function():String
         {
            return Loc.game("close");
         }));
         return g;
      }

      /** The titles, one at a time, the rank to buy, and Continue. */
      private function titlePage(tt:GuiHeroicTitles):Group
      {
         var g:Group = new Group();
         var title:Control = new Control(TITLE, function():String
         {
            return field(tt, "titleText");
         });
         title.role = Role.SLIDER;
         title.value = function():String
         {
            var chits:GuiChitsGroup = tt.getChildByName("titlesChits") as GuiChitsGroup;
            return chits && chits.numVisibleChits > 1 ? Loc.t("details.of", {value: chits.activeChitIndex + 1, max: chits.numVisibleChits}) : null;
         };
         title.tooltip = function():String
         {
            return field(tt, "text_desc");
         };
         title.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? tt._button_left : tt._button_right;
            if (b && b.visible)
               b.press();
         };
         title.adjusted = function():String
         {
            return Loc.list([title.label(), title.tooltip()]);
         };
         g.add(title);
         var rc:GuiTitleRankChanger = tt._rankChanger;
         var rank:Control = new Control(TITLE_RANK, function():String
         {
            return Loc.game("rank");
         });
         rank.role = Role.SLIDER;
         rank.value = function():String
         {
            return Loc.list([Loc.t("details.of", {value: field(rc, "curRank"), max: field(rc, "maxRank").replace("/", "")}), cost(tt)]);
         };
         // "Rank 1: +1 Strength", one line a rank.
         rank.tooltip = function():String
         {
            var tf:TextField = tt.getChildByName("text_ranks") as TextField;
            return tf ? Loc.list(tf.text.split(/[\r\n]+/).map(function(line:String, ... rest):String
            {
               return Text.clean(line);
            })) : null;
         };
         var refused:String;
         rank.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? rc.rankDownButton : rc.rankUpButton;
            refused = null;
            if (b && b.visible && b.enabled)
               b.press();
            else
               refused = step < 0 ? Loc.t("details.no_less") : Loc.t("details.no_more");
         };
         rank.adjusted = function():String
         {
            return refused || rank.value();
         };
         g.add(rank);
         if (tt._button$continue.visible)
            g.add(Control.fromButton(tt._button$continue, function():String
            {
               return Loc.game("continue");
            }));
         return g;
      }

      /** "Cost: 50 renown", or what's short, when a rank is being bought. */
      private static function cost(tt:GuiHeroicTitles):String
      {
         var frame:DisplayObjectContainer = tt.getChildByName("renownCostFrame") as DisplayObjectContainer;
         if (!frame || !frame.visible)
            return null;
         var ok:TextField = frame.getChildByName("renownCost") as TextField;
         var fail:TextField = frame.getChildByName("renownCostFail") as TextField;
         if (fail && fail.visible)
            return Loc.t("details.title_cost_short", {count: Text.clean(fail.text)});
         return ok && ok.visible ? Loc.t("details.title_cost", {count: Text.clean(ok.text)}) : null;
      }

      private function tutorialPage(tut:GuiHeroicTitleTutorial):Group
      {
         var g:Group = new Group();
         var lines:Array = [];
         for each (var tf:TextField in UiScan.texts(tut))
            // Its heading is the screen's title.
            if (tf.visible && !(tf.parent is ButtonWithIndex) && Text.clean(tf.text) && Text.clean(tf.text) != title)
               lines.push(Text.clean(tf.text));
         g.add(Control.text(TITLE_TUTORIAL, function():String
         {
            return Loc.list(lines);
         }));
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(tut))
            g.add(Control.fromButton(b));
         return g;
      }

      /** A stat to see the talents of, chosen like a tab. */
      private static function statTab(b:GuiStatButton):Control
      {
         var c:Control = Control.fromButton(b, function():String
         {
            return statName(b.statType);
         });
         c.role = Role.RADIO;
         c.value = null;
         c.selected = function():Boolean
         {
            return !b.toggled;
         };
         return c;
      }

      private static function shownField(c:DisplayObjectContainer, name:String):String
      {
         var tf:TextField = c.getChildByName(name) as TextField;
         return tf && tf.visible ? Text.clean(tf.text) : null;
      }

      /** "7 of 12" from the display's numerator and denominator. */
      private static function numbers(s:GuiPgStatDisplay):String
      {
         var n:DisplayObjectContainer = s.getChildByName("numbers") as DisplayObjectContainer;
         if (!n)
            return "";
         return Loc.t("details.of", {value: field(n, "numerator"), max: field(n, "denominator").replace("/", "")});
      }

      /** The game's stat names are in capitals ("ARMOR BREAK"). */
      public static function statName(t:StatType):String
      {
         var l:Locale = Game.locale;
         var s:String = l ? Text.plain(l.translate(LocaleCategory.STAT, t.name, true)) : "";
         if (!s)
            return t.name;
         return s.toLowerCase().replace(/(^|\s)(\S)/g, function(m:String, sp:String, ch:String, ... rest):String
         {
            return sp + ch.toUpperCase();
         });
      }

      /**
       * The game hides the item slot while a promote banner (or game 3's
       * respec banner) is unfolded over it, but the item can still be changed:
       * only what else hides the slot (promotion, heroic titles) hides it here.
       */
      private static function itemShown(d:GuiPgDetails, who:IEntityDef):Boolean
      {
         if (!d._details_item)
            return false;
         if (d._details_item.visible)
            return true;
         if (UiScan.shown(d._promotion) || UiScan.shown(d.guiHeroicTitles) || UiScan.shown(d.guiHeroicTitleTutorial)
            || !who.isSurvivalPromotable)
            return false;
         var covered:Boolean = d._promoteBanner && d._promoteBanner.extended && d._promoteBanner.bannerVisible;
         CONFIG::saga3
         {
            covered = covered || d._respecBanner && d._respecBanner.extended && d._respecBanner.bannerVisible;
         }
         return covered;
      }

      private function itemLine(who:IEntityDef):Control
      {
         var c:Control = new Control(ITEM, function():String
         {
            return Loc.t("details.item", {item: who.defItem ? itemName(who.defItem) : Loc.t("details.no_item")});
         });
         c.tooltip = function():String
         {
            return who.defItem ? itemText(who.defItem) : null;
         };
         c.activate = function():void
         {
            if (Game.config.saga.caravan.legend.getAllSortedItems(null).length)
               picking = true;
            else
               Speech.say(Loc.t("details.no_items"));
         };
         return c;
      }

      public static function itemName(i:Item):String
      {
         return Text.plain(i.def.name);
      }

      /** Its rank, then the game's description and summary of what it does. */
      public static function itemText(i:Item):String
      {
         return Loc.list([Loc.t("details.item_rank", {rank: i.def.rank}), Text.plain(i.def.description), Text.plain(i.def.brief)]);
      }

      /** Every item: Enter equips it, taking it from whoever has it. */
      private function items(who:IEntityDef):Group
      {
         var g:Group = new Group();
         var legend:ILegend = Game.config.saga.caravan.legend;
         for each (var i:Item in legend.getAllSortedItems(null))
            g.add(itemChoice(who, i));
         if (who.defItem)
         {
            var off:Control = new Control(UNEQUIP, function():String
            {
               return Loc.t("details.unequip");
            });
            off.activate = function():void
            {
               unequip(who);
            };
            g.add(off);
         }
         return g;
      }

      private function itemChoice(who:IEntityDef, i:Item):Control
      {
         var c:Control = new Control(i, function():String
         {
            return itemName(i);
         });
         c.value = function():String
         {
            if (i.owner == who)
               return Loc.t("details.equipped");
            return i.owner ? Loc.t("details.held_by", {name: Text.clean(i.owner.name)}) : null;
         };
         c.tooltip = function():String
         {
            return itemText(i);
         };
         c.activate = function():void
         {
            equip(who, i);
         };
         return c;
      }

      /** As the game's drop on the item slot: refused below the item's rank. */
      private function equip(who:IEntityDef, i:Item):void
      {
         if (i.owner == who)
         {
            donePicking();
            return;
         }
         var rank:int = int(who.stats.getValue(StatType.RANK)) - 1;
         if (rank < i.def.rank)
         {
            Speech.say(Text.plain(Loc.game("item_too_powerful_body").replace("$NAME", who.name).replace("$RANK", String(i.def.rank))
               .replace("$ITEM", i.def.name)));
            return;
         }
         Game.config.saga.caravan.legend.putItemOnEntity(who, i);
         refreshItem(who);
         donePicking();
         Speech.say(Loc.t("details.equipped_now", {item: itemName(i)}));
      }

      private function unequip(who:IEntityDef):void
      {
         var i:Item = who.defItem;
         if (!i)
            return;
         i.owner = null;
         Game.config.saga.caravan.legend.items.addItem(i);
         who.defItem = null;
         refreshItem(who);
         donePicking();
         Speech.say(Loc.t("details.unequipped", {item: itemName(i)}));
      }

      /** Back to the hero's page, on the item line. */
      private function donePicking():void
      {
         picking = false;
         returning = true;
         focusRequest = ITEM;
      }

      /** The game's item slot shows what the hero holds now. */
      private function refreshItem(who:IEntityDef):void
      {
         var d:GuiPgDetails = details;
         if (d && d._details_item)
         {
            d._details_item.entity = null;
            d._details_item.entity = who;
         }
      }

      override public function help():Array
      {
         return picking ? [] : [{name: title, lines: [Loc.t("help.page_hero")]}];
      }

      override public function perform(action:String):Boolean
      {
         var d:GuiPgDetails = details;
         if (!d || picking)
            return false;
         switch (action)
         {
            case Action.PAGE_NEXT:
               if (d.buttonRight && d.buttonRight.visible)
                  d.buttonRight.press();
               return true;
            case Action.PAGE_PREV:
               if (d.buttonLeft && d.buttonLeft.visible)
                  d.buttonLeft.press();
               return true;
         }
         return false;
      }

      override public function back():Boolean
      {
         if (picking)
         {
            donePicking();
            return true;
         }
         var t:GuiPgTalents = talents;
         if (t)
         {
            t._button$close.press();
            return true;
         }
         var tt:GuiHeroicTitles = titles;
         if (tt)
         {
            tt.buttonCancelPressed(null);
            return true;
         }
         var p:GuiProvingGrounds = HeroesScreen.pg;
         if (!p)
            return false;
         p.back();
         return true;
      }
   }
}
