package bsa.screens
{
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.core.Game;
   import bsa.loc.Loc;
   import bsa.content.Content;
   import bsa.story.Timeline;
   import bsa.ui.UiScan;
   import engine.subtitle.SubtitleSequence;
   import engine.gui.page.PageState;
   import flash.display.Stage;
   import flash.media.Video;
   import flash.text.TextField;
   import flash.utils.getTimer;
   import game.gui.page.VideoPage;

   /**
    * A video. The game's own keys work (Escape skips, Left and
    * Right seek); the mod says so when it starts and is otherwise quiet. The
    * videos are voiced in English only, so subtitles are read as they change
    * when the game is in another language.
    *
    * Videos with descriptions (Content.VIDEOS) have them said at their times on
    * the video's clock: the subtitle sequence the video puts up as it starts,
    * or, for a video without subtitles, the time since playback started.
    */
   public class VideoScreen extends Screen
   {

      private var said:String;

      private var shown:VideoPage;

      /** When playback started, by getTimer; 0 until it has. */
      private var startedAt:int;

      /** The subtitle sequence up before this video's. */
      private var seqBefore:SubtitleSequence;

      private var timeline:Timeline;

      /** The Content.VIDEOS name of the video showing. */
      private var video:String;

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
         describe(p);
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

      /** Says the video's descriptions as their times come. */
      private function describe(p:VideoPage):void
      {
         var seq:SubtitleSequence = Game.config && Game.config.ccs ? Game.config.ccs.subtitle.sequence : null;
         if (p != shown)
         {
            shown = p;
            startedAt = 0;
            seqBefore = seq;
            video = p ? videoName(p.shorturl) : null;
            timeline = video ? timelineFor(video) : null;
         }
         if (!timeline)
            return;
         // Playback has started once the page has its Video and is ready
         // again (VideoPage sets READY on NetStream.Play.Start).
         if (!startedAt)
         {
            if (p.state != PageState.READY || !UiScan.find(p, Video))
               return;
            startedAt = getTimer();
         }
         // A video with subtitles puts its own sequence up as it starts:
         // its clock follows playback.
         if (seq && seq != seqBefore)
            timeline.update(seq.elapsed);
         else
            timeline.update(getTimer() - startedAt);
      }

      private static function videoName(url:String):String
      {
         if (url)
            for (var name:String in Content.VIDEOS)
               if (url.indexOf(name) >= 0)
                  return name;
         return null;
      }

      private static function timelineFor(name:String):Timeline
      {
         var lines:Array = [];
         for each (var line:Array in Content.VIDEOS[name])
            lines.push({at: line[0], text: Loc.t("cine." + line[1])});
         return new Timeline(lines);
      }
   }
}
