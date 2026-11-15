package bsa.ui
{
   import engine.gui.IGuiGpNavButton;
   import game.gui.ButtonWithIndex;

   /**
    * One navigable control, declared fresh by a screen each time it builds.
    * Focus survives rebuilds through id: the same game object gives the same
    * control. Every part is a function so the spoken state is always live.
    *
    * Spoken as "label, role, value, selected, unavailable, n of m, description".
    */
   public class Control
   {
      public static const BUTTON:String = "button";
      public static const CHECKBOX:String = "checkbox";
      public static const RADIO:String = "radio button";
      public static const SLIDER:String = "slider";
      /** A text box; activating it gives it keyboard focus until Enter, Escape or Tab. */
      public static const EDIT:String = "edit";
      public static const TEXT:String = "";

      /** Identity across rebuilds, usually the game's display object. */
      public var id:Object;

      public var role:String = BUTTON;

      public var label:Function;

      /** Current value ("on", "7 of 10"), or null. */
      public var value:Function;

      /** Selected state for radio buttons; null when it doesn't apply. */
      public var selected:Function;

      public var enabled:Function;

      /** Enter. */
      public var activate:Function;

      /** Left/Right: adjust(-1) or adjust(1). Null when the control has no value to step. */
      public var adjust:Function;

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

      /** A control for one of the game's buttons, with role and state read from it. */
      public static function fromButton(b:IGuiGpNavButton, labelOverride:String = null):Control
      {
         var c:Control = new Control(b, function():String
         {
            return labelOverride || UiScan.label(b);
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
                  c.role = CHECKBOX;
                  c.value = function():String
                  {
                     return bw.toggled ? "checked" : "not checked";
                  };
               }
               else
               {
                  c.role = RADIO;
                  c.selected = function():Boolean
                  {
                     return bw.toggled;
                  };
               }
            }
            c.tooltip = function():String
            {
               return UiScan.clean(bw.buttonTooltipText);
            };
         }
         return c;
      }

      /** A read-only line of text. */
      public static function text(id:Object, label:Function):Control
      {
         var c:Control = new Control(id, label);
         c.role = TEXT;
         return c;
      }
   }
}
