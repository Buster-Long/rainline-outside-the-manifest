extends Sprite2D

# Original mizuki_04 flipbook: emerge, curl, strike, retract. Root stays on the floor.
var game: Node
var age=0.0
var duration=0.62
var delay=0.0
var field_owned=false
var anchor=Vector2.ZERO
var source_field: Dictionary={}

func setup(at: Vector2,height: float,face: float=1.0,seconds: float=0.62,power: float=1.0,wait: float=0.0) -> void:
	texture=load("res://assets/combat_fx/tentacle.png")
	hframes=4
	vframes=4
	centered=false
	# Every frame's stem emerges around source x=55, y=124.
	offset=Vector2(-55,-124)
	position=at
	anchor=at
	scale=Vector2(height*0.58/128.0*face,height/128.0)
	duration=seconds
	delay=wait
	modulate=Color(1.6*power,1.8*power,1.9*power,1.0)
	z_index=10
	visible=delay<=0

func _process(dt: float) -> void:
	if not is_instance_valid(game):queue_free();return
	if game.paused or game.hitstop>0 or game.mode!="play":return
	if not source_field.is_empty():
		if source_field.life<=0:queue_free();return
		modulate.a=minf(1.0,source_field.life*5)
	age+=dt
	visible=age>=delay
	if not visible:return
	var t=age-delay
	var progress=t/duration
	var native_frame=progress*16.0
	if field_owned:
		# Linger in the original full-height curl during sustained skills.
		# Preserve every source frame and the emerge -> strike -> retract order.
		if progress<0.18:native_frame=progress/0.18*6.0
		elif progress<0.68:native_frame=6.0+(progress-0.18)/0.5*4.0
		else:native_frame=10.0+(progress-0.68)/0.32*6.0
	frame=mini(15,int(native_frame))
	if t>=duration:queue_free()
