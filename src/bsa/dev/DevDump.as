package bsa.dev
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.geom.Rectangle;
   import flash.text.TextField;
   import flash.utils.getQualifiedClassName;

   /**
    * Development dumps of what's on screen, written to the log. Debug
    * tooling: its text isn't localized.
    */
   public class DevDump
   {
      public static function dump(stage:Stage):void
      {
         var list:Vector.<IGuiGpNavButton> = UiScan.buttons(stage);
         Log.info("=== screen dump: " + list.length + " buttons");
         for each (var b:IGuiGpNavButton in list)
            Log.info("  button " + describe(b, stage));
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
               Log.info("  text \"" + tf.text.replace(/\s+/g, " ") + "\" path=" + path(tf) + " in " + getQualifiedClassName(tf.parent));
            else if (child is DisplayObjectContainer)
               dumpText(DisplayObjectContainer(child));
         }
      }

      /** One line per button for the log: class, name, label, enabled, bounds. */
      private static function describe(b:IGuiGpNavButton, stage:Stage):String
      {
         var d:DisplayObject = DisplayObject(b);
         var r:Rectangle = d.getBounds(stage);
         return getQualifiedClassName(d) + " name=" + d.name + " label=\"" + UiScan.label(b) + "\" enabled=" + b.enabled
            + " at " + Math.round(r.x) + "," + Math.round(r.y) + " " + Math.round(r.width) + "x" + Math.round(r.height)
            + " path=" + path(d);
      }

      public static function path(d:DisplayObject):String
      {
         var parts:Array = [];
         while (d && !(d is Stage))
         {
            parts.unshift(d.name);
            d = d.parent;
         }
         return parts.join("/");
      }
   }
}
