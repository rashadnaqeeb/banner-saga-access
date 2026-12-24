package bsa.ui
{
   import bsa.core.Text;
   import bsa.loc.Loc;
   import engine.gui.IGuiGpNavButton;
   import game.gui.ButtonWithIndex;

   /**
    * One navigable control, declared fresh by a screen each time it builds.
    * Focus survives rebuilds through id: the same game object gives the same
    * control. Every part is a function so the spoken state is always live,
    * and every part returns already-localized text (see Loc).
    */
   public class Control
   {
      /** Identity across rebuilds, usually the game's display object. */
      public var id:Object;

      public var role:Role = Role.BUTTON;

      public var label:Function;

      /** Current value ("on", "7 of 10"), or null. */
      public var value:Function;

      /** Selected state for radio buttons; null when it doesn't apply. */
      public var selected:Function;

      public var enabled:Function;

      /** Enter. */
      public var activate:Function;

      /**
       * Activating it takes the player elsewhere (a place in a scene), so it
       * vanishes while the next thing loads: focus then moves to a
       * neighbour without saying it.
       */
      public var leaves:Boolean;

      /** Delete: asks the game to delete what the control stands for. Null when it can't be. */
      public var remove:Function;

      /** What Delete does, for the F1 help, when it isn't deleting. */
      public var removeHelp:String;

      /** Left/Right: adjust(-1) or adjust(1). Null when the control has no value to step. */
      public var adjust:Function;

      /** What to say after adjusting, when the value alone isn't enough. */
      public var adjusted:Function;

      /** A description, spoken after the rest of the announcement; null for none. */
      public var tooltip:Function;

      /** The game button this control stands for, for hover feedback. */
      public var button:IGuiGpNavButton;

      public function Control(id:Object, label:Function)
      {
         this.id = id;
         this.label = label;
      }

      public function isEnabled():Boolean
      {
         return enabled == null || enabled();
      }

      public function isSelected():Boolean
      {
         return selected != null && selected();
      }

      /** A control for one of the game's buttons, with role and state read from it. */
      public static function fromButton(b:IGuiGpNavButton, labelOverride:Function = null):Control
      {
         var c:Control = new Control(b, labelOverride || function():String
         {
            return UiScan.label(b);
         });
         c.button = b;
         c.enabled = function():Boolean
         {
            return b.enabled;
         };
         c.activate = function():void
         {
            b.press();
         };
         var bw:ButtonWithIndex = b as ButtonWithIndex;
         if (bw)
         {
            if (bw.isToggle)
            {
               if (bw.canToggleUp)
               {
                  c.role = Role.CHECKBOX;
                  c.value = function():String
                  {
                     return Loc.t(bw.toggled ? "value.checked" : "value.not_checked");
                  };
               }
               else
               {
                  c.role = Role.RADIO;
                  c.selected = function():Boolean
                  {
                     return bw.toggled;
                  };
               }
            }
            c.tooltip = function():String
            {
               return Text.plain(bw.buttonTooltipText);
            };
         }
         return c;
      }

      /** The close button of a panel, which is usually an unlabeled X. */
      public static function close(b:IGuiGpNavButton):Control
      {
         return fromButton(b, function():String
         {
            return Loc.game("close");
         });
      }

      /** A read-only line of text. */
      public static function text(id:Object, label:Function):Control
      {
         var c:Control = new Control(id, label);
         c.role = Role.TEXT;
         return c;
      }
   }
}
