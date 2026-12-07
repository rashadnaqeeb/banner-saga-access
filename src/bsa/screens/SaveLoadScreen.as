package bsa.screens
{
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import engine.gui.IGuiGpNavButton;
   import engine.saga.save.SagaSave;
   import flash.display.Stage;
   import game.gui.pages.GuiSaveLoad;
   import game.gui.pages.GuiSaveLoadButton;

   /**
    * A profile's saves, newest first, then "restart from the beginning". The
    * game shows three at a time in a window that scrolls by one; here they
    * are one list, read by scrolling through the game's once each time it
    * changes. Choosing or deleting one scrolls it into view first. Deleting
    * asks for confirmation.
    */
   public class SaveLoadScreen extends PanelScreen
   {
      /** Every row in order: {ss: its save, null for the restart row; label}. */
      private var rows:Array = [];

      /** The game's scroll range when rows was read. */
      private var range:int = -1;

      /** The control and row whose deletion was last asked for. */
      private var removedId:String;

      private var removedRow:int;

      public function SaveLoadScreen(stage:Stage)
      {
         super(stage, GuiSaveLoad, "save_load");
      }

      override public function get title():String
      {
         return Loc.list([Loc.game("load_game"), rows.length > 1 ? Loc.t("saves.delete_help") : null]);
      }

      /** Each opening can be another profile, and starts at its newest save. */
      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var gui:GuiSaveLoad = panel as GuiSaveLoad;
         if (!gui || !gui.buttons || !gui._chits)
            return groups;
         if (!current(gui))
            readRows(gui);
         var g:Group = new Group();
         for (var i:int = 0; i < rows.length; i++)
         {
            g.add(row(gui, i));
            // Still there: the deletion was cancelled.
            if (rowId(i) == removedId)
               removedId = null;
         }
         var close:IGuiGpNavButton = closeButton;
         if (close && close.visible)
            g.add(Control.close(close));
         groups.push(g);
         return groups;
      }

      /**
       * After a deletion, the save that took the deleted one's place, else
       * the last one, else Close: never the restart row, which the game
       * starts without asking.
       */
      override public function initialFocus(groups:Vector.<Group>):Object
      {
         if (!removedId || !groups.length || !groups[0].controls.length)
            return null;
         removedId = null;
         var list:Vector.<Control> = groups[0].controls;
         for (var i:int = Math.min(removedRow, list.length - 1); i >= 0; i--)
            if (list[i].remove != null)
               return list[i].id;
         return list[list.length - 1].id;
      }

      private function rowId(i:int):String
      {
         var ss:SagaSave = rows[i].ss;
         return ss ? "save:" + ss.id : "restart";
      }

      private function row(gui:GuiSaveLoad, i:int):Control
      {
         var id:String = rowId(i);
         var label:String = rows[i].label;
         var c:Control = new Control(id, function():String
         {
            return label;
         });
         c.activate = function():void
         {
            choose(gui, gui.buttons[scrollTo(gui, i)]);
         };
         if (rows[i].ss)
            c.remove = function():void
            {
               removedId = id;
               removedRow = i;
               gui.deleteButtons[scrollTo(gui, i)].press();
            };
         return c;
      }

      /**
       * What clicking a row does. Its button acts on release, and ignores a
       * release when the mouse isn't where it last went down, so press()
       * can't be relied on; pressNoRelease only plays the click.
       */
      private static function choose(gui:GuiSaveLoad, b:GuiSaveLoadButton):void
      {
         b.pressNoRelease();
         if (b.ss)
            gui.listener.guiSaveLoadFromSave(b.ss);
         else
            gui.listener.guiSaveLoadFromBookmark(b.bk);
      }

      /** Whether rows still matches what the game's window shows. */
      private function current(gui:GuiSaveLoad):Boolean
      {
         if (gui._chits.numVisibleChits != range)
            return false;
         for (var i:int = 0; i < gui.buttons.length; i++)
         {
            var b:GuiSaveLoadButton = gui.buttons[i];
            var r:Object = rows[gui._chits.activeChitIndex + i];
            if (b.visible != (r != null) || (r && b.ss != r.ss))
               return false;
         }
         return true;
      }

      private function readRows(gui:GuiSaveLoad):void
      {
         rows = [];
         range = gui._chits.numVisibleChits;
         for (var top:int = 0; top < range; top++)
         {
            scroll(gui, top);
            for (var i:int = 0; i < gui.buttons.length; i++)
            {
               var b:GuiSaveLoadButton = gui.buttons[i];
               if (b.visible)
                  rows[top + i] = {ss: b.ss, label: lines(b.buttonText)};
            }
         }
         scroll(gui, 0);
      }

      /** The button's lines (place, day, date) as a list. */
      private static function lines(html:String):String
      {
         return Loc.list(String(html).split("\n").map(function(s:String, i:int, a:Array):String
         {
            return Text.plain(s);
         }));
      }

      /** Brings a row into the game's window; returns which of its buttons shows it. */
      private function scrollTo(gui:GuiSaveLoad, i:int):int
      {
         var top:int = Math.min(i, gui._chits.numVisibleChits - 1);
         scroll(gui, top);
         return i - top;
      }

      private static function scroll(gui:GuiSaveLoad, top:int):void
      {
         if (gui._chits.activeChitIndex == top)
            return;
         gui._chits.activeChitIndex = top;
         gui.renderSavesPage();
      }
   }
}
