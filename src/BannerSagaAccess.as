package
{
   import bsa.battle.Battle;
   import engine.stat.def.StatType;
   import engine.entity.def.IEntityDef;
   import engine.battle.board.model.IBattleEntity;
   import bsa.core.ExitGuard;
   import bsa.core.MouseMode;
   import bsa.core.Game;
   import bsa.core.Log;
   import bsa.core.Settings;
   import bsa.core.Speech;
   import bsa.core.UpdateCheck;
   import bsa.dev.DevCommands;
   import bsa.dev.DevDump;
   import bsa.dev.DevMute;
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.input.Keys;
   import bsa.loc.Loc;
   import bsa.screens.ScreenManager;
   import bsa.ui.Navigator;
   import flash.display.DisplayObjectContainer;
   import flash.display.Sprite;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * The mod's document class. The boot loader (boot/BsaBoot.as) calls
    * bsaInit after loading this SWF and
    * bsaShutdown before unloading it. Everything the mod hooks is undone in
    * bsaShutdown, so a reload leaves nothing doubled.
    */
   public class BannerSagaAccess extends Sprite
   {
      private var main:DisplayObjectContainer;

      private var reload:Function;

      private var stage_:Stage;

      private var nav:Navigator;

      private var commands:DevCommands;

      /** first: the launch's first load, not a reload. */
      public function bsaInit(main:DisplayObjectContainer, reload:Function, first:Boolean = true):void
      {
         this.main = main;
         this.reload = reload;
         stage_ = main.stage;
         Log.info("Banner Saga Access " + UpdateCheck.VERSION + " loaded");
         Game.init(stage_);
         Loc.init();
         Settings.load();
         Keys.load();
         DevMute.load();
         Speech.start();
         ExitGuard.start();
         MouseMode.start();
         if (first)
         {
            Speech.say(Loc.t("mod.version", {version: UpdateCheck.VERSION}));
            if (!Speech.muted)
               UpdateCheck.schedule();
         }
         stage_.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true, 1000);
         nav = new Navigator(stage_, new ScreenManager(stage_));
         commands = new DevCommands(command);
      }

      public function bsaShutdown():void
      {
         if (commands)
            commands.dispose();
         commands = null;
         UpdateCheck.stop();
         DevMute.keep();
         ExitGuard.stop();
         MouseMode.stop();
         if (nav)
            nav.dispose();
         nav = null;
         if (stage_)
            stage_.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
         Speech.stop();
         Log.info("Banner Saga Access unloaded");
      }

      /** Development keys, ahead of the navigator and the game. */
      private function onKeyDown(e:KeyboardEvent):void
      {
         var action:String = Keymap.dev(e);
         if (!action)
            return;
         e.stopImmediatePropagation();
         dev(action);
      }

      private function dev(action:String):Boolean
      {
         switch (action)
         {
            case Action.RELOAD:
               reload();
               return true;
            case Action.DUMP:
               DevDump.dump(stage_);
               return true;
         }
         return false;
      }

      /** A line from the development command file (see DevCommands). */
      private function command(line:String):Boolean
      {
         if (dev(line))
            return true;
         switch (line)
         {
            case "tree":
               DevDump.tree(stage_, 0, 4);
               return true;
            case "where":
               Log.info(nav.where);
               return true;
            case "win":
               // Kills every enemy, to get to what comes after a battle.
               if (Battle.fsm)
                  Battle.fsm.killall();
               return true;
            case "kill":
               // Kills one enemy, as the acting unit.
               for each (var foe:IBattleEntity in Battle.entities())
                  if (Battle.isEnemy(foe) && foe.alive)
                  {
                     Battle.fsm.killOneTarget(foe);
                     break;
                  }
               return true;
         }
         // "rank <id> <n>": sets a hero's rank, to reach what higher ranks offer.
         var r:Array = line.match(/^rank (\w+) (\d+)$/);
         if (r)
         {
            var hero:IEntityDef = Game.config.saga.caravan.legend.roster.getEntityDefById(r[1]);
            if (hero)
               hero.stats.setBase(StatType.RANK, int(r[2]));
            return hero != null;
         }
         // "var <name> [value]": logs a saga variable, or sets it first.
         var v:Array = line.match(/^var (\S+)(?: (\S+))?$/);
         if (v && Game.config.saga)
         {
            if (v[2] != null)
               Game.config.saga.setVar(v[1], v[2] == "true" ? true : v[2] == "false" ? false : isNaN(Number(v[2])) ? v[2] : Number(v[2]));
            Log.info("var " + v[1] + " = " + Game.config.saga.getVarInt(v[1]) + " / " + Game.config.saga.getVarBool(v[1]));
            return true;
         }
         // "happen <id>": runs one of the saga's happenings, to reach what it
         // leads to. Only while achievements are suppressed (a dev cheat, as
         // "win" is, sets that), so a test never uploads a leaderboard score.
         var h:Array = line.match(/^happen (\S+)$/);
         if (h && Game.config.saga)
         {
            if (!Game.config.saga.isAchievementsSuppressed)
            {
               Log.info("happen refused: achievements are not suppressed (use win first)");
               return true;
            }
            Log.info("happen " + h[1] + ": " + (Game.config.saga.executeHappeningById(h[1], null, null) != null));
            return true;
         }
         // "party <id> ...": puts heroes in the battle party.
         if (line.indexOf("party ") == 0)
         {
            for each (var id:String in line.split(" ").slice(1))
               Game.config.saga.caravan.legend.party.addMember(id);
            return true;
         }
         // "update": asks GitHub for the latest release now; "update <version>"
         // plays that answer.
         if (line == "update")
         {
            UpdateCheck.start();
            return true;
         }
         if (line.indexOf("update ") == 0)
         {
            UpdateCheck.receive(line.substr(7));
            return true;
         }
         // "hold <name>": a key held down long enough to repeat twice.
         var held:Boolean = line.indexOf("hold ") == 0;
         if (held)
            line = "key " + line.substr(5);
         // "key <name>": a key press inside the game, through the mod's and
         // the game's own keyboard handlers, as if typed. "key ctrl+shift+u"
         // holds modifiers; "key slash #" types a character of another layout.
         var m:Array = line.match(/^key ((?:(?:ctrl|shift|alt)\+)*)(\w+)(?: (\S))?$/);
         if (m)
         {
            var code:* = Keyboard[String(m[2]).toUpperCase()];
            if (code === undefined)
               return false;
            var typed:uint = m[3] ? String(m[3]).charCodeAt(0) : 0;
            var ctrl:Boolean = m[1].indexOf("ctrl") >= 0;
            var alt:Boolean = m[1].indexOf("alt") >= 0;
            var shift:Boolean = m[1].indexOf("shift") >= 0;
            var target:* = stage_.focus || stage_;
            for (var n:int = held ? 3 : 1; n > 0; n--)
               target.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, typed, uint(code), 0, ctrl, alt, shift));
            // The press can have moved the game's focus.
            target = stage_.focus || stage_;
            target.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, typed, uint(code), 0, ctrl, alt, shift));
            return true;
         }
         return nav.run(line);
      }
   }
}
