package bsa.battle
{
   import bsa.core.Game;
   import bsa.core.Text;
   import bsa.loc.Loc;
   import engine.ability.IAbilityDefLevel;
   import engine.ability.IAbilityDefLevels;
   import engine.battle.ability.def.BattleAbilityDef;
   import engine.battle.ability.def.BattleAbilityTag;
   import engine.battle.ability.effect.model.Effect;
   import engine.battle.ability.effect.model.EffectPhase;
   import engine.battle.ability.effect.op.model.Op;
   import engine.battle.ability.effect.op.model.Op_IntStatMod;
   import engine.battle.ability.effect.model.IEffect;
   import engine.battle.ability.model.BattleAbility;
   import engine.battle.ability.model.IBattleAbility;
   import engine.battle.ability.model.StatChangeData;
   import engine.ability.def.AbilityDefLevel;
   import engine.battle.ability.def.BattleAbilityDefLevels;
   import engine.battle.board.model.BattleBoard;
   import engine.battle.board.model.IBattleBoardTrigger;
   import engine.battle.board.model.IBattleEntity;
   import engine.entity.def.IEntityDef;
   import engine.core.locale.LocaleCategory;
   import engine.entity.def.IEntityClassDef;
   import engine.ability.IAbilityDef;
   import engine.stat.def.StatType;
   import engine.stat.model.Stat;
   import flash.utils.Dictionary;

   /** How the mod speaks units, their numbers and what lies on the ground. */
   public class Units
   {
      private static var board:BattleBoard;

      private static var numbers:Dictionary;

      /** Units counted so far by side and name, to number those that share one. */
      private static var counts:Object;

      /** The game's names as speech, cleaned once: names are polled for every unit many times a second. */
      private static var labels:Dictionary = new Dictionary();

      public static function label(raw:String):String
      {
         if (!raw)
            return "";
         var out:String = labels[raw];
         if (out == null)
            labels[raw] = out = Text.plain(raw);
         return out;
      }

      /** A unit's name, numbered when its side has several of that name ("Raider 2"). */
      public static function name(e:IBattleEntity):String
      {
         if (board != Battle.board)
         {
            board = Battle.board;
            numbers = new Dictionary(true);
            counts = {};
         }
         if (!Battle.isUnit(e))
            return thing(e);
         var text:String = label(ownName(e));
         if (!board)
            return text;
         if (!(e in numbers))
         {
            var all:Array = [];
            for each (var u:IBattleEntity in board.entities)
               if (Battle.isUnit(u) && !(u in numbers))
                  all.push(u);
            all.sortOn("numericId", Array.NUMERIC);
            for each (u in all)
               numbers[u] = counts[key(u)] = int(counts[key(u)]) + 1;
         }
         return counts[key(e)] > 1 ? Loc.t("battle.numbered", {name: text, number: numbers[e]}) : text;
      }

      /**
       * The game's name for a unit. Some units in the later games have no
       * string of their own and the game shows the raw token ("{ENTITY:
       * bandit_lancer}"); the mod finds the nearest string, else the class's.
       */
      private static function ownName(e:IBattleEntity):String
      {
         var n:String = Loc.entity(e.name);
         if (n && n.charAt(0) != "{")
            return n;
         var cls:IEntityClassDef = e.def ? e.def.entityClass : null;
         return cls && cls.name ? Loc.entity(cls.name) : n;
      }

      /** The kinds of object the game places on boards, by a word in their class id. */
      private static const THINGS:Array = ["pole", "column", "brazier", "rock"];

      /**
       * An object on the board: the game's own name if it has one, else the
       * mod's for its kind. Banner Saga 1's objects have no names, and the
       * game would show a raw id or a placeholder.
       */
      private static function thing(e:IBattleEntity):String
      {
         var cls:IEntityClassDef = e.def ? e.def.entityClass : null;
         var id:String = cls ? cls.id : e.def ? e.def.id : e.id;
         var own:String = Game.locale.translate(LocaleCategory.ENTITY, "ent_" + id, true);
         if (own)
            return label(own);
         for each (var kind:String in THINGS)
            if (id && id.indexOf(kind) >= 0)
               return Loc.t("object." + kind);
         return Loc.t("object.obstacle");
      }

      private static function key(e:IBattleEntity):String
      {
         return e.team + ":" + e.name;
      }

      /** "enemy Raider 2"; the player's own side goes unsaid. */
      public static function sided(e:IBattleEntity):String
      {
         var n:String = name(e);
         // Some are called that already ("Enemy Raider").
         var word:String = Text.clean(Loc.t("battle.enemy", {name: ""})).toLowerCase();
         return Battle.isEnemy(e) && n.toLowerCase().indexOf(word) != 0 ? Loc.t("battle.enemy", {name: n}) : n;
      }

      public static function names(list:*):String
      {
         var out:Array = [];
         for each (var e:IBattleEntity in list)
            out.push(name(e));
         return Loc.list(out);
      }

      /** "strength 11 of 14"; just the number when it hasn't dropped. */
      public static function stat(e:IBattleEntity, type:StatType):String
      {
         var s:Stat = e.stats ? e.stats.getStat(type, false) : null;
         if (!s)
            return null;
         var vars:Object = {stat: statName(type), value: s.value, max: s.original};
         return Loc.t(s.value >= s.original ? "battle.stat" : "battle.stat_of", vars);
      }

      public static function statName(type:StatType):String
      {
         return Loc.game(type.name.toLowerCase()).toLowerCase();
      }

      /** Strength and armor, and willpower for the player's own. */
      public static function condition(e:IBattleEntity):String
      {
         return Loc.list([stat(e, StatType.STRENGTH), stat(e, StatType.ARMOR),
            Battle.isUnit(e) && !Battle.isEnemy(e) ? stat(e, StatType.WILLPOWER) : null]);
      }

      /** A roster hero's strength, armor and willpower before battle. */
      public static function heroCondition(who:IEntityDef):String
      {
         var out:Array = [];
         for each (var type:StatType in [StatType.STRENGTH, StatType.ARMOR, StatType.WILLPOWER])
            if (who.stats && who.stats.getStat(type, false))
               out.push(Loc.t("battle.stat", {stat: statName(type), value: who.stats.getValue(type)}));
         return Loc.list(out);
      }

      /** Whether the game's name for something is a real one, not a missing-string placeholder. */
      public static function named(text:String):Boolean
      {
         return text && label(text).charAt(0) != "{";
      }

      /**
       * What each effect adds to a unit's stats, the unshown ones too (Shield
       * Wall's bonus): {stat key: {effect name: amount}}. Shield Wall from two
       * neighbours counts twice. Unnamed effects count as the plain "bonus".
       */
      public static function bonuses(e:IBattleEntity):Object
      {
         var out:Object = {};
         if (e.effects)
            for each (var f:IEffect in e.effects.effects)
            {
               var fx:Effect = f as Effect;
               if (!fx || f.phase.index >= EffectPhase.REMOVED.index)
                  continue;
               // Shield Wall's bonus has no name; the passive that set it off does.
               var a:IBattleAbility = f.ability;
               while (a && !named(a.def.name))
                  a = a.parent;
               var name:String = a ? label(a.def.name) : Loc.t("battle.bonus");
               for each (var op:Op in fx.ops)
               {
                  if (!(op is Op_IntStatMod) || !op.def.params.amount)
                     continue;
                  var key:String = String(op.def.params.stat).toLowerCase();
                  var by:Object = out[key] ||= {};
                  by[name] = (by[name] || 0) + int(op.def.params.amount);
               }
            }
         return out;
      }

      public static function effects(e:IBattleEntity):Array
      {
         var out:Array = [];
         if (e.effects)
            for each (var f:IEffect in e.effects.effects)
            {
               if (f.phase.index >= EffectPhase.REMOVED.index || !f.ability.def.iconBuffUrl)
                  continue;
               var n:String = label(f.ability.def.name);
               if (n && out.indexOf(n) < 0)
                  out.push(n);
            }
         return out;
      }

      /** A trigger's own words, as the game's tooltip has them. */
      public static function trigger(t:IBattleBoardTrigger):String
      {
         if (t.def.stringId)
            return Text.plain(Game.locale.translateEncodedToken(t.def.stringId, false));
         var out:Array = [];
         for each (var a:IAbilityDef in t.getDisplayAbilities())
            if (a.name)
               out.push(Text.plain(a.name));
         return Loc.list(out);
      }

      /** The special abilities a unit has, at the rank it has them. */
      public static function specials(e:IBattleEntity):Vector.<BattleAbilityDef>
      {
         var out:Vector.<BattleAbilityDef> = new Vector.<BattleAbilityDef>();
         var list:BattleAbilityDefLevels = e.def.actives as BattleAbilityDefLevels;
         if (list)
            for each (var l:AbilityDefLevel in list.getAbilityDefLevelsByTag(BattleAbilityTag.SPECIAL))
               if (l.level > 0)
                  out.push(l.def.getAbilityDefForLevel(Math.min(l.level, l.def.maxLevel)) as BattleAbilityDef);
         return out;
      }

      /** Everything about a unit, one line per fact, for the details list. */
      public static function details(e:IBattleEntity):Array
      {
         var out:Array = [];
         for each (var type:StatType in [StatType.STRENGTH, StatType.ARMOR, StatType.WILLPOWER, StatType.EXERTION, StatType.ARMOR_BREAK])
            out.push(stat(e, type));
         out.push(Loc.t("battle.movement", {value: e.stats.getValue(StatType.MOVEMENT)}));
         var active:Array = effects(e);
         if (active.length)
            out.push(Loc.t("battle.affected", {effects: Loc.list(active)}));
         for each (var d:BattleAbilityDef in specials(e))
            out.push(ability(d));
         var passives:IAbilityDefLevels = e.def.passives;
         for (var i:int = 0; passives && i < passives.numAbilities; i++)
         {
            var l:IAbilityDefLevel = passives.getAbilityDefLevel(i);
            if (l.level > 0 && l.def.name && e.effects && e.effects.hasBattleAbilitiesByDef(l.def as BattleAbilityDef))
               out.push(Loc.t("battle.described", {name: Text.plain(l.def.name), text: Text.plain(l.def.descriptionBrief)}));
         }
         if (e.item)
            out.push(Loc.t("battle.described", {name: Text.plain(e.item.def.name), text: Text.plain(e.item.def.brief)}));
         return out.filter(function(s:*, n:int, a:Array):Boolean
         {
            return s != null && s != "";
         });
      }

      public static function ability(d:BattleAbilityDef):String
      {
         return Loc.t("battle.described", {name: Text.plain(d.name), text: Text.plain(d.descriptionBrief)});
      }

      /**
       * What one of the acting unit's two attacks would do to a target, by
       * the game's own trial run: {id, def, amount, armor, miss, stars}, or
       * null when it can't be used. Only call when the player can act.
       */
      public static function attack(tag:BattleAbilityTag, target:IBattleEntity, stars:int = 0):Object
      {
         var me:IBattleEntity = Battle.actor;
         var list:BattleAbilityDefLevels = me.def.attacks as BattleAbilityDefLevels;
         var type:StatType = tag == BattleAbilityTag.ATTACK_STR ? StatType.STRENGTH : StatType.ARMOR;
         for each (var l:AbilityDefLevel in list.getAbilityDefLevelsByTag(tag))
         {
            var d:BattleAbilityDef = l.def.getAbilityDefForLevel(stars + 1) as BattleAbilityDef;
            var change:StatChangeData = new StatChangeData();
            if (d && BattleAbility.getStatChange(d, me, type, change, target, null) && change.amount >= 0)
               return {id: l.def.id, amount: change.amount, armor: type == StatType.STRENGTH ? change.other : 0,
                  miss: type == StatType.STRENGTH ? change.missChance : 0, max: l.def.maxLevel - 1};
         }
         return null;
      }

      /** "strength attack 5, 20 percent miss". */
      public static function attackText(tag:BattleAbilityTag, a:Object):String
      {
         return Loc.list([
            Loc.t(tag == BattleAbilityTag.ATTACK_STR ? "battle.attack_strength" : "battle.attack_armor", {amount: a.amount}),
            a.armor > 0 ? Loc.t("battle.also_armor", {amount: a.armor}) : null,
            a.miss > 0 ? Loc.t("battle.hit_chance", {percent: 100 - a.miss}) : null]);
      }
   }
}
