package bsa.screens
{
   import bsa.core.Text;
   import bsa.loc.Loc;
   import bsa.ui.Control;
   import bsa.ui.Group;
   import bsa.ui.Role;
   import bsa.ui.UiScan;
   import engine.gui.IGuiGpNavButton;
   import flash.display.DisplayObject;
   import flash.display.Stage;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import game.gui.GuiPromotion;
   import game.gui.pages.GuiPgDetails;
   import game.gui.pages.GuiProvingGrounds;

   /**
    * Promoting a hero, whichever step is showing: what promotion gives and
    * costs, the class variations, naming (a text box) or the new ability.
    * Each step's text in reading order, then its buttons; a label ending in
    * a colon is read with the value after it.
    */
   public class PromotionScreen extends Screen
   {
      public function PromotionScreen(stage:Stage)
      {
         super(stage);
      }

      override public function get key():String
      {
         return "promotion";
      }

      override public function get priority():int
      {
         return 24;
      }

      override public function get remembersFocus():Boolean
      {
         return false;
      }

      private function get promotion():GuiPromotion
      {
         var p:GuiProvingGrounds = HeroesScreen.pg;
         var d:GuiPgDetails = p ? p._details : null;
         return d && UiScan.shown(d._promotion) ? d._promotion : null;
      }

      override public function isActive():Boolean
      {
         return promotion != null;
      }

      /** Each step is announced as it comes up: the set of buttons tells them apart. */
      override public function get instance():Object
      {
         var g:GuiPromotion = promotion;
         if (!g)
            return null;
         var names:Array = [];
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(g))
            names.push(DisplayObject(b).parent.name + "/" + DisplayObject(b).name);
         return names.join(",");
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return groups.length && groups[0].controls.length ? groups[0].controls[0].id : null;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var g:GuiPromotion = promotion;
         if (!g)
            return groups;
         var list:Group = new Group();
         var fields:Vector.<TextField> = UiScan.texts(g);
         for (var i:int = 0; i < fields.length; i++)
         {
            var tf:TextField = fields[i];
            if (tf.type == TextFieldType.INPUT || tf == g.nameInput)
            {
               list.add(edit(tf));
               continue;
            }
            if (tf == g.renownText)
            {
               list.add(cost(tf));
               continue;
            }
            var value:TextField = /:\s*$/.test(tf.text) && i + 1 < fields.length ? fields[++i] : null;
            list.add(line(tf, value));
         }
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(g))
            list.add(Control.fromButton(b));
         groups.push(list);
         return groups;
      }

      private static function line(tf:TextField, value:TextField):Control
      {
         return Control.text(tf, function():String
         {
            return Loc.list([Text.clean(tf.text), value ? Text.clean(value.text) : null]);
         });
      }

      /** The renown it costs, which the game shows as a bare number on a banner. */
      private static function cost(tf:TextField):Control
      {
         return Control.text(tf, function():String
         {
            return Loc.t("promotion.cost", {renown: Text.clean(tf.text)});
         });
      }

      private function edit(input:TextField):Control
      {
         var c:Control = new Control(input, function():String
         {
            return Loc.t("promotion.name");
         });
         c.role = Role.EDIT;
         c.value = function():String
         {
            return Text.clean(input.text) || Loc.t("value.blank");
         };
         c.tooltip = function():String
         {
            return Loc.t("edit.help");
         };
         c.activate = function():void
         {
            input.type = TextFieldType.INPUT;
            stage.focus = input;
         };
         return c;
      }

      /** Cancel, as the step's own Cancel button. */
      override public function back():Boolean
      {
         var g:GuiPromotion = promotion;
         if (!g)
            return false;
         for each (var b:IGuiGpNavButton in UiScan.buttonsIn(g))
            if (/cancel/i.test(DisplayObject(b).name))
            {
               b.press();
               return true;
            }
         return false;
      }
   }
}
