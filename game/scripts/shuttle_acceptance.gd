extends Node
# Runs the yard through ordinary input from its production practice entry.
# The separate fixture mode isolates the platform and projectile contracts.
const Layout=preload("res://scripts/yard_layout.gd")
var game: Node
var route="straight"
var elapsed=0.0
var count=0
var keys={}
var initialized=false
var done=false
var pulse=0.0
var jump_time=0.0
var supports=0.0
var marks=[]
var screens={}
var from_entrance=false
var room_marks=[]
var fixture=false
var force_retry=0
var ride_frames=0
var max_ride=0
var evidence={}

func key(action: String,down: bool) -> void:
	if keys.get(action,false)==down: return
	keys[action]=down
	var ev=InputEventAction.new()
	ev.action=action
	ev.pressed=down
	Input.parse_input_event(ev)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--siding":route="siding"
		if arg=="--fixture":fixture=true
		if arg=="--from-entrance":from_entrance=true
	if "--escort-check" in OS.get_cmdline_user_args():
		set_physics_process(false)
		call_deferred("escort_fixture")
	elif "--scale-frame" in OS.get_cmdline_user_args():
		set_physics_process(false)
		call_deferred("scale_frame")
	elif "--interlocking" in OS.get_cmdline_user_args():
		set_physics_process(false)
		call_deferred("interlocking_fixture")
	elif fixture:
		set_physics_process(false)
		call_deferred("platform_fixture")

func capture(label: String) -> void:
	if screens.has(label):return
	screens[label]=true
	if DisplayServer.get_name()!="headless":game._save_capture(route+"_"+label)

func finish(ok: bool,why: String) -> void:
	if done:return
	done=true
	var d=game.mission.dispatch
	var report={"route":route,"fixture":fixture,"ok":ok,"reason":why,"assist":game.assist,"from_entrance":from_entrance,"seconds":elapsed,"leg":d.leg,"state":d.state,"hp":game.player.hp,"kills":game.stats.kills,"checkpoints":marks,"max_consecutive_roof_frames":max_ride,"shot_impacts_on_car":d.car.blocked_shots,"siege_hits_all_attempts":d.state.get("siege_hits",0),"stray_hits_all_attempts":d.state.get("stray_hits",0),"measurements":evidence,"human_playtest":false}
	var file=FileAccess.open(game.qa_output.path_join(("fixture" if fixture else route)+".json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("SHUTTLE_RESULT ",JSON.stringify(report))
	game.request_quit(0 if ok else 1)

func _physics_process(dt: float) -> void:
	if done:return
	elapsed+=dt
	if "--workshop-clip" in OS.get_cmdline_user_args() and elapsed>=7.6:
		done=true
		game.request_quit()
		return
	if not initialized:
		if elapsed<0.4:return
		seed(8180)
		game.selected_role=4
		game.assist=false
		if from_entrance:
			if "--yard-opening" not in OS.get_cmdline_user_args():game.new_game()
		else:game.start_cargo_trial()
		initialized=true
		return
	var d=game.mission.dispatch
	var p=game.player
	if (p.dead or d.failed) and force_retry<3:
		for action in keys.keys():key(action,false)
		force_retry+=1
		evidence["retries"]=force_retry
		game.retry()
		return
	if p.dead or d.failed or elapsed>310:finish(false,"death or timeout");return
	if d.leg==4 and not screens.has("arrival"):capture("arrival")
	if d.leg==4 and game.relay_on:
		if not screens.has("handoff"):capture("handoff");return
		finish(true,"vehicle arrived and boarding ramp deployed; medical handover confirmed");return
	var goal=Vector2.ZERO
	var use=false
	var pressure=false
	if from_entrance and not game.industry.state.solved:
		var room=game.industry
		if room.state.selector==0:
			goal=Layout.MAINS;use=true;capture("mains")
		elif not room.state.fuse:
			goal=Layout.CHARGER;use=true
			if p.position.x<620 and p.position.y>605:goal=Vector2(550,590)
			if p.position.x>650 and p.position.y<550:capture("drawer")
		elif not room.state.inserted:
			goal=Layout.RECEIVER;use=true
			if p.position.x>970:capture("socket")
		else:
			goal=Layout.RECEIVER
			if room.bridge_out>0.47:capture("deploying")
		var phase="socket" if room.state.inserted else ("carried" if room.state.fuse else ("rack" if room.state.selector==1 else "entry"))
		if phase not in room_marks:
			room_marks.append(phase)
			evidence["opening_steps"]=room_marks
	elif from_entrance and p.position.x<1700 and d.state.shuttle_route=="":
		goal=Vector2(1750,660)
		if not "bridge" in room_marks:room_marks.append("bridge")
		if game.industry.gate.slide>0.96 and p.position.x>1415:capture("open")
	elif d.leg==4:
		goal=Vector2(13205,660);use=true
	elif int(d.state.handlamp)==2 and d.car.track_x>9500 and not d.state.stock_clear:
		if not d.state.stock_divert:goal=Vector2(10630,500);use=true
		elif not d.state.stock_brake:goal=Vector2(d.stock.START+d.stock.BRAKE_X,660);use=true
		else:goal=Vector2(11180,660)
	elif d.leg==3 and not d.state.clamp_clear:
		goal=d.equipment.BLEED if d.state.pressure>=6 else d.equipment.CHARGE
		use=true
		capture("brake")
	elif d.leg==3:goal=Vector2(maxf(11180,d.car.track_x),d.car.position.y-d.car.ROOF)
	elif d.state.shuttle_route=="":
		if route=="straight" and game.mission.hoist.mode=="low":goal=Vector2(2620,660);use=true
		elif route=="straight":goal=Layout.STRAIGHT_SIGNAL;use=true
		else:goal=Layout.SIDING_SIGNAL;use=true
	elif d.leg==0 and d.car.track_x<4400:
		goal=Vector2(maxf(d.car.track_x,3260),d.car.position.y-d.car.ROOF)
	elif d.leg<2 and not d.can_depart() or (d.leg==0 and not (d.state.bridge_pin or d.state.ballast_locked)):
		if route=="straight":goal=Layout.BRIDGE_HANDLE;use=d.aligned()
		else:goal=Layout.WEIGHT_BED+Vector2(24,0);pressure=true
	elif d.leg<=2 and int(d.state.handlamp)==0:
		if d.leg<2:goal=Vector2(maxf(d.car.track_x,5580),d.car.position.y-d.car.ROOF)
		else:goal=Vector2(d.car.to_global(d.car.LAMP_MOUNT).x,660);use=true
	elif int(d.state.handlamp)==1:goal=Layout.LAMP_SOCKET;use=true
	elif d.leg==2 and not d.state.line_lit:
		goal=d.equipment.MIRROR_A if d.state.optic_a!=1 else d.equipment.MIRROR_B
		use=true
		if d.state.optic_a==1:capture("signals")
	else:goal=Vector2(maxf(8440,d.car.track_x),d.car.position.y-d.car.ROOF)
	var dx=goal.x-p.position.x
	var dy=p.position.y-goal.y
	var on_roof=p.is_on_floor() and absf(d.car.to_local(p.position).x)<d.car.HALF_DECK and absf(d.car.to_local(p.position).y+d.car.ROOF)<10
	ride_frames=ride_frames+1 if on_roof and d.car.speed>5 else 0
	max_ride=maxi(max_ride,ride_frames)
	if on_roof and goal.x==d.car.track_x:dx=0
	key("left",dx < -22)
	key("right",dx > 22)
	key("attack",not from_entrance or game.industry.state.solved and p.position.x>2250)
	if count%300==0 and absf(dx)<30 and p.facing<0:key("right",true)
	var dropping=dy < -75 and absf(dx)<92 and p.is_on_floor()
	key("down",dropping)
	pulse=maxf(0,pulse-dt)
	jump_time=maxf(0,jump_time-dt)
	var climbing=dy>58 and absf(dx)<230
	var gap=(p.position.x>3400 and p.position.x<3640 or p.position.x>5735 and p.position.x<6005 or p.position.x>8040 and p.position.x<8270) and dx>50
	var jump=climbing or dropping or gap or (p.is_on_wall() and not pressure)
	if jump and p.is_on_floor() and pulse<=0:
		jump_time=0.30;pulse=0.48
	elif climbing and p.velocity.y>-140 and p.jumps==1 and not p.is_on_floor() and pulse<=0:
		jump_time=0.29;pulse=0.42
	key("jump",jump_time>0)
	key("interact",use and absf(dx)<63 and absf(dy)<58 and count%12==0)
	key("tactical",false)
	for action in ["support_kaltsit","support_mizuki"]:key(action,false)
	supports-=dt
	if supports<=0 and (p.hp<17 or count%43==0):
		var heal=p.hp<17
		var target=p.position-Vector2(0,32)
		if not heal:
			var en=game.combat.nearest(target,260)
			if is_instance_valid(en):target=en.position-Vector2(0,28)
			else:target=Vector2.ZERO
			if p.resonance<62:target=Vector2.ZERO
		if target!=Vector2.ZERO and game.team.can_pay("kaltsit" if heal else "mizuki"):
			var mouse=InputEventMouseMotion.new()
			mouse.position=game.world.get_canvas_transform()*target
			Input.parse_input_event(mouse)
			key("support_kaltsit" if heal else "support_mizuki",true)
			supports=1.0
	var danger=false
	for b in game.bullets:
		if not b.friendly and b.pos.distance_to(p.position+Vector2(0,-48))<105:danger=true
	var threat=game.combat.nearest(p.position,470)
	if is_instance_valid(threat):
		if not threat.flying() and absf(threat.position.x-p.position.x)<148 and threat.state=="windup" and threat.timer<0.15:danger=true
		if on_roof and dx==0 and p.facing*(threat.position.x-p.position.x)<-18:
			key("right",threat.position.x>p.position.x)
			key("left",threat.position.x<p.position.x)
	key("parry",danger and p.parry_cd<=0)
	if marks.size()==d.leg:marks.append({"stop":d.leg,"time":elapsed,"hp":p.hp})
	if count==45:capture("yard")
	if d.lit_sky>0.79 and p.position.x>3500:capture("lightning")
	if d.warning_until>game.clock and p.position.x>3000:capture("escort")
	if d.state.pressure==3:capture("valves")
	if d.state.optic_b==1 and d.state.optic_a==1:capture("repair_signal")
	if d.siding() and d.car.track_x>3860 and d.car.track_x<3900:
		capture("slope")
		evidence["car_incline_degrees"]=rad_to_deg(d.car.rotation)
	if on_roof and d.car.track_x>4100:capture("riding")
	if int(d.state.handlamp)==1:capture("handlamp")
	if d.state.stock_brake and d.stock.track_x<10900 and not d.state.stock_clear:capture("passing")
	if count%900==0:print("YARD_RUN ",route," ",elapsed," leg ",d.leg," at ",p.position," target ",goal," car ",d.car.track_x," hp ",p.hp)
	count+=1

func wait_frames(n: int) -> void:
	for i in n:await get_tree().physics_frame

func platform_fixture() -> void:
	await wait_frames(3)
	game.start_cargo_trial()
	var d=game.mission.dispatch
	for e in game.enemies:e.set_physics_process(false)
	var p=game.player
	p.invincible=100
	p.position=Vector2(d.car.track_x-10,660-d.car.ROOF-60)
	await wait_frames(29)
	var first=p.position
	var good_floor=p.is_on_floor() and absf(first.y-660+d.car.ROOF)<8
	d.state.shuttle_route="straight"
	d.restore_first_crossing()
	await wait_frames(140)
	var carry=p.position-first
	var launch_x=p.position.x
	var offset=absf(d.car.track_x-p.position.x)
	key("jump",true)
	await wait_frames(14)
	var lift=first.y-p.position.y
	var leap_travel=p.position.x-launch_x
	key("jump",false)
	var car=d.car
	var shot_y=car.position.y-55
	p.position=Vector2(car.track_x-car.WIDTH*0.5-40,car.position.y)
	await wait_frames(1)
	var old_hp=p.hp
	p.invincible=0
	game.projectile(Vector2(car.track_x+car.WIDTH*0.5+40,shot_y),Vector2(-1200,0),6,false,Color.WHITE,false,8,"enemy_bolt")
	await wait_frames(62)
	var blocked=car.blocked_shots>0 and p.hp==old_hp
	evidence={"landed_on_roof":good_floor,"rider_displacement":carry.x,"rider_offset":offset,"jump_forward_after_14_ticks":leap_travel,"jump_height_after_14_ticks":lift,"bullet_blocked":blocked,"hp_behind_cover":p.hp}
	finish(good_floor and carry.x>85 and offset<32 and lift>65 and leap_travel>10 and blocked,"roof carry, jump and hostile projectile at ordinary physics rate")

func interlocking_fixture() -> void:
	await wait_frames(4)
	game.start_cargo_trial()
	await wait_frames(5)
	var checks={}
	var d=game.mission.dispatch
	game.player.position=Layout.STRAIGHT_SIGNAL
	d.interact()
	checks["straight_requires_clearance"]=d.state.shuttle_route==""
	game.player.position=Vector2(13450,660)
	game.interact()
	checks["exit_waits_for_medical_car"]=game.stage==0 and not game.relay_on
	game.player.position=Layout.SIDING_SIGNAL
	d.interact()
	checks["siding_can_run_under_low_load"]=d.siding() and d.can_depart()
	game.practice=false
	game.yard_trial=false
	game.write_save()
	game.load_save()
	game.continue_game()
	await wait_frames(3)
	d=game.mission.dispatch
	checks["resume_departure"]=d.siding() and d.leg==0 and absf(game.player.position.x-2230)<15
	d.state.shuttle_stop=2
	d.state.ballast_locked=true
	d.state.handlamp=1
	game.write_save()
	game.load_save()
	game.continue_game()
	await wait_frames(3)
	d=game.mission.dispatch
	checks["resume_carries_lamp"]=d.siding() and d.leg==2 and int(d.state.handlamp)==1 and not d.can_depart() and absf(game.player.position.x-7450)<15
	game.retry()
	await wait_frames(3)
	d=game.mission.dispatch
	checks["retry_preserves_work"]=d.leg==2 and d.state.ballast_locked and int(d.state.handlamp)==1
	game.player.position=Layout.LAMP_SOCKET
	d.interact()
	checks["lamp_alone_holds_train"]=not d.can_depart()
	game.player.position=d.equipment.MIRROR_B
	d.interact()
	checks["unlit_mirror_gives_no_repair"]=not d.state.repair_used and not d.state.line_lit
	d.state.hull=62
	game.player.position=d.equipment.MIRROR_A
	d.interact()
	checks["service_signal_repairs"]=d.state.hull==80 and d.state.repair_used and not d.can_depart()
	game.player.position=d.equipment.MIRROR_B
	d.interact()
	checks["aligned_light_releases_train"]=d.can_depart()
	game.player.position=Vector2(d.stock.START+d.stock.BRAKE_X,660)
	d.interact()
	d.stock.track_x=d.stock.POINTS+0.05
	await wait_frames(20)
	checks["unrouted_wagon_stops"]=d.state.stock_brake and not d.state.stock_clear and absf(d.stock.track_x-d.stock.POINTS)<0.1
	game.player.position=Vector2(10630,500)
	d.interact()
	await wait_frames(48)
	checks["turnout_moves_waiting_wagon"]=d.stock.track_x<d.stock.POINTS-5 and d.state.stock_divert
	game.puzzle_states={"0":{"solved":true,"yard_power":true,"medical_route":false}}
	game.write_save()
	game.load_save()
	game.continue_game()
	await wait_frames(3)
	d=game.mission.dispatch
	checks["migrated_old_completed_yard"]=d.leg==4 and absf(d.car.track_x-12960)<2 and game.player.position.x>12600
	game.player.position=Vector2(13205,660)
	game.interact()
	await wait_frames(180)
	checks["main_boarding_ramp"]=game.relay_on and d.state.medical_route and not game.paused
	checks["passable_boarding_ramp"]=not d.ramp_surface.disabled and absf(d.ramp.to_global(Vector2(179,0)).y-660)<2 and absf(d.car.rotation)<0.012
	game.player.position=Vector2(13450,660)
	game.interact()
	await wait_frames(4)
	checks["main_continues_to_viaduct"]=game.stage==1 and not game.practice
	var ok=not checks.values().has(false)
	var report={"ok":ok,"checks":checks,"human_playtest":false}
	var file=FileAccess.open(game.qa_output.path_join("interlocking.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("YARD_INTERLOCKING ",JSON.stringify(report))
	game.request_quit(0 if ok else 1)

func scale_frame() -> void:
	await wait_frames(45)
	var d=game.mission.dispatch
	var ok=game.yard_trial and game.practice and game.stage==0 and d.leg==0 and d.car.door_open>0.93
	if "--yard-opening" in OS.get_cmdline_user_args():
		ok=ok and not game.industry.state.solved and game.player.position.x<251 and game.level.lifts.is_empty()
	if DisplayServer.get_name()!="headless":await game._save_capture("platform_scale")
	print("YARD_SCALE_FRAME ",ok," train ",d.car.WIDTH," x ",d.car.HEIGHT," door ",d.car.HEIGHT*0.58)
	game.request_quit(0 if ok else 1)

func profile_polygon(x: float,branch: bool,stock: bool) -> PackedVector2Array:
	var stock_type=preload("res://scripts/yard_flatbed.gd")
	var car_type=preload("res://scripts/yard_railcar.gd")
	var wheelbase=118.0 if stock else car_type.BOGIE_SPAN
	var angle=0.0
	var h=0.0
	for n in 3:
		var span=wheelbase*cos(angle)
		var left=stock_type.height_at(x-span) if stock else Layout.rail_y(x-span,branch)
		var right=stock_type.height_at(x+span) if stock else Layout.rail_y(x+span,branch)
		h=(left+right)*0.5
		angle=atan2(right-left,2*span)
	var half=stock_type.DECK_WIDTH/2 if stock else car_type.WIDTH/2
	var tall=stock_type.DECK_HEIGHT if stock else car_type.HEIGHT
	var corners=PackedVector2Array([Vector2(-half,-tall),Vector2(half,-tall),Vector2(half,0),Vector2(-half,0)])
	return Transform2D(angle,Vector2(x,h))*corners

func escort_fixture() -> void:
	await wait_frames(4)
	game.start_cargo_trial()
	var d=game.mission.dispatch
	var eq=d.equipment
	var c=d.car
	var checks={}
	for foe in game.enemies:foe.set_physics_process(false)
	d.state.shuttle_route="straight"
	d.mission.hoist.position.y=417
	d.mission.hoist.target_y=417
	d.mission.hoist.set_physics_process(false)
	c.set_physics_process(false)
	game.player.invincible=100.0
	game.player.position=Vector2(c.track_x+10,660)
	await wait_frames(3)
	var friendly_origin=c.position+Vector2(10,-65)
	game.projectile(friendly_origin,Vector2(330,0),12,true,Color.WHITE)
	await wait_frames(5)
	checks["walkway_shot_travels"]=game.bullets.any(func(b):return b.friendly and b.pos.x>friendly_origin.x+12) and d.state.hull==100
	var raider=game.spawn_enemy("drone",Vector2(c.track_x+650,405))
	raider.escort_id="fixture"
	raider.escort_leg=0
	raider.cooldown=0.05
	game.player.position=Vector2(c.track_x-520,660)
	await wait_frames(233)
	checks["native_enemy_aims_at_car"]=raider.attack_count>=1 and raider.escort_rounds<4 and d.state.hull<=92
	var after=int(d.state.hull)
	raider.hit(200,Vector2.ZERO,true,"true","",false)
	var interrupted=game.spawn_enemy("drone",Vector2(c.track_x+665,397))
	interrupted.escort_id="interrupt"
	interrupted.escort_leg=0
	interrupted.cooldown=0.02
	for n in 100:
		await wait_frames(1)
		if interrupted.state=="windup":break
	var winding=interrupted.state=="windup" and interrupted.aiming_at_car
	interrupted.hit(200,Vector2.ZERO,true,"true","",false)
	await wait_frames(150)
	print("ESCORT_INTERRUPT ",winding," hp ",after," -> ",d.state.hull)
	checks["killing_windup_protects_car"]=winding and int(d.state.hull)==after
	var press
	for trap in game.industry.traps:
		if trap.channel=="yard_signal":press=trap
	press.sprite.position.y=-38
	d.state.line_lit=true
	await wait_frames(60)
	checks["signal_parks_overhead_load"]=not press.active and press.sprite.position.y<=-250 and not press.powered()
	var sidelined=true
	for x in range(2420,3740,3):
		var load_shape=PackedVector2Array([Vector2(2920,517),Vector2(3140,517),Vector2(3140,625),Vector2(2920,625)])
		if not Geometry2D.intersect_polygons(profile_polygon(x,true,false),load_shape).is_empty():sidelined=false
	checks["siding_body_clears_low_load"]=sidelined
	var passing=true
	var held=profile_polygon(Layout.STOPS[3],false,false)
	for sx in range(int(d.stock.BERTH),int(d.stock.START)+1,3):
		if not Geometry2D.intersect_polygons(held,profile_polygon(sx,false,true)).is_empty():passing=false
	var parked=profile_polygon(d.stock.BERTH,false,true)
	for x in range(9840,10900,3):
		if not Geometry2D.intersect_polygons(profile_polygon(x,false,false),parked).is_empty():passing=false
	checks["flatbed_clears_medical_car"]=passing
	d.mission.hoist.position.y=625
	await wait_frames(3)
	checks["low_load_protects_main_line"]=d.traffic_limit(5000)<2500
	d.leg=3
	d.state.shuttle_stop=3
	d.state.line_lit=true
	d.state.stock_clear=true
	c.track_x=11190
	c.set_physics_process(true)
	await wait_frames(265)
	checks["chock_holds_front_with_gap"]=c.stopped and d.leg==3 and absf(eq.CHOCK_X-26-c.track_x-c.WIDTH/2-14)<2
	game.player.position=eq.BLEED
	eq.interact()
	game.player.position=eq.CHARGE
	eq.interact()
	eq.interact()
	checks["overpressure_stays_locked"]=d.state.pressure==6 and not d.state.clamp_clear
	game.player.position=eq.BLEED
	eq.interact()
	var limit_before=d.traffic_limit(12960.0)
	await wait_frames(192)
	checks["release_waits_for_physical_clearance"]=limit_before<11220 and eq.raised==0 and c.track_x>11240 and d.leg==3
	d.start_storm()
	d.storm_age=0.075
	var full=d.storm_light()
	game.reduce_motion=true
	checks["weather_accessibility"]=d.storm_light()<0.05 and full>0.8 and d.thunder_delay>1.5
	game.reduce_motion=false
	d.state.hull_checkpoint=63
	d.state.hull=6
	c.set_physics_process(false)
	game.projectile(c.position+Vector2(c.WIDTH*0.5+48,-103),Vector2(-580,0),6,false,Color.WHITE,false,8,"enemy_bolt",true,true)
	await wait_frames(36)
	checks["convoy_failure"]=game.mode=="dead" and d.failed and int(d.state.hull)==0 and not game.relay_on
	game.retry()
	await wait_frames(5)
	d=game.mission.dispatch
	checks["restart_at_last_station"]=game.mode=="play" and d.leg==3 and d.state.hull==63 and not d.failed
	var report={"ok":not checks.values().has(false),"checks":checks,"unopposed_hull":after,"human_playtest":false}
	var file=FileAccess.open(game.qa_output.path_join("escort_checks.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("ESCORT_CHECK ",JSON.stringify(report))
	game.request_quit(0 if report.ok else 1)
