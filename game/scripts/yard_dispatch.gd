extends Node2D
const Layout=preload("res://scripts/yard_layout.gd")
const Stock=preload("res://scripts/yard_flatbed.gd")
const Railcar=preload("res://scripts/yard_railcar.gd")
const WEIGHT_START=Vector2(5300,660)
var game: Node
var mission: Node
var state: Dictionary
var stock: AnimatableBody2D
var car: AnimatableBody2D
var ballast: CharacterBody2D
var platform_group: Sprite2D
var ramp: AnimatableBody2D
var ramp_surface: CollisionShape2D
var work_lights: Array=[]
var control_faces: Node2D
var carried_lamp: Sprite2D
var signal_lamp: PointLight2D
var lamps: Array=[]
var leg=0
var phase=0.0
var pin_error=0.0
var glow_texture: GradientTexture2D
var yard_finished=false
var receiving=0.0
var marker_age=0.0
var weather_time=0.0
var rain_strength=0.32
var wind=0.17
var next_roll=19.0
var thunder_delay=-1.0
var lit_sky=0.0
var equipment: Node2D
var hull_flash=0.0
var stray_cooldown=0.0
var failed=false
var warning_until=0.0
var warning_side=1
var convoy_callsign=false
var storm_age=9.0
var storm_x=800.0
var storm_count=0
const STORM=preload("res://assets/yard/storm_channel.png")
var people=preload("res://assets/yard/passengers.png")

func _ready() -> void:
	state=mission.state
	if not state.has("shuttle_stop"):
		# Previously completed yards retain their onward route on migration.
		state.shuttle_stop=4 if state.get("yard_power",false) else 0
	state.merge({"shuttle_route":"","bridge_pin":false,"ballast_locked":false,"handlamp":0,"stock_brake":false,"stock_divert":false,"stock_clear":false},false)
	leg=clampi(int(state.shuttle_stop),0,4)
	state.merge({"hull":100,"hull_checkpoint":100,"optic_a":0,"optic_b":0,"line_lit":leg>=3,"repair_used":false,"pressure":0,"clamp_clear":leg>=4},false)
	if int(state.hull)<=0:state.hull=maxi(40,int(state.hull_checkpoint))
	glow_texture=GradientTexture2D.new()
	var grad=Gradient.new()
	grad.colors=PackedColorArray([Color(1,1,1,0.95),Color(1,1,1,0.30),Color(1,1,1,0)])
	grad.offsets=PackedFloat32Array([0.0,0.42,1.0])
	glow_texture.gradient=grad
	glow_texture.width=512
	glow_texture.height=512
	glow_texture.fill=GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from=Vector2(0.5,0.5)
	glow_texture.fill_to=Vector2(1,0.5)
	car=Railcar.new()
	car.yard=self
	car.game=game
	car.track_x=Layout.STOPS[leg]
	car.position=Vector2(car.track_x,Layout.rail_y(car.track_x,siding()))
	add_child(car)
	stock=Stock.new()
	stock.game=game
	stock.yard=self
	add_child(stock)
	equipment=preload("res://scripts/yard_equipment.gd").new()
	equipment.yard=self
	add_child(equipment)
	control_faces=Node2D.new()
	control_faces.z_index=6
	control_faces.draw.connect(draw_control_faces)
	add_child(control_faces)
	platform_group=Sprite2D.new()
	platform_group.texture=people
	platform_group.scale=Vector2.ONE*116.0/people.get_height()
	platform_group.offset=Vector2(0,-people.get_height()*0.5)
	platform_group.z_index=6
	add_child(platform_group)
	ramp=AnimatableBody2D.new()
	ramp.sync_to_physics=false
	ramp.collision_layer=32
	ramp.collision_mask=0
	ramp.z_index=5
	add_child(ramp)
	var plank=Sprite2D.new()
	plank.texture=game.world.art.platform_right
	plank.centered=false
	plank.scale=Vector2(179,16)/plank.texture.get_size()
	ramp.add_child(plank)
	ramp_surface=CollisionShape2D.new()
	var deck=RectangleShape2D.new()
	deck.size=Vector2(179,8)
	ramp_surface.shape=deck
	ramp_surface.position=Vector2(89.5,4)
	ramp_surface.one_way_collision=true
	ramp_surface.disabled=true
	ramp.add_child(ramp_surface)
	update_platform_life()
	for at in [Layout.MAINS-Vector2(0,164),Layout.CHARGER-Vector2(0,151),Layout.RECEIVER-Vector2(22,103)]:
		var task_light=local_light(at+Vector2(0,46),Color("ffd5a0"),0.72,0.15)
		add_child(task_light)
		work_lights.append(task_light)
	for x in [2380,3300,4800,5560,9580,10080,12520,13030]:
		var light=local_light(Vector2(x,186),Color("ffd59a"),1.52,0.9)
		light.shadow_enabled=true
		light.shadow_filter=PointLight2D.SHADOW_FILTER_PCF5
		light.shadow_filter_smooth=2.2
		light.shadow_item_cull_mask=2
		add_child(light)
		lamps.append(light)
	signal_lamp=local_light(Vector2.ZERO,Color("ffdb8e"),0.55,0.85)
	add_child(signal_lamp)
	carried_lamp=Sprite2D.new()
	carried_lamp.texture=game.world.art.control_on
	carried_lamp.region_enabled=true
	carried_lamp.region_rect=Rect2(0,0,72,84)
	carried_lamp.scale=Vector2(0.25,0.29)
	carried_lamp.z_index=12
	carried_lamp.visible=false
	add_child(carried_lamp)
	var occluder=LightOccluder2D.new()
	var poly=OccluderPolygon2D.new()
	poly.polygon=PackedVector2Array([Vector2(-107,-106),Vector2(107,-106),Vector2(107,0),Vector2(-107,0)])
	occluder.occluder=poly
	occluder.occluder_light_mask=2
	mission.hoist.add_child(occluder)
	if state.shuttle_route!="":
		restore_first_crossing()
		if leg==0: post_lookouts()
	if state.bridge_pin or state.ballast_locked or leg>=2: restore_middle_crossing()
	if siding() and not state.ballast_locked: spawn_ballast()
	if leg>=4:
		state.yard_power=true
	yard_finished=leg==4
	deploy_ambushes()

func local_light(at: Vector2,tint: Color,scale_factor: float,power: float) -> PointLight2D:
	var light=PointLight2D.new()
	light.texture=glow_texture
	light.texture_scale=scale_factor
	light.position=at
	light.color=tint
	light.energy=power
	return light

func spawn_ballast() -> void:
	if is_instance_valid(ballast): return
	ballast=load("res://scripts/tactic_prop.gd").new()
	ballast.game=game
	ballast.kind="crate"
	ballast.settings={"puzzle_weight":true,"yard_trolley":true}
	ballast.position=WEIGHT_START
	game.world.add_child(ballast)
	game.combat.props.append(ballast)

func deploy_ambushes() -> void:
	# Place crews before either the scout or the train arrives. Cleared nests stay empty.
	var nests=[[0,3860,414,"drone"],[0,4560,470,"rifle"],[1,6460,375,"drone"],[1,6800,490,"rifle"],[2,9040,388,"drone"],[2,9230,510,"rifle"],[3,11800,460,"rifle"],[3,12620,365,"drone"]]
	for nest in nests:
		var id=str(nest[1])
		if leg>nest[0] or id in state.get("cleared_crews",[]):continue
		var raider=game.spawn_enemy(nest[3],Vector2(nest[1],nest[2]))
		raider.escort_id=id
		raider.escort_leg=nest[0]

func hull_impact(amount: int,at: Vector2,aimed: bool) -> void:
	if failed or game.relay_on or state.shuttle_route=="":return
	if not aimed and stray_cooldown>0:return
	if not aimed:stray_cooldown=2.5
	var category="siege_hits" if aimed else "stray_hits"
	state[category]=int(state.get(category,0))+1
	state.hull=maxi(0,int(state.hull)-amount)
	hull_flash=0.75
	game.combat.native("common_building_hit_1",at,0.7 if aimed else 0.43)
	if state.hull==0:
		failed=true
		car.speed=0
		car.velocity_x=0
		car.stopped=true
		car.wheels.volume_db=-80
		game.mode="dead"
		game.hud.show_menu("dead")
	game.write_save()

func traffic_limit(destination: float) -> float:
	var stop=destination
	var nose=Railcar.WIDTH*0.5+14.0
	if not siding() and car.track_x<3030 and mission.hoist.position.y>660-Railcar.HEIGHT-8:
		stop=minf(stop,3030.0-mission.hoist.width*0.5-nose)
	if not state.stock_clear and car.track_x<stock.track_x and stock.position.y>660-Railcar.HEIGHT-12:
		stop=minf(stop,stock.track_x-Stock.DECK_WIDTH*0.5-nose)
	if car.track_x<equipment.CHOCK_X and equipment.raised>0.035:
		stop=minf(stop,equipment.CHOCK_X-26-nose)
	return maxf(car.track_x,stop)

func post_lookouts() -> void:
	if "lookout" in state.get("cleared_yard",[]):return
	var sentry=game.spawn_enemy("hound",Vector2(4650,660)) if siding() else game.spawn_enemy("rifle",Vector2(4650,470))
	sentry.yard_spawn_key="lookout"

func restore_first_crossing() -> void:
	if not siding(): game.world.add_bridge(Rect2(3440,660,200,150))

func restore_middle_crossing() -> void:
	game.world.add_bridge(Layout.BRIDGE_SPAN)

func siding() -> bool: return state.get("shuttle_route","")=="siding"

func can_depart() -> bool:
	match leg:
		0: return state.shuttle_route!=""
		1: return state.ballast_locked if siding() else state.bridge_pin
		2: return int(state.handlamp)==2 and state.line_lit
		3: return state.stock_clear
	return false

func near(at: Vector2) -> bool:
	return absf(game.player.position.x-at.x)<96 and absf(game.player.position.y-at.y)<72

func sign_key() -> String:
	if state.line_lit and not state.stock_clear:
		if not state.stock_brake and near(Vector2(stock.track_x+Stock.BRAKE_X,660)):return "货车手闸"
		if not state.stock_divert and near(Vector2(10630,500)):return "避让线道岔"
	if leg==4 and not game.relay_on and receiving<=0 and near(Vector2(13205,660)): return "接应踏板"
	if state.shuttle_route=="":
		if near(Layout.STRAIGHT_SIGNAL): return "直行信号"
		if near(Layout.SIDING_SIGNAL): return "道岔扳手"
	if state.shuttle_route=="straight" and not state.bridge_pin and near(Layout.BRIDGE_HANDLE): return "落销柄"
	if leg==2 and int(state.handlamp)==0 and absf(game.player.position.x-car.to_global(car.LAMP_MOUNT).x)<100 and game.player.position.y>=car.position.y-car.HEIGHT-20 and game.player.position.y<686: return "列尾手灯"
	if leg>=1 and int(state.handlamp)==1 and near(Layout.LAMP_SOCKET): return "进站灯座"
	return ""

func interact() -> bool:
	if equipment.interact():return true
	var action=sign_key()
	if action=="": return false
	match action:
		"货车手闸":
			state.stock_brake=true
			game.sfx("yard_brake")
		"避让线道岔":
			state.stock_divert=true
		"接应踏板":
			receiving=0.01
		"直行信号","道岔扳手":
			var straight=action=="直行信号"
			if not game.industry.state.solved: return true
			if (straight and (mission.hoist.mode!="high" or mission.hoist.position.y>429)) or (not straight and (mission.hoist.mode=="high" or mission.hoist.position.y<595)):
				pin_error=0.8
				marker_age=1.4
				game.sfx("switch")
				return true
			state.shuttle_route="straight" if straight else "siding"
			restore_first_crossing()
			post_lookouts()
			if siding(): spawn_ballast()
			mission.say("yard_siding" if siding() else "yard_straight")
		"落销柄":
			if not aligned():
				pin_error=0.65
				game.sfx("switch")
				return true
			state.bridge_pin=true
			restore_middle_crossing()
			mission.say("yard_pin")
		"列尾手灯":
			state.handlamp=1
			mission.say("yard_lamp")
		"进站灯座":
			state.handlamp=2
			mission.say("yard_home")
	game.stats.interactions+=1
	game.sfx("relay")
	game.write_save()
	return true

func aligned() -> bool: return bridge_lift()<0.16

func bridge_lift() -> float:
	if state.bridge_pin or state.ballast_locked: return 0.0
	return smoothstep(0.12,0.92,0.5+0.5*sin(phase*1.37))

func arrive() -> void:
	leg=mini(4,leg+1)
	state.shuttle_stop=leg
	state.hull_checkpoint=maxi(40,int(state.hull))
	if leg==1: mission.say("yard_crossing")
	if leg==2: mission.say("yard_dark_stop")
	if leg==3:mission.say("yard_passing")
	if leg==4:
		state.yard_power=true
		yard_finished=true
		mission.say("yard_arrival")
	# Retry from a safe point on the trackside walkway; preserve the selected turnout.
	game.checkpoint=Vector2(Layout.STOPS[leg]-230,660)
	game.sfx("yard_brake")
	game.write_save()

func _physics_process(dt: float) -> void:
	if game.paused or game.mode!="play": return
	phase+=dt
	hull_flash=maxf(0,hull_flash-dt)
	stray_cooldown=maxf(0,stray_cooldown-dt)
	marker_age=maxf(0,marker_age-dt)
	if receiving>0 and not game.relay_on:
		receiving+=dt
		if receiving>=2.6:
			game.relay_on=true
			state.medical_route=true
			game.player.hp=game.player.max_hp
			game.player.resonance=minf(100,game.player.resonance+17.5)
			game.sfx("yard_bell")
			mission.say("yard_received")
			game.write_save()
			if game.yard_trial:game.hud.show_menu("shuttle_done");game.paused=true
	pin_error=move_toward(pin_error,0,dt)
	if is_instance_valid(ballast) and not state.ballast_locked and absf(ballast.position.x-Layout.WEIGHT_BED.x)<48:
		state.ballast_locked=true
		ballast.set_physics_process(false)
		restore_middle_crossing()
		game.sfx("yard_brake")
		mission.say("yard_weight")
		game.write_save()
	weather_time+=dt
	storm_age+=dt
	if weather_time>=next_roll:
		start_storm()
	lit_sky=storm_light()
	if thunder_delay>=0:
		thunder_delay-=dt
		if thunder_delay<0:game.sfx("yard_thunder")
	var exposure=smoothstep(3300,4700,game.player.position.x)*(1.0-smoothstep(8500,9600,game.player.position.x))
	var squall=0.5+0.5*sin(weather_time*0.103+sin(weather_time*0.037))
	rain_strength=lerpf(rain_strength,0.25+0.45*exposure+0.26*squall,1-exp(-dt*0.32))
	wind=0.10+0.26*exposure+0.13*squall
	for light in lamps:
		var is_near=absf(light.position.x-game.camera_x-720)<1040
		light.enabled=is_near
		light.energy=0.65+0.42*rain_strength if light.position.x<6000 or state.handlamp==2 else 0.12
	signal_lamp.enabled=int(state.handlamp)>0
	signal_lamp.position=game.player.position+Vector2(game.player.facing*20,-53) if int(state.handlamp)==1 else Layout.LAMP_SOCKET-Vector2(0,75)
	for i in work_lights.size():
		var work=work_lights[i]
		work.enabled=game.camera_x<1520
		var chosen=i==(2 if state.fuse else (1 if state.selector==1 else 0))
		work.energy=lerpf(work.energy,1.18 if chosen and not state.inserted else 0.16,1-exp(-dt*4))
	control_faces.queue_redraw()
	update_platform_life()
	carried_lamp.visible=int(state.handlamp)==1
	carried_lamp.position=game.player.position+Vector2(game.player.facing*31,-56)
	queue_redraw()

func start_storm() -> void:
	storm_count+=1
	storm_age=0.0
	storm_x=game.camera_x+(930.0 if storm_count%2==1 else 480.0)+100.0*sin(storm_count*2.7)
	thunder_delay=1.8+0.65*(1.0+sin(storm_count*2.1))
	next_roll=weather_time+46.0+11.0*sin(storm_count*1.9)

func storm_light() -> float:
	if storm_age>1.1:return 0.0
	if game.reduce_motion:return 0.12*sin(PI*storm_age/1.1)
	return smoothstep(0.0,0.065,storm_age)*exp(-maxf(0,storm_age-0.065)*5.7)

func track_y(x: float, branch: bool) -> float:
	return Layout.rail_y(x,branch)

func rail_span(x1: float,x2: float,branch: bool) -> void:
	var x=x1+maxf(0,floor((game.camera_x-90-x1)/64.0))*64.0
	var end=minf(x2,game.camera_x+1530)
	while x<end:
		var nx=minf(x+64,x2)
		var a=Vector2(x,track_y(x,branch))
		var b=Vector2(nx,track_y(nx,branch))
		draw_set_transform(a,(b-a).angle())
		draw_texture_rect_region(game.world.art.crane_track,Rect2(0,0,a.distance_to(b)+1,11),Rect2(0,0,128,28),Color("88949b"))
		draw_set_transform(a)
		if branch and a.y<639 and int((x-x1)/64)%4==0:
			draw_texture_rect(game.world.native.trainStation_pillar_01,Rect2(-12,8,32,661-a.y),false,Color("78858b"))
		x=nx
	draw_set_transform(Vector2.ZERO)

func draw_device(at: Vector2, art: String, label: String, ready: bool, done: bool) -> void:
	if absf(at.x-game.camera_x-720)>820:return
	var tex=game.world.native[art]
	var size=tex.get_size()*70.0/tex.get_height()
	control_faces.draw_texture_rect(tex,Rect2(at-Vector2(size.x/2,size.y),size),false,Color("c6cecc"))
	if at in [Layout.STRAIGHT_SIGNAL,Layout.SIDING_SIGNAL,Layout.BRIDGE_HANDLE,Vector2(10630,500)]:
		var pivot=at-Vector2(0,35)
		control_faces.draw_set_transform(pivot,0.72 if done else -0.72)
		control_faces.draw_texture_rect_region(game.world.art.crane_stem,Rect2(-4,-25,8,26),Rect2(0,0,13,75),Color("d9b286"))
		control_faces.draw_texture_rect(game.world.native.shuttle_tire_01,Rect2(-7,-7,14,14),false,Color("a3a8a6"))
		control_faces.draw_set_transform(Vector2.ZERO)
	preload("res://scripts/yard_signal.gd").draw_face(control_faces,game,at-Vector2(0,77),ready,done)
	if label!="":
		var pos=at-Vector2(68,102)
		control_faces.draw_string_outline(game.font,pos,label,HORIZONTAL_ALIGNMENT_CENTER,136,16,3,Color("172229"))
		control_faces.draw_string(game.font,pos,label,HORIZONTAL_ALIGNMENT_CENTER,136,16,Color("d1d8d4"))

func draw_control_faces() -> void:
	if game.mode not in ["play","dead"] or not is_instance_valid(mission.hoist) or not is_instance_valid(stock):return
	var pending=state.shuttle_route==""
	var up=mission.hoist.mode=="high" and mission.hoist.position.y<429
	var down=mission.hoist.mode!="high" and mission.hoist.position.y>595
	var indicator=preload("res://scripts/yard_signal.gd")
	var desk="shuttle_console_01"
	if game.camera_x<1510:
		for i in 2:
			var mount=work_lights[i].position-Vector2(0,44)
			var cord_top=Vector2(mount.x,263)
			control_faces.draw_texture_rect_region(game.world.art.crane_stem,Rect2(cord_top,Vector2(3,mount.y-36-cord_top.y)),Rect2(4,0,6,85),Color("747d7e"))
			furniture_on(control_faces,"BSsafehouse_ceilingLamp_02",mount,38,Color("b9b3a4"))
		furniture_on(control_faces,"observation_searchLight_01",Layout.RECEIVER+Vector2(-62,0),91,Color("a09d8a"))
	if game.camera_x<3900:
		draw_device(Layout.STRAIGHT_SIGNAL,"shuttle_dashboard_01","正线",pending and up,state.shuttle_route=="straight")
		draw_device(Layout.SIDING_SIGNAL,desk,"有盖侧线",pending and down,siding())
		indicator.draw_face(control_faces,game,Vector2(2620,580),pending and mission.hoist.mode!="released",not pending)
	if not pending and not siding():
		draw_device(Layout.BRIDGE_HANDLE,"shuttle_dashboard_01","桥面锁销",not state.bridge_pin and aligned(),state.bridge_pin)
	elif siding() and absf(Layout.WEIGHT_BED.x-game.camera_x-720)<820:
		indicator.draw_face(control_faces,game,Layout.WEIGHT_BED-Vector2(0,27),not state.ballast_locked,state.ballast_locked)
		if is_instance_valid(ballast) and not state.ballast_locked:
			indicator.draw_face(control_faces,game,ballast.position+Vector2(0,-55),true)
	draw_device(Layout.LAMP_SOCKET,desk,"进站灯",state.handlamp==1,state.handlamp==2)
	if game.camera_x>8500 and game.camera_x<11600:
		draw_device(Vector2(10630,500),"shuttle_dashboard_01","避让线",state.handlamp==2 and not state.stock_divert,state.stock_divert)
		var brake=stock.to_global(Vector2(Stock.BRAKE_X,-Stock.DECK_HEIGHT-27))
		indicator.draw_face(control_faces,game,brake,state.handlamp==2 and not state.stock_brake,state.stock_brake)
	if leg==2 and state.handlamp==0:
		var handle=car.to_global(car.LAMP_MOUNT)
		indicator.draw_face(control_faces,game,handle,true)
	if absf(Layout.LAMP_SOCKET.x-game.camera_x-720)<820:
		var pocket=Layout.LAMP_SOCKET+Vector2(19,-40)
		control_faces.draw_texture_rect_region(game.world.art.control_on,Rect2(pocket-Vector2(11,14),Vector2(22,28)),Rect2(0,0,72,84),Color.WHITE if state.handlamp==2 else Color("635d4d"))
	if leg==4:
		draw_device(Vector2(13205,660),desk,"接应踏板",not game.relay_on and receiving<=0,game.relay_on)

		if game.relay_on and not game.yard_trial:
			draw_device(Vector2(game.level.end,660),"trainStation_brand_01","换乘月台 →",true,false)
	var action=sign_key()
	if action!="":
		var mounts={"货车手闸":stock.to_global(Vector2(Stock.BRAKE_X,-Stock.DECK_HEIGHT-27)),"避让线道岔":Vector2(10630,500),"接应踏板":Vector2(13205,660),"直行信号":Layout.STRAIGHT_SIGNAL,"道岔扳手":Layout.SIDING_SIGNAL,"落销柄":Layout.BRIDGE_HANDLE,"列尾手灯":car.to_global(car.LAMP_MOUNT),"进站灯座":Layout.LAMP_SOCKET}
		var point: Vector2=mounts[action]-Vector2(0,45 if action in ["列尾手灯","货车手闸"] else 126)
		var message="F" if action not in ["列尾手灯","货车手闸"] else "F · "+action
		control_faces.draw_string_outline(game.font,point-Vector2(64,0),message,HORIZONTAL_ALIGNMENT_CENTER,128,17,4,Color("172229"))
		control_faces.draw_string(game.font,point-Vector2(64,0),message,HORIZONTAL_ALIGNMENT_CENTER,128,17,Color("f3deb8"))

func furniture_on(canvas: CanvasItem,id: String,at: Vector2,h: float,tint: Color) -> void:
	var texture: Texture2D=game.world.native[id]
	var size=texture.get_size()*h/texture.get_height()
	canvas.draw_texture_rect(texture,Rect2(at-Vector2(size.x/2,size.y),size),false,tint)

func _draw() -> void:
	if not is_instance_valid(car) or game.mode not in ["play","dead"]: return
	draw_station_life()
	var mid_ready=state.bridge_pin or state.ballast_locked
	rail_span(1580,5780,false)
	rail_span(6005,13400,false)
	rail_span(11550,12590,true)
	draw_refuge()
	if mid_ready: rail_span(5780,6005,false)
	rail_span(2350,4320,true)
	rail_span(4440,6540,true)
	rail_span(6950,8380,true)
	for span in Layout.CANOPIES.slice(2):
		if span.y<game.camera_x-100 or span.x>game.camera_x+1500: continue
		for x in range(int(span.x),int(span.y),132):
			draw_texture_rect(game.world.native.elite_ceiling_01,Rect2(x,146,134,22),false,Color("677880"))
		for x in [span.x+35,span.y-35]:
			furniture("trainStation_pillar_01" if span.x>12000 else "shuttle_frame_01",Vector2(x,660),502,Color("6e7a81"))
	for light in lamps:
		if light.enabled: furniture("BSsafehouse_ceilingLamp_01",light.position,24,Color("fff1cb"))
	if game.camera_x<6050 and game.camera_x>3650:
		if siding():
			draw_texture_rect(game.world.art.crane_track,Rect2(5560,651,145,9),false,Color("dfb77b"))
		draw_set_transform(Vector2(5780,660),-bridge_lift()*0.52)
		draw_texture_rect(game.world.art.platform_middle,Rect2(0,0,225,33),false,Color("a0afb2"))
		draw_set_transform(Vector2.ZERO)
	if state.ballast_locked and not is_instance_valid(ballast):
		furniture("warehouse_trolley_01",Layout.WEIGHT_BED,68)
	if game.player.position.x>1890 and game.player.position.x<3550:
		var tip=Vector2(2580,657)
		var tilt=-0.25 if siding() or (state.shuttle_route=="" and mission.hoist.position.y>590) else 0.0
		if marker_age>0:
			draw_texture_rect(glow_texture,Rect2(mission.hoist.position-Vector2(174,144),Vector2(348,155)),false,Color(0.95,0.61,0.24,0.14*(0.5+0.5*sin(marker_age*9))))
		draw_set_transform(tip,tilt)
		draw_texture_rect(game.world.art.crane_stem,Rect2(0,-4,95,9),false,Color("e7c28b"))
		draw_set_transform(Vector2.ZERO)
	# A soft ground shadow tracks the load height and falls away from the lamp.
	if game.camera_x<3340:
		var gap=660-mission.hoist.position.y
		var shadow=game.combat.NativeFX.texture_for("shadow")
		draw_texture_rect(shadow,Rect2(2901-gap*0.15,651,255+gap*0.6,19),false,Color(0.06,0.08,0.12,0.55-gap*0.001))

func furniture(id: String, at: Vector2, h: float, tint=Color.WHITE) -> void:
	if absf(at.x-game.camera_x-720)>1000: return
	furniture_on(self,id,at,h,tint)

func lamp(at: Vector2,lit: bool) -> void:
	var texture=game.world.art.control_on if lit else game.world.art.control_off
	draw_texture_rect_region(texture,Rect2(at-Vector2(12,15),Vector2(24,28)),Rect2(0,0,72,84))

func update_platform_life() -> void:
	platform_group.visible=state.shuttle_route=="" or (leg==4 and (receiving>1.0 or game.relay_on))
	platform_group.position=Vector2(13292 if leg==4 else 2432,660)
	ramp.visible=leg==4 and (receiving>0 or game.relay_on)
	var lowered=leg==4 and (receiving>=1.7 or game.relay_on)
	if ramp_surface.disabled==lowered:ramp_surface.set_deferred("disabled",not lowered)
	if not ramp.visible:return
	var sill=car.to_global(car.DOOR_SILL)
	var angle=asin(clampf((660.0-sill.y)/179.0,-0.8,0.8))
	var deploy=1.0 if game.relay_on else smoothstep(0.0,1.7,receiving)
	ramp.transform=Transform2D(lerpf(-1.46,angle,deploy),sill)

func draw_station_life() -> void:
	for p in [[4780,"trainStation_clock_01",155],[4880,"trainStation_bench_01",54],[7540,"trainStation_scheduleDisplay_01",152],[12500,"trainStation_ticketOffice_01",181],[12800,"trainStation_bench_01",54]]:
		furniture(p[1],Vector2(p[0],660),p[2],Color("8d9da0"))

func draw_refuge() -> void:
	if game.camera_x<8500 or game.camera_x>11500:return
	furniture("observation_machine1_01",Vector2(10095,411),72,Color("b1a794"))
	var winch=Vector2(10108,395)
	var hitch=stock.to_global(Stock.HITCH)
	var length=winch.distance_to(hitch)
	draw_set_transform(winch,(hitch-winch).angle())
	draw_texture_rect_region(game.world.art.crane_stem,Rect2(0,0,length,4),Rect2(0,0,8,64),Color("83908b"))
	draw_set_transform(Vector2.ZERO)
	for n in range(10060,10630,30):
		var a=Vector2(n,Stock.height_at(n))
		var b=Vector2(n+30,Stock.height_at(n+30))
		draw_set_transform(a,(b-a).angle())
		draw_texture_rect_region(game.world.art.crane_track,Rect2(0,0,a.distance_to(b)+1,14),Rect2(12,2,130,26),Color("adb7b7"))
		draw_set_transform(a)
		if n%150==10:draw_texture_rect(game.world.native.trainStation_pillar_01,Rect2(-11,10,29,661-a.y),false,Color("818e97"))
	draw_set_transform(Vector2.ZERO)
	lamp(Vector2(10630,633),state.stock_clear)
	if state.handlamp==2 and not state.stock_brake:
		draw_string(game.font,Vector2(stock.track_x+Stock.BRAKE_X-65,548),"货车手闸",HORIZONTAL_ALIGNMENT_CENTER,142,16,Color("dbc9a9"))
