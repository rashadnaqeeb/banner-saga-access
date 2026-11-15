package bsa.ui
{
   import bsa.core.Log;
   import bsa.core.Speech;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   import flash.text.TextField;
   import flash.ui.Keyboard;
   import flash.utils.getQualifiedClassName;

   /**
    * The mod's own keyboard navigation over the game's buttons, independent of
    * the game's gamepad and mouse handling. The button list is rescanned on
    * every key so it always matches the screen.
    *
    *   Up / Down       previous / next button
    *   Enter / Space   press the current button
    *   Ctrl+Shift+D    log everything on screen (development)
    */
   public class UiNav
   {
      private var stage:Stage;

      private var current:IGuiGpNavButton;

      public function UiNav(stage:Stage)
      {
         this.stage = stage;
         // Capture phase at high priority so the game never sees keys we use.
         stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true, 900);
      }

      public function dispose():void
      {
         stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, true);
         hover(current, false);
         current = null;
      }

      private function onKeyDown(e:KeyboardEvent):void
      {
         var handled:Boolean = true;
         if (e.ctrlKey && e.shiftKey && e.keyCode == Keyboard.D)
            dump();
         else if (e.ctrlKey || e.altKey || e.shiftKey)
            handled = false;
         else if (e.keyCode == Keyboard.DOWN)
            move(1);
         else if (e.keyCode == Keyboard.UP)
            move(-1);
         else if (e.keyCode == Keyboard.ENTER || e.keyCode == Keyboard.SPACE)
            activate();
         else
            handled = false;
         if (handled)
         {
            e.stopImmediatePropagation();
            e.preventDefault();
         }
      }

      /** Runs a navigation action by name; used by the development command file. */
      public function command(name:String):Boolean
      {
         switch (name)
         {
            case "next": move(1); return true;
            case "prev": move(-1); return true;
            case "press": activate(); return true;
            case "dump": dump(); return true;
            case "tree": tree(stage, 0, 4); return true;
         }
         return false;
      }

      private function move(step:int):void
      {
         var list:Vector.<IGuiGpNavButton> = UiScan.buttons(stage);
         if (!list.length)
         {
            Speech.say("No buttons");
            return;
         }
         var i:int = current ? list.indexOf(current) : -1;
         if (i < 0)
            i = step > 0 ? 0 : list.length - 1;
         else
            i = (i + step + list.length) % list.length;
         focus(list[i]);
      }

      private function focus(b:IGuiGpNavButton):void
      {
         hover(current, false);
         current = b;
         hover(current, true);
         Speech.say(announce(b));
      }

      private function announce(b:IGuiGpNavButton):String
      {
         var text:String = UiScan.label(b) || "unlabeled button";
         if (!b.enabled)
            text += ", unavailable";
         return text;
      }

      private function activate():void
      {
         if (!current || !DisplayObject(current).stage)
         {
            move(1);
            return;
         }
         if (!current.enabled)
         {
            Speech.say("unavailable");
            return;
         }
         Log.info("press " + UiScan.describe(current, stage));
         try
         {
            current.press();
         }
         catch (e:Error)
         {
            Log.error("press failed", e);
         }
      }

      private static function hover(b:IGuiGpNavButton, on:Boolean):void
      {
         if (!b)
            return;
         try
         {
            b.setHovering(on);
         }
         catch (e:Error)
         {
         }
      }

      private function dump():void
      {
         var list:Vector.<IGuiGpNavButton> = UiScan.buttons(stage);
         Log.info("=== screen dump: " + list.length + " buttons");
         for each (var b:IGuiGpNavButton in list)
            Log.info("  button " + UiScan.describe(b, stage));
         dumpText(stage);
         Speech.say(list.length + " buttons logged");
      }

      private function tree(node:DisplayObjectContainer, depth:int, max:int):void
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

      private function dumpText(node:DisplayObjectContainer):void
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
