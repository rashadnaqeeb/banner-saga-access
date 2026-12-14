package bsa.screens
{
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.UiScan;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.page.VideoPage;

   /**
    * A video. The game's own keys work (Escape skips, Left and
    * Right seek); the mod says so when it starts and is otherwise quiet. The
    * videos are voiced in English only, so subtitles are read as they change
    * when the game is in another language.
    */
   public class VideoScreen extends Screen
   {
      private var said:String;

      public function VideoScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "video";
      }

      override public function get priority():int
      {
         return 6;
      }

      override public function get title():String
      {
         return Loc.t("video.title");
      }

      private function get page():VideoPage
      {
         return UiScan.activeLayer(stage) as VideoPage;
      }

      override public function isActive():Boolean
      {
         return page != null;
      }

      override public function get listKeys():Boolean
      {
         return false;
      }

      override public function help():Array
      {
         return [{name: Loc.t("help.screen"), lines: [Loc.t("help.skip_video")]}];
      }

      override public function get emptyText():String
      {
         return "";
      }

      override public function tick():void
      {
         var p:VideoPage = page;
         if (!p || Loc.language == Loc.FALLBACK)
         {
            said = null;
            return;
         }
         var parts:Array = [];
         for each (var tf:TextField in UiScan.texts(p))
            parts.push(Text.clean(tf.text));
         var now:String = Loc.list(parts);
         if (now && now != said)
            Speech.say(now, true);
         said = now;
      }
   }
}
