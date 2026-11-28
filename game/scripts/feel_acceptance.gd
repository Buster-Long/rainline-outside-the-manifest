extends Node
var game: Node
var checks: Array=[]
var failed=false
func _ready() -> void:call_deferred("run")
func wait(t: float) -> void:await get_tree().create_timer(t).timeout
func key(action: String,down: bool) -> void:
 var e=InputEventAction.new();e.action=action;e.pressed=down;Input.parse_input_event(e)
func check(id: String,passed: bool,detail=null) -> void:
 checks.append({"check":id,"pass":passed,"detail":detail})
 if not passed:failed=true
 print("FEEL_CHECK ",id," ",passed," ",detail)
func setup(at: Vector2=Vector2(2230,660),role: int=2) -> void:
 for action in ["left","right","jump","down","attack","parry","interact","dash"]:key(action,false)
 game.selected_role=role;game.practice=true;game.puzzle_states={};game.load_level(0,at)
 game.player.invincible=1000;game.toasts.clear();game.mission.clear_radio()
 for e in game.enemies:e.queue_free()
 game.enemies=[]
 await wait(0.12)
func target(kind: String,at: Vector2,hp: float=500) -> Node2D:
 var e=game.spawn_enemy(kind,at);e.hp=hp;e.max_hp=hp;e.display_hp=hp;e.set_physics_process(false)
 return e
func capture(id: String) -> void:
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw;game.capture(id)
func run() -> void:
 await wait(0.2)
 await setup()
 key("attack",true)
 var whiff_stop=0.0
 for frame in 17:await get_tree().physics_frame;whiff_stop=maxf(whiff_stop,game.hitstop)
 key("attack",false)
 check("whiff_has_no_hitstop",whiff_stop==0 and game.feedback.events.is_empty(),whiff_stop)
 await setup()
 var e=target("sword",Vector2(2340,660))
 key("attack",true);await wait(0.19);key("attack",false)
 check("confirmed_sword_hit_emits_feedback",game.feedback.events.size()>=1 and e.hp<500)
 check("native_hit_shader_active",e.visual.material is ShaderMaterial)
 check("damage_bar_trails_confirmed_damage",e.display_hp>e.hp)
 await capture("01_confirmed_hit")
 await setup()
 e=target("shield",Vector2(2300,660));e.facing=-1
 e.hit(12,Vector2.ZERO,false,"physical","exusiai")
 check("blocked_hit_has_distinct_feedback",game.feedback.events.back().blocked and game.hitstop==0)
 var before_guard=e.hp;e.hit(12,Vector2(80,0),false,"physical","exusiai");var front_damage=before_guard-e.hp
 before_guard=e.hp;e.hit(12,Vector2(-80,0),false,"physical","exusiai")
 check("backstage_shot_uses_real_incoming_side",before_guard-e.hp>front_damage*3,{"front":front_damage,"back":before_guard-e.hp})
 await capture("02_shield_contact")
 await setup()
 e=target("sword",Vector2(2340,660));game.texts.clear()
 e.hit(9,Vector2.ZERO,true,"physical","exusiai");await wait(0.03)
 e.hit(9,Vector2.ZERO,true,"physical","exusiai");await wait(0.03)
 e.hit(9,Vector2.ZERO,true,"physical","exusiai")
 check("burst_damage_aggregates_without_number_cloud",game.texts.size()==1 and game.texts[0].text=="21",game.texts)
 await setup()
 e=target("shield",Vector2(2340,660));e.apply_mark();await wait(0.1)
 check("mark_has_following_native_aura",e.arts_marks==1 and is_instance_valid(e.mark_art) and e.mark_art.follow==e)
 await capture("03_mark_ready")
 var before=e.hp;e.hit(12,Vector2.ZERO,true,"physical","texas")
 check("cross_role_mark_detonates_and_clears_aura",e.arts_marks==0 and before-e.hp>4.0 and not is_instance_valid(e.mark_art))
 await setup(Vector2(2230,370))
 e=target("shield",Vector2(2230,660),48)
 key("down",true);key("attack",true)
 var active=false;var rebound=false
 for frame in 50:
  await get_tree().physics_frame
  active=active or game.player.plunging
  if frame==8:await capture("04a_plunge_descent")
  if active and not game.player.plunging and game.player.velocity.y< -300:rebound=true;break
 key("attack",false);key("down",false)
 check("real_down_attack_plunges_and_rebounds",active and rebound and e.hp<48,{"hp":e.hp,"at":game.player.position,"velocity":game.player.velocity})
 await capture("04_plunge_rebound")
 await setup(Vector2(2230,330))
 e=target("drone",Vector2(2230,540),22)
 key("down",true);key("attack",true)
 var air_bounce=false
 for frame in 30:
  await get_tree().physics_frame
  if e.dead and game.player.velocity.y<0:air_bounce=true;break
 key("attack",false);key("down",false)
 check("plunge_contacts_air_target_before_floor",air_bounce and game.player.position.y<520,game.player.position)
 await capture("04b_aerial_contact")
 await setup(Vector2(2230,390))
 key("down",true);key("attack",true);await wait(0.45);key("attack",false);key("down",false)
 check("missed_plunge_lands_without_free_rebound",not game.player.plunging and game.player.is_on_floor() and game.player.velocity.y>=0,game.player.position)
 await setup(Vector2(2230,390),4)
 key("down",true);key("attack",true);await wait(0.1);key("attack",false);key("down",false)
 check("other_operator_keeps_own_air_attack",not game.player.plunging and game.player.role=="exusiai")
 await setup(Vector2(2230,380))
 key("down",true);key("attack",true);await wait(0.08);key("attack",false);key("down",false)
 key("jump",true);await wait(0.04);key("jump",false)
 check("jump_can_cancel_plunge",not game.player.plunging and game.player.velocity.y<0)
 await setup(Vector2(2760,515))
 key("attack",true);await wait(0.05);key("down",true);key("jump",true);await wait(0.2)
 check("holding_attack_during_drop_does_not_auto_plunge",not game.player.plunging and game.player.position.y>515)
 key("attack",false);key("down",false);key("jump",false)
 await setup(Vector2(2218,660))
 var roof=StaticBody2D.new();roof.collision_layer=1
 var shape=CollisionShape2D.new();var box=RectangleShape2D.new();box.size=Vector2(220,70);shape.shape=box;roof.position=Vector2(2340,505);roof.add_child(shape);game.world.add_child(roof)
 key("jump",true);var high=660.0;var start_x=game.player.position.x
 for frame in 45:await get_tree().physics_frame;high=minf(high,game.player.position.y)
 key("jump",false)
 check("bounded_corner_assist_preserves_jump",game.player.corner_corrections>0 and high<560 and absf(game.player.position.x-start_x)<=9.1,{"high":high,"x":game.player.position.x,"corrections":game.player.corner_corrections})
 await setup(Vector2(1660,660))
 key("right",true);key("jump",true);await wait(0.5);key("jump",false);await wait(0.5);key("right",false)
 check("corner_assist_does_not_cross_sealed_gate",game.player.position.x<1740,game.player.position)
 game.start_practice(2,true);game.player.invincible=1000;await wait(0.2)
 var boss=game.enemies.filter(func(actor):return is_instance_valid(actor) and actor.kind=="boss")[0]
 boss.set_physics_process(false)
 var patterns=[]
 for phase in [1,2,3]:
  boss.phase=phase;boss.sequence_phase=0;var sequence=[]
  for i in [4,5,6][phase-1]:sequence.append(boss.choose_boss_attack())
  patterns.append(sequence)
 check("boss_phases_have_distinct_sequences",patterns==[[0,1,0,3],[2,3,1,0,4],[5,1,3,2,0,4]],patterns)
 var toasts=game.toasts.size();boss.attack_type=3;boss.timer=1.25;boss.start_warning()
 check("boss_uses_visual_cue_without_solution_toast",game.toasts.size()==toasts)
 game.player.position=Vector2(4360,660);game.player.velocity=Vector2.ZERO;game.boss_active=true
 game.industry.activate("ground0");await wait(1)
 check("column_charge_keeps_native_effect",game.industry.grounders[0]>3 and is_instance_valid(game.industry.column_fx[0]))
 await capture("05_energized_column")
 check("column_impact_consumes_charge",game.industry.boss_impact(Vector2(4360,660)) and game.industry.grounders[0]==0)
 var before_discharge=boss.hp
 boss.grounded();boss.set_physics_process(true);await wait(0.1)
 check("charged_contact_deals_visible_true_damage",before_discharge-boss.hp>=40,before_discharge-boss.hp)
 check("boss_break_has_long_counter_window",boss.stun>=3 and boss.vulnerability>=5)
 await capture("06_boss_counter_window")
 var f=FileAccess.open(game.qa_output.path_join("feel_acceptance.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"version":"0.7.1","checks":checks,"manual_playtest":false,"boundary":"Isolated targets, arranged positions, invulnerability and frozen unrelated actors; real input/physics for plunge and corner. Visual review is engine output, not human play."},"\t"))
 print("FEEL_ACCEPTANCE_COMPLETE ",not failed)
 game.request_quit(1 if failed else 0)
