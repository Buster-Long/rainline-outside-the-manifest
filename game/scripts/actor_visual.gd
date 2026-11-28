extends AnimatedSprite2D

static var frame_cache: Dictionary = {}
static var manifest: Dictionary = {}
var actor_id = "texas"
var base_scale = 0.78
var elapsed = 0.0
var driven_motion=false

func configure(id: String, visual_scale: float = 0.78) -> void:
	actor_id = id
	base_scale = visual_scale
	if manifest.is_empty():
		manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/actors/bake_manifest.json"))
	if not frame_cache.has(id):
		var frames = SpriteFrames.new()
		frames.remove_animation("default")
		for role in manifest[id].clips:
			var data = manifest[id].clips[role]
			frames.add_animation(role)
			frames.set_animation_loop(role, role in ["idle","move","air_rise","air_fall","charge_loop","battle_idle","reload_move","plunge_loop"])
			frames.set_animation_speed(role, float(data.count) / maxf(float(data.duration), 0.1))
			var texture = load("res://assets/actors/%s/%s.png" % [id, role])
			for i in int(data.count):
				var atlas = AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2((i % 8) * 384, (i / 8) * 320, 384, 320)
				frames.add_frame(role, atlas)
		frame_cache[id] = frames
	sprite_frames = frame_cache[id]
	centered = true
	offset = Vector2(0, -128)
	scale = Vector2.ONE * base_scale
	play("idle")

func pose(role: String, facing: float, speed: float = 1.0, moving: bool = false) -> void:
	if not sprite_frames.has_animation(role): role="idle"
	elapsed += get_process_delta_time()
	flip_h = facing < 0
	speed_scale = speed
	if animation != role:
		play(role)
	elif not is_playing() and (role == "idle" or role == "move"):
		play(role)

func kinetic(velocity: Vector2,grounded: bool,dashing: bool,landing: float,recoil: float,facing: float,dt: float) -> void:
	# Jump/recoil/reload are authored on native bones, with no sprite distortion.
	rotation = 0
	scale = Vector2.ONE*base_scale
	# These source clips have a foot baseline of 276 within the 320 px atlas cell.
	var raised_feet=(actor_id=="kaltsit" and animation=="move") or (actor_id=="mizuki" and animation in ["idle","attack","skill"])
	position.y=12.0*base_scale if grounded and raised_feet else 0.0

func mount() -> Vector2:
	var data=manifest[actor_id].clips.get(String(animation),{})
	var mounts=data.get("mounts",[])
	if mounts.is_empty():return position+Vector2(35 if not flip_h else -35,-60)
	var at=mounts[mini(frame,mounts.size()-1)]
	return position+Vector2(float(at[0])*(-1 if flip_h else 1),float(at[1]))*base_scale

func seek_pose(clip: String,face: float,seconds: float) -> void:
	pose(clip,face)
	var data=manifest[actor_id].clips[clip]
	set_frame_and_progress(mini(int(data.count)-1,int(seconds*float(data.count)/float(data.duration))),0)
