extends RefCounted

static func get_level(index: int) -> Dictionary:
	var levels = [
		{
			"title":"七号货站", "subtitle":"BLACKOUT / FREIGHT YARD", "width":5550, "relay":Vector2(5070,660), "end":5390,
			"platforms":[Rect2(0,660,1265,240),Rect2(1595,660,1845,240),Rect2(420,590,185,24),Rect2(595,520,355,24)],
			"enemies":[],
			"records":[[1320,380,"",""],[3290,380,"",""]],
			"heals":[Vector2(2110,625),Vector2(4030,475)],
			"checkpoints":[Vector2(160,660),Vector2(2230,660),Vector2(3740,660)],
			"hazards":[],
			"lifts":[],
			"gates":[],
			"tactics":[],
			"tutorials":[[0,"A / D 移动 · 空格长短跳 / 二段跳 · S + 空格穿过悬台"],[500,""],[2200,"Q 精准格挡 · J 普攻 · 按住 Z X C V B 瞄准支援"],[2750,""]]
		},
		{
			"title":"高架转运线", "subtitle":"CROSSWIND / UPPER VIADUCT", "width":6250, "relay":Vector2(5700,660), "end":6060,
			"platforms":[Rect2(0,660,1230,240),Rect2(1500,660,1110,240),Rect2(2860,660,1320,240),Rect2(4420,660,1830,240),Rect2(650,525,300,25),Rect2(1080,395,250,25),Rect2(1470,300,340,25),Rect2(1930,435,280,25),Rect2(2400,510,330,25),Rect2(3150,500,310,25),Rect2(3560,350,300,25),Rect2(3980,460,350,25),Rect2(4760,500,300,25),Rect2(5180,385,280,25)],
			"enemies":[[610, 660, "hound"], [800, 660, "rifle"], [1060, 545, "drone"], [1590, 660, "shield"], [1680, 300, "rifle"], [1900, 660, "lancer"], [2160, 660, "rifle"], [2350, 660, "caster"], [2420, 510, "rifle"], [2540, 540, "bomber"], [2980, 660, "hound"], [3090, 660, "sword"], [3230, 660, "shield"], [3340, 660, "rifle"], [3500, 660, "lancer"], [3690, 350, "caster"], [3810, 550, "drone"], [3930, 660, "rifle"], [4000, 660, "sword"], [4540, 660, "hound"], [4700, 660, "shield"], [4760, 500, "rifle"], [4850, 550, "bomber"], [5000, 660, "rifle"], [5260, 385, "caster"], [5360, 385, "rifle"], [5490, 660, "rifle"], [5610, 660, "sword"], [3020, 530, "drone"], [5700, 540, "drone"], [5320, 660, "lancer"]],
			"records":[[1620,260,"",""],[3700,310,"",""]],
			"heals":[Vector2(2460,470),Vector2(4860,460)],
			"checkpoints":[Vector2(160,660),Vector2(1610,660),Vector2(2950,660),Vector2(4500,660)],
			"hazards":[],
			"lifts":[{"id":"viaduct_a","low":Vector2(1560,660),"high":Vector2(1560,435)},{"id":"viaduct_b","low":Vector2(3030,660),"high":Vector2(3030,460)}],
			"gates":[{"id":"viaduct_a","pos":Vector2(2270,660),"puzzle_seal":true}],
			"tactics":[[565, 660, "crate"], [960, 660, "cell"], [4730, 660, "crate"], [5060, 660, "cell"]],
			"tutorials":[[0,""],[4380,"盾卫可绕后应对；能天使擅长对空"],[4800,""]]
		},
		{
			"title":"医疗接驳站", "subtitle":"LAST SIGNAL / DEPARTURE", "width":6550, "relay":Vector2(6040,660), "end":6370,
			"platforms":[Rect2(0,660,1690,240),Rect2(1920,660,1230,240),Rect2(3380,660,3170,240),Rect2(630,510,320,25),Rect2(1090,380,320,25),Rect2(2330,500,310,25),Rect2(2790,360,300,25),Rect2(3650,505,280,25),Rect2(4390,520,210,25),Rect2(5100,490,210,25)],
			"enemies":[[650, 660, "hound"], [790, 660, "shield"], [930, 510, "rifle"], [1050, 660, "rifle"], [1240, 380, "caster"], [1430, 540, "drone"], [1540, 660, "rifle"], [1620, 660, "sword"], [1940, 660, "hound"], [2020, 660, "sword"], [3420, 660, "hound"], [3550, 660, "sword"], [3650, 505, "rifle"], [3760, 505, "caster"], [3880, 660, "shield"], [3950, 550, "drone"], [5000, 660, "boss"], [5700, 660, "rifle"], [5880, 550, "drone"], [6010, 660, "sword"]],
			"records":[[1230,340,"",""],[2910,320,"",""]],
			"heals":[Vector2(2380,460),Vector2(3800,625)],
			"checkpoints":[Vector2(160,660),Vector2(2010,660),Vector2(3500,660),Vector2(4030,660)],
			"hazards":[],
			"lifts":[],
			"gates":[],
			"tactics":[[560, 660, "crate"], [1050, 660, "cell"], [3500, 660, "crate"], [4520, 660, "crate"], [4890, 660, "cell"], [5200, 660, "crate"]],
			"tutorials":[[0,""],[4100,""]]
		}
	]
	var result=levels[clampi(index,0,2)].duplicate(true)
	if index==0: preload("res://scripts/yard_layout.gd").configure(result)
	var story=JSON.parse_string(FileAccess.get_file_as_string("res://data/narrative.json"))
	for i in result.records.size():
		result.records[i][2]=story.records[clampi(index,0,2)][i].title
		result.records[i][3]=story.records[clampi(index,0,2)][i].body
	return result
