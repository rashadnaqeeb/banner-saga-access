package bsa.story
{
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.loc.Loc;
   import engine.saga.Caravan;
   import engine.saga.Saga;
   import engine.saga.SagaVar;
   import engine.saga.vars.IVariable;
   import engine.saga.vars.IVariableBag;

   /**
    * Says what changes in the caravan as it happens, wherever the player is
    * (outside battles, which report their own results): a new day, renown
    * and supplies gained or spent, people joining or lost, morale. Changes
    * of the same moment are said together, queued behind what's being read.
    */
   public class CaravanWatch
   {
      /** Caravan variables, in the order they're spoken, with the game's word for each. */
      private static const COUNTS:Array = [
         [SagaVar.VAR_RENOWN, "renown"],
         [SagaVar.VAR_SUPPLIES, "supplies"],
         [SagaVar.VAR_NUM_PEASANTS, "clansmen"],
         [SagaVar.VAR_NUM_FIGHTERS, "fighters"],
         [SagaVar.VAR_NUM_VARL, "varl"]];

      private static const MORALE:Array = [null, "low", "medlow", "med", "medhigh", "high"];

      private var caravan:Caravan;

      private var seen:Object;

      public function tick():void
      {
         var saga:Saga = Game.config ? Game.config.saga : null;
         var c:Caravan = saga ? saga.caravan as Caravan : null;
         if (!c || !c.vars)
         {
            caravan = null;
            seen = null;
            return;
         }
         var now:Object = values(saga, c);
         var before:Object = seen;
         seen = now;
         // Another caravan (the story changes hands): nothing has changed.
         if (c != caravan)
         {
            caravan = c;
            return;
         }
         if (!before || Battle.running)
            return;
         var parts:Array = [];
         if (now.day > before.day)
            parts.push(Loc.t("caravan.day", {day: now.day}));
         for each (var entry:Array in COUNTS)
         {
            var key:String = entry[0];
            var change:int = now[key] - before[key];
            if (change)
               parts.push(Loc.t(change > 0 ? "caravan.up" : "caravan.down",
                  {name: Loc.game(entry[1]), value: now[key], change: Math.abs(change)}));
         }
         if (now.morale != before.morale && now.morale)
            parts.push(now.morale);
         if (parts.length)
            Speech.say(Loc.list(parts), true);
      }

      private static function values(saga:Saga, c:Caravan):Object
      {
         var out:Object = {};
         var bag:IVariableBag = c.vars;
         for each (var entry:Array in COUNTS)
         {
            var v:IVariable = bag.fetch(entry[0], null);
            out[entry[0]] = v ? v.asInteger : 0;
         }
         var day:IVariable = saga.global ? saga.global.fetch(SagaVar.VAR_DAY, null) : null;
         out.day = day ? int(day.asNumber) : 0;
         var cat:IVariable = bag.fetch(SagaVar.VAR_MORALE_CATEGORY, null);
         var n:int = cat ? cat.asInteger : 0;
         out.morale = Loc.gameOrNull("morale_tt_" + (n >= 1 && n <= 4 ? MORALE[n] : "high"));
         return out;
      }
   }
}
