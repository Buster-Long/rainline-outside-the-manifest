extends RefCounted

const STOPS = [2110.0, 5080.0, 7680.0, 9840.0, 12960.0]
const MAINS = Vector2(365,660)
const CHARGER = Vector2(805,520)
const RECEIVER = Vector2(1155,660)
const LOADING_BRIDGE = Rect2(1265,660,330,26)
const STRAIGHT_SIGNAL = Vector2(3370, 420)
const SIDING_SIGNAL = Vector2(3290, 660)
const BRIDGE_HANDLE = Vector2(5630, 454)
const WEIGHT_BED = Vector2(5630, 660)
const LAMP_SOCKET = Vector2(8450, 514)
const BRIDGE_SPAN = Rect2(5780, 660, 225, 150)
const CANOPIES = [Vector2(530,1780),Vector2(2010,3460),Vector2(4720,5790),Vector2(9460,10260),Vector2(12400,13400)]

static func workshop_spawn(state: Dictionary) -> Vector2:
	if state.get("solved",false):return Vector2(1625,660)
	if state.get("inserted",false):return RECEIVER-Vector2(30,0)
	if state.get("fuse",false):return CHARGER+Vector2(60,0)
	if state.get("selector",0)==1:return MAINS+Vector2(31,0)
	return Vector2(160,660)

static func configure(data: Dictionary) -> void:
	data.width = 13600
	data.end = 13450
	data.relay = Vector2(13205,660)
	data.enemies.append_array([
		[3080,660,"sword"], [3430,420,"rifle"], [3730,550,"drone"], [4140,660,"shield"],
		[3960,660,"hound"], [4510,470,"caster"], [4850,660,"sword"],
		[6100,550,"drone"], [6680,660,"sword"],
		[6270,660,"lancer"], [7080,560,"bomber"], [7340,660,"hound"],
		[6880,490,"rifle"], [8010,660,"hound"], [8780,520,"drone"],
		[9080,660,"shield"], [9320,510,"rifle"],[11440,485,"rifle"],[9570,660,"sword"], [10240,365,"caster"], [10840,660,"hound"],
		[11600,660,"shield"], [11920,460,"rifle"], [12580,660,"lancer"], [11990,660,"hound"],[12330,530,"drone"]])
	data.platforms.append_array([
		Rect2(3640,660,2140,240),Rect2(6005,660,2085,240),
		Rect2(8270,660,5330,240),Rect2(2550,515,290,24),Rect2(3200,420,335,22),
		Rect2(3700,527,265,22),Rect2(4410,470,295,22),Rect2(5150,535,220,22),
		Rect2(5460,454,330,22),Rect2(6720,490,285,22),
		Rect2(7480,490,240,22),Rect2(8030,545,170,22),Rect2(8290,514,320,22),
		Rect2(9090,510,310,22),Rect2(9640,480,230,22),Rect2(10130,365,235,22),Rect2(10500,500,245,22),Rect2(11220,485,260,22),Rect2(11730,460,280,22)])
	data.tactics.append_array([[4020,660,"cell"],[6840,660,"cell"],[8960,660,"crate"]])
	data.records[0][0]=2730
	data.records[0][1]=475
	data.records[1][0]=11870
	data.records[1][1]=421
	data.heals=[Vector2(3790,490),Vector2(5560,420),Vector2(7490,455)]
	data.checkpoints=[Vector2(160,660),Vector2(2180,660),Vector2(5100,660),Vector2(7660,660),Vector2(9920,660),Vector2(12690,660)]
	data.tutorials=[[0,""]]

static func lift_profile(x: float, begin: float, flat: float, descend: float, end: float) -> float:
	return smoothstep(begin,flat,x)*(1.0-smoothstep(descend,end,x))

static func rail_y(x: float, siding: bool) -> float:
	if not siding: return 660.0
	return 660.0 - 207.0*lift_profile(x,2426,2720,3670,4320) - 91.0*lift_profile(x,4440,4770,6100,6540) - 98.0*lift_profile(x,6950,7280,8040,8380) - 80.0*lift_profile(x,11550,11880,12260,12590)

static func under_roof(x: float,y: float) -> bool:
	if y < 166: return false
	for span in CANOPIES:
		if x >= span.x and x <= span.y: return true
	return false
