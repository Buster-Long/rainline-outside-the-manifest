extends CharacterBody2D

const Visual = preload("res://scripts/actor_visual.gd")
var game: Node
var visual: AnimatedSprite2D
var hp = 25.0
var max_hp = 25.0
var attack_cd = 0.0
var attack_time = 0.0
var stun = 0.0
var facing = 1.0
var command_target = Vector2.ZERO
var command_time = 0.0
var dead = false

func _ready() -> void:
	collision_layer = 8
	collision_mask = 33
	var shape = CollisionShape2D.new()
	var box = CapsuleShape2D.new()
	box.radius = 23
	box.height = 95
	shape.shape = box
	shape.position.y = -48
	add_child(shape)
	visual = Visual.new()
	add_child(visual)
	visual.configure("mon3tr",1.08)
	z_index = 7

func _physics_process(dt: float) -> void:
	if not is_instance_valid(game.player): return
	visible = game.player.role == "kaltsit" and not game.player.dead
	if not visible or game.paused or game.hitstop>0 or game.mode!="play": return
	attack_cd = maxf(0,attack_cd-dt)
	attack_time = maxf(0,attack_time-dt)
	command_time = maxf(0,command_time-dt)
	stun = maxf(0,stun-dt)
	if hp<=0:
		visual.pose("die",facing)
		if stun<=0:
			hp = max_hp*0.5
			position = game.player.position+Vector2(-game.player.facing*85,0)
		return
	var empowered = game.combat.state("kaltsit").power>0
	var enemy = game.combat.nearest(position,430)
	var destination = game.player.position+Vector2(game.player.facing*100,0)
	if command_time>0: destination = command_target
	if enemy: destination = enemy.position
	if destination.y>position.y+100:
		for platform in game.level.platforms:
			if absf(platform.position.y-position.y)<8 and position.x>platform.position.x and position.x<platform.end.x:
				var left=platform.position.x-40
				var right=platform.end.x+40
				destination.x=left if absf(left-position.x)<absf(right-position.x) else right
	var dx = destination.x-position.x
	if absf(dx)>8: facing = signf(dx)
	velocity.y += 1620*dt
	velocity.x = facing*240 if absf(dx)>95 and stun<=0 else 0.0
	if is_on_floor() and destination.y<position.y-80: velocity.y = -740
	if is_on_floor() and velocity.x!=0:
		var probe = PhysicsRayQueryParameters2D.create(global_position+Vector2(facing*50,-10),global_position+Vector2(facing*50,100),33)
		if destination.y<=position.y+70 and get_world_2d().direct_space_state.intersect_ray(probe).is_empty(): velocity.x = 0
	move_and_slide()
	if position.distance_to(game.player.position)>750 or position.y>900:
		position = game.player.position+Vector2(-game.player.facing*70,0)
		velocity = Vector2.ZERO
	if enemy and absf(enemy.position.x-position.x)<150 and absf(enemy.position.y-position.y)<125 and attack_cd<=0 and stun<=0:
		attack_cd = 0.5 if empowered else 0.8
		attack_time = 0.4
		visual.stop()
		visual.play("skill" if empowered else "attack")
		game.combat.area(position+Vector2(facing*70,0),100,31 if empowered else 22,Vector2(facing*110,-50),empowered,110,"true" if empowered else "physical","kaltsit",not empowered)
		game.combat.native("monstr_skill_03_hit" if empowered else "monstr_attack_start_01",position+Vector2(facing*70,-50),0.55 if empowered else 1.2,facing)
		game.combat.native("monstr_attack_hit_01",enemy.position+Vector2(0,-55),0.8)
		game.sfx("mon3tr")
		if empowered: game.player.hp = minf(game.player.max_hp,game.player.hp+1)
	visual.pose(("skill" if empowered else "attack") if attack_time>0 else "idle",facing,2.0 if attack_time>0 else 1.0)
	modulate = Color(0.6,0.8,0.7,0.5) if stun>0 else Color.WHITE
	queue_redraw()

func hurt(damage: float, impulse: Vector2, _fall: bool = false) -> void:
	if hp<=0: return
	hp = maxf(0,hp-damage)
	velocity += impulse*0.5
	game.combat.native("common_enemy_hit_01",position+Vector2(0,-65),1.0)
	if hp<=0:
		stun = 4.0
		game.floating(position+Vector2(0,-125),"Mon3tr 重构 4s",Color("9ce7c3"))

func _draw() -> void:
	if not visible: return
	draw_rect(Rect2(-32,-147,64,4),Color("25342d"))
	draw_rect(Rect2(-32,-147,64*hp/max_hp,4),Color("a4e5be"))

