extends CharacterBody2D

const Visual=preload("res://scripts/actor_visual.gd")
const Attack=preload("res://scripts/enemy_attack.gd")
const Navigation=preload("res://scripts/enemy_navigation.gd")
const HP={"sword":32.0,"rifle":24.0,"shield":48.0,"hound":18.0,"caster":26.0,"drone":22.0,"lancer":34.0,"bomber":25.0,"boss":720.0}
const SPEED={"sword":145.0,"rifle":85.0,"shield":85.0,"hound":245.0,"caster":70.0,"drone":115.0,"lancer":150.0,"bomber":80.0,"boss":100.0}
const RANGE={"sword":135.0,"rifle":650.0,"shield":140.0,"hound":220.0,"caster":650.0,"drone":560.0,"lancer":510.0,"bomber":620.0,"boss":900.0}
const NAMES={"sword":"突击剑兵","rifle":"连射弩手","shield":"盾卫","hound":"猎犬","caster":"迫击术师","drone":"巡弋无人机","lancer":"冲锋枪骑","bomber":"投弹无人机","boss":"封锁队长"}
const ARMOR={"sword":2.0,"rifle":0.0,"shield":8.0,"hound":0.0,"caster":1.0,"drone":1.0,"lancer":4.0,"bomber":2.0,"boss":5.0}
const RESIST={"sword":0.05,"rifle":0.2,"shield":0.05,"hound":0.15,"caster":0.6,"drone":0.25,"lancer":0.2,"bomber":0.35,"boss":0.25}
var game: Node
const FRONT_DEPTH=7
const REAR_PLATFORM_DEPTH=3
var visual: AnimatedSprite2D
var kind="sword"
var hp=32.0
var max_hp=32.0
var facing=-1.0
var state="idle"
var timer=0.0
var cooldown=1.0
var stun=0.0
var flash_time=0.0
var dead=false
var death_time=0.0
var origin=Vector2.ZERO
var target=Vector2.ZERO
var attack_type=0
var attack_clip="attack"
var phase=1
var attack_count=0
var slow_time=0.0
var arts_marks=0
var rush_time=0.0
var rush_hit=false
var vulnerability=0.0
var attack_elapsed=0.0
var attack_length=1.0
var native_hit=0.5
var windup_duration=0.6
var recover_elapsed=0.0
var recover_duration=0.65
var warning_art: Node2D
var salvos: Array=[]
var recent: Array=[]
var attack_log: Array=[]
var flight_phase=0.0
var nav: RefCounted
var display_hp=0.0
var hp_lag=0.0
var mark_time=0.0
var mark_art: Node2D
var sequence_phase=0
var sequence_step=0
var yard_spawn_key=""
var escort_id=""
var escort_leg=-1
var escort_rounds=4
var aiming_at_car=false

func _ready() -> void:
	collision_layer=4;collision_mask=33
	floor_snap_length=4;safe_margin=0.04
	nav=Navigation.new();nav.setup(self,game)
	max_hp=HP[kind];hp=max_hp;display_hp=max_hp
	var shape=CollisionShape2D.new()
	var capsule=CapsuleShape2D.new()
	capsule.radius=45 if kind=="boss" else 22
	capsule.height=150 if kind=="boss" else 55 if kind=="hound" else 85
	shape.shape=capsule;shape.position.y=-capsule.height/2;add_child(shape)
	visual=Visual.new();add_child(visual)
	visual.configure(kind,1.6 if kind=="boss" else 0.58 if kind=="hound" else 0.7 if flying() else 0.76)
	var flash=ShaderMaterial.new();flash.shader=load("res://scripts/hit_flash.gdshader");visual.material=flash
	z_index=FRONT_DEPTH;origin=position
	cooldown=randf_range(0.65,1.8);flight_phase=randf()*TAU

func flying() -> bool:return kind in ["drone","bomber"]

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused or game.hitstop>0 or not is_instance_valid(game.player):return
	if dead:
		death_time+=dt;visual.pose("die",facing);modulate.a=maxf(0,1-death_time/0.9)
		if death_time>0.9:queue_free()
		return
	for key in ["cooldown","stun","flash_time","slow_time","vulnerability"]:set(key,maxf(0,get(key)-dt))
	hp_lag=maxf(0,hp_lag-dt)
	if hp_lag<=0:display_hp=lerpf(display_hp,hp,1-exp(-dt*13))
	if mark_time>0:
		mark_time=maxf(0,mark_time-dt)
		if mark_time<=0:clear_marks()
	nav.tick(dt)
	var p=victim()
	var on_train=is_train_target(p)
	var delta=p.position-position
	var active=absf(delta.x)<1000 and absf(delta.y)<390 and not p.dead
	if kind!="boss" and nav.closed_door(p.position)!=null:active=false
	if kind=="boss":active=game.boss_active and not p.dead
	if flying():velocity.y=(origin.y+sin(game.clock*1.7+flight_phase)*18-position.y)*5
	else:velocity.y+=1800*dt
	if kind=="boss":
		var next_phase=3 if hp<max_hp*0.30 else 2 if hp<max_hp*0.65 else 1
		if next_phase>phase:
			phase=next_phase;stun=1.2;state="stun";salvos.clear();cancel_warning()
			game.combat.native("hammer_skill_01_range",position,1.25)
			game.sfx("e_hammer");game.shake=maxf(game.shake,5)
	if stun>0:
		velocity.x=move_toward(velocity.x,0,1200*dt)
		state="stun";rush_time=0;salvos.clear();cancel_warning()
	elif rush_time>0:
		rush_time-=dt
		attack_elapsed+=dt
		velocity.x=facing*(640 if kind=="boss" else 580 if kind=="lancer" else 470)
		var near=absf(p.position.x-position.x)<(105 if kind=="boss" else 75) and absf(p.position.y-position.y)<100
		if near and not rush_hit:p.hurt(11 if kind=="boss" else 8,Vector2(facing*230,-90));rush_hit=true
		if kind=="boss" and game.industry.boss_impact(position):grounded()
		if Engine.get_physics_frames()%5==0:game.combat.fx("dust",position+Vector2(-facing*35,-12),Vector2(85,45),0.3,Color(0.75,0.75,0.72,0.6))
		if rush_time<=0:state="recover";timer=1.2 if kind=="boss" else 0.8;recover_duration=timer;recover_elapsed=0
	elif state=="windup":
		attack_elapsed+=dt;timer-=dt;velocity.x=move_toward(velocity.x,0,1100*dt)
		if timer<=0:strike()
	elif state=="recover":
		recover_elapsed+=dt;timer-=dt;velocity.x=move_toward(velocity.x,0,800*dt)
		if timer<=0:state="idle"
	elif active:
		facing=signf(delta.x) if absf(delta.x)>12 else facing
		var height_ok=absf(delta.y)<(390 if kind in ["rifle","caster","bomber","drone"] else 85)
		var visible_lane=on_train or kind not in ["rifle","caster","drone","bomber"] or position.x>game.camera_x+25 and position.x<game.camera_x+1415
		if absf(delta.x)<RANGE[kind] and height_ok and visible_lane and cooldown<=0 and can_commit() and (flying() or is_on_floor()) and (kind=="boss" or nav.clear_shot(p)):begin_attack()
		else:
			var desired=facing*SPEED[kind] if absf(delta.x)>RANGE[kind]*0.7 else 0.0
			if kind in ["rifle","caster"] and absf(delta.x)<230:desired=-facing*SPEED[kind]
			if not flying() and kind!="boss":
				var destination=p.position
				if kind in ["rifle","caster"] and absf(delta.x)<230 and nav.clear_shot(p):destination=position+Vector2(-facing*230,0)
				if absf(delta.y)>90 or not nav.clear_shot(p) or desired!=0:desired=nav.steer(destination,SPEED[kind],dt)
			velocity.x=move_toward(velocity.x,desired*(0.4 if slow_time>0 else 1.0),dt*800)
	else:velocity.x=move_toward(velocity.x,0,dt*600)
	for shot in salvos:
		shot.wait-=dt
		if shot.wait<=0:shoot(shot)
	salvos=salvos.filter(func(s):return s.wait>0)
	var previous=position
	move_and_slide()
	update_yard_depth()
	nav.record_motion(previous,dt)
	if rush_time>0 and (is_on_wall() or kind=="boss" and (position.x<4175 or position.x>5425)):
		for prop in game.combat.props:
			if is_instance_valid(prop) and prop.position.distance_to(position)<130 and prop.kind in ["crate","cell"]:prop.hit(100,Vector2(facing*260,-70))
		rush_time=0;stun=1.4;state="stun"
		game.combat.native("dlancer_attack_01_hit",position+Vector2(facing*50,-50),1.2,facing)
	if kind=="boss" and game.boss_active:position.x=clampf(position.x,4170,5430)
	if position.y>1000:position=origin;velocity=Vector2.ZERO
	if kind=="boss" and stun>0 and vulnerability>0:
		visual.seek_pose("die",facing,0.6*minf(1,stun/0.3))
	elif rush_time>0:
		visual.pose("move",facing,3.5 if kind=="boss" else 2.6)
	elif state=="windup":
		visual.seek_pose(attack_clip,facing,minf(native_hit,attack_elapsed/maxf(windup_duration,0.01)*native_hit))
	elif state=="recover":
		visual.seek_pose(attack_clip,facing,minf(attack_length-0.01,native_hit+recover_elapsed/maxf(recover_duration,0.01)*(attack_length-native_hit)))
	elif nav.airborne and visual.sprite_frames.has_animation("air_rise"):
		visual.pose("jump_begin" if nav.air_age<0.12 else "air_rise" if velocity.y<0 else "air_fall",facing)
	elif nav.landed>0 and visual.sprite_frames.has_animation("land"):visual.pose("land",facing)
	else:visual.pose("move" if nav.actual_speed>12 else "idle",facing,1.5 if kind in ["lancer","hound"] else 1.0)
	visual.modulate=Color(0.8,0.9,1) if vulnerability>0 else Color.WHITE
	queue_redraw()

func update_yard_depth() -> void:
	if game.stage!=0 or flying() or not is_on_floor():return
	# Keep the launch surface's depth while airborne. On landing, the same
	# collider that holds the enemy's feet determines which side of the train it is on.
	for i in get_slide_collision_count():
		var contact=get_slide_collision(i)
		if contact.get_normal().dot(Vector2.UP)<cos(floor_max_angle):continue
		var surface=contact.get_collider()
		z_index=REAR_PLATFORM_DEPTH if is_instance_valid(surface) and surface.has_meta("behind_yard_train") else FRONT_DEPTH
		return

func can_commit() -> bool:
	if kind=="boss":return true
	var count=0
	var ranged=kind in ["rifle","caster","drone","bomber"]
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy!=self and not enemy.dead and (enemy.state=="windup" or enemy.rush_time>0 or not enemy.salvos.is_empty()):
			if (enemy.kind in ["rifle","caster","drone","bomber"])==ranged:count+=1
	return count<(3 if ranged else 2)

func begin_attack() -> void:
	var actor=victim()
	aiming_at_car=is_train_target(actor)
	state="windup";target=actor.position;attack_elapsed=0
	if aiming_at_car:
		var side=signf(position.x-actor.position.x)
		var yard=game.mission.dispatch
		yard.warning_until=game.clock+2.55
		yard.warning_side=1 if side>0 else -1
		if not yard.convoy_callsign:
			yard.convoy_callsign=true
			yard.mission.say("yard_under_fire")
		target=actor.to_global(Vector2(330*side,-104))+Vector2(0,45)
	if kind=="boss":attack_type=choose_boss_attack()
	attack_clip="skill" if kind=="boss" and attack_type in [1,4,5] else "attack"
	attack_length=float(visual.manifest[kind].clips[attack_clip].duration)
	var events=visual.manifest[kind].clips[attack_clip].get("native_events",[])
	var event_time=float(events[0].at) if not events.is_empty() else attack_length*0.52
	native_hit=event_time
	timer=maxf(0.48,event_time)
	if aiming_at_car:timer=maxf(timer,1.35)
	if kind=="hound":timer=0.48
	if kind=="lancer":timer=0.9
	if kind=="boss":timer=1.05 if attack_type!=3 else 1.25
	windup_duration=timer;recover_elapsed=0
	attack_count+=1;start_warning()
	attack_log.append({"kind":kind,"type":attack_type,"phase":phase,"at":game.clock})

func choose_boss_attack() -> int:
	var patterns=[[0,1,0,3],[2,3,1,0,4],[5,1,3,2,0,4]]
	if sequence_phase!=phase:sequence_phase=phase;sequence_step=0
	var pattern=patterns[phase-1]
	var choice=pattern[sequence_step%pattern.size()]
	sequence_step+=1;recent.append(choice)
	if recent.size()>2:recent.pop_front()
	return choice

func apply_mark() -> void:
	if dead:return
	arts_marks=mini(3,arts_marks+1);mark_time=5.0
	if not is_instance_valid(mark_art):
		mark_art=game.combat.native("amiya_skill_02_buff",position+Vector2(0,-40),0.46)
		mark_art.follow=self;mark_art.follow_offset=Vector2(0,-40);mark_art.looping=true;mark_art.modulate=Color(0.85,0.65,1,0.65)

func clear_marks() -> void:
	arts_marks=0;mark_time=0
	if is_instance_valid(mark_art):mark_art.queue_free()
	mark_art=null

func start_warning() -> void:
	if kind=="lancer" or kind=="boss" and attack_type==3:
		var lane=load("res://scripts/danger_marker.gd").new()
		lane.game=game;lane.position=position+Vector2(facing*250,0);lane.radius=290;lane.duration=timer;lane.owner_attack=self
		game.world.add_child(lane)
	if kind in ["caster","bomber"]:attack_zone("arts" if kind=="caster" else "blast",target,timer+0.45,115,150,8)
	elif kind in ["lancer","hound"]:
		warning_art=game.combat.native("dlancer_buff_01_start",position+Vector2(0,-30),0.85,facing);warning_art.looping=true
	elif kind in ["rifle","drone"]:
		warning_art=game.combat.native("lazerd_attack_01_start",position+Vector2(facing*35,-60),0.65,facing);warning_art.looping=true
	elif kind=="boss":

		warning_art=game.combat.native("hammer_skill_01_buff" if attack_type in [1,4,5] else "hammer_attack_01_start",position+Vector2(0,-80),1.3,facing)
		if attack_type==0:attack_zone("slam",position+Vector2(facing*150,0),timer,210,120,11)
		if attack_type==2:
			for i in 3:attack_zone("blast",Vector2(clampf(target.x+(i-1)*190,4180,5420),660),timer+0.25+i*0.24,95,165,9)
		if attack_type==5:
			var safe_lane=int(game.clock)%3
			for i in 3:
				if i!=safe_lane:attack_zone("blast",Vector2(4330+i*430,660),timer+0.15,155,130,10)
	else:warning_art=game.combat.native("common_059_sign_enemy_01",position+Vector2(facing*40,-70),1.0,facing)
	game.sfx("warning")

func strike() -> void:
	cancel_warning();state="recover";timer=0.65;cooldown=1.25
	recover_elapsed=0;recover_duration=0.65
	match kind:
		"rifle","drone":
			for i in (1 if aiming_at_car else 3):
				var aim=target+Vector2(0,-45)
				if kind=="drone" and not aiming_at_car:aim+=Vector2(0,(i-1)*95)
				salvos.append({"siege":aiming_at_car,"wait":0.08+i*0.24,"target":aim,"speed":360.0 if kind=="rifle" else 300.0,"damage":6.0,"style":"enemy_bolt" if kind=="rifle" else "enemy_laser"})
			cooldown=4.25 if aiming_at_car else 2.25
		"caster","bomber":cooldown=2.4;game.sfx("e_arts" if kind=="caster" else "enemy_shot")
		"hound","lancer":
			rush_time=0.32 if kind=="hound" else 0.62;rush_hit=false
			if kind=="hound":velocity.y=-240
			game.combat.native("dlancer_attack_01_start",position+Vector2(facing*40,-40),0.9,facing);cooldown=2.0
			game.sfx("e_hound" if kind=="hound" else "e_lancer")
		"boss":boss_strike()
		_:
			var p=victim()
			game.combat.native("common_building_hit_1" if kind=="shield" else "dlancer_attack_01_start",position+Vector2(facing*70,-45),0.65,facing)
			if absf(p.position.x-position.x)<(165 if kind=="shield" else 150) and absf(p.position.y-position.y)<100:p.hurt(9 if kind=="shield" else 7,Vector2(facing*190,-95))
			game.sfx("enemy_slash")

func boss_strike() -> void:
	timer=1.1;cooldown=1.15 if phase==1 else 0.8
	recover_duration=1.1
	match attack_type:
		0:
			for dir in [-1,1]:attack_zone("wave",position+Vector2(dir*90,-5),0,70,65,8,dir,360)
		1:
			for i in (5 if phase==3 else 4):salvos.append({"wait":0.1+i*0.24,"target":Vector2(target.x,660-(40 if i%2==0 else 145)),"speed":430.0,"damage":7.0,"style":"enemy_laser"})
		2:pass
		3:rush_time=0.8;rush_hit=false
		4:
			var living=game.enemies.filter(func(e):return is_instance_valid(e) and not e.dead and e.kind!="boss" and e.position.x>4100)
			if living.size()<4:
				for i in 2:game.spawn_enemy("hound" if i==0 else "drone",Vector2(4300+i*980,660 if i==0 else 550))
		5:pass
	game.sfx("e_hammer")

func attack_zone(type: String,at: Vector2,wait: float,r: float,h: float,amount: float,dir: float=1.0,travel: float=0.0) -> Node2D:
	var attack=Attack.new()
	attack.game=game;attack.owner_enemy=self;attack.kind=type;attack.position=at;attack.delay=wait;attack.radius=r;attack.height=h;attack.damage=amount;attack.direction=dir;attack.speed=travel
	attack.duration=2.0 if travel>0 else 0.28
	game.world.add_child(attack)
	return attack

func shoot(shot: Dictionary) -> void:
	var from=position+Vector2(facing*35,-110 if kind=="boss" else -60)
	var direction=(shot.target-from).normalized()
	game.projectile(from,direction*shot.speed,shot.damage,false,Color.WHITE,false,8,shot.style,true,shot.get("siege",false))
	if shot.get("siege",false):escort_rounds=maxi(0,escort_rounds-1)
	game.combat.native("lazerd_attack_01_start",from,0.55,facing);game.sfx("e_crossbow")

func cancel_warning() -> void:
	if is_instance_valid(warning_art):warning_art.queue_free()
	warning_art=null

func grounded() -> void:
	hit(40,Vector2.ZERO,true,"true","environment",false)
	if dead:return
	stun=3.2;vulnerability=6.0;rush_time=0;salvos.clear();state="stun";cancel_warning();game.shake=9
	var discharge=game.combat.fx("electric",position+Vector2(0,-65),Vector2(210,160),0.45,Color(0.8,0.95,1,0.95))
	discharge.loop_fps=24;discharge.growth=0

func damage_after_defense(amount: float,damage_type: String,source_role: String="") -> float:
	var value=amount
	if damage_type=="physical":value=maxf(amount*0.15,amount-ARMOR[kind])
	elif damage_type=="arts":value=amount*(1.0-RESIST[kind])
	if source_role=="exusiai" and flying():value*=1.4
	return value

func hit(amount: float,impulse: Vector2,pierce: bool=false,damage_type: String="physical",source_role: String="",gain_energy: bool=true) -> void:
	if dead:return
	amount=damage_after_defense(amount,damage_type,source_role)
	var incoming_side=-signf(impulse.x) if absf(impulse.x)>1 else signf(game.player.position.x-position.x)
	var shielded=kind=="shield" and damage_type=="physical" and not pierce and stun<=0 and incoming_side*facing>0
	if shielded:
		amount*=0.3
		game.combat.native("common_block_01",position+Vector2(facing*25,-55),0.8,facing)

	if arts_marks>0 and source_role not in ["amiya","","mark"]:
		var bonus=arts_marks*8*(1-RESIST[kind])
		clear_marks();amount+=bonus
		game.combat.native("amiya_skill_02_hit",position+Vector2(0,-50),1.0)
		game.floating(position+Vector2(0,-150),"术印引爆 +%d" % roundi(bonus),Color("d6aeef"))
	if vulnerability>0:amount*=1.5
	hp-=amount;flash_time=0.08;hp_lag=0.18;velocity+=impulse*(0.12 if kind=="boss" else 0.6)
	game.feedback.hit(self,amount,damage_type,source_role,shielded,amount>=30 or pierce and amount>=20)
	if pierce and kind!="boss":stun=maxf(stun,0.45)
	game.sfx("hit")
	if gain_energy and source_role!="" and game.combat.state(source_role).burst<=0:
		game.player.resonance=minf(100,game.player.resonance+{"amiya":3.0,"kaltsit":2.0,"texas":1.2,"mizuki":1.0,"exusiai":0.5}.get(source_role,0.0)*0.5)
	if hp<=0:
		dead=true;collision_layer=0;cancel_warning();salvos.clear();clear_marks()
		if yard_spawn_key!="" and is_instance_valid(game.mission.dispatch):
			var state_store=game.mission.dispatch.state
			if not state_store.has("cleared_yard"):state_store.cleared_yard=[]
			if yard_spawn_key not in state_store.cleared_yard:state_store.cleared_yard.append(yard_spawn_key)
		if escort_id!="" and is_instance_valid(game.mission.dispatch):
			var yard=game.mission.dispatch
			if not yard.state.has("cleared_crews"):yard.state.cleared_crews=[]
			if escort_id not in yard.state.cleared_crews:yard.state.cleared_crews.append(escort_id)
		game.stats.kills+=1;game.player.resonance=minf(100,game.player.resonance+3)
		if kind=="boss":
			game.boss_defeated=true;game.boss_active=false
			game.player.hp=minf(game.player.max_hp,game.player.hp+7.5)
			game.combat.native("common_building_hit_1",position+Vector2(0,-45),2)
			game.mission.say("boss_down")
		elif kind=="bomber":game.combat.native("bomb_die_01_hit_02",position+Vector2(0,-35),0.8)
		if kind!="boss" and randf()<0.2:game.pickups.append({"pos":position+Vector2(0,-25),"type":"heal","id":"drop_"+str(get_instance_id()),"taken":false})

func is_train_target(actor) -> bool:
	return escort_id!="" and is_instance_valid(game.mission.dispatch) and actor==game.mission.dispatch.car

func victim():
	if escort_id!="" and escort_rounds>0 and is_instance_valid(game.mission.dispatch):
		var yard=game.mission.dispatch
		if yard.state.shuttle_route!="" and yard.leg==escort_leg and absf(position.x-yard.car.track_x)<1040 and not yard.failed:
			return yard.car
	var summon=game.combat.companion
	if kind!="boss" and is_instance_valid(summon) and summon.visible and summon.hp>0 and summon.position.distance_to(position)<game.player.position.distance_to(position)+120:return summon
	return game.player

func _draw() -> void:
	if dead:return
	draw_texture_rect(game.combat.NativeFX.texture_for("shadow"),Rect2(-85,-8,170,20) if kind=="boss" else Rect2(-40,-6,80,14),false,Color(0,0,0,0.22))
	if kind!="boss" and (hp<max_hp or state=="windup"):
		draw_string(game.font,Vector2(-55,-134),("破甲射手" if escort_id!="" and escort_rounds>0 else NAMES[kind]),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d6b798"))
		draw_rect(Rect2(-32,-122,64,4),Color("23313a"))
		draw_rect(Rect2(-32,-122,64*maxf(0,display_hp/max_hp),4),Color("b35a43"))
		draw_rect(Rect2(-32,-122,64*maxf(0,hp/max_hp),4),Color("e5b995"))
	if arts_marks>0:draw_string(game.font,Vector2(-35,-155),"术印 ×%d" % arts_marks,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("dab6ed"))
