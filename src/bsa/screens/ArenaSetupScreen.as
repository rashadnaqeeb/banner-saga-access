package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.entity.def.IEntityDef;
   import engine.gui.IGuiGpNavButton;
   import engine.saga.ea.EternalArenaArrangement;
   import engine.saga.ea.EternalArenaOptionGroupTypes;
   import engine.saga.ea.EternalArenaRoster;
   import engine.saga.SagaBucket;
   import flash.display.Stage;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.GuiSagaEternalArenaSetup;
   import game.gui.pages.GuiSagaEternalArenaSetup_OptionGroup;
   import game.gui.pages.GuiSagaEternalArenaSetup_OptionSelector;
   import game.gui.pages.GuiSagaEternalArenaSetup_TabGroup;
   import game.gui.pages.GuiSagaEternalArenaSetup_save;

   /**
    * Setting up an Eternal Arena battle (Banner Saga 3), or viewing the weekly
    * challenge, which can't be changed. The page's three tabs (board, rules,
    * combatants) are radio buttons; each option of the tab shown is a slider
    * whose description is the game's own; then what the arena comes to: its
    * name and summary, and on the combatants tab who fights. Save asks for a
    * name in a panel of its own.
    */
   public class ArenaSetupScreen extends PanelScreen
   {
      private static const TABS:Array = [EternalArenaOptionGroupTypes.BOARD, EternalArenaOptionGroupTypes.RULES, EternalArenaOptionGroupTypes.COMBATANTS];

      private static const INFO:Object = {};

      private static const HEROES:Object = {};

      private static const ENEMIES:Object = {};

      private static const NAME:Object = {};

      public function ArenaSetupScreen(stage:Stage)
      {
         super(stage, GuiSagaEternalArenaSetup, "arena_setup", "$ea_title_arena_setup");
      }

      private function get gui():GuiSagaEternalArenaSetup
      {
         return panel as GuiSagaEternalArenaSetup;
      }

      private function get saving():GuiSagaEternalArenaSetup_save
      {
         var p:GuiSagaEternalArenaSetup = gui;
         var s:GuiSagaEternalArenaSetup_save = p ? p.getChildByName("save") as GuiSagaEternalArenaSetup_save : null;
         return s && UiScan.shown(s) ? s : null;
      }

      override public function get key():String
      {
         return saving ? "arena_save" : "arena_setup";
      }

      /** Announced again on each tab, and on the save panel. */
      override public function get instance():Object
      {
         var p:GuiSagaEternalArenaSetup = gui;
         if (!p)
            return null;
         return saving || p._optionGroup.type;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:GuiSagaEternalArenaSetup = gui;
         if (!p)
            return groups;
         var s:GuiSagaEternalArenaSetup_save = saving;
         if (s)
         {
            groups.push(save(s));
            return groups;
         }
         groups.push(tabs(p._tabGroup, p._optionGroup));
         groups.push(options(p._optionGroup));
         groups.push(info(p));
         var g:Group = new Group();
         add(g, p._button_$ea_arena_play);
         add(g, p._button_$ea_arena_save);
         if (p._buttonClose.visible)
            g.add(Control.close(p._buttonClose));
         groups.push(g);
         return groups;
      }

      private function tabs(t:GuiSagaEternalArenaSetup_TabGroup, o:GuiSagaEternalArenaSetup_OptionGroup):Group
      {
         var g:Group = new Group();
         var buttons:Array = [t._btn_tab_board, t._btn_tab_rules, t._btn_tab_combatants];
         for (var i:int = 0; i < TABS.length; i++)
            g.add(tab(buttons[i], TABS[i], o));
         return g;
      }

      private static function tab(b:ButtonWithIndex, type:String, o:GuiSagaEternalArenaSetup_OptionGroup):Control
      {
         var c:Control = Control.fromButton(b, function():String
         {
            return Loc.t("arena.tab_" + type);
         });
         c.role = Role.RADIO;
         c.value = null;
         c.selected = function():Boolean
         {
            return o.type == type;
         };
         c.tooltip = null;
         return c;
      }

      private function options(o:GuiSagaEternalArenaSetup_OptionGroup):Group
      {
         var g:Group = new Group();
         for each (var s:GuiSagaEternalArenaSetup_OptionSelector in o._optionSelectors)
            if (s.visible && s.nameId)
               g.add(option(s));
         add(g, o._button_randomize);
         return g;
      }

      /** "Arena: Boersgard Gate, 18 of 19"; Left and Right press the arrows. */
      private static function option(s:GuiSagaEternalArenaSetup_OptionSelector):Control
      {
         var c:Control = new Control(s, function():String
         {
            return read(s, "text_type");
         });
         c.role = Role.SLIDER;
         c.value = function():String
         {
            return Loc.list([read(s, "text_selection"), Loc.t("details.of", {value: read(s, "text_index"), max: read(s, "text_count")})]);
         };
         // Some choices have no description, and the game's lookup gives the raw token.
         c.tooltip = function():String
         {
            var d:String = Text.plain(s.localizedDescription);
            return d && d.charAt(0) != "{" ? d : null;
         };
         c.enabled = function():Boolean
         {
            return s.next.visible;
         };
         c.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = step < 0 ? s.prev : s.next;
            if (b.visible)
               b.press();
         };
         return c;
      }

      private function info(p:GuiSagaEternalArenaSetup):Group
      {
         var g:Group = new Group();
         g.add(Control.text(INFO, function():String
         {
            return Loc.list([Text.clean(p._infoPanelOptions._text_title.text), Text.clean(p._infoPanelOptions._text_description.text)]);
         }));
         if (p._optionGroup.type == EternalArenaOptionGroupTypes.COMBATANTS)
         {
            var arr:EternalArenaArrangement = p._optionGroup.arrangement;
            g.add(Control.text(HEROES, function():String
            {
               var r:EternalArenaRoster = p.ea.def.getRosterById(arr.getValue(EternalArenaOptionGroupTypes.COMBATANTS, "roster"));
               return Loc.list([Loc.game("ea_player_roster"), names(r ? r.units : null)]);
            }));
            g.add(Control.text(ENEMIES, function():String
            {
               var b:SagaBucket = p.ea.def.buckets.getSagaBucket(arr.getValue(EternalArenaOptionGroupTypes.COMBATANTS, "enemies"));
               return Loc.list([Loc.game("ea_enemies"), names(b ? b.ids : null)]);
            }));
         }
         return g;
      }

      /** The cast's names for unit ids, in the game's order. */
      private static function names(ids:*):String
      {
         var out:Array = [];
         if (ids)
            for each (var id:String in ids)
            {
               var def:IEntityDef = Game.config.saga.def.cast.getEntityDefById(id);
               out.push(def ? Text.plain(def.name) : id);
            }
         return Loc.list(out);
      }

      private function save(s:GuiSagaEternalArenaSetup_save):Group
      {
         var g:Group = new Group();
         var input:TextField = s._input;
         var c:Control = new Control(NAME, function():String
         {
            return Loc.t("arena.name");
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
         g.add(c);
         add(g, s._button_$save);
         add(g, s._button_$cancel);
         return g;
      }

      private static function add(g:Group, b:ButtonWithIndex):void
      {
         if (b && UiScan.shown(b))
            g.add(Control.fromButton(b));
      }

      private static function read(s:GuiSagaEternalArenaSetup_OptionSelector, name:String):String
      {
         var tf:TextField = s.getChildByName(name) as TextField;
         return tf ? Text.clean(tf.text) : "";
      }

      /** Escape leaves the save panel first, as the game's own back button does. */
      override protected function get closeButton():IGuiGpNavButton
      {
         var s:GuiSagaEternalArenaSetup_save = saving;
         if (s)
            return s._button_$cancel;
         var p:GuiSagaEternalArenaSetup = gui;
         return p ? p._buttonClose : null;
      }
   }
}
