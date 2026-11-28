extends Node
var game: Node
var results: Array=[]

func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func key(action: String,pressed: bool) -> void:
	var event=InputEventAction.new();event.action=action;event.pressed=pressed;Input.parse_input_event(event)
func check(id: String,passed: bool,detail=null) -> void:
	results.append({"check":id,"pass":passed,"detail":detail});print("TRAVERSAL_CHECK ",id," ",passed," ",detail)
func setup(stage: int,at: Vector2) -> void:
	for action in ["right","left","jump","down","attack","interact"]:key(action,false)
	game.load_level(stage,at)
	for enemy in game.enemies:enemy.set_physics_process(false)
	game.player.invincible=1000
	await wait(0.15)
func jump_to(at: Vector2,second: bool=false) -> void:
	key("jump",true)
	for frame in 100:
		var p=game.player
		key("right",p.position.x<at.x-9);key("left",p.position.x>at.x+9)
		if frame==12 and second:key("jump",false)
		if frame==15 and second:key("jump",true)
		if frame==31:key("jump",false)
		await get_tree().physics_frame
		if frame>35 and p.is_on_floor():break
	for action in ["jump","right","left"]:key(action,false)
	await wait(0.1)
func run() -> void:
	await wait(0.25)
	game.new_game()
	await setup(0,Vector2(395,660))
	await jump_to(Vector2(542,590))
	check("first_step_reachable",absf(game.player.position.y-590)<3,game.player.position)
	await jump_to(Vector2(765,520))
	check("charging_gallery_reachable",absf(game.player.position.y-520)<3,game.player.position)
	await setup(1,Vector2(1310,395))
	game.industry.state.inlet=1
	await jump_to(Vector2(1510,300))
	key("right",true);await wait(0.43);key("right",false);await wait(0.1)
	check("service_catwalk_reachable",absf(game.player.position.y-300)<3,game.player.position)
	key("interact",true);await wait(0.03);key("interact",false)
	check("real_F_starts_powered_motor",game.industry.state.serviced)
	await setup(1,Vector2(2320,660))
	await jump_to(Vector2(2500,510))
	check("rain_catwalk_reachable",absf(game.player.position.y-510)<3,game.player.position)
	await setup(2,Vector2(940,510))
	await jump_to(Vector2(1110,380))
	check("terminal_approach_catwalk_reachable",absf(game.player.position.y-380)<3,game.player.position)
	await setup(2,Vector2(2625,500))
	await jump_to(Vector2(2860,360))
	check("upper_balcony_reachable",absf(game.player.position.y-360)<3,game.player.position)
	key("interact",true);await wait(0.03);key("interact",false)
	check("upper_balcony_does_not_solve_memory",not game.industry.state.solved)
	await setup(2,Vector2(3540,660))
	await jump_to(Vector2(3800,505),true)
	check("terminal_exit_catwalk_reachable",absf(game.player.position.y-505)<3,game.player.position)
	await setup(0,Vector2(1230,660))
	await jump_to(Vector2(1605,660),true)
	check("unsolved_puzzle_gate_prevents_accidental_skip",game.player.position.x<1340,game.player.position)
	game.industry.state.solved=true;game.industry.restore_bridge()
	await wait(0.6)
	game.player.position=Vector2(1260,660);game.player.velocity=Vector2.ZERO
	key("right",true);await wait(1.6);key("right",false)
	check("opened_local_gate_and_bridge_are_traversable",game.player.position.x>1600 and game.player.position.y<700,game.player.position)
	await setup(1,Vector2(2520,660))
	await jump_to(Vector2(2920,660),true)
	check("viaduct_gap_jump_reachable",game.player.position.x>2860 and game.player.position.y<700,game.player.position)
	game.puzzle_states={}
	game.start_practice(2,true)
	game.player.invincible=1000
	var boss=game.enemies[0]
	boss.hp=200
	await wait(35)
	var seen=[]
	for attack in boss.attack_log:
		if not attack.type in seen:seen.append(attack.type)
	check("boss_AI_runs_multiple_attacks",boss.attack_log.size()>=6 and seen.size()>=4,{"attacks":boss.attack_log.size(),"kinds":seen})
	check("boss_practice_isolated_from_main_save",game.practice and game.save_path!="")
	FileAccess.open(game.qa_output.path_join("traversal_acceptance.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":results,"manual_playtest":false,"boundary":"Arranged starts, inactive enemies for traversal, real action events. Boss AI runs against an invulnerable arranged target. This is not a full playthrough or human feel acceptance."},"\t"))
	game.request_quit(0 if results.all(func(c):return c.pass) else 1)
