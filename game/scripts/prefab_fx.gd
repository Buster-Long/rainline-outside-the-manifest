extends Sprite2D

# Frames retain the prefab's layered mesh/material animation. Never stretch to a rectangle.
static var manifest: Dictionary = {}
static var sheets: Dictionary = {}
var game: Node
var key = ""
var age = 0.0
var duration = 0.7
var follow: Node2D
var follow_offset = Vector2.ZERO
var owner_role=""
var speed = 1.0
var looping = false
var bound: Dictionary = {}

func setup(id: String, at: Vector2, unit: float = 1.0, face: float = 1.0, playback: float = 1.0) -> void:
	if manifest.is_empty(): manifest=JSON.parse_string(FileAccess.get_file_as_string("res://assets/native_fx/manifest.json"))
	key=id
	var data=manifest[key]
	if not sheets.has(key): sheets[key]=load("res://assets/native_fx/%s.png" % key)
	texture=sheets[key]
	hframes=data.columns
	vframes=data.rows
	centered=false
	offset=-Vector2(data.pivot[0],data.pivot[1])
	position=at
	scale=Vector2(unit*face,unit)
	speed=playback
	duration=float(data.duration)/speed
	z_index=12
	update_frame()

func update_frame() -> void:
	var data=manifest[key]
	frame=mini(int(data.count)-1,int(fmod(age*speed,float(data.duration))*30))

func _process(dt: float) -> void:
	if not is_instance_valid(game): queue_free(); return
	if game.paused or game.hitstop>0 or game.mode!="play":return
	age+=dt
	if is_instance_valid(follow):
		var face=follow.facing if "facing" in follow else 1.0
		position=follow.position+Vector2(follow_offset.x*face,follow_offset.y)
		scale.x=absf(scale.x)*face
		if owner_role!="" and follow.role!=owner_role:queue_free();return
	if not bound.is_empty():
		if bound.life<=0: queue_free(); return
		position=bound.pos
		rotation=bound.vel.angle() if bound.has("vel") else 0.0
	if age>=duration and not looping:queue_free();return
	update_frame()
