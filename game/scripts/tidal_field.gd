extends Sprite2D

var game: Node
var field: Dictionary
var elapsed=0.0
var pulse_wait=0.0
var wave=0
var empowered=false

func _ready() -> void:
	texture=load("res://assets/combat_fx/waterflow.png")
	empowered=field.radius>300
	position=field.pos+Vector2(0,-24 if empowered else -20)
	scale=Vector2(field.radius*2,94 if empowered else 72)/texture.get_size()
	var mat=ShaderMaterial.new()
	mat.shader=load("res://scripts/tidal_field.gdshader")
	material=mat
	material.set_shader_parameter("empowered",1.0 if empowered else 0.0)
	z_index=5
	emit_wave()

func emit_wave() -> void:
	# The outer roots show the real field extent, with staggered interior curls.
	var offsets=[-0.92,-0.55,-0.18,0.18,0.55,0.92] if empowered else [-0.90,-0.30,0.30,0.90]
	var period=0.72 if empowered else 0.78
	for i in offsets.size():
		var at=field.pos+Vector2(float(offsets[i])*field.radius,0)
		var height=(224.0 if empowered else 177.0)*(0.95+0.05*cos(float(i+wave)))
		# Only the opening is synchronized. Continuous roots must not all retract together.
		var delay=float(i%2)*0.055 if wave==0 else float(i)*period/float(offsets.size())
		var tendril=game.combat.tendril(at,height,-1.0 if offsets[i]>0 else 1.0,0.8 if empowered else 0.78,1.25 if empowered else 1.05,delay)
		tendril.field_owned=true
		tendril.source_field=field
	wave+=1
	pulse_wait=period

func _process(dt: float) -> void:
	if not is_instance_valid(game) or field.life<=0:
		queue_free()
		return
	if game.paused or game.mode!="play":return
	elapsed+=dt
	pulse_wait-=dt
	if pulse_wait<=0 and field.life>0.35:emit_wave()
	material.set_shader_parameter("flow_time",elapsed)
	modulate.a=minf(elapsed*6,1.0)*minf(field.life*3,1.0)
