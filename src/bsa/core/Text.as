package bsa.core
{
   /** Text cleanup for speech. */
   public class Text
   {
      /** Collapses whitespace and trims. */
      public static function clean(s:String):String
      {
         if (!s)
            return "";
         return s.replace(/\s+/g, " ").replace(/^\s+|\s+$/g, "");
      }

      /** HTML (the game's news, its <font> markup) to plain text. */
      public static function plain(html:String):String
      {
         if (!html)
            return "";
         var t:String = html.replace(/<br\s*\/?>/gi, " ").replace(/<[^>]+>/g, "");
         t = t.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"")
            .replace(/&#39;|&apos;/g, "'").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&");
         return clean(t);
      }
   }
}
