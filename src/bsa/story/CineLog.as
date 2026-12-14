package bsa.story
{
   import engine.saga.SagaLog;

   /**
    * Stands in for the saga's action log (Saga.slog), which every action
    * and happening reports its start to, instant ones included. Everything
    * is passed on to the game's own log; starts are also handed to the mod.
    */
   public class CineLog extends SagaLog
   {
      /** The game's log. Named so a later copy of the mod can find it behind a stale CineLog. */
      public var bsaCineOriginal:SagaLog;

      private var onStart:Function;

      public function CineLog(original:SagaLog, onStart:Function)
      {
         super(original.logger);
         bsaCineOriginal = original;
         this.onStart = onStart;
      }

      /** Unwraps any number of CineLogs, from this or an older copy of the mod. */
      public static function unwrap(log:SagaLog):SagaLog
      {
         while (log && "bsaCineOriginal" in log && log["bsaCineOriginal"])
            log = log["bsaCineOriginal"];
         return log;
      }

      override public function appendItemStart(item:*, parent:*):void
      {
         bsaCineOriginal.appendItemStart(item, parent);
         if (onStart != null)
            onStart(item);
      }

      override public function appendItemInstant(item:*, parent:*):void
      {
         bsaCineOriginal.appendItemInstant(item, parent);
      }

      override public function appendItemEnd(item:*):void
      {
         bsaCineOriginal.appendItemEnd(item);
      }

      override public function reportSagaLog():String
      {
         return bsaCineOriginal.reportSagaLog();
      }

      public function dispose():void
      {
         onStart = null;
      }
   }
}
