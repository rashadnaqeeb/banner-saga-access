package bsa.screens
{
   import bsa.core.Game;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.page.GameLoadingPage;

   /** The game's loading screen: "Loading", and the tip it shows, if any. */
   public class LoadingScreen extends Screen
   {
      public function LoadingScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "loading";
      }

      override public function get priority():int
      {
         return 90;
      }

      override public function get loading():Boolean
      {
         return true;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      private function get page():DisplayObjectContainer
      {
         var w:DisplayObjectContainer = Game.wrapper;
         var p:DisplayObjectContainer = w ? UiScan.find(w, GameLoadingPage) as DisplayObjectContainer : null;
         return UiScan.shown(p) ? p : null;
      }

      /** The loading screen, or nothing at all yet while the game starts. */
      override public function isActive():Boolean
      {
         var w:DisplayObjectContainer = Game.wrapper;
         return page != null || w != null && UiScan.activeLayer(stage) == w;
      }

      /** A new tip is read when it comes up. */
      override public function get instance():Object
      {
         return tip;
      }

      override public function get title():String
      {
         return Loc.t("nav.loading");
      }

      /** The tip: whatever the page shows besides its own "Loading". */
      private function get tip():String
      {
         var p:DisplayObjectContainer = page;
         if (!p)
            return null;
         var parts:Array = [];
         var word:String = Text.clean(Loc.gameOrNull("loading") || "").toLowerCase();
         for each (var tf:TextField in UiScan.texts(p))
         {
            var t:String = Text.clean(tf.text);
            if (t.toLowerCase() != word)
               parts.push(t);
         }
         return parts.length ? Loc.list(parts) : null;
      }

      override public function build():Vector.<Group>
      {
         var g:Group = new Group();
         var t:String = tip;
         if (t)
            g.add(Control.text("loading_tip", function():String
            {
               return t;
            }));
         var groups:Vector.<Group> = new Vector.<Group>();
         groups.push(g);
         return groups;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return "loading_tip";
      }
   }
}
