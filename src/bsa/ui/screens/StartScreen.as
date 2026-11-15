package bsa.ui.screens
{
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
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
    * count are left out.
    */
   public class StartScreen extends PanelScreen
   {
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
         return "Main menu";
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
               menu.add(Control.fromButton(b));
         groups.push(menu);
         var news:Group = newsGroup(page);
         if (news.controls.length)
            groups.push(news);
         return groups;
      }

      private static function newsGroup(page:DisplayObjectContainer):Group
      {
         var g:Group = new Group("News");
         var gui:GuiSagaNews = UiScan.find(page, GuiSagaNews) as GuiSagaNews;
         if (!gui || !gui.context)
            return g;
         for each (var e:GuiSagaNewsEntry in gui.entries)
            g.add(newsItem(gui, e));
         return g;
      }

      /** Names for the feed's image-only entries, by entry id. */
      private static const IMAGE_ENTRIES:Object = {
         "saga3_steam": "The Banner Saga 3 on Steam",
         "stoic_store": "Stoic store",
         "discord": "The Banner Saga Discord"
      };

      private static function newsItem(gui:GuiSagaNews, e:GuiSagaNewsEntry):Control
      {
         var entry:SagaNewsEntry = e.entry;
         var c:Control = new Control(e, function():String
         {
            return plain(entry.getText(gui.context.locale.id.id)) || IMAGE_ENTRIES[entry.id]
               || String(entry.id).replace(/_/g, " ");
         });
         c.role = entry.hyperlink ? "link" : (entry.dialog ? Control.BUTTON : Control.TEXT);
         c.value = function():String
         {
            var parts:Array = [];
            var host:Array = entry.hyperlink ? entry.hyperlink.match(/^\w+:\/\/(?:www\.)?([^\/]+)/) : null;
            if (host)
               parts.push(host[1]);
            if (!entry.seen)
               parts.push("new");
            return parts.join(", ");
         };
         if (entry.hyperlink || entry.dialog)
            c.activate = function():void
            {
               e.performClick();
            };
         return c;
      }

      /** News text is HTML. */
      private static function plain(html:String):String
      {
         if (!html)
            return "";
         var t:String = html.replace(/<br\s*\/?>/gi, " ").replace(/<[^>]+>/g, "");
         t = t.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&nbsp;/g, " ");
         return UiScan.clean(t);
      }

      override public function back():Boolean
      {
         return false;
      }
   }
}
