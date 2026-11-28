extends Node2D

var game: Node
var owner_enemy: Node2D
var delay=0.8
var age=0.0
var duration=0.3
var radius=110.0
var height=140.0
var damage=8.0
var kind="blast"
var direction=1.0
var speed=0.0
var committed=false
var hit_ids: Array=[]
var warning_art: Node2D
var strike_art: Node2D

func _ready() -> void:
	z_index=11
	if delay>0:
		warning_art=load("res://scripts/danger_marker.gd").new()
		warning_art.game=game;warning_art.position=position;warning_art.radius=radius;warning_art.duration=delay
		game.world.add_child(warning_art)

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused or game.hitstop>0:return
	if not committed and is_instance_valid(owner_enemy) and (owner_enemy.dead or owner_enemy.stun>0):queue_free();return
	age+=dt
	if age<delay:return
	if not committed:
		committed=true
		if is_instance_valid(warning_art):warning_art.queue_free()
		var fx_key={"blast":"bombd_attack_01_range","slam":"common_building_hit_1","wave":"hammer_attack_02_start","beam":"lazerd_attack_02_hit","arts":"common_firemagic_hit_01"}.get(kind,"bombd_attack_01_range")
		if kind=="wave":
			strike_art=Sprite2D.new();strike_art.texture=load("res://assets/enemy_fx/ground_wave.png")
			strike_art.scale=Vector2(145*direction,100)/strike_art.texture.get_size();strike_art.position=position+Vector2(0,-45)
			strike_art.modulate=Color(1,0.65,0.4,0.9);game.world.add_child(strike_art)
		else:
			strike_art=game.combat.native(fx_key,position,0.65 if kind=="blast" else 1.7 if kind=="arts" else 1.3,direction)
			if kind=="slam":
				strike_art.modulate=Color(1.2,1.1,1.0)
				game.combat.fx("dust",position+Vector2(0,-20),Vector2(radius*2,100),0.5,Color(0.8,0.78,0.75,0.75))
		game.sfx("slam" if kind in ["blast","slam"] else "enemy_shot")
		if kind in ["slam","blast"]:game.shake=maxf(game.shake,6)
		if kind=="slam" and game.industry.boss_impact(position) and is_instance_valid(owner_enemy):owner_enemy.grounded()
	position.x+=direction*speed*dt
	if is_instance_valid(strike_art) and speed>0:strike_art.position=position+Vector2(0,-45)
	try_hit(game.player)
	var summon=game.combat.companion
	if is_instance_valid(summon) and summon.visible:try_hit(summon)
	if age>=delay+duration:queue_free()

func try_hit(actor) -> void:
	if actor.get_instance_id() in hit_ids:return
	if absf(actor.position.x-position.x)<radius and absf(actor.position.y-position.y)<height:
		hit_ids.append(actor.get_instance_id())
		actor.hurt(damage,Vector2(direction*140,-120))

func _exit_tree() -> void:
	if is_instance_valid(warning_art):warning_art.queue_free()
	if kind=="wave" and is_instance_valid(strike_art):strike_art.queue_free()
