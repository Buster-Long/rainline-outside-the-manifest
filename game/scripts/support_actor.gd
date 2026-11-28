extends Node2D

const Visual=preload("res://scripts/actor_visual.gd")
var game: Node
var role="amiya"
var facing=1.0
var visual: AnimatedSprite2D
var age=0.0
var lifetime=1.7
var dead=false

func _ready() -> void:
	visual=Visual.new();add_child(visual);visual.configure(role)
	visual.play("deploy")
	z_index=8

func _process(dt: float) -> void:
	if game.mode!="play" or game.paused:return
	age+=dt
	var clip="deploy" if age<0.16 else "attack" if role in ["kaltsit","exusiai"] else "tactical"
	visual.pose(clip,facing)
	modulate.a=minf(1,age*12)*minf(1,(lifetime-age)*5)
	if age>lifetime:queue_free()
