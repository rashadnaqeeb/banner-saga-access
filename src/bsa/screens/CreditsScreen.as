package bsa.screens
{
   import bsa.loc.Loc;
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.page.CreditsPage;

   /**
    * The credits, which scroll past with no buttons. Every section is listed
    * at once as "heading: names", to read at your own pace. Escape is left
    * to the game, which closes the credits.
    */
   public class CreditsScreen extends PanelScreen
   {
      public function CreditsScreen(stage:Stage)
      {
         super(stage, CreditsPage, "credits", null, 30);
      }

      override public function get title():String
      {
         return Loc.game("credits");
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var page:DisplayObjectContainer = panel;
         if (!page)
            return groups;
         var g:Group = new Group();
         var sections:Array = [];
         findSections(page, sections);
         for each (var section:DisplayObjectContainer in sections)
         {
            var line:Control = sectionLine(section);
            if (line.label())
               g.add(line);
         }
         groups.push(g);
         return groups;
      }

      /** Section clips hold a "header" text field and "body1".."body3". */
      private static function findSections(node:DisplayObjectContainer, out:Array):void
      {
         if (node.getChildByName("header") is TextField)
         {
            out.push(node);
            return;
         }
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var c:DisplayObjectContainer = node.getChildAt(i) as DisplayObjectContainer;
            if (c)
               findSections(c, out);
         }
      }

      private static function sectionLine(section:DisplayObjectContainer):Control
      {
         return Control.text(section, function():String
         {
            var header:String = Text.clean(TextField(section.getChildByName("header")).text);
            var names:Array = [];
            for (var i:int = 1; i <= 3; i++)
            {
               var body:TextField = section.getChildByName("body" + i) as TextField;
               if (body && Text.clean(body.text))
                  names.push(Text.clean(body.text));
            }
            var text:String = names.join(" ");
            return header && text ? Loc.t("credits.section", {header: header, names: text}) : header || text;
         });
      }

      override public function back():Boolean
      {
         return false;
      }
   }
}
