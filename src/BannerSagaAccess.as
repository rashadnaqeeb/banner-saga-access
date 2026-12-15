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
   import bsa.dev.DevCommands;
   import bsa.dev.DevDump;
   import bsa.dev.DevMute;
   import bsa.input.Action;
   import bsa.input.Keymap;
   import bsa.loc.Loc;
   import bsa.screens.ScreenManager;
   import bsa.ui.Navigator;
   import flash.display.DisplayObjectContainer;
   import flash.display.Sprite;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.ui.Keyboard;

   /**
    * The mod's document class. The boot loader compiled into the game's SWF
    * (hooks/boot_members.as) calls bsaInit after loading this SWF and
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

      public function bsaInit(main:DisplayObjectContainer, reload:Function):void
      {
         this.main = main;
         this.reload = reload;
         stage_ = main.stage;
         Log.info("Banner Saga Access loaded");
         Game.init(stage_);
         Loc.init();
         Settings.load();
         DevMute.load();
         Speech.start();
         ExitGuard.start();
         MouseMode.start();
         Speech.say(Loc.t("mod.loaded"));
         stage_.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true, 1000);
         nav = new Navigator(stage_, new ScreenManager(stage_));
         commands = new DevCommands(command);
      }

      public function bsaShutdown():void
      {
         if (commands)
            commands.dispose();
         commands = null;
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
         // "party <id> ...": puts heroes in the battle party.
         if (line.indexOf("party ") == 0)
         {
            for each (var id:String in line.split(" ").slice(1))
               Game.config.saga.caravan.legend.party.addMember(id);
            return true;
         }
         // "hold <name>": a key held down long enough to repeat twice.
         var held:Boolean = line.indexOf("hold ") == 0;
         if (held)
            line = "key " + line.substr(5);
         // "key <name>": a key press inside the game, through the mod's and
         // the game's own keyboard handlers, as if typed.
         var m:Array = line.match(/^key (\w+)$/);
         if (m)
         {
            var code:* = Keyboard[String(m[1]).toUpperCase()];
            if (code === undefined)
               return false;
            var target:* = stage_.focus || stage_;
            for (var n:int = held ? 3 : 1; n > 0; n--)
               target.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, 0, uint(code)));
            // The press can have moved the game's focus.
            target = stage_.focus || stage_;
            target.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, 0, uint(code)));
            return true;
         }
         return nav.run(line);
      }
   }
}
