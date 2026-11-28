extends Node
var game: Node
var results: Array=[]
var failed=false
func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func key(action: String,down: bool) -> void:
 var e=InputEventAction.new();e.action=action;e.pressed=down;Input.parse_input_event(e)
func check(id: String,ok: bool,detail=null) -> void:
 results.append({"check":id,"pass":ok,"detail":detail})
 if not ok:failed=true
 print("FIELD_CHECK ",id," ",ok," ",detail)
func setup(index: int,at: Vector2) -> void:
 for action in ["right","left","jump","down","attack","interact"]:key(action,false)
 game.puzzle_states={};game.load_level(index,at);game.practice=true;game.player.invincible=1000
 for enemy in game.enemies:enemy.set_physics_process(false)
 await wait(0.15)
func clear_actors() -> void:
 for e in game.enemies:e.queue_free()
 game.enemies=[]
 for p in game.combat.props:
  if not p.settings.get("puzzle_weight",false):p.queue_free()
 game.combat.props=game.combat.props.filter(func(p):return p.settings.get("puzzle_weight",false))
 await wait(0.05)
func capture(id: String) -> void:
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 game.capture(id)
func interact(id: String) -> void:
 for s in game.industry.stations:
  if s.id==id:
   game.player.position=s.pos;game.player.velocity=Vector2.ZERO
   await get_tree().process_frame
   key("interact",true);await wait(0.15);key("interact",false);await wait(0.15)
   return
 check("exists_"+id,false)
func jump_to(at: Vector2,second: bool=false) -> void:
 key("jump",true)
 for frame in 115:
  var p=game.player
  key("right",p.position.x<at.x-8);key("left",p.position.x>at.x+8)
  if frame==12 and second:key("jump",false)
  if frame==15 and second:key("jump",true)
  if frame==30:key("jump",false)
  await get_tree().physics_frame
  if frame>35 and p.is_on_floor():break
 for action in ["jump","right","left"]:key(action,false)
 await wait(0.1)
func run() -> void:
 await wait(0.2)
 game.new_game();game.practice=true
 await setup(0,Vector2(1000,660));await clear_actors()
 check("player_health_halved_again",game.player.max_hp==20 and game.player.hp==20)
 game.combat.ensure_companion()
 check("mon3tr_health_halved",game.combat.companion.max_hp==25)
 game.player.resonance=0
 await wait(2)
 check("passive_energy_1_25_per_second",absf(game.player.resonance-2.5)<0.12,game.player.resonance)
 game.team.set_physics_process(false);game.player.resonance=0
 var target=game.spawn_enemy("shield",Vector2(1150,660));target.set_physics_process(false)
 target.hit(1,Vector2.ZERO,true,"true","texas",true)
 check("normal_hit_gain_halved",absf(game.player.resonance-0.6)<0.01,game.player.resonance)
 target.hp=0.5;target.hit(1,Vector2.ZERO,true,"true","",false)
 check("kill_gain_halved",absf(game.player.resonance-3.6)<0.01,game.player.resonance)
 game.player.parry_time=1;game.player.invincible=0
 game.player.hurt(10,Vector2.ZERO)
 check("parry_gain_halved",absf(game.player.resonance-15.1)<0.02,game.player.resonance)
 game.player.hp=2;game.combat.healing_shot(game.player,game.player,4)
 await wait(0.5)
 check("heal_arrival_halved",absf(game.player.hp-4)<0.01,game.player.hp)
 game.team.set_physics_process(true)
 await setup(0,Vector2(1000,660));await clear_actors()
 var box=game.combat.TacticProp.new();box.game=game;box.kind="crate";box.position=Vector2(600,660);game.world.add_child(box);game.combat.props.append(box)
 var mover=game.spawn_enemy("sword",Vector2(450,660));mover.cooldown=1000
 var peak=660.0
 var photographed=false
 for f in 300:
  await get_tree().physics_frame
  peak=minf(peak,mover.position.y)
  if mover.nav.airborne and not photographed and mover.nav.air_age>0.18:
   game.camera_x=200;game.view_camera.position=Vector2(920,405)
   await capture("01_enemy_hops_cover");photographed=true
 check("sword_hops_real_crate",mover.nav.jumps_started>0 and mover.position.x>750 and peak<570,{"position":mover.position,"jumps":mover.nav.jumps_started,"peak":peak})
 for kind in ["rifle","shield","hound","caster","lancer"]:
  await setup(0,Vector2(1000,660));await clear_actors()
  var cover=game.combat.TacticProp.new();cover.game=game;cover.kind="crate";cover.position=Vector2(600,660);game.world.add_child(cover);game.combat.props.append(cover)
  var subject=game.spawn_enemy(kind,Vector2(450,660));subject.cooldown=1000
  var high=660.0
  for f in 360:await get_tree().physics_frame;high=minf(high,subject.position.y)
  check(kind+"_crosses_cover_without_sticking",subject.nav.jumps_started>0 and subject.position.x>670 and high<570,{"position":subject.position,"peak":high,"jumps":subject.nav.jumps_started})
 await setup(0,Vector2(825,520));await clear_actors()
 game.player.set_physics_process(false)
 var climber=game.spawn_enemy("hound",Vector2(720,660));climber.cooldown=1000
 var reached=false
 for f in 300:
  await get_tree().physics_frame
  if absf(climber.position.y-520)<4 and climber.is_on_floor():reached=true;break
 check("hound_routes_onto_upper_platform",reached and climber.nav.jumps_started>0,{"position":climber.position,"route":climber.nav.route})
 await capture("02_enemy_reaches_catwalk")
 game.player.set_physics_process(true)
 await setup(0,Vector2(1650,660));await clear_actors()
 var waiter=game.spawn_enemy("sword",Vector2(1250,660));waiter.cooldown=1000
 await wait(3)
 check("closed_gate_waits_without_walking_twitch",waiter.position.x<1330 and waiter.nav.jumps_started==0 and waiter.nav.actual_speed<1,{"position":waiter.position,"speed":waiter.nav.actual_speed,"reason":waiter.nav.waiting_reason})
 game.player.position=Vector2(1250,660);game.player.velocity=Vector2.ZERO
 key("right",true);await wait(1.0);key("right",false)
 check("walking_near_locked_gate_cannot_open_it",game.player.position.x<game.industry.Yard.LOADING_BRIDGE.position.x and not game.industry.gate.opened,game.player.position)
 await jump_to(Vector2(1620,660),true)
 check("double_jump_cannot_skip_gate",game.player.position.x<game.industry.Yard.LOADING_BRIDGE.position.x,game.player.position)
 game.industry.state.solved=true;game.industry.restore_bridge();await wait(0.65)
 key("right",true);await wait(1.6);key("right",false)
 check("solved_gate_opens_normal_route",game.player.position.x>1600,game.player.position)
 for type in ["sword","rifle","shield","hound","caster","lancer"]:
  var clips=game.Visual.manifest[type].clips
  check(type+"_authored_bone_air_poses",clips.has("jump_begin") and clips.has("air_rise") and clips.has("air_fall") and clips.has("land"))
 await setup(0,Vector2(2150,660))
 for kind in ["crusher","mine","steam"]:
  var trap=game.industry.traps.filter(func(t):return t.kind==kind)[0]
  game.player.position=trap.position+Vector2(-150,0)
  game.camera_x=clampf(game.player.position.x-520,0,game.level_width-1440)
  game.view_camera.position=Vector2(game.camera_x+720,405)
  trap.age=0;await capture("03_trap_"+kind+"_idle")
  if kind=="mine":game.player.position=trap.position+Vector2(-65,0)
  else:trap.age=2.5-trap.offset
  await wait(0.1)
  check(kind+"_has_warning_before_damage",trap.warning and not trap.active)
  await capture("03_trap_"+kind+"_warning")
  if kind!="mine":
   trap.age=3.3-trap.offset;await wait(0.06)
   await capture("04_trap_"+kind+"_active")
 await setup(0,Vector2(400,660));await clear_actors()
 var rifle=game.spawn_enemy("rifle",Vector2(850,660));rifle.cooldown=0
 var seen_bullet=false
 for f in 180:
  await get_tree().physics_frame
  if game.bullets.any(func(b):return not b.friendly and b.vel.length()<=361):
   if not seen_bullet:await capture("05_ranged_salvo")
   seen_bullet=true
 check("ranged_fires_visible_dodgeable_salvo",rifle.attack_log.size()>0 and seen_bullet)
 var damage=[]
 for dodge in [false,true]:
  await setup(0,Vector2(400,660));await clear_actors()
  game.player.invincible=0
  var gun=game.spawn_enemy("rifle",Vector2(850,660));gun.cooldown=0
  var jumped=false;var jump_frame=-1
  for frame in 190:
   await get_tree().physics_frame
   if dodge and not jumped and game.bullets.any(func(b):return not b.friendly and b.pos.x<630):
    key("jump",true);jumped=true;jump_frame=frame
   if jumped and frame==jump_frame+20:key("jump",false)
   if jumped and frame==jump_frame+23:key("jump",true)
   if jumped and frame==jump_frame+48:key("jump",false)
  key("jump",false)
  damage.append(game.player.damage_total)
 check("visible_salvo_can_be_dodged_with_real_jumps",damage[0]>damage[1],{"standing":damage[0],"jumping":damage[1]})
 var counts=[];var ranges=[]
 for i in 3:
  var data=game.Levels.get_level(i);counts.append(data.enemies.size());ranges.append(data.enemies.filter(func(e):return e[2] in ["rifle","caster","drone","bomber"]).size())
 check("quiet_workshop_followed_by_ranged_encounters",game.Levels.get_level(0).enemies.all(func(e):return e[0]>2350) and ranges[0]>=7 and counts.slice(1)==[31,20] and ranges.slice(1)==[19,10],{"total":counts,"ranged":ranges})
 await setup(1,Vector2(3300,660));await capture("06_clean_pressure_room")
 var arc=game.industry.traps.filter(func(t):return t.kind=="arc")[0]
 arc.age=3.3-arc.offset;arc.fx_tick=0
 await wait(0.06);await capture("06_arc_hazard_active")
 for gate_pos in [Vector2(2270,660),Vector2(4110,660)]:
  game.player.position=gate_pos+Vector2(-160,0);game.player.velocity=Vector2.ZERO
  key("right",true);await wait(0.9);key("right",false)
  check("rain_gate_%d_blocks_walking" % int(gate_pos.x),game.player.position.x<gate_pos.x-game.industry.Gate.WIDTH/2-16,game.player.position)
  await jump_to(gate_pos+Vector2(180,0),true)
  check("rain_gate_%d_blocks_double_jump" % int(gate_pos.x),game.player.position.x<gate_pos.x-game.industry.Gate.WIDTH/2-16,game.player.position)
 await setup(2,Vector2(2380,660));await clear_actors()
 game.player.position=Vector2(2950,660);game.player.velocity=Vector2.ZERO
 key("right",true);await wait(0.9);key("right",false)
 check("memory_gate_blocks_walking",game.player.position.x<=game.industry.gate.position.x-game.industry.gate.WIDTH/2-16,game.player.position)
 await jump_to(Vector2(3300,660),true)
 check("memory_gate_blocks_double_jump",game.player.position.x<=game.industry.gate.position.x-game.industry.gate.WIDTH/2-16,game.player.position)
 game.player.position=Vector2(2090,660);game.player.velocity=Vector2.ZERO
 await get_tree().process_frame
 key("interact",true);await wait(0.12);key("interact",false);await wait(3.6)
 check("optional_sequence_demonstrates_then_waits",game.industry.memory_mode=="listen" and game.industry.memory_step==0)
 game.player.position=game.industry.memory_pads[1];game.player.velocity=Vector2.ZERO;await wait(0.25)
 check("wrong_plate_replays_visible_pattern",game.industry.memory_mode=="error" and game.industry.memory_errors==1 and not game.industry.state.solved)
 await wait(4.9)
 game.player.position=game.industry.memory_pads[0];game.player.velocity=Vector2.ZERO;await wait(0.25)
 check("first_matching_plate_confirms_progress",game.industry.memory_step==1)
 await jump_to(Vector2(2630,500))
 check("jumping_over_middle_plate_keeps_progress",game.industry.memory_step==1,game.player.position)
 await jump_to(Vector2(2850,360),true)
 check("upper_route_reaches_second_light",game.industry.memory_step==2 and not game.industry.state.solved,{"position":game.player.position,"progress":game.industry.memory_step})
 await capture("07_optional_memory_player_route")
 await jump_to(Vector2(2590,500))
 check("return_to_middle_confirms_third_light",game.industry.memory_step==3)
 await jump_to(Vector2(2850,360),true)
 check("optional_movement_rewards_without_opening_main_route",game.industry.state.memory_solved and not game.industry.state.solved and not game.world.floor_at(3280),{"progress":game.industry.memory_step,"errors":game.industry.memory_errors})
 await wait(0.2);await capture("08_optional_complete")
 var f=FileAccess.open(game.qa_output.path_join("field_acceptance.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"version":"0.8.1","checks":results,"manual_playtest":false,"normal_full_clear":false,"boundary":"Arranged spawns, isolated tests, invulnerability and frozen unrelated enemies; real physics and input for navigation, gate and memory route. Not human acceptance."},"\t"))
 print("FIELD_ACCEPTANCE_COMPLETE ",not failed)
 game.request_quit(1 if failed else 0)
