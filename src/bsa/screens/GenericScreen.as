package bsa.screens
{
   import bsa.ui.Role;
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import flash.utils.Dictionary;
   import flash.utils.getQualifiedClassName;
   import bsa.core.Log;

   /**
    * Fallback for screens without a definition of their own. Scoped to the
    * panel holding the active layer's buttons: its text as the first group,
    * then its buttons, one group per containing parent, groups in reading
    * order of their first button. Escape presses a close/back button.
    */
   public class GenericScreen extends Screen
   {
      public function GenericScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "generic";
      }

      override public function get priority():int
      {
         return -1000;
      }

      override public function isActive():Boolean
      {
         return true;
      }

      /** The layer last logged, so each one that falls back here is logged once. */
      private var logged:Object;

      override public function build():Vector.<Group>
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         if (layer != logged)
         {
            logged = layer;
            Log.info("generic: " + (layer ? getQualifiedClassName(layer) + " " + layer.name : "none"));
         }
         var groups:Vector.<Group> = new Vector.<Group>();
         var byParent:Dictionary = new Dictionary(true);
         var buttons:Vector.<IGuiGpNavButton> = UiScan.buttons(stage);
         var scope:DisplayObjectContainer = UiScan.commonAncestor(buttons, UiScan.activeLayer(stage));
         var text:Group = new Group();
         for each (var tf:TextField in UiScan.texts(scope))
            text.add(textLine(tf));
         if (text.controls.length)
            groups.push(text);
         for each (var b:IGuiGpNavButton in buttons)
         {
            var parent:DisplayObjectContainer = DisplayObject(b).parent;
            var g:Group = byParent[parent];
            if (!g)
            {
               g = new Group();
               byParent[parent] = g;
               groups.push(g);
            }
            g.add(Control.fromButton(b));
         }
         return groups;
      }

      private static function textLine(tf:TextField):Control
      {
         return Control.text(tf, function():String
         {
            return Text.clean(tf.text);
         });
      }

      override public function back():Boolean
      {
         for each (var b:IGuiGpNavButton in UiScan.buttons(stage))
         {
            if (/close|back|cancel|exit|resume/i.test(DisplayObject(b).name) && b.enabled)
            {
               b.press();
               return true;
            }
         }
         return false;
      }
   }
}
