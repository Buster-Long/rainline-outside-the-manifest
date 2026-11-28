extends "res://scripts/autoplay.gd"
# This is an automated controller, not human play or a full level completion.
# Only the starting checkpoint/previous puzzle are arranged. After that it
# sends ordinary input, with normal HP, energy, cooldowns and active enemies.
var phase=0
var actions: Array=[]
var pending_support=""
var pulse_time=0.0
var previous_actions: Dictionary={}
var milestones: Array=[]
var use_plunge=false
var dive_press=false

func _physics_process(dt: float) -> void:
 if finished:return
 elapsed+=dt;frames+=1
 if not initialized:
  if elapsed<0.4:return
  for arg in OS.get_cmdline_user_args():
   if arg.begins_with("--role="):test_role=int(arg.trim_prefix("--role="))
  use_plunge="--use-plunge" in OS.get_cmdline_user_args()
  game.selected_role=test_role;game.assist=false;game.practice=false
  game.stats={"kills":0,"deaths":0,"parries":0,"puzzles":0,"interactions":0,"attacks":0,"damage":0.0}
  game.records=[];game.run_time=0;game.puzzle_states={"0":{"solved":true}}
  game.load_level(0,Vector2(2230,660));initialized=true;return
 if game.mode=="dead":finish(false,"Controller died with ordinary health");return
 if game.mode!="play":return
 if elapsed>80:finish(false,"80 simulated second limit");return
 var p=game.player
 if p.position.x>3680:finish(true,"Cargo exit reached with normal inputs and live enemies");return
 requested.clear();requested.attack=true
 jump_timer=maxf(0,jump_timer-dt);jump_hold=maxf(0,jump_hold-dt);second_jump=maxf(0,second_jump-dt);pulse_time=maxf(0,pulse_time-dt)
 var targets=[2620.0,2780.0,2880.0,2880.0,3720.0]
 var target=targets[mini(phase,4)]
 var near=null;var distance=INF
 for enemy in game.enemies:
  if not is_instance_valid(enemy) or enemy.dead:continue
  var d=enemy.position-p.position
  if absf(d.x)<distance and absf(d.y)<180:near=enemy;distance=absf(d.x)
 if phase<3 and absf(p.position.x-target)<38 and absf(p.position.y-660)<25 and p.is_on_floor():
  requested.interact=true;phase+=1;milestones.append({"phase":phase,"time":elapsed,"at":p.position,"hp":p.hp})
 elif phase==3:
  if game.mission.state.yard_power:phase=4;milestones.append({"phase":4,"time":elapsed,"hp":p.hp})
  elif absf(p.position.x-target)>100:requested["right" if p.position.x<target else "left"]=true
 else:
  requested["right" if p.position.x<target else "left"]=true
 # Fire along the route; briefly face a threat behind rather than teleporting.
 if near and distance<130 and near.position.x<p.position.x and phase<3:
  requested.erase("right");requested.left=true
 if p.role=="exusiai" and game.combat.state(p.role).ammo<3 and game.combat.state(p.role).cooldown<=0:requested.tactical=true
 if p.role=="texas" and near and distance<220 and game.combat.state(p.role).cooldown<=0:requested.tactical=true
 if near and near.state=="windup" and near.timer<0.2 and distance<200 and p.parry_cd<=0:requested.parry=true
 var danger=false
 for bullet in game.bullets:
  if not bullet.friendly and bullet.pos.distance_to(p.position+Vector2(0,-42))<150:
   danger=true
   if p.parry_cd<=0:requested.parry=true
 var obstacle=p.is_on_wall() or phase==4 and p.position.x>2850 and p.position.x<3200
 if (phase<4 or p.position.x>3200) and p.position.y<600 and p.is_on_floor():
  requested.down=true;requested.jump=true;jump_hold=0;second_jump=0;jump_timer=1.1
 if p.is_on_floor() and jump_timer<=0 and (danger or obstacle):
  jump_hold=0.25;second_jump=0.3;jump_timer=1.1
 if second_jump>0 and second_jump<0.05:jump_hold=0.22;second_jump=0
 if jump_hold>0:requested.jump=true
 if use_plunge and p.role=="texas" and near and phase<4:
  if p.is_on_floor() and distance<240 and jump_timer<=0:
   requested.jump=true;jump_hold=0.25;jump_timer=0.9
  if dive_press:
   requested.down=true;requested.attack=true;dive_press=false
  elif not p.is_on_floor() and near.position.y-p.position.y>65 and distance<145 and p.plunge_lock<=0:
   requested.down=true;requested.attack=false;dive_press=true
 if pending_support!="":pending_support=""
 elif pulse_time<=0:
  var role=""
  var aim=p.position
  if p.hp<12 and game.team.can_pay("kaltsit"):role="kaltsit"
  elif near and near.kind=="shield" and game.team.can_pay("amiya"):role="amiya";aim=near.position
  elif near and distance<350 and game.team.can_pay("mizuki"):role="mizuki";aim=near.position
  if role!="" and role!=p.role:
   var mouse=InputEventMouseMotion.new();mouse.position=aim-Vector2(game.camera_x,0);Input.parse_input_event(mouse)
   requested["support_"+role]=true;pending_support=role;pulse_time=0.8
 commit_play_inputs()
 if frames%300==0:print("ENCOUNTER_PLAY ",elapsed," phase=",phase," at=",p.position," hp=",p.hp," kills=",game.stats.kills)

func commit_play_inputs() -> void:
 for action in ["left","right","down","attack","jump","dash","parry","special","interact","tactical","support_amiya","support_kaltsit","support_texas","support_mizuki","support_exusiai"]:
  var pressed=bool(requested.get(action,false))
  if bool(previous_actions.get(action,false))==pressed:continue
  var event=InputEventAction.new();event.action=action;event.pressed=pressed;Input.parse_input_event(event)
  previous_actions[action]=pressed
  if pressed:input_presses[action]=int(input_presses.get(action,0))+1

func finish(success: bool,reason: String) -> void:
 finished=true;requested.clear();commit_play_inputs()
 var data={"success":success,"reason":reason,"role":game.player.role,"elapsed_simulated_seconds":elapsed,"milestones":milestones,"position":game.player.position,"hp":game.player.hp,"stats":game.stats,"inputs":input_presses,"live_enemies":game.enemies.filter(func(e):return is_instance_valid(e) and not e.dead).size(),"normal_hp_energy_cooldowns":true,"freezes_enemies":false,"manual_playtest":false,"full_clear":false,"boundary":"Initial checkpoint 2230 and previous local puzzle arranged. Thereafter ordinary inputs only; active enemies, no health/energy/position mutation. Automated controller, not human fun or user acceptance."}
 data.controller_uses_plunge=use_plunge
 var f=FileAccess.open(game.qa_output.path_join("encounter_"+game.player.role+("_plunge" if use_plunge else "")+".json"),FileAccess.WRITE);f.store_string(JSON.stringify(data,"\t"))
 print("ENCOUNTER_COMPLETE ",JSON.stringify(data))
 game.request_quit(0 if success else 1)
