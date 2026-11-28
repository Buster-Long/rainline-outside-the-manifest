extends "res://scripts/world_base.gd"

var native: Dictionary={}
var surface_textures: Dictionary={}
var art: Dictionary={}
var assemblies: Array=[]

func _ready() -> void:
	super._ready()
	for file in DirAccess.get_files_at("res://assets/props_full"):
		if file.ends_with(".png"):native[file.get_basename().trim_prefix("furni_")]=load("res://assets/props_full/"+file)
	for file in DirAccess.get_files_at("res://assets/environment"):
		if file.ends_with(".png"):art[file.get_basename()]=load("res://assets/environment/"+file)
	for id in ["warehouse_wallpaper","bssafehouse_wallpaper","trainstation_wallpaper","trainstation_floor"]:
		surface_textures[id]=load("res://assets/materials/furni_%s_01.png" % id)

func prop(id: String,x: float,y: float,height: float,tint: Color=Color.WHITE,layer: int=0) -> void:
	assemblies.append({"id":id,"pos":Vector2(x,y),"h":height,"tint":tint,"layer":layer})

func build(data: Dictionary) -> void:
	super.build(data)
	assemblies.clear()
	props.clear()
	# Deliberate background groups leave combat lanes and device silhouettes clear.
	var dim=Color(0.34,0.4,0.44,0.82)
	var lit=Color(0.48,0.55,0.59,0.9)
	if game.stage==0:
		# Catwalk posts share the same floor and deck datum. Keep the bench and the socket clear.
		for x in [635,918]:prop("shuttle_frame_01",x,660,139,dim)
	elif game.stage==1:
		for x in [340,1880,4650]:prop("shuttle_frame_01",x,660,440,dim)
		prop("BSsafehouse_column_01",5490,660,390,dim)
		prop("shuttle_bench_01",5650,660,54,lit)
	else:
		for x in [220,1830,3380,5700]:prop("trainStation_pillar_01",x,660,470,dim)
		prop("trainStation_bench_01",650,660,54,lit)
		prop("trainStation_bench_01",5890,660,54,lit)
		prop("trainStation_ticketOffice_01",380,660,184,lit)
		prop("trainStation_steamEngine_01",6270,660,290,Color(0.65,0.7,0.68))
	for lift in data.get("lifts",[]):
		for side in [-1,1]:prop("shuttle_frame_01",lift.low.x+side*105,660,660-lift.high.y+100,Color(0.58,0.65,0.69))
	queue_redraw()

func draw_prop(item: Dictionary) -> void:
	if not native.has(item.id):return
	var texture=native[item.id]
	var width=texture.get_width()*item.h/texture.get_height()
	draw_texture_rect(texture,Rect2(item.pos-Vector2(width/2,item.h),Vector2(width,item.h)),false,item.tint)

func draw_platform(rect: Rect2) -> void:
	if game.stage==0 and rect.position.x>2000 and rect.size.y<100:
		var frame=native.shuttle_frame_01
		for x in [rect.position.x+26,rect.end.x-26]:
			if floor_at(x):
				draw_texture_rect(frame,Rect2(x-8,rect.position.y+19,16,660-rect.position.y-19),false,Color("66777c"))
	var tile=120.0
	var x=rect.position.x+maxf(0,floor((game.camera_x-rect.position.x-120)/120))*120
	while x<minf(rect.end.x-0.1,game.camera_x+1560):
		var width=minf(tile,rect.end.x-x)
		var key="platform_left" if x==rect.position.x else ("platform_right" if x+tile>=rect.end.x else "platform_middle")
		var tex=art[key]
		var tint=Color(0.65,0.73,0.78) if game.stage!=2 else Color(0.78,0.74,0.68)
		var source_width=tex.get_width()*width/tile
		var source_x=tex.get_width()-source_width if key=="platform_right" else 0.0
		draw_texture_rect_region(tex,Rect2(x,rect.position.y,width,31 if rect.size.y<100 else 61),Rect2(source_x,0,source_width,tex.get_height()),tint)
		if rect.size.y>100:
			var body=art.bulkhead
			draw_texture_rect(body,Rect2(x,rect.position.y+60,width,140),false,Color(0.5,0.56,0.61))
		x+=width

func fx_frame(key: String,at: Vector2,size: Vector2,tint: Color,angle: float=0.0) -> void:
	var tex=game.combat.NativeFX.texture_for(key)
	var info=game.combat.NativeFX.sources.get(key,{"grid":[1,1]})
	var cols=int(info.grid[0])
	var rows=int(info.grid[1])
	var frame=int(game.clock*18)%(cols*rows)
	var cell=tex.get_size()/Vector2(cols,rows)
	draw_set_transform(at,angle)
	draw_texture_rect_region(tex,Rect2(-size/2,size),Rect2(Vector2(frame%cols,frame/cols)*cell,cell),tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not game or game.level.is_empty() or not font or not game.combat:return
	var left=game.camera_x-220
	var right=left+1880
	if game.stage==0 and left<1450:
		var wall=surface_textures.warehouse_wallpaper
		draw_texture_rect_region(wall,Rect2(50,257,935,403),Rect2(65,160,910,395),Color("687677"))
		for x in range(46,985,135):
			draw_texture_rect(native.elite_ceiling_01,Rect2(x,247,137,20),false,Color("798589"))
		draw_string(game.font,Vector2(114,357),"七号货站　／　机务间",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("a5b2b0"))
	# Architecture uses authored source images, never hand-drawn block/line stand-ins.
	for origin_x in range(0,int(game.level_width),1500):
		if origin_x+1500<left or origin_x>right:continue
		if game.stage==0 and origin_x==1500:
			draw_texture_rect_region(surface_textures.warehouse_wallpaper,Rect2(origin_x+80,390,1080,270),Rect2(0,190,1024,315),Color(0.34,0.4,0.44,0.8))
		elif game.stage==2:
			draw_texture_rect_region(surface_textures.trainstation_wallpaper,Rect2(origin_x,190,1500,65),Rect2(0,0,1024,195),Color(0.47,0.49,0.51))
	for item in assemblies:
		if item.pos.x<left-500 or item.pos.x>right+500:continue
		if item.pos.y>=650 and not floor_at(item.pos.x):continue
		draw_prop(item)
	for rect in platforms:
		if rect not in external_decks and rect.end.x>=left and rect.position.x<=right:draw_platform(rect)
	for lift in game.level.get("lifts",[]):
		var tex=native.elite_ceiling_01
		draw_texture_rect(tex,Rect2(lift.high+Vector2(-120,-70),Vector2(240,24)),false,Color(0.55,0.65,0.72))
	for prop_node in game.combat.props:
		if is_instance_valid(prop_node) and prop_node.kind=="crane":
			draw_texture_rect(art.crane_track,Rect2(prop_node.position.x-160,prop_node.start_y-220,320,42),false,Color(0.75,0.8,0.84))
			if not prop_node.active:draw_texture_rect(art.crane_stem,Rect2(prop_node.position.x-8,prop_node.start_y-180,16,110),false,Color(0.65,0.7,0.75))
	if game.boss_active:
		for x in [4074,5526]:preload("res://scripts/power_gate.gd").draw_profile(self,game,Vector2(x,660),0,true)
	draw_interactive()

func draw_interactive() -> void:
	for hazard in game.combat.base_hazards:
		var powered=hazard in game.level.hazards
		var on=powered and game.hazard_on(hazard)
		var at=Vector2(hazard.get_center().x,660)
		draw_prop({"id":"elite_sawingMachine_01","pos":at,"h":120,"tint":Color(0.52,0.55,0.57) if powered else Color(0.32,0.4,0.44)})
		if on:
			fx_frame("electric",hazard.get_center()+Vector2(0,-22),Vector2(hazard.size.x,65),Color(1,0.65,0.4,0.8))
			fx_frame("smoke",hazard.get_center()+Vector2(0,-15),Vector2(hazard.size.x,35),Color(0.5,0.75,1,0.45))
	for pickup in game.pickups:
		if pickup.taken:continue
		var at=pickup.pos+Vector2(0,sin(game.clock*2+pickup.pos.x)*3)
		var tex=art.pickup_record if pickup.type=="record" else art.pickup_heal
		var size=tex.get_size()*minf(45.0/tex.get_width(),36.0/tex.get_height())
		draw_texture_rect(tex,Rect2(at-size/2,size),false,Color(0.7,1,0.85) if pickup.type=="heal" else Color.WHITE)
		if at.distance_to(game.player.position+Vector2(0,-45))<220:draw_string(font,at+Vector2(-30,-40),"外勤记录" if pickup.type=="record" else "补给 · 体力 +4",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d9e4df"))
	if game.stage==0:return
	var rp=game.level.relay
	draw_prop({"id":"Airship_controldesk_01","pos":rp,"h":92,"tint":Color(0.75,0.82,0.87)})
	draw_prop({"id":"observation_screen_01","pos":rp+Vector2(105,-77),"h":78,"tint":Color(0.6,0.85,0.8) if game.relay_on else Color(0.65,0.6,0.5)})
	draw_string(font,rp+Vector2(-88,-168),"医疗专线接通" if game.relay_on else "医疗专线",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("d3e0df"))
	var ex=game.level.end
	draw_prop({"id":"trainStation_brand_01","pos":Vector2(ex+40,660),"h":240,"tint":Color(0.85,0.86,0.81) if game.relay_on else Color(0.45,0.52,0.55)})
	draw_string(font,Vector2(ex-65,395),"发车 →" if game.stage==2 else "转运路线 →",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("d2e1df"))
