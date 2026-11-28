extends Node2D

const Layout=preload("res://scripts/yard_layout.gd")
const THICKNESS=26.0
const HEAD_HEIGHT=552.0
var game: Node
var leaf: AnimatableBody2D
var slide=0.0
var opened=false
var sealed=true

func box(host: PhysicsBody2D,rect: Rect2) -> void:
	var collider=CollisionShape2D.new()
	var shape=RectangleShape2D.new()
	shape.size=rect.size
	collider.shape=shape
	collider.position=rect.get_center()
	host.add_child(collider)

func _ready() -> void:
	z_index=3
	var span=Layout.LOADING_BRIDGE.size.x
	# The upper latch meets the tip of the raised deck.
	var housing=StaticBody2D.new()
	housing.collision_layer=17
	housing.collision_mask=0
	add_child(housing)
	box(housing,Rect2(0,-HEAD_HEIGHT,THICKNESS,HEAD_HEIGHT-span))
	leaf=AnimatableBody2D.new()
	leaf.sync_to_physics=false
	leaf.collision_layer=17
	leaf.collision_mask=0
	leaf.draw.connect(draw_leaf)
	add_child(leaf)
	box(leaf,Rect2(0,0,span,THICKNESS))
	set_fraction(0)

func set_fraction(value: float) -> void:
	slide=clampf(value,0,1)
	leaf.rotation=lerpf(-PI/2.0,0.0,smoothstep(0.0,1.0,slide))
	opened=slide>=1.0
	queue_redraw()

func set_open(value: bool) -> void:
	set_fraction(1.0 if value else 0.0)

func draw_leaf() -> void:
	var span=Layout.LOADING_BRIDGE.size.x
	var deck=game.world.art.platform_middle
	for bay in 5:
		var start=bay*span/5.0
		leaf.draw_texture_rect(deck,Rect2(start,0,span/5.0+0.5,THICKNESS),false,Color("abb7b9"))
	# The brass nosing stays on the walking edge as the whole span rotates.
	leaf.draw_texture_rect_region(game.world.art.crane_track,Rect2(0,0,span,4),Rect2(56,4,310,14),Color("e5c07d"))
	var hub=game.world.native.shuttle_tire_01
	leaf.draw_texture_rect(hub,Rect2(-17,-9,40,40),false,Color("cfb587"))
	leaf.draw_texture_rect(hub,Rect2(span-19,5,16,16),false,Color("cdb180"))

func _draw() -> void:
	if not leaf:return
	var span=Layout.LOADING_BRIDGE.size.x
	var metal=game.world.art.crane_stem
	var head=Vector2(12,-span-10)
	var base=Vector2(8,55)
	var knuckle=leaf.transform*Vector2(98,THICKNESS-4)
	var axis=knuckle-base
	# A ram beneath the walking surface retracts as the leaf seats on the far shoe.
	draw_set_transform(base,axis.angle()-PI/2)
	draw_texture_rect_region(metal,Rect2(-4,0,8,axis.length()),Rect2(23,30,15,38),Color("cad1cf"))
	draw_texture_rect_region(metal,Rect2(-9,0,18,69),Rect2(14,0,37,87),Color("aa9f82"))
	draw_set_transform(Vector2.ZERO)
	var hub=game.world.native.shuttle_tire_01
	for pin in [base,knuckle]:draw_texture_rect(hub,Rect2(pin-Vector2(8,8),Vector2(16,16)),false,Color("abb2ae"))
	var wall=game.world.native.shuttle_frame_01
	draw_texture_rect(wall,Rect2(0,-HEAD_HEIGHT,THICKNESS,HEAD_HEIGHT-span),false,Color("a1aeb4"))
	draw_texture_rect_region(game.world.art.crane_track,Rect2(-52,-HEAD_HEIGHT-3,124,14),Rect2(0,0,370,59),Color("aeb6b4"))
	draw_texture_rect_region(metal,Rect2(head-Vector2(18,6),Vector2(36,16)),Rect2(7,2,51,25),Color("b1a68c"))
	var lens=game.world.art.control_off if slide<0.01 else game.world.art.control_on
	draw_texture_rect_region(lens,Rect2(head+Vector2(-6,-16),Vector2(12,13)),Rect2(0,0,72,84),Color("c1c9c5"))
	draw_texture_rect_region(game.world.art.platform_right,Rect2(span-5,1,40,23),Rect2(190,0,66,110),Color("c3ad89"))
