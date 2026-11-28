extends AnimatableBody2D
# The roof carries characters through Godot's platform velocity. A separate
# projectile-only body lets a character move along the near side of the carriage.
const Layout=preload("res://scripts/yard_layout.gd")
# Dimensions in world pixels. A 118 px door clears the tallest standing operator.
const WIDTH=922.0
const HEIGHT=204.0
const ROOF=HEIGHT-4.0
const HALF_DECK=WIDTH*0.45
const BOGIE_SPAN=WIDTH*0.341
const LAMP_MOUNT=Vector2(-WIDTH*0.405,-HEIGHT*0.40)
const HEADLIGHT=Vector2(WIDTH*0.477,-HEIGHT*0.46)
const DOOR_SILL=Vector2(WIDTH*0.143,-HEIGHT*0.247)
var yard: Node2D
var game: Node
var armor: AnimatableBody2D
var headlamp: PointLight2D
var speed=0.0
var track_x=0.0
var velocity_x=0.0
var door_open=0.0
var paint=preload("res://assets/yard/medical_railcar.png")
var stopped=true
var blocked_shots=0
var dead: bool:
	get:return yard.failed
var wheels: AudioStreamPlayer2D

func collider(host: Node,extent: Vector2,offset: Vector2,one_way: bool) -> void:
	var shape=CollisionShape2D.new()
	var rect=RectangleShape2D.new()
	rect.size=extent
	shape.shape=rect
	shape.position=offset
	shape.one_way_collision=one_way
	shape.one_way_collision_margin=8
	host.add_child(shape)

func _ready() -> void:
	collision_layer=32
	collision_mask=0
	sync_to_physics=true
	process_physics_priority=-5
	z_index=4
	collider(self,Vector2(HALF_DECK*2,10),Vector2(-3,-ROOF+5),true)
	armor=AnimatableBody2D.new()
	armor.collision_layer=16
	armor.collision_mask=0
	armor.sync_to_physics=false
	armor.set_meta("railcar",true)
	add_child(armor)
	collider(armor,Vector2(WIDTH*0.944,HEIGHT*0.84),Vector2(0,-HEIGHT*0.53),false)
	headlamp=yard.local_light(HEADLIGHT,Color("ffc67a"),0.59,0.8)
	add_child(headlamp)
	var occ=LightOccluder2D.new()
	var polygon=OccluderPolygon2D.new()
	polygon.polygon=PackedVector2Array([Vector2(-WIDTH*0.46,-HEIGHT*0.94),Vector2(WIDTH*0.39,-HEIGHT*0.94),Vector2(WIDTH*0.48,-HEIGHT*0.30),Vector2(-WIDTH*0.46,-HEIGHT*0.30)])
	occ.occluder=polygon
	occ.occluder_light_mask=2
	add_child(occ)
	wheels=AudioStreamPlayer2D.new()
	wheels.stream=load("res://assets/yard/wheels.wav")
	wheels.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wheels.stream.loop_end=int(wheels.stream.get_length()*wheels.stream.mix_rate)
	wheels.max_distance=1350
	wheels.attenuation=1.7
	add_child(wheels)
	wheels.play()
	wheels.volume_db=-80

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused:
		wheels.volume_db=-80
		return
	var loading=(yard.leg==0 and yard.state.shuttle_route=="") or (yard.leg==4 and (yard.receiving>0 or game.relay_on))
	door_open=move_toward(door_open,1.0 if loading else 0.0,dt*1.4)
	var goal: float=Layout.STOPS[yard.leg]
	if yard.can_depart(): goal=Layout.STOPS[mini(yard.leg+1,4)]
	var station_goal=goal
	goal=yard.traffic_limit(goal)
	var remaining=maxf(0,goal-track_x)
	var cruise=73.0 if yard.siding() else 82.0
	var desired=minf(cruise,sqrt(2.0*65.0*remaining))
	speed=move_toward(speed,desired,(39.0 if speed<desired else 70.0)*dt)
	velocity_x=minf(remaining,speed*dt)/dt
	track_x+=velocity_x*dt
	var wheel_base=BOGIE_SPAN
	var angle=rotation
	var height=0.0
	for sample_step in 3:
		var horizontal=wheel_base*cos(angle)
		var left_height=Layout.rail_y(track_x-horizontal,yard.siding())
		var right_height=Layout.rail_y(track_x+horizontal,yard.siding())
		height=(left_height+right_height)*0.5
		angle=atan2(right_height-left_height,2*horizontal)
	transform=Transform2D(angle,Vector2(track_x,height))
	if remaining>1 and stopped:
		stopped=false
		game.sfx("yard_bell")
	if not stopped and absf(track_x-goal)<0.5:
		track_x=goal
		speed=0
		stopped=true
		if goal==station_goal and yard.can_depart():yard.arrive()
		else:game.sfx("yard_brake")
	wheels.volume_db=linear_to_db(maxf(0.0001,game.sound_volume*0.66*speed/cruise))
	wheels.pitch_scale=lerpf(0.78,1.08,speed/cruise)
	queue_redraw()

func _draw() -> void:
	var shadow=game.combat.NativeFX.texture_for("shadow")
	draw_texture_rect(shadow,Rect2(-WIDTH*0.48,-11,WIDTH*0.96,21),false,Color(0.04,0.06,0.08,0.46))
	draw_texture_rect(paint,Rect2(-WIDTH/2,-HEIGHT,WIDTH,HEIGHT),false)
	if door_open>0.001:
		var door=Rect2(WIDTH*0.075,-HEIGHT*0.818,WIDTH*0.132,HEIGHT*0.58)
		draw_texture_rect_region(game.world.surface_textures.warehouse_wallpaper,door,Rect2(250,240,170,210),Color("978f7e"))
		var bench=game.world.native.trainStation_bench_01
		var seat_size=bench.get_size()*43.0/bench.get_height()
		var visible=Vector2(minf(seat_size.x,door.size.x-8.0),seat_size.y)
		draw_texture_rect_region(bench,Rect2(door.end-Vector2(visible.x+4.0,visible.y+3.0),visible),Rect2(Vector2.ZERO,visible*bench.get_height()/43.0),Color("bda78b"))
		var part=door.size.x*0.5*(1.0-door_open)
		if part>0.05:
			for i in 2:
				var x=door.position.x if i==0 else door.end.x-part
				var source_x=door.position.x+door.size.x*0.5-part if i==0 else door.position.x+door.size.x*0.5
				var pos=Vector2(source_x+WIDTH/2,door.position.y+HEIGHT)
				var scale_uv=paint.get_size()/Vector2(WIDTH,HEIGHT)
				draw_texture_rect_region(paint,Rect2(x,door.position.y,part,door.size.y),Rect2(pos*scale_uv,Vector2(part,door.size.y)*scale_uv))
	if yard.leg==2 and int(yard.state.handlamp)==0:
		draw_texture_rect(yard.glow_texture,Rect2(LAMP_MOUNT-Vector2(39,39),Vector2(78,78)),false,Color(1,0.71,0.33,0.48))
		draw_texture_rect_region(game.world.art.control_on,Rect2(LAMP_MOUNT-Vector2(12,15),Vector2(24,30)),Rect2(0,0,72,84))
