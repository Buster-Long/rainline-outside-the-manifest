extends Node
var game: Node
var checks: Array=[]
var failed=false
func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func key(action: String,down: bool) -> void:
 var e=InputEventAction.new();e.action=action;e.pressed=down;Input.parse_input_event(e)
func check(id: String,ok: bool,detail=null) -> void:
 checks.append({"check":id,"pass":ok,"detail":detail})
 if not ok:failed=true
 print("INDUSTRY_CHECK ",id," ",ok," ",detail)
func setup(index: int) -> void:
 game.load_level(index)
 game.player.invincible=1000
 for enemy in game.enemies:enemy.set_physics_process(false)
 await wait(0.2)
func press(id: String) -> void:
 for item in game.industry.stations:
  if item.id==id:
   game.player.position=item.pos;game.player.velocity=Vector2.ZERO
   # A capture resumes after frame_post_draw. Inject on the next input frame,
   # and leave a real key-up interval in both 30-FPS movies and headless runs.
   await get_tree().process_frame
   key("interact",false);await wait(0.08)
   key("interact",true);await wait(0.12);key("interact",false);await wait(0.12)
   print("QA_F ",id," closest=",game.industry.closest_station().get("id","")," at=",game.player.position," paused=",game.paused)
   return
 check("station_exists_"+id,false)
func capture(label: String,at: Vector2) -> void:
 if DisplayServer.get_name()=="headless":return
 game.player.position=at;game.player.velocity=Vector2.ZERO
 await wait(0.55)
 await RenderingServer.frame_post_draw
 game.capture(label)
func cast(a: Vector2,b: Vector2) -> Dictionary:
 var q=PhysicsRayQueryParameters2D.create(a,b,17)
 return game.player.get_world_2d().direct_space_state.intersect_ray(q)

func run() -> void:
 if "--shutter-review" in OS.get_cmdline_user_args():
  await shutter_review()
  return
 await wait(0.2)
 game.new_game();game.practice=true;game.puzzle_states={}
 await setup(0)
 check("hover_dossier_removed",not game.hud.has_method("draw_enemy_profile"))
 check("solution_feed_and_instruction_board_removed",not game.industry.has_method("objective") and not game.industry.has_method("clue"))
 var pivot=game.industry.Yard.LOADING_BRIDGE.position
 var mid=game.industry.Yard.LOADING_BRIDGE.get_center().x
 var bridge=game.industry.gate
 var closed=cast(pivot+Vector2(-100,-48),pivot+Vector2(100,-48))
 check("raised_leaf_itself_blocks_walking",closed.get("collider")==bridge.leaf and absf(bridge.leaf.rotation+PI/2)<0.001)
 check("open_water_under_far_half_before_power",cast(Vector2(mid,605),Vector2(mid,695)).is_empty())
 check("no_freight_lift_in_workshop",game.level.lifts.is_empty() and game.combat.mechanisms.is_empty())
 check("socket_clear_of_whole_parked_car",game.mission.dispatch.car.track_x-game.mission.dispatch.car.WIDTH/2-game.industry.Yard.RECEIVER.x>400)
 await press("socket")
 check("empty_receiver_cannot_complete_bridge",not game.industry.state.inserted and not game.industry.state.solved)
 await press("fuse")
 check("closed_rack_keeps_cell",not game.industry.state.fuse)
 await press("selector")
 await wait(0.5)
 check("breaker_opens_drawer",game.industry.wire_live("cabinet") and game.industry.drawer>0.99)
 await press("fuse")
 check("cell_visible_in_hand",game.industry.state.fuse and game.industry.carried_cell.visible)
 game.retry()
 await wait(0.15)
 check("retry_with_cell_at_charging_gallery",game.industry.state.fuse and not game.industry.state.inserted and game.player.position.distance_to(game.industry.Yard.CHARGER)<85)
 bridge=game.industry.gate
 await press("socket")
 var mid_leaf=bridge.leaf.to_global(Vector2(160,0))
 var axis=Vector2.DOWN.rotated(bridge.leaf.rotation)
 check("moving_leaf_solid_at_visible_angle",cast(mid_leaf-axis*22,mid_leaf+axis*31).get("collider")==bridge.leaf)
 check("deck_travels_before_unlock",game.industry.bridge_out>0 and game.industry.bridge_out<1 and not game.industry.gate.opened)
 await wait(1.75)
 var surface=cast(Vector2(mid,605),Vector2(mid,695))
 check("same_leaf_supports_crossing",surface.get("collider")==bridge.leaf and absf(surface.get("position",Vector2.ZERO).y-660)<1)
 check("former_barrier_clear_at_body_height",cast(pivot+Vector2(-65,-50),pivot+Vector2(75,-50)).is_empty())
 check("socket_extends_crossable_deck",game.industry.state.solved and game.world.floor_at(1500) and not game.world.floor_at(3520))
 await setup(0)
 check("completed_workshop_survives_retry",game.industry.state.solved and game.world.floor_at(1500) and game.industry.gate.opened)
 await setup(1)
 var vent=game.industry.traps.filter(func(t):return t.channel=="diversion")[0]
 check("visible_steam_branch_starts_live",vent.powered() and not game.combat.mechanisms[0].powered)
 await press("service")
 check("motor_needs_visible_power_connection",not game.industry.state.serviced)
 await capture("05_rain_steam_branch",Vector2(1790,660))
 await press("inlet")
 check("valve_exchanges_steam_for_lift",not vent.powered() and game.combat.mechanisms[0].powered and game.industry.wire_live("motor"))
 await press("service");await wait(0.5)
 check("motor_opens_near_door_and_powers_next_machine",game.industry.state.serviced and game.combat.mechanisms[2].opened and game.combat.mechanisms[1].powered)
 check("finished_motor_no_longer_prompts_F",game.industry.closest_station().is_empty())
 await capture("06_rain_motor",Vector2(1750,300))
 await press("route");await press("route")
 check("overpressure_is_visible_and_does_not_solve",game.industry.pressure()==5 and not game.industry.state.solved and game.industry.traps.filter(func(t):return t.channel=="pressure")[0].powered())
 await capture("07_rain_overpressure",Vector2(3310,660))
 await press("bleed")
 check("release_lowers_pressure_immediately",game.industry.pressure()==4 and game.industry.wire_live("bleed"))
 await press("bleed");await wait(1.55)
 check("safe_gauge_band_drives_bridge",game.industry.pressure()==2 and game.industry.state.solved and game.world.floor_at(4290))
 await capture("08_rain_safe",Vector2(3710,660))
 await setup(2)
 await wait(0.4)
 check("signal_waits_until_player_arrives",not game.industry.memory_started)
 await press("replay")
 await wait(3.7)
 check("F_starts_optional_visual_demonstration",game.industry.memory_started and game.industry.memory_mode=="listen")
 for i in game.industry.memory_pattern:
  game.player.position=game.industry.memory_pads[i]+Vector2(50,0);await wait(0.06)
  game.player.position=game.industry.memory_pads[i];game.player.velocity=Vector2.ZERO;await wait(0.12)
 check("optional_pattern_keeps_main_terminal_separate",game.industry.state.memory_solved and not game.industry.state.solved and not game.world.floor_at(3280))
 await capture("09_terminal_memory",Vector2(2530,660))
 game.player.position=Vector2(2980,660);game.player.velocity=Vector2.ZERO
 await get_tree().process_frame
 key("interact",true);await wait(0.15);key("interact",false);await wait(3.8)
 await setup(2)
 check("terminal_completion_kept",game.industry.state.solved and game.world.floor_at(3280))
 for i in 3:
  game.puzzle_states[str(i)]={"solved":true}
  await setup(i)
  if i==0:check("legacy_completed_cargo_restores_battery_and_deck",game.industry.state.inserted and game.industry.bridge_out==1 and game.world.floor_at(1500))
  elif i==1:check("legacy_completed_rain_restores_visible_power",game.industry.state.serviced and game.industry.pressure() in [2,3] and game.combat.mechanisms[2].opened)
  else:check("legacy_terminal_keeps_exit_open",game.industry.state.solved and game.industry.gate.opened and game.world.floor_at(3280))
 var previous=game.puzzle_states.duplicate(true)
 game.mode="title";game.practice=false;game.save_data={"stage":1,"started":true,"puzzle_states":previous}
 game.write_save()
 check("title_settings_keep_puzzle_progress",game.save_data.puzzle_states==previous)
 var f=FileAccess.open(game.qa_output.path_join("industry_acceptance.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"version":"0.8.1","checks":checks,"manual_playtest":false,"boundary":"Arranged positions, frozen enemies, real F and movement input. Screenshots are engine output; not human acceptance or full normal playthrough."},"\t"))
 print("INDUSTRY_ACCEPTANCE_COMPLETE ",not failed)
 game.request_quit(1 if failed else 0)


func shutter_review() -> void:
 await wait(0.2)
 game.start_practice(1)
 var gate=game.combat.mechanisms.filter(func(m):return m.has_method("set_open"))[0]
 game.player.position=gate.position-Vector2(175,0)
 await wait(0.35)
 var x=gate.position.x
 check("shutter_blocks_standing_height",cast(Vector2(x-80,615),Vector2(x+80,615)).get("collider")==gate)
 await capture("side_shutter_closed",game.player.position)
 game.industry.state.serviced=true
 await wait(0.33)
 var low=gate.position.y-game.industry.Gate.CLEARANCE*gate.slide
 check("space_below_moving_lip_is_clear",cast(Vector2(x-70,low+20),Vector2(x+70,low+20)).is_empty())
 check("remaining_shutter_above_lip_is_solid",cast(Vector2(x-70,low-20),Vector2(x+70,low-20)).get("collider")==gate)
 await wait(0.65)
 check("open_shutter_clears_passage",cast(Vector2(x-80,610),Vector2(x+80,610)).is_empty())
 await capture("side_shutter_open",game.player.position)
 var file=FileAccess.open(game.qa_output.path_join("shutter.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(checks,"  "))
 file.close()
 game.request_quit(1 if failed else 0)
