package bsa.ui
{
   import engine.gui.IGuiButton;
   import engine.gui.IGuiGpNavButton;
   import game.view.DialogLayer;
   import game.view.GameWrapper;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.geom.Rectangle;
   import flash.text.TextField;
   import flash.utils.getQualifiedClassName;

   /**
    * Finds the game's interactive controls by walking the Flash display list.
    * Every game button implements IGuiGpNavButton (press, enabled), most via
    * game.gui.ButtonWithIndex.
    */
   public class UiScan
   {
      /** Visible, on-screen buttons in reading order (top to bottom, left to right). */
      public static function buttons(stage:Stage):Vector.<IGuiGpNavButton>
      {
         var found:Vector.<IGuiGpNavButton> = new Vector.<IGuiGpNavButton>();
         collect(activeLayer(stage), found);
         var screen:Rectangle = new Rectangle(0, 0, stage.stageWidth, stage.stageHeight);
         found = found.filter(function(b:IGuiGpNavButton, i:int, v:*):Boolean
         {
            var r:Rectangle = DisplayObject(b).getBounds(stage);
            return r.width > 0 && r.height > 0 && screen.intersects(r);
         });
         found.sort(function(a:IGuiGpNavButton, b:IGuiGpNavButton):Number
         {
            var ra:Rectangle = DisplayObject(a).getBounds(stage);
            var rb:Rectangle = DisplayObject(b).getBounds(stage);
            // Same row when vertical centers are within half the shorter height.
            var row:Number = Math.min(ra.height, rb.height) / 2;
            var dy:Number = (ra.y + ra.height / 2) - (rb.y + rb.height / 2);
            if (Math.abs(dy) > row)
               return dy;
            return ra.x - rb.x;
         });
         return found;
      }

      /**
       * The screen the player is on. The game stacks its screens as children
       * of the GameWrapper: the scene page (which holds the start menu), the
       * alert and dialog layers, then overlay pages such as Options, each
       * covering the ones before it. The active one is a visible dialog, else
       * the last visible layer with buttons.
       */
      public static function activeLayer(stage:Stage):DisplayObjectContainer
      {
         var wrapper:GameWrapper = findWrapper(stage);
         if (!wrapper)
            return stage;
         var top:DisplayObjectContainer = null;
         for (var i:int = 0; i < wrapper.numChildren; i++)
         {
            var layer:DisplayObjectContainer = wrapper.getChildAt(i) as DisplayObjectContainer;
            if (!layer || !layer.visible || !count(layer))
               continue;
            if (layer is DialogLayer)
               return layer;
            top = layer;
         }
         return top || wrapper;
      }

      private static function findWrapper(node:DisplayObjectContainer):GameWrapper
      {
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var child:DisplayObjectContainer = node.getChildAt(i) as DisplayObjectContainer;
            if (!child)
               continue;
            if (child is GameWrapper)
               return GameWrapper(child);
            // The wrapper sits two levels down (stage, overlay sprite, wrapper).
            if (node is Stage)
            {
               var found:GameWrapper = findWrapper(child);
               if (found)
                  return found;
            }
         }
         return null;
      }

      /** Number of visible buttons under an object (development). */
      public static function count(d:DisplayObject):int
      {
         if (d is IGuiGpNavButton)
            return 1;
         var c:DisplayObjectContainer = d as DisplayObjectContainer;
         if (!c || !c.visible)
            return 0;
         var found:Vector.<IGuiGpNavButton> = new Vector.<IGuiGpNavButton>();
         collect(c, found);
         return found.length;
      }

      private static function collect(node:DisplayObjectContainer, out:Vector.<IGuiGpNavButton>):void
      {
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var child:DisplayObject;
            try
            {
               child = node.getChildAt(i);
            }
            catch (e:Error)
            {
               continue;
            }
            if (!child || !child.visible || child.alpha <= 0)
               continue;
            if (child is IGuiGpNavButton)
            {
               out.push(IGuiGpNavButton(child));
               continue;
            }
            if (child is DisplayObjectContainer)
               collect(DisplayObjectContainer(child), out);
         }
      }

      /** What a button says: its text, else its text fields, else its instance name. */
      public static function label(b:IGuiGpNavButton):String
      {
         var gb:IGuiButton = b as IGuiButton;
         if (gb && clean(gb.buttonText))
            return clean(gb.buttonText);
         var text:String = textOf(DisplayObject(b));
         if (text)
            return text;
         return nameLabel(DisplayObject(b).name);
      }

      /** Visible text of all text fields under an object, in display order. */
      public static function textOf(d:DisplayObject):String
      {
         var parts:Array = [];
         gatherText(d, parts);
         return parts.join(", ");
      }

      private static function gatherText(d:DisplayObject, parts:Array):void
      {
         if (!d.visible)
            return;
         var tf:TextField = d as TextField;
         if (tf)
         {
            var t:String = clean(tf.text);
            if (t && parts.indexOf(t) < 0)
               parts.push(t);
            return;
         }
         var c:DisplayObjectContainer = d as DisplayObjectContainer;
         if (!c)
            return;
         for (var i:int = 0; i < c.numChildren; i++)
            gatherText(c.getChildAt(i), parts);
      }

      /** "button$close" -> "close", "button_new_game" -> "new game". */
      public static function nameLabel(name:String):String
      {
         if (!name || name.indexOf("instance") == 0)
            return "";
         var n:String = name.replace(/^(button|btn)[$_]?/i, "");
         n = n.replace(/[$_]+/g, " ");
         return clean(n);
      }

      private static function clean(s:String):String
      {
         if (!s)
            return "";
         return s.replace(/\s+/g, " ").replace(/^\s+|\s+$/g, "");
      }

      /** One line per button for the log: class, name, label, enabled, bounds. */
      public static function describe(b:IGuiGpNavButton, stage:Stage):String
      {
         var d:DisplayObject = DisplayObject(b);
         var r:Rectangle = d.getBounds(stage);
         return getQualifiedClassName(d) + " name=" + d.name + " label=\"" + label(b) + "\" enabled=" + b.enabled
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
