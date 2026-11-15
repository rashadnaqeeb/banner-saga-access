package bsa.ui
{
   import engine.gui.IGuiButton;
   import engine.gui.IGuiGpNavButton;
   import game.gui.GamePage;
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
         return inReadingOrder(found, stage);
      }

      /**
       * The screen the player is on. The game stacks its screens as children
       * of the GameWrapper: the scene page (which holds the start menu), the
       * alert and dialog layers, then overlay pages such as Options, each
       * covering the ones before it. The active one is a visible dialog, else
       * the last visible layer that has buttons or is a full page (a page such
       * as the credits has no buttons but still covers everything below).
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
            if (!layer || !layer.visible || !(layer is GamePage || count(layer)))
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

      /** The first visible instance of a class at or under root, searched depth first. */
      public static function find(root:DisplayObjectContainer, cls:Class):*
      {
         for (var i:int = 0; i < root.numChildren; i++)
         {
            var child:DisplayObject = root.getChildAt(i);
            if (!child.visible)
               continue;
            if (child is cls)
               return child;
            var c:DisplayObjectContainer = child as DisplayObjectContainer;
            if (c)
            {
               var found:* = find(c, cls);
               if (found)
                  return found;
            }
         }
         return null;
      }

      /** Whether an object is on stage with it and every ancestor visible. */
      public static function shown(d:DisplayObject):Boolean
      {
         if (!d || !d.stage)
            return false;
         for (; d && !(d is Stage); d = d.parent)
            if (!d.visible)
               return false;
         return true;
      }

      /** Visible buttons under a container, in reading order. */
      public static function buttonsIn(root:DisplayObjectContainer):Vector.<IGuiGpNavButton>
      {
         var found:Vector.<IGuiGpNavButton> = new Vector.<IGuiGpNavButton>();
         collect(root, found);
         return inReadingOrder(found, root.stage);
      }

      /** Sorts top to bottom, then left to right; same row when vertical centers are within half the shorter height. */
      public static function inReadingOrder(found:Vector.<IGuiGpNavButton>, stage:Stage):Vector.<IGuiGpNavButton>
      {
         found.sort(function(a:IGuiGpNavButton, b:IGuiGpNavButton):Number
         {
            var ra:Rectangle = DisplayObject(a).getBounds(stage);
            var rb:Rectangle = DisplayObject(b).getBounds(stage);
            var row:Number = Math.min(ra.height, rb.height) / 2;
            var dy:Number = (ra.y + ra.height / 2) - (rb.y + rb.height / 2);
            if (Math.abs(dy) > row)
               return dy;
            return ra.x - rb.x;
         });
         return found;
      }

      /** Visible text fields under root that aren't part of a button, in reading order. */
      public static function texts(root:DisplayObjectContainer):Vector.<TextField>
      {
         var out:Vector.<TextField> = new Vector.<TextField>();
         gatherFields(root, out);
         var stage:Stage = root.stage;
         out.sort(function(a:TextField, b:TextField):Number
         {
            var ra:Rectangle = a.getBounds(stage);
            var rb:Rectangle = b.getBounds(stage);
            var row:Number = Math.min(ra.height, rb.height) / 2;
            var dy:Number = (ra.y + ra.height / 2) - (rb.y + rb.height / 2);
            if (Math.abs(dy) > row)
               return dy;
            return ra.x - rb.x;
         });
         return out;
      }

      private static function gatherFields(node:DisplayObjectContainer, out:Vector.<TextField>):void
      {
         for (var i:int = 0; i < node.numChildren; i++)
         {
            var child:DisplayObject = node.getChildAt(i);
            if (!child.visible || child.alpha <= 0 || child is IGuiGpNavButton)
               continue;
            var tf:TextField = child as TextField;
            if (tf)
            {
               if (clean(tf.text))
                  out.push(tf);
            }
            else if (child is DisplayObjectContainer)
               gatherFields(DisplayObjectContainer(child), out);
         }
      }

      /** The deepest container holding every one of the given objects. */
      public static function commonAncestor(items:Vector.<IGuiGpNavButton>, limit:DisplayObjectContainer):DisplayObjectContainer
      {
         if (!items.length)
            return limit;
         var anc:DisplayObjectContainer = DisplayObject(items[0]).parent;
         while (anc && anc != limit)
         {
            var all:Boolean = true;
            for each (var b:IGuiGpNavButton in items)
               if (!anc.contains(DisplayObject(b)))
               {
                  all = false;
                  break;
               }
            if (all)
               return anc;
            anc = anc.parent;
         }
         return limit;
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

      public static function clean(s:String):String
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
