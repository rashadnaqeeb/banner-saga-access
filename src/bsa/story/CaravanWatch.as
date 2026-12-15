package bsa.story
{
   import bsa.battle.Battle;
   import bsa.core.Game;
   import bsa.core.Speech;
   import bsa.core.Text;
   import engine.battle.fsm.BattleFinishedData;
   import engine.battle.fsm.BattleFsm;
   import engine.battle.fsm.BattleRewardData;
   import engine.entity.def.ILegend;
   import engine.entity.def.Item;
   import bsa.loc.Loc;
   import engine.saga.Caravan;
   import engine.saga.Saga;
   import engine.saga.SagaVar;
   import engine.saga.vars.IVariable;
   import engine.saga.vars.IVariableBag;
   import bsa.ui.UiScan;

   /**
    * Says what changes in the caravan as it happens, wherever the player is
    * (outside battles, which report their own results): only what changed,
    * as "Supplies -10, now 446", items gained or lost ("Item gained: Bear
    * Claw", a war's loot included, but not what the results page says it
    * found), and the day when it turns, each said on
    * its own and queued behind what's being read. The full status is in the
    * scene's Caravan group.
    */
   public class CaravanWatch
   {
      /** Caravan variables, in the order they're spoken. */
      private static const COUNTS:Array = [SagaVar.VAR_RENOWN, SagaVar.VAR_SUPPLIES, SagaVar.VAR_NUM_PEASANTS,
         SagaVar.VAR_NUM_FIGHTERS, SagaVar.VAR_NUM_VARL, SagaVar.VAR_MORALE];

      private static const MORALE:Array = [null, "low", "medlow", "med", "medhigh", "high"];

      private var caravan:Caravan;

      private var bag:IVariableBag;

      private var seen:Object;

      /** The caravan's items, kept through battles: a war's loot comes as it ends. */
      private var items:Object;

      /** Items the battle's results page names itself (it says them as found). */
      private var rewarded:Object = {};

      public function tick():void
      {
         var saga:Saga = Game.config ? Game.config.saga : null;
         var c:Caravan = saga ? saga.caravan as Caravan : null;
         // Loading (a save, a new chapter) replaces everything: start afresh after.
         if (!c || !c.vars || UiScan.loading())
         {
            caravan = null;
            seen = null;
            items = null;
            return;
         }
         // Battles report their own results, so the counts start afresh after one.
         // Items don't: a war's item drop (pressing on) comes in the frame the
         // battle ends, before the first look after it.
         if (Battle.running)
         {
            seen = null;
            rewarded = {};
            return;
         }
         noteRewards();
         var now:Object = values(saga, c);
         var before:Object = seen;
         seen = now;
         // Another caravan (the story changes hands), or a save loaded into
         // it: nothing has changed.
         if (c != caravan || c.vars != bag || !items)
         {
            caravan = c;
            bag = c.vars;
            items = now.items;
            return;
         }
         var parts:Array = [];
         if (before)
         {
            if (now.day > before.day)
               parts.push(Loc.t("caravan.day", {day: now.day}));
            for each (var key:String in COUNTS)
            {
               var change:int = now[key] - before[key];
               if (change)
                  parts.push(Loc.t("caravan.change", {name: name(key), change: (change > 0 ? "+" : "") + change, value: now[key]}));
            }
         }
         // Items: the caravan's whole set, stash and worn alike, so equipping or
         // passing one between heroes isn't a gain or a loss.
         var id:String;
         for (id in now.items)
            if (!items[id] && !rewarded[id])
               parts.push(Loc.t("caravan.item_gained", {name: now.items[id]}));
         for (id in items)
            if (!now.items[id])
               parts.push(Loc.t("caravan.item_lost", {name: items[id]}));
         items = now.items;
         // Each on its own, queued behind whatever is being read.
         for each (var part:String in parts)
            Speech.say(part, true);
      }

      /** Remembers the items the finished battle's results page will name. */
      private function noteRewards():void
      {
         var f:BattleFsm = Battle.fsm;
         var fin:BattleFinishedData = f ? f.finishedData : null;
         if (!fin || !fin.rewards)
            return;
         for each (var r:BattleRewardData in fin.rewards)
            if (r && r.items)
               for each (var id:String in r.items)
                  rewarded[id] = true;
      }

      /** The word for a caravan variable: the game's own, but for morale, which it has none for. */
      public static function name(key:String):String
      {
         switch (key)
         {
            case SagaVar.VAR_RENOWN: return Loc.game("renown");
            case SagaVar.VAR_SUPPLIES: return Loc.game("supplies");
            case SagaVar.VAR_NUM_PEASANTS: return Loc.game("clansmen");
            case SagaVar.VAR_NUM_FIGHTERS: return Loc.game("fighters");
            case SagaVar.VAR_NUM_VARL: return Loc.game("varl");
         }
         return Loc.t("caravan.morale");
      }

      /** One of the caravan's variables, 0 with no caravan. */
      public static function value(key:String):int
      {
         var c:Caravan = Game.config && Game.config.saga ? Game.config.saga.caravan as Caravan : null;
         var v:IVariable = c && c.vars ? c.vars.fetch(key, null) : null;
         return v ? v.asInteger : 0;
      }

      /** The day, as the travel bar counts it. */
      public static function day():int
      {
         var saga:Saga = Game.config ? Game.config.saga : null;
         var v:IVariable = saga && saga.global ? saga.global.fetch(SagaVar.VAR_DAY, null) : null;
         return v ? int(v.asNumber) : 0;
      }

      /** What the travel bar calls the caravan's morale ("Weak Morale"). */
      public static function moraleName():String
      {
         var c:Caravan = Game.config && Game.config.saga ? Game.config.saga.caravan as Caravan : null;
         var v:IVariable = c && c.vars ? c.vars.fetch(SagaVar.VAR_MORALE_CATEGORY, null) : null;
         var n:int = v ? v.asInteger : 0;
         return Loc.gameOrNull("morale_tt_" + (n >= 1 && n <= 4 ? MORALE[n] : "high"));
      }

      private static function values(saga:Saga, c:Caravan):Object
      {
         var out:Object = {};
         for each (var key:String in COUNTS)
         {
            var v:IVariable = c.vars.fetch(key, null);
            out[key] = v ? v.asInteger : 0;
         }
         // Every item the caravan has, by id: name.
         out.items = {};
         var legend:ILegend = c.legend;
         if (legend)
            for each (var i:Item in legend.getAllSortedItems(null))
               if (i && i.def)
                  out.items[i.id] = Text.plain(i.def.name);
         var day:IVariable = saga.global ? saga.global.fetch(SagaVar.VAR_DAY, null) : null;
         out.day = day ? int(day.asNumber) : 0;
         return out;
      }
   }
}
