package bsa.loc
{
   import bsa.core.Game;
   import bsa.core.Text;
   import engine.core.locale.Locale;
   import engine.core.locale.LocaleCategory;

   /**
    * The game's instructions are worded for the mouse ("click the tile",
    * "drag the icons"). The ones that matter have the mod's own wording,
    * "tutorial.<token>" in the string table: text the game shows is matched
    * against each token's translation and replaced.
    */
   public class Reword
   {
      private static const TUTORIAL:Array = ["tut_battle_intro_mode", "tut_battle_initiative_mode", "tut_battle_move_start_mode",
         "tut_battle_move_tiles_mode", "tut_move_click_mode", "tut_attack_target_mode", "tut_battle_attack_type_mode", "tut_battle_attack_confirm_mode",
         "tut_battle_warrior_move_click_mode", "tut_battle_warrior_special_click_mode", "tut_battle_warrior_self_popup_mode",
         "tut_battle_warrior_tempest_target_mode", "tut_battle_click_chieftain_mode", "tut_battle_popup_chieftain_mode",
         "tut_battle_vedrfell_ludin_waypoint_1", "tut_battle_vedrfell_ludin_waypoint_2", "tut_battle_vedrfell_ludin_move_confirm",
         "tut_battle_vedrfell_target_enemy", "tut_battle_vedrfell_str_attack", "tut_battle_vedrfell_horn", "tut_battle_rook_alette_deploy", "tut_battle_rook_alette_portrait",
         "tut_battle_rook_alette_attack", "tut_heroes_ability", "tut_heroes_details", "s2_8_tut_map_00", "s2_8_tut_map_05", "s2_8_tut_map_06",
         "tut_heroes_points", "tut_heroes_points_notalents"];

      private static const GUI:Array = ["saga1_vlg_strand_click_talk", "saga1_wld_ridgehorn_click_heroes", "saga1_vlg_strand_click_marketplace",
         "tip_assemble_order_body", "tip_roster_items_body", "tip_battle_deploy", "tip_battle_deploy_ready"];

      /** The mod's wording of text the game shows, or the text itself. */
      public static function text(shown:String):String
      {
         var l:Locale = Game.locale;
         if (!l || !shown)
            return shown;
         var s:String = squash(shown);
         var token:String;
         for each (token in TUTORIAL)
            if (squash(Text.plain(l.translate(LocaleCategory.TUTORIAL, token, true))) == s)
               return Loc.t("tutorial." + token);
         for each (token in GUI)
            if (squash(Text.plain(l.translate(LocaleCategory.GUI, token, true))) == s)
               return Loc.t("tutorial." + token);
         return shown;
      }

      /** Letters only: the game re-wraps the text it shows. */
      private static function squash(s:String):String
      {
         return s ? s.replace(/\s+/g, "") : "";
      }
   }
}
