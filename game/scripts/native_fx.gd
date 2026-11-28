extends Sprite2D

static var textures: Dictionary = {}
static var sources: Dictionary = {}
var age = 0.0
var duration = 0.4
var initial_scale = Vector2.ONE
var drift = Vector2.ZERO
var growth = 0.15
var turn = 0.0
var fade = 1.0
var game: Node
var charging=false
var loop_fps=0.0

static func texture_for(key: String) -> Texture2D:
	if not textures.has(key): textures[key] = load("res://assets/combat_fx/%s.png" % key)
	return textures[key]

func setup(key: String, at: Vector2, size: Vector2, seconds: float, tint: Color, angle: float = 0.0) -> void:
	if sources.is_empty(): sources = JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat_fx/sources.json"))
	texture = texture_for(key)
	var grid = sources[key].grid
	hframes = int(grid[0])
	vframes = int(grid[1])
	position = at
	rotation = angle
	duration = seconds
	modulate = tint
	fade = tint.a
	initial_scale = size / Vector2(texture.get_size() / Vector2(hframes, vframes))
	scale = initial_scale
	z_index = 12
	if sources[key].blend == "add":
		var mat = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

func _process(dt: float) -> void:
	if game and (game.paused or game.hitstop > 0 or game.mode != "play"): return
	age += dt
	var progress = minf(age / duration, 1.0)
	frame = int(age*loop_fps) % (hframes*vframes) if loop_fps>0 else mini(hframes * vframes - 1, int(progress * hframes * vframes))
	position += drift * dt
	rotation += turn * dt
	scale = initial_scale * (1.0 + growth * progress)
	modulate.a = fade*(0.3+0.7*progress) if charging else fade*(1.0-smoothstep(0.45,1.0,progress))
	if loop_fps>0:modulate.a=fade*minf(1,(duration-age)*4)
	if age >= duration: queue_free()
