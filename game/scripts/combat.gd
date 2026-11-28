extends Node

const PrefabFX = preload("res://scripts/prefab_fx.gd")
const NativeFX = preload("res://scripts/native_fx.gd")
const Companion = preload("res://scripts/mon3tr.gd")
const TacticProp = preload("res://scripts/tactic_prop.gd")
const CargoLift = preload("res://scripts/cargo_lift.gd")
const PowerGate = preload("res://scripts/power_gate.gd")
const EnemyAttack = preload("res://scripts/enemy_attack.gd")
const EnemyProjectileArt = preload("res://scripts/enemy_projectile_art.gd")
const DangerMarker = preload("res://scripts/danger_marker.gd")
const Tendril = preload("res://scripts/mizuki_tendril.gd")
const TidalField = preload("res://scripts/tidal_field.gd")
var game: Node
var companion: CharacterBody2D
var states: Dictionary = {}
var events: Array = []
var heals: Array = []
var event_log: Array = []
var fields: Array = []
var props: Array = []
var mechanisms: Array = []
var circuits: Dictionary = {}
var base_hazards: Array = []
var voice: AudioStreamPlayer
var voice_wait = 0.0
var voice_priority = 0
var voice_cache: Dictionary = {}
var cutin_time = 0.0
var cutin_role = ""
var cutin_title = ""
var captions: Dictionary = {}
var voice_caption = ""
var voice_role = ""

func _ready() -> void:
	NativeFX.sources=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat_fx/sources.json"))
	for key in NativeFX.sources:NativeFX.texture_for(key)
	voice = AudioStreamPlayer.new()
	add_child(voice)
	captions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/voice/captions.json"))

func state(role: String) -> Dictionary:
	if not states.has(role): states[role] = {"cooldown":0.0,"power":0.0,"charge":0.0,"ammo":18,"reload":0.0,"reload_wait":0.0,"burst":0.0,"burst_tick":0.0}
	return states[role]

func reset() -> void:
	voice.stop()
	voice.stream = null
	voice_wait = 0
	voice_priority = 0
	for child in game.world.get_children():
		if child is NativeFX or child is PrefabFX or child is TidalField or child is Tendril or child is EnemyAttack or child is EnemyProjectileArt or child is DangerMarker: child.queue_free()
	for prop in props:
		if is_instance_valid(prop): prop.queue_free()
	props.clear()
	for mechanism in mechanisms:
		if is_instance_valid(mechanism):mechanism.queue_free()
	mechanisms.clear()
	circuits.clear()
	base_hazards=game.level.hazards.duplicate()
	fields.clear()
	heals.clear()
	event_log.clear()
	events.clear()
	states.clear()
	if is_instance_valid(companion): companion.queue_free()
	companion = null
	cutin_time = 0
	for item in game.level.get("tactics", []):
		var prop = TacticProp.new()
		prop.game = game
		prop.kind = item[2]
		if item.size()>3:prop.settings=item[3]
		prop.position = Vector2(item[0], item[1])
		game.world.add_child(prop)
		props.append(prop)
	for data in game.level.get("lifts",[]):
		var lift=CargoLift.new()
		lift.game=game
		lift.circuit=data.id
		lift.low=data.low
		lift.high=data.high
		lift.position=data.low
		circuits[data.id]=true
		game.world.add_child(lift)
		mechanisms.append(lift)
	for data in game.level.get("gates",[]):
		var gate=PowerGate.new()
		gate.game=game
		gate.circuit=data.id
		gate.sealed=data.get("puzzle_seal",false)
		gate.locked=gate.sealed
		gate.position=data.pos
		game.world.add_child(gate)
		mechanisms.append(gate)
	if game.player.role == "kaltsit": ensure_companion()
	speak(game.player.role, "deploy", 2)

func fx(key: String, at: Vector2, size: Vector2, duration: float = 0.4, tint: Color = Color.WHITE, angle: float = 0.0) -> Node2D:
	var effect = NativeFX.new()
	effect.game = game
	game.world.add_child(effect)
	effect.setup(key, at, size, duration, tint, angle)
	if key in ["dust","smoke","waterflow"]:effect.z_index=4
	return effect

func native(key: String, at: Vector2, unit: float=1.0, face: float=1.0, playback: float=1.0) -> Node2D:
	var effect=PrefabFX.new()
	effect.game=game
	game.world.add_child(effect)
	effect.setup(key,at,unit,face,playback)
	return effect

func tendril(at: Vector2,height: float,face: float=1.0,seconds: float=0.62,power: float=1.0,delay: float=0.0) -> Node2D:
	var effect=Tendril.new()
	effect.game=game
	game.world.add_child(effect)
	effect.setup(at,height,face,seconds,power,delay)
	return effect

func animate_attack(p,clip: String,duration: float) -> void:
	p.attack_clip=clip
	p.attack_duration=duration
	p.attack_time=duration
	p.visual.stop()
	p.visual.play(clip)

func healing_shot(p,target,amount: float) -> void:
	var at=p.position+p.visual.mount()
	var shot={"pos":at,"target":target,"amount":amount*0.5,"life":1.8,"vel":Vector2.ZERO}
	heals.append(shot)
	var effect=native("kalts_attack_01_trail_boc_6",at,1.2)
	effect.bound=shot
	effect.looping=true
	native("kalts_attack_01_start_boc_6",p.position,0.8,p.facing)

func speak(role: String, event: String, priority: int = 1) -> void:
	if not is_instance_valid(voice): return
	if (voice.playing and priority <= voice_priority) or (voice_wait > 0 and priority < 3): return
	var clips = {"select":[21,22],"deploy":[19],"skill":[25,26],"burst":[27,28],"win":[30],"lose":[32]}
	var number = clips.get(event, [27]).pick_random()
	var path = "res://assets/voice/%s/cn_%03d.wav" % [role, number]
	if not ResourceLoader.exists(path): return
	if not voice_cache.has(path): voice_cache[path] = load(path)
	voice.stop()
	voice.stream = voice_cache[path]
	voice.volume_db = linear_to_db(maxf(0.0001, game.sound_volume)) - 2
	voice.pitch_scale = 1
	voice.play()
	voice_caption = captions.get(role,{}).get(str(number),{}).get("text","").replace("\n","")
	voice_role = game.ROLE_NAMES[game.ROLES.find(role)]
	voice_wait = 6
	voice_priority = priority

func ensure_companion() -> void:
	if is_instance_valid(companion): return
	companion = Companion.new()
	companion.game = game
	companion.position = game.player.position + Vector2(-game.player.facing * 80, 0)
	game.world.add_child(companion)

func tick(dt: float) -> void:
	voice_wait = maxf(0, voice_wait - dt)
	cutin_time = maxf(0, cutin_time - dt)
	for role in states:
		var s = states[role]
		for key in ["cooldown", "power", "reload", "burst"]: s[key] = maxf(0, s[key] - dt)
		if s.reload_wait>0:
			s.reload_wait=maxf(0,s.reload_wait-dt)
			if s.reload_wait<=0:s.reload=1.25
		elif s.ammo==0 and s.reload<=0:
			s.ammo=18
			if role=="exusiai" and game.player.role==role:native("common_refresh_bullet_01",game.player.position+game.player.visual.mount(),0.55)
	for shot in heals:
		shot.life-=dt
		if not is_instance_valid(shot.target):shot.life=0;continue
		var target_at=shot.target.position+Vector2(0,-55)
		shot.vel=(target_at-shot.pos).normalized()*650
		if shot.pos.distance_to(target_at)<maxf(14,650*dt):
			shot.target.hp=minf(shot.target.max_hp,shot.target.hp+shot.amount)
			native("kalts_attack_01_hit_boc_6",target_at,1.0)
			shot.life=0
			event_log.append({"type":"heal_arrive","at":game.clock})
		else:shot.pos+=shot.vel*dt
	heals=heals.filter(func(shot):return shot.life>0)
	var ready: Array = []
	for event in events:
		event.wait -= dt
		if event.wait <= 0: ready.append(event)
	events = events.filter(func(event): return event.wait > 0)
	for event in ready: resolve_event(event)
	for field in fields:
		field.life -= dt
		field.tick -= dt
		if field.tick <= 0:
			field.tick = 0.6
			for enemy in game.enemies:
				if valid_enemy(enemy) and not enemy.flying() and in_area(enemy,field.pos,field.radius,140):
					enemy.slow_time = 0.9
					enemy.hit(field.damage,Vector2.ZERO,true,"physical","mizuki",false)
					native("mizuki_attack_01_hit",enemy.position+Vector2(0,-48),0.8)
	fields = fields.filter(func(field): return field.life > 0)
	if not is_instance_valid(game.player) or game.player.dead: return
	var p = game.player
	var s = state(p.role)
	if p.role == "amiya":
		if Input.is_action_pressed("attack"):
			s.charge = minf(1.0,s.charge+dt*(1.8 if s.power>0 else 1.0))
			if Engine.get_physics_frames()%24==0:
				var charge_art=native("amiya_skill_02_buff",p.position+p.visual.mount(),0.55)
				charge_art.follow=p
				charge_art.owner_role="amiya"
				charge_art.follow_offset=Vector2(absf(p.visual.mount().x),p.visual.mount().y)
				charge_art.duration=0.5
		if Input.is_action_just_released("attack") and s.charge > 0:
			cast_arts(p,s.charge)
			s.charge = 0
	else: state("amiya").charge = 0
	if p.role == "exusiai" and s.power > 0 and p.attack_cd <= 0 and Input.is_action_pressed("attack"): attack(p)
	if p.role == "kaltsit": ensure_companion()

func valid_enemy(enemy) -> bool:
	return is_instance_valid(enemy) and not enemy.dead

func in_area(enemy, at: Vector2, radius: float, height: float = 100) -> bool:
	return absf(enemy.position.x-at.x)<radius and absf(enemy.position.y-at.y)<height

func area(at: Vector2, radius: float, damage: float, impulse: Vector2, pierce: bool = false, height: float = 110, damage_type: String="physical", source_role: String="", gain_energy: bool=true) -> int:
	var hits = 0
	for enemy in game.enemies:
		if valid_enemy(enemy) and in_area(enemy,at,radius,height):
			enemy.hit(damage,impulse,pierce,damage_type,source_role,gain_energy)
			hits += 1
	for prop in props:
		if is_instance_valid(prop) and prop.kind!="crane" and prop.position.distance_to(at)<radius+35: prop.hit(damage,impulse)
	for mechanism in mechanisms:
		if is_instance_valid(mechanism) and mechanism.has_method("hit") and absf(mechanism.position.x-at.x)<radius+40 and absf(mechanism.position.y-at.y)<height+100:mechanism.hit(damage,impulse)
	return hits

func toggle_power(at: Vector2, disabled: bool) -> void:
	var closest=""
	var distance=900.0
	for data in game.level.get("lifts",[]):
		if data.low.distance_to(at)<distance:
			distance=data.low.distance_to(at)
			closest=data.id
	if closest!="":circuits[closest]=not disabled
	for mechanism in mechanisms:
		if not is_instance_valid(mechanism) or mechanism.circuit!=closest:continue
		if mechanism is CargoLift:mechanism.powered=not disabled
		elif mechanism is PowerGate:mechanism.set_open(not disabled)
	game.level.hazards=base_hazards.filter(func(rect):
		for prop in props:
			if is_instance_valid(prop) and prop.kind=="switch" and prop.active and absf(rect.get_center().x-prop.position.x)<530:return false
		return true)

func queue_event(type: String, wait: float, data: Dictionary) -> void:
	data.type = type
	data.wait = wait
	events.append(data)

func water_field(at: Vector2,radius: float,damage: float,life: float) -> void:
	var field={"pos":at,"radius":radius,"damage":damage,"life":life,"tick":0.0}
	fields.append(field)
	native("mizuki_skill_02_start",at,0.75 if radius>300 else 0.55)
	var art=TidalField.new()
	art.game=game
	art.field=field
	game.world.add_child(art)

func cast_arts(p, charge: float) -> void:
	if p.attack_cd>0: return
	var full = charge >= 0.75
	p.attack_cd = 0.3
	animate_attack(p,"attack",0.34)
	var tint = Color("cf9eff")
	var at = p.position+p.visual.mount()
	game.projectile(at,Vector2(p.facing*(1100 if full else 780),0),58 if full else 22,true,tint,full,17 if full else 11,"arts")
	native("amiya_attack_01_start_yuan",p.position,0.7 if full else 0.5,p.facing)
	game.sfx("arts")
	game.stats.attacks += 1

func attack(p) -> void:
	var s=state(p.role)
	if p.role=="texas" and not p.is_on_floor() and p.plunge_buffer>0:
		start_plunge(p);return
	if p.role=="amiya":return
	if p.role=="exusiai" and (s.reload>0 or s.reload_wait>0 or (s.ammo<=0 and s.power<=0)):return
	p.combo=p.combo%3+1
	p.combo_timer=1.1
	match p.role:
		"texas":
			var heavy=p.combo==3
			var duration=0.52 if heavy else 0.36
			p.attack_cd=duration
			animate_attack(p,"attack_heavy" if heavy else "attack",duration)
			var times=[0.36666667] if heavy else [0.26666668,0.36666667]
			for t in times:queue_event("texas_cut",float(t)/0.93333333*duration,{"owner":p,"role":p.role,"heavy":heavy,"face":p.facing})
			p.velocity.x=p.facing*(270 if heavy else 160)
		"mizuki":
			p.attack_cd=0.72
			animate_attack(p,"attack",0.72)
			for offset in [-100,0,100]:
				tendril(p.position+Vector2(offset,0),182.0,-1.0 if offset>0 else 1.0,0.62,1.0)
			# Native bubbles/splashes are accents; the original tentacles remain the attack silhouette.
			native("mizuki_attack_01_start",p.position,0.65,1.0,1.5)
			queue_event("tentacle",0.5333333/1.4333333*0.72,{"pos":p.position,"radius":162.0,"damage":39.0})
			game.sfx("tide")
		"kaltsit":
			ensure_companion()
			p.attack_cd=0.85
			animate_attack(p,"attack",0.62)
			companion.command_target=p.position+Vector2(p.facing*270,0)
			companion.command_time=1.2
			queue_event("heal_cast",0.43333333*0.62,{"owner":p,"role":p.role})
			game.sfx("heal")
		"exusiai":
			var over=s.power>0
			var duration=0.25 if over else 0.4
			p.attack_cd=duration
			animate_attack(p,"attack",duration)
			var count=5 if over else mini(3,s.ammo)
			for i in count:queue_event("shot",0.3*duration+i*(0.025 if over else 0.04),{"owner":p,"role":p.role,"face":p.facing,"damage":9.0 if over else 12.0,"over":over})
			if not over:
				s.ammo-=count
				if s.ammo<=0:
					s.reload_wait=duration
					game.floating(p.position+Vector2(0,-115),"弹匣耗尽 · 换弹",Color("ffe3a3"))
	game.stats.attacks+=1
	if voice_wait<=0 and p.combo==3:speak(p.role,"skill",1)

func tactical(p) -> void:
	var s = state(p.role)
	if s.cooldown>0: return
	if not game.team.spend(p.role):return
	p.plunging=false;p.plunge_buffer=0
	s.cooldown = {"amiya":7.0,"kaltsit":6.0,"texas":5.0,"mizuki":8.0,"exusiai":6.0}[p.role]
	p.skill_time = 0.4
	p.skill_duration=0.4
	p.skill_clip="tactical"
	p.visual.stop()
	p.visual.play("tactical")
	speak(p.role,"skill",2)
	match p.role:
		"amiya":
			var chosen = nearest(p.position,680)
			for i in 4: queue_event("arts",i*0.13,{"pos":p.position+Vector2(0,-95-i*12),"target":chosen,"face":p.facing})
			game.toast("奇美拉术印 · 蓄力术击贯穿并引爆",2)
		"kaltsit":
			ensure_companion()
			var target = nearest(p.position,650)
			var landing = p.position+Vector2(p.facing*220,0)
			if target: landing = target.position+Vector2(-p.facing*35,0)
			companion.position = safe_landing(landing)
			companion.hp = companion.max_hp
			companion.stun = 0
			companion.attack_cd = 0
			area(companion.position,145,38,Vector2(p.facing*180,-130),true,110,"physical","kaltsit",false)
			native("monstr_skill_03_hit",companion.position+Vector2(0,-50),0.55)
			game.sfx("slam")
		"texas":
			var destination = safe_dash(p.position,p.facing*240)
			for offset in [-60,0,60]:
				var sword=fx("sword",destination+Vector2(offset,-155),Vector2(150,40),0.25,Color.WHITE,PI/2)
				sword.rotation = -PI/2
				sword.drift=Vector2(0,470)
			p.position = destination
			p.invincible = maxf(p.invincible,0.35)
			p.dash_cd = 0
			area(destination,170,36,Vector2(p.facing*120,-100),true,110,"arts","texas",false)
			game.sfx("slash")
		"mizuki":
			water_field(p.position+Vector2(p.facing*130,0),235.0,6.0,5.5)
			game.sfx("tide")
		"exusiai":
			s.ammo = 18
			s.reload = 0.8
			s.reload_wait=0
			s.ammo=0
			p.position = safe_dash(p.position,-p.facing*135)
			p.invincible = maxf(p.invincible,0.28)
			p.attack_cd = 0
			fx("dust",p.position+Vector2(0,-12),Vector2(130,70),0.4)
			game.sfx("dash")

func special(p) -> void:
	if state(p.role).burst>0 or state(p.role).power>0: return
	if p.resonance<75:game.toast("爆发需要 75 队伍能量",2);return
	p.plunging=false;p.plunge_buffer=0
	p.resonance -= 75
	p.invincible = maxf(p.invincible,0.7)
	p.skill_time = 0.65
	p.skill_duration=0.65
	p.skill_clip="burst" if p.role=="texas" else "tactical"
	p.visual.stop()
	p.visual.play(p.skill_clip)
	cutin_time = 1.25
	cutin_role = p.role
	cutin_title = {"amiya":"精神迸发","kaltsit":"指令：熔毁","texas":"剑雨 · 缄默","mizuki":"镜花水月","exusiai":"过载模式"}[p.role]
	game.toast(cutin_title,2)
	game.shake = 6
	speak(p.role,"burst",3)
	game.sfx("special")
	var s = state(p.role)
	s.burst = {"amiya":8.0,"kaltsit":9.0,"texas":2.8,"mizuki":6.0,"exusiai":6.0}[p.role]
	match p.role:
		"amiya":
			s.power=8.0
			var aura=native("amiya_skill_03_buff",p.position,1.0)
			aura.follow=p
			aura.owner_role="amiya"
			aura.looping=true
			aura.duration=8.0
			aura.looping=false
		"kaltsit":
			ensure_companion()
			s.power = 9.0
			companion.hp = companion.max_hp
		"exusiai":
			s.power=6.0
			s.reload=0
			s.reload_wait=0
			var halo=native("angle_skill_03_buff",p.position,1.3,p.facing)
			halo.follow=p
			halo.owner_role="exusiai"
			halo.duration=6.0
			halo.z_index=7
		"texas":
			for i in 9: queue_event("swordrain",i*0.28,{"pos":p.position+Vector2(randf_range(-200,200),0)})
		"mizuki":
			water_field(p.position,390.0,20.0,6.0)

func nearest(at: Vector2, distance: float):
	var result = null
	for enemy in game.enemies:
		if valid_enemy(enemy) and enemy.position.distance_to(at)<distance:
			distance = enemy.position.distance_to(at)
			result = enemy
	return result

func safe_landing(at: Vector2) -> Vector2:
	var query = PhysicsRayQueryParameters2D.create(game.world.to_global(at+Vector2(0,-45)),game.world.to_global(at+Vector2(0,180)),1)
	var hit = game.world.get_world_2d().direct_space_state.intersect_ray(query)
	return game.world.to_local(hit.position)-Vector2(0,2) if not hit.is_empty() else game.player.position

func safe_dash(at: Vector2, distance: float) -> Vector2:
	var query = PhysicsRayQueryParameters2D.create(game.world.to_global(at+Vector2(0,-42)),game.world.to_global(at+Vector2(distance,-42)),1)
	var hit = game.world.get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): distance = signf(distance)*maxf(0,absf(game.world.to_local(hit.position).x-at.x)-25)
	return Vector2(clampf(at.x+distance,30,game.level_width-30),at.y)

func resolve_event(event: Dictionary) -> void:
	if event.has("owner") and (not is_instance_valid(event.owner) or event.owner.dead or event.owner.role!=event.role):return
	event_log.append({"type":event.type,"at":game.clock})
	match event.type:
		"texas_cut":
			var p=event.owner
			var at=p.position+Vector2(event.face*52,-40)
			native("texas2_attack_01_start" if event.heavy else "texas2_skill_02_start",at,0.95 if event.heavy else 0.8,event.face,1.8)
			area(p.position+Vector2(event.face*72,0),125,39 if event.heavy else 12,Vector2(event.face*130,-205 if event.heavy else -40),event.heavy,110,"physical","texas")
			game.sfx("slash")

		"heal_cast":
			ensure_companion()
			healing_shot(event.owner,companion,8)
			if event.owner.hp<event.owner.max_hp:healing_shot(event.owner,event.owner,2)
		"tentacle":
			area(event.pos,event.radius,event.damage,Vector2(0,-40),true,110,"physical","mizuki")
		"shot":
			var at=event.owner.position+event.owner.visual.mount()
			var direction=Vector2(event.face,0)
			var air_target=null
			var closest=700.0
			for enemy in game.enemies:
				if not valid_enemy(enemy) or not enemy.flying() or (enemy.position.x-at.x)*event.face<0:continue
				var distance=enemy.position.distance_to(at)
				if distance<closest and absf(enemy.position.y-at.y)<240:air_target=enemy;closest=distance
			if air_target:direction=(air_target.position+Vector2(0,-45)-at).normalized()
			game.projectile(at,direction*1250,event.damage,true,Color("ffe5ac"),false,5,"overload" if event.over else "shot")
			native("angle_attack_01_start",at,1.6,event.face,2.0)
			game.sfx("shot")
		"arts":
			var velocity = Vector2(event.face*800,0)
			if valid_enemy(event.target): velocity = (event.target.position+Vector2(0,-48)-event.pos).normalized()*900
			game.projectile(event.pos,velocity,12,true,Color("d4b0ff"),false,12,"mark",false)
			native("amiya_attack_01_start_yuan",event.pos,0.8,event.face)
			game.sfx("arts")
		"swordrain":
			var target = nearest(event.pos,300)
			var at = target.position if target else event.pos
			var sword=fx("sword",at+Vector2(0,-180),Vector2(180,30),0.24,Color.WHITE,-PI/2)
			sword.drift=Vector2(0,600)
			sword.growth=0
			queue_event("swordhit",0.2,{"pos":at})
		"swordhit":
			native("texas2_skill_02_hit",event.pos+Vector2(0,-30),1.1)
			area(event.pos,115,22,Vector2(0,-65),true,110,"arts","texas",false)
			game.sfx("slash")

func impact(bullet: Dictionary, enemy) -> void:
	if bullet.style == "mark": enemy.apply_mark()
	if bullet.style == "arts" and bullet.pierce and enemy.arts_marks>0:
		var damage = enemy.arts_marks*10
		enemy.clear_marks()
		enemy.hit(damage,Vector2(0,-100),true,"arts","amiya")
		fx("electric",enemy.position+Vector2(0,-55),Vector2(170,170),0.5)
	var hit_key={"enemy_bolt":"lazerd_attack_01_hit","enemy_laser":"lazerd_attack_02_hit","shot":"angle_attack_01_hit","overload":"angle_attack_02_hit","mark":"amiya_skill_02_hit"}.get(bullet.style,"amiya_attack_01_hit")
	native(hit_key,bullet.pos,0.9)

func hint(p) -> String:
	var s = state(p.role)
	match p.role:
		"amiya": return "J 蓄力 → 松开释放  %d%%" % int(s.charge*100)
		"kaltsit": return "J 治疗与指令  /  Mon3tr %d%%" % int(100*companion.hp/companion.max_hp) if is_instance_valid(companion) else "J 呼唤 Mon3tr"
		"texas": return "双刀 %d / 3  ·  空中 S+J 下斩  ·  U 闪袭" % p.combo
		"mizuki": return "周身触手  ·  U 留场缠绕  ·  R 潮汐爆发"
		"exusiai": return "换弹中 %.1fs" % s.reload if s.reload>0 else "三连发  %02d / 18  ·  U 滑步补弹" % s.ammo
	return ""


func start_plunge(p) -> void:
	if p.plunging or p.plunge_lock>0:return
	p.plunging=true;p.plunge_elapsed=0;p.plunge_lock=0.5;p.dash_time=0;p.jump_buffer=0
	p.velocity.y=1080;p.attack_cd=0.45
	animate_attack(p,"plunge_prepare",0.12)
	var blade=native("texas2_skill_02_start",p.position+Vector2(0,-25),0.75,p.facing,1.4)
	blade.follow=p;blade.follow_offset=Vector2(0,-25);blade.owner_role="texas"
	game.sfx("slash");game.stats.attacks+=1

func finish_plunge(p,direct_target=null) -> int:
	p.plunging=false;p.plunge_lock=0.3;p.attack_cd=maxf(p.attack_cd,0.18)
	animate_attack(p,"plunge_land",0.18)
	native("texas2_skill_02_hit",p.position+Vector2(0,-20),1.0,p.facing)
	var extra=is_instance_valid(direct_target) and not in_area(direct_target,p.position,145,115)
	var count=area(p.position,145,44,Vector2(p.facing*80,-210),true,115,"physical","texas")
	if extra and valid_enemy(direct_target):direct_target.hit(44,Vector2(p.facing*80,-210),true,"physical","texas");count+=1
	game.sfx("slash")
	if count>0:
		p.velocity.y=-490;p.jumps=1;p.coyote=0;p.jump_age=0.2
		game.shake=maxf(game.shake,3)
	return count
