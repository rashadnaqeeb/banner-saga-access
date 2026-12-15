package bsa.screens
{
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.pages.GuiSagaEternalArenaStart;
   import game.gui.pages.GuiSagaEternalArenaStart_challenge;
   import game.gui.pages.GuiSagaEternalArenaStart_saved;

   /**
    * Eternal Arena's first page (Banner Saga 3): the welcome pages the first
    * times, then the weekly challenge and the player's saved arenas. The saved
    * arena is a slider: Left and Right go through them, and Play, Edit and
    * Delete act on the one read.
    */
   public class ArenaStartScreen extends PanelScreen
   {
      private static const WELCOME:Object = {};

      private static const CHALLENGE:Object = {};

      private static const SAVED:Object = {};

      public function ArenaStartScreen(stage:Stage)
      {
         super(stage, GuiSagaEternalArenaStart, "arena_start", "$ea_title");
      }

      private function get gui():GuiSagaEternalArenaStart
      {
         return panel as GuiSagaEternalArenaStart;
      }

      /** Each welcome page is announced as it comes. */
      override public function get instance():Object
      {
         var p:GuiSagaEternalArenaStart = gui;
         return p && p.isWelcoming ? welcomeText(p) : p;
      }

      /** Each welcome page is read with the title, as it comes. */
      override public function get title():String
      {
         var p:GuiSagaEternalArenaStart = gui;
         return p && p.isWelcoming ? Loc.list([super.title, welcomeText(p)]) : super.title;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:GuiSagaEternalArenaStart = gui;
         if (!p)
            return groups;
         var g:Group;
         if (p.isWelcoming)
         {
            g = new Group();
            g.add(Control.text(WELCOME, function():String
            {
               return welcomeText(p);
            }));
            g.add(Control.fromButton(p._button$ss_continue));
            groups.push(g);
            return groups;
         }
         groups.push(challenge(p.challenge_getter));
         groups.push(saved(p.saved_getter));
         if (p._buttonClose.visible)
         {
            g = new Group();
            g.add(Control.close(p._buttonClose));
            groups.push(g);
         }
         return groups;
      }

      private static function welcomeText(p:GuiSagaEternalArenaStart):String
      {
         var w:DisplayObjectContainer = p.getChildByName("welcome") as DisplayObjectContainer;
         var parts:Array = [];
         if (w)
            for each (var tf:TextField in UiScan.texts(w))
               if (!(tf.parent is IGuiGpNavButton))
                  parts.push(Text.clean(tf.text));
         return Loc.list(parts);
      }

      private function challenge(c:GuiSagaEternalArenaStart_challenge):Group
      {
         var g:Group = new Group();
         g.add(Control.text(CHALLENGE, function():String
         {
            if (c._error.visible)
               return read(c._error__text_detail);
            if (c._active.visible)
               return Loc.list([read(c._active__$ea_challenge_active), read(c._active__text_title), read(c._active__text_timer)]);
            if (c._pending.visible)
               return Loc.list([read(c._pending__text_title), read(c._pending__text_detail), read(c._pending__text_timer)]);
            return "";
         }));
         add(g, c._active__button_$ea_view_challenge);
         add(g, c._button_$ea_view_leaderboards);
         return g;
      }

      private function saved(s:GuiSagaEternalArenaStart_saved):Group
      {
         var g:Group = new Group(read(s._$ea_arena_saved));
         if (s._saved_present.visible)
         {
            var c:Control = new Control(SAVED, function():String
            {
               return Loc.list([read(s._text_saved_title), read(s._text_saved_filename)]);
            });
            c.value = function():String
            {
               return read(s._text_saved_counter);
            };
            c.role = Role.SLIDER;
            c.adjust = function(step:int):void
            {
               var b:ButtonWithIndex = step < 0 ? s._btn_saved_prev : s._btn_saved_next;
               if (b.visible)
                  b.press();
            };
            c.adjusted = function():String
            {
               return Loc.list([c.label(), c.value()]);
            };
            g.add(c);
            add(g, s._button_$ea_arena_play);
            add(g, s._button_$ea_arena_edit);
            add(g, s._button_$ea_arena_delete);
         }
         else
            g.add(Control.text(s._$ea_saved_none, function():String
            {
               return read(s._$ea_saved_none);
            }));
         add(g, s._button_$ea_arena_create);
         return g;
      }

      private static function add(g:Group, b:ButtonWithIndex):void
      {
         if (b && UiScan.shown(b))
            g.add(Control.fromButton(b));
      }

      private static function read(tf:TextField):String
      {
         return tf && UiScan.shown(tf) ? Text.clean(tf.text) : "";
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         var p:GuiSagaEternalArenaStart = gui;
         return p && !p.isWelcoming ? p._buttonClose : null;
      }
   }
}
