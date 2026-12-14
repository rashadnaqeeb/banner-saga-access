package bsa.screens
{
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.GuiBio;
   import game.gui.pages.GuiPgDetails;
   import game.gui.pages.GuiProvingGrounds;

   /**
    * A hero's bio: their story and service record ("Kills: 1"), then
    * whichever of Rename, Variations and Dismiss the game offers, and Close.
    */
   public class BioScreen extends Screen
   {
      public function BioScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "bio";
      }

      override public function get priority():int
      {
         return 23;
      }

      override public function get title():String
      {
         return Loc.t("details.bio");
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      private function get details():GuiPgDetails
      {
         var p:GuiProvingGrounds = HeroesScreen.pg;
         return p && p._details && UiScan.shown(p._details.guiBio) ? p._details : null;
      }

      override public function isActive():Boolean
      {
         return details != null;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return groups.length && groups[0].controls.length ? groups[0].controls[0].id : null;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var d:GuiPgDetails = details;
         if (!d)
            return groups;
         var bio:GuiBio = d.guiBio;
         var g:Group = new Group();
         var fields:Vector.<TextField> = UiScan.texts(bio);
         for (var i:int = 0; i < fields.length; i++)
         {
            var tf:TextField = fields[i];
            // A label ("Kills:") is read with the number after it.
            var value:TextField = /:\s*$/.test(tf.text) && i + 1 < fields.length ? fields[++i] : null;
            g.add(line(tf, value));
         }
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(bio))
            g.add(Control.fromButton(b));
         g.add(Control.fromButton(d._button$bio, function():String
         {
            return Loc.game("close");
         }));
         groups.push(g);
         return groups;
      }

      private static function line(tf:TextField, value:TextField):Control
      {
         return Control.text(tf, function():String
         {
            return Loc.list([Text.clean(tf.text), value ? Text.clean(value.text) : null]);
         });
      }

      override public function back():Boolean
      {
         var d:GuiPgDetails = details;
         if (!d)
            return false;
         d.onGuiBioCloseRequest();
         return true;
      }
   }
}
