extends Node2D

const Lift=preload("res://scripts/cargo_lift.gd")
const Yard=preload("res://scripts/yard_layout.gd")
const Gate=preload("res://scripts/power_gate.gd")
const LIVE=Color("91dbcf")
const STEAM=Color("e0b17c")
var game: Node
var state: Dictionary={}
var stations: Array=[]
var wires: Array=[]
var traps: Array=[]
var gate: Node2D
var stable=0.0
var drawer=0.0
var bridge_out=0.0
var carried_cell: Sprite2D
var gauge_value=0.0
var ambient_tick=0.0
var grounders=[0.0,0.0]
var ground_cooldowns=[0.0,0.0]
var column_fx: Array=[null,null]
var feedback: Array=[]
var angles: Dictionary={}
var log: Array=[]
var memory_pattern=[0,2,1,2]
var memory_pads=[Vector2(2370,500),Vector2(2590,500),Vector2(2850,360)]
var memory_mode="show"
var memory_time=0.0
var memory_step=0
var memory_last=-1
var memory_flash=-1
var memory_flash_time=0.0
var memory_errors=0
var memory_started=false

func build() -> void:
	for child in get_children():child.queue_free()
	stations.clear();traps.clear();wires.clear();feedback.clear();angles.clear()
	stable=0;drawer=0;bridge_out=0;carried_cell=null;ambient_tick=0
	memory_mode="show";memory_time=0;memory_step=0;memory_last=-1;memory_flash=-1;memory_flash_time=0;memory_errors=0;memory_started=false
	grounders=[0.0,0.0];ground_cooldowns=[0.0,0.0]
	for fx in column_fx:
		if is_instance_valid(fx):fx.queue_free()
	column_fx=[null,null]
	var key=str(game.stage)
	if not game.puzzle_states.has(key):game.puzzle_states[key]={"solved":false}
	state=game.puzzle_states[key]
	# Completed routes and collected parts survive migration. The old switch
	# configurations have no equivalent in the new physical circuit.
	if int(state.get("schema",0))<4:
		state.merge({"selector":0,"fuse":false,"inserted":false,"serviced":false},false)
		state.selector=mini(1,int(state.selector))
		state.inlet=0;state.route=0;state.bleed=0;state.rotors=[0,1,0]
		state.schema=4
		if state.solved:
			state.selector=1;state.fuse=true;state.inserted=true
			state.serviced=true;state.inlet=1;state.route=1;state.bleed=0
	if state.solved and game.stage==2:state.rotors=[1,0,1]
	gauge_value=pressure()
	if game.stage==0:
		station("selector",Yard.MAINS,"shuttle_console_01",76,"总闸")
		station("fuse",Yard.CHARGER,"BSsafehouse_workbench_01",107,"备用电池")
		station("socket",Yard.RECEIVER,"elite_weaponCabinet_01",112,"桥头电池座")
		wire("cabinet",[Yard.MAINS-Vector2(0,57),Vector2(495,603),Vector2(495,547),Vector2(643,547),Vector2(643,450),Vector2(778,450)])
		wire("bridge",[Yard.RECEIVER-Vector2(-20,49),Vector2(1225,611),Vector2(1225,645),Vector2(1265,645)])
		drawer=1.0 if state.selector==1 or state.fuse else 0.0
		bridge_out=1.0 if state.solved else 0.0
		carried_cell=Sprite2D.new()
		carried_cell.texture=game.world.native.dropN001_generator_02
		carried_cell.scale=Vector2.ONE*32.0/carried_cell.texture.get_height()
		carried_cell.z_index=10
		carried_cell.visible=false
		add_child(carried_cell)
		add_trap("crusher",Vector2(9060,660),Vector2(140,260),0.7,"yard_signal")
		add_trap("mine",Vector2(6460,660),Vector2(130,110),0)
		add_trap("steam",Vector2(4180,660),Vector2(125,175),1.6)
	elif game.stage==1:
		station("inlet",Vector2(1780,660),"shuttle_console_01",105,"分流阀")
		station("service",Vector2(1670,300),"BSsafehouse_workbench_01",85,"卡住的电机")
		station("route",Vector2(3200,660),"shuttle_console_01",105,"进气阀")
		station("bleed",Vector2(3370,660),"shuttle_console_01",105,"放气阀")
		wire("source",[Vector2(1585,596),Vector2(1756,596)])
		wire("floor_vent",[Vector2(1804,574),Vector2(2050,574),Vector2(2050,644)])
		wire("lift",[Vector2(1804,614),Vector2(1840,614),Vector2(1840,400),Vector2(1560,400),Vector2(1560,436)])
		wire("motor",[Vector2(1560,400),Vector2(1560,252),Vector2(1670,252)])
		wire("door",[Vector2(1670,252),Vector2(2110,252),Vector2(2110,610),Vector2(2270,610)])
		wire("pump",[Vector2(2900,600),Vector2(3200,600),Vector2(3200,564),Vector2(3510,564)])
		wire("bleed",[Vector2(3370,564),Vector2(3370,516),Vector2(3420,516)])
		wire("bridge",[Vector2(3510,564),Vector2(4040,564),Vector2(4040,634),Vector2(4420,634)])
		add_trap("steam",Vector2(2050,660),Vector2(160,210),0,"diversion")
		add_trap("steam",Vector2(3580,660),Vector2(130,190),1,"pressure")
		add_trap("arc",Vector2(3740,660),Vector2(185,65),1.4)
		add_trap("crusher",Vector2(4770,660),Vector2(145,260),2.1)
		add_trap("mine",Vector2(5190,660),Vector2(130,110),0)
	else:
		station("replay",Vector2(2090,660),"shuttle_console_01",105,"备用信号柜")
		wire("source",[Vector2(2010,596),Vector2(2090,596)])
		for i in 2:station("ground%d" % i,Vector2(4360+i*990,660),"observation_transmitter_01",175,"放电装置")
		add_trap("steam",Vector2(1390,660),Vector2(160,180),1.0)
		add_trap("mine",Vector2(3640,660),Vector2(120,100),0)
		add_trap("steam",Vector2(4700,660),Vector2(145,165),2.2)
		add_trap("steam",Vector2(5080,660),Vector2(145,165),0.2)
	if game.stage==0:
		gate=preload("res://scripts/yard_bascule.gd").new()
		gate.game=game
		gate.position=Yard.LOADING_BRIDGE.position
		add_child(gate)
	else:
		gate=make_gate(Vector2(4110 if game.stage==1 else 3110,660),true)

	gate.set_open(state.solved)
	if state.solved:restore_bridge()
	log.append({"event":"build","stage":game.stage,"solved":state.solved})

func station(id: String,at: Vector2,art: String,height: float,label: String) -> void:
	stations.append({"id":id,"pos":at,"art":art,"height":height,"label":label})

func wire(id: String,points: Array) -> void:wires.append({"id":id,"points":points})

func make_gate(at: Vector2,sealed: bool=false) -> Node2D:
	var door=Gate.new()
	door.game=game;door.circuit="puzzle";door.locked=true;door.sealed=sealed;door.position=at
	add_child(door);door.set_open(false)
	return door

func add_trap(kind: String,at: Vector2,area: Vector2,offset: float,channel: String="") -> void:
	var trap=load("res://scripts/industry_trap.gd").new()
	trap.game=game;trap.director=self;trap.kind=kind;trap.position=at;trap.area=area;trap.offset=offset;trap.channel=channel
	add_child(trap);traps.append(trap)

func pressure() -> int:
	if state.is_empty() or not state.get("serviced",false):return 0
	return maxi(0,[1,3,5][int(state.get("route",0))]-[0,1,3][int(state.get("bleed",0))])

func terminal_power(index: int) -> bool:
	if state.get("solved",false):return true
	if index==0:return true
	if index==1:return int(state.rotors[0])==1
	return int(state.rotors[0])==1 and int(state.rotors[1])==0

func wire_live(id: String) -> bool:
	if id=="source":return true
	if game.stage==0:
		if id=="cabinet":return state.selector==1 and not state.fuse
		return state.inserted
	if game.stage==1:
		if id=="floor_vent":return int(state.inlet)==0 and not state.serviced
		if id in ["lift","motor"]:return int(state.inlet)==1 or state.serviced
		if id in ["door","pump"]:return state.serviced
		if id=="bleed":return state.serviced and int(state.bleed)>0
		return state.solved or pressure() in [2,3]
	return state.solved

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused or not is_instance_valid(game.player):return
	for i in 2:
		grounders[i]=maxf(0,grounders[i]-dt);ground_cooldowns[i]=maxf(0,ground_cooldowns[i]-dt)
		if (grounders[i]<=0 or not game.boss_active) and is_instance_valid(column_fx[i]):column_fx[i].queue_free()
	for entry in feedback:entry.age+=dt
	feedback=feedback.filter(func(f):return f.age<1.1)
	if state.is_empty():return
	if game.stage==0:
		drawer=move_toward(drawer,1.0 if state.selector==1 or state.fuse else 0.0,dt*2.5)
		carried_cell.visible=state.fuse and not state.inserted
		carried_cell.position=game.player.position+Vector2(game.player.facing*32,-51)
		if state.inserted and not state.solved:
			bridge_out=move_toward(bridge_out,1.0,dt/1.65)
			gate.set_fraction(bridge_out)
			if bridge_out>=1.0:solve()
	elif game.stage==1:
		gauge_value=move_toward(gauge_value,float(pressure()),dt*5)
		for mechanism in game.combat.mechanisms:
			if not is_instance_valid(mechanism):continue
			if mechanism is Lift:
				mechanism.powered=(state.serviced or int(state.inlet)==1) if mechanism.circuit=="viaduct_a" else state.serviced
			elif mechanism is Gate:mechanism.set_open(state.serviced)
		if not state.solved:
			stable=stable+dt if state.serviced and pressure() in [2,3] else 0.0
			if stable>=1.4:solve()
	else:
		if not state.get("memory_solved",false) and memory_started:update_memory(dt)
	ambient_tick-=dt
	for item in stations:
		var goal=0.0
		if item.id=="inlet":goal=lerpf(0.8,2.35,float(state.inlet))
		elif item.id.begins_with("relay"):goal=lerpf(0.8,2.35,float(state.rotors[int(item.id.trim_prefix("relay"))]))
		elif item.id in ["route","bleed"]:goal=float(state[item.id])*2.1
		else:continue
		angles[item.id]=lerp_angle(float(angles.get(item.id,goal)),goal,1-exp(-dt*15))
	if ambient_tick<=0:
		ambient_tick=0.65
		if game.stage==1 and state.serviced and int(state.bleed)>0 and in_workshop():
			game.combat.fx("smoke",Vector2(3420,497),Vector2(58,88),0.7,Color(0.75,0.88,0.92,0.5))
	queue_redraw()

func closest_station() -> Dictionary:
	var best={}
	var distance=105.0
	for item in stations:
		if absf(item.pos.y-game.player.position.y)>70:continue
		if item.id.begins_with("ground") and (not game.boss_active or ground_cooldowns[int(item.id.trim_prefix("ground"))]>0):continue
		if game.stage==0:
			if item.id=="selector" and (state.fuse or state.selector==1):continue
			if item.id=="fuse" and (state.fuse or state.selector!=1 or drawer<0.92):continue
			if item.id=="socket" and (not state.fuse or state.inserted):continue
		if item.id in ["service","inlet"] and state.serviced:continue
		if item.id=="replay" and state.get("memory_solved",false):continue
		if state.solved and not item.id.begins_with("ground") and item.id!="replay":continue
		var d=absf(item.pos.x-game.player.position.x)
		if d<distance:best=item;distance=d
	return best

func interact() -> bool:
	var item=closest_station()
	if item.is_empty():return false
	activate(item.id)
	return true

func respond(at: Vector2,success: bool,event: String) -> void:
	feedback.append({"pos":at,"age":0.0,"success":success})
	game.sfx("relay" if success else "switch")
	log.append({"event":event,"at":[at.x,at.y],"time":game.clock})

func activate(id: String) -> void:
	var at=Vector2.ZERO
	for item in stations:
		if item.id==id:at=item.pos-Vector2(0,item.height*0.65)
	log.append({"event":"interact","stage":game.stage,"id":id})
	if id.begins_with("ground"):
		var i=int(id.trim_prefix("ground"))
		if not game.boss_active or ground_cooldowns[i]>0:respond(at,false,"column_wait");return
		grounders[i]=5.0;ground_cooldowns[i]=10.0
		respond(at,true,"column_on")
		var charge=game.combat.fx("electric",Vector2(4360+i*990,620),Vector2(260,150),5.0,Color(0.85,0.95,1,0.9))
		charge.loop_fps=24;charge.growth=0;charge.z_index=6;column_fx[i]=charge
		return
	if id=="replay":
		memory_started=true;memory_mode="show";memory_time=0;memory_step=0;memory_last=-1
		game.stats.interactions=int(game.stats.get("interactions",0))+1;respond(at,true,"optional_start");return
	if state.solved:return
	match id:
		"replay":memory_started=true;memory_mode="show";memory_time=0;memory_step=0;memory_last=-1
		"selector":state.selector=1
		"fuse":
			if int(state.selector)!=1:respond(at,false,"cabinet_without_power");return
			state.fuse=true
		"socket":
			if not state.fuse:respond(at,false,"empty_socket");return
			state.inserted=true
		"inlet":state.inlet=1-int(state.inlet)
		"service":
			if int(state.inlet)!=1:respond(at,false,"motor_without_power");return
			state.serviced=true
			state.inlet=1
		"route":state.route=(int(state.route)+1)%3
		"bleed":state.bleed=(int(state.bleed)+1)%3
		_:
			if id.begins_with("relay"):
				var i=int(id.trim_prefix("relay"))
				state.rotors[i]=1-int(state.rotors[i])
	if game.stage==0:game.checkpoint=Yard.workshop_spawn(state)
	respond(at,true,id+"_changed")
	game.stats.interactions=int(game.stats.get("interactions",0))+1
	game.write_save()

func restore_bridge() -> void:
	var rects=[Yard.LOADING_BRIDGE,Rect2(4180,660,240,150),Rect2(3150,660,230,150)]
	if game.stage==0:game.world.register_existing_deck(Yard.LOADING_BRIDGE)
	else:game.world.add_bridge(rects[game.stage])

	if is_instance_valid(gate):gate.set_open(true)

func solve() -> void:
	if state.solved:return
	state.solved=true
	restore_bridge()
	if game.stage==0:game.checkpoint=Yard.workshop_spawn(state)
	game.player.resonance=minf(100,game.player.resonance+12.5)
	game.stats.puzzles=int(game.stats.get("puzzles",0))+1
	var at=[Yard.LOADING_BRIDGE.end-Vector2(0,26),Vector2(4180,640),Vector2(3150,640)][game.stage]
	respond(at,true,"bridge_open")
	game.combat.fx("dust",at,Vector2(220,50),0.55,Color(0.65,0.8,0.85,0.45))
	game.write_save()
	log.append({"event":"solved","stage":game.stage})
	if game.stage==1:game.mission.say("rain_power")

func boss_impact(at: Vector2) -> bool:
	if game.stage!=2:return false
	for i in 2:
		if grounders[i]>0 and absf(at.x-(4360+i*990))<180:
			grounders[i]=0
			if is_instance_valid(column_fx[i]):column_fx[i].queue_free()
			game.combat.native("common_building_hit_1",Vector2(4360+i*990,620),1.25)
			game.toast("装甲破裂",2)
			game.stats.interactions=int(game.stats.get("interactions",0))+1
			log.append({"event":"boss_grounded","column":i})
			return true
	return false

func in_workshop() -> bool:
	if not is_instance_valid(game.player):return false
	var limits=[Vector2(650,2060),Vector2(1480,4440),Vector2(1950,3400)][game.stage]
	return game.player.position.x>limits.x and game.player.position.x<limits.y

func draw_furniture(id: String,at: Vector2,height: float,tint: Color=Color.WHITE) -> void:
	if not game.world.native.has(id):return
	var tex=game.world.native[id]
	var size=tex.get_size()*height/tex.get_height()
	draw_texture_rect(tex,Rect2(at-Vector2(size.x/2,size.y),size),false,tint)

func art_stamp(id: String,at: Vector2,size: Vector2,tint: Color=Color.WHITE) -> void:
	draw_texture_rect(game.world.art[id],Rect2(at-size/2,size),false,tint)

func status_lamp(at: Vector2,on: bool,tint: Color=LIVE,scale_factor: float=1.0) -> void:
	# Source control head communicates with circle/cross as well as colour.
	var tex=game.world.art.control_on if on else game.world.art.control_off
	var size=Vector2(25,29)*scale_factor
	if on:
		var glow=game.combat.NativeFX.texture_for("arts_light")
		draw_texture_rect(glow,Rect2(at-Vector2(35,13)*scale_factor,Vector2(70,26)*scale_factor),false,Color(tint,0.25+0.08*sin(game.clock*2.2)))
	draw_texture_rect_region(tex,Rect2(at-size/2,size),Rect2(0,0,72,84),Color.WHITE if on else Color(0.62,0.67,0.69))

func draw_conduit(points: Array,on: bool,warm: bool=false) -> void:
	var tex=game.world.native.BSsafehouse_pipeline_01
	var tint=STEAM if warm else LIVE
	var travelled=0.0
	for i in range(points.size()-1):
		var a: Vector2=points[i]
		var b: Vector2=points[i+1]
		var length=a.distance_to(b)
		if length<1:continue
		draw_set_transform(a,(b-a).angle()-PI/2)
		# Crop the authored metal shaft and fittings; no placeholder wire art.
		draw_texture_rect_region(tex,Rect2(-5,0,10,length),Rect2(94,550,14,170),Color(tint,0.9) if on else Color(0.42,0.49,0.52,0.75))
		if on:
			var flow=fposmod(game.clock*110-travelled,280.0)
			var streak=game.combat.NativeFX.texture_for("arts_light")
			while flow<length:
				draw_texture_rect(streak,Rect2(-4,flow-14,8,28),false,Color(tint,0.9))
				flow+=280
		draw_set_transform(Vector2.ZERO)
		travelled+=length
	for p in points:
		draw_texture_rect_region(tex,Rect2(p-Vector2(8,8),Vector2(16,16)),Rect2(85,1,32,31),Color(tint,0.85) if on else Color(0.48,0.53,0.55))

func draw_switch(item: Dictionary,selected: int,incoming: bool) -> void:
	var center=item.pos+Vector2(0,-64)
	# Mechanical lever is readable even when no power reaches the device.
	draw_set_transform(center,float(angles.get(item.id,lerpf(0.8,2.35,float(selected)))))
	art_stamp("crane_stem",Vector2(0,-13),Vector2(15,30),Color(0.8,0.87,0.88))
	draw_set_transform(Vector2.ZERO)
	for j in 2:status_lamp(center+Vector2(24,-22+j*40),incoming and selected==j,LIVE,0.72)
	status_lamp(center+Vector2(-24,0),incoming,LIVE,0.65)

func draw_gauge(at: Vector2) -> void:
	# Functional scale mounted inside source dashboard: two bright notches
	# bracket the safe band. Moving needle replaces numerical formula text.
	draw_furniture("shuttle_dashboard_01",at,180,Color(0.8,0.87,0.87))
	var origin=at+Vector2(-24,-148)
	draw_rect(Rect2(origin,Vector2(48,113)),Color("142a2d"))
	draw_rect(Rect2(origin+Vector2(2,47),Vector2(44,22)),Color("335c4d"))
	for i in 6:
		var y=origin.y+104-i*19
		draw_line(Vector2(origin.x+3,y),Vector2(origin.x+11,y),Color("93a9a6"),1)
		draw_line(Vector2(origin.x+37,y),Vector2(origin.x+45,y),Color("93a9a6"),1)
	var y=origin.y+104-gauge_value*19
	draw_rect(Rect2(origin+Vector2(18,104-gauge_value*19),Vector2(12,gauge_value*19)),LIVE if pressure() in [2,3] else STEAM)
	draw_line(Vector2(origin.x+12,y),Vector2(origin.x+36,y),Color("eff7ef"),3)
	for i in [2,3]:
		var target_y=origin.y+104-i*19
		draw_line(Vector2(origin.x-5,target_y),Vector2(origin.x+2,target_y),Color("d1f2d5"),3)
		draw_line(Vector2(origin.x+46,target_y),Vector2(origin.x+53,target_y),Color("d1f2d5"),3)
	status_lamp(at+Vector2(0,-15),state.solved or stable>0,LIVE,0.8)

func _draw() -> void:
	if state.is_empty() or game.mode not in ["play","dead"] or not is_instance_valid(game.player):return
	for cable in wires:
		if cable.points[0].x<game.camera_x-650 or cable.points[0].x>game.camera_x+1700:continue
		draw_conduit(cable.points,wire_live(cable.id),game.stage==1 and cable.id!="door")
	if game.stage==1:
		draw_furniture("dropN001_generator_02",Vector2(1585,660),120,Color(0.75,0.83,0.86))
		draw_furniture("dropN001_generator_02",Vector2(2900,660),132,Color(0.75,0.83,0.86))
		draw_gauge(Vector2(3510,660))
	elif game.stage==2:
		draw_furniture("dropN001_generator_02",Vector2(2010,660),113,Color(0.65,0.75,0.8))
		draw_memory()
	var closest=closest_station()
	for item in stations:
		if item.pos.x<game.camera_x-170 or item.pos.x>game.camera_x+1600:continue
		var tint=Color(0.75,0.82,0.85)
		if item.id=="service" and state.serviced:tint=Color(0.95,1,0.98)
		draw_furniture(item.art,item.pos,item.height,tint)
		if game.stage==0:
			draw_battery_station(item)
		elif item.id=="inlet":draw_switch(item,int(state.inlet),true)
		elif item.id=="service":
			status_lamp(item.pos+Vector2(-26,-48),int(state.inlet)==1 or state.serviced,LIVE,0.7)
			status_lamp(item.pos+Vector2(0,-97),state.serviced)
		elif item.id in ["route","bleed"]:
			var selected=int(state.route if item.id=="route" else state.bleed)
			for j in 3:status_lamp(item.pos+Vector2(-24+j*24,-80),state.serviced and j==selected,STEAM,0.65)
			draw_set_transform(item.pos+Vector2(0,-47),float(angles.get(item.id,0)))
			draw_furniture("shuttle_tire_01",Vector2(0,19),38,Color(0.85,0.87,0.84))
			draw_set_transform(Vector2.ZERO)
		elif item.id.begins_with("relay"):
			var i=int(item.id.trim_prefix("relay"))
			draw_switch(item,int(state.rotors[i]),terminal_power(i))
		elif item.id.begins_with("ground"):
			var i=int(item.id.trim_prefix("ground"))
			status_lamp(item.pos+Vector2(0,-184),grounders[i]>0,LIVE,1.0)
		# Only the nearest device has a small anchored interaction affordance.
		if not closest.is_empty() and item.id==closest.id:
			var pos=item.pos+Vector2(0,-item.height-36)
			var label="F  ·  "+item.label
			var width=game.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			draw_string_outline(game.font,pos-Vector2(width/2,0),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,4,Color("101e26"))
			draw_string(game.font,pos-Vector2(width/2,0),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e1eeed"))
	for f in feedback:
		var alpha=(1.0-f.age/1.1)*0.6
		var size=Vector2(96,42)*(0.7+f.age*0.5)
		draw_texture_rect(game.combat.NativeFX.texture_for("arts_light"),Rect2(f.pos-size/2,size),false,Color(LIVE if f.success else STEAM,alpha))

func update_memory(dt: float) -> void:
	memory_time+=dt
	memory_flash_time=maxf(0,memory_flash_time-dt)
	if memory_mode=="show":
		if memory_time>=3.5:memory_mode="listen"
		return
	if memory_mode=="error":
		if memory_time>=1.1:memory_mode="show";memory_time=0;memory_step=0
		return
	if memory_step==0 and memory_time>11.5:memory_mode="show";memory_time=0;return
	var touched=-1
	if game.player.is_on_floor():
		for i in memory_pads.size():
			if absf(game.player.position.x-memory_pads[i].x)<34 and absf(game.player.position.y-memory_pads[i].y)<18:touched=i
	if touched>=0 and touched!=memory_last:
		memory_flash=touched;memory_flash_time=0.55
		if touched==memory_pattern[memory_step]:
			memory_step+=1;respond(memory_pads[touched]-Vector2(0,25),true,"memory_step")
			if memory_step>=memory_pattern.size():
				state.memory_solved=true;memory_mode="complete";game.mission.say("optional_power");game.write_save()
		else:
			memory_mode="error";memory_time=0;memory_errors+=1
			respond(memory_pads[touched]-Vector2(0,25),false,"memory_wrong")
	memory_last=touched

func memory_lit() -> int:
	if not memory_started:return -1
	if memory_mode=="show" and memory_time<2.6 and fmod(memory_time,0.65)<0.43:return memory_pattern[mini(3,int(memory_time/0.65))]
	if memory_flash_time>0:return memory_flash
	return -1

func draw_battery_station(item: Dictionary) -> void:
	var face=preload("res://scripts/yard_signal.gd")
	var cell=game.world.native.dropN001_generator_02
	var size=cell.get_size()*39.0/cell.get_height()
	match item.id:
		"selector":
			var pivot=item.pos+Vector2(6,-43)
			draw_set_transform(pivot,lerpf(-0.65,0.62,drawer))
			art_stamp("crane_stem",Vector2(0,-12),Vector2(12,27),Color("eac48a"))
			draw_set_transform(Vector2.ZERO)
			face.draw_face(self,game,item.pos-Vector2(0,84),state.selector==0 and not state.fuse,state.selector==1)
		"fuse":
			var front=item.pos+Vector2(19+31*drawer,-42)
			draw_texture_rect(game.world.art.platform_right,Rect2(front-Vector2(26,0),Vector2(54,9)),false,Color("bbaa8a"))
			if not state.fuse:
				draw_texture_rect(cell,Rect2(front-Vector2(size.x/2,size.y),size),false,Color.WHITE)
			if drawer<1:
				var cover=game.world.art.gate_closed
				var height=43*(1.0-drawer)
				draw_texture_rect_region(cover,Rect2(item.pos+Vector2(-9,-85),Vector2(54,height)),Rect2(30,37,220,385*(1.0-drawer)),Color("8c9696"))
			face.draw_face(self,game,item.pos+Vector2(30,-108),state.selector==1 and not state.fuse,state.fuse)
		"socket":
			var center=item.pos+Vector2(2,-57)
			# The receiving tray has the same footprint and contacts as the portable cell.
			draw_texture_rect(cell,Rect2(center-size/2,size),false,Color.WHITE if state.inserted else Color("393831"))
			for side in [-1,1]:
				draw_texture_rect_region(game.world.art.crane_track,Rect2(center+Vector2(side*(size.x/2+3)-3,-19),Vector2(6,38)),Rect2(12,2,11,28),Color("d3b47a"))
			face.draw_face(self,game,item.pos-Vector2(0,118),state.fuse and not state.inserted,state.inserted)

func draw_memory() -> void:
	var showing=memory_lit()
	draw_furniture("observation_screen_01",Vector2(2090,525),135,Color(0.75,0.85,0.86))
	for i in 4:
		var on=state.get("memory_solved",false) or memory_step>i
		if memory_mode=="show":on=memory_started and int(memory_time/0.65)==i and memory_time<2.6
		status_lamp(Vector2(2050+i*27,456),on,LIVE,0.7)
	for i in memory_pads.size():
		var at: Vector2=memory_pads[i]
		draw_furniture("HunterInstitute_liftplatform_01",at+Vector2(0,4),24,Color(0.8,0.9,0.91))
		var on=state.get("memory_solved",false) or showing==i
		status_lamp(at-Vector2(0,24),on,LIVE,1.05)
		if on:
			var tint=STEAM if memory_mode=="error" else LIVE
			draw_texture_rect(game.combat.NativeFX.texture_for("arts_light"),Rect2(at-Vector2(72,13),Vector2(144,26)),false,Color(tint,0.65))
