extends StaticBody2D

const WIDTH=38.0
const CLEARANCE=225.0
const COLUMN_TOP=-720.0
var game: Node
var circuit=""
var hp=150.0
var opened=true
var broken=false
var locked=false
var sealed=false
var slide=1.0
var safe_exit=false
var configured=false
var shutter: CollisionShape2D
var signal_total=0
var signal_progress=0
var signal_preview=-1
var signal_error=false

func _ready() -> void:
	collision_mask=0
	shutter=CollisionShape2D.new()
	shutter.shape=RectangleShape2D.new()
	add_child(shutter)
	if sealed:
		var housing=StaticBody2D.new()
		housing.collision_layer=17
		housing.collision_mask=0
		var mount=CollisionShape2D.new()
		var rect=RectangleShape2D.new()
		rect.size=Vector2(WIDTH,-COLUMN_TOP-CLEARANCE)
		mount.shape=rect
		mount.position.y=(COLUMN_TOP-CLEARANCE)*0.5
		housing.add_child(mount)
		add_child(housing)
	z_index=5
	fit_shutter()

func fit_shutter() -> void:
	var height=CLEARANCE*(1-slide)
	shutter.shape.size=Vector2(WIDTH,maxf(0.1,height))
	shutter.position.y=-CLEARANCE+height*0.5
	collision_layer=17 if height>1.0 and not safe_exit else 0

func set_open(value: bool) -> void:
	var next=value or broken
	if not configured:
		slide=1.0 if next else 0.0
		configured=true
	if opened and not next:
		safe_exit=is_instance_valid(game.player) and absf(game.player.position.x-position.x)<WIDTH/2+20 and absf(game.player.position.y-position.y)<CLEARANCE
	opened=next
	if opened:safe_exit=false
	fit_shutter()
	queue_redraw()

func _physics_process(dt: float) -> void:
	if not locked:queue_redraw()
	if game.mode!="play" or game.paused:return
	if not is_instance_valid(game.player):return
	if absf(game.player.position.x-position.x)>WIDTH/2+22 or absf(game.player.position.y-position.y)>CLEARANCE:
		safe_exit=false
	var goal=1.0 if opened or safe_exit else 0.0
	if slide!=goal:
		slide=move_toward(slide,goal,dt*1.45)
		fit_shutter()
		queue_redraw()

func hit(damage: float,_impulse: Vector2) -> void:
	if opened or broken or locked:return
	hp-=damage
	game.combat.fx("impact",position+Vector2(0,-100),Vector2(85,85),0.25,Color("b0d7e2"))
	if hp<=0:
		broken=true
		set_open(true)
		game.sfx("slam")
		game.combat.fx("smoke",position+Vector2(0,-100),Vector2(180,220),0.7,Color(0.6,0.7,0.8,0.65))
		game.toast("闸门已破坏 · 地面通路打开",2.5)

# The edge of a blast shutter crosses the path. Its lower lip is the
# collision boundary, including while it retracts into the overhead housing.
static func draw_profile(canvas: CanvasItem,g: Node,at: Vector2,fraction: float,full_column: bool) -> void:
	var shaft=g.world.art.crane_stem
	var trim=g.world.art.crane_track
	var hazard=g.world.art.gate_closed
	if full_column:
		canvas.draw_texture_rect(g.world.native.shuttle_frame_01,Rect2(at+Vector2(-WIDTH/2,COLUMN_TOP),Vector2(WIDTH,-COLUMN_TOP-CLEARANCE)),false,Color("aab6b8"))
	var head=at-Vector2(0,CLEARANCE)
	canvas.draw_texture_rect_region(trim,Rect2(head-Vector2(35,14),Vector2(70,17)),Rect2(24,7,255,65),Color("aab5b6"))
	var height=CLEARANCE*(1-fraction)
	if height>1.0:
		canvas.draw_texture_rect_region(shaft,Rect2(head-Vector2(WIDTH*0.5,0),Vector2(WIDTH,height)),Rect2(21,30,22,45),Color("c3cbcb"))
		# The narrow seams and the striped lower lip move with the shutter.
		var seam=height-34
		while seam>0:
			canvas.draw_texture_rect_region(trim,Rect2(head+Vector2(-WIDTH*0.5,seam),Vector2(WIDTH,4)),Rect2(20,4,170,21),Color("9ea7a9"))
			seam-=38
		var lip=minf(12.0,height)
		canvas.draw_texture_rect_region(hazard,Rect2(head+Vector2(-WIDTH*0.5,height-lip),Vector2(WIDTH,lip)),Rect2(33,362,105,32))
	canvas.draw_texture_rect_region(trim,Rect2(at+Vector2(-24,1),Vector2(48,6)),Rect2(37,2,190,25),Color("a79c87"))

func _draw() -> void:
	draw_profile(self,game,Vector2.ZERO,slide,sealed)
	if not is_instance_valid(game.player):return
	if signal_total>0:
		for i in signal_total:
			var on=not signal_error and (i<signal_progress or i==signal_preview)
			var lens=game.world.art.control_on if on else game.world.art.control_off
			draw_texture_rect_region(lens,Rect2(-45+i*25,-291,20,24),Rect2(0,0,72,84))
	var lens=game.world.art.control_on if opened else game.world.art.control_off
	draw_texture_rect_region(lens,Rect2(-9,-256,18,21),Rect2(0,0,72,84))
	if not opened and not locked and absf(game.player.position.x-position.x)<105:
		draw_string(game.font,Vector2(-42,-274),"受损闸门",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e8c29b"))
