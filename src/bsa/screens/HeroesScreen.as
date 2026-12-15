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
   import engine.entity.def.IEntityDef;
   import engine.entity.def.IEntityListDef;
   import engine.entity.def.ILegend;
   import engine.entity.def.IPartyDef;
   import engine.saga.Saga;
   import engine.stat.def.StatType;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiCharacterIconSlots;
   import game.gui.GuiRoster;
   import game.gui.GuiRosterEvent;
   import game.gui.IGuiCharacterIconSlot;
   import game.gui.page.HeroesPage;
   import game.gui.page.AssembleHeroesPage;
   import flash.display.MovieClip;
   import game.gui.pages.GuiProvingGrounds;

   /**
    * The Heroes tent: the battle party in turn order, then the heroes not in it.
    * Enter opens a hero's details (HeroDetailsScreen). Space adds a hero to
    * the end of the party or takes them out, Delete takes a party member
    * out, and Shift+Up / Shift+Down move a party member earlier or later in
    * the turn order. The game's paging of the roster is left out.
    */
   public class HeroesScreen extends Screen
   {
      private static const BACK:Object = {};

      /** The reorder keys are taught the first time the tent or the pre-battle party opens in a play session. */
      private static var taught:Boolean;

      public function HeroesScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "heroes";
      }

      override public function get priority():int
      {
         return 20;
      }

      override public function get title():String
      {
         return Loc.game("heroes");
      }

      /** Opens on the first of the party. */
      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return groups.length && groups[0].controls.length ? groups[0].controls[0].id : null;
      }

      public static function get pg():GuiProvingGrounds
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(Game.wrapper.stage);
         // The Heroes tent, and the same screen before a battle.
         if (!(layer is HeroesPage || layer is AssembleHeroesPage))
            return null;
         var p:GuiProvingGrounds = UiScan.find(layer, GuiProvingGrounds) as GuiProvingGrounds;
         return UiScan.shown(p) ? p : null;
      }

      private static function get roster():GuiRoster
      {
         var p:GuiProvingGrounds = pg;
         return p && p.rosterComponent && p.rosterComponent.visible ? p.rosterComponent : null;
      }

      private static function get legend():ILegend
      {
         return Game.config && Game.config.saga && Game.config.saga.caravan ? Game.config.saga.caravan.legend : null;
      }

      /** After the screen's announcement, as ticks follow the navigator. */
      override public function tick():void
      {
         if (taught || !isActive())
            return;
         taught = true;
         Speech.say(Loc.t("heroes.reorder_hint"), true);
      }

      override public function isActive():Boolean
      {
         return roster != null && legend != null;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var r:GuiRoster = roster;
         var l:ILegend = legend;
         if (!r || !l)
            return groups;
         var party:Group = new Group(Loc.game("party"));
         var row:GuiCharacterIconSlots = r.partyRow;
         for (var i:int = 0; i < row.numSlots; i++)
            party.add(partySlot(r, row.getGuiCharacterIconSlot(i), i));
         groups.push(party);
         var all:Group = new Group(Loc.game("roster"));
         for each (var who:IEntityDef in benched(l))
            all.add(rosterHero(r, who));
         groups.push(all);
         var bar:Group = new Group();
         var p:GuiProvingGrounds = pg;
         // Eternal Arena has no renown.
         if (p.renown && UiScan.shown(p.renown))
            bar.add(Control.text(p.renown, function():String
            {
               return Loc.t("scene.stat", {name: Loc.game("renown"), value: Text.clean(UiScan.label(p.renown))});
            }));
         var panel:MovieClip = p.getChildByName("readyPanel") as MovieClip;
         if (panel && UiScan.shown(panel))
            for each (var ready:ButtonWithIndex in UiScan.buttonsIn(panel))
               bar.add(Control.fromButton(ready));
         var options:ButtonWithIndex = p.getChildByName("button_options") as ButtonWithIndex;
         if (options && UiScan.shown(options))
            bar.add(Control.fromButton(options, function():String
            {
               return Loc.game("options");
            }));
         var town:ButtonWithIndex = p.getChildByName("button_town") as ButtonWithIndex;
         if (town && UiScan.shown(town))
         {
            var back:Control = Control.fromButton(town, function():String
            {
               return Loc.game("exit");
            });
            back.id = BACK;
            bar.add(back);
         }
         groups.push(bar);
         return groups;
      }

      /** The heroes who could fight but aren't in the party, in roster order. */
      private static function benched(l:ILegend):Vector.<IEntityDef>
      {
         var out:Vector.<IEntityDef> = new Vector.<IEntityDef>();
         var list:IEntityListDef = l.roster;
         for (var n:int = 0; n < list.numEntityDefs; n++)
         {
            var who:IEntityDef = list.getEntityDef(n);
            if (who && who.combatant && !l.party.hasMemberId(who.id))
               out.push(who);
         }
         return out;
      }

      /** "Gunnulf, Rank 1 Warhawk", and injured if so. */
      public static function describe(who:IEntityDef):String
      {
         var rank:int = int(who.stats.getValue(StatType.RANK)) - 1;
         return Loc.list([Text.clean(who.name),
            Loc.t("heroes.rank", {rank: Loc.game("rank"), number: rank, cls: Text.clean(Loc.entity(who.entityClass.name))}),
            who.isInjured ? Loc.t("heroes.injured") : null, who.isInjured ? injury(who) : null,
            survivalState(who)]);
      }

      /** Survival: a fallen hero, or one still to be recruited with renown. */
      private static function survivalState(who:IEntityDef):String
      {
         var saga:Saga = Game.config.saga;
         if (!saga || !saga.isSurvival)
            return null;
         if (who.isSurvivalDead)
            return Loc.t("heroes.fallen");
         return who.isSurvivalRecruitable ? Text.clean(Loc.gameOrNull("survival_recruitable")) : null;
      }

      /** The game's own injury tooltip: "-2 Strength in battle. Rest in camp to heal." */
      private static function injury(who:IEntityDef):String
      {
         var text:String = Loc.gameOrNull("injury_tooltip");
         return text ? Text.clean(text.replace("$INJURY", String(-int(who.stats.getValue(StatType.INJURY))))) : null;
      }

      private function partySlot(r:GuiRoster, slot:IGuiCharacterIconSlot, index:int):Control
      {
         var c:Control = new Control(slot, function():String
         {
            var who:IEntityDef = slot.character;
            return Loc.t("heroes.slot", {number: index + 1, hero: who ? describe(who) : Loc.t("heroes.empty")});
         });
         c.role = Role.TEXT;
         c.activate = function():void
         {
            if (slot.character)
               slot.press();
         };
         c.remove = function():void
         {
            take(r, slot.character);
         };
         return c;
      }

      private function rosterHero(r:GuiRoster, who:IEntityDef):Control
      {
         var c:Control = new Control(who, function():String
         {
            return describe(who);
         });
         c.role = Role.TEXT;
         c.activate = function():void
         {
            details(r, who);
         };
         return c;
      }

      /** Opens a hero's details as clicking their icon does. */
      private static function details(r:GuiRoster, who:IEntityDef):void
      {
         var slot:IGuiCharacterIconSlot = shownSlot(r, who);
         if (slot)
            slot.press();
         else
            r.dispatchEvent(new GuiRosterEvent(GuiRosterEvent.DISPLAY_CHARACTER_DETAILS, who, null));
      }

      /** The hero's icon in the roster rows, when the game shows it. */
      private static function shownSlot(r:GuiRoster, who:IEntityDef):IGuiCharacterIconSlot
      {
         for (var row:int = 0; ; row++)
         {
            var icons:GuiCharacterIconSlots = r.getRosterRow(row);
            if (!icons)
               return null;
            if (!icons.visible)
               continue;
            for (var i:int = 0; i < icons.numSlots; i++)
            {
               var s:IGuiCharacterIconSlot = icons.getGuiCharacterIconSlot(i);
               if (s && s.character == who && s.movieClip.visible)
                  return s;
            }
         }
         return null;
      }

      override public function help():Array
      {
         if (!focusedHero)
            return [];
         return [{name: title, lines: [Loc.t("help.party_toggle"), Loc.t("help.party_move")]}];
      }

      override public function perform(action:String):Boolean
      {
         var r:GuiRoster = roster;
         if (!r)
            return false;
         var who:IEntityDef = focusedHero;
         switch (action)
         {
            case Action.SPACE:
               if (!who)
                  return false;
               if (legend.party.hasMemberId(who.id))
                  take(r, who);
               else
                  add(r, who);
               return true;
            case Action.MOVE_UP:
            case Action.MOVE_DOWN:
               return reorder(r, who, action == Action.MOVE_UP ? -1 : 1);
         }
         return false;
      }

      override public function get subject():IEntityDef
      {
         return focusedHero;
      }

      /** The hero focused, in either list. */
      private function get focusedHero():IEntityDef
      {
         if (focused is IEntityDef)
            return IEntityDef(focused);
         var slot:IGuiCharacterIconSlot = focused as IGuiCharacterIconSlot;
         return slot ? slot.character : null;
      }

      /** Adds a hero to the end of the party, within its size and class limits. */
      private function add(r:GuiRoster, who:IEntityDef):void
      {
         var party:IPartyDef = legend.party;
         if (party.numMembers >= r.partyRow.numSlots)
         {
            Speech.say(Loc.t("heroes.party_full"));
            return;
         }
         var tag:String = who.entityClass.partyTagDisplay;
         var limit:int = who.entityClass.getPartyTagLimit(legend.roster.classes.meta);
         var same:int = 0;
         for (var i:int = 0; i < party.numMembers; i++)
            if (party.getMember(i).entityClass.partyTagDisplay == tag)
               same++;
         if (same >= limit)
         {
            Speech.say(Loc.t("heroes.class_full", {count: limit, cls: tag}));
            return;
         }
         // Added from the roster, they leave it: focus goes on to the next
         // hero there, read after the news.
         var next:IEntityDef = focused == who ? neighbour(who) : null;
         if (!r.addPartyCharacter(who, null))
            return;
         Speech.say(Loc.t("heroes.added", {name: Text.clean(who.name), number: party.getMemberIndex(who.id) + 1}));
         if (next)
            focusRequest = next;
      }

      /** The hero after this one in the roster list, else the one before. */
      private function neighbour(who:IEntityDef):IEntityDef
      {
         var list:Vector.<IEntityDef> = benched(legend);
         var at:int = list.indexOf(who);
         if (at < 0 || list.length < 2)
            return null;
         return list[at + 1 < list.length ? at + 1 : at - 1];
      }

      /** Takes a hero out of the party; the game says when one is required. */
      private function take(r:GuiRoster, who:IEntityDef):void
      {
         if (!who || !legend.party.hasMemberId(who.id))
            return;
         if (r.removePartyCharacter(who))
            Speech.say(Loc.t("heroes.removed", {name: Text.clean(who.name)}));
      }

      /** Swaps a party member with the one before or after them, following them with focus. */
      private function reorder(r:GuiRoster, who:IEntityDef, step:int):Boolean
      {
         var party:IPartyDef = legend.party;
         if (!who || !(focused is IGuiCharacterIconSlot) || !party.hasMemberId(who.id))
            return false;
         var at:int = party.getMemberIndex(who.id);
         var to:int = at + step;
         if (to < 0 || to >= party.numMembers)
         {
            Speech.say(Loc.t(step < 0 ? "heroes.first" : "heroes.last"));
            return true;
         }
         if (!r.addPartyCharacter(who, party.getMember(to)))
            return true;
         focusRequest = r.partyRow.getGuiCharacterIconSlot(to);
         focusQuietly = true;
         Speech.say(Loc.t("heroes.moved", {name: Text.clean(who.name), number: to + 1}));
         return true;
      }

      override public function back():Boolean
      {
         var p:GuiProvingGrounds = pg;
         if (!p)
            return false;
         p.back();
         return true;
      }
   }
}
