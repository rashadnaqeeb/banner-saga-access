package bsa.ui
{
   import bsa.core.Settings;
   import bsa.loc.Loc;

   /** How a control is spoken. */
   public class Announce
   {
      /**
       * "group, label, role, value, selected, unavailable, n of m, description".
       * group is the group's name when entering it, else null.
       */
      public static function control(c:Control, group:String, index:int, count:int):String
      {
         var label:String = c.label() || Loc.t("nav.unlabeled");
         var parts:Array = [group, label];
         if (Settings.on(Settings.ROLE))
            parts.push(c.role.word);
         if (Settings.on(Settings.VALUE) && c.value != null)
            parts.push(c.value());
         if (Settings.on(Settings.SELECTED) && c.isSelected())
            parts.push(Loc.t("state.selected"));
         if (Settings.on(Settings.UNAVAILABLE) && !c.isEnabled())
            parts.push(Loc.t("state.unavailable"));
         if (Settings.on(Settings.POSITION) && count > 1)
            parts.push(Loc.t("nav.position", {index: index + 1, count: count}));
         var tip:String = Settings.on(Settings.DESCRIPTION) && c.tooltip != null ? c.tooltip() : null;
         if (tip != label)
            parts.push(tip);
         return Loc.list(parts);
      }
   }
}
