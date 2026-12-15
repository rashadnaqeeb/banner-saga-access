package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.ability.IAbilityDefLevel;
   import engine.battle.ability.def.BattleAbilityDef;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;
   import engine.entity.def.IEntityDef;
   import flash.display.Stage;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiPgAbilityPopup;
   import game.gui.pages.GuiProvingGrounds;

   /**
    * A hero's abilities, which the game shows one at a time: each one as an
    * item, "Impale, Active Ability, Rank 1", with what its ranks do and its
    * description after. Focusing one shows it in the game's window too.
    */
   public class AbilitiesScreen extends Screen
   {
      private static const CHOICE:Object = {};

      /** Whether the choice of a new ability was showing at the last build. */
      private var choosing:Boolean;

      public function AbilitiesScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "abilities";
      }

      override public function get priority():int
      {
         return 23;
      }

      override public function get title():String
      {
         return Loc.game("abilities");
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return groups.length && groups[0].controls.length ? groups[0].controls[0].id : null;
      }

      private function get popup():GuiPgAbilityPopup
      {
         var p:GuiProvingGrounds = HeroesScreen.pg;
         var a:GuiPgAbilityPopup = p ? UiScan.find(p, GuiPgAbilityPopup) as GuiPgAbilityPopup : null;
         return UiScan.shown(a) && a.entity ? a : null;
      }

      override public function isActive():Boolean
      {
         return popup != null;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var a:GuiPgAbilityPopup = popup;
         if (!a)
         {
            choosing = false;
            return groups;
         }
         var g:Group = new Group();
         CONFIG::saga3
         {
            // Game 3: choosing a new ability, one of several, then Confirm.
            // Focus starts on the choice, not where the list left it.
            if (a._abilitySelectControl.visible != choosing)
            {
               choosing = a._abilitySelectControl.visible;
               if (choosing)
                  focusRequest = CHOICE;
            }
            if (choosing)
            {
               g.add(choice(a));
               g.add(Control.fromButton(a._button$confirm, function():String
               {
                  return Loc.game("confirm");
               }));
               g.add(Control.fromButton(a._button$cancel, function():String
               {
                  return Loc.game("cancel");
               }));
               groups.push(g);
               return groups;
            }
         }
         var abl:BattleAbilityDef;
         for each (abl in a.actives)
            g.add(ability(a, abl, true));
         CONFIG::saga3
         {
            // The empty slot after the actives opens the choice.
            if (a.entity.selectAdditionalAbility)
            {
               var slot:ButtonWithIndex = a.getChildByName("button_abl" + a.actives.length) as ButtonWithIndex;
               if (slot)
                  g.add(Control.fromButton(slot, function():String
                  {
                     return Loc.t("abilities.choose");
                  }));
            }
         }
         for each (abl in a.passives)
            g.add(ability(a, abl, false));
         g.add(Control.close(a._buttonClose));
         groups.push(g);
         return groups;
      }

      private function ability(a:GuiPgAbilityPopup, abl:BattleAbilityDef, active:Boolean):Control
      {
         var who:IEntityDef = a.entity;
         var c:Control = new Control(abl, function():String
         {
            // Shown in the game's window as it's read.
            if (focused == abl && a.ability != abl)
               a.ability = abl;
            return Text.plain(abl.name);
         });
         c.role = Role.TEXT;
         c.value = function():String
         {
            if (!active)
               return Loc.game("pg_abl_label_passive");
            var lv:IAbilityDefLevel = who.actives ? who.actives.getAbilityDefLevelById(abl.id) : null;
            var rank:int = lv ? Math.min(lv.level, abl.maxLevel) : 0;
            return Loc.list([Loc.game("pg_abl_label_active"), Text.plain(Loc.game("pg_abl_rank").replace("$RANK", rank))]);
         };
         c.tooltip = function():String
         {
            return Loc.list([active ? text(abl, "_pg_ranks") : null, text(abl, "_pg_desc")]);
         };
         return c;
      }

      CONFIG::saga3
      private function choice(a:GuiPgAbilityPopup):Control
      {
         var c:Control = new Control(CHOICE, function():String
         {
            var abl:BattleAbilityDef = chosen(a);
            return abl ? Text.plain(abl.name) : "";
         });
         c.role = Role.SLIDER;
         c.value = function():String
         {
            return Loc.t("details.of", {value: a._abilitySelectControl.index + 1, max: a.abilitiesToSelect.length});
         };
         c.tooltip = function():String
         {
            var abl:BattleAbilityDef = chosen(a);
            return abl ? Loc.list([text(abl, "_pg_ranks"), text(abl, "_pg_desc")]) : null;
         };
         c.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? a._abilitySelectControl.leftBtn : a._abilitySelectControl.rightBtn;
            if (b && b.visible)
               b.press();
         };
         c.adjusted = function():String
         {
            return Loc.list([c.label(), c.value(), c.tooltip()]);
         };
         return c;
      }

      CONFIG::saga3
      private static function chosen(a:GuiPgAbilityPopup):BattleAbilityDef
      {
         var i:int = a._abilitySelectControl.index;
         return i >= 0 && i < a.abilitiesToSelect.length ? a.abilitiesToSelect[i] : null;
      }

      /** The ability's text; its ranks, one a line in the game, are read as a list. */
      private static function text(abl:BattleAbilityDef, suffix:String):String
      {
         var l:Locale = Game.locale;
         if (!l)
            return "";
         var s:String = l.translate(LocaleCategory.ABILITY, abl.id + suffix, true);
         if (!s)
            return "";
         return Loc.list(abl.makeSubstitutions(s, Game.config.logger).split(/\n\s*\n/).map(function(line:String, ... rest):String
         {
            return Text.plain(line);
         }));
      }

      override public function back():Boolean
      {
         var a:GuiPgAbilityPopup = popup;
         if (!a)
            return false;
         a.deactivateAbilityPopup();
         return true;
      }
   }
}
