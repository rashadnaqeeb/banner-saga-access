package bsa.content
{
   /** The Banner Saga 2's content: see Content for what each list means. */
   public class Saga2
   {
      public static const VIDEOS:Object = {
         saga1_recap: [
            [500, "saga1_recap_strand"],
            [7900, "saga1_recap_wagon"],
            [16550, "saga1_recap_tapestry"],
            [20500, "saga1_recap_dredge"],
            [24100, "saga1_recap_hall"],
            [30300, "saga1_recap_caravan"],
            [39200, "saga1_recap_doors"],
            [43950, "saga1_recap_alette"],
            [49050, "saga1_recap_hills"],
            [52750, "saga1_recap_juno"],
            [55800, "saga1_recap_menders"],
            [61150, "saga1_recap_coils"],
            [65600, "saga1_recap_serpent"],
            [72800, "saga1_recap_bolverk"],
            [81000, "saga1_recap_bellower"],
            [86550, "saga1_recap_arrow"],
            [92500, "saga1_recap_funeral"]
         ],
         ch08_intro_rook: [
            [650, "ch08_intro_logos"],
            [14900, "ch08_intro_shadows"],
            [24000, "ch08_intro_dredge"],
            [29600, "ch08_intro_iver"],
            [34400, "ch08_intro_rook_mourns"],
            [46800, "ch08_intro_caravan"],
            [63500, "ch08_intro_watcher"],
            [65800, "ch08_intro_dredge_watches"],
            [72300, "ch08_intro_ships"],
            [80650, "ch08_intro_board"]
         ],
         ch08_intro_alette: [
            [650, "ch08_intro_logos"],
            [14900, "ch08_intro_shadows"],
            [24000, "ch08_intro_dredge"],
            [29600, "ch08_intro_iver"],
            [34400, "ch08_intro_alette_mourns"],
            [46800, "ch08_intro_caravan"],
            [63500, "ch08_intro_watcher"],
            [65800, "ch08_intro_dredge_watches"],
            [72300, "ch08_intro_ships"],
            [80650, "ch08_intro_board"]
         ],
         ch08_into_the_abyss: [
            [0, "ch08_into_the_abyss_mist"],
            [4500, "ch08_into_the_abyss_falls"],
            [9500, "ch08_into_the_abyss_birds"]
         ],
         ch08_bolverk_hakon: [
            [0, "ch08_bolverk_hakon_ring"],
            [4400, "ch08_bolverk_hakon_hakon"],
            [6800, "ch08_bolverk_hakon_snarl"],
            [9100, "ch08_bolverk_hakon_grip"],
            [12000, "ch08_bolverk_hakon_roar"]
         ],
         ch11_bolverk_cart: [
            [0, "ch11_bolverk_cart_open"],
            [5550, "ch11_bolverk_cart_bellower"]
         ],
         ch11_eyeless: [
            [900, "ch11_eyeless_leap"],
            [5500, "ch11_eyeless_helm"]
         ],
         ch12_serpent_juno: [
            [0, "ch12_serpent_juno_wood"],
            [1950, "ch12_serpent_juno_juno"],
            [4950, "ch12_serpent_juno_rises"],
            [9900, "ch12_serpent_juno_turn"],
            [11700, "ch12_serpent_juno_crash"]
         ],
         ch13_sundrd_nikels: [
            [0, "ch13_sundrd_nikels_wall"],
            [2500, "ch13_sundrd_nikels_nikels"],
            [5500, "ch13_sundrd_nikels_flame"]
         ],
         ch14_canary: [
            [0, "ch14_canary_band"],
            [4050, "ch14_canary_bow"],
            [6100, "ch14_canary_kneel"]
         ],
         ch15_finale_arrow: [
            [0, "ch15_finale_eyvind"],
            [6000, "ch15_finale_manaharr"],
            [17600, "ch15_finale_arrow_bolverk"],
            [23050, "ch15_finale_serpent"],
            [27600, "ch15_finale_slime"],
            [29500, "ch15_finale_eye"],
            [32600, "ch15_finale_rises"],
            [37300, "ch15_finale_arrow_reach"],
            [41800, "ch15_finale_arrow_pull"],
            [46100, "ch15_finale_arrow_eyes"],
            [50900, "ch15_finale_arberrang"],
            [61000, "ch15_finale_juno"],
            [66600, "ch15_finale_reach"],
            [69800, "ch15_finale_touch"]
         ],
         ch15_finale_no_arrow: [
            [0, "ch15_finale_eyvind"],
            [6000, "ch15_finale_manaharr"],
            [17600, "ch15_finale_no_arrow_bolverk"],
            [23050, "ch15_finale_serpent"],
            [27600, "ch15_finale_slime"],
            [29500, "ch15_finale_eye"],
            [32600, "ch15_finale_rises"],
            [41800, "ch15_finale_arberrang"],
            [51900, "ch15_finale_juno"],
            [57500, "ch15_finale_reach"],
            [60700, "ch15_finale_touch"]
         ]
      };

      public static const ROADS:Object = {
         // Chapters 8 and 9.
         wld_ormsdalr: [
            [0, "ormsdalr_river", "region"],
            [1900, "ormsdalr_islets", "region"],
            [3300, "ormsdalr_godstone", 4000],
            [4324, "ormsdalr_cliffs", "region"],
            [4796, "ormsdalr_birds"],
            [5000, "ormsdalr_mist"]
         ],
         wld_ormsachasm: [
            [0, "chasm_ships", "region"],
            [840, "chasm_brink", "region"],
            [1269, "chasm_rockdrop1"],
            [2000, "chasm_gulf", "region"],
            [2309, "chasm_rockdrop2"],
            [3300, "chasm_ormsdalr", 4404],
            [3626, "chasm_rockdrop3"],
            [4130, "chasm_rockdrop4"]
         ],
         wld_bindal: [
            [0, "bindal_leave", "region"],
            [1000, "bindal_village", 1746],
            [1750, "bindal_snowline", "region"],
            [2100, "bindal_godstone", 2679],
            [2700, "bindal_mountains", "region"],
            [3106, "bindal_snow_early"],
            [3300, "bindal_refugees"],
            [4300, "bindal_valley", "region"],
            [4656, "bindal_snow_heavy"],
            [4872, "bindal_blizzard"],
            [5225, "bindal_fog"],
            [5350, "bindal_town", 6186],
            [5882, "bindal_foggier"]
         ],
         // Chapters 10 and 12.
         wld_fiskivik: [
            [0, "fisk_valley", "region"],
            [1900, "fisk_brambles", "region"],
            [2159, "fisk_nosnow"],
            [2488, "fisk_rain"],
            [2777, "fisk_bog"],
            [3200, "fisk_roots", 3941],
            [4000, "fisk_plains", "region"],
            [4135, "fisk_rainstops"],
            [4300, "fisk_grundar", 5408],
            [5600, "fisk_grass", "region"],
            [7400, "fisk_downs", "region"],
            [8400, "fisk_lundar", 9468],
            [9900, "fisk_leave_lundar", "region"],
            [11028, "fisk_oldwood", "region"],
            [11100, "fisk_spores_yellow"],
            [12006, "fisk_spores_green"],
            [12400, "fisk_ettingbekr", 13276],
            [13300, "fisk_deepwood", "region"],
            [14577, "fisk_spores_blue"],
            [14963, "fisk_purplehills", "region"],
            [16000, "fisk_ridge", 17174],
            [16029, "fisk_spores_red"]
         ],
         cls_lundar: [
            [2000, "lundar_horseborn"],
            [5144, "lundar_leave", "region"]
         ],
         wld_fiskivik2: [
            [0, "f2_serpent", "region"],
            [2291, "f2_mist"],
            [2350, "f2_coast", "region"],
            [2504, "f2_snow_eases"],
            [2800, "f2_fiskivik", 4223]
         ],
         wld_cave: [
            [0, "cave_mouth", "region"],
            [961, "cave_deep", "region"],
            [2100, "cave_glow"],
            [2804, "cave_hollow", "region"],
            [4484, "cave_dark", "region"],
            [5000, "cave_daylight"],
            [5520, "cave_exit", "region"],
            [5792, "cave_curve"]
         ],
         // Chapters 13 and 15.
         wld_oldford: [
            [0, "of_night", "region"],
            [900, "of_berries"],
            [1500, "of_cliff", 2745],
            [2887, "of_darkness", "region"],
            [4500, "of_ridge", "region"],
            [6000, "of_oldford", 7258]
         ],
         cls_godstone_oldford: [
            [0, "byg_wood", "region"],
            [3000, "byg_face", 4077],
            [4869, "byg_cliff", "region"]
         ],
         cls_oldford: [
            [0, "cof_river", "region"],
            [3300, "cof_town", 4449]
         ],
         wld_arberrang: [
            [0, "arb_valley", "region"],
            [1600, "arb_sea", "region"],
            [3000, "arb_lauga", 4340],
            [4454, "arb_terraces", "region"],
            [4600, "arb_arberrang", 5578],
            [5100, "arb_coast"]
         ],
         cls_godstone_fieldgate: [
            [0, "lauga_arch", "region"],
            [2200, "lauga_face", 2920],
            [3887, "lauga_leave", "region"]
         ],
         // Modes.
         wld_survival: [
            [0, "srv_start", "region"],
            [1300, "srv_shore", "region"],
            [2700, "srv_bird", "region"],
            [4300, "srv_tendrils", "region"],
            [5800, "srv_deer", "region"],
            [7000, "srv_march", "region"],
            [8500, "srv_eye", "region"],
            [10400, "srv_face", "region"],
            [11800, "srv_procession", "region"],
            [13700, "srv_hill", "region"],
            [15000, "srv_hair", "region"],
            [16600, "srv_end", "region"]
         ]
      };

      public static const SCENES:Array = [
         // Chapters 8 and 9.
         {happening: "fading", scene: "cin_river_logo", action: "WAIT", lines: [
            [0, "river_logo_rook", {hero_rook: 1}],
            [0, "river_logo_alette", {hero_alette: 1}]
         ]},
         {happening: "cin_part09", action: "CAMERA_SPLINE", id: "cin_part09", lines: [
            [0, "map_part9"]
         ]},
         {happening: "raise_rock_1", action: "ANIM_PATH_START", id: "3_walk_back_rock_1_1", lines: [
            [0, "ormsachasm_rock1"]
         ]},
         {happening: "raise_rock_2", action: "ANIM_PATH_START", id: "3_walk_back_rock_2_1", lines: [
            [0, "ormsachasm_rock2"]
         ]},
         {happening: "raise_rock_3", action: "ANIM_PATH_START", id: "3_walk_back_rock_3_1", lines: [
            [0, "ormsachasm_rock3"]
         ]},
         {happening: "auto", scene: "cin_bolverkdream1", action: "WAIT", lines: [
            [0, "bolverk_dream1"]
         ]},
         // Chapters 10 and 12.
         {happening: "cin_part10", action: "WAIT", lines: [
            [0, "map_part10"],
            [8000, "map_part10_rook", {hero_rook: 1}],
            [8000, "map_part10_alette", {hero_alette: 1}]
         ]},
         {happening: "cin_part11", action: "WAIT", lines: [
            [0, "map_part11"],
            [8000, "map_part11_caravan"]
         ]},
         {happening: "cin_part12", action: "WAIT", lines: [
            [0, "map_part12"],
            [12000, "map_part12_rook", {hero_rook: 1}],
            [12000, "map_part12_alette", {hero_alette: 1}]
         ]},
         {happening: "pan_cin_map_s2", action: "CAMERA_SPLINE", id: "cin_map_s2", lines: [
            [0, "map_s2"]
         ]},
         {happening: "10_pop_plainsrumble", action: "ANIM_PATH_START", id: "eq_back_anim", lines: [
            [0, "plains_quake"]
         ]},
         {happening: "10_pop_ettingbekr_fire", action: "POPUP", lines: [
            [0, "oldwood_burned", {"10_ettingbekr_fire": 1}],
            [0, "oldwood_burned", {"10_ettingbekr_fire": 0, "10_ettingbekr_fire2": 1}]
         ]},
         {happening: "auto", action: "BATTLE_SPAWN", scene: "btl_wilderness_snow2_attacked", lines: [
            [0, "snow2_ambush"]
         ]},
         {happening: "_finish_eyeless_rocks", action: "ANIM_PATH_START", id: "rock1", lines: [
            [0, "eyeless_cavein"]
         ]},
         {happening: "10_serpent_speak1", action: "ANIM_PATH_START", id: "serpent", lines: [
            [0, "serpent_dream_appears"]
         ]},
         {happening: "rainbow", action: "ANIM_PATH_START", id: "rainbow", lines: [
            [0, "serpent_dream_rainbow"]
         ]},
         {happening: "auto", scene: "cin_juno_serpent", action: "CAMERA_PAN", lines: [
            [0, "juno_serpent_body"],
            [0, "juno_serpent_rook", {hero_rook: 1}],
            [0, "juno_serpent_alette", {hero_alette: 1}]
         ]},
         {happening: "serpent_move", action: "ANIM_PATH_START", id: "serpent_1a", lines: [
            [0, "f2_serpent_moves"]
         ]},
         {happening: "caravan_stop", action: "ANIM_PATH_START", id: "splash_1", lines: [
            [0, "f2_serpent_sinks"],
            [2500, "f2_serpent_tail"]
         ]},
         {happening: "pan_to_skiff", action: "CAMERA_PAN", lines: [
            [0, "f2_skiff"]
         ]},
         {happening: "11_bolverk_speak", action: "CAMERA_PAN", lines: [
            [0, "cave_bolverk_view"]
         ]},
         {happening: "auto", scene: "cin_bolverkdream2", action: "WAIT", lines: [
            [0, "bolverk_dream2"]
         ]},
         // Chapters 13 and 15.
         {happening: "cin_part13", action: "WAIT", once: true, lines: [
            [0, "map_part13"],
            [8000, "map_part13_caravan"]
         ]},
         {happening: "auto", scene: "cin_bolverkdream3", action: "WAIT", lines: [
            [0, "bolverk_dream3"]
         ]},
         {happening: "setup", scene: "btl_oldford", action: "WAIT", lines: [
            [0, "oldford_dredge"],
            [9000, "oldford_ravens"]
         ]},
         {happening: "cin_part14", action: "WAIT", once: true, lines: [
            [0, "map_part14"],
            [8000, "map_part14_rook", {hero_rook: 1}],
            [8000, "map_part14_alette", {hero_alette: 1}]
         ]},
         {happening: "first", scene: "cin_arberrang", action: "WAIT_READY", lines: [
            [0, "ca_tent"],
            [0, "ca_others"],
            [0, "ca_rook", {hero_rook: 1}],
            [0, "ca_alette", {hero_alette: 1}],
            [0, "ca_ludin", {ludin_state: 1}],
            [0, "ca_dagr", {dagr_state: 1}]
         ]},
         {happening: "auto", scene: "btl_arberrang_gate", action: "BATTLE_UNIT_ABILITY", id: "king", lines: [
            [0, "arbgate_host"],
            [4500, "arbgate_walls"]
         ]},
         {happening: "cin_part15", action: "WAIT", once: true, lines: [
            [0, "map_part15"],
            [8000, "map_part15_caravan"]
         ]},
         {happening: "auto", scene: "cin_manaharr", action: "WAIT_READY", lines: [
            [0, "manaharr_tower"]
         ]},
         {happening: "auto", scene: "cin_bolverk_in_manaharr1", action: "WAIT", once: true, lines: [
            [0, "manaharr1_hall"],
            [0, "manaharr1_fight"]
         ]},
         {happening: "auto", scene: "cin_bolverk_in_manaharr2", action: "WAIT_READY", lines: [
            [0, "manaharr2_juno"]
         ]},
         {happening: "auto", scene: "cin_bolverk_in_manaharr2", action: "WAIT", lines: [
            [0, "manaharr2_bolverk"]
         ]},
         // Modes.
         {happening: "auto", action: "WAIT", scene: "cin_survival", once: true, lines: [
            [0, "srv_finale"]
         ]}
      ];

      public static const AUTO:Array = [];

      public static const SHARED:Array = ["cmp_forest", "btl_training", "btl_snow_wilderness", "btl_forest_wilderness", "map_camp", "cmp_bolverk", "btl_grassland", "cmp_grassland", "cmp_oldwood", "cmp_cave", "cmp_oldford", "btl_snow_wilderness2", "btl_forest_village", "stg_village_snow", "stg_tent"];

      public static const BATTLE_INTROS:Object = {};

      public static const PORTRAITS:Object = {};
   }
}
