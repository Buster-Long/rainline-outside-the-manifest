extends Node
var game: Node
var checks: Array=[]

func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func check(id: String,passed: bool,detail=null) -> void:
	checks.append({"check":id,"pass":passed,"detail":detail});print("TEAM_CHECK ",id," ",passed," ",detail)
func prepare(role: String) -> void:
	game.selected_role=game.ROLES.find(role)
	game.load_level(0,Vector2(700,660))
	game.player.invincible=1000
	for enemy in game.enemies:enemy.dead=true;enemy.hide()
	for prop in game.combat.props:prop.queue_free()
	game.combat.props.clear()
	await wait(0.12)
func key(action: String,pressed: bool) -> void:
	var event=InputEventAction.new();event.action=action;event.pressed=pressed;Input.parse_input_event(event)
func capture(label: String) -> void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	game.capture(label)
func aim(at: Vector2) -> void:
	var event=InputEventMouseMotion.new();event.position=game.view_camera.get_canvas_transform()*at
	get_viewport().push_input(event,true)
	await wait(0.04)
func run() -> void:
	await wait(0.25)
	await capture("07_title")
	game.hud.show_menu("practice")
	await capture("07_practice_menu")
	game.hud.show_menu("title")
	game.new_game()
	await prepare("texas")
	check("native_client_cursor",ResourceLoader.exists("res://assets/ui/cursor_small.png") and game.team.cursor_art.get_size()==Vector2(48,48))
	var shield=game.spawn_enemy("shield",Vector2(1200,660));shield.stun=1000
	var caster=game.spawn_enemy("caster",Vector2(1500,660));caster.stun=1000
	var drone=game.spawn_enemy("drone",Vector2(1000,530));drone.stun=1000
	check("armor_counters_small_physical_hits",shield.damage_after_defense(12,"physical")==4)
	check("arts_counters_heavy_armor",shield.damage_after_defense(12,"arts")>shield.damage_after_defense(12,"physical")*2.5)
	check("caster_resists_arts",is_equal_approx(caster.damage_after_defense(20,"arts"),8) and caster.damage_after_defense(20,"physical")==19)
	check("true_damage_bypasses_defenses",shield.damage_after_defense(20,"true")==20 and caster.damage_after_defense(20,"true")==20)
	check("exusiai_air_advantage",is_equal_approx(drone.damage_after_defense(12,"physical","exusiai"),drone.damage_after_defense(12,"physical","texas")*1.4))
	shield.arts_marks=3
	var before=shield.hp
	shield.hit(1,Vector2.ZERO,true,"physical","texas")
	check("cross_operator_mark_combo",shield.arts_marks==0 and before-shield.hp>22,before-shield.hp)
	game.player.resonance=100
	game.combat.tactical(game.player)
	check("main_skill_spends_shared_pool",game.player.resonance==74,game.player.resonance)
	var position_before=game.player.position
	var role_before=game.player.role
	check("background_cast_accepted",game.team.cast("amiya",Vector2(1200,600)))
	check("support_uses_same_pool",game.player.resonance==52,game.player.resonance)
	check("support_preserves_active_operator",game.player.role==role_before and game.player.position==position_before)
	check("support_has_native_actor",game.team.actors.size()==1 and game.team.actors[0].visual.actor_id=="amiya")
	check("support_cooldown_shared_with_main_skill",game.combat.state("amiya").cooldown>6.9)
	var energy=game.player.resonance
	check("cooldown_blocks_double_cast",not game.team.cast("amiya",Vector2(1200,600)) and game.player.resonance==energy)
	game.player.resonance=10
	check("insufficient_energy_cannot_cast",not game.team.cast("mizuki",Vector2(1000,600)) and game.player.resonance==10)
	game.player.resonance=100
	check("range_limit_cannot_spend",not game.team.cast("mizuki",Vector2(2400,600)) and game.player.resonance==100)
	game.player.resonance=74
	game.combat.special(game.player)
	check("burst_requires_75_shared_energy",game.player.resonance==74 and game.combat.state("texas").burst==0)
	game.player.resonance=100
	game.combat.special(game.player)
	check("burst_spends_75_leaves_25",game.player.resonance==25 and game.combat.state("texas").burst>0)
	await wait(0.3)
	for role in game.ROLES:
		await prepare("texas" if role!="texas" else "amiya")
		game.player.resonance=100
		var enemy=game.spawn_enemy("drone" if role=="exusiai" else "shield",Vector2(1100,530 if role=="exusiai" else 660))
		enemy.stun=1000;enemy.hp=10000;enemy.max_hp=10000
		var at=enemy.position+Vector2(0,-40)
		await aim(at)
		key("support_"+role,true)
		await wait(0.12)
		check(role+"_input_arms_preview",game.team.armed==role)
		await capture("07_"+role+"_preview")
		var release_target=game.team.mouse_target()
		key("support_"+role,false)
		await wait(0.3)
		check(role+"_release_casts_native_support",game.team.armed=="" and game.combat.state(role).cooldown>0,{"aim":at,"cast":game.team.log.back().at})
		check(role+"_cast_matches_mouse_x",absf(game.team.log.back().at.x-release_target.x)<2,{"cursor_at_release":release_target,"cast":game.team.log.back().at})
		await capture("07_"+role+"_cast")
		await wait(0.65)
		if role!="kaltsit":check(role+"_support_damage_arrives",enemy.hp<10000,10000-enemy.hp)
		await capture("07_"+role+"_effect")
	await prepare("texas")
	game.player.hp=2;game.player.resonance=100
	check("kaltsit_support_heal_cast",game.team.cast("kaltsit",Vector2(760,610)))
	await wait(0.12)
	check("kaltsit_support_no_instant_heal",game.player.hp==2)
	await wait(2.4)
	check("kaltsit_support_heal_arrivals_halved",game.player.hp==8,game.player.hp)
	await prepare("texas")
	game.player.resonance=100
	var airborne=game.spawn_enemy("drone",Vector2(1000,540));airborne.stun=1000
	game.combat.water_field(Vector2(1000,660),235,6,2)
	var hp=airborne.hp
	await wait(0.8)
	check("water_zone_does_not_hit_air",airborne.hp==hp)
	var f=FileAccess.open(game.qa_output.path_join("team_acceptance.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"manual_playtest":false,"boundary":"Arranged targets and energy for formula, input, cost, effect and healing checks. No claim of full balance or human acceptance."},"\t"))
	game.request_quit(0 if checks.all(func(c):return c.pass) else 1)
