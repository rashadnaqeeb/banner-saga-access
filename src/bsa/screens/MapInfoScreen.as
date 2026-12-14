package bsa.screens
{
   import bsa.core.Text;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import flash.display.Stage;
   import game.gui.pages.GuiMapInfo;

   /** A map location's lore: its name, then its description and Close. */
   public class MapInfoScreen extends PanelScreen
   {
      public function MapInfoScreen(stage:Stage)
      {
         super(stage, GuiMapInfo, "map_info", "textTitle", 25);
      }

      /** Each location opened is announced. */
      override public function get instance():Object
      {
         var info:GuiMapInfo = panel as GuiMapInfo;
         return info ? info._textTitle.text : null;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = super.build();
         var info:GuiMapInfo = panel as GuiMapInfo;
         if (info && groups.length)
            groups[0].controls.unshift(Control.text(info._textBody, function():String
            {
               return Text.clean(info._textBody.text);
            }));
         return groups;
      }

      /** Opens on the description, so it's read with the name. */
      override public function initialFocus(groups:Vector.<Group>):Object
      {
         var info:GuiMapInfo = panel as GuiMapInfo;
         return info ? info._textBody : null;
      }
   }
}
