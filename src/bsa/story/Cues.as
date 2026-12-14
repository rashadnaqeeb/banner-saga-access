package bsa.story
{
   /**
    * When each scene description is said. The text is in the string table
    * as "cine.<key>"; times are milliseconds.
    *
    * Videos: lines at times on the video's own clock.
    *
    * Scenes: a beat starts when an action of the given type (and id) starts
    * in the given happening, optionally only in a scene whose url contains
    * scene. Its lines are timed from that moment; a line with "when" is
    * said only if every saga variable named there has that value. Lines due
    * together are said as one. A beat with "once" is said once per launch.
    * Timed lines still waiting when the scene changes are dropped.
    */
   public class Cues
   {
      /** Keyed by a piece of the video's file name. */
      public static const VIDEOS:Object = {
         tutorial_intro_video1: [
            [300, "video1_logo"],
            [3000, "video1_ubin"],
            [5600, "video1_varl"],
            [8300, "video1_ridge"],
            [17910, "video1_writes"],
            [38830, "video1_fjord"],
            [54350, "video1_bridge"],
            [69150, "video1_camp"],
            [95400, "video1_strand"],
            [102200, "video1_street"],
            [112270, "video1_hall"],
            [121800, "video1_doors"],
            [125800, "video1_burst"],
            [130000, "video1_fight"]
         ],
         tutorial_intro_video2: [
            [0, "video2_open"],
            [55270, "video2_door"],
            [75790, "video2_hall"]
         ]
      };

      /**
       * Travel scenes, keyed by the scene file's name: [distance along the
       * road, key, and either "region" for a line about a whole stretch, or
       * for a landmark the stop it leads to]. Distances are the game's road
       * locations (close_* stops, depart_* where the road resumes after
       * one). Landmarks come a little before their stop, as they come into
       * view, and arriving anywhere before the stop says them again. A
       * stretch starts between a stop and where the road resumes after it,
       * so coming back from the town or camp says the new stretch. A line
       * with neither (weather) is only said in passing. See Road.
       */
      public static const ROADS:Object = {
         // Chapters 1 and 3: Hakon, from Strand to Ridgehorn, left to right.
         wld_ridgehorn: [
            [0, "ridge_strand", "region"],
            [1900, "ridge_vedrfell", 2792],
            [2900, "ridge_hills", "region"],
            [6100, "ridge_valley", 6968],
            [8300, "ridge_godstone", 9112],
            [10304, "ridge_snow"],
            [11300, "ridge_fortress", 13415]
         ],
         // Chapter 3: leaving Ridgehorn, then the pass to Grofheim.
         wld_grofheim: [
            [0, "grof_leave", "region"]
         ],
         wld_grofheim_2: [
            [0, "grof_pass", "region"]
         ],
         // Chapter 2: Rook, from Skogr to Frostvellr.
         wld_einartoft_1: [
            [0, "skogr_forest", "region"],
            [2200, "skogr_woods", "region"],
            [4900, "frost_coast", 5921]
         ],
         // Chapter 4: Rook, across the frozen sea to Einartoft.
         wld_einartoft_2: [
            [0, "ice_sea", "region"],
            [4600, "ice_slab"],
            [7400, "wyrmtoe", 8868],
            [8900, "snow_hills", "region"],
            [15600, "hill_godstone", 16415],
            [19200, "bridge_ahead", 21132]
         ],
         // Chapter 6: south from Einartoft to Boersgard.
         wld_boersgard: [
            [0, "pass_south", "region"],
            [8000, "dundr", 8797],
            [8900, "green_land", "region"],
            [9900, "haukrtorp", 10567],
            [13400, "sigrholm", 14759],
            [15000, "forest_plain", "region"],
            [19000, "plain_village", 19890],
            [26000, "boersgard", 28045]
         ]
      };

      public static const SCENES:Array = [
         // Behind the start menu: after the menu has been announced, which would cut it off.
         {happening: "music_intro", action: "CARAVAN", once: true, lines: [[5000, "title"]]},

         // Map flyovers between chapters.
         {happening: "cin_part2", action: "WAIT", lines: [[0, "map_part2"]]},
         {happening: "cin_part3", action: "WAIT", lines: [[0, "map_part3"]]},
         {happening: "cin_grofheim", action: "WAIT", lines: [[0, "map_grofheim_1"], [8000, "map_grofheim_2"]]},
         {happening: "cin_part4", action: "WAIT", lines: [[0, "map_part4_1"], [9000, "map_part4_2"]]},

         // Chapter 2: the battle scene has a happening of the same name.
         {scene: "cin_rook_alette", happening: "rook_chat", action: "WAIT", lines: [[0, "rook_alette"]]},

         // Animations on the road.
         {happening: "grofheim_anim", action: "ANIM_PLAY", lines: [[0, "grofheim"]]},
         {happening: "start_lightning", action: "ANIM_PLAY", lines: [[0, "ridgehorn"]]},
         // Chapter 4: the earthquake shakes the mountains, far, then middle, then near.
         {happening: "quake2", action: "ANIM_PLAY", lines: [[0, "quake_far"]]},
         {happening: "quake1", action: "ANIM_PLAY", lines: [[0, "quake_mid"]]},
         {happening: "quake3", action: "ANIM_PLAY", lines: [[0, "quake_near"]]},

         // Einartoft: the hall, built from who is still alive.
         {happening: "meeting_chat1", action: "WAIT", lines: [
            [0, "einartoft_hall"],
            [0, "einartoft_mogr", {mogrdied: 0}],
            [0, "einartoft_ludin", {ludindied: 0}],
            [0, "einartoft_yrsa", {yrsadied: 0}],
            [0, "einartoft_rest"]
         ]},
         {happening: "camera_setup", action: "CAMERA_SPLINE", lines: [[0, "bridge"]]},
         {happening: "camera_setup", action: "ANIM_PLAY", lines: [[0, "bridge_serpent"]]},

         // Chapter 5: the serpent breathes fire before and after it talks.
         {happening: "meet_serpent", action: "SPEAK", lines: [[0, "serpent_tower"]]},
         {happening: "meet_serpent", action: "ANIM_PLAY", id: "mc_snake_fire_juno", lines: [[0, "serpent_fire"]]},
         {happening: "exit_cinema", action: "ANIM_PLAY", id: "mc_snake_fire_juno", lines: [[0, "serpent_fire_again"]]},

         // The final battle. 7_alettedoomed is set when Alette carries the arrow.
         {happening: "cin_kill", action: "CAMERA_SPLINE", lines: [
            [0, "bellower_rook", {"7_alettedoomed": 0}],
            [0, "bellower_alette", {"7_alettedoomed": 1}]
         ]},
         {happening: "pan_corpse", action: "CAMERA_SPLINE", lines: [
            [0, "fallen_rook", {"7_alettedoomed": 0}],
            [0, "fallen_alette", {"7_alettedoomed": 1}]
         ]},
         {happening: "bellower_killed", action: "BATTLE_HALT", lines: [[0, "bellower_falls"]]},

         // The funeral (45 seconds) and the boat's last voyage (90).
         {happening: "funeral", action: "CAMERA_SPLINE", lines: [
            [0, "funeral_rook_1", {rookdied: 1}],
            [0, "funeral_alette_1", {alettedied: 1}],
            [14000, "funeral_rook_2", {rookdied: 1}],
            [14000, "funeral_alette_2", {alettedied: 1}],
            [30000, "funeral_drift"]
         ]},
         {happening: "cin_skiffcamera", action: "CAMERA_SPLINE", lines: [
            [0, "credits_lake"],
            [39000, "credits_ghost"],
            [55000, "credits_dark"],
            [74000, "credits_forest"]
         ]}
      ];
   }
}
