extends Node2D

var game: Node
var platforms: Array = []
var external_decks: Array[Rect2]=[]
var props: Array = []
var textures: Dictionary = {}
var font: Font

func _ready() -> void:
	font = load("res://assets/fonts/NotoSansCJKsc-Regular.otf")
	for id in ["pillar","bench","clock","ticketOffice","boxshelf","steamEngine"]:
		textures[id] = load("res://assets/props/furni_trainStation_%s_01.png" % id)
	textures["console"] = load("res://assets/props/furni_shuttle_console_01.png")
	textures["meter"] = load("res://assets/props/furni_shuttle_metercabinet_01.png")

func build(data: Dictionary) -> void:
	for child in get_children():
		if child is StaticBody2D: child.queue_free()
	external_decks.clear()
	platforms = data.platforms.duplicate()
	props.clear()
	for rect in platforms:
		create_platform_body(rect)
	for x in range(420, int(data.width) - 300, 670):
		if floor_at(x): props.append({"id":["boxshelf","bench","meter","console"][int(x / 670) % 4],"pos":Vector2(x,660),"size":Vector2(175,175)})
	props.append({"id":"ticketOffice","pos":Vector2(270,660),"size":Vector2(260,260)})
	props.append({"id":"clock","pos":Vector2(data.relay.x-290,660),"size":Vector2(290,290)})
	if game.stage == 2: props.append({"id":"steamEngine","pos":Vector2(6200,660),"size":Vector2(380,380)})
	queue_redraw()

func create_platform_body(rect: Rect2) -> void:
	var body=StaticBody2D.new()
	body.position=rect.get_center()
	body.collision_layer=32 if rect.size.y<100 else 1
	if game.stage==0 and body.collision_layer==32:
		body.set_meta("behind_yard_train",true)
	body.collision_mask=0
	var shape=CollisionShape2D.new()
	var box=RectangleShape2D.new()
	box.size=rect.size
	shape.shape=box
	shape.one_way_collision=rect.size.y<100
	shape.one_way_collision_margin=8
	body.add_child(shape)
	add_child(body)

func register_existing_deck(rect: Rect2) -> void:
	if rect in platforms:return
	platforms.append(rect)
	external_decks.append(rect)
	queue_redraw()

func add_bridge(rect: Rect2) -> void:
	if rect in platforms:return
	platforms.append(rect)
	create_platform_body(rect)
	queue_redraw()

func floor_at(x: float) -> bool:
	for r in platforms:
		if r.position.y == 660 and x > r.position.x and x < r.end.x: return true
	return false

func _process(_dt: float) -> void:
	if game: queue_redraw()

