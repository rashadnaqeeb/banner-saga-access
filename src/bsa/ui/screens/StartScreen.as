package bsa.ui.screens
{
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.gui.page.SagaStartPage;
   import game.gui.pages.GuiSagaStart;

   /** The start menu, then the news widget as a second group. */
   public class StartScreen extends PanelScreen
   {
      public function StartScreen(stage:Stage)
      {
         super(stage, SagaStartPage, "start", null, 5);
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
         var news:Group = new Group("News");
         var start:DisplayObjectContainer = UiScan.find(page, GuiSagaStart) as DisplayObjectContainer;
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(page))
            (start && start.contains(b as DisplayObjectContainer) ? menu : news).add(Control.fromButton(b));
         groups.push(menu);
         if (news.controls.length)
            groups.push(news);
         return groups;
      }

      override public function back():Boolean
      {
         return false;
      }
   }
}
