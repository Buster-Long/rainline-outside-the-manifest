extends Node

var game: Node
var elapsed=0.0
var jump_timer=0.0
var jump_hold=0.0
var second_jump=0.0
var initialized=false
var marks: Array=[]
var seen_stage=-1
var deaths=0
var initial_x=0.0
var stuck=0.0
var last_x=0.0
var checkpoint_time=0.0
var frames=0
var dash_delay=0.0
var requested: Dictionary={}
var input_presses: Dictionary={}
var finished=false
var test_role=4

func _physics_process(dt: float) -> void:
	if finished:return
	elapsed+=dt
	frames+=1
	if not initialized:
		if elapsed<0.5:return
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--role="): test_role=clampi(int(arg.trim_prefix("--role=")),0,4)
		game.selected_role=test_role
		game.assist=false
		game.new_game()
		initialized=true
		return
	if game.mode=="ending":
		finish(true,"Completed with ordinary inputs; no position/HP/enemy mutation")
		return
	if elapsed>360:
		finish(false,"360 simulated second limit")
		return
	if game.mode=="dead":
		release_inputs()
		deaths+=1
		if deaths>10:finish(false,"More than 10 deaths")
		else:game.retry()
		return
	if game.mode!="play":return
	var p=game.player
	requested.clear()
	if game.stage!=seen_stage:
		marks.append({"stage":game.stage,"at":elapsed,"hp":p.hp,"position":[p.position.x,p.position.y]})
		seen_stage=game.stage
		stuck=0
		last_x=p.position.x
	jump_timer=maxf(0,jump_timer-dt)
	jump_hold=maxf(0,jump_hold-dt)
	second_jump=maxf(0,second_jump-dt)
	dash_delay=maxf(0,dash_delay-dt)
	requested.attack=fmod(elapsed,1.0)<0.82 if p.role=="amiya" else true
	var near=null
	var nearest=10000.0
	for enemy in game.enemies:
		if not is_instance_valid(enemy) or enemy.dead:continue
		var d=enemy.position-p.position
		if absf(d.y)<125 and absf(d.x)<nearest:
			near=enemy
			nearest=absf(d.x)
	var walk=true
	if near and nearest<550 and game.combat.state(p.role).cooldown<=0: requested.tactical=true
	var engagement=500 if p.role in ["amiya","exusiai"] else (110 if p.role=="texas" else (145 if p.role=="mizuki" else 280))
	if near and nearest<engagement and p.is_on_floor():
		walk=false
		if near.state=="windup" and near.timer<0.14 and nearest<360 and p.parry_cd<=0:requested.parry=true
		if p.resonance>99:requested.special=true
		# Reactive jump counters ground pulses without altering actor state.
		if near.kind=="boss" and near.state=="windup" and near.attack_type==0 and near.timer<0.3 and p.is_on_floor():
			requested.jump=true
			jump_hold=0.25
			jump_timer=0.8
	if walk:
		requested.right=true
		if not game.relay_on and p.position.x>game.level.relay.x+70:
			requested.erase("right")
			requested.left=true
		var gap_soon=false
		for prop in game.combat.props:
			if is_instance_valid(prop) and prop.kind=="crate" and prop.position.x-p.position.x>30 and prop.position.x-p.position.x<150 and p.is_on_floor() and jump_timer<=0:
				requested.jump=true
				jump_hold=0.28
				jump_timer=0.9
		if p.is_on_floor():
			var floor_end=0.0
			var step_ahead=false
			for platform in game.level.platforms:
				if absf(platform.position.y-p.position.y)<5 and p.position.x>=platform.position.x-15 and p.position.x<=platform.end.x+15:
					floor_end=maxf(floor_end,platform.end.x)
				var rise=p.position.y-platform.position.y
				var approach=platform.position.x-p.position.x
				if rise>65 and rise<195 and approach>140 and approach<235:step_ahead=true
			gap_soon=floor_end>0 and floor_end-p.position.x<80
			if floor_end>=game.level_width-5:gap_soon=false
			# A platform edge above intact ground is a safe drop, not a gap.
			if p.position.y<620 and game.world.floor_at(floor_end+70):gap_soon=false
			for hazard in game.level.hazards:
				if hazard.position.x-p.position.x<125 and hazard.end.x>p.position.x and absf(hazard.position.y-(p.position.y-12))<45:step_ahead=true
			if (gap_soon or step_ahead) and jump_timer<=0:
				requested.jump=true
				jump_hold=0.18
				second_jump=0.4
				jump_timer=1.1
		if second_jump>0 and second_jump<0.06:
			requested.jump=true
			dash_delay=0.18
			second_jump=0
			jump_hold=0.2
	else:
		if near and p.facing!=signf(near.position.x-p.position.x):requested["right" if near.position.x>p.position.x else "left"]=true
	if jump_hold>0:requested.jump=true
	for bullet in game.bullets:
		if not bullet.friendly and bullet.pos.distance_to(p.position+Vector2(0,-42))<80 and p.parry_cd<=0:requested.parry=true
	if dash_delay>0 and dash_delay<0.025:
		requested.dash=true
		dash_delay=0
	if absf(p.position.x-game.level.relay.x)<130 and p.is_on_floor():requested.interact=fmod(elapsed,0.4)<0.12
	if game.relay_on and p.position.x>game.level.end-140:requested.interact=true
	if absf(p.position.x-last_x)<2 and walk:stuck+=dt
	else:stuck=0
	if stuck>3 and p.is_on_floor():
		requested.jump=true
		jump_hold=0.25
		stuck=0
	last_x=p.position.x
	commit_inputs()
	if frames%600==0:print("AUTOPLAY ",elapsed," stage=",game.stage," x=",p.position.x," hp=",p.hp," kills=",game.stats.kills," y=",p.position.y," near=",near.kind if near else "none"," distance=",nearest," state=",near.state if near else "none")

func finish(success: bool,reason: String) -> void:
	finished=true
	release_inputs()
	var data={"success":success,"reason":reason,"elapsed_simulated_seconds":elapsed,"stages":marks,"deaths":deaths,"stats":game.stats,"input_presses":input_presses,"assist":false,"uses_teleport":false,"mutates_health_or_enemy_hp":false,"manual_playtest":false,"role":game.ROLES[test_role]}
	var file=FileAccess.open(game.qa_output.path_join("continuous_playtest.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"\t"))
	print("AUTOPLAY_COMPLETE ",JSON.stringify(data))
	game.request_quit(0 if success else 1)

func commit_inputs() -> void:
	# Inject only transitions. Re-pressing the same action every physics tick
	# keeps moving Godot's just-pressed timestamp into the following tick.
	for action in ["left","right","attack","jump","dash","parry","special","interact","tactical"]:
		var pressed=bool(requested.get(action,false))
		if pressed==Input.is_action_pressed(action):continue
		var event=InputEventAction.new()
		event.action=action
		event.pressed=pressed
		Input.parse_input_event(event)
		if pressed:input_presses[action]=int(input_presses.get(action,0))+1

func release_inputs() -> void:
	requested.clear()
	commit_inputs()
