package bsa.screens
{
   import bsa.core.Text;
   import bsa.loc.Loc;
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
         if (!info)
            return groups;
         if (!groups.length)
            groups.push(new Group());
         var body:Control = Control.text(info._textBody, function():String
         {
            return Text.clean(info._textBody.text);
         });
         // Enter on the description closes it too.
         body.activate = info.closeMapInfo;
         groups[0].controls.unshift(body);
         // The game hides its Close button once it takes the keyboard for a gamepad.
         if (!info._button_close.visible)
         {
            var close:Control = new Control(CLOSE, function():String
            {
               return Loc.game("close");
            });
            close.activate = info.closeMapInfo;
            groups[0].add(close);
         }
         return groups;
      }

      private static const CLOSE:Object = {};

      /** Escape closes it, whether or not the game shows its Close button. */
      override public function back():Boolean
      {
         var info:GuiMapInfo = panel as GuiMapInfo;
         if (!info)
            return false;
         info.closeMapInfo();
         return true;
      }

      /** Opens on the description, so it's read with the name. */
      override public function initialFocus(groups:Vector.<Group>):Object
      {
         var info:GuiMapInfo = panel as GuiMapInfo;
         return info ? info._textBody : null;
      }
   }
}
