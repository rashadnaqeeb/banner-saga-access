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
   import flash.display.DisplayObjectContainer;
   import flash.display.Stage;
   import flash.text.TextField;
   import game.gui.ButtonWithIndex;
   import game.gui.GuiChitsGroup;
   import game.gui.pages.GuiSagaSurvivalLeaderboards;

   /**
    * The Survival and Eternal Arena leaderboards (games 2 and 3), which share
    * their parts: which board is showing as a slider (Left and Right change
    * it), its scores one line a place ("1, Tungsten111, 45310"), then Global
    * or Friends and, in Survival, the difficulty, as radio buttons.
    */
   public class LeaderboardsScreen extends PanelScreen
   {
      private static const BOARD:Object = {};

      private static const NOTE:Object = {};

      public function LeaderboardsScreen(stage:Stage, panelClass:Class, key:String, titleField:String)
      {
         super(stage, panelClass, key, titleField);
      }

      /** A new board is announced as it comes. */
      override public function get instance():Object
      {
         var p:DisplayObjectContainer = panel;
         return p ? field(p, "text_board_name") + "|" + rows(p).join("|") : null;
      }

      override public function initialFocus(groups:Vector.<Group>):Object
      {
         return BOARD;
      }

      override public function build():Vector.<Group>
      {
         var groups:Vector.<Group> = new Vector.<Group>();
         var p:DisplayObjectContainer = panel;
         if (!p)
            return groups;
         var g:Group = new Group();
         g.add(board(p));
         // Eternal Arena: when the challenge ends, and last week's winner.
         var notes:Array = [];
         for each (var holder:String in ["timer", "winner"])
         {
            var c:DisplayObjectContainer = find(p, holder) as DisplayObjectContainer;
            if (UiScan.shown(c))
            {
               var line:Array = [];
               for each (var tf:TextField in UiScan.texts(c))
                  if (tf.visible && Text.clean(tf.text))
                     line.push(Text.clean(tf.text));
               notes.push(line.join(" "));
            }
         }
         if (notes.length)
            g.add(Control.text(NOTE, function():String
            {
               return Loc.list(notes);
            }));
         groups.push(g);
         var scores:Group = new Group(Loc.t("leaderboard.scores"));
         for each (var row:String in rows(p))
            scores.add(text(row));
         if (!scores.controls.length)
            scores.add(text(Loc.t("leaderboard.empty")));
         groups.push(scores);
         var choices:Group = new Group();
         for each (var name:String in ["button_$ss_lb_global", "button_$ss_lb_friends", "button_diff$normal", "button_diff$hard"])
         {
            var b:ButtonWithIndex = find(p, name) as ButtonWithIndex;
            if (UiScan.shown(b))
               choices.add(choice(b));
         }
         var close:IGuiGpNavButton = closeButton;
         if (close && close.visible)
            choices.add(Control.close(close));
         groups.push(choices);
         return groups;
      }

      private function board(p:DisplayObjectContainer):Control
      {
         var c:Control = new Control(BOARD, function():String
         {
            return field(p, "text_board_name");
         });
         c.role = Role.SLIDER;
         c.value = function():String
         {
            var chits:GuiChitsGroup = (find(p, "chits") || find(p, "chits_group")) as GuiChitsGroup;
            return chits && chits.visible && chits.numVisibleChits > 1
               ? Loc.t("details.of", {value: chits.activeChitIndex + 1, max: chits.numVisibleChits}) : null;
         };
         c.tooltip = function():String
         {
            return Loc.list([field(p, "text_info_desc"), field(p, "text_board_filter")]);
         };
         c.adjust = function(step:int):void
         {
            var b:ButtonWithIndex = find(p, step < 0 ? "button_board_prev" : "button_board_next") as ButtonWithIndex;
            if (UiScan.shown(b))
               b.press();
         };
         return c;
      }

      /** Global or Friends, Normal or Hard: the one showing is toggled, or can't be pressed. */
      private static function choice(b:ButtonWithIndex):Control
      {
         var c:Control = Control.fromButton(b);
         c.role = Role.RADIO;
         c.value = null;
         c.enabled = null;
         c.selected = function():Boolean
         {
            return b.isToggle ? b.toggled : !b.enabled;
         };
         return c;
      }

      private static function text(line:String):Control
      {
         return Control.text(line, function():String
         {
            return line;
         });
      }

      /** "1, Tungsten111, 45310", top to bottom. */
      private static function rows(p:DisplayObjectContainer):Array
      {
         var ranks:Array = column(p, "mc_texts_rank");
         var names:Array = column(p, "mc_texts_name");
         var scores:Array = column(p, "mc_texts_score");
         var out:Array = [];
         for (var i:int = 0; i < names.length; i++)
            if (names[i])
               out.push(Loc.list([ranks[i], names[i], scores[i]]));
         return out;
      }

      private static function column(p:DisplayObjectContainer, name:String):Array
      {
         var c:DisplayObjectContainer = find(p, name) as DisplayObjectContainer;
         if (!c)
            return [];
         var fields:Vector.<TextField> = UiScan.texts(c).filter(function(tf:TextField, ... rest):Boolean
         {
            return tf.visible;
         });
         fields.sort(function(a:TextField, b:TextField):Number
         {
            return a.y - b.y;
         });
         var out:Array = [];
         for each (var tf:TextField in fields)
            out.push(Text.clean(tf.text));
         return out;
      }

      private static function field(p:DisplayObjectContainer, name:String):String
      {
         var tf:TextField = find(p, name) as TextField;
         return tf && tf.visible ? Text.clean(tf.text) : "";
      }

      /** A part by name, anywhere in the panel. */
      private static function find(c:DisplayObjectContainer, name:String):DisplayObject
      {
         var d:DisplayObject = c.getChildByName(name);
         if (d)
            return d;
         for (var i:int = 0; i < c.numChildren; i++)
         {
            var sub:DisplayObjectContainer = c.getChildAt(i) as DisplayObjectContainer;
            if (sub && !(sub is ButtonWithIndex))
            {
               d = find(sub, name);
               if (d)
                  return d;
            }
         }
         return null;
      }

      override protected function get closeButton():IGuiGpNavButton
      {
         var p:DisplayObjectContainer = panel;
         // Survival is handed a close button that sits outside it.
         if (p is GuiSagaSurvivalLeaderboards)
            return GuiSagaSurvivalLeaderboards(p)._button_close;
         return p ? find(p, "buttonClose") as IGuiGpNavButton : null;
      }
   }
}
