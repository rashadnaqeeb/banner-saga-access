package bsa.story
{
   import bsa.content.Content;
   import bsa.core.Game;
   import bsa.core.Log;
   import bsa.loc.Loc;
   import engine.saga.Saga;
   import engine.saga.SagaLog;
   import engine.saga.action.Action;
   import flash.utils.Dictionary;
   import flash.utils.getTimer;

   /**
    * The story's in-engine scenes: describes them at their beats (Content.SCENES).
    * A beat's first lines are said as its action starts, so they come before
    * any speech bubble it shows (SceneScreen and Narrator read those). Sees
    * every action as it starts by standing in for the saga's action log
    * (CineLog), put back in dispose.
    */
   public class Cinema
   {
      private var saga:Saga;

      private var log:CineLog;

      /** {timeline, scene, start}, running. */
      private var running:Array = [];

      /** Beats said already this launch, for cues with "once". */
      private static var said:Object = {};

      /** Per happening seen, the beats it has started (weak keys). */
      private var started:Dictionary = new Dictionary(true);

      public function tick():void
      {
         var s:Saga = Game.config ? Game.config.saga : null;
         if (s != saga || (s && s.slog != log))
            install(s);
         var now:int = getTimer();
         var url:String = s ? s.sceneUrl : null;
         for (var i:int = running.length - 1; i >= 0; i--)
         {
            var r:Object = running[i];
            // While a scene loads the saga names none: wait it out. The beat
            // belongs to the first scene named after it starts.
            if (!url)
               continue;
            if (r.scene == null)
               r.scene = url;
            if (r.scene != url)
            {
               running.splice(i, 1);
               continue;
            }
            r.timeline.update(now - r.start);
            if (r.timeline.done)
               running.splice(i, 1);
         }
      }

      public function dispose():void
      {
         install(null);
         running = [];
      }

      private function install(s:Saga):void
      {
         if (saga && log && saga.slog == log)
            saga.slog = log.bsaCineOriginal;
         if (log)
            log.dispose();
         log = null;
         saga = s;
         running = [];
         if (!s || !s.slog)
            return;
         // A copy of the mod unloaded without cleaning up can leave its own in place.
         var original:SagaLog = CineLog.unwrap(s.slog);
         log = new CineLog(original, actionStarted);
         s.slog = log;
      }

      private function actionStarted(item:*):void
      {
         var a:Action = item as Action;
         if (!a || !a.def || !a.saga)
            return;
         try
         {
            var type:String = a.def.type ? a.def.type.name : null;
            if (a.happening && a.happening.def)
               beats(a, type);
         }
         catch (e:Error)
         {
            Log.error("cinema: action start", e);
         }
      }

      /** Starts every beat this action begins. */
      private function beats(a:Action, type:String):void
      {
         var happening:String = a.happening.def.id;
         var url:String = a.saga.sceneUrl;
         var seen:Object = started[a.happening];
         for (var n:int = 0; n < Content.SCENES.length; n++)
         {
            var cue:Object = Content.SCENES[n];
            if (cue.happening != happening || cue.action != type)
               continue;
            if (cue.id && cue.id != a.def.id)
               continue;
            if (cue.scene && (!url || url.indexOf(cue.scene) < 0))
               continue;
            // One beat per cue per run of the happening.
            if (!seen)
               seen = started[a.happening] = {};
            if (seen[n])
               continue;
            seen[n] = true;
            if (cue.once)
            {
               if (said[n])
                  continue;
               said[n] = true;
            }
            var lines:Array = [];
            for each (var line:Array in cue.lines)
               if (holds(a.saga, line[2]))
                  lines.push({at: line[0], text: Loc.t("cine." + line[1])});
            Log.info("cinema: " + happening + " " + type + ", " + lines.length + " lines");
            var t:Timeline = new Timeline(lines);
            // Lines due now are said at once, ahead of the speech bubble this action may be.
            t.update(0);
            if (!t.done)
               running.push({timeline: t, scene: null, start: getTimer()});
         }
      }

      private static function holds(saga:Saga, when:Object):Boolean
      {
         for (var name:String in when)
            if (saga.getVarInt(name) != when[name])
               return false;
         return true;
      }
   }
}
