extends Node2D

var game: Node
var bound: Dictionary
var tail: Sprite2D
var core: Sprite2D

func _ready() -> void:
	z_index=12
	tail=Sprite2D.new();tail.texture=load("res://assets/enemy_fx/laser_trail.png")
	tail.centered=false;tail.position=Vector2(-72,-5);tail.scale=Vector2(72,10)/tail.texture.get_size();tail.modulate=Color(0.82,0.36,1,0.65);add_child(tail)
	core=Sprite2D.new();core.texture=load("res://assets/enemy_fx/laser_round.png")
	core.scale=Vector2.ONE*46/core.texture.get_width();core.position.x=-5;add_child(core)
	var material_add=CanvasItemMaterial.new();material_add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	tail.material=material_add

func _process(_dt: float) -> void:
	if bound.is_empty() or bound.life<=0:queue_free();return
	if game.paused:return
	position=bound.pos
	rotation=bound.vel.angle()
