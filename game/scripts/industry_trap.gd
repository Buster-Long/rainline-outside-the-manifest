extends Node2D
var game: Node
var director: Node
var kind="steam"
var channel=""
var area=Vector2(150,180)
var offset=0.0
var age=0.0
var active=false
var warning=false
var disarmed=false
var fired=false
var fx_tick=0.0
var hits: Dictionary={}
var sprite: Sprite2D
var warned=false

func _ready() -> void:
	z_index=9
	sprite=Sprite2D.new();add_child(sprite)
	if kind=="crusher":
		sprite.texture=game.world.art.suspended_load
		sprite.scale=Vector2(area.x,area.x*0.49)/sprite.texture.get_size();sprite.position.y=-250
	else:sprite.visible=false

func powered() -> bool:
	if disarmed:return false
	if channel=="yard_signal" and director.state.get("line_lit",false):return false
	if game.stage==2 and kind=="steam" and absf(position.x-4700)<5 and director.state.get("memory_solved",false):return false
	if channel=="diversion":return int(director.state.inlet)==0 and not director.state.serviced
	if channel=="pressure":return director.pressure()>3 and not director.state.solved
	if channel=="terminal":return false
	return true

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused or game.hitstop>0:return
	if channel=="yard_signal" and not powered():
		active=false
		warning=false
		sprite.position=Vector2(0,move_toward(sprite.position.y,-256.0,dt*280))
		queue_redraw()
		return
	if absf(position.x-game.player.position.x)>1050:warning=false;active=false;return
	var doors=game.combat.mechanisms.duplicate()
	if is_instance_valid(director.gate):doors.append(director.gate)
	if is_instance_valid(game.mission.exit_gate):doors.append(game.mission.exit_gate)
	for door in doors:
		if not is_instance_valid(door) or not "opened" in door or not door.sealed or door.opened:continue
		if (position.x-door.position.x)*(game.player.position.x-door.position.x)<0:warning=false;active=false;return
	age+=dt
	for id in hits:hits[id]=maxf(0,hits[id]-dt)
	var cycle=fmod(age+offset,5.4)
	warning=powered() and cycle>=2.0 and cycle<3.2
	active=powered() and cycle>=3.2 and cycle<(3.65 if kind=="crusher" else 4.4)
	if kind=="mine":
		var nearby=game.player.position.distance_to(position)<82
		for enemy in game.enemies:
			if is_instance_valid(enemy) and not enemy.dead and enemy.position.distance_to(position)<78:nearby=true
		if powered() and nearby and not fired:fired=true;age=0
		warning=fired and age<0.9 and not disarmed
		active=fired and age>=0.9 and age<1.08 and not disarmed
		if fired and age>=1.08:disarmed=true
	if warning and not warned and absf(position.x-game.player.position.x)<850:game.sfx("warning")
	warned=warning
	if kind=="crusher":
		var drop=clampf((cycle-3.04)*7,0,1) if cycle<3.65 else 1.0-clampf((cycle-3.65)*1.6,0,1)
		sprite.position.y=lerpf(-250,-38,drop)
		sprite.position.x=sin(age*45)*2 if warning else 0
	fx_tick-=dt
	if fx_tick<=0 and active:
		fx_tick=0.32
		if kind=="arc":game.combat.native("lazerd_attack_02_hit",position+Vector2(0,-28),1.15)
		elif kind=="mine":game.combat.native("bombd_attack_01_range",position+Vector2(0,-12),0.8)
		elif kind=="crusher":game.combat.native("hammer_attack_01_hit",position+Vector2(0,-8),1.0)
	if active:
		var rect=Rect2(position-Vector2(area.x/2,area.y),area)
		if rect.has_point(game.player.position+Vector2(0,-35)):damage_actor(game.player,8)
		for enemy in game.enemies:
			if is_instance_valid(enemy) and not enemy.dead and enemy.kind!="boss" and rect.has_point(enemy.position+Vector2(0,-40)):damage_actor(enemy,32)
		var summon=game.combat.companion
		if is_instance_valid(summon) and summon.visible and rect.has_point(summon.position+Vector2(0,-40)):damage_actor(summon,8)
	queue_redraw()

func damage_actor(actor,damage: float) -> void:
	if kind=="steam" and game.stage==0 and is_instance_valid(game.mission.dispatch):
		var car=game.mission.dispatch.car
		var local_actor=car.to_local(actor.global_position)
		var covered=absf(car.to_local(global_position).x)<car.HALF_DECK and absf(local_actor.x)<car.HALF_DECK
		if covered and local_actor.y<-car.ROOF+12:return
	var id=actor.get_instance_id()
	if hits.get(id,0)>0:return
	hits[id]=0.9
	if actor.has_method("hit"):actor.hit(damage,Vector2(0,-90),true)
	else:actor.hurt(damage,Vector2(0,-100))

func interact() -> bool:
	if kind!="mine" or disarmed or game.player.position.distance_to(position)>100:return false
	disarmed=true;game.sfx("relay")
	game.stats.interactions=int(game.stats.get("interactions",0))+1
	return true

func strip(at: Vector2,width: float) -> void:
	var tex=game.world.art.gate_closed
	draw_texture_rect_region(tex,Rect2(at.x-width/2,at.y,width,13),Rect2(30,363,220,38),Color(0.9,0.83,0.63) if not disarmed else Color(0.36,0.42,0.44))

func led(at: Vector2) -> void:
	var on=powered() and (warning or active or fmod(age,2.0)<0.3)
	draw_texture_rect_region(game.world.art.control_off,Rect2(at-Vector2(9,11),Vector2(18,22)),Rect2(0,0,72,84),Color.WHITE if on else Color(0.35,0.39,0.4))

func frame(key: String,at: Vector2,size: Vector2,tint: Color) -> void:
	var tex=game.combat.NativeFX.texture_for(key)
	var grid=game.combat.NativeFX.sources[key].get("grid",[1,1])
	var cols=int(grid[0]);var rows=int(grid[1]);var index=int(age*20)%(cols*rows);var cell=tex.get_size()/Vector2(cols,rows)
	draw_texture_rect_region(tex,Rect2(at-size/2,size),Rect2(Vector2(index%cols,index/cols)*cell,cell),tint)

func steam_jet() -> void:
	var tex=game.combat.NativeFX.texture_for("smoke")
	var height=area.y if active else 65.0 if warning else 26.0
	var count=8 if active else 3 if warning else 1
	for i in count:
		var phase=fposmod(age*1.8+float(i)/count,1.0)
		# Use the dense first half of the original smoke sequence for a sustained
		# jet. Its nearly transparent final frames are for a dying puff, not a nozzle.
		var index=5+int(phase*20)
		var size=Vector2(lerpf(36,area.x*0.85,phase),70 if active else 42)
		var at=Vector2(sin(age*5+i)*10*phase,-13-phase*(height-18))
		var alpha=(0.8 if active else 0.38 if warning else 0.12)*(1-phase*0.55)
		draw_texture_rect_region(tex,Rect2(at-size/2,size),Rect2(Vector2(index%8,index/8)*64,Vector2(64,64)),Color(1.08,1.12,1.2,alpha))

func _draw() -> void:
	if not game or game.mode not in ["play","dead"]:return
	# Persistent physical caution plates distinguish traps before they activate.
	var base=game.world.native.HunterInstitute_liftplatform_01
	draw_texture_rect(base,Rect2(-area.x/2,-8,area.x,25),false,Color(0.65,0.69,0.7))
	strip(Vector2(0,6),area.x)
	led(Vector2(-area.x/2+10,-22));led(Vector2(area.x/2-10,-22))
	if kind=="crusher":
		if channel=="yard_signal":
			var stand=game.world.native.shuttle_frame_01
			draw_texture_rect(stand,Rect2(-area.x/2-24,-303,21,305),false,Color("647780"))
		draw_texture_rect(game.world.art.crane_track,Rect2(-area.x/2-25,-314,area.x+50,28),false,Color(0.65,0.74,0.78))
		draw_texture_rect(game.world.art.crane_stem,Rect2(-7,-291,14,maxf(1,sprite.position.y+291)),false,Color(0.66,0.7,0.73))
	elif kind=="steam":
		var pipe=game.world.native.BSsafehouse_pipeline_01
		draw_set_transform(Vector2(0,-8),-PI/2)
		draw_texture_rect_region(pipe,Rect2(-10,-24,44,40),Rect2(199,230,149,55),Color(0.78,0.82,0.84))
		draw_set_transform(Vector2.ZERO)
		if powered():steam_jet()
	elif kind=="arc":
		var cabinet=game.world.native.shuttle_metercabinet_01
		for dir in [-1,1]:draw_texture_rect(cabinet,Rect2(dir*(area.x/2-10)-15,-62,30,62),false,Color(0.7,0.76,0.8))
		if powered():frame("electric",Vector2(0,-22),Vector2(area.x,50),Color(0.7,0.86,1,0.9 if active else 0.2 if warning else 0.08))
	else:
		draw_texture_rect_region(game.world.art.control_off,Rect2(-19,-39,38,38),Rect2(0,0,72,84),Color.WHITE if not disarmed else Color(0.32,0.37,0.39))
	if warning or active:
		var ring=load("res://assets/enemy_fx/warning_ring.png")
		draw_texture_rect(ring,Rect2(-area.x/2,-13,area.x,26),false,Color(1,0.45,0.25,0.8+0.2*sin(age*18)))
	if kind=="mine" and not disarmed and game.player.position.distance_to(position)<95:
		draw_string(game.font,Vector2(-38,-68),"F · 拆除",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("e9c495"))
