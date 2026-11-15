package bsa.ui.screens
{
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Screen;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;

   /**
    * A screen for one of the game's panels, found by its class: active while
    * the panel is shown on the top layer. By default its buttons form one
    * group in reading order with the close button last, Escape presses the
    * close button, and the title comes from a named text field.
    */
   public class PanelScreen extends Screen
   {
      protected var panelClass:Class;

      private var _key:String;

      private var titleField:String;

      private var _priority:int;

      public function PanelScreen(stage:Stage, panelClass:Class, key:String, titleField:String = null, priority:int = 20)
      {
         super(stage);
         this.panelClass = panelClass;
         this._key = key;
         this.titleField = titleField;
         this._priority = priority;
      }

      override public function get key():String
      {
         return _key;
      }

      override public function get priority():int
      {
         return _priority;
      }

      /** The panel, when it's on the top layer and showing. */
      protected function get panel():DisplayObjectContainer
      {
         var layer:DisplayObjectContainer = UiScan.activeLayer(stage);
         var p:DisplayObjectContainer = layer is panelClass ? layer : UiScan.find(layer, panelClass) as DisplayObjectContainer;
         return UiScan.shown(p) ? p : null;
      }

      override public function isActive():Boolean
      {
         return panel != null;
      }

      override public function get title():String
      {
         var p:DisplayObjectContainer = panel;
         if (!p || !titleField)
            return "";
         var tf:TextField = p.getChildByName(titleField) as TextField;
         return tf ? UiScan.clean(tf.text) : "";
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:DisplayObjectContainer = panel;
         if (!p)
            return groups;
         var g:Group = new Group();
         var close:IGuiGpNavButton = closeButton;
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(p))
            if (b != close)
               g.add(Control.fromButton(b));
         if (close && close.visible)
            g.add(Control.fromButton(close, "Close"));
         groups.push(g);
         return groups;
      }

      protected function get closeButton():IGuiGpNavButton
      {
         var p:DisplayObjectContainer = panel;
         return p ? p.getChildByName("button_close") as IGuiGpNavButton : null;
      }

      override public function back():Boolean
      {
         var close:IGuiGpNavButton = closeButton;
         if (!close || !close.visible)
            return false;
         close.press();
         return true;
      }
   }
}
