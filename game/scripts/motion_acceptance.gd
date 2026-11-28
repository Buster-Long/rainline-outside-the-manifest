extends Node

var game: Node
var results: Array = []
var samples: Array = []
var sample_case = ""
var baseline = false

func _ready() -> void:
	baseline = "--baseline" in OS.get_cmdline_user_args()
	call_deferred("run")

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func key(action: String, down: bool) -> void:
	var event = InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)

func frames(count: int) -> void:
	for i in count:await get_tree().physics_frame

func check(label: String,condition: bool,detail=null) -> void:
	results.append({"case":label,"pass":condition,"detail":detail})
	print("MOTION_CHECK ",label," ",condition," ",detail)

func setup(at: Vector2) -> void:
	for action in ["jump","right","left","dash","down","attack"]:
		if InputMap.has_action(action): key(action,false)
	game.selected_role = 2
	game.load_level(0,at)
	game.player.invincible = 100
	for enemy in game.enemies: enemy.set_physics_process(false)
	await wait(0.15)

func measure(label: String, minimum: float, at: Vector2, hold: float=0.5) -> void:
	await setup(at)
	var start = game.player.position.y
	sample_case = label
	key("jump",true)
	await wait(hold)
	key("jump",false)
	await wait(0.6)
	var peak = start
	for row in samples:
		if row.case==label: peak=minf(peak,row.y)
	results.append({"case":label,"rise":start-peak,"expected_minimum":minimum,"pass":start-peak>=minimum})

func _physics_process(_dt: float) -> void:
	if sample_case!="" and is_instance_valid(game.player):
		samples.append({"case":sample_case,"frame":Engine.get_physics_frames(),"x":game.player.position.x,"y":game.player.position.y,"vy":game.player.velocity.y,"floor":game.player.is_on_floor()})

func run() -> void:
	await wait(0.2)
	await measure("full_jump",150,Vector2(160,660))
	await measure("short_jump",65,Vector2(160,660),0.075)
	await measure("jump_through_catwalk",150,Vector2(900,660))
	await setup(Vector2(160,660))
	sample_case="input_during_hitstop"
	game.hitstop=0.12
	key("jump",true)
	await wait(0.017)
	key("jump",false)
	await wait(0.5)
	var rise=0.0
	for row in samples:
		if row.case==sample_case:rise=maxf(rise,660-row.y)
	results.append({"case":sample_case,"rise":rise,"pass":rise>65})
	await setup(Vector2(160,660))
	sample_case="jump_during_dash"
	key("dash",true)
	await wait(0.05)
	key("dash",false)
	key("jump",true)
	await wait(0.3)
	key("jump",false)
	await wait(0.4)
	rise=0
	for row in samples:
		if row.case==sample_case:rise=maxf(rise,660-row.y)
	results.append({"case":sample_case,"rise":rise,"pass":rise>130})
	if not baseline:
		await setup(Vector2(160,660))
		var accepted=0
		for i in 20:
			var before=game.player.launch_count
			key("jump",true)
			key("jump",false)
			await frames(4)
			if game.player.launch_count==before+1:accepted+=1
			await frames(38)
		check("20_discrete_short_presses",accepted==20,{"accepted":accepted,"total":20})
		await setup(Vector2(160,660))
		key("jump",true)
		await frames(12)
		key("jump",false)
		await frames(3)
		key("jump",true)
		await frames(4)
		key("jump",false)
		var launches=game.player.launch_count
		key("jump",true)
		await frames(2)
		key("jump",false)
		check("two_jumps_and_third_rejected",launches==2 and game.player.launch_count==2,game.player.launch_count)
		await setup(Vector2(160,490))
		game.player.jumps=2
		game.player.velocity.y=350
		for i in 90:
			if game.player.position.y>620:break
			await frames(1)
		key("jump",true)
		await frames(1)
		key("jump",false)
		await frames(10)
		check("landing_input_buffer",game.player.launch_count==1 and game.player.velocity.y<0,{"launches":game.player.launch_count,"y":game.player.position.y,"vy":game.player.velocity.y})
		await setup(Vector2(1770,660))
		key("right",true)
		for i in 30:
			if game.player.position.x>1819:break
			await frames(1)
		key("jump",true)
		await frames(2)
		key("right",false)
		key("jump",false)
		check("edge_grace_uses_first_jump",game.player.jumps==1 and game.player.velocity.y<0,{"x":game.player.position.x,"jumps":game.player.jumps})
		await setup(Vector2(900,660))
		key("jump",true)
		await frames(30)
		key("jump",false)
		await frames(35)
		check("single_jump_lands_on_142px_catwalk",game.player.is_on_floor() and absf(game.player.position.y-518)<2,game.player.position.y)
		key("down",true)
		key("jump",true)
		await frames(2)
		key("jump",false)
		key("down",false)
		await frames(40)
		check("drop_through_and_restore_collision",game.player.is_on_floor() and game.player.position.y>650 and game.player.get_collision_mask_value(6),game.player.position.y)
		await setup(Vector2(160,660))
		key("right",true)
		await frames(20)
		var release_x=game.player.position.x
		key("right",false)
		await frames(10)
		check("ground_release_stops_under_10px",game.player.position.x-release_x<10 and absf(game.player.velocity.x)<1,game.player.position.x-release_x)
		key("right",true)
		await frames(12)
		key("right",false)
		key("left",true)
		await frames(9)
		check("direction_change_in_8_active_frames",game.player.velocity.x< -330,game.player.velocity.x)
		key("left",false)
	var data={"baseline":baseline,"boundary":"Arranged starts and inactive enemies; ordinary action events for movement. Measures specific input/trajectory behavior, not human feel.","results":results,"samples":samples}
	FileAccess.open(game.qa_output.path_join("motion_baseline.json" if baseline else "motion_current.json"),FileAccess.WRITE).store_string(JSON.stringify(data,"\t"))
	print("MOTION_RESULTS ",JSON.stringify(results))
	await game.request_quit()
