extends Node

const Tendril=preload("res://scripts/mizuki_tendril.gd")
const NativeFX=preload("res://scripts/native_fx.gd")
var game: Node
var checks: Array=[]
var failed=false

func _ready() -> void:
	call_deferred("run")

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func check(label: String,pass_: bool,detail=null) -> void:
	checks.append({"check":label,"pass":pass_,"detail":detail})
	if not pass_:failed=true
	print("MIZUKI_CHECK ",label," ",pass_," ",detail)

func tendrils() -> Array:
	return game.world.get_children().filter(func(c):return c is Tendril and not c.is_queued_for_deletion())

func capture(label: String) -> void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(game.qa_output.path_join(label+".png"))

func run() -> void:
	await wait(0.25)
	game.selected_role=3
	game.load_level(0,Vector2(2700,660))
	game.player.invincible=1000
	var target=game.enemies[0]
	for enemy in game.enemies:
		if enemy!=target:enemy.queue_free()
	game.enemies=[target]
	target.position=game.player.position+Vector2(130,0)
	target.hp=20000
	target.max_hp=20000
	target.stun=1000
	for prop in game.combat.props:prop.queue_free()
	game.combat.props.clear()
	await wait(0.4)
	await capture("00_baseline")
	var hp=target.hp
	Input.action_press("attack")
	await wait(0.29)
	Input.action_release("attack")
	var attack_roots=tendrils()
	check("J_restores_three_original_tentacles",attack_roots.size()==3,attack_roots.size())
	check("J_curl_visible_at_hit",attack_roots.all(func(c):return c.frame>=6 and c.frame<=9),attack_roots.map(func(c):return c.frame))
	check("J_damage_kept",is_equal_approx(hp-target.hp,39),hp-target.hp)
	check("J_no_horizontal_strip",not game.world.get_children().any(func(c):return c is NativeFX and c.texture==NativeFX.texture_for("water")))
	check("J_floor_roots_upright",attack_roots.all(func(c):return is_zero_approx(c.rotation) and absf(c.anchor.y-game.player.position.y)<2))
	await capture("01_J_curl")
	await wait(0.6)
	game.combat.tactical(game.player)
	var u=game.combat.fields[0]
	await wait(0.32)
	check("U_has_four_original_tentacles",tendrils().size()>=4,tendrils().size())
	check("U_reaches_both_field_edges",tendrils().any(func(c):return c.anchor.x<u.pos.x-u.radius*0.85) and tendrils().any(func(c):return c.anchor.x>u.pos.x+u.radius*0.85))
	check("U_slow_still_applies",target.slow_time>0)
	await capture("02_U_open")
	await wait(2.2)
	check("U_persists_after_opening",u.life>2.0 and tendrils().any(func(c):return c.field_owned))
	await capture("03_U_sustain")
	await wait(2.1)
	await capture("04_U_late")
	await wait(1.3)
	check("U_clears_at_end",game.combat.fields.is_empty() and tendrils().is_empty())
	game.player.resonance=100
	game.player.special()
	var r=game.combat.fields[0]
	await wait(0.32)
	check("R_has_larger_field",r.radius>u.radius*1.6)
	check("R_restores_at_least_five_tentacles",tendrils().size()>=5,tendrils().size())
	check("R_visible_roots_are_stronger",tendrils().all(func(c):return c.scale.y>=1.4 and c.modulate.b>=2.3))
	await capture("05_R_open")
	await wait(2.2)
	check("R_persists_after_opening",r.life>3.0 and tendrils().any(func(c):return c.field_owned))
	await capture("06_R_sustain")
	await wait(2.3)
	await capture("07_R_late")
	await wait(1.6)
	check("R_clears_at_end",game.combat.fields.is_empty() and tendrils().is_empty())
	await capture("08_clear")
	var file=FileAccess.open(game.qa_output.path_join("mizuki_051_checks.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"manual_playtest":false,"note":"Arranged target HP/position and player invulnerability, normal input J plus normal ability paths; render review required."},"\t"))
	await game.request_quit(1 if failed else 0)
