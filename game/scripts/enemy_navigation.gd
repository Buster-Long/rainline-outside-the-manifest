extends RefCounted

var body: CharacterBody2D
var game: Node
var jump_cooldown=0.0
var airborne=false
var air_goal=Vector2.ZERO
var air_age=0.0
var landed=0.0
var jumps_started=0
var last_surface=-1
var route: Array=[]
var path_time=0.0
var path_target=-1
var path_from=-1
var waiting_reason=""
var jump_speed=860.0
var air_speed=285.0
var drop_time=0.0
var actual_speed=0.0
var hop_targets: Array=[]

func setup(actor,context) -> void:
 body=actor;game=context
 jump_speed=740.0 if body.kind=="shield" else 920.0 if body.kind=="hound" else 860.0
 air_speed=260.0 if body.kind=="shield" else 335.0 if body.kind=="hound" else 285.0

func tick(dt: float) -> void:
 jump_cooldown=maxf(0,jump_cooldown-dt);path_time-=dt;landed=maxf(0,landed-dt)
 drop_time=maxf(0,drop_time-dt)
 body.set_collision_mask_value(6,drop_time<=0)
 if airborne:
  air_age+=dt
  if body.is_on_floor() and air_age>0.15:airborne=false;landed=0.14

func surface(at: Vector2) -> int:
 var chosen=-1;var best=48.0
 var platforms=navigation_surfaces()
 for i in platforms.size():
  var r: Rect2=platforms[i]
  var d=absf(r.position.y-at.y)
  if at.x>=r.position.x-20 and at.x<=r.end.x+20 and d<best:chosen=i;best=d
 return chosen

func navigation_surfaces() -> Array:
 var platforms=game.world.platforms.duplicate()
 if is_instance_valid(game.mission.hoist):platforms.append(game.mission.hoist.surface())
 return platforms

func reachable(a: Rect2,b: Rect2) -> bool:
 var rise=a.position.y-b.position.y
 if rise>jump_speed*jump_speed/3600.0-12:return false
 if rise < -340:return false
 var gap=maxf(0,maxf(b.position.x-a.end.x,a.position.x-b.end.x))
 var flight=(jump_speed+sqrt(maxf(0,jump_speed*jump_speed-3600*rise)))/1800.0
 return gap+58<air_speed*flight

func find_path(start: int,finish: int) -> Array:
 if start<0 or finish<0:return []
 var platforms=navigation_surfaces()
 var visited={start:-1};var queue=[start]
 while not queue.is_empty():
  var current=queue.pop_front()
  if current==finish:break
  for i in platforms.size():
   if visited.has(i) or i==current:continue
   if reachable(platforms[current],platforms[i]):visited[i]=current;queue.append(i)
 if not visited.has(finish):return []
 var path=[finish];var cursor=finish
 while cursor!=start:cursor=int(visited[cursor]);path.push_front(cursor)
 return path

func ray(a: Vector2,b: Vector2,mask: int=17) -> Dictionary:
 var query=PhysicsRayQueryParameters2D.create(a,b,mask)
 query.exclude=[body.get_rid()]
 return body.get_world_2d().direct_space_state.intersect_ray(query)

func clear_shot(target) -> bool:
 var hit=ray(body.global_position+Vector2(0,-60),target.global_position+Vector2(0,-48))
 return hit.is_empty() or body.is_train_target(target) and hit.collider.has_meta("railcar")

func closed_door(goal: Vector2):
 var doors=[]
 if is_instance_valid(game.industry.gate):doors.append(game.industry.gate)
 if is_instance_valid(game.mission.exit_gate):doors.append(game.mission.exit_gate)
 for m in game.combat.mechanisms:
  if is_instance_valid(m) and "opened" in m:doors.append(m)
 var dir=signf(goal.x-body.position.x)
 var chosen=null;var distance=INF
 for door in doors:
  if door.opened:continue
  var d=(door.position.x-body.position.x)*dir
  if d>0 and d<distance and d<absf(goal.x-body.position.x)+40:
   if door.sealed or absf(body.position.y-door.position.y)<220:chosen=door;distance=d
 return chosen

func jump(at: Vector2) -> void:
 if jump_cooldown>0 or not body.is_on_floor():return
 if not ray(body.global_position+Vector2(0,-95),body.global_position+Vector2(0,-155)).is_empty():return
 body.velocity.y=-jump_speed
 airborne=true;air_goal=at;air_age=0;jump_cooldown=0.7;jumps_started+=1
 hop_targets.append([at.x,at.y])
 game.combat.fx("dust",body.position+Vector2(0,-4),Vector2(65,22),0.25,Color(0.75,0.82,0.84,0.35))

func steer(destination: Vector2,speed: float,dt: float) -> float:
 waiting_reason=""
 var goal=destination
 var door=closed_door(goal)
 if door!=null:
  var direction=signf(goal.x-body.position.x)
  goal=Vector2(door.position.x-direction*90,body.position.y)
  if (goal.x-body.position.x)*direction<12:waiting_reason="closed_door";return 0.0
 if airborne and not body.is_on_floor():
  if absf(air_goal.x-body.position.x)<8:return 0.0
  return signf(air_goal.x-body.position.x)*air_speed
 var from=surface(body.position)
 var to=surface(goal)
 if body.is_on_floor() and from>=0:last_surface=from
 elif from<0:from=last_surface
 if path_time<=0 or from!=path_from or to!=path_target:
  path_time=0.45;path_from=from;path_target=to;route=find_path(from,to)
 if route.size()>1 and body.is_on_floor():
  var platforms=navigation_surfaces()
  var a: Rect2=platforms[from]
  var b: Rect2=platforms[int(route[1])]
  var dir=signf(b.get_center().x-body.position.x)
  var land_x=clampf(body.position.x,b.position.x+32,b.end.x-32)
  if b.position.y>a.position.y+50 and a.size.y>=100:
   # A solid suspended load cannot be dropped through like a one-way catwalk.
   # Leave its edge toward the target, then land on the lower floor.
   land_x=clampf(a.end.x+60 if goal.x>body.position.x else a.position.x-60,b.position.x+32,b.end.x-32)
  var launch_x=clampf(land_x,a.position.x+30,a.end.x-30)
  if absf(a.position.y-b.position.y)<8 and maxf(b.position.x-a.end.x,a.position.x-b.end.x)<8:return signf(land_x-body.position.x)*speed
  if b.position.y>a.position.y+50 and body.position.x>b.position.x+30 and body.position.x<b.end.x-30 and a.size.y<100:
   drop_time=0.28;body.set_collision_mask_value(6,false);body.velocity.y=120
   airborne=true;air_goal=Vector2(land_x,b.position.y);air_age=0
   return 0
  if absf(body.position.x-launch_x)>18:return signf(launch_x-body.position.x)*speed
  jump(Vector2(land_x,b.position.y))
  return signf(land_x-body.position.x)*air_speed
 var dx=goal.x-body.position.x
 if absf(dx)<16:return 0
 var dir=signf(dx)
 if body.is_on_floor():
  # An explicit wait pose replaces walking against a wall every frame.
  var wall=ray(body.global_position+Vector2(0,-42),body.global_position+Vector2(dir*65,-42))
  if not wall.is_empty():
   var high=ray(body.global_position+Vector2(0,-195),body.global_position+Vector2(dir*105,-195))
   if high.is_empty():
    jump(body.position+Vector2(dir*170,0))
    if airborne:return dir*air_speed
   waiting_reason="obstacle";return 0
  var floor_probe=ray(body.global_position+Vector2(dir*42,-12),body.global_position+Vector2(dir*42,75),33)
  if floor_probe.is_empty():waiting_reason="edge";return 0
  for trap in game.industry.traps:
   if is_instance_valid(trap) and (trap.warning or trap.active) and absf(trap.position.y-body.position.y)<18 and (trap.position.x-body.position.x)*dir>0 and absf(trap.position.x-body.position.x)<trap.area.x/2+85:
    waiting_reason="hazard";return 0
 return dir*speed

func record_motion(previous: Vector2,dt: float) -> void:
 actual_speed=absf(body.position.x-previous.x)/maxf(dt,0.001)
