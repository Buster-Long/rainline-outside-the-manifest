extends AnimatableBody2D
var game: Node
var director: Node
var mode="high"
var target_y=417.0
var dropping=false
var landed=false
var release_y=417.0
var descent=0.0
var sprite: Sprite2D
var width=220.0

func _ready() -> void:
 collision_layer=17;collision_mask=1;sync_to_physics=true;z_index=5
 var shape=CollisionShape2D.new();var box=RectangleShape2D.new();box.size=Vector2(width,108)
 shape.shape=box;shape.position.y=-54;add_child(shape)
 sprite=Sprite2D.new();sprite.texture=game.world.art.suspended_load;sprite.scale=Vector2(width,108)/sprite.texture.get_size();sprite.position.y=-54;add_child(sprite)
 if director.state.get("hoist_dropped",false):mode="released";position.y=660;target_y=660;landed=true
 else:
  mode=director.state.get("hoist_mode","low");target_y=625 if mode=="low" else 417;position.y=target_y

func surface() -> Rect2:return Rect2(position-Vector2(width/2,108),Vector2(width,108))

func toggle() -> bool:
 if mode=="released":return false
 if not game.industry.state.get("solved",false):game.industry.respond(position-Vector2(0,120),false,"hoist_no_power");return false
 mode="low" if mode=="high" else "high";target_y=625 if mode=="low" else 417
 director.state.hoist_mode=mode;game.sfx("relay")
 game.stats.interactions=int(game.stats.get("interactions",0))+1
 if mode=="low":director.say("hoist_low")
 game.write_save();return true

func release() -> bool:
 if mode=="released":return false
 mode="released";dropping=true;release_y=position.y;descent=0
 director.state.hoist_dropped=true;game.stats.interactions=int(game.stats.get("interactions",0))+1;game.sfx("slam");director.say("hoist_drop");game.write_save();return true

func _physics_process(dt: float) -> void:
 if game.mode!="play" or game.paused:return
 if dropping:
  descent+=1800*dt;position.y=minf(660,position.y+descent*dt)
  if position.y>=660:
   dropping=false;landed=true;target_y=660
   var damage=lerpf(30,130,clampf((660-release_y)/205.0,0,1))
   game.combat.area(position,180,damage,Vector2(0,-180),true,150,"physical","",false)
   if absf(game.player.position.x-position.x)<125 and absf(game.player.position.y-660)<130:game.player.hurt(9,Vector2(0,-220))
   game.combat.native("common_building_hit_1",position-Vector2(0,12),1.3)
   game.combat.fx("dust",position-Vector2(0,12),Vector2(255,95),0.6,Color(0.72,0.78,0.81,0.65));game.shake=7;game.sfx("slam")
 elif not landed:
  # A moving solid box never lowers onto a player standing beneath it.
  var below=absf(game.player.position.x-position.x)<130 and game.player.position.y>position.y and game.player.position.y-position.y<190
  if target_y<position.y or not below:position.y=move_toward(position.y,target_y,dt*95)
 queue_redraw()
