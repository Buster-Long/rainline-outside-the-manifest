extends CharacterBody2D

const Visual = preload("res://scripts/actor_visual.gd")
var game: Node
var visual: AnimatedSprite2D
var facing = 1.0
var hp = 20.0
var max_hp = 20.0
var resonance = 60.0
var invincible = 0.0
var dash_time = 0.0
var dash_cd = 0.0
var attack_time = 0.0
var attack_cd = 0.0
var attack_clip="attack"
var attack_duration=0.4
var skill_clip="tactical"
var skill_duration=0.4
var combo = 0
var combo_timer = 0.0
var jumps = 0
var coyote = 0.0
var jump_buffer = 0.0
var parry_time = 0.0
var parry_cd = 0.0
var dead = false
var role = "texas"
var role_cd = 0.0
var skill_time = 0.0
var assist_heal_cd = 0.0
var prev_ground = true
var damage_total = 0.0
var landing_pose=0.0
var recoil_pose=0.0
var jump_held=false
var jump_age=1.0
var dash_buffer=0.0
var drop_timer=0.0
var airborne_carry=0.0
var launch_count=0
var plunging=false
var plunge_elapsed=0.0
var plunge_lock=0.0
var plunge_buffer=0.0
var corner_corrections=0
var corner_allowance=9.0
const RUN_SPEED=335.0
const JUMP_SPEED=780.0
const AIR_JUMP_SPEED=720.0
const RISE_GRAVITY=1800.0
const FALL_GRAVITY=2500.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 33
	floor_snap_length=6.0
	safe_margin=0.03
	floor_constant_speed=true
	var shape = CollisionShape2D.new()
	var box = CapsuleShape2D.new()
	box.radius = 17
	box.height = 82
	shape.shape = box
	shape.position.y = -41
	add_child(shape)
	visual = Visual.new()
	add_child(visual)
	visual.configure(role)
	visual.driven_motion=true
	z_index = 8

func switch_role(index: int) -> void:
	if role_cd > 0 or dead: return
	role = game.ROLES[index]
	role_cd = 0.6
	visual.configure(role)
	game.sfx("switch")
	game.combat.speak(role,"select",2)
	game.combat.state(role)
	game.burst(position + Vector2(0, -48), game.role_color(), 16)
	game.toast(game.role_name() + " · " + game.role_desc(), 2.8)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(game) or game.mode!="play" or game.paused or dead:return
	if event.is_action_pressed("attack") and not event.is_echo() and role=="texas" and Input.is_action_pressed("down") and not is_on_floor():plunge_buffer=0.16
	if event.is_action_pressed("jump") and not event.is_echo():
		jump_buffer=0.17
		jump_held=true
	if event.is_action_released("jump"):jump_held=false
	if event.is_action_pressed("dash") and not event.is_echo():dash_buffer=0.13

func launch_jump(air_jump: bool) -> void:
	plunging=false;corner_allowance=9
	velocity.y=-AIR_JUMP_SPEED if air_jump else -JUMP_SPEED
	jumps=2 if air_jump else 1
	coyote=0
	jump_buffer=0
	jump_age=0
	dash_time=0
	dash_buffer=0
	launch_count+=1
	game.sfx("jump")
	game.combat.fx("dust",position+Vector2(0,-8),Vector2(70,32),0.25,Color(0.7,0.85,0.9,0.55))

func _physics_process(dt: float) -> void:
	if dead:
		visual.pose("die",facing)
		return
	if game.mode!="play" or game.paused:return
	# Locomotion remains responsive during combat hitstop. Input comes from events,
	# so a press/release between physics ticks is still a valid buffered jump.
	landing_pose=maxf(0,landing_pose-dt)
	recoil_pose=maxf(0,recoil_pose-dt)
	jump_age+=dt
	if plunging:plunge_elapsed+=dt
	plunge_lock=maxf(0,plunge_lock-dt)
	plunge_buffer=maxf(0,plunge_buffer-dt)
	if plunging and role!="texas":plunging=false
	drop_timer=maxf(0,drop_timer-dt)
	set_collision_mask_value(6,drop_timer<=0)
	var was_dashing=dash_time>0
	for property in ["invincible","dash_time","dash_cd","attack_time","attack_cd","combo_timer","parry_time","parry_cd","role_cd","skill_time","assist_heal_cd"]:
		set(property,maxf(0,get(property)-dt))
	if combo_timer<=0:combo=0
	var grounded=is_on_floor() and velocity.y>=0
	if grounded:
		coyote=0.11
		jumps=0
	else:coyote=maxf(0,coyote-dt)
	var axis=Input.get_axis("left","right")
	if grounded:
		airborne_carry=clampf(get_platform_velocity().x,-115,115)
	else:
		var drag=420.0 if axis*airborne_carry<0 else 48.0
		airborne_carry=move_toward(airborne_carry,0,drag*dt)
	if absf(axis)>0.1:facing=signf(axis)
	var jumped=false
	if jump_buffer>0:
		var dropping=false
		if grounded and Input.is_action_pressed("down"):
			for i in get_slide_collision_count():
				var body=get_slide_collision(i).get_collider()
				if body is PhysicsBody2D and body.get_collision_layer_value(6):dropping=true
		if dropping:
			drop_timer=0.22
			set_collision_mask_value(6,false)
			velocity.y=160
			jump_buffer=0
			coyote=0
			jumps=1
		elif grounded or coyote>0:
			launch_jump(false)
			jumped=true
		elif jumps<2:
			launch_jump(true)
			jumped=true
	jump_buffer=maxf(0,jump_buffer-dt)
	dash_buffer=maxf(0,dash_buffer-dt)
	if dash_buffer>0 and dash_cd<=0 and not jumped:
		plunging=false
		dash_time=0.145
		dash_cd=0.5
		dash_buffer=0
		velocity.y=clampf(velocity.y,-100,100)
		invincible=maxf(invincible,0.2)
		game.sfx("dash")
	if not jump_held and jump_age>=0.075 and velocity.y< -360:velocity.y=-360
	if Input.is_action_just_pressed("parry") and parry_cd<=0:
		parry_time=0.29 if game.assist else 0.19
		parry_cd=0.58
		game.sfx("parry")
		game.combat.native("common_block_01",position+Vector2(facing*28,-52),0.8,facing)
	if plunge_buffer>0 and not is_on_floor() and role=="texas" and plunge_lock<=0:
		game.combat.start_plunge(self);plunge_buffer=0
	if Input.is_action_pressed("attack") and attack_cd<=0 and not plunging:attack()
	if Input.is_action_just_pressed("tactical"):game.combat.tactical(self)
	if Input.is_action_just_pressed("special") and resonance>=75:special()
	if dash_time>0:
		airborne_carry=0
		velocity.x=facing*800
		velocity.y=move_toward(velocity.y,0,dt*400)
		if Engine.get_physics_frames()%3==0:game.ghost(position,role,facing)
	else:
		if was_dashing:velocity.x=clampf(velocity.x,-RUN_SPEED,RUN_SPEED)
		var acceleration=5500.0 if grounded else 3300.0
		if absf(axis)<0.1:acceleration=9000.0 if grounded else 1800.0
		var target_speed=axis*RUN_SPEED+(0.0 if grounded else airborne_carry)
		velocity.x=move_toward(velocity.x,target_speed,dt*acceleration)
		var gravity=RISE_GRAVITY if velocity.y<0 else FALL_GRAVITY
		if jump_held and absf(velocity.y)<90 and not plunging:gravity*=0.55
		velocity.y+=gravity*dt
	if plunging:velocity.y=maxf(velocity.y,1080)
	velocity.y=minf(velocity.y,1150)
	correct_top_corner(dt)
	var fall_from=position.y
	move_and_slide()
	if plunging:
		var contact_enemy=null
		for enemy in game.enemies:
			if not is_instance_valid(enemy) or enemy.dead or absf(enemy.position.x-position.x)>75:continue
			var top=enemy.position.y-(150 if enemy.kind=="boss" else 55 if enemy.kind=="hound" else 85)
			if fall_from<=top+12 and position.y>=top-4:
				position.y=minf(position.y,top);contact_enemy=enemy;break
		if contact_enemy!=null:game.combat.finish_plunge(self,contact_enemy)
		elif is_on_floor():game.combat.finish_plunge(self)
	position.x=clampf(position.x,28,game.level_width-28)
	if is_on_floor() and not prev_ground:
		landing_pose=0.18
		game.combat.fx("dust",position+Vector2(0,-10),Vector2(90,30),0.28,Color(0.65,0.8,0.85,0.5))
	prev_ground=is_on_floor()
	if position.y>940:hurt(12,Vector2.ZERO,true)
	var pose="move" if is_on_floor() and absf(velocity.x)>30 else "idle"
	var playback=1.0
	var gait={"amiya":2.4,"kaltsit":2.2,"texas":2.4,"mizuki":2.1,"exusiai":2.1}[role]
	if pose=="move":playback=gait*absf(velocity.x)/RUN_SPEED
	if not is_on_floor():pose="air_rise" if velocity.y<0 else "air_fall"
	if landing_pose>0 and is_on_floor():pose="land"
	if dash_time>0:pose="dash"
	if role=="amiya" and game.combat.state(role).charge>0.1:pose="charge_loop"
	if plunging:pose="plunge_prepare" if plunge_elapsed<0.12 else "plunge_loop";playback=1.0
	if attack_time>0:
		pose=attack_clip
		playback=float(visual.manifest[role].clips[pose].duration)/attack_duration
	if skill_time>0:
		pose=skill_clip
		playback=float(visual.manifest[role].clips[pose].duration)/skill_duration
	var reloading=role=="exusiai" and game.combat.state(role).reload>0
	if reloading:
		pose="reload_move" if absf(velocity.x)>30 and is_on_floor() else "reload"
		visual.seek_pose(pose,facing,1.25-game.combat.state(role).reload)
	else:
		if recoil_pose>0:pose="hurt";playback=1.0
		if jump_age<0.12 and not plunging:pose="jump_begin";playback=1.0
		visual.pose(pose,facing,playback,absf(velocity.x)>35)
	visual.kinetic(velocity,is_on_floor(),dash_time>0,landing_pose/0.18,recoil_pose/0.22,facing,dt)
	visual.modulate=Color(1.35,1.35,1.35,0.75) if invincible>0 and fmod(invincible,0.12)>0.06 else Color.WHITE
	queue_redraw()

func attack() -> void:
	game.combat.attack(self)

func special() -> void:
	game.combat.special(self)

func hurt(amount: float, impulse: Vector2, fall: bool = false) -> void:
	if dead or (invincible > 0 and not fall): return
	if parry_time > 0 and not fall:
		resonance = minf(100, resonance + 11.5)
		invincible = 0.42
		game.stats.parries += 1
		game.flash = 0.12
		game.shake = 6
		game.hitstop = 0.09
		game.sfx("perfect")
		game.combat.native("common_block_01",position+Vector2(facing*25,-50),1.2,facing)
		game.floating(position + Vector2(0, -115), "精准格挡", Color("ffe5a3"))
		for enemy in game.enemies:
			if is_instance_valid(enemy) and not enemy.dead and enemy.position.distance_to(position) < 205:
				enemy.hit(32, Vector2(facing * 160, -40), true)
		return
	var damage = amount * (0.55 if game.assist else 1.0)
	plunging=false
	recoil_pose=0.22
	hp -= damage
	damage_total += damage
	invincible = 0.8
	assist_heal_cd = 4
	game.stats.damage += damage
	game.shake = 9
	game.sfx("hurt")
	game.combat.native("common_enemy_hit_01",position+Vector2(0,-50),1.0)
	velocity += impulse
	if fall:
		position = game.checkpoint
		velocity = Vector2.ZERO
	if hp <= 0:
		hp = 0
		dead = true
		visual.pose("die",facing)
		game.stats.deaths += 1
		game.player_died()

func _draw() -> void:
	if dead: return
	draw_texture_rect(game.combat.NativeFX.texture_for("shadow"),Rect2(-35,-6,70,13),false,Color(0,0,0,0.28))

func correct_top_corner(dt: float) -> void:
	if velocity.y>=-100 or plunging or corner_allowance<=0:return
	var contact=KinematicCollision2D.new()
	var motion=Vector2(0,velocity.y*dt)
	if not test_move(global_transform,motion,contact) or contact.get_normal().y<0.7:return
	var preferred=signf(Input.get_axis("left","right"))
	if preferred==0:preferred=1
	for distance in [3,6,9]:
		if distance>corner_allowance:continue
		for side in [preferred,-preferred]:
			var offset=Vector2(side*distance,0)
			if test_move(global_transform,offset):continue
			if not test_move(global_transform.translated(offset),motion):
				position+=offset;corner_allowance-=distance;corner_corrections+=1;return
