extends Node2D

const Actor=preload("res://scripts/support_actor.gd")
const COST={"amiya":22.0,"kaltsit":32.0,"texas":26.0,"mizuki":30.0,"exusiai":20.0}
const NAMES={"amiya":"聚焦术印","kaltsit":"医疗接应","texas":"交错剑雨","mizuki":"滞留水域","exusiai":"交叉火力"}
const RADIUS={"amiya":145.0,"kaltsit":185.0,"texas":165.0,"mizuki":235.0,"exusiai":65.0}
const ADVANTAGE={"amiya":"术伤 / 高甲目标 / 术印接力","kaltsit":"治疗 / 固守区域 / 保护近战","texas":"术伤 / 短时打断 / 密集敌群","mizuki":"物伤 / 地面减速 / 长时间封路","exusiai":"物伤 / 对空加成 / 低甲单体"}
var game: Node
var armed=""
var actors: Array=[]
var events: Array=[]
var log: Array=[]
var cursor_art: Texture2D
var marker: Texture2D
var mouse_screen=Vector2(720,405)

func _ready() -> void:
	cursor_art=load("res://assets/ui/cursor_small.png")
	if DisplayServer.get_name()!="headless":Input.set_custom_mouse_cursor(cursor_art,Input.CURSOR_ARROW,Vector2(7,4))
	marker=load("res://assets/enemy_fx/warning_ring.png")
	z_index=13

func reset() -> void:
	armed="";events.clear()
	for actor in actors:
		if is_instance_valid(actor):actor.queue_free()
	actors.clear()

func can_pay(role: String) -> bool:
	return game.player.resonance>=COST[role] and game.combat.state(role).cooldown<=0

func mouse_target() -> Vector2:
	return game.world.get_canvas_transform().affine_inverse()*mouse_screen

func release_cursor() -> void:
	if DisplayServer.get_name()!="headless":Input.set_custom_mouse_cursor(null)
	cursor_art=null

func spend(role: String) -> bool:
	if game.player.resonance<COST[role]:game.toast("队伍能量不足 · 需要 %d，当前 %d" % [int(COST[role]),int(game.player.resonance)],2);return false
	game.player.resonance-=COST[role]
	return true

func target(role: String,aim: Vector2) -> Dictionary:
	var from=game.player.position+Vector2(0,-45)
	var valid=from.distance_to(aim)<=720 and aim.x>=24 and aim.x<=game.level_width-24 and aim.y<780
	var screen=game.world.get_canvas_transform()*aim
	valid=valid and screen.x>=0 and screen.x<=1440 and screen.y>=12 and screen.y<695
	valid=valid and not (screen.y<110 and (screen.x<400 or absf(screen.x-720)<187 or screen.x>1180))
	var point=aim
	var ground=Vector2.ZERO
	var query=PhysicsRayQueryParameters2D.create(aim+Vector2(0,-25),aim+Vector2(0,480),33)
	var hit=game.world.get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():ground=hit.position-Vector2(0,1)
	if role in ["kaltsit","texas","mizuki"]:
		valid=valid and not hit.is_empty()
		point=ground if not hit.is_empty() else aim
	return {"valid":valid,"pos":point,"ground":ground,"radius":RADIUS[role]}

func cast(role: String,aim: Vector2) -> bool:
	if game.mode!="play" or game.paused or game.player.dead:return false
	if role==game.player.role:game.toast("当前主控的技能使用 U；支援键呼叫后台干员",2);return false
	var place=target(role,aim)
	if not place.valid:game.toast("支援落点不可用 · 指向 720 范围内的平台或目标",2);return false
	if game.combat.state(role).cooldown>0:game.toast("%s技能冷却 %.1fs" % [game.ROLE_NAMES[game.ROLES.find(role)],game.combat.state(role).cooldown],2);return false
	if not spend(role):return false
	game.combat.state(role).cooldown={"amiya":7.0,"kaltsit":9.0,"texas":7.0,"mizuki":9.0,"exusiai":7.0}[role]
	var actor=Actor.new();actor.game=game;actor.role=role
	var point=place.pos
	actor.position=place.ground if place.ground!=Vector2.ZERO else game.player.position
	if role in ["amiya","kaltsit"]:actor.position.x-=game.player.facing*75
	if role=="exusiai":actor.position=game.player.position+Vector2(-game.player.facing*80,0)
	actor.facing=signf(point.x-actor.position.x) if absf(point.x-actor.position.x)>10 else game.player.facing
	actor.lifetime=2.8 if role=="kaltsit" else 1.9 if role=="exusiai" else 1.6
	game.world.add_child(actor);actors.append(actor)
	game.combat.speak(role,"skill",2)
	match role:
		"amiya":
			var chosen=game.combat.nearest(point,145)
			for i in 4:events.append({"type":"arts","wait":0.2+i*0.15,"actor":actor,"pos":point,"target":chosen})
		"kaltsit":
			for i in 3:events.append({"type":"heal","wait":0.25+i*0.72,"actor":actor,"pos":point})
		"texas":
			for i in 3:
				var at=point+Vector2((i-1)*62,0)
				var sword=game.combat.fx("sword",at+Vector2(0,-175),Vector2(155,24),0.35,Color.WHITE,-PI/2)
				sword.drift=Vector2(0,440);sword.growth=0
				events.append({"type":"sword","wait":0.25+i*0.13,"pos":at})
		"mizuki":game.combat.water_field(point,235,6,4.5)
		"exusiai":
			for i in 9:events.append({"type":"shot","wait":0.16+i*0.11,"actor":actor,"pos":point,"index":i})
	log.append({"role":role,"cost":COST[role],"at":point,"energy_after":game.player.resonance})
	
	return true

func _physics_process(dt: float) -> void:
	if game.mode!="play" or game.paused or not is_instance_valid(game.player):return
	game.player.resonance=minf(100,game.player.resonance+1.25*dt)
	for event in events:
		event.wait-=dt
		if event.wait>0:continue
		match event.type:
			"arts":
				if not is_instance_valid(event.actor):continue
				var from=event.actor.position+event.actor.visual.mount()
				var to=event.target.position+Vector2(0,-45) if is_instance_valid(event.target) and not event.target.dead else event.pos
				game.projectile(from,(to-from).normalized()*880,12,true,Color("c9a7f5"),false,11,"mark",false)
				game.combat.native("amiya_attack_01_start_yuan",from,0.65)
			"heal":
				if not is_instance_valid(event.actor):continue
				var targets=[game.player]
				var summon=game.combat.companion
				if is_instance_valid(summon) and summon.visible:targets.append(summon)
				for receiver in targets:
					if receiver.position.distance_to(event.pos)<185:game.combat.healing_shot(event.actor,receiver,4)
				game.combat.native("kalts_attack_01_hit_boc_6",event.pos+Vector2(0,-35),1.1)
			"sword":
				game.combat.native("texas2_skill_02_hit",event.pos+Vector2(0,-35),0.9)
				game.combat.area(event.pos,105,14,Vector2(0,-65),true,140,"arts","texas",false)
			"shot":
				if not is_instance_valid(event.actor):continue
				if int(event.index)%3==0:event.actor.visual.stop();event.actor.visual.play("attack")
				var from=event.actor.position+event.actor.visual.mount()
				game.projectile(from,(event.pos-from).normalized()*1250,7,true,Color("ffe7b0"),false,6,"shot",false)
				game.combat.native("angle_attack_01_start",from,1.25,event.actor.facing,2)
	events=events.filter(func(e):return e.wait>0)
	actors=actors.filter(func(a):return is_instance_valid(a))
	queue_redraw()

func _draw() -> void:
	if armed=="" or game.mode!="play" or game.paused:return
	var place=target(armed,mouse_target())
	var ready=place.valid and can_pay(armed)
	var tint=Color(0.35,0.95,1,0.85) if ready else Color(1,0.35,0.2,0.8)
	draw_texture_rect(marker,Rect2(place.pos-Vector2(place.radius,25),Vector2(place.radius*2,50)),false,tint)
	var name=game.ROLE_NAMES[game.ROLES.find(armed)]
	draw_string(game.font,place.pos+Vector2(-75,-37),name+"  "+str(int(COST[armed])) if ready else "无法支援",HORIZONTAL_ALIGNMENT_CENTER,150,16,tint)
