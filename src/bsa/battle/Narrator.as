package bsa.battle
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.UiScan;
   import engine.ability.IAbilityDefLevel;
   import engine.ability.IAbilityDefLevels;
   import engine.battle.ability.def.BattleAbilityTag;
   import engine.battle.ability.model.BattleAbilityEvent;
   import engine.battle.ability.model.BattleAbilityManager;
   import engine.battle.ability.model.IBattleAbility;
   import engine.battle.board.model.BattleBoard;
   import engine.battle.board.model.BattleObjective;
   import engine.battle.board.model.IBattleEntity;
   import engine.battle.wave.BattleWaves;
   import engine.battle.fsm.state.BattleStateWaveRedeploy;
   import engine.battle.fsm.state.BaseBattleState;
   import engine.battle.entity.model.BattleEntityEvent;
   import engine.battle.fsm.BattleTurn;
   import engine.battle.fsm.BattleTurnOrder;
   import engine.core.locale.LocaleCategory;
   import engine.gui.IGuiSpeechBubble;
   import engine.stat.def.StatType;
   import engine.stat.model.Stat;
   import engine.stat.model.StatEvent;
   import flash.utils.getTimer;
   import flash.display.DisplayObjectContainer;
   import flash.text.TextField;
   import flash.utils.Dictionary;
   import bsa.core.Game;

   /**
    * Says what happens in the battle, queued behind whatever is being read,
    * and keeps it as a log. Turns, moves, losses and deaths are found by
    * comparing the board with the last poll; attacks and deflections, which
    * leave no trace, through the game's events.
    *
    * An ability and everything it sets off (each blow of Bloody Flail, a
    * Return the Favor answering each one) is a chain, said once it has all
    * resolved: who used what on whom, allies joining in on the same target,
    * who moved, what the targets lost in all and in how many hits, the
    * responses with how often they came, then everyone else's changes.
    */
   public class Narrator
   {
      private static const LOG_SIZE:int = 60;

      private static var STATS:Array = [StatType.STRENGTH, StatType.ARMOR, StatType.WILLPOWER];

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

      /** The chain resolving now, or null: {lead, caster, targets, hits, words, responses, started}. */
      private var chain:Object;

      /** Closing a chain: moves are said first, stats still held. */
      private var movesOnly:Boolean;

      /** Closing a chain: blows each unit took, said with its losses when more than one. */
      private var hitCounts:Dictionary;

      /** Closing a chain: whose willpower spent is their own doing, though the turn may have passed on. */
      private var spender:IBattleEntity;

      /** Closing a chain: units answering it with a passive of their own (Back Off), by what they did. */
      private var ownUses:Dictionary;

      /** Stat losses this close together are one blow. */
      private static const HIT_MS:int = 50;

      /** A chain that never reports its end is said after this long. */
      private static const CHAIN_MS:int = 20000;

      /** The turn each special ability was used on, to tell a trap going off later (Rain of Arrows) from its own blows. */
      private var usedOn:Object = {};

      /**
       * Effects not worth saying until the turn changes: a unit gaining the
       * ability it just used, or losing the trap that just went off: [{unit, name, how}].
       */
      private var quiet:Array = [];

      /** Passives' unnamed parts (Heavy Impact's splash) to what they add up to: ability to {name, caster, struck}. */
      private var passives:Dictionary = new Dictionary(true);

      /** The ability last aimed at each unit, which the next blow it takes comes from: unit to ability. */
      private var aimed:Dictionary = new Dictionary(true);

      /** Each unit's strength and armor, to count hits: stat to unit. */
      private var statOwners:Dictionary = new Dictionary();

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
         statOwners = new Dictionary();
         bonuses = [];
         usedOn = {};
         quiet = [];
         passives = new Dictionary(true);
         aimed = new Dictionary(true);
         chain = null;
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
            {
               if (chain)
                  closeChain();
               else
                  compare();
            }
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
         if (chain && chainDone())
            closeChain();
         else
            compare();
         objectives();
         wavePhase();
         nextTurn();
         timeRunningOut();
      }

      /** The turn last warned that its time is running out. */
      private var warned:BattleTurn;

      /** With a turn timer (an arena rule), warns once when 10 seconds are left. */
      private function timeRunningOut():void
      {
         var s:BaseBattleState = Battle.fsm.current as BaseBattleState;
         if (!s || !s.timeoutMs || !Battle.myTurn || warned == Battle.turn)
            return;
         if (s.timeoutRemainingMs <= 10000)
         {
            warned = Battle.turn;
            say(Loc.t("battle.time_low", {count: Math.ceil(s.timeoutRemainingMs / 1000)}));
         }
      }

      /** "60 seconds" when the turn has a time limit, else null. */
      private static function timeLimit():String
      {
         var s:BaseBattleState = Battle.fsm.current as BaseBattleState;
         return s && s.timeoutMs ? Loc.t("battle.time_limit", {count: Math.round(s.timeoutMs / 1000)}) : null;
      }

      /** Between waves: "choice", then "assemble"; else null. */
      private var phase:String;

      /** Says when a wave is beaten and when the party for the next can be chosen. */
      private function wavePhase():void
      {
         var now:String = Battle.waveChoice ? "choice" : Battle.assembling ? "assemble" : null; // loc-ok: internal key
         if (now == phase)
            return;
         phase = now;
         if (now == "choice") // loc-ok: internal key
            say(Loc.t("battle.wave_won", {number: Battle.board.waves.waveNumber}));
         else if (now == "assemble") // loc-ok: internal key
            say(Loc.list([Loc.t("battle.wave_assemble"), Battle.waveText()]));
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
            // Survival and some arena battles keep it on from the start.
            if (pillage)
               say(Loc.t(Battle.turn ? "battle.pillage" : "battle.pillage_mode"));
         }
         var t:BattleTurn = Battle.turn;
         if (!t || t == turn || !t.entity)
            return;
         quiet = [];
         if (t.entity.playerControlled)
         {
            if (!Battle.myTurn)
               return;
            turn = t;
            onTurn(t.entity);
            say(Loc.list([Loc.t("battle.your_turn", {name: Units.name(t.entity)}), Units.condition(t.entity), Loc.list(Units.effects(t.entity)),
               waveNews(), timeLimit()]));
            return;
         }
         turn = t;
         if (Battle.present(t.entity))
            say(Loc.t("battle.turn", {name: Units.sided(t.entity)}));
      }

      private var wave:int;

      /** In a battle fought in waves: a new wave's number, else the turns left once they run low. */
      private function waveNews():String
      {
         var b:BattleBoard = Battle.board;
         var w:BattleWaves = b ? b.waves : null;
         if (!w || !w.wave)
            return null;
         if (w.waveNumber != wave)
         {
            wave = w.waveNumber;
            return Battle.waveText();
         }
         return w.wave.turnsRemaining <= w.wave.lowTurnWarning ? Battle.turnsLeft() : null;
      }

      /**
       * Speaks what changed on each unit since the last poll. While a chain
       * resolves, nothing is said and the units keep how they were before
       * it, so the chain's end says the net change. first: units to report
       * before the rest, then between() is called.
       */
      private function compare(first:Array = null, between:Function = null):void
      {
         // Until the first turn, units are still being set up.
         var settled:Boolean = turn != null;
         // A walk past allies turns bonuses like Shield Wall on and off at
         // every step: stats wait until everyone has stopped, then the net
         // change is said once.
         var walking:Boolean = false;
         var e:IBattleEntity;
         for each (e in board.entities)
            if (e.mobility && e.mobility.moving)
               walking = true;
         var holding:Boolean = chain != null || movesOnly;
         var units:Array = [];
         var listed:Dictionary = new Dictionary();
         for each (e in first)
            if (!listed[e])
            {
               listed[e] = true;
               units.push(e);
            }
         var split:int = units.length;
         for each (e in board.entities)
            if (!listed[e])
            {
               listed[e] = true;
               units.push(e);
            }
         for (var i:int = 0; i < units.length; i++)
         {
            if (i == split && between != null)
               between();
            e = units[i];
            if (!e.stats)
               continue;
            // A unit's own answer (Back Off's leap) is said before where it took them.
            if (movesOnly && ownUses && ownUses[e])
               continue;
            var old:Object = seen[e];
            var now:Object = {strength: e.stats.getValue(StatType.STRENGTH), armor: e.stats.getValue(StatType.ARMOR),
               willpower: e.stats.getValue(StatType.WILLPOWER), alive: e.alive, present: Battle.present(e),
               x: e.rect ? e.rect.left : 0, y: e.rect ? e.rect.front : 0,
               effects: Battle.isUnit(e) ? Units.effects(e) : [], bonuses: Units.bonuses(e), mods: {}};
            for each (var st:StatType in STATS)
            {
               var stat:Stat = e.stats.getStat(st, false);
               now.mods[st.name.toLowerCase()] = stat ? stat.modDelta : 0;
            }
            var moving:Boolean = e.mobility && e.mobility.moving;
            if (old && (moving || chain))
            {
               now.x = old.x;
               now.y = old.y;
            }
            if (old && (walking || holding))
            {
               now.alive = old.alive;
               now.present = old.present;
               now.strength = old.strength;
               now.armor = old.armor;
               now.willpower = old.willpower;
               now.effects = old.effects;
               now.bonuses = old.bonuses;
               now.mods = old.mods;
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
            var answer:Object = ownUses ? ownUses[e] : null;
            if (now.present && !old.present && now.alive && Battle.isUnit(e))
               say(Loc.t("battle.appears", {name: Units.sided(e), where: Grid.coords(now.x, now.y)}));
            else if (answer)
            {
               // What it took, then its answer, then where that took it.
               changed(e, old, now);
               say(times(answer));
               if (now.present && (now.x != old.x || now.y != old.y) && now.alive)
                  moved(e, now);
               continue;
            }
            else if (now.present && (now.x != old.x || now.y != old.y) && now.alive)
               moved(e, now);
            changed(e, old, now);
         }
         if (units.length <= split && between != null)
            between();
         flushBonuses();
      }

      /** Everything the chain set off has resolved and nobody is still moving. */
      private function chainDone():Boolean
      {
         if (getTimer() - chain.started > CHAIN_MS)
            return true;
         if (manager.numIncompleteAbilities > 0)
            return false;
         for each (var e:IBattleEntity in board.entities)
            if (e.mobility && e.mobility.moving)
               return false;
         return true;
      }

      private function closeChain():void
      {
         var c:Object = chain;
         chain = null;
         say(c.trap ? trapLine(c) : c.lead);
         // Allies joining in (Alette's arrow at Mark Prey's target) belong to the move itself.
         for each (var j:Object in c.assists)
            say(times(j));
         for each (var w:Object in c.words)
            say(times(w));
         // Where the ability took anyone (Run Through's charge), then what it did.
         ownUses = c.ownUses;
         movesOnly = true;
         compare();
         movesOnly = false;
         spender = c.caster;
         hitCounts = c.hits;
         compare(c.targets, function():void
         {
            for each (var r:Object in c.responses)
               say(times(r));
            for each (var g:Object in c.passives)
               say(passiveLine(g));
         });
         spender = null;
         hitCounts = null;
         ownUses = null;
         // Bonuses the chain changed belong to it, not after the next turn.
         for each (var b:Object in bonuses)
            b.age = 1;
         flushBonuses();
      }

      /** A line, with how often it happened when more than once. */
      private static function times(o:Object):String
      {
         return o.count > 1 ? Loc.t("battle.times", {text: o.text, count: o.count}) : o.text;
      }

      /** Another unit of the caster's side acting on one of the chain's targets. */
      private function joins(a:IBattleAbility):Boolean
      {
         if (a.caster == chain.caster || a.caster.team != chain.caster.team)
            return false;
         for each (var t:IBattleEntity in a.targetSet.targets)
            if (chain.targets.indexOf(t) >= 0)
               return true;
         return false;
      }

      /** Adds a line to the chain's list, or counts it again. */
      private static function tally(list:Array, text:String):void
      {
         for each (var o:Object in list)
            if (o.text == text)
            {
               o.count++;
               return;
            }
         list.push({text: text, count: 1});
      }

      /**
       * A bonus that changed, by the effects behind it: one that grew or came
       * was gained, one that shrank or went was lost (losing one of two
       * Shield Walls too). Whatever no effect explains is a plain change.
       */
      private function holdBonuses(e:IBattleEntity, type:StatType, bonus:int, old:Object, now:Object):void
      {
         var key:String = type.name.toLowerCase();
         var before:Object = old.bonuses[key] || {};
         var after:Object = now.bonuses[key] || {};
         var names:Object = {};
         var name:String;
         for (name in before)
            names[name] = true;
         for (name in after)
            names[name] = true;
         var explained:int = 0;
         for (name in names)
         {
            var was:int = before[name] || 0;
            var cur:int = after[name] || 0;
            if (cur == was)
               continue;
            explained += cur - was;
            holdBonus(e, type, Math.abs(cur) > Math.abs(was) ? "gained" : "lost", name, cur - was); // loc-ok: internal keys
         }
         if (bonus != explained)
            holdBonus(e, type, "same", Loc.t("battle.bonus"), bonus - explained);
      }

      private function holdBonus(e:IBattleEntity, type:StatType, how:String, source:String, amount:int):void
      {
         var change:String = (amount > 0 ? "+" : "") + amount;
         var key:String = how + "|" + source + "|" + type.name + "|" + change;
         for each (var b:Object in bonuses)
            if (b.key == key)
            {
               b.names.push(Units.sided(e));
               return;
            }
         bonuses.push({key: key, how: how, source: source, stat: Units.statName(type), change: change,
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
            if (hurt && !(type == StatType.WILLPOWER && hurt < 0 && (e == Battle.actor || e == spender)))
               parts.push(hurt < 0 ? Loc.t("battle.loses", {stat: Units.statName(type), amount: -hurt, left: left})
                  : Loc.t("battle.gains", {stat: Units.statName(type), amount: hurt, left: left}));
            if (bonus && now.alive)
               holdBonuses(e, type, bonus, old, now);
         }
         // How many blows it took, with its losses (never on a line of its own).
         if (parts.length && hitCounts && hitCounts[e] > 1)
            parts.unshift(Loc.t("battle.hits", {count: hitCounts[e]}));
         var unit:Boolean = Battle.isUnit(e);
         if (old.alive && !now.alive)
            say(Loc.list([Units.sided(e), Loc.list(parts), Loc.t(unit ? "battle.falls" : "battle.destroyed")]));
         else if (parts.length)
            say(Loc.list([Units.sided(e), Loc.list(parts)]));
         if (!now.alive)
            return;
         var gained:Array = now.effects.filter(function(n:String, i:int, a:Array):Boolean { return old.effects.indexOf(n) < 0 && !hushed(e, n, "gained"); });
         var lost:Array = old.effects.filter(function(n:String, i:int, a:Array):Boolean { return now.effects.indexOf(n) < 0 && !hushed(e, n, "lost"); });
         if (gained.length)
            say(Loc.t("battle.effect_on", {name: Units.sided(e), effects: Loc.list(gained)}));
         if (lost.length)
            say(Loc.t("battle.effect_off", {name: Units.sided(e), effects: Loc.list(lost)}));
      }

      private function hushed(e:IBattleEntity, name:String, how:String):Boolean
      {
         for each (var q:Object in quiet)
            if (q.unit == e && q.name == name && q.how == how)
               return true;
         return false;
      }

      /** The ability that set this one off, and so on up, to the one the unit chose. */
      private static function root(a:IBattleAbility):IBattleAbility
      {
         while (a.parent)
            a = a.parent;
         return a;
      }

      /**
       * A special ability used on an earlier turn going off now: Rain of
       * Arrows when an enemy walks onto its tiles. Its own parts are unnamed.
       */
      private function trap(a:IBattleAbility):IBattleAbility
      {
         if (!a.parent || chain || Units.named(a.def.name))
            return null;
         var r:IBattleAbility = root(a);
         var when:Object = usedOn[a.caster.id + "|" + r.def.id];
         return r != a && r.def.tag == BattleAbilityTag.SPECIAL && when && when != Battle.turn && Units.named(r.def.name) ? r : null;
      }

      /** "enemy Raider sets off Oddleif's Rain of Arrows", by whoever it struck. */
      private static function trapLine(c:Object):String
      {
         var names:Array = [];
         for each (var t:IBattleEntity in c.targets)
            names.push(Units.sided(t));
         var args:Object = {name: Units.sided(c.caster), ability: c.ability, target: Loc.andList(names)};
         return names.length ? Loc.t("battle.trap", args) : Loc.t("battle.trap_alone", args);
      }

      /**
       * The name of a passive whose parts are named after it with more words:
       * abl_heavyimpact_damage is pas_heavyimpact, Heavy Impact;
       * abl_dredge_splinter_chain_start is pas_dredge_splinter, Splinter.
       */
      private static function passiveName(id:String):String
      {
         var m:Array = id ? id.match(/^_?abl_(.+)$/) : null;
         if (!m)
            return null;
         var words:Array = String(m[1]).split("_");
         while (words.length > 1)
         {
            words.pop();
            var n:String = Game.locale.translate(LocaleCategory.ABILITY, "pas_" + words.join("_"), true);
            if (Units.named(n))
               return Text.plain(n);
         }
         return null;
      }

      /** Whether something that set this ability off already goes by that name (Embolden's buff after Embolden). */
      private static function within(a:IBattleAbility, name:String):Boolean
      {
         for (var p:IBattleAbility = a.parent; p; p = p.parent)
            if (Units.named(p.def.name) && Text.plain(p.def.name) == name || responseName(p.def.id, p.def.name) == name
               || passiveName(p.def.id) == name)
               return true;
         return false;
      }

      /**
       * The unit a response belongs to when the game casts it as someone else:
       * Back Off's leap is cast by the attacker on the dredge whose passive
       * it is. Null when the caster's own passive set it off.
       */
      private static function responseOwner(a:IBattleAbility):IBattleEntity
      {
         var m:Array = a.def.id ? a.def.id.match(/^_?abl_(.+?)(_response)?$/) : null;
         if (!m)
            return null;
         var id:String = "pas_" + m[1];
         if (hasPassive(a.caster, id))
            return null;
         for each (var t:IBattleEntity in a.targetSet.targets)
            if (t && t != a.caster && hasPassive(t, id))
               return t;
         return null;
      }

      private static function hasPassive(e:IBattleEntity, id:String):Boolean
      {
         var p:IAbilityDefLevels = e && e.def ? e.def.passives : null;
         for (var i:int = 0; p && i < p.numAbilities; i++)
         {
            var l:IAbilityDefLevel = p.getAbilityDefLevel(i);
            if (l && l.def && l.def.id == id && l.level > 0)
               return true;
         }
         return false;
      }

      /** "Hakon's Heavy Impact hits enemy Dredge Grunt 1": whom a passive's blows landed on, or null. */
      private static function passiveLine(g:Object):String
      {
         var names:Array = [];
         for each (var t:IBattleEntity in g.struck)
            names.push(Units.sided(t));
         return names.length ? Loc.t("battle.passive_hits", {name: Units.sided(g.caster), ability: g.name, target: Loc.andList(names)}) : null;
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
         for each (var st:StatType in [StatType.STRENGTH, StatType.ARMOR])
         {
            var stat:Stat = e.stats.getStat(st, false);
            if (stat)
            {
               statOwners[stat] = e;
               stat.addEventListener(StatEvent.BASE_CHANGE, onStat);
            }
         }
      }

      private function unlisten(e:IBattleEntity):void
      {
         for (var type:String in WORDS)
            e.removeEventListener(type, onWord);
         for (var stat:* in statOwners)
            if (statOwners[stat] == e)
            {
               Stat(stat).removeEventListener(StatEvent.BASE_CHANGE, onStat);
               delete statOwners[stat];
            }
      }

      /** A blow landing: strength or armor taken, counted as a hit for the chain. */
      private function onStat(ev:StatEvent):void
      {
         if (!chain || !board || board.fake || manager.faking || !(ev.delta < 0))
            return;
         var e:IBattleEntity = statOwners[ev.target];
         if (!e)
            return;
         var g:Object = aimed[e] ? passives[aimed[e]] : null;
         if (g && e != g.caster && g.struck.indexOf(e) < 0)
            g.struck.push(e);
         // One blow taking strength and armor at once (Sundering Impact) is one hit.
         var at:int = getTimer();
         var last:Object = (chain.struck ||= new Dictionary())[e];
         chain.struck[e] = at;
         if (last == null || at - int(last) > HIT_MS)
            chain.hits[e] = (chain.hits[e] || 0) + 1;
      }

      private function onWord(ev:BattleEntityEvent):void
      {
         try
         {
            if (!board || board.fake || manager.faking || !Battle.present(ev.entity))
               return;
            var text:String = Loc.t("battle.word." + WORDS[ev.type], {name: Units.sided(ev.entity)});
            if (chain)
               tally(chain.words, text);
            else
               say(text);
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
            if (turn && !chain)
               compare();
            var who:String = Units.sided(a.caster);
            var targets:Array = [];
            var hit:Array = [];
            for each (var t:IBattleEntity in a.targetSet.targets)
               if (t && t != a.caster)
               {
                  targets.push(Units.name(t));
                  hit.push(t);
               }
            Log.info("ability " + a.def.id + " " + a.def.tag + " by " + a.caster.id + (a.parent ? " from " + a.parent.def.id : ""));
            // A trap's parts find whom it struck; it's said once it's done.
            if (chain && chain.trap && a.caster == chain.caster && !Units.named(a.def.name))
            {
               for each (t in hit)
                  if (chain.targets.indexOf(t) < 0)
                     chain.targets.push(t);
               return;
            }
            // The blows these units take next come from this ability.
            for each (t in hit)
               aimed[t] = a;
            // A passive's parts: whom they strike is said with the passive.
            var g:Object = a.parent ? passives[a.parent] : null;
            if (g)
            {
               passives[a] = g;
               return;
            }
            var passive:String = a.parent && !Units.named(a.def.name) && !responseName(a.def.id, a.def.name) ? passiveName(a.def.id) : null;
            if (passive && !within(a, passive))
            {
               g = {name: passive, caster: a.caster, struck: []};
               passives[a] = g;
               chain ||= {lead: null, caster: a.caster, targets: [], hits: new Dictionary(), words: [], assists: [],
                  responses: [], started: getTimer()};
               (chain.passives ||= []).push(g);
               return;
            }
            var sprung:IBattleAbility = trap(a);
            if (sprung)
            {
               var name:String = Text.plain(sprung.def.name);
               quiet.push({unit: a.caster, name: name, how: "lost"}); // loc-ok: internal key
               chain = {trap: true, ability: name, caster: a.caster, targets: hit, hits: new Dictionary(), words: [],
                  assists: [], responses: [], started: getTimer()};
               return;
            }
            if (!a.parent && a.def.tag == BattleAbilityTag.SPECIAL)
            {
               usedOn[a.caster.id + "|" + a.def.id] = Battle.turn;
               // Its effect on the user ("Oddleif: Rain of Arrows gained") is the use itself.
               quiet.push({unit: a.caster, name: Text.plain(a.def.name), how: "gained"}); // loc-ok: internal key
            }
            if (a.def.id == "abl_rest")
            {
               // Between waves the whole party rests at once.
               if (!(Battle.fsm.current is BattleStateWaveRedeploy))
                  say(Loc.t("battle.rests", {name: who}));
               return;
            }
            var text:String;
            if (a.def.tag == BattleAbilityTag.ATTACK_STR && targets.length)
               text = Loc.t("battle.attacks", {name: who, target: Loc.andList(targets)});
            else if (a.def.tag == BattleAbilityTag.ATTACK_ARM && targets.length)
               text = Loc.t("battle.breaks", {name: who, target: Loc.andList(targets)});
            else if (a.def.tag == BattleAbilityTag.SPECIAL && !a.parent && a.def.name)
               text = Loc.t(targets.length ? "battle.uses_on" : "battle.uses",
                  {name: who, ability: Text.plain(a.def.name), target: Loc.andList(targets)});
            // Set off by something else: Return the Favor answering an attack.
            // A target's own passive the game casts as the attacker (Back Off:
            // the dredge leaps away from whoever struck it) is the target's doing.
            var owner:IBattleEntity = null;
            if (!text && a.parent && responseName(a.def.id, a.def.name))
            {
               owner = responseOwner(a);
               if (owner)
               {
                  var others:Array = [];
                  for each (t in hit)
                     if (t != owner)
                        others.push(Units.name(t));
                  text = Loc.t(others.length ? "battle.uses_on" : "battle.uses",
                     {name: Units.sided(owner), ability: responseName(a.def.id, a.def.name), target: Loc.andList(others)});
               }
               else
                  text = Loc.t(targets.length ? "battle.uses_on" : "battle.uses",
                     {name: who, ability: responseName(a.def.id, a.def.name), target: Loc.andList(targets)});
            }
            if (!text)
               return;
            if (owner && chain)
            {
               var uses:Dictionary = chain.ownUses ||= new Dictionary();
               if (uses[owner] && uses[owner].text == text)
                  uses[owner].count++;
               else
                  uses[owner] = {text: text, count: 1};
               return;
            }
            // The rest of the ability itself (Run Through's final attack):
            // its blows are the hits. The caster's own passives answering it
            // (Embolden on a kill) are still said.
            if (chain && a.parent && a.caster == chain.caster && !responseName(a.def.id, a.def.name))
               return;
            // An ally of the caster acting on the same target joins the move; anything else answers it.
            if (chain)
               tally(joins(a) ? chain.assists : chain.responses, text);
            // Only an ability the game is still resolving has anything to wait for.
            else if (manager.numIncompleteAbilities > 0)
               chain = {lead: text, caster: a.caster, targets: hit, hits: new Dictionary(), words: [], assists: [],
                  responses: [], started: getTimer()};
            else
               say(text);
         }
         catch (err:Error)
         {
            Log.error("battle event failed", err);
         }
      }
   }
}
