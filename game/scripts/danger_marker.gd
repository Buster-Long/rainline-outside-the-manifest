extends Sprite2D

var game: Node
var duration=1.0
var age=0.0
var radius=100.0
var owner_attack: Node2D

func _ready() -> void:
	texture=load("res://assets/enemy_fx/warning_ring.png")
	scale=Vector2(radius*2,48)/texture.get_size()
	position.y-=4
	z_index=10
	modulate=Color(1,0.45,0.18,0.9)
	var add=CanvasItemMaterial.new();add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;material=add

func _process(dt: float) -> void:
	if game.paused or game.hitstop>0 or game.mode!="play":return
	if is_instance_valid(owner_attack) and "stun" in owner_attack and (owner_attack.stun>0 or owner_attack.dead):queue_free();return
	age+=dt
	modulate.a=0.5+0.5*minf(1,age/duration)
	if age>=duration:queue_free()
