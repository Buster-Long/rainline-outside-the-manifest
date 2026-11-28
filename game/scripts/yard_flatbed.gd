extends AnimatableBody2D
# Empty stock rolls back onto the refuge track. Its raised deck is also a
# moving foothold to the signal gallery.
const DECK_WIDTH=365.0
const DECK_HEIGHT=64.0
const BRAKE_X=148.0
const HITCH=Vector2(-176,-45)
const START=11160.0
const POINTS=10630.0
const BERTH=10160.0
var yard: Node2D
var game: Node
var track_x=START
var speed=0.0
var paint=preload("res://assets/yard/medical_railcar.png")

static func height_at(x: float) -> float:
	return lerpf(411.0,660.0,smoothstep(10370,10750,x))

func _ready() -> void:
	collision_layer=32
	collision_mask=0
	sync_to_physics=true
	process_physics_priority=-5
	z_index=5
	track_x=BERTH if yard.state.stock_clear else START
	position=Vector2(track_x,height_at(track_x))
	var shape=CollisionShape2D.new()
	var rect=RectangleShape2D.new()
	rect.size=Vector2(DECK_WIDTH,10)
	shape.shape=rect
	shape.position.y=-DECK_HEIGHT+5
	shape.one_way_collision=true
	shape.one_way_collision_margin=8
	add_child(shape)
	var chassis=StaticBody2D.new()
	chassis.collision_layer=16
	chassis.collision_mask=0
	var skin=CollisionShape2D.new()
	var side=RectangleShape2D.new()
	side.size=Vector2(DECK_WIDTH-12,DECK_HEIGHT-10)
	skin.shape=side
	skin.position.y=-DECK_HEIGHT*0.5
	chassis.add_child(skin)
	add_child(chassis)

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused or yard.state.stock_clear:return
	var goal=START
	if yard.state.stock_brake:goal=BERTH if yard.state.stock_divert else POINTS
	var distance=maxf(0,track_x-goal)
	speed=move_toward(speed,minf(74.0,sqrt(115.0*distance)),42.0*dt)
	track_x=move_toward(track_x,goal,speed*dt)
	var wheel_base=118.0
	var angle=rotation
	var height=0.0
	for sample_step in 3:
		var horizontal=wheel_base*cos(angle)
		var left_height=height_at(track_x-horizontal)
		var right_height=height_at(track_x+horizontal)
		height=(left_height+right_height)*0.5
		angle=atan2(right_height-left_height,2*horizontal)
	transform=Transform2D(angle,Vector2(track_x,height))
	if goal==BERTH and absf(track_x-BERTH)<0.5:
		yard.state.stock_clear=true
		game.sfx("yard_brake")
		yard.mission.say("yard_clear")
		game.write_save()

func _draw() -> void:
	var rails=game.world.art
	# Underframe sampled from the same railcar painting, below its side doors.
	draw_texture_rect_region(paint,Rect2(-176,-42,352,42),Rect2(58,171,900,60))
	draw_texture_rect(rails.platform_middle,Rect2(-DECK_WIDTH/2,-DECK_HEIGHT,DECK_WIDTH,28),false,Color("beb39b"))
	draw_texture_rect_region(rails.crane_track,Rect2(-DECK_WIDTH/2,-DECK_HEIGHT,DECK_WIDTH,9),Rect2(0,0,220,32),Color("d5b273"))
	draw_texture_rect_region(rails.control_on if yard.state.stock_brake else rails.control_off,Rect2(BRAKE_X-10,-DECK_HEIGHT-29,21,29),Rect2(0,0,72,84))
