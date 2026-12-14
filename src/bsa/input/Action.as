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
      /** Shift+Up / Shift+Down: move the focused item earlier or later; plain Up / Down where nothing moves. */
      public static const MOVE_UP:String = "moveup";
      public static const MOVE_DOWN:String = "movedown";
      /** Page Down / Page Up outside battles: the next or previous of something (heroes in their details). */
      public static const PAGE_NEXT:String = "pagedown";
      public static const PAGE_PREV:String = "pageup";

      /* Battles; the keys are in Keymap.battle. */

      public static const NEXT_ALLY:String = "ally";

      public static const PREV_ALLY:String = "prevally";

      public static const NEXT_ENEMY:String = "enemy";

      public static const PREV_ENEMY:String = "prevenemy";

      public static const NEXT_TARGET:String = "target";

      public static const PREV_TARGET:String = "prevtarget";

      public static const ABILITY:String = "ability";

      public static const RANK_UP:String = "rankup";

      public static const RANK_DOWN:String = "rankdown";

      public static const WAYPOINT:String = "waypoint";

      public static const END_TURN:String = "endturn";

      public static const HORN:String = "horn";

      public static const THREAT:String = "threat";

      public static const INSPECT:String = "inspect";

      public static const TURN_ORDER:String = "order";

      public static const NEXT_GROUND:String = "ground";

      public static const PREV_GROUND:String = "prevground";

      /** A key the game would act on behind the mod's back. */
      public static const BLOCKED:String = "blocked";

      public static const SCAN_JUMP:String = "jump";

      /** The keys that work here (F1). */
      public static const HELP:String = "help";

      /** What the scene looks like (F2). */
      public static const DESCRIBE:String = "describe";

      /** What the character speaking looks like (Shift+F2). */
      public static const DESCRIBE_SPEAKER:String = "speaker";

      /** The mod's settings (Ctrl+M). */
      public static const MOD_MENU:String = "modmenu";

      /** Development: reload the mod from disk. */
      public static const RELOAD:String = "reload";

      /** Development: log what's on screen. */
      public static const DUMP:String = "dump";
   }
}
