package bsa.content
{
   /** The Banner Saga 3's content: see Content for what each list means. */
   public class Saga3
   {
      public static const VIDEOS:Object = {};

      public static const ROADS:Object = {
         // Chapters 16 and 17.
         cls_arberrang_from_gate: [
            [0, "afg_fields", "region"],
            [2900, "afg_city", "region"],
            [4800, "afg_market"],
            [6550, "afg_wall", "region"],
            [7700, "afg_palisade"],
            [9500, "afg_trees", "region"],
            [11400, "afg_cliff", 13832]
         ],
         cls_strand: [
            [0, "str_waste", "region"],
            [2400, "str_slabs", "region"],
            [4200, "str_ridge", "region"],
            [5000, "str_strand", 6994],
            [7334, "str_ruins", "region"]
         ],
         // Chapters 18 and 19.
         cls_arberrang_outer_gate: [
            [0, "og_gate", "region"],
            [3600, "og_posts", "region"],
            [4700, "og_tree"],
            [5800, "og_houses", "region"],
            [7600, "og_town", "region"],
            [9500, "og_stair"]
         ],
         wld_ridgehorn: [
            [0, "wr_waste", "region"],
            [800, "wr_godstone", 2001],
            [2400, "wr_landbridge", "region"],
            [3500, "wr_slabs", "region"],
            [3950, "wr_thorns", "region"],
            [4900, "wr_gulf", "region"],
            [5350, "wr_ridgehorn", 6411]
         ],
         cls_ridgehorn: [
            [0, "rh_ridge", "region"],
            [1700, "rh_hall"],
            [3700, "rh_shards", "region"]
         ],
         // Chapters 20 and 22.
         cls_arberrang_outer_gate2: [
            [0, "g2_stair", "region"],
            [2600, "g2_houses", "region"],
            [4100, "g2_tree"],
            [5600, "g2_posts"],
            [6600, "g2_wall", "region"],
            [8900, "g2_gate", 9585]
         ],
         cls_inner_earth_cave: [
            [0, "iec_cavern", "region"],
            [2300, "iec_light"],
            [2800, "iec_mouth", 3328]
         ],
         wld_valkajokull: [
            [0, "vk_cliffs", "region"],
            [3300, "vk_lights", "region"],
            [6000, "vk_storm", "region"],
            [8000, "vk_sea", "region"],
            [12900, "vk_shore", "region"],
            [16300, "vk_crystals", "region"],
            [18000, "vk_slopes", "region"],
            [20300, "vk_arch", "region"],
            [21900, "vk_tower", 22931]
         ],
         cls_afterworld: [
            [0, "aw_night", "region"],
            [1500, "aw_bridge", 2946]
         ],
         cls_white_tower_top: [
            [0, "wt_causeway", "region"],
            [1900, "wt_spire", 3156]
         ],
         cls_godstone_dredge: [
            [0, "gd_plain", "region"],
            [2300, "gd_figure", 3836]
         ],
         // Modes.
         wld_survival: [
            [0, "srv_start", "region"],
            [300, "srv_darkness"],
            [800, "srv_gate", "region"],
            [1900, "srv_serpent", "region"],
            [2900, "srv_palisade", "region"],
            [4300, "srv_portrait", "region"],
            [5900, "srv_tree", "region"],
            [7500, "srv_staves", "region"],
            [9100, "srv_spiral", "region"],
            [9600, "srv_darkness_near"],
            [10700, "srv_red_serpent", "region"],
            [12300, "srv_end", "region"]
         ]
      };

      public static const SCENES:Array = [
         // Chapters 16 and 17.
         {happening: "16_start", action: "SCENE", lines: [
            [0, "arberrang_vista"]
         ]},
         {happening: "auto_cin", action: "WAIT_READY", scene: "cin_kings_quarters", lines: [
            [0, "kq_hall"],
            [0, "kq_petrus"],
            [0, "kq_rook", {hero_rook: 1}],
            [0, "kq_alette", {hero_alette: 1}],
            [0, "kq_ludin", {ludin_state: 1}],
            [0, "kq_ludin", {ludin_state: 2}],
            [0, "kq_ludin", {ludin_state: 3}],
            [0, "kq_ludin", {ludin_state: 4}],
            [0, "kq_canary_hakon"]
         ]},
         // Chapters 18 and 19.
         {happening: "wall_crash1", action: "WAIT", scene: "cls_arberrang_outer_gate", lines: [
            [0, "og_crash"]
         ]},
         {happening: "timber1", action: "WAIT", scene: "cls_arberrang_outer_gate", lines: [
            [0, "og_log1"]
         ]},
         {happening: "timber_4", action: "WAIT", scene: "cls_arberrang_outer_gate", lines: [
            [0, "og_log2"]
         ]},
         {happening: "timber_2", action: "WAIT", scene: "cls_arberrang_outer_gate", lines: [
            [0, "og_log1"]
         ]},
         {happening: "timber_3", action: "WAIT", scene: "cls_arberrang_outer_gate", lines: [
            [0, "og_log2"]
         ]},
         {happening: "cin_script", action: "WAIT", scene: "cin_ridgehorn", lines: [
            [0, "crh_tower"]
         ]},
         {happening: "part1", action: "WAIT", scene: "cin_ridgehorn_pit", lines: [
            [0, "crp_chamber"]
         ]},
         {happening: "part2", action: "WAIT", scene: "cin_ridgehorn_pit", lines: [
            [0, "crp_edge"]
         ]},
         // Chapters 20 and 22.
         {happening: "auto_cin", action: "HAPPENING", scene: "cin_heros_fate", lines: [
            [0, "hf_host"],
            [0, "hf_rook", {hero_rook: 1}],
            [0, "hf_alette", {hero_alette: 1}],
            [0, "hf_oddleif", {"20_baby_alone": 1}]
         ]},
         {happening: "auto", action: "WAIT", scene: "cin_falling", lines: [
            [0, "falling"],
            [0, "falling_iver"],
            [6000, "falling_rocks"]
         ]},
         {happening: "cin_script", action: "WAIT", scene: "cin_inner_earth", lines: [
            [0, "inner_earth"]
         ]},
         {happening: "serpent_2_anim_burst", action: "MUSIC_ONESHOT", scene: "wld_valkajokull", lines: [
            [0, "serpent_burst"]
         ]},
         {happening: "serpent_4", action: "SOUND_PLAY_EVENT", scene: "wld_valkajokull", lines: [
            [0, "serpent_sinks"]
         ]},
         {happening: "serpent_6", action: "SOUND_PLAY_EVENT", scene: "wld_valkajokull", lines: [
            [0, "serpent_ice"]
         ]},
         {happening: "auto_cin", action: "WAIT", scene: "cin_serpent_rises", lines: [
            [0, "serpent_rises"]
         ]},
         {happening: "choice_4", action: "SCENE", scene: "cin_serpent_rises", lines: [
            [0, "eyvind_strikes"]
         ]},
         {happening: "acv_3_48_fighting_to_live", action: "WAIT", scene: "cin_end_establish_arberrang", lines: [
            [0, "end_sunset", {"22_eyvind_choice": 1}],
            [0, "end_sunset", {"22_eyvind_choice": 2}],
            [0, "end_sunset", {"22_eyvind_choice": 5}],
            [0, "end_rocks", {"22_eyvind_choice": 1}],
            [0, "end_city_1", {"22_eyvind_choice": 1, curr_event: 0}],
            [0, "end_city_1", {"22_eyvind_choice": 1, curr_event: 1}],
            [0, "end_city_2", {"22_eyvind_choice": 1, curr_event: 2}],
            [0, "end_city_3", {"22_eyvind_choice": 1, curr_event: 3}],
            [0, "end_city_3", {"22_eyvind_choice": 1, curr_event: 4}],
            [0, "end_city_3", {"22_eyvind_choice": 1, curr_event: 5}],
            [0, "end_city_3", {"22_eyvind_choice": 1, curr_event: 6}],
            [0, "end_city_3", {"22_eyvind_choice": 1, curr_event: 7}],
            [0, "end_city_3", {"22_eyvind_choice": 1, curr_event: 8}],
            [0, "end_city_1", {"22_eyvind_choice": 2, curr_event: 0}],
            [0, "end_city_1", {"22_eyvind_choice": 2, curr_event: 1}],
            [0, "end_city_2", {"22_eyvind_choice": 2, curr_event: 2}],
            [0, "end_city_3", {"22_eyvind_choice": 2, curr_event: 3}],
            [0, "end_city_3", {"22_eyvind_choice": 2, curr_event: 4}],
            [0, "end_city_3", {"22_eyvind_choice": 2, curr_event: 5}],
            [0, "end_city_3", {"22_eyvind_choice": 2, curr_event: 6}],
            [0, "end_city_3", {"22_eyvind_choice": 2, curr_event: 7}],
            [0, "end_city_3", {"22_eyvind_choice": 2, curr_event: 8}],
            [0, "end_city_1", {"22_eyvind_choice": 5, curr_event: 0}],
            [0, "end_city_1", {"22_eyvind_choice": 5, curr_event: 1}],
            [0, "end_city_2", {"22_eyvind_choice": 5, curr_event: 2}],
            [0, "end_city_3", {"22_eyvind_choice": 5, curr_event: 3}],
            [0, "end_city_3", {"22_eyvind_choice": 5, curr_event: 4}],
            [0, "end_city_3", {"22_eyvind_choice": 5, curr_event: 5}],
            [0, "end_city_3", {"22_eyvind_choice": 5, curr_event: 6}],
            [0, "end_city_3", {"22_eyvind_choice": 5, curr_event: 7}],
            [0, "end_city_3", {"22_eyvind_choice": 5, curr_event: 8}],
            [0, "end_dark", {"22_eyvind_choice": 3}],
            [0, "end_dark", {"22_eyvind_choice": 4}]
         ]},
         {happening: "acv_3_4_guided", action: "WAIT", scene: "cin_end_destroyed_landscape", lines: [
            [0, "end_survivors"],
            [0, "end_serpent", {"22_eyvind_choice": 1}]
         ]},
         {happening: "choice_1", action: "SCENE", scene: "cin_end_establish_arberrang", lines: [
            [0, "end_hall", {arberrang_is_dead: 1}],
            [0, "end_hall_juno", {arberrang_is_dead: 1, juno_sole_survivor: 1}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 1}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 2}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 3}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 4}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 1}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 2}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 3}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 4}]
         ]},
         {happening: "choice_2", action: "SCENE", scene: "cin_end_establish_arberrang", lines: [
            [0, "end_hall", {arberrang_is_dead: 1}],
            [0, "end_hall_juno", {arberrang_is_dead: 1, juno_sole_survivor: 1}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 1}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 2}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 3}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 4}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 1}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 2}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 3}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 4}]
         ]},
         {happening: "choice_5", action: "SCENE", scene: "cin_end_establish_arberrang", lines: [
            [0, "end_hall", {arberrang_is_dead: 1}],
            [0, "end_hall_juno", {arberrang_is_dead: 1, juno_sole_survivor: 1}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 1}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 2}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 3}],
            [0, "end_hall_iver", {arberrang_is_dead: 1, juno_sole_survivor: 0, iver_state: 4}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 1}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 2}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 3}],
            [0, "end_hall_eyvind", {arberrang_is_dead: 1, juno_sole_survivor: 0, eyvind_state: 4}]
         ]},
         {happening: "choice_3", action: "SCENE", scene: "cin_end_establish_arberrang", lines: [
            [0, "end_hall"],
            [0, "end_hall_juno", {juno_sole_survivor: 1}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 1}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 2}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 3}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 4}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 1}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 2}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 3}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 4}]
         ]},
         {happening: "choice_4", action: "SCENE", scene: "cin_end_establish_arberrang", lines: [
            [0, "end_hall"],
            [0, "end_hall_juno", {juno_sole_survivor: 1}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 1}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 2}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 3}],
            [0, "end_hall_iver", {juno_sole_survivor: 0, iver_state: 4}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 1}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 2}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 3}],
            [0, "end_hall_eyvind", {juno_sole_survivor: 0, eyvind_state: 4}]
         ]},
         {happening: "meeting", action: "WAIT", scene: "cls_afterworld", lines: [
            [0, "aw_meet"]
         ]},
         // Modes.
         {happening: "auto", action: "WAIT", scene: "cin_survival", once: true, lines: [
            [0, "srv_finale"]
         ]}
      ];

      public static const AUTO:Array = [];

      public static const SHARED:Array = [];

      public static const BATTLE_INTROS:Object = {};

      public static const PORTRAITS:Object = {};
   }
}
