extends AnimatableBody2D

var game: Node
var circuit=""
var low=Vector2.ZERO
var high=Vector2.ZERO
var goal=Vector2.ZERO
var powered=true
var moving=false
var sprite: Sprite2D

func _ready() -> void:
	position=low
	goal=low
	collision_layer=32
	collision_mask=0
	sync_to_physics=true
	var shape=CollisionShape2D.new()
	var rect=RectangleShape2D.new()
	rect.size=Vector2(180,18)
	shape.shape=rect
	shape.position.y=9
	shape.one_way_collision=true
	shape.one_way_collision_margin=10
	add_child(shape)
	sprite=Sprite2D.new()
	sprite.texture=load("res://assets/environment/platform_middle.png")
	sprite.scale=Vector2(180.0/sprite.texture.get_width(),52.0/sprite.texture.get_height())
	sprite.position.y=26
	add_child(sprite)
	z_index=6

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused:return
	if not powered:goal=low
	position=position.move_toward(goal,dt*115)
	moving=position.distance_to(goal)>0.5
	if moving and Engine.get_physics_frames()%24==0:
		game.combat.fx("smoke",position+Vector2(0,26),Vector2(110,35),0.5,Color(0.65,0.8,0.9,0.25))
	queue_redraw()

func interact() -> bool:
	if game.player.position.distance_to(position)>160:return false
	if not powered:
		game.industry.respond(position-Vector2(0,25),false,"lift_without_power")
		return true
	if moving:return true
	goal=high if position.distance_to(low)<10 else low
	game.sfx("relay")
	return true

func _draw() -> void:
	if absf(game.player.position.x-position.x)<230:
		var lamp=game.world.art.control_on if powered else game.world.art.control_off
		draw_texture_rect_region(lamp,Rect2(-75,-32,20,23),Rect2(0,0,72,84))
		if absf(game.player.position.x-position.x)<105 and absf(game.player.position.y-position.y)<70 and not moving:
			draw_string(game.font,Vector2(-48,-48),"F · 货梯",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("dce8e7"))
