extends Node
const PrefabFX=preload("res://scripts/prefab_fx.gd")
const Tendril=preload("res://scripts/mizuki_tendril.gd")
const NativeFX=preload("res://scripts/native_fx.gd")

var game: Node
var checks: Array=[]
var failed=false
var recording=false
var frame_count=0
var video_time=0.0

func _ready() -> void:
	call_deferred("run")

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func check(label: String,condition: bool,detail=null) -> void:
	checks.append({"check":label,"pass":condition,"detail":detail})
	if not condition:failed=true
	print("NATIVE_CHECK ",label," ",condition," ",detail)

func prepare(role: String) -> void:
	for action in ["attack","right","left","jump"]:Input.action_release(action)
	game.selected_role=game.ROLES.find(role)
	game.load_level(0,Vector2(870,660))
	game.player.invincible=100
	game.player.resonance=100
	for enemy in game.enemies:
		enemy.stun=1000
		enemy.hp=50000
		enemy.max_hp=50000
	await wait(0.2)

func capture(label: String) -> void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(game.qa_output.path_join("05_"+label+".png"))

func _process(dt: float) -> void:
	if not recording or DisplayServer.get_name()=="headless" or "--write-movie" in OS.get_cmdline_args():return
	video_time+=dt
	if video_time<0.05:return
	video_time-=0.05
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(game.qa_output.path_join("frames/%05d.png" % frame_count))
	frame_count+=1

func jump_event(pressed: bool) -> void:
	var event=InputEventAction.new()
	event.action="jump"
	event.pressed=pressed
	Input.parse_input_event(event)

func run() -> void:
	await wait(0.4)
	DirAccess.make_dir_recursive_absolute(game.qa_output.path_join("frames"))
	recording=true
	for role in game.ROLES:
		await prepare(role)
		game.player.position=Vector2(350,660)
		var v=game.player.visual
		for clip in ["jump_begin","air_rise","air_fall","land","hurt","dash"]:
			check(role+"_"+clip,v.sprite_frames.has_animation(clip))
		Input.action_press("right")
		jump_event(true)
		await wait(0.06)
		check(role+"_jump_launch_pose",v.animation=="jump_begin",v.animation)
		await capture(role+"_launch")
		await wait(0.19)
		check(role+"_jump_rise_pose",v.animation=="air_rise",v.animation)
		await capture(role+"_rise")
		jump_event(false)
		Input.action_release("right")
		await wait(0.26)
		check(role+"_jump_fall_pose",v.animation=="air_fall",v.animation)
		await wait(0.65)
	await prepare("texas")
	var p=game.player
	var target=game.enemies[0]
	target.position=p.position+Vector2(170,0)
	var hp=target.hp
	game.combat.attack(p)
	check("texas_no_early_damage",target.hp==hp)
	check("texas_queued_at_native_events",game.combat.events.size()==2 and is_equal_approx(game.combat.events[0].wait,0.26666668/0.93333333*0.36))
	Input.action_press("attack")
	await wait(0.065)
	await wait(0.17)
	check("texas_native_double_events",game.combat.event_log.filter(func(e):return e.type=="texas_cut").size()==2,game.combat.event_log)
	check("texas_double_total24",is_equal_approx(hp-target.hp,24),hp-target.hp)
	await capture("texas_double_cut")
	await wait(0.85)
	Input.action_release("attack")
	game.combat.tactical(p)
	await wait(0.3)
	p.resonance=100
	p.special()
	await wait(0.7)
	await capture("texas_swordrain")
	await prepare("exusiai")
	p=game.player
	Input.action_press("attack")
	await wait(0.055)
	check("exusiai_waits_for_muzzle_event",game.bullets.is_empty())
	await wait(2.5)
	Input.action_release("attack")
	check("exusiai_reload_started_after_last_shot",game.combat.state("exusiai").reload>0)
	check("exusiai_reload_pose",p.visual.animation=="reload",p.visual.animation)
	await capture("exusiai_reload")
	Input.action_press("right")
	await wait(0.16)
	check("exusiai_reload_move_pose",p.visual.animation=="reload_move",p.visual.animation)
	await capture("exusiai_reload_move")
	Input.action_release("right")
	await wait(1.4)
	check("exusiai_magazine_refilled",game.combat.state("exusiai").ammo==18)
	p.resonance=100
	p.special()
	Input.action_press("attack")
	Input.action_press("left")
	await wait(0.7)
	var halo=null
	for child in game.world.get_children():
		if child is PrefabFX and child.key=="angle_skill_03_buff":halo=child
	check("exusiai_native_overload_follows",is_instance_valid(halo) and halo.position.distance_to(p.position)<8 and halo.scale.x<0)
	await capture("exusiai_overload")
	p.switch_role(2)
	await wait(0.08)
	check("overload_removed_when_switching_role",not game.world.get_children().any(func(c):return c is PrefabFX and c.key=="angle_skill_03_buff"))
	Input.action_release("left")
	Input.action_release("attack")
	await wait(0.4)
	await prepare("kaltsit")
	p=game.player
	var summon=game.combat.companion
	summon.hp=40
	summon.stun=100
	summon.position=p.position+Vector2(300,0)
	Input.action_press("attack")
	await wait(0.19)
	Input.action_release("attack")
	check("kaltsit_does_not_heal_on_button",summon.hp==40)
	await wait(0.13)
	check("kaltsit_healing_projectile_in_flight",game.combat.heals.size()>0 and summon.hp==40)
	await capture("kaltsit_healing_flight")
	await wait(0.6)
	check("kaltsit_heals_only_on_arrival",summon.hp==48,summon.hp)
	await capture("kaltsit_healing_arrival")
	game.combat.tactical(p)
	await wait(0.16)
	p.resonance=100
	p.special()
	await wait(0.3)
	await capture("kaltsit_mon3tr")
	await prepare("mizuki")
	Input.action_press("attack")
	await wait(0.28)
	await capture("mizuki_native_attack")
	Input.action_release("attack")
	game.combat.tactical(game.player)
	await wait(0.8)
	game.player.resonance=100
	game.player.special()
	await wait(0.8)
	await capture("mizuki_field")
	check("mizuki_original_upright_tentacles_present",game.world.get_children().any(func(c):return c is Tendril and is_zero_approx(c.rotation)))
	check("mizuki_no_horizontal_tentacle_strip",not game.world.get_children().any(func(c):return c is NativeFX and c.texture==game.combat.NativeFX.texture_for("water")))
	await prepare("amiya")
	Input.action_press("attack")
	await wait(0.9)
	await capture("amiya_charge")
	Input.action_press("left")
	await wait(0.08)
	check("amiya_charge_mount_turns_with_actor",game.world.get_children().filter(func(c):return c is PrefabFX and c.key=="amiya_skill_02_buff").all(func(c):return c.position.x<=game.player.position.x+1 and c.scale.x<0))
	Input.action_release("left")
	Input.action_release("attack")
	await wait(0.1)
	await capture("amiya_arts")
	game.combat.tactical(game.player)
	await wait(0.4)
	game.player.resonance=100
	game.player.special()
	await wait(0.4)
	await prepare("texas")
	p=game.player
	p.invincible=0
	var attacker=game.spawn_enemy("sword",p.position+Vector2(100,0))
	attacker.position=p.position+Vector2(100,0)
	attacker.facing=-1
	attacker.strike()
	await wait(0.06)
	check("enemy_hit_uses_own_common_effect",game.world.get_children().any(func(c):return c is PrefabFX and c.key=="common_enemy_hit_01"))
	check("enemy_hit_does_not_borrow_texas_cut",not game.world.get_children().any(func(c):return c is PrefabFX and c.key.begins_with("texas2_")))
	await capture("enemy_hits_ally")
	await wait(0.4)
	recording=false
	var file=FileAccess.open(game.qa_output.path_join("native_acceptance.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"manual_playtest":false,"rendered_frames":frame_count,"note":"Arranged states for repeatable visual and timing checks; not human playtesting."},"\t"))
	game.request_quit()
