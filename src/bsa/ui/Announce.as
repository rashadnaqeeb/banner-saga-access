package bsa.ui
{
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
         var parts:Array = [group, label, c.role.word, c.value != null ? c.value() : null];
         if (c.isSelected())
            parts.push(Loc.t("state.selected"));
         if (!c.isEnabled())
            parts.push(Loc.t("state.unavailable"));
         if (count > 1)
            parts.push(Loc.t("nav.position", {index: index + 1, count: count}));
         var tip:String = c.tooltip != null ? c.tooltip() : null;
         if (tip != label)
            parts.push(tip);
         return Loc.list(parts);
      }
   }
}
