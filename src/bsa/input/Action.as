package bsa.input
{
   /**
    * The mod's navigation actions. Keys map to them in Keymap; the dev
    * command file uses the same names.
    */
   public class Action
   {
      public static const NEXT:String = "next";

      public static const PREV:String = "prev";

      public static const NEXT_GROUP:String = "tab";

      public static const PREV_GROUP:String = "shifttab";

      public static const FIRST:String = "home";

      public static const LAST:String = "end";

      public static const DECREASE:String = "left";

      public static const INCREASE:String = "right";

      public static const ACTIVATE:String = "press";

      /** Activates on screens that take Space (see Screen.spaceActivates). */
      public static const SPACE:String = "space";

      public static const DELETE:String = "delete";

      public static const BACK:String = "escape";

      /** Development: reload the mod from disk. */
      public static const RELOAD:String = "reload";

      /** Development: log what's on screen. */
      public static const DUMP:String = "dump";
   }
}
