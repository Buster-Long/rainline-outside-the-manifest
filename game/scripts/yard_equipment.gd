extends Node2D

const MIRROR_A=Vector2(8380,514)
const MIRROR_B=Vector2(8770,660)
const RECEIVER=Vector2(9150,510)
const SERVICE=Vector2(9150,660)
const CHARGE=Vector2(11480,660)
const BLEED=Vector2(11635,660)
const CHOCK_X=11700.0
const SIGNAL=preload("res://scripts/yard_signal.gd")
var yard: Node2D
var chock: AnimatableBody2D
var raised=1.0
var pressure_display=0.0
var state: Dictionary
var game: Node

func _ready() -> void:
	state=yard.state
	game=yard.game
	z_index=6
	raised=0.0 if state.clamp_clear else 1.0
	pressure_display=float(state.pressure)
	chock=AnimatableBody2D.new()
	chock.sync_to_physics=false
	chock.collision_layer=17
	chock.collision_mask=0
	var shape=CollisionShape2D.new()
	var block=RectangleShape2D.new()
	block.size=Vector2(52,59)
	shape.shape=block
	shape.position=Vector2(0,-29.5)
	chock.add_child(shape)
	add_child(chock)
	chock.position=Vector2(CHOCK_X,660+62*(1.0-raised))

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused:return
	pressure_display=move_toward(pressure_display,float(state.pressure),dt*6)
	raised=move_toward(raised,0.0 if state.clamp_clear else 1.0,dt*0.8)
	chock.position.y=660+62*(1.0-raised)
	queue_redraw()

func available(at: Vector2) -> bool:
	return absf(game.player.position.x-at.x)<65 and absf(game.player.position.y-at.y)<65

func interact() -> bool:
	if int(state.handlamp)==2 and not state.line_lit and (available(MIRROR_A) or available(MIRROR_B)):
		var key="optic_a" if available(MIRROR_A) else "optic_b"
		state[key]=(int(state[key])+1)%3
		if state.optic_a==1:
			if state.optic_b==2:
				state.line_lit=true
				game.sfx("yard_bell")
				yard.mission.say("yard_signal_clear")
			elif state.optic_b==1 and not state.repair_used:
				state.repair_used=true
				var restored=mini(18,100-int(state.hull))
				state.hull+=restored
				game.floating(SERVICE-Vector2(0,88),"车体 +%d" % restored if restored>0 else "车体完好",Color("9be3be"))
				yard.mission.say("yard_repair")
		record_operation()
		return true
	if state.line_lit and not state.clamp_clear and (available(CHARGE) or available(BLEED)):
		var delta=3 if available(CHARGE) else -2
		state.pressure=clampi(int(state.pressure)+delta,0,6)
		if state.pressure==4:
			state.clamp_clear=true
			game.sfx("yard_brake")
			yard.mission.say("yard_clamp")
		record_operation()
		return true
	return false

func record_operation() -> void:
	game.stats.interactions+=1
	game.sfx("switch")
	game.write_save()

func beam(a: Vector2,b: Vector2,tint: Color) -> void:
	var distance=a.distance_to(b)
	draw_set_transform(a,(b-a).angle())
	var glow=yard.glow_texture
	draw_texture_rect(glow,Rect2(-8,-11,distance+15,22),false,Color(tint,0.42))
	draw_line(Vector2.ZERO,Vector2(distance,0),Color(tint,0.64),1.8,true)
	draw_set_transform(Vector2.ZERO)

func lettering(at: Vector2,label: String,tint: Color=Color("d5e1da")) -> void:
	draw_string_outline(game.font,at-Vector2(73,0),label,HORIZONTAL_ALIGNMENT_CENTER,146,16,4,Color("18252c"))
	draw_string(game.font,at-Vector2(73,0),label,HORIZONTAL_ALIGNMENT_CENTER,146,16,tint)

func lamp_head(at: Vector2,aim: Vector2,ready: bool,done: bool) -> void:
	var texture=game.world.native.observation_searchLight_01
	var factor=92.0/texture.get_height()
	var width=texture.get_width()*factor
	var foot=Rect2(at-Vector2(width*0.5,92),Vector2(width,92))
	var hinge=foot.position+Vector2(width*0.53,21)
	var split=284.0
	var legs=Rect2(0,split,texture.get_width(),texture.get_height()-split)
	draw_texture_rect_region(texture,Rect2(foot.position+Vector2(0,split*factor),legs.size*factor),legs,Color("c0c3b4"))
	draw_set_transform(hinge,(aim-hinge).angle())
	var head=Rect2(0,0,texture.get_width(),split)
	draw_texture_rect_region(texture,Rect2(foot.position-hinge,head.size*factor),head,Color("d0c8ad"))
	if ready or done:
		var lens=yard.glow_texture
		draw_texture_rect(lens,Rect2(-1,-16,28,28),false,Color(0.99,0.80,0.46,0.89))
	draw_set_transform(Vector2.ZERO)
	if ready and available(at):lettering(at-Vector2(0,112),"F　转灯")

func draw_optics() -> void:
	var a=MIRROR_A+Vector2(9,-73)
	var b=MIRROR_B+Vector2(9,-73)
	var home=RECEIVER-Vector2(0,55)
	var shop=SERVICE-Vector2(0,55)
	var first=[b-Vector2(0,170),b,b+Vector2(-18,65)][int(state.optic_a)]
	var second=[home+Vector2(0,-110),shop,home][int(state.optic_b)]
	var active=int(state.handlamp)==2
	var live=active and state.optic_a==1
	var gold=Color("ffca79")
	if active:
		beam(yard.Layout.LAMP_SOCKET-Vector2(0,74),a,gold)
		beam(a,first,gold)
		if live:beam(b,second,Color("94d9ca") if state.line_lit else gold)
	lamp_head(MIRROR_A,first,active and not state.line_lit,state.line_lit)
	lamp_head(MIRROR_B,second,live and not state.line_lit,state.line_lit)
	yard.furniture_on(self,"shuttle_dashboard_01",RECEIVER,58,Color("bac6c3"))
	yard.furniture_on(self,"Airship_faxmachine_01",SERVICE,55,Color("aebeb8"))
	SIGNAL.draw_face(self,game,home,live and not state.line_lit,state.line_lit)
	SIGNAL.draw_face(self,game,shop,live and not state.repair_used,state.repair_used)
	lettering(home-Vector2(0,18),"行车信号")
	lettering(shop-Vector2(0,18),"检修班")

func draw_brake() -> void:
	var tint=Color("b4b6aa")
	yard.furniture_on(self,"observation_machine2_01",CHARGE,76,tint)
	yard.furniture_on(self,"shuttle_console_01",BLEED,65,tint)
	var middle=Vector2((CHARGE.x+BLEED.x)*0.5,660)
	yard.furniture_on(self,"shuttle_metercabinet_01",middle,128,Color("b7b9a9"))
	var gauge=middle-Vector2(0,82)
	var pipe=game.world.art.crane_stem
	draw_texture_rect_region(pipe,Rect2(CHARGE.x,644,CHOCK_X-CHARGE.x,5),Rect2(0,0,9,60),Color("af9b78"))
	draw_rect(Rect2(gauge-Vector2(40,10),Vector2(80,22)),Color("253139"))
	for i in 7:
		var point=gauge+Vector2((i-3)*11,0)
		var color=Color("89e3c3") if i==4 else Color("f2ca88") if i<=pressure_display else Color("66727a")
		draw_rect(Rect2(point-Vector2(4,6),Vector2(8,12)),color)
		if i==4:draw_line(point+Vector2(-5,-12),point+Vector2(5,-12),Color("89e3c3"),3)
	var pointer=gauge+Vector2((pressure_display-3)*11,13)
	draw_line(pointer,pointer-Vector2(0,7),Color.WHITE,3)
	lettering(middle-Vector2(0,142),"止轮器　释放压力")
	lettering(CHARGE-Vector2(0,84),"充压 +3")
	lettering(BLEED-Vector2(0,76),"泄压 −2")
	for port in [CHARGE,BLEED]:
		if available(port) and state.line_lit and not state.clamp_clear:lettering(port-Vector2(0,108),"F")
	var rise=59.0*raised
	if rise>0.1:
		draw_texture_rect_region(game.world.art.suspended_load,Rect2(CHOCK_X-26,660-rise,52,rise),Rect2(0,0,68,game.world.art.suspended_load.get_height()*raised),Color("d0b792"))
	draw_texture_rect_region(game.world.art.crane_track,Rect2(CHOCK_X-43,658,86,8),Rect2(0,0,130,25),Color("c2a476"))
	SIGNAL.draw_face(self,game,Vector2(CHOCK_X-34,645),state.line_lit and not state.clamp_clear,state.clamp_clear)

func _draw() -> void:
	if game.mode not in ["play","dead"]:return
	if game.camera_x<9300 and game.camera_x+1440>8240:draw_optics()
	if game.camera_x<11850 and game.camera_x+1440>11230:draw_brake()
