package bsa.story
{
   import bsa.core.Speech;

   /**
    * Lines due at set times on some clock: a video's playback time or the
    * time since a scene's beat started. update() says, queued, every line
    * whose time has come; lines due together are said as one. A clock that
    * goes back (a video sought or restarted) brings later lines back.
    */
   public class Timeline
   {
      /** {at: ms, text: String}, in time order. */
      private var lines:Array;

      private var next:int = 0;

      private var last:Number = -1;

      public function Timeline(lines:Array)
      {
         this.lines = [];
         for (var i:int = 0; i < lines.length; i++)
            this.lines.push({at: lines[i].at, text: lines[i].text, seq: i});
         // Lines due together keep their order.
         this.lines.sortOn(["at", "seq"], Array.NUMERIC);
      }

      public function get done():Boolean
      {
         return next >= lines.length;
      }

      public function update(now:Number):void
      {
         if (now < last)
            while (next > 0 && lines[next - 1].at > now)
               next--;
         last = now;
         var parts:Array = [];
         while (next < lines.length && lines[next].at <= now)
            parts.push(lines[next++].text);
         if (parts.length)
            Speech.say(parts.join(" "), true);
      }
   }
}
