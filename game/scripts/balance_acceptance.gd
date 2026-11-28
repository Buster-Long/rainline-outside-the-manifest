extends Node
var game: Node
var samples: Array=[]

func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func action(name: String,on: bool) -> void:
	var e=InputEventAction.new();e.action=name;e.pressed=on;Input.parse_input_event(e)
func run() -> void:
	await wait(0.2)
	for role in game.ROLES:
		for kind in ["shield","caster","drone","hound"]:
			action("attack",false)
			game.selected_role=game.ROLES.find(role)
			game.load_level(0,Vector2(700,660))
			game.player.invincible=1000
			for enemy in game.enemies:enemy.dead=true;enemy.hide()
			for prop in game.combat.props:prop.queue_free()
			game.combat.props.clear()
			var target=game.spawn_enemy(kind,Vector2(830,550 if kind=="drone" else 660))
			target.hp=100000;target.max_hp=100000;target.set_physics_process(false)
			await wait(0.15)
			var energy=game.player.resonance
			action("attack",true)
			for frame in 300:
				if role=="amiya":
					if frame%60==50:action("attack",false)
					elif frame%60==0:action("attack",true)
				await get_tree().physics_frame
			action("attack",false)
			await wait(0.18)
			samples.append({"role":role,"target":kind,"seconds":5.18,"damage":100000-target.hp,"energy_gained":game.player.resonance-energy})
			print("BALANCE_SAMPLE ",JSON.stringify(samples.back()))
	FileAccess.open(game.qa_output.path_join("balance_samples.json"),FileAccess.WRITE).store_string(JSON.stringify({"samples":samples,"manual_playtest":false,"boundary":"Five-second normal attack events against stationary very-high-HP targets; no skills, movement or live enemy attacks. Measures relative damage only, not full combat balance."},"\t"))
	game.request_quit()
