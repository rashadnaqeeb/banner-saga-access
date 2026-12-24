package bsa.screens
{
   import bsa.ui.Role;
   import bsa.loc.Loc;
   import bsa.core.Game;
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.gui.page.SagaStartPage;
   import engine.gui.SagaNewsEntry;
   import game.gui.pages.GuiSagaNews;
   import game.gui.pages.GuiSagaNewsEntry;
   import game.gui.pages.GuiSagaStart;

   /**
    * The start menu, then Stoic's news feed as a second group: one item per
    * entry, opened directly. The widget's own paging, toggle and unread
    * count are left out. The game's version is the last stop.
    */
   public class StartScreen extends PanelScreen
   {
      /** The feed's image-only entries that have a name in the string table. */
      private static const IMAGE_ENTRIES:Array = ["saga3_steam", "stoic_store", "discord"];

      public function StartScreen(stage:Stage)
      {
         super(stage, SagaStartPage, "start", null, 5);
      }

      /** Only while the menu itself is up: Heraldry and other start-page overlays hide it. */
      override public function isActive():Boolean
      {
         var page:DisplayObjectContainer = panel;
         return page != null && UiScan.shown(UiScan.find(page, GuiSagaStart) as DisplayObjectContainer);
      }

      override public function get title():String
      {
         return Loc.t("screen.main_menu");
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var page:DisplayObjectContainer = panel;
         if (!page)
            return groups;
         var menu:Group = new Group();
         var start:DisplayObjectContainer = UiScan.find(page, GuiSagaStart) as DisplayObjectContainer;
         if (start)
            for each (var b:IGuiGpNavButton in UiScan.buttonsIn(start))
               menu.add(menuItem(b));
         groups.push(menu);
         var news:Group = newsGroup(page);
         if (news.controls.length)
            groups.push(news);
         if (Game.version)
         {
            var version:Group = new Group();
            version.add(Control.text("version", function():String
            {
               return Loc.t("start.version", {version: Game.version});
            }));
            groups.push(version);
         }
         return groups;
      }

      /** The Banner Saga 2 button is an image with no text. */
      private static function menuItem(b:IGuiGpNavButton):Control
      {
         if (DisplayObject(b).name != "button_tbs2_buynow")
            return Control.fromButton(b);
         return Control.fromButton(b, function():String
         {
            return Loc.t("start.buy", {title: Loc.game("title_tbs2")});
         });
      }

      private static function newsGroup(page:DisplayObjectContainer):Group
      {
         var g:Group = new Group(Loc.game("news"));
         var gui:GuiSagaNews = UiScan.find(page, GuiSagaNews) as GuiSagaNews;
         if (!gui || !gui.context)
            return g;
         for each (var e:GuiSagaNewsEntry in gui.entries)
            g.add(newsItem(gui, e));
         return g;
      }

      private static function newsItem(gui:GuiSagaNews, e:GuiSagaNewsEntry):Control
      {
         var entry:SagaNewsEntry = e.entry;
         var c:Control = new Control(e, function():String
         {
            // Image-only entries have no text; the mod names the known ones
            // ("news.<entry id>"), the rest read as their id.
            return Text.plain(entry.getText(gui.context.locale.id.id))
               || (IMAGE_ENTRIES.indexOf(entry.id) >= 0 ? Loc.t("news." + entry.id) : String(entry.id).replace(/_/g, " "));
         });
         c.role = entry.hyperlink ? Role.LINK : (entry.dialog ? Role.BUTTON : Role.TEXT);
         c.value = function():String
         {
            var host:Array = entry.hyperlink ? entry.hyperlink.match(/^\w+:\/\/(?:www\.)?([^\/]+)/) : null;
            return Loc.list([host ? host[1] : null, entry.seen ? null : Loc.t("value.new")]);
         };
         if (entry.hyperlink || entry.dialog)
            c.activate = function():void
            {
               e.performClick();
            };
         return c;
      }

      override public function back():Boolean
      {
         return false;
      }
   }
}
