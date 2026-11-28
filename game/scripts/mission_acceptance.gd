extends Node
var game: Node
var checks: Array=[]
var failed=false
func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func key(action: String,down: bool) -> void:
 var event=InputEventAction.new();event.action=action;event.pressed=down;Input.parse_input_event(event)
func check(id: String,ok: bool,detail=null) -> void:
 checks.append({"check":id,"pass":ok,"detail":detail})
 if not ok:failed=true
 print("MISSION_CHECK ",id," ",ok," ",detail)
func capture(id: String) -> void:
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw;game.capture(id)
func arrange(stage: int,at: Vector2,freeze: bool=true) -> void:
 for action in ["right","left","jump","attack","interact"]:key(action,false)
 game.puzzle_states={};game.load_level(stage,at);game.player.invincible=1000
 if freeze:
  for enemy in game.enemies:enemy.set_physics_process(false)
 await wait(0.2)
 game.toasts.clear();game.mission.clear_radio()
func press(at: Vector2) -> void:
 game.player.position=at;game.player.velocity=Vector2.ZERO
 await get_tree().process_frame
 key("interact",true);await wait(0.12);key("interact",false);await wait(0.12)
func move_to(at: Vector2,jump: bool=false) -> void:
 if jump:key("jump",true)
 for frame in 120:
  key("right",game.player.position.x<at.x-7);key("left",game.player.position.x>at.x+7)
  if jump and frame==13:key("jump",false)
  if jump and frame==16:key("jump",true)
  if frame==31:key("jump",false)
  await get_tree().physics_frame
  if frame>36 and game.player.is_on_floor() and absf(game.player.position.x-at.x)<15:break
 for action in ["right","left","jump"]:key(action,false)
 await wait(0.1)
func run() -> void:
 await wait(0.3)
 await capture("01_title")
 game.hud.show_menu("briefing");await wait(0.1);await capture("02_briefing")
 key("pause",true);await wait(0.1);key("pause",false)
 check("escape_leaves_focused_briefing",game.hud.menu_mode=="title")
 check("five_briefing_rows",game.mission.story.briefing.size()==5)
 check("new_window_title",game.get_window().title.contains("名单之外"),game.get_window().title)
 check("save_directory_preserved",OS.get_user_data_dir().replace("\\","/").ends_with("/Godot/app_userdata/雨线：折返协议"),OS.get_user_data_dir())
 check("all_five_operators_retained",game.ROLES==["amiya","kaltsit","texas","mizuki","exusiai"])
 game.new_game()
 await wait(1)
 check("intro_waits_for_original_voice",not game.mission.radio_queue.is_empty() or not game.mission.radio.is_empty())
 game.combat.voice.stop();await wait(0.15)
 check("new_game_has_rodes_dialogue",game.mission.radio.get("speaker","")=="阿米娅" and "罗德岛" in game.mission.radio.get("text",""),game.mission.radio)
 await capture("03_intro_radio")
 key("pause",true);await wait(0.1);key("pause",false)
 check("escape_pauses_game",game.paused and game.hud.menu_mode=="pause")
 game.hud.show_menu("briefing");key("pause",true);await wait(0.1);key("pause",false)
 check("escape_resumes_from_paused_submenu",not game.paused and game.hud.menu_mode=="")
 for rows in game.mission.story.events.values():
  for row in rows:check("radio_fits_"+str(row.speaker)+str(row.text.length()),game.font.get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=684,row.text)
 for stage in 3:
  await arrange(stage,Vector2(160,660))
  for i in 2:check("record_from_story_%d_%d" % [stage,i],game.pickups[i].title==game.mission.story.records[stage][i].title)
 await arrange(0,Vector2(2620,660))
 check("operator_health_20",game.player.max_hp==20)
 game.combat.ensure_companion();check("mon3tr_health_25",game.combat.companion.max_hp==25)
 game.player.resonance=0;await wait(2)
 check("natural_energy_1_25",absf(game.player.resonance-2.5)<0.1,game.player.resonance)
 check("new_gate_sealed_and_closed",game.mission.exit_gate.sealed and not game.mission.exit_gate.opened)
 check("upper_lane_has_native_rifle",game.enemies.any(func(e):return e.kind=="rifle" and e.position.y==420))
 await press(Vector2(2620,660))
 check("unpowered_hoist_cannot_move",game.mission.hoist.mode=="high")
 game.industry.state.solved=true;game.industry.restore_bridge()
 check("first_power_does_not_unlock_far_bridge",not game.world.floor_at(3550) and game.world.floor_at(1850))
 game.camera_x=2100;game.view_camera.position=Vector2(2820,405);game.player.position=Vector2(2620,660);await wait(0.4)
 await capture("04_yard_dark")
 await press(Vector2(2620,660));await wait(2.0)
 check("F_lowers_hoist",game.mission.hoist.mode=="low" and absf(game.mission.hoist.position.y-625)<1,game.mission.hoist.position)
 var q=PhysicsRayQueryParameters2D.create(Vector2(2750,565),Vector2(3260,565),17)
 var hit=game.world.get_world_2d().direct_space_state.intersect_ray(q)
 check("low_hoist_blocks_real_ray",not hit.is_empty() and hit.collider==game.mission.hoist)
 game.player.position=Vector2(2800,515);game.player.velocity=Vector2.ZERO;await wait(0.2)
 await move_to(Vector2(3030,517),true)
 check("jump_onto_low_hoist",game.player.is_on_floor() and absf(game.player.position.y-517)<3,{"at":game.player.position})
 await capture("05_hoist_as_catwalk")
 await move_to(Vector2(3290,420),true)
 check("hoist_to_flank_platform",game.player.is_on_floor() and absf(game.player.position.y-420)<3,game.player.position)
 game.player.position=Vector2(2880,660);game.player.velocity=Vector2.ZERO
 game.combat.voice.stop();game.mission.clear_radio()
 await press(Vector2(2880,660));await wait(4)
 check("power_under_live_threat_no_clear_required",game.mission.state.yard_power and game.enemies.any(func(e):return not e.dead))
 check("power_opens_door_and_road",game.mission.exit_gate.opened and game.world.floor_at(3550))
 await wait(2.0)
 check("power_warms_all_three_lamps",game.mission.lamps.all(func(l):return l.energy>0.5))
 check("shelter_changes_rain",game.mission.sheltered())
 await capture("06_yard_power")
 var old_interactions=game.stats.get("interactions",0)
 await press(Vector2(2880,660));await wait(0.5)
 check("power_not_repeatable",game.mission.channel=="" and game.stats.get("interactions",0)==old_interactions)
 await press(Vector2(2620,660));await wait(2)
 var shield=game.spawn_enemy("shield",Vector2(3030,660));shield.set_physics_process(false)
 await press(Vector2(2780,660));await wait(0.8)
 check("high_release_crushes_shield",shield.dead,{"hp":shield.hp,"load":game.mission.hoist.position})
 check("released_box_is_solid_cover",game.mission.hoist.landed and game.mission.hoist.mode=="released")
 await capture("07_dropped_cover")
 game.write_save();var saved=game.puzzle_states.duplicate(true)
 game.load_level(0,Vector2(2880,660));await wait(0.3)
 for e in game.enemies:e.set_physics_process(false)
 check("retry_restores_hoist_and_power",game.mission.hoist.landed and game.mission.exit_gate.opened and game.world.floor_at(3550))
 game.player.position=Vector2(3290,660);game.player.velocity=Vector2.ZERO
 var mover=game.spawn_enemy("shield",Vector2(2800,660));mover.cooldown=1000
 await wait(5)
 check("shield_navigates_dropped_cover",mover.position.x>3160 and mover.nav.jumps_started>0,{"at":mover.position,"jumps":mover.nav.jumps_started})
 mover.queue_free();game.enemies.erase(mover)
 game.player.position=game.level.relay;game.player.velocity=Vector2.ZERO
 await press(game.level.relay);await wait(4)
 check("relay_does_not_require_massacre",game.relay_on and game.enemies.any(func(e):return not e.dead))
 game.load_level(0);await wait(0.3)
 check("medical_route_saved",game.relay_on)
 await arrange(2,Vector2(2980,660))
 await press(Vector2(2980,660));await wait(4)
 check("terminal_main_route_without_memory",game.industry.state.solved and game.world.floor_at(3280) and not game.industry.state.memory_solved)
 check("optional_memory_does_not_autostart",not game.industry.memory_started)
 game.industry.activate("replay")
 await wait(3.6)
 check("optional_memory_can_start_after_main_terminal",game.industry.memory_started and game.industry.memory_mode=="listen")
 # Isolated floor-contact tests use the actual elevated pads and physics.
 for index in [0,2,1,2]:
  game.player.position=game.industry.memory_pads[index]-Vector2(0,2);game.player.velocity=Vector2.ZERO
  await wait(0.25)
 check("elevated_optional_memory_complete",game.industry.state.memory_solved,{"step":game.industry.memory_step,"errors":game.industry.memory_errors})
 var left_vent=null;var right_vent=null
 for trap in game.industry.traps:
  if trap.position.x==4700:left_vent=trap
  if trap.position.x==5080:right_vent=trap
 check("optional_reward_disables_left_vent_only",not left_vent.powered() and right_vent.powered())
 game.mission.request_route();check("boss_still_required",not game.relay_on and game.mission.channel!="route")
 await capture("08_station_optional")
 game.records=[];game.finish_game();await wait(0.4);await capture("09_ending_no_records")
 check("ending_saves_all_patients_without_records",game.mode=="ending" and game.records.is_empty() and game.mission.story.ending.heading=="十二人，全部登车。")
 game.records=["0_0","0_1","1_0","1_1","2_0","2_1"]
 await wait(0.1);await capture("10_ending_all_records")
 game.hud.selected_record=5;game.hud.show_menu("records")
 await wait(0.1);await capture("11_field_records")
 check("records_can_be_revisited",game.hud.menu_mode=="records" and game.hud.collected_records().size()==6)
 var previous=game.save_data.duplicate(true)
 game.start_cargo_trial();await wait(0.1)
 check("direct_cargo_trial_normal_health_energy",game.practice and game.player.position.x>2200 and game.player.max_hp==20 and game.player.resonance<61 and game.industry.state.solved and not game.mission.state.yard_power)
 game.write_save();check("direct_trial_does_not_overwrite_campaign",game.save_data==previous)
 var f=FileAccess.open(game.qa_output.path_join("mission_acceptance.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"version":"0.7.1","checks":checks,"manual_playtest":false,"normal_full_clear":false,"boundary":"Arranged starts, frozen enemies and invulnerability. Real input, collision and stage state checks. Screenshots are directed visual review, not user acceptance."},"\t"))
 print("MISSION_ACCEPTANCE_COMPLETE ",not failed)
 game.request_quit(1 if failed else 0)
