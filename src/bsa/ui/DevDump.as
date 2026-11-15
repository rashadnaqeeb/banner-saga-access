package bsa.ui
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import flash.utils.getQualifiedClassName;

   /** Development dumps of what's on screen, written to the log. */
   public class DevDump
   {
      public static function dump(stage:Stage):void
      {
         var list:Vector.<IGuiGpNavButton> = UiScan.buttons(stage);
         Log.info("=== screen dump: " + list.length + " buttons");
         for each (var b:IGuiGpNavButton in list)
            Log.info("  button " + UiScan.describe(b, stage));
         dumpText(stage);
         Speech.say(list.length + " buttons logged");
      }

      public static function tree(node:DisplayObjectContainer, depth:int, max:int):void
      {
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var child:DisplayObject = node.getChildAt(i);
            var pad:String = new Array(depth + 2).join("  ");
            Log.info(pad + i + " " + child.name + " " + getQualifiedClassName(child) + (child.visible ? "" : " (hidden)")
               + " buttons=" + UiScan.count(child));
            if (depth + 1 < max && child is DisplayObjectContainer)
               tree(DisplayObjectContainer(child), depth + 1, max);
         }
      }

      private static function dumpText(node:DisplayObjectContainer):void
      {
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var child:DisplayObject = node.getChildAt(i);
            if (!child.visible)
               continue;
            var tf:TextField = child as TextField;
            if (tf && tf.text.replace(/\s+/g, ""))
               Log.info("  text \"" + tf.text.replace(/\s+/g, " ") + "\" path=" + UiScan.path(tf) + " in " + getQualifiedClassName(tf.parent));
            else if (child is DisplayObjectContainer)
               dumpText(DisplayObjectContainer(child));
         }
      }
   }
}
