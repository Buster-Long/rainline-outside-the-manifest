extends Node
var game: Node
var flashes: Array=[]
var numbers: Dictionary={}
var stop_cooldown=0.0
var kick=Vector2.ZERO
var events: Array=[]

func reset() -> void:
 flashes.clear();numbers.clear();events.clear();stop_cooldown=0;kick=Vector2.ZERO

func hit(actor,amount: float,damage_type: String,source: String,blocked: bool,heavy: bool) -> void:
 var visible=actor.position.x>game.camera_x-100 and actor.position.x<game.camera_x+1540
 flashes.append({"actor":actor,"age":0.0,"blocked":blocked})
 if actor.visual.material:
  actor.visual.material.set_shader_parameter("hit_color",Color("9db9ca") if blocked else Color.WHITE)
  actor.visual.material.set_shader_parameter("hit_flash",0.8 if blocked else 1.0)
 damage_number(actor,amount,damage_type)
 if not visible:return
 if source!="" and not blocked and (stop_cooldown<=0 or heavy):
  var pause=0.045 if heavy else 0.022 if source in ["texas","mizuki","kaltsit"] else 0.0
  game.hitstop=maxf(game.hitstop,pause);stop_cooldown=0.075
  game.shake=maxf(game.shake,2.6 if heavy else 0.7)
  kick=Vector2(signf(actor.position.x-game.player.position.x)*(2.3 if heavy else 0.65),-0.4)
 if source in ["texas","mizuki","kaltsit",""] and not blocked:
  game.combat.native("common_cuting_hit_01" if source=="texas" else "common_hit_01",actor.position+Vector2(0,-55),0.82 if heavy else 0.48)
 events.append({"type":"hit","target":actor.get_instance_id(),"amount":amount,"heavy":heavy,"blocked":blocked,"source":source})
 if events.size()>150:events.pop_front()

func damage_number(actor,amount: float,damage_type: String) -> void:
 var id=actor.get_instance_id()
 var color=Color("c8a6f5") if damage_type=="arts" else Color("82ecdf") if damage_type=="true" else Color("e9f5ee")
 if numbers.has(id) and numbers[id].window>0:
  var item=numbers[id];item.total+=amount;item.window=0.15
  item.entry.text=str(roundi(item.total));item.entry.life=0.7
  item.entry.pos=actor.position+Vector2(-14,-110)
 else:
  var entry={"pos":actor.position+Vector2(-14,-110),"text":str(roundi(amount)),"color":color,"life":0.7}
  game.texts.append(entry);numbers[id]={"entry":entry,"total":amount,"window":0.15}

func _process(dt: float) -> void:
 if game.paused:return
 stop_cooldown=maxf(0,stop_cooldown-dt);kick=kick.lerp(Vector2.ZERO,1-exp(-dt*32))
 for item in flashes:
  item.age+=dt
  if not is_instance_valid(item.actor):continue
  if item.actor.visual.material:item.actor.visual.material.set_shader_parameter("hit_flash",maxf(0,1-item.age/0.075)*(0.65 if item.blocked else 1.0))
 flashes=flashes.filter(func(f):return f.age<0.075 and is_instance_valid(f.actor))
 for id in numbers:numbers[id].window-=dt
 for id in numbers.keys():
  if numbers[id].window<=0:numbers.erase(id)
