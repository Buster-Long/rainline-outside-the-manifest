extends Node2D
const Gate=preload("res://scripts/power_gate.gd")
var game: Node
var story: Dictionary={}
var state: Dictionary={}
var radio_queue: Array=[]
var radio: Dictionary={}
var radio_time=0.0
var radio_gap=0.0
var seen: Dictionary={}
var hoist: Node2D
var dispatch: Node2D
var exit_gate: Node2D
var lamps: Array=[]
var ambient: CanvasModulate
var rhodes_logo: Texture2D
var channel=""
var channel_time=0.0
var route_progress=0.0
var yard_fade=0.0
var log: Array=[]

func _ready() -> void:
 story=JSON.parse_string(FileAccess.get_file_as_string("res://data/narrative.json"))
 rhodes_logo=load("res://assets/ui/rhodes_island_official.png")
 ambient=CanvasModulate.new();add_child(ambient)

func build() -> void:
 for child in get_children():
  if child!=ambient:
   remove_child(child)
   child.queue_free()
 dispatch=null;lamps.clear();hoist=null;exit_gate=null;radio_queue.clear();radio={};radio_time=0;radio_gap=0.6;seen.clear();channel="";channel_time=0;route_progress=0
 state=game.puzzle_states[str(game.stage)]
 state.merge({"yard_power":false,"medical_route":false,"memory_solved":false},false)
 game.relay_on=state.medical_route
 yard_fade=1 if state.yard_power else 0
 if game.stage==0:
  hoist=load("res://scripts/mission_hoist.gd").new();hoist.game=game;hoist.director=self;var initial_height=660 if state.get("hoist_dropped",false) else (417 if state.get("hoist_mode","low")=="high" else 625)
  hoist.position=Vector2(3030,initial_height);add_child(hoist)
  dispatch=load("res://scripts/yard_dispatch.gd").new()
  dispatch.game=game;dispatch.mission=self;add_child(dispatch)
  for enemy in game.enemies:
   if state.get("hoist_dropped",false) and absf(enemy.position.x-3030)<150 and absf(enemy.position.y-660)<25:enemy.position.x=3200
 if game.stage==2:
  for x in [4360,5350]:make_lamp(Vector2(x,435))
 if (not game.practice or game.yard_trial) and game.player.position.x<250:
  for entry in story.chapter_intros[game.stage]:radio_queue.append(entry.duplicate())
 log.append({"event":"mission_build","stage":game.stage})

func make_lamp(at: Vector2) -> void:
 var light=PointLight2D.new();var texture=GradientTexture2D.new();var gradient=Gradient.new()
 gradient.set_color(0,Color(1,1,1,0.85));gradient.set_color(1,Color(1,1,1,0))
 texture.gradient=gradient;texture.width=512;texture.height=512;texture.fill=GradientTexture2D.FILL_RADIAL;texture.fill_from=Vector2(0.5,0.5);texture.fill_to=Vector2(0.5,1)
 light.texture=texture;light.texture_scale=1.7;light.position=at;light.color=Color(1,0.84,0.65);light.energy=0.05;light.range_layer_min=0;light.range_layer_max=0
 add_child(light);lamps.append(light)

func say(id: String) -> void:
 if seen.has(id) or not story.events.has(id):return
 seen[id]=true
 if id in ["boss_entry","boss_down","yard_arrival","yard_dark_stop"]:radio_queue.clear();radio={};radio_time=0;radio_gap=0
 for entry in story.events[id]:radio_queue.append(entry.duplicate())
 log.append({"event":"radio","id":id})

func clear_radio() -> void:radio_queue.clear();radio={};radio_time=0

func start_channel(id: String) -> void:
 if id=="yard":return
 if id=="terminal" and game.industry.state.solved:return
 if channel==id:return
 channel=id;channel_time=0;game.sfx("relay")
 game.stats.interactions=int(game.stats.get("interactions",0))+1

func request_route() -> bool:
 if game.stage==2 and not game.boss_defeated:game.toast("接驳站仍受封锁",2);return false
 if not game.industry.state.solved:game.toast("医疗专线尚未接通",2);return false
 if game.stage==0:
  if not state.yard_power:game.toast("短驳车尚未到站",1.5)
  return game.relay_on
 if game.relay_on:return true
 if channel!="route":
  channel="route";route_progress=0;game.sfx("relay")
  game.stats.interactions=int(game.stats.get("interactions",0))+1
 return true

func interact() -> bool:
 var p=game.player.position
 if game.stage==0:
  if dispatch.interact():return true
  if absf(p.y-660)>70:return false
  var station=yard_station()
  if station==0:hoist.toggle();return true
  if station==1:hoist.release();return true
 elif game.stage==2 and absf(p.x-2980)<100 and absf(p.y-660)<70:
  start_channel("terminal");return true
 return false

func yard_station() -> int:
 if absf(game.player.position.y-660)>70:return -1
 var best=-1;var distance=95.0
 if state.get("shuttle_route","")!="":return -1
 for i in 2:
  if hoist.mode=="released":continue
  var d=absf(game.player.position.x-[2620,2780,2880][i])
  if d<distance:best=i;distance=d
 return best

func finish_channel() -> void:
 var done=channel;channel="";channel_time=0
 if done=="terminal":game.industry.solve();say("terminal_power")
 elif done=="route":
  game.relay_on=true;state.medical_route=true;game.player.hp=game.player.max_hp;game.player.resonance=minf(100,game.player.resonance+17.5)
  game.sfx("relay");say("route%d" % game.stage)
 log.append({"event":"channel_complete","id":done});game.write_save()

func sheltered() -> bool:
 return game.stage==0 and preload("res://scripts/yard_layout.gd").under_roof(game.player.position.x,game.player.position.y)

func _process(dt: float) -> void:
 if not is_instance_valid(game.player) or game.mode!="play":ambient.color=Color.WHITE;return
 if game.paused:return
 radio_time=maxf(0,radio_time-dt);radio_gap=maxf(0,radio_gap-dt)
 if radio_time<=0 and not radio.is_empty():radio={};radio_gap=1.1
 if radio.is_empty() and radio_gap<=0 and not radio_queue.is_empty() and not game.combat.voice.playing:
  radio=radio_queue.pop_front();radio_time=5.0
 if game.stage==0:
  if game.player.position.x>2070 and state.get("shuttle_route","")=="":say("yard_train_intro")
  yard_fade=move_toward(yard_fade,1.0 if state.yard_power else 0.0,dt*0.45)
  for i in lamps.size():lamps[i].energy=0.04+0.95*clampf(yard_fade*1.5-i*0.12,0,1)
  ambient.color=Color("dbe5ed").lerp(Color("adbed3"),dispatch.rain_strength*0.72)
 elif game.stage==2:
  ambient.color=Color(0.82,0.85,0.9) if game.boss_active else Color.WHITE
  for i in lamps.size():
   var charged=game.industry.grounders[i]>0
   lamps[i].color=Color(0.5,0.88,1) if charged else Color(1,0.66,0.42)
   lamps[i].energy=lerpf(lamps[i].energy,0.9 if charged else 0.08,1-exp(-dt*7))
 else:ambient.color=Color.WHITE
 if channel!="":
  var at=Vector2(2880,660) if channel=="yard" else Vector2(2980,660) if channel=="terminal" else game.level.relay
  if absf(game.player.position.x-at.x)<260 and absf(game.player.position.y-at.y)<220 and not game.player.dead:
   if channel=="route":route_progress+=dt
   else:channel_time+=dt
  if (route_progress if channel=="route" else channel_time)>=3.6:finish_channel()
 if game.rain:
  var rain_factor=0.1 if sheltered() else 0.22
  if is_instance_valid(dispatch):rain_factor=(0.09 if sheltered() else 0.42)*(0.5+dispatch.rain_strength)
  game.rain.volume_db=lerpf(game.rain.volume_db,linear_to_db(maxf(0.0001,game.sound_volume*rain_factor)),1-exp(-dt*3))
 if game.bgm:
  var nearby=game.enemies.filter(func(e):return is_instance_valid(e) and not e.dead and absf(e.position.x-game.player.position.x)<650).size()
  var gain=0.7 if nearby>2 else 0.42
  game.bgm.volume_db=lerpf(game.bgm.volume_db,linear_to_db(maxf(0.0001,game.music_volume*gain)),1-exp(-dt*1.8))
 queue_redraw()

func furniture(id: String,at: Vector2,height: float,tint: Color=Color.WHITE) -> void:
 if not game.world.native.has(id):return
 var tex=game.world.native[id];var size=tex.get_size()*height/tex.get_height();draw_texture_rect(tex,Rect2(at-Vector2(size.x/2,size.y),size),false,tint)

func lamp(at: Vector2,on: bool) -> void:
 var tex=game.world.art.control_on if on else game.world.art.control_off
 draw_texture_rect_region(tex,Rect2(at-Vector2(12,15),Vector2(24,28)),Rect2(0,0,72,84),Color.WHITE if on else Color(0.5,0.58,0.64))

func _draw() -> void:
 if game.mode not in ["play","dead"] or state.is_empty():return
 if game.stage==0:
  for area in [Vector2(530,1780),Vector2(2010,3460)]:
   var x=area.x
   while x<area.y:
    var w=minf(370,area.y-x)
    draw_texture_rect_region(game.world.surface_textures.warehouse_wallpaper,Rect2(x,25,w,115),Rect2(0,515,648*w/370,487),Color(0.29,0.36,0.4))
    x+=w
  for x in range(2010,3450,120):draw_texture_rect(game.world.native.elite_ceiling_01,Rect2(x,140,120,19),false,Color(0.6,0.67,0.72))
  for x in [2010,3440]:furniture("shuttle_frame_01",Vector2(x,660),510,Color(0.47,0.54,0.58))
  draw_texture_rect(rhodes_logo,Rect2(2310,100,44,38),false,Color(0.74,0.84,0.87,0.76))
  draw_string(game.hud.display_font,Vector2(2363,118),"RHODES ISLAND",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color(0.72,0.82,0.85,0.76))
  draw_string(game.font,Vector2(2363,137),"医疗转运侧线",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(0.67,0.8,0.83,0.76))
  if is_instance_valid(hoist):
   draw_texture_rect(game.world.art.crane_track,Rect2(2860,161,340,25),false,Color(0.8,0.85,0.88))
   if hoist.mode!="released":
    for x in [2950,3110]:draw_texture_rect(game.world.art.crane_stem,Rect2(x-5,183,10,maxf(0,hoist.position.y-108-183)),false,Color(0.65,0.72,0.76))
  furniture("shuttle_console_01",Vector2(2620,660),72,Color(0.72,0.84,0.87))
  draw_texture_rect(game.world.art.control_on if hoist.mode=="released" else game.world.art.control_off,Rect2(2767,584,26,76),false,Color(0.95,0.85,0.74))
  # Signals now live beside the physical turnout.



  var labels=[[2620,"天车控制"],[2780,"应急脱钩"],[2880,"侧线电源"]]
  var nearest=yard_station()
  if nearest>=0:
   var item=labels[nearest]
   draw_string(game.font,Vector2(float(item[0])-40,550),"F · "+item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d9e8e8"))
 elif game.stage==2:
  furniture("Airship_controldesk_01",Vector2(2980,660),112,Color(0.75,0.83,0.86));lamp(Vector2(2980,530),game.industry.state.solved)
  if absf(game.player.position.x-2980)<95 and absf(game.player.position.y-660)<70:draw_string(game.font,Vector2(2925,515),"F · 站务终端",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d9e8e8"))
 if channel!="":
  var at=Vector2(2880,508) if channel=="yard" else Vector2(2980,510) if channel=="terminal" else game.level.relay-Vector2(0,215)
  var progress=route_progress if channel=="route" else channel_time
  for i in 4:lamp(at+Vector2((i-1.5)*28,0),progress>i*0.9)
