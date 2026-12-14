package bsa.battle
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.UiScan;
   import engine.battle.ability.def.BattleAbilityTag;
   import engine.battle.ability.model.BattleAbilityEvent;
   import engine.battle.ability.model.BattleAbilityManager;
   import engine.battle.ability.model.IBattleAbility;
   import engine.battle.board.model.BattleBoard;
   import engine.battle.board.model.BattleObjective;
   import engine.battle.board.model.IBattleEntity;
   import engine.battle.entity.model.BattleEntityEvent;
   import engine.battle.fsm.BattleTurn;
   import engine.battle.fsm.BattleTurnOrder;
   import engine.core.locale.LocaleCategory;
   import engine.gui.IGuiSpeechBubble;
   import engine.stat.def.StatType;
   import engine.stat.model.Stat;
   import flash.display.DisplayObjectContainer;
   import flash.text.TextField;
   import flash.utils.Dictionary;
   import bsa.core.Game;

   /**
    * Says what happens in the battle, queued behind whatever is being read,
    * and keeps it as a log. Turns, moves, losses and deaths are found by
    * comparing the board with the last poll; attacks and deflections, which
    * leave no trace, through the game's events.
    */
   public class Narrator
   {
      private static const LOG_SIZE:int = 60;

      /** Newest first: {text}. */
      public var log:Array = [];

      /** Called when the player's own turn begins, before it's announced. */
      private var onTurn:Function;

      private var board:BattleBoard;

      private var manager:BattleAbilityManager;

      private var seen:Dictionary = new Dictionary();

      private var turn:BattleTurn;

      private var pillage:Boolean;

      private var done:Dictionary;

      private var bubbles:Dictionary = new Dictionary(true);

      /**
       * Bonuses that came or went, held one poll so the units one aura
       * touched at once (Shield Wall) are said together: [{key, text, names, age}].
       */
      private var bonuses:Array = [];

      private static const WORDS:Object = {};
      WORDS[BattleEntityEvent.MISSED] = "deflect";
      WORDS[BattleEntityEvent.RESISTED] = "resist";
      WORDS[BattleEntityEvent.DIVERTED] = "divert";
      WORDS[BattleEntityEvent.DODGE] = "dodge";
      WORDS[BattleEntityEvent.CRIT] = "crit";
      WORDS[BattleEntityEvent.ABSORBING] = "absorb";
      WORDS[BattleEntityEvent.KILL_STOP] = "protected";

      public function Narrator(onTurn:Function)
      {
         this.onTurn = onTurn;
      }

      public function dispose():void
      {
         for (var e:* in seen)
            unlisten(e);
         seen = new Dictionary();
         bonuses = [];
         if (manager)
            manager.removeEventListener(BattleAbilityEvent.EXECUTING, onAbility);
         manager = null;
         board = null;
         turn = null;
      }

      public function poll():void
      {
         if (board && board != Battle.board)
            dispose();
         if (!Battle.running)
         {
            // The last blow lands as the battle ends.
            if (board && Battle.board && !board.fake)
               compare();
            return;
         }
         if (!board)
         {
            board = Battle.board;
            log = [];
            pillage = false;
            done = new Dictionary();
            manager = board.abilityManager as BattleAbilityManager;
            manager.addEventListener(BattleAbilityEvent.EXECUTING, onAbility);
         }
         if (board.fake)
            return;
         speechBubbles();
         compare();
         objectives();
         nextTurn();
      }

      public function say(text:String):void
      {
         if (!text)
            return;
         log.unshift({text: text});
         if (log.length > LOG_SIZE)
            log.pop();
         Speech.say(text, true);
      }

      private function nextTurn():void
      {
         var order:BattleTurnOrder = Battle.fsm._order;
         // Reinforcements end it, and it can start again.
         if (order && order.pillage != pillage)
         {
            pillage = order.pillage;
            if (pillage)
               say(Loc.t("battle.pillage"));
         }
         var t:BattleTurn = Battle.turn;
         if (!t || t == turn || !t.entity)
            return;
         if (t.entity.playerControlled)
         {
            if (!Battle.myTurn)
               return;
            turn = t;
            onTurn(t.entity);
            say(Loc.list([Loc.t("battle.your_turn", {name: Units.name(t.entity)}), Units.condition(t.entity), Loc.list(Units.effects(t.entity))]));
            return;
         }
         turn = t;
         if (Battle.present(t.entity))
            say(Loc.t("battle.turn", {name: Units.sided(t.entity)}));
      }

      /** Speaks what changed on each unit since the last poll. */
      private function compare():void
      {
         // Until the first turn, units are still being set up.
         var settled:Boolean = turn != null;
         for each (var e:IBattleEntity in board.entities)
         {
            if (!e.stats)
               continue;
            var old:Object = seen[e];
            var now:Object = {strength: e.stats.getValue(StatType.STRENGTH), armor: e.stats.getValue(StatType.ARMOR),
               willpower: e.stats.getValue(StatType.WILLPOWER), alive: e.alive, present: Battle.present(e),
               x: e.rect ? e.rect.left : 0, y: e.rect ? e.rect.front : 0,
               effects: Battle.isUnit(e) ? Units.effects(e) : [], sources: Units.sources(e), mods: {}};
            for each (var st:StatType in [StatType.STRENGTH, StatType.ARMOR, StatType.WILLPOWER])
            {
               var stat:Stat = e.stats.getStat(st, false);
               now.mods[st.name.toLowerCase()] = stat ? stat.modDelta : 0;
            }
            var moving:Boolean = e.mobility && e.mobility.moving;
            if (old && moving)
            {
               now.x = old.x;
               now.y = old.y;
            }
            seen[e] = now;
            if (!old)
            {
               listen(e);
               if (settled && now.present && Battle.isUnit(e))
                  say(Loc.t("battle.appears", {name: Units.sided(e), where: Grid.coords(now.x, now.y)}));
               continue;
            }
            if (!settled || !(now.present || old.present))
               continue;
            if (now.present && !old.present && now.alive && Battle.isUnit(e))
               say(Loc.t("battle.appears", {name: Units.sided(e), where: Grid.coords(now.x, now.y)}));
            else if (now.present && (now.x != old.x || now.y != old.y) && now.alive)
               moved(e, now);
            changed(e, old, now);
         }
         flushBonuses();
      }

      private function holdBonus(e:IBattleEntity, type:StatType, bonus:int, old:Object, now:Object):void
      {
         var from:Object = source(old.sources, now.sources);
         var change:String = (bonus > 0 ? "+" : "") + bonus;
         var key:String = from.how + "|" + from.name + "|" + type.name + "|" + change;
         for each (var b:Object in bonuses)
            if (b.key == key)
            {
               b.names.push(Units.sided(e));
               return;
            }
         bonuses.push({key: key, how: from.how, source: from.name, stat: Units.statName(type), change: change,
            names: [Units.sided(e)], age: 0});
      }

      private function flushBonuses():void
      {
         var keep:Array = [];
         for each (var b:Object in bonuses)
         {
            if (b.age++ < 1)
            {
               keep.push(b);
               continue;
            }
            var args:Object = {names: Loc.andList(b.names), source: b.source, change: b.change, stat: b.stat};
            say(b.how == "lost" ? Loc.t("battle.bonus_lost", args)
               : b.how == "gained" ? Loc.t("battle.bonus_gained", args) : Loc.t("battle.bonus_change", args));
         }
         bonuses = keep;
      }

      private function moved(e:IBattleEntity, now:Object):void
      {
         say(Loc.t("battle.moves", {name: Units.sided(e), where: Grid.coords(now.x, now.y)}));
         if (e == Battle.actor && Battle.canStrike && Battle.inRange().length)
            say(Loc.t("battle.now_in_range", {names: Units.names(Battle.inRange())}));
      }

      private function changed(e:IBattleEntity, old:Object, now:Object):void
      {
         var parts:Array = [];
         for each (var type:StatType in [StatType.STRENGTH, StatType.ARMOR, StatType.WILLPOWER])
         {
            var key:String = type.name.toLowerCase();
            var delta:int = now[key] - old[key];
            if (!delta)
               continue;
            // A bonus coming or going (Shield Wall next to an ally) isn't damage.
            var bonus:int = now.mods[key] - old.mods[key];
            var hurt:int = delta - bonus;
            var left:int = Math.max(0, now[key]);
            // What the acting unit spends is the player's own doing.
            if (hurt && !(type == StatType.WILLPOWER && hurt < 0 && e == Battle.actor))
               parts.push(hurt < 0 ? Loc.t("battle.loses", {stat: Units.statName(type), amount: -hurt, left: left})
                  : Loc.t("battle.gains", {stat: Units.statName(type), amount: hurt, left: left}));
            if (bonus && now.alive)
               holdBonus(e, type, bonus, old, now);
         }
         var unit:Boolean = Battle.isUnit(e);
         if (old.alive && !now.alive)
            say(Loc.list([Units.sided(e), Loc.list(parts), Loc.t(unit ? "battle.falls" : "battle.destroyed")]));
         else if (parts.length)
            say(Loc.list([Units.sided(e), Loc.list(parts)]));
         if (!now.alive)
            return;
         var gained:Array = now.effects.filter(function(n:String, i:int, a:Array):Boolean { return old.effects.indexOf(n) < 0; });
         var lost:Array = old.effects.filter(function(n:String, i:int, a:Array):Boolean { return now.effects.indexOf(n) < 0; });
         if (gained.length)
            say(Loc.t("battle.effect_on", {name: Units.sided(e), effects: Loc.list(gained)}));
         if (lost.length)
            say(Loc.t("battle.effect_off", {name: Units.sided(e), effects: Loc.list(lost)}));
      }

      /**
       * What a bonus came from, {name, how}: the effects that went ("lost"),
       * else those that came ("gained"), else those there all along ("same").
       * Sources repeat a name once per effect, so losing one of two Shield
       * Walls counts as lost.
       */
      private static function source(before:Array, after:Array):Object
      {
         var gone:Array = without(before, after);
         var come:Array = without(after, before);
         if (gone.length && !come.length)
            return {name: Loc.andList(gone), how: "lost"};
         if (come.length && !gone.length)
            return {name: Loc.andList(come), how: "gained"};
         var all:Array = unique(gone.concat(come));
         if (!all.length)
            all = unique(before);
         return {name: all.length ? Loc.andList(all) : Loc.t("battle.bonus"), how: "same"};
      }

      /** The names in a that b has fewer of, each once. */
      private static function without(a:Array, b:Array):Array
      {
         var rest:Array = b.concat();
         var out:Array = [];
         for each (var n:String in a)
         {
            var i:int = rest.indexOf(n);
            if (i >= 0)
               rest.splice(i, 1);
            else if (out.indexOf(n) < 0)
               out.push(n);
         }
         return out;
      }

      private static function unique(a:Array):Array
      {
         var out:Array = [];
         for each (var n:String in a)
            if (out.indexOf(n) < 0)
               out.push(n);
         return out;
      }

      /**
       * The name of an ability set off by another. Responses often have none
       * of their own; they're named after the passive behind them
       * (abl_returnthefavor_response is pas_returnthefavor, Return the Favor).
       */
      private static function responseName(id:String, name:String):String
      {
         if (Units.named(name))
            return Text.plain(name);
         var m:Array = id ? id.match(/^_?abl_(.+?)(_response)?$/) : null;
         var passive:String = m ? Game.locale.translate(LocaleCategory.ABILITY, "pas_" + m[1], true) : null;
         return Units.named(passive) ? Text.plain(passive) : null;
      }

      private function objectives():void
      {
         if (!board._scenario)
            return;
         for each (var o:BattleObjective in board._scenario.objectives)
            if (o._complete && !done[o])
            {
               done[o] = true;
               say(Loc.t("battle.objective_done", {name: objective(o)}));
            }
      }

      public static function objective(o:BattleObjective):String
      {
         return Text.plain(Game.locale.translate(LocaleCategory.BATTLE_OBJ, o.def.token));
      }

      public static function objectiveText(o:BattleObjective):String
      {
         return Text.plain(Game.locale.translate(LocaleCategory.BATTLE_OBJ, o.def.token + "_desc"));
      }

      /** What units call out, shown in bubbles over their heads. */
      private function speechBubbles():void
      {
         var p:DisplayObjectContainer = Battle.page;
         for (var i:int = 0; p && i < p.numChildren; i++)
         {
            var b:DisplayObjectContainer = p.getChildAt(i) as DisplayObjectContainer;
            if (!(b is IGuiSpeechBubble) || bubbles[b])
               continue;
            bubbles[b] = true;
            var parts:Array = [];
            for each (var tf:TextField in UiScan.texts(b))
               parts.push(Text.clean(tf.text));
            say(Loc.list(parts));
         }
      }

      private function listen(e:IBattleEntity):void
      {
         for (var type:String in WORDS)
            e.addEventListener(type, onWord);
      }

      private function unlisten(e:IBattleEntity):void
      {
         for (var type:String in WORDS)
            e.removeEventListener(type, onWord);
      }

      private function onWord(ev:BattleEntityEvent):void
      {
         try
         {
            if (!board || board.fake || manager.faking || !Battle.present(ev.entity))
               return;
            say(Loc.t("battle.word." + WORDS[ev.type], {name: Units.sided(ev.entity)}));
         }
         catch (err:Error)
         {
            Log.error("battle event failed", err);
         }
      }

      private function onAbility(ev:BattleAbilityEvent):void
      {
         try
         {
            var a:IBattleAbility = ev.ability;
            if (!board || board.fake || manager.faking || a.fake || !a.caster || !Battle.present(a.caster))
               return;
            // The game reports each one again when it's done.
            if (!a.executing || a.def.tag == BattleAbilityTag.PASSIVE)
               return;
            // The walk that led up to it comes first.
            if (turn)
               compare();
            var who:String = Units.sided(a.caster);
            var targets:Array = [];
            for each (var t:IBattleEntity in a.targetSet.targets)
               if (t && t != a.caster)
                  targets.push(Units.name(t));
            Log.info("ability " + a.def.id + " " + a.def.tag + " by " + a.caster.id + (a.parent ? " from " + a.parent.def.id : ""));
            if (a.def.id == "abl_rest")
               say(Loc.t("battle.rests", {name: who}));
            else if (a.def.tag == BattleAbilityTag.ATTACK_STR && targets.length)
               say(Loc.t("battle.attacks", {name: who, target: Loc.andList(targets)}));
            else if (a.def.tag == BattleAbilityTag.ATTACK_ARM && targets.length)
               say(Loc.t("battle.breaks", {name: who, target: Loc.andList(targets)}));
            else if (a.def.tag == BattleAbilityTag.SPECIAL && !a.parent && a.def.name)
               say(Loc.t(targets.length ? "battle.uses_on" : "battle.uses",
                  {name: who, ability: Text.plain(a.def.name), target: Loc.andList(targets)}));
            // Set off by something else: Return the Favor answering an attack.
            else if (a.parent && responseName(a.def.id, a.def.name))
               say(Loc.t(targets.length ? "battle.uses_on" : "battle.uses",
                  {name: who, ability: responseName(a.def.id, a.def.name), target: Loc.andList(targets)}));
         }
         catch (err:Error)
         {
            Log.error("battle event failed", err);
         }
      }
   }
}
