package bsa.screens
{
   import bsa.ui.Role;
   import bsa.loc.Loc;
   import bsa.core.Log;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiChitsGroup;
   import game.gui.GuiOptionsLang;
   import game.gui.IGuiContext;

   /**
    * The language list. The game shows a page of language buttons with
    * previous/next page buttons; here every language is one list, and
    * choosing one pages the game's list until its button is showing, then
    * presses it.
    */
   public class LanguageScreen extends PanelScreen
   {
      public function LanguageScreen(stage:Stage)
      {
         super(stage, GuiOptionsLang, "options_language");
      }

      override public function get title():String
      {
         return Loc.game("language");
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var lang:GuiOptionsLang = panel as GuiOptionsLang;
         if (!lang || !lang.context)
            return groups;
         var context:IGuiContext = lang.context;
         var g:Group = new Group();
         for (var i:int = 0; i < context.numLocales; i++)
            g.add(language(lang, context.getLocale(i)));
         var close:IGuiGpNavButton = closeButton;
         if (close && close.visible)
            g.add(Control.close(close));
         groups.push(g);
         return groups;
      }

      private function language(lang:GuiOptionsLang, id:String):Control
      {
         var context:IGuiContext = lang.context;
         var c:Control = new Control("lang:" + id, function():String
         {
            return Loc.game("lang_" + id);
         });
         c.role = Role.RADIO;
         c.selected = function():Boolean
         {
            return context.currentLocale && context.currentLocale.id.id == id;
         };
         c.activate = function():void
         {
            var b:ButtonWithIndex = showButton(lang, id);
            if (b)
               b.press();
            else
               Log.error("language button not found for " + id);
         };
         return c;
      }

      /** Pages the game's list until the button for a locale is showing. */
      private function showButton(lang:GuiOptionsLang, id:String):ButtonWithIndex
      {
         var context:IGuiContext = lang.context;
         var target:int = -1;
         for (var i:int = 0; i < context.numLocales; i++)
            if (context.getLocale(i) == id)
               target = i;
         var chits:GuiChitsGroup = lang.getChildByName("chits") as GuiChitsGroup;
         for (var tries:int = 0; tries <= context.numLocales; tries++)
         {
            var b:ButtonWithIndex = buttonFor(lang, id);
            if (b)
               return b;
            var offset:int = chits ? chits.activeChitIndex : 0;
            var pager:ButtonWithIndex = lang.getChildByName(target < offset ? "button_prev" : "button_next") as ButtonWithIndex;
            if (!pager)
               return null;
            pager.press();
         }
         return null;
      }

      private static function buttonFor(lang:GuiOptionsLang, id:String):ButtonWithIndex
      {
         var holder:DisplayObjectContainer = lang.getChildByName("button_holder") as DisplayObjectContainer;
         if (!holder)
            return null;
         for (var i:int = 0; i < holder.numChildren; i++)
         {
            var b:ButtonWithIndex = holder.getChildAt(i) as ButtonWithIndex;
            if (b && b.visible && b.forceLocale == id)
               return b;
         }
         return null;
      }
   }
}
