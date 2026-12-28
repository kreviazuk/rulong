#!/bin/zsh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
export JAVA_HOME=$(/usr/libexec/java_home -v 17)
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
apk="$PWD/dist/MapleBay-0.16.1.apk"
game="$PWD/.tools/voice/maple-base.apk"
preset=Android
coast=false
private=false
fetch_options=()
package_options=()
extra_suites=()
case "${1:-}" in
  ""|--verify-apk) ;;
  --coast|--verify-coast|--coast-private|--verify-coast-private)
    coast=true
    apk="$PWD/dist/MapleBay-0.35.0-coast.apk"
    game="$PWD/.tools/voice/maple-coast-base.apk"
    preset="Android Coast"
    fetch_options=(--coast)
    package_options=(--coast)
    if [[ "$1" == *-private ]]; then
      private=true
      apk="${apk%.apk}-private.apk"
      game="$PWD/.tools/voice/maple-coast-private-base.apk"
      preset="Android Coast Private"
      package_options+=(--with-pages)
    fi
    extra_suites=(cafe_dialogue_test cafe_progress_test cafe_flow_test coast_cafe_coaching_test world_context_test coast_test coast_language_test coast_home_test coast_town_test coast_route_test trade_parser_test trade_follow_test trade_phrases_test trade_coach_test trade_checkout_test trade_english_test trade_priority_test trade_test life_path_test first_day_test coast_solo_test town_solo_test trade_solo_test terrace_test coast_explore_test coast_cycle_test coast_neighbors_test coast_travel_test coast_guide_test coast_bay_test coast_horizon_test)
    extra_suites+=(cashier_book_test coast_cashier_test hotel_book_test hotel_rooms_test coast_hotel_test)
    extra_suites+=(taxi_book_test taxi_routes_test coast_taxi_test)
    extra_suites+=(developer_book_test developer_rules_test coast_developer_test)
    extra_suites+=(cafe_path_book_test cafe_path_tasks_test coast_cafe_paths_test)
    extra_suites+=(cafe_special_book_test coast_cafe_special_test)
    extra_suites+=(friend_book_test friend_game_test coast_friend_plans_test)
    extra_suites+=(friend_schedule_test friend_return_lines_test friend_return_test coast_friend_return_test)
    extra_suites+=(friend_story_lines_test friend_story_book_test coast_friend_stories_test)
    extra_suites+=(first_date_lines_test first_date_book_test coast_first_date_test)
    extra_suites+=(coast_home_layout_test coast_crowd_test coast_game_table_test bay_board_test bay_mahjong_test coast_bay_games_test)
    extra_suites+=(coast_daily_test coast_home_living_test coast_neighborhood_test coast_pastimes_test coast_wardrobe_test)
    extra_suites+=(coast_home_words_test coast_life_day_test coast_arcade_test coast_home_prize_test)
    extra_suites+=(pool_table_test pool_match_test pool_book_test coast_pool_test)
    extra_suites+=(legend_book_test legend_shots_test coast_legend_test)
    extra_suites+=(picnic_book_test picnic_chat_test coast_picnic_test)
    extra_suites+=(handover_book_test coast_handover_test)
    extra_suites+=(midnight_book_test coast_midnight_test)
    extra_suites+=(dawn_book_test dawn_flock_test coast_dawn_test)
    extra_suites+=(sun_book_test sun_room_test coast_sun_test)
    extra_suites+=(camp_book_test coast_camp_test)
    extra_suites+=(dive_book_test coast_dive_test)
    extra_suites+=(stars_book_test coast_stars_test)
    extra_suites+=(lights_circles_test lights_sidewalk_test lights_together_test coast_duo_test coast_sidewalk_test)
    extra_suites+=(lights_stories_test lights_bonds_test lights_vitality_test lights_architecture_test coast_stories_test)
    extra_suites+=(lights_destinations_test coast_destinations_test lights_school_test coast_school_test coast_motors_test)
    extra_suites+=(lights_town_memory_test lights_sport_stage_test lights_craft_stage_test lights_shop_stage_test)
    extra_suites+=(coast_rec_stage_test lights_work_stage_test festival_booths_test festival_sport3d_test coast_bay30_test)
    extra_suites+=(lights_ties_stage_test lights_birthday_stage_test lights_fair_stage_test lights_career_stage_test lights_pairs_stage_test lights_grow_stage_test market_kitchen_stage_test)
    extra_suites+=(lights_gazette_test lights_chapters_test lights_trips_test lights_league_test lights_motors_test lights_marina_test lights_craft_test lights_pocket_test coast_bay29_test)
    extra_suites+=(lights_childhood_test lights_ties_test lights_lanes_test lights_outings_test lights_islet_test coast_bay28_test)
    extra_suites+=(lights_pets_test lights_forecast_test lights_shopfront_test lights_moving_test lights_bequest_test coast_shore_test)
    extra_suites+=(lights_roots_test lights_routines_test lights_tensions_test lights_commons_test coast_commons_test)
    extra_suites+=(lights_romance_test lights_workday_test lights_renovation_test lights_calls_test coast_openhouse_test)
    extra_suites+=(lights_hearth_test lights_stage_test lights_growth_test lights_visits_test coast_hearth_test)
    extra_suites+=(lights_walk_test lights_landmarks_test lights_escort_test coast_walk_test)
    extra_suites+=(lights_life_test lights_build_test lights_family_test lights_town_test coast_lights_test)
    extra_suites+=(festival_book_test festival_races_test festival_physics_test festival_town_test coast_festival_test)
    extra_suites+=(bay32/outdoors_test bay32/activities_test bay32/companions_test coast_bay32_test)
    extra_suites+=(bay33/pilot/test bay33/terminal/test bay33/drive/test bay33/interior/test bay33/kitchen/test)
    extra_suites+=(bay33/trails/test bay33/watersports/test bay33/visitors/test bay33/dialogue/test bay33/journal/test)
    extra_suites+=(bay33/transport_test bay33/home_test bay33/social_test bay33/upgrade_test coast_bay33_test)
    extra_suites+=(bay34/ski/test bay34/balloon/test bay34/rescue/test bay34/fossil/test bay34/foodtruck/test)
    extra_suites+=(bay34/florist/test bay34/greenhouse/test bay34/grooming/test bay34/mystery/test bay34/wordhunt/test)
    extra_suites+=(bay34/outings_test bay34/workshop_test bay34/quest_test bay34/upgrade_test coast_bay34_test)
    extra_suites+=(bay35/bus/test bay35/pitstop/test bay35/baggage/test bay35/climb/test bay35/rov/test)
    extra_suites+=(bay35/beacon/test bay35/patisserie/test bay35/library/test bay35/dubbing/test bay35/sentences/test)
    extra_suites+=(bay35/outdoor_test bay35/indoor_test viu_test)
    extra_suites+=(coast_position_test coast_harbor_test coast_harbor_entry_test)
    extra_suites+=(word_park_book_test word_park_test)
    extra_suites+=(quay_land_test quay_hall_test quay_fixture/passport_test quay_integration_test)
    extra_suites+=(quay_rings_test quay_stars_test quay_dash_test quay_wheel_test)
    extra_suites+=(quay_aquarium_test quay_glass_test quay_radio_test quay_photos_test)
    ;;
  *) echo "Usage: ./build.sh [--verify-apk|--coast|--verify-coast|--coast-private|--verify-coast-private]" >&2; exit 2 ;;
esac
mkdir -p dist output
touch dist/.gdignore output/.gdignore
function build_maple_game() {
  if [[ "$private" == true && ( ! -d assets/word_park || ! -s assets/viu_e.zip || ! -s assets/viu_i.zip ) ]]; then
    echo "Private build requires assets/word_park/, assets/viu_e.zip and assets/viu_i.zip. See EXTENSIONS.md." >&2
    exit 1
  fi
  python3 art/font.py
  python3 tools/verify.py
  python3 -B tools/check_english.py
  python3 -B tools/check_language.py
  python3 tools/check_errands.py
  python3 tools/check_stories.py
  python3 tools/check_stall.py
  python3 tools/check_deliveries.py
  python3 tools/check_ruby.py
  python3 tools/check_neighbors.py
  python3 -B tools/check_plays.py
  python3 -B tools/check_seasons.py
  python3 -B tools/check_growing.py
  python3 -B tools/check_expressions.py
  python3 -B native/fetch.py "${fetch_options[@]}"
  native/compile.sh >output/chat-build.log 2>&1
  (cd native && ./gradlew "-PmapleCoast=$coast" assembleDebug >../output/voice-build.log 2>&1)
  "$engine" --headless --audio-driver Dummy --import >output/import.log 2>&1
  "$engine" --headless --audio-driver Dummy --quit-after 500 -s tools/check.gd -- --smoke >output/check.log 2>&1
  grep -E 'Maple Bay tests: .*failures=0' output/check.log
  "$engine" --headless --audio-driver Dummy -s tools/household_test.gd -- --smoke >output/household.log 2>&1
  grep -E 'Household tests: .*failures=0' output/household.log
  "$engine" --headless --audio-driver Dummy -s tools/task_play.gd --quit-after 350 -- --smoke >output/task_play.log 2>&1
  grep -E 'Full task play: .*failures=0' output/task_play.log
  for suite in english_test job_extensions_test extensions_test careers_test service_test social_test taxi_test showroom_test drive_test decor_test ownership_test story_stage_test story_table_test stories_test stall_stage_test stall_packing_test stall_ledger_test stall_test drop_table_test parcel_art_test delivery_book_test deliveries_test ruby_book_test ruby_room_test neighbors_test town_life_test playhouse_stage_test playhouse_book_test playhouse_test quiet_ui_test horizon_test explore_ui_test season_book_test season_test growth_book_test growing_test estate_test journey_test learning_book_test learning_test wardrobe_test "${extra_suites[@]}"; do
    test_options=(--smoke)
    if [[ "$suite" == quay_* || "$suite" == bay32/* || "$suite" == bay33/* || "$suite" == bay34/* || "$suite" == bay35/* || "$suite" == viu_test || "$suite" == coast_bay34_test || "$suite" == coast_*test || "$suite" == market_kitchen_stage_test || "$suite" == lights_escort_test || "$suite" == trade_test || "$suite" == cafe_flow_test || "$suite" == world_context_test || "$suite" == first_day_test || "$suite" == terrace_test || "$suite" == *_solo_test ]]; then test_options+=(--coast); fi
    if [[ "$suite" == word_park_test ]]; then test_options+=(--coast --zh); fi
    if [[ "$suite" == viu_test ]]; then
      test_options+=(--zh)
      if [[ "$private" == true ]]; then test_options+=(--pages); fi
    fi
    if [[ "$private" == true && ( "$suite" == word_park_test || "$suite" == bay34/wordhunt/test ) ]]; then
      test_options+=(--with-pictures)
    fi
    if [[ "$suite" == quay_aquarium_test ]]; then test_options+=(--all-rounds); fi
    limit=500
    if [[ "$suite" == coast_position_test ]]; then limit=2000; fi
    if [[ "$suite" == quay_* || "$suite" == bay32/* || "$suite" == coast_bay32_test || "$suite" == word_park_test ]]; then limit=2100; fi
    if [[ "$suite" == bay33/* || "$suite" == bay34/* || "$suite" == bay35/* || "$suite" == viu_test || "$suite" == coast_bay34_test || "$suite" == coast_bay33_test ]]; then limit=5700; fi
    suite_log="output/${suite//\//_}.log"
    "$engine" --headless --audio-driver Dummy -s "tools/$suite.gd" --quit-after "$limit" -- "${test_options[@]}" >"$suite_log" 2>&1
    if grep -E 'SCRIPT ERROR|ERROR:|FAIL ' "$suite_log"; then exit 1; fi
    grep -E 'failures=0([^0-9]|$)' "$suite_log"
  done
  "$engine" --headless --audio-driver Dummy --export-debug "$preset" "$game" >output/export.log 2>&1
  python3 -B native/package.py "$game" "$apk" "${package_options[@]}"
  if grep -E 'SCRIPT ERROR|ERROR:|FAIL ' output/{import,check,household,task_play,job_extensions_test,extensions_test,export}.log;then exit 1;fi
}
case "${1:-}" in
  ""|--coast|--coast-private) build_maple_game ;;
  --verify-apk|--verify-coast|--verify-coast-private) test -s "$apk" ;;
esac
"$ANDROID_HOME/build-tools/35.0.0/apksigner" verify "$apk"
python3 -B native/check_apk.py "$apk" "${package_options[@]}"
python3 tools/verify.py "$apk"
python3 tools/check_errands.py "$apk"
python3 tools/check_stories.py "$apk"
python3 tools/check_stall.py "$apk"
python3 tools/check_deliveries.py "$apk"
python3 tools/check_ruby.py "$apk"
python3 tools/check_neighbors.py "$apk"
python3 -B tools/check_plays.py "$apk"
python3 -B tools/check_seasons.py "$apk"
python3 -B tools/check_growing.py "$apk"
python3 -B tools/check_expressions.py "$apk"
(cd dist && shasum -a 256 "${apk:t}" >"${apk:t}.sha256")
ls -lh "$apk"
