extends CharacterBody2D

var game: Node
var kind = "crate"
var hp = 65.0
var broken = false
var active = false
var pending_blast = false
var sprite: Sprite2D
var start_y = 0.0
var landed = false
var settings: Dictionary={}
var control: Sprite2D

func _ready() -> void:
	start_y = position.y
	collision_layer = 17 if kind == "crate" else (0 if kind=="switch" else 16)
	collision_mask = 33
	# Yard crates run on the near platform, independently of the railcar roof.
	if game.stage==0 and kind=="crate":collision_mask=1
	var shape = CollisionShape2D.new()
	var box = RectangleShape2D.new()
	box.size = Vector2(80,70) if kind=="crate" else (Vector2(settings.get("width",145.0),settings.get("width",145.0)*0.49) if kind=="crane" else Vector2(44,72))
	shape.shape = box
	shape.position.y = -box.size.y/2
	add_child(shape)
	sprite = Sprite2D.new()
	var file = {"crate":"furni_warehouse_boxes_02.png","crane":"furni_shuttle_container_01.png","cell":"furni_dormW_barrel_01.png","switch":"furni_dropN001_generator_01.png"}[kind]
	sprite.texture = load("res://assets/environment/suspended_load.png" if kind=="crane" else "res://assets/props_full/"+file)
	sprite.scale = Vector2.ONE*({"crate":72.0,"crane":100.0,"cell":74.0,"switch":84.0}[kind])/sprite.texture.get_height()
	if kind=="crane":sprite.scale=Vector2(settings.get("width",145.0)/sprite.texture.get_width(),settings.get("width",145.0)*0.49/sprite.texture.get_height())
	if settings.get("yard_trolley",false):
		sprite.texture=load("res://assets/props_full/furni_warehouse_trolley_01.png")
		sprite.scale=Vector2.ONE*68.0/sprite.texture.get_height()
	sprite.position.y = -sprite.texture.get_height()*sprite.scale.y/2
	add_child(sprite)
	if kind=="switch":
		control=Sprite2D.new()
		control.texture=load("res://assets/environment/control_on.png")
		control.scale=Vector2(28.0/control.texture.get_width(),68.0/control.texture.get_height())
		control.position=Vector2(65,-34)
		add_child(control)
	z_index = 5

func _physics_process(dt: float) -> void:
	if broken or game.paused or game.mode!="play" or game.hitstop>0: return
	if pending_blast:
		detonate()
		return
	if kind == "crate":
		if settings.get("puzzle_weight",false) and position.y>850:position=Vector2(5300 if settings.get("yard_trolley",false) else 1300,660);velocity=Vector2.ZERO
		var p = game.player
		var axis = Input.get_axis("left","right")
		var pushing = absf(p.position.x-position.x)<68 and absf(p.position.y-position.y)<48 and signf(position.x-p.position.x)==signf(axis)
		velocity.x = axis*115 if pushing else move_toward(velocity.x,0,dt*500)
		velocity.y += dt*1620
		move_and_slide()
	elif kind == "crane" and active:
		velocity.y += dt*1800
		move_and_slide()
		if is_on_floor() and not landed:
			landed = true
			game.combat.area(position,180,130,Vector2(0,-230),true,180)
			game.combat.fx("dust",position+Vector2(0,-35),Vector2(280,150),0.6)
			game.sfx("slam")
			game.shake = 9
			collision_layer = 17
	queue_redraw()

func interact() -> bool:
	if broken: return false
	if kind == "crane" and not active and absf(game.player.position.x-position.x)<230:
		active = true
		game.toast("吊货解锁 · 落点范围冲击",2)
		game.sfx("relay")
		return true
	if kind=="switch" and position.distance_to(game.player.position)<150:
		active=not active
		control.texture=load("res://assets/environment/control_off.png" if active else "res://assets/environment/control_on.png")
		game.combat.toggle_power(position,active)
		game.toast("地面电段已关闭 · 关联货梯停用、闸门关闭" if active else "供电恢复 · 货梯与闸门可用，留意地面电段",3)
		game.sfx("relay")
		return true
	return false

func hit(damage: float, impulse: Vector2) -> void:
	if settings.get("puzzle_weight",false):return
	if broken or kind=="switch" or (kind=="crane" and not landed): return
	hp -= damage
	if kind=="crate": velocity.x = clampf(velocity.x+impulse.x,-260,260)
	if hp<=0:
		if kind=="cell": pending_blast = true
		else:
			broken = true
			collision_layer = 0
			game.combat.fx("dust",position+Vector2(0,-35),Vector2(155,120),0.55)
			queue_free()

func detonate() -> void:
	broken = true
	pending_blast = false
	collision_layer = 0
	game.combat.fx("explosion",position+Vector2(0,-65),Vector2(220,230),0.48)
	game.combat.fx("embers",position+Vector2(0,-50),Vector2(260,210),0.65)
	game.combat.fx("smoke",position+Vector2(0,-70),Vector2(275,200),0.85,Color(0.5,0.53,0.56,0.65))
	game.combat.area(position,235,105,Vector2(0,-190),true,170)
	if game.player.position.distance_to(position)<135: game.player.hurt(9,Vector2(signf(game.player.position.x-position.x)*240,-140))
	game.sfx("slam")
	game.shake = 10
	queue_free()

func _draw() -> void:
	if broken: return
	if settings.get("puzzle_weight",false):return
	var color = Color("f7b75b") if kind=="cell" else Color("8fcbda")
	if kind in ["crane","switch"] and absf(game.player.position.x-position.x)<110:
		var label = {"crane":"[ F ] 吊货" if not active else "","switch":"[ F ] 电源"}[kind]
		draw_string(game.font,Vector2(-85,-132),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)
