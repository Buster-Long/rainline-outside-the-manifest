extends Node2D

const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy_brain.gd")
const World = preload("res://scripts/world.gd")
const Hud = preload("res://scripts/hud.gd")
const Levels = preload("res://scripts/level_data.gd")
const Visual = preload("res://scripts/actor_visual.gd")
const Combat = preload("res://scripts/combat.gd")
const ROLES = ["amiya","kaltsit","texas","mizuki","exusiai"]
const ROLE_NAMES = ["阿米娅","凯尔希","德克萨斯","水月","能天使"]
const ROLE_DESCS = ["蓄力术印 / 贯穿引爆","Mon3tr协同 / 医疗指令","双刀追击 / 闪袭剑雨","触手控场 / 滞留水域","三连发弹匣 / 持续过载"]
const ROLE_COLORS = [Color("d4b0ff"),Color("9ce7c3"),Color("ff897e"),Color("92cdff"),Color("ffe3a3")]
var mode = "title"
var paused = false
var stage = 0
var level: Dictionary = {}
var level_width = 5550.0
var world: Node2D
var hud: Node2D
var player: CharacterBody2D
var enemies: Array = []
var pickups: Array = []
var bullets: Array = []
var effects: Array = []
var texts: Array = []
var camera_x = 0.0
var camera_lead=0.0
var view_camera: Camera2D
var backdrop: Node2D
var yard_weather: ShaderMaterial
var normal_weather: ShaderMaterial
var basin: Texture2D
var yard_trial=false
var yard_trial_from_entrance=false
var rain_art: Sprite2D
var clock = 0.0
var run_time = 0.0
var shake = 0.0
var flash = 0.0
var hitstop = 0.0
var checkpoint = Vector2(160,660)
var checkpoint_index = 0
var relay_on = false
var boss_active = false
var boss_defeated = false
var tutorial_index = -1
var current_tutorial = ""
var toasts: Array = []
var stats = {"kills":0,"deaths":0,"parries":0,"puzzles":0,"interactions":0,"attacks":0,"damage":0.0}
var records: Array = []
var puzzle_states: Dictionary = {}
var mission: Node2D
var industry: Node2D
var quitting=false
var assist = false
var practice = false
var reduce_motion = false
var music_volume = 0.45
var sound_volume = 0.65
var selected_role = 2
var saved_stage = 0
var has_save = false
var save_data: Dictionary = {}
var bg: Texture2D
var stage_backgrounds: Array=[]
var sound_cache: Dictionary = {}
var sound_players: Array = []
var bgm: AudioStreamPlayer
var rain: AudioStreamPlayer
var font: Font
var title_actor: AnimatedSprite2D
var qa = false
var qa_phase = 0
var qa_timer = 0.0
var qa_log: Array = []
var qa_output = ""
var save_path = "user://rainline_save.json"
var team: Node2D
var combat: Node
var feedback: Node

func _enter_tree() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg in ["--qa","--autoplay","--quiet-test"] or arg.ends_with("-qa") or arg.begins_with("--test-output="):
			AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),true)
			print("RAINLINE_TEST_AUDIO_MUTED ",AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
			return

func _ready() -> void:
	get_tree().auto_accept_quit=false
	get_window().title="雨线：名单之外 · 0.8.2"
	randomize()
	font = load("res://assets/fonts/NotoSansCJKsc-Regular.otf")
	if ResourceLoader.exists("res://assets/backgrounds/rain_city.png"): bg = load("res://assets/backgrounds/rain_city.png")
	for name in ["rain_city","high_viaduct","last_terminal"]:
		stage_backgrounds.append(load("res://assets/backgrounds/%s.png" % name) if ResourceLoader.exists("res://assets/backgrounds/%s.png" % name) else bg)
	register_input()
	if "--qa" in OS.get_cmdline_user_args() or "--autoplay" in OS.get_cmdline_user_args(): save_path="user://rainline_test_save.json"
	if "--route-qa" in OS.get_cmdline_user_args():save_path="user://rainline_route_test_save.json"
	if "--combat-qa" in OS.get_cmdline_user_args():save_path="user://rainline_combat_test_save.json"
	if "--mizuki-qa" in OS.get_cmdline_user_args():save_path="user://rainline_mizuki_test_save.json"
	if "--native-qa" in OS.get_cmdline_user_args():save_path="user://rainline_native_test_save.json"
	if "--motion-qa" in OS.get_cmdline_user_args():save_path="user://rainline_motion_test_save.json"
	if "--environment-qa" in OS.get_cmdline_user_args():save_path="user://rainline_environment_test_save.json"
	if "--autoplay" in OS.get_cmdline_user_args():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--role="):save_path="user://rainline_autoplay_%s.json" % arg.trim_prefix("--role=")
	if "--industry-qa" in OS.get_cmdline_user_args():save_path="user://rainline_industry_test_save.json"
	if "--field-qa" in OS.get_cmdline_user_args():save_path="user://rainline_field_test_save.json"
	if "--traversal-qa" in OS.get_cmdline_user_args():save_path="user://rainline_traversal_test_save.json"
	if "--team-qa" in OS.get_cmdline_user_args():save_path="user://rainline_team_test_save.json"
	if "--balance-qa" in OS.get_cmdline_user_args():save_path="user://rainline_balance_test_save.json"
	if "--mission-qa" in OS.get_cmdline_user_args():save_path="user://rainline_mission_test_save.json"
	if "--encounter-qa" in OS.get_cmdline_user_args():save_path="user://rainline_encounter_test_save.json"
	if "--feel-qa" in OS.get_cmdline_user_args():save_path="user://rainline_feel_test_save.json"
	if "--shuttle-qa" in OS.get_cmdline_user_args():
		save_path="user://rainline_shuttle_test.json"
		if "--from-entrance" in OS.get_cmdline_user_args():
			var line="siding" if "--siding" in OS.get_cmdline_user_args() else "straight"
			save_path="user://rainline_entrance_%s_%s.json" % [line,DisplayServer.get_name()]
	load_save()
	world = World.new()
	world.game = self
	add_child(world)
	world.hide()
	view_camera=Camera2D.new()
	view_camera.position=Vector2(720,405)
	view_camera.position_smoothing_enabled=false
	world.add_child(view_camera)
	view_camera.make_current()
	var backdrop_layer=CanvasLayer.new()
	backdrop_layer.layer=-10
	add_child(backdrop_layer)
	backdrop=load("res://scripts/backdrop.gd").new()
	backdrop.game=self
	backdrop_layer.add_child(backdrop)
	title_actor = Visual.new()
	add_child(title_actor)
	title_actor.configure(ROLES[selected_role],2.25)
	title_actor.position = Vector2(1070,650)
	title_actor.modulate = Color(0.85,0.96,1)
	var layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)
	setup_audio()
	combat = Combat.new()
	combat.game = self
	add_child(combat)
	feedback=load("res://scripts/combat_feedback.gd").new()
	feedback.game=self;add_child(feedback)
	industry=load("res://scripts/industry.gd").new()
	industry.game=self
	world.add_child(industry)
	team=load("res://scripts/team_skills.gd").new()
	team.game=self
	world.add_child(team)
	mission=load("res://scripts/mission_director.gd").new()
	mission.game=self
	world.add_child(mission)
	var rain_layer=CanvasLayer.new()
	rain_layer.layer=15
	add_child(rain_layer)
	rain_art=Sprite2D.new()
	rain_art.texture=load("res://assets/combat_fx/rain.png")
	rain_art.position=Vector2(720,405)
	rain_art.scale=Vector2(1440,810)/rain_art.texture.get_size()
	var rain_material=ShaderMaterial.new()
	rain_material.shader=load("res://scripts/rain.gdshader")
	normal_weather=rain_material
	yard_weather=ShaderMaterial.new()
	yard_weather.shader=load("res://scripts/yard_rain.gdshader")
	basin=load("res://assets/yard/tidal_basin.png")
	rain_art.material=rain_material
	rain_layer.add_child(rain_art)

	hud.show_menu("title")
	var args = OS.get_cmdline_user_args()
	qa = "--qa" in args
	qa_output = ProjectSettings.globalize_path("user://qa")
	for arg in args:
		if arg.begins_with("--test-output="):qa_output=arg.trim_prefix("--test-output=")
	if qa or "--autoplay" in args:DirAccess.make_dir_recursive_absolute(qa_output)
	if qa:
		qa_timer = 1.0
	if "--autoplay" in args:
		var bot=load("res://scripts/autoplay.gd").new()
		bot.game=self
		bot.process_physics_priority=-100
		add_child(bot)
	print("RAINLINE_READY / 5 operators / 3 chapters / medical escort + shuttle yard 0.8.2 / no rewind")
	if "--yard-trial" in args: start_cargo_trial.call_deferred()
	if "--yard-opening" in args: start_cargo_trial.call_deferred(true)
	if "--shuttle-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/shuttle_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--motion-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/motion_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--native-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/native_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--mizuki-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/mizuki_acceptance.gd").new()
		driver.game=self
		add_child(driver)

	if "--industry-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/industry_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--field-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/field_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--traversal-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/traversal_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--team-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/team_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--balance-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/balance_acceptance.gd").new()
		driver.game=self
		add_child(driver)

	if "--mission-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/mission_acceptance.gd").new()
		driver.game=self
		add_child(driver)
	if "--encounter-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/encounter_playtest.gd").new()
		driver.game=self;driver.process_physics_priority=-100;add_child(driver)
	if "--feel-qa" in args:
		DirAccess.make_dir_recursive_absolute(qa_output)
		var driver=load("res://scripts/feel_acceptance.gd").new();driver.game=self;add_child(driver)

func register_input() -> void:
	var keys = {
		"down":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"jump":[KEY_SPACE,KEY_W,KEY_UP],
		"dash":[KEY_SHIFT,KEY_K],"attack":[KEY_J],"parry":[KEY_Q,KEY_L],
		"special":[KEY_R],"tactical":[KEY_U],"interact":[KEY_F,KEY_ENTER],"pause":[KEY_ESCAPE],
		"support_amiya":[KEY_Z],"support_kaltsit":[KEY_X],"support_texas":[KEY_C],"support_mizuki":[KEY_V],"support_exusiai":[KEY_B],
		"role_0":[KEY_1],"role_1":[KEY_2],"role_2":[KEY_3],"role_3":[KEY_4],"role_4":[KEY_5]
	}
	for action in keys:
		if not InputMap.has_action(action): InputMap.add_action(action)
		for key in keys[action]:
			var event = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack",mouse)
	var pad = {"jump":JOY_BUTTON_A,"attack":JOY_BUTTON_X,"dash":JOY_BUTTON_B,"parry":JOY_BUTTON_LEFT_SHOULDER,"special":JOY_BUTTON_RIGHT_SHOULDER,"tactical":JOY_BUTTON_DPAD_DOWN,"pause":JOY_BUTTON_START,"interact":JOY_BUTTON_DPAD_UP}
	for action in pad:
		var event = InputEventJoypadButton.new()
		event.button_index = pad[action]
		InputMap.action_add_event(action,event)
	for dir in ["left","right"]:
		var event = InputEventJoypadMotion.new()
		event.axis = JOY_AXIS_LEFT_X
		event.axis_value = -1 if dir=="left" else 1
		InputMap.action_add_event(dir,event)

func setup_audio() -> void:
	for cue in ["crossbow","hound","hammer","arts","lancer"]:sound_cache["e_"+cue]=load("res://assets/audio/enemy/%s.mp3" % cue)
	for cue in ["slash","dash","special","hit","hurt","slam","enemy_slash","shot","enemy_shot","jump","switch","parry","perfect","relay","warning"]:
		sound_cache[cue] = load("res://assets/audio/%s.wav" % cue)
	for cue in ["arts","tide","heal","mon3tr"]:
		var path = "res://assets/audio/%s.wav" % cue
		sound_cache[cue] = load(path) if ResourceLoader.exists(path) else sound_cache["special"]
	for i in 16:
		var audio = AudioStreamPlayer.new()
		add_child(audio)
		sound_players.append(audio)
	for cue in ["yard_brake","yard_bell","yard_thunder"]:sound_cache[cue]=load("res://assets/yard/"+cue+".wav")
	bgm = AudioStreamPlayer.new()
	bgm.stream = load("res://assets/audio/ambient_score.wav")
	bgm.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	bgm.stream.loop_end = int(bgm.stream.get_length() * bgm.stream.mix_rate)
	add_child(bgm)
	bgm.play()
	rain = AudioStreamPlayer.new()
	rain.stream = load("res://assets/audio/rain.wav")
	rain.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rain.stream.loop_end = int(rain.stream.get_length() * rain.stream.mix_rate)
	add_child(rain)
	rain.play()
	update_audio()

func update_audio() -> void:
	if bgm: bgm.volume_db = linear_to_db(maxf(0.0001,music_volume)) - 3
	if rain: rain.volume_db = linear_to_db(maxf(0.0001,sound_volume)) - 12

func sfx(cue: String) -> void:
	if not sound_cache.has(cue): return
	for audio in sound_players:
		if not audio.playing:
			audio.stream = sound_cache[cue]
			audio.volume_db = linear_to_db(maxf(0.0001,sound_volume)) - (9 if cue in ["hit","shot"] else 3)
			audio.pitch_scale = randf_range(0.94,1.06)
			audio.play()
			break

func new_game() -> void:
	yard_trial=false
	practice=false
	stats = {"kills":0,"deaths":0,"parries":0,"puzzles":0,"interactions":0,"attacks":0,"damage":0.0}
	records = []
	puzzle_states={}
	run_time = 0
	load_level(0)


func camera_framing(x: float) -> float:
	if stage!=0:return 520.0
	var platform_view=smoothstep(1600,2000,x)*(1.0-smoothstep(2470,2870,x))
	return 520.0+240.0*platform_view

func continue_game() -> void:
	yard_trial=false
	practice=false
	stats = save_data.get("stats",stats)
	records = save_data.get("records",[])
	puzzle_states=save_data.get("puzzle_states",{})
	run_time = save_data.get("run_time",0)
	var yard_state: Dictionary=puzzle_states.get("0",{})
	var station=int(yard_state.get("shuttle_stop",4 if yard_state.get("yard_power",false) else 0))
	if saved_stage==0 and station>0:
		load_level(0,Vector2(preload("res://scripts/yard_layout.gd").STOPS[clampi(station,1,4)]-230,660))
	elif saved_stage==0 and yard_state.get("shuttle_route","")!="":load_level(0,Vector2(2230,660))
	elif saved_stage==0:load_level(0,preload("res://scripts/yard_layout.gd").workshop_spawn(yard_state))
	else:load_level(saved_stage)
	toast("已恢复罗德岛医疗转运行动",3)

func start_practice(index: int, boss_only: bool=false) -> void:
	yard_trial=false
	practice=true
	stats={"kills":0,"deaths":0,"parries":0,"puzzles":0,"interactions":0,"attacks":0,"damage":0.0}
	records=[];puzzle_states={};run_time=0
	if boss_only:puzzle_states["2"]={"solved":true,"selector":0,"fuse":true,"inserted":true,"inlet":0,"route":0,"bleed":2,"serviced":true,"bits":[true,true,true,true,true]}
	load_level(index,Vector2(4200,660) if boss_only else Vector2(160,660))
	if boss_only:
		for enemy in enemies:
			if enemy.kind!="boss":enemy.queue_free()
		enemies=enemies.filter(func(e):return is_instance_valid(e) and e.kind=="boss")
	toast("演练开始",1.6)

func restart_cargo_trial() -> void:
	start_cargo_trial(yard_trial_from_entrance)

func start_cargo_trial(from_entrance: bool=false) -> void:
	yard_trial=true
	yard_trial_from_entrance=from_entrance
	practice=true
	stats={"kills":0,"deaths":0,"parries":0,"puzzles":0,"interactions":0,"attacks":0,"damage":0.0}
	records=[];puzzle_states={} if from_entrance else {"0":{"solved":true}};run_time=0
	load_level(0,Vector2(160 if from_entrance else 2230,660))
	toasts.clear()
	if "--yard-trial" in OS.get_cmdline_user_args() or "--yard-opening" in OS.get_cmdline_user_args():print("YARD_TRIAL_STARTED ",player.position)

func load_level(index: int, spawn: Vector2 = Vector2(160,660)) -> void:
	for enemy in enemies:
		if is_instance_valid(enemy): enemy.queue_free()
	enemies.clear()
	if is_instance_valid(player): player.queue_free()
	bullets.clear()
	effects.clear()
	pickups.clear()
	texts.clear()
	stage = index
	level = Levels.get_level(index)
	level_width = level.width
	bg=stage_backgrounds[stage]
	relay_on = false
	boss_active = false
	boss_defeated = false
	checkpoint = spawn
	checkpoint_index = 0
	for i in level.checkpoints.size():
		if level.checkpoints[i].x <= spawn.x: checkpoint_index = i
	tutorial_index = -1
	current_tutorial = level.tutorials[0][1]
	world.build(level)
	world.show()
	player = Player.new()
	player.game = self
	player.role = ROLES[selected_role]
	player.position = spawn
	world.add_child(player)
	for entry in level.enemies:
		var spawn_key="%s_%s" % [entry[2],entry[0]]
		if stage==0 and spawn_key in puzzle_states.get("0",{}).get("cleared_yard",[]):continue
		var enemy = Enemy.new()
		enemy.kind = entry[2]
		if stage==0:enemy.yard_spawn_key=spawn_key
		enemy.position = Vector2(entry[0],entry[1])
		enemy.game = self
		world.add_child(enemy)
		enemies.append(enemy)
	for i in level.records.size():
		var entry = level.records[i]
		var id = "%d_%d" % [stage,i]
		pickups.append({"pos":Vector2(entry[0],entry[1]),"type":"record","id":id,"title":entry[2],"body":entry[3],"taken":id in records})
	for i in level.heals.size():
		pickups.append({"pos":level.heals[i],"type":"heal","id":"heal_%d" % i,"taken":false})
	camera_x = clampf(spawn.x-camera_framing(spawn.x),0,level_width-1440)
	mode = "play"
	paused = false
	feedback.reset()
	combat.reset()
	team.reset()
	industry.build()
	mission.build()
	rain_art.material=yard_weather if stage==0 else normal_weather
	title_actor.hide()
	hud.clear_menu()
	if stage!=0:toast("0%d / %s" % [stage+1,level.title],3.2)
	write_save()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_instance_valid(team):team.mouse_screen=event.position
	if event.is_action_pressed("pause") and not event.is_echo():
		if mode == "play":
			paused = not paused
			if paused:team.armed=""
			if paused: hud.show_menu("pause")
			else: hud.clear_menu()
		elif hud.menu_mode in ["settings","help","credits","practice","briefing","records"]:
			hud.show_menu("pause" if mode=="play" else "title")
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if mode == "play" and not paused and is_instance_valid(player):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:team.armed="";return
		for role in ROLES:
			if event.is_action_pressed("support_"+role) and not event.is_echo():team.armed=role
			if event.is_action_released("support_"+role) and team.armed==role:
				team.armed="";team.cast(role,team.mouse_target())
		for i in 5:
			if event.is_action_pressed("role_%d" % i):
				if Input.is_key_pressed(KEY_ALT):team.cast(ROLES[i],team.mouse_target())
				else:
					player.switch_role(i)
					selected_role = ROLES.find(player.role)
		if event.is_action_pressed("interact"): interact()
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _process(dt: float) -> void:
	clock += dt
	if rain_art:
		rain_art.visible=mode=="play"
		rain_art.material.set_shader_parameter("camera_x",camera_x)
		if stage==0 and is_instance_valid(mission.dispatch):
			yard_weather.set_shader_parameter("strength",mission.dispatch.rain_strength)
			yard_weather.set_shader_parameter("car_front",mission.dispatch.car.to_global(mission.dispatch.car.HEADLIGHT))
			yard_weather.set_shader_parameter("sky_light",mission.dispatch.lit_sky)
			yard_weather.set_shader_parameter("car_base",mission.dispatch.car.position)
			yard_weather.set_shader_parameter("car_size",Vector2(mission.dispatch.car.WIDTH,mission.dispatch.car.HEIGHT))
			yard_weather.set_shader_parameter("car_pitch",mission.dispatch.car.rotation)
			yard_weather.set_shader_parameter("dock_power",1.0 if mission.dispatch.state.handlamp==2 else 0.0)
			yard_weather.set_shader_parameter("wind",mission.dispatch.wind)
			yard_weather.set_shader_parameter("seconds",mission.dispatch.weather_time)
		else:normal_weather.set_shader_parameter("stage",stage)
	hitstop = maxf(0,hitstop-dt)
	shake = move_toward(shake,0,dt*28)
	flash = move_toward(flash,0,dt)
	for toast_data in toasts: toast_data.time -= dt
	toasts = toasts.filter(func(t):return t.time>0)
	if mode == "play" and not paused:
		run_time += dt
		camera_lead=lerpf(camera_lead,clampf(player.velocity.x*0.22,-78,78),1-exp(-dt*9))
		var target_x = clampf(player.position.x-camera_framing(player.position.x)+camera_lead,0,level_width-1440)
		if boss_active: target_x = 4080
		camera_x = lerpf(camera_x,target_x,1-exp(-dt*10))
		if boss_active: player.position.x = clampf(player.position.x,4110,5490)
		for i in level.checkpoints.size():
			if player.position.x > level.checkpoints[i].x and i > checkpoint_index:
				checkpoint_index = i
				checkpoint = level.checkpoints[i]
				player.hp = minf(player.max_hp,player.hp+5)
				toast("医疗补给点 · 体力恢复",2)
				sfx("relay")
		for i in level.tutorials.size():
			if player.position.x >= level.tutorials[i][0] and i > tutorial_index:
				tutorial_index = i
				current_tutorial = level.tutorials[i][1]
		if stage == 2 and player.position.x > 4130 and not boss_defeated and not boss_active and industry.state.get("solved",false):
			boss_active = true
			mission.say("boss_entry")
			player.resonance = maxf(player.resonance,35)
		for p in pickups:
			if not p.taken and player.position.distance_to(p.pos+Vector2(0,40)) < 70:
				p.taken = true
				if p.type == "heal":
					player.hp = minf(player.max_hp,player.hp+4)
					floating(p.pos,"体力 +4",Color("9ce7c3"))
				else:
					records.append(p.id)
					hud.record_title = p.title
					hud.record_body = p.body
					hud.record_time = 0
					floating(p.pos,"外勤记录 +1",Color("b9d8d1"))
					player.resonance = minf(100,player.resonance+9)
					sfx("relay")
				write_save()
	# The camera moves the rendered view, never the physics world's parent.
	view_camera.position=Vector2(camera_x+720,405)
	if not reduce_motion and not paused and shake>0:view_camera.position+=Vector2(randf_range(-shake,shake),randf_range(-shake*.4,shake*.4))
	if not reduce_motion and not paused and is_instance_valid(feedback):view_camera.position+=feedback.kick
	backdrop.queue_redraw()
	if mode == "title":
		title_actor.pose("idle",1)
		title_actor.position.y = 655+sin(clock*0.7)*5
		title_actor.hide()
	if not paused:
		update_effects(dt)
	hud.queue_redraw()
	queue_redraw()

func _physics_process(dt: float) -> void:
	if mode != "play" or paused or hitstop>0: return
	combat.tick(dt)
	for bullet in bullets:
		var previous = bullet.pos
		bullet.pos += bullet.vel*dt
		bullet.life -= dt
		var query = PhysicsRayQueryParameters2D.create(world.to_global(previous),world.to_global(bullet.pos),17)
		if bullet.get("near_side",false) and stage==0 and is_instance_valid(mission.dispatch):
			query.exclude=[mission.dispatch.car.armor.get_rid()]
		query.hit_from_inside=true
		var obstruction = world.get_world_2d().direct_space_state.intersect_ray(query)
		if not obstruction.is_empty():
			bullet.pos = world.to_local(obstruction.position)
			if obstruction.collider.has_meta("railcar") and is_instance_valid(mission.dispatch) and not bullet.friendly:
				mission.dispatch.car.blocked_shots+=1
				mission.dispatch.hull_impact(8 if bullet.siege else 1,bullet.pos,bullet.siege)
			bullet.life = 0
			if obstruction.collider.has_method("hit"): obstruction.collider.hit(bullet.damage,bullet.vel.normalized()*90)
			combat.fx("spark",bullet.pos,Vector2(45,45),0.15,bullet.color)
			continue
		if bullet.friendly:
			for enemy in enemies:
				if not is_instance_valid(enemy) or enemy.dead or enemy.get_instance_id() in bullet.hits: continue
				var radius = 78 if enemy.kind=="boss" else 47
				if bullet.pos.distance_to(enemy.position+Vector2(0,-65 if enemy.kind=="boss" else -45)) < radius+bullet.radius:
					enemy.hit(bullet.damage,Vector2(signf(bullet.vel.x)*40,0),bullet.pierce,bullet.damage_type,bullet.source_role,bullet.energy_gain)
					combat.impact(bullet,enemy)
					bullet.hits.append(enemy.get_instance_id())
					if not bullet.pierce: bullet.life = 0
		elif is_instance_valid(combat.companion) and combat.companion.visible and combat.companion.hp>0 and bullet.pos.distance_to(combat.companion.position+Vector2(0,-48))<bullet.radius+39:
			combat.companion.hurt(bullet.damage,Vector2.ZERO)
			bullet.life = 0
		elif not player.dead and bullet.pos.distance_to(player.position+Vector2(0,-42)) < bullet.radius+29:
			if player.parry_time>0:
				player.hurt(bullet.damage,Vector2.ZERO)
				bullet.friendly = true
				bullet.vel *= -1.5
				bullet.damage *= 3
				bullet.color = Color("ffe5a3")
			else:
				player.hurt(bullet.damage,Vector2(signf(bullet.vel.x)*160,-90))
				combat.native("lazerd_attack_02_hit",bullet.pos,0.75)
				bullet.life = 0
	bullets = bullets.filter(func(b):return b.life>0)

func spawn_enemy(kind: String,at: Vector2):
	var enemy=Enemy.new()
	enemy.kind=kind
	enemy.position=at
	enemy.game=self
	world.add_child(enemy)
	enemies.append(enemy)
	return enemy

func hazard_on(rect: Rect2) -> bool:
	return fmod(clock+rect.position.x*0.003,4.2)>2.3

func interact() -> void:
	if player.dead: return
	if mission.interact():return
	if industry.interact():return
	for trap in industry.traps:
		if is_instance_valid(trap) and trap.interact():return
	for prop in combat.props:
		if is_instance_valid(prop) and prop.interact(): return
	for mechanism in combat.mechanisms:
		if is_instance_valid(mechanism) and mechanism.has_method("interact") and mechanism.interact():return
	if absf(player.position.x-level.relay.x)<170:
		mission.request_route()
		return
	if absf(player.position.x-level.end)<170:
		if not relay_on:
			toast("医疗专线尚未确认通行",2)
		elif stage<2:
			load_level(stage+1)
		else: finish_game()

func player_died() -> void:
	combat.speak(player.role,"lose",3)
	mode = "dead"
	hud.show_menu("dead")

func retry() -> void:
	var cp = checkpoint
	if stage==0 and is_instance_valid(mission.dispatch) and mission.dispatch.failed:
		var yard=mission.dispatch
		cp=Vector2(yard.Layout.STOPS[yard.leg]-180,660)
		yard.state.hull=maxi(40,int(yard.state.hull_checkpoint))
	load_level(stage,cp)
	toast("返回医疗补给点 · 已完成的设备检修保留",3)

func finish_game() -> void:
	combat.speak(player.role,"win",3)
	mode = "ending"
	paused = false
	sfx("relay")
	write_save(true)
	hud.show_menu("ending")

func to_title() -> void:
	mode = "title"
	bg=stage_backgrounds[0]
	paused = false
	if is_instance_valid(player): player.hide()
	world.hide()
	title_actor.configure(ROLES[selected_role],2.25)
	title_actor.show()
	hud.show_menu("title")

func resume() -> void:
	paused = false
	hud.clear_menu()
	world.show()

func role_name() -> String:
	return ROLE_NAMES[ROLES.find(player.role)] if is_instance_valid(player) else ROLE_NAMES[selected_role]

func role_desc() -> String:
	return ROLE_DESCS[ROLES.find(player.role)] if is_instance_valid(player) else ROLE_DESCS[selected_role]

func role_color() -> Color:
	return ROLE_COLORS[ROLES.find(player.role)] if is_instance_valid(player) else ROLE_COLORS[selected_role]

func select_role(index: int) -> void:
	selected_role = index
	title_actor.configure(ROLES[index],2.25)
	sfx("switch")
	hud.show_menu("title")

func toast(message: String,duration: float=3) -> void:
	toasts.append({"text":message,"time":duration,"duration":duration})
	if toasts.size()>3: toasts.pop_front()

func projectile(pos: Vector2,vel: Vector2,damage: float,friendly: bool,color: Color,pierce: bool=false,radius: float=8,style: String="shot", energy_gain: bool=true,siege: bool=false) -> void:
	var near_side=false
	if stage==0 and is_instance_valid(mission.dispatch):
		var car=mission.dispatch.car
		near_side=Rect2(-car.WIDTH*0.472,-car.HEIGHT*0.95,car.WIDTH*0.944,car.HEIGHT*0.84).has_point(car.to_local(pos)) and not siege
	var bullet={"near_side":near_side,"siege":siege,"energy_gain":energy_gain,"damage_type":"arts" if style in ["arts","mark"] else "physical","source_role":"amiya" if style in ["arts","mark"] else "exusiai" if friendly and style in ["shot","overload"] else "", "pos":pos,"vel":vel,"damage":damage,"friendly":friendly,"color":color,"pierce":pierce,"radius":radius,"life":3.5,"hits":[],"style":style}
	bullets.append(bullet)
	if style in ["enemy_bolt","enemy_laser"]:
		var art=load("res://scripts/enemy_projectile_art.gd").new()
		art.game=self;art.bound=bullet
		world.add_child(art)
	if friendly and style in ["arts","mark"]:
		var art=combat.native("amiya_skill_03_trail" if pierce else "amiya_attack_01_trail",pos,0.8)
		art.bound=bullet
		art.looping=true

func slash(pos: Vector2,color: Color,facing: float,radius: float,combo: int) -> void:
	combat.native("common_cuting_hit_01",pos,1.0,facing)

func burst(pos: Vector2,color: Color,count: int) -> void:
	if not combat: return
	if count>9:combat.native("common_hit_01",pos,0.8)
	else:combat.fx("dust",pos,Vector2(65,35),0.24,Color(color,0.6))

func ghost(pos: Vector2,role: String,facing: float) -> void:
	if not is_instance_valid(player):return
	var tex=player.visual.sprite_frames.get_frame_texture(player.visual.animation,player.visual.frame)
	effects.append({"type":"ghost","pos":pos,"texture":tex,"face":facing,"rotation":player.visual.rotation,"scale":player.visual.base_scale,"life":0.18,"total":0.18})

func draw_snapshot(canvas: Node2D,tex: Texture2D,at: Vector2,face: float,tint: Color,angle: float=0.0) -> void:
	canvas.draw_set_transform(at,angle,Vector2(0.78*face,0.78))
	canvas.draw_texture(tex,Vector2(-192,-288),tint)
	canvas.draw_set_transform(Vector2.ZERO)

func floating(pos: Vector2,message: String,color: Color) -> void:
	texts.append({"pos":pos,"text":message,"color":color,"life":0.9})

func update_effects(dt: float) -> void:
	for fx in effects:
		fx.life -= dt
		if fx.type=="particle":
			fx.pos += fx.vel*dt
			fx.vel.y += 340*dt
	effects = effects.filter(func(f):return f.life>0)
	for t in texts:
		t.life -= dt
		t.pos.y -= dt*36
	texts = texts.filter(func(t):return t.life>0)

func load_save() -> void:
	if FileAccess.file_exists(save_path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if parsed is Dictionary:
			save_data = parsed
			assist = parsed.get("assist",false)
			reduce_motion = parsed.get("reduce_motion",false)
			music_volume = parsed.get("music",0.45)
			sound_volume = parsed.get("sound",0.65)
			saved_stage = clampi(parsed.get("stage",0),0,2)
			has_save = parsed.get("started",false) and not parsed.get("complete",false)

func write_save(complete: bool = false) -> void:
	if practice:return
	var state = {"version":4,"assist":assist,"reduce_motion":reduce_motion,"music":music_volume,"sound":sound_volume,"stage":stage,"stats":stats,"records":records,"puzzle_states":puzzle_states,"run_time":run_time,"started":mode!="title","complete":complete}
	if mode=="title" and not save_data.is_empty():
		for key in ["stage","stats","records","puzzle_states","run_time","started","complete"]: state[key]=save_data.get(key,state[key])
	var file = FileAccess.open(save_path,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(state))
	save_data = state
	saved_stage = stage
	has_save = state.started and not state.complete

func draw_background(canvas: Node2D) -> void:
	var cam = camera_x if mode!="title" else clock*12
	var basin_mix=smoothstep(850,1570,cam) if stage==0 and mode in ["play","dead"] and basin else 0.0
	if bg and basin_mix<1.0:
		var h = 900.0
		var w = bg.get_width()*h/bg.get_height()
		var x = -(w-1440.0)*0.5-fmod(cam*0.055,w)
		for offset in [-w,0.0,w]: canvas.draw_texture_rect(bg,Rect2(x+offset,-90,w,h),false,Color(0.86,0.92,0.96))
		canvas.draw_rect(Rect2(0,0,1440,810),Color(0.01,0.05,0.09,0.13))
		canvas.draw_rect(Rect2(0,0,1440,810),Color(0.29,0.36,0.41,0.12))
	if basin_mix>0:
		var scale_factor=810.0/basin.get_height()
		var painted_width=basin.get_width()*scale_factor
		var scroll=clampf((cam-1000.0)/8300.0,0.0,1.0)
		canvas.draw_texture_rect(basin,Rect2(-((painted_width-1440)*(0.36+0.64*scroll)),0,painted_width,810),false,Color(Color("cbd7de"),basin_mix))
	if stage==0 and mode=="play" and is_instance_valid(mission.dispatch):
		var d=mission.dispatch
		if d.lit_sky>0.005:
			var x=d.storm_x-cam
			canvas.draw_texture_rect(d.STORM,Rect2(x-125,-22,265,222),false,Color(0.87,0.94,1.0,minf(1,d.lit_sky*1.4)))
	canvas.draw_rect(Rect2(0,745,1440,70),Color(0.02,0.07,0.11,0.6))
	if stage==1 and mode=="play": canvas.draw_rect(Rect2(0,0,1440,810),Color(0.08,0.1,0.25,0.10))
	if stage==2 and mode=="play": canvas.draw_rect(Rect2(0,0,1440,810),Color(0.2,0.09,0.02,0.08))

func draw_front(canvas: Node2D) -> void:
	# All coordinates in the presentation plane; no collision or camera side effects.
	if mode in ["play","dead","ending"]:
		var offset = Vector2(-camera_x,0)
		for bullet in bullets:
			if bullet.style in ["arts","mark","enemy_bolt","enemy_laser"]:continue
			var at = bullet.pos+offset
			var arts = bullet.style in ["arts","mark"]
			var tex = Combat.NativeFX.texture_for("lightning" if arts else ("shock" if bullet.style=="shock" else "shot"))
			canvas.draw_set_transform(at,bullet.vel.angle(),Vector2.ONE)
			var size = Vector2(65,65) if arts else (Vector2(85,75) if bullet.style=="shock" else Vector2(56,16 if bullet.friendly else 25))
			if arts:
				canvas.draw_texture_rect(Combat.NativeFX.texture_for("arts_light"),Rect2(-85,-8,100,16),false,bullet.color)
				var cell=tex.get_size()/2
				var frame=int(clock*22)%4
				canvas.draw_texture_rect_region(tex,Rect2(-size/2,size),Rect2(Vector2(frame%2,frame/2)*cell,cell),bullet.color)
			else:canvas.draw_texture_rect(tex,Rect2(-size/2,size),false,bullet.color)
			canvas.draw_set_transform(Vector2.ZERO)
		for fx in effects:
			if fx.type=="ghost":draw_snapshot(canvas,fx.texture,fx.pos+offset,fx.face,Color(0.35,0.8,1,fx.life/fx.total*0.3),fx.rotation)
		for text_data in texts:
			canvas.draw_string(font,text_data.pos+offset,text_data.text,HORIZONTAL_ALIGNMENT_CENTER,-1,21,Color(text_data.color,clampf(text_data.life*2,0,1)))

func capture(label: String) -> void:
	var img=get_viewport().get_texture().get_image()
	if img and not img.is_empty(): img.save_png(qa_output.path_join(label+".png"))

func _save_capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	if img and not img.is_empty(): img.save_png(qa_output.path_join(label+".png"))

func stop_audio() -> void:
	# Stop active loop/playback references before releasing their cached streams.
	for audio in sound_players:
		if is_instance_valid(audio):
			audio.stop()
			audio.stream=null
	if is_instance_valid(mission) and is_instance_valid(mission.dispatch) and is_instance_valid(mission.dispatch.car):
		var wheels=mission.dispatch.car.wheels
		wheels.stop()
		wheels.stream=null
	for audio in [bgm,rain]:
		if is_instance_valid(audio):
			audio.stop()
			audio.stream=null
	if is_instance_valid(combat) and is_instance_valid(combat.voice):
		combat.voice.stop()
		combat.voice.stream = null

func request_quit(code: int=0) -> void:
	if quitting:return
	quitting=true
	qa=false
	paused=true
	stop_audio()
	if is_instance_valid(team):team.release_cursor()
	# Playback stop commands are consumed by the audio thread, so release them
	# before shutting down the tree rather than only during tree destruction.
	await get_tree().process_frame
	if DisplayServer.get_name()=="headless":OS.delay_msec(70)
	else:await get_tree().create_timer(0.12).timeout
	get_tree().quit(code)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:request_quit()

func _exit_tree() -> void:
	stop_audio()
	Visual.frame_cache.clear()
	Visual.manifest.clear()
	sound_cache.clear()
