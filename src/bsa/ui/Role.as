package bsa.ui
{
   import bsa.loc.Loc;

   /**
    * What kind of control something is. The spoken word comes from the
    * string table ("role.<key>"); plain text has none.
    */
   public class Role
   {
      public static const BUTTON:Role = new Role("button");

      public static const CHECKBOX:Role = new Role("checkbox");

      /** One option of a single-choice set; announced with its selected state. */
      public static const RADIO:Role = new Role("radio_button");

      /** Left/Right adjust it. */
      public static const SLIDER:Role = new Role("slider");

      /** A text box; activating it gives it keyboard focus until Enter, Escape or Tab. */
      public static const EDIT:Role = new Role("edit");

      /** Opens a web page. */
      public static const LINK:Role = new Role("link");

      /** A read-only line. */
      public static const TEXT:Role = new Role("text", false);

      public var key:String;

      private var spoken:Boolean;

      public function Role(key:String, spoken:Boolean = true)
      {
         this.key = key;
         this.spoken = spoken;
      }

      public function get word():String
      {
         return spoken ? Loc.t("role." + key) : "";
      }
   }
}
