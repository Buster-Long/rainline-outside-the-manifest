extends Node2D

var game: Node
var font: Font
var menu: Control
var menu_mode = ""
var avatar: Dictionary = {}
var illustrations: Dictionary = {}
var record_title = ""
var record_body = ""
var record_time = 0.0
var margin = 62.0
var selected_record=0
const INK = Color("eeeeee")
const MUTED = Color("a4a9ac")
const ACCENT = Color("00bde7")

func _ready() -> void:
	font = load("res://assets/fonts/NotoSansCJKsc-Regular.otf")
	for id in game.ROLES:
		avatar[id] = load("res://assets/portraits/%s_avatar.png" % id)
		illustrations[id] = load("res://assets/portraits/%s_art.png" % id)
	menu = Control.new()
	menu.size = Vector2(1440,810)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu)

func _process(dt: float) -> void:
	if not game.paused: record_time = maxf(0,record_time-dt)

func text(at: Vector2,message: String,size: int=22,color: Color=INK) -> void:
	draw_string(font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func rule(at: Vector2,width: float,color: Color=MUTED) -> void:
	draw_line(at,at+Vector2(width,0),color,1,true)

func _draw() -> void:
	if not game or not font: return
	game.draw_front(self)
	if game.mode=="title": draw_title()
	elif game.mode in ["play","dead"]: draw_game()
	elif game.mode=="ending": draw_ending()
	if menu_mode=="practice":
		draw_rect(Rect2(0,0,1440,810),Color(0.018,0.028,0.04,0.94))
		text(Vector2(465,170),"关卡演练",43,Color.WHITE)
		text(Vector2(466,216),"演练使用独立进度。随时按 1—5 切换干员。",19,MUTED)
	if menu_mode in ["pause","dead","settings","help","credits","briefing","records"]:
		draw_rect(Rect2(0,0,1440,810),Color(0.015,0.035,0.045,0.89 if menu_mode in ["pause","dead"] else 0.98))
		if menu_mode=="pause":
			text(Vector2(170,160),"行动暂停",58)
			text(Vector2(173,201),"RHODES ISLAND / FIELD OPERATION",18,MUTED)
			if not game.records.is_empty():
				var last=str(game.records.back()).split("_")
				var memory=game.mission.story.records[int(last[0])][int(last[1])]
				text(Vector2(700,255),"外勤记录 / "+memory.title,25,Color("d7ded9"))
				wrapped(Vector2(700,305),memory.body,18,Color("c3d3d3"),580,30)
			else:text(Vector2(700,260),"医疗组正在等待前方的通行信号。",26,Color("a7cdd0"))
			text(Vector2(700,455),"按 Esc 返回行动",20,MUTED)
		elif menu_mode=="dead":
			var lost_car=game.stage==0 and is_instance_valid(game.mission.dispatch) and game.mission.dispatch.failed
			text(Vector2(170,170),"医疗车失去动力" if lost_car else "外勤组失去联系",60)
			text(Vector2(173,213),"RHODES ISLAND / REDEPLOYMENT",18,ACCENT)
			text(Vector2(170,285),"司机已紧急制动。重新部署后，从上一站继续护送。" if lost_car else "从最近的医疗补给点重新出发。",26,MUTED)
		elif menu_mode=="settings":
			text(Vector2(170,150),"线路设置",52)
			text(Vector2(173,193),"AUDIO / ACCESSIBILITY",18,MUTED)
			text(Vector2(185,265),"音乐",24)
			text(Vector2(185,335),"音效与雨声",24)
			text(Vector2(185,431),"辅助模式：承受伤害降低，精准格挡窗口更长。",22,MUTED)
			text(Vector2(185,514),"减弱画面震动，同时柔化货场雷光。",22,MUTED)
			text(Vector2(185,582),"F11 切换全屏 · Esc 返回 · 设置自动保存",19,MUTED)
		elif menu_mode=="briefing": draw_briefing()
		elif menu_mode=="records": draw_records()
		elif menu_mode=="help": draw_help()
		elif menu_mode=="credits": draw_credits()

func draw_title() -> void:pass

func draw_game() -> void:pass

func draw_help() -> void:
	text(Vector2(150,125),"行动手册",50)
	text(Vector2(154,165),"READ THE CIRCUIT. CREATE AN OPENING. RESTORE THE LINE.",18,MUTED)
	var rows=[
		["移动 / 跳跃","A D / 方向键 · 空格二段跳，短按跳得更低"],
		["攻击 / 技能","J 独立普攻；U 主控技能；U、R、支援共享队伍能量"],
		["空中战斗","德克萨斯空中按住 S 后按 J 下斩；空格或冲刺可取消"],
		["设备 / 解谜","F 与附近设备交互；观察设备与场景的变化"],
		["后台支援","按住 Z X C V B 瞄准，松开呼叫对应后台干员；右键取消"],
		["格挡 / 爆发","Q / L 短窗口精准格挡 · 75 队伍能量按 R 释放爆发"],
		["切换 / 交互","1—5 切人 · F 操作天车、供电柜、医疗专线和出口"],
		["存档 / 重试","自动记录区域和外勤记录 · 失败后从本区检查点重来"],
		["手柄","左摇杆移动 · A 跳跃 X 攻击 B 冲刺"],
		["手柄进阶","LB 格挡 · RB 爆发 · 十字键下战术，上交互"]
	]
	for i in rows.size():
		var y=226+i*48
		text(Vector2(155,y),rows[i][0],20,Color("a6d6d7"))
		text(Vector2(375,y),rows[i][1],20,INK)
		rule(Vector2(155,y+15),1110,Color("213c48"))

func draw_credits() -> void:
	text(Vector2(160,145),"制作与资源",50)
	var lines=[
		"雨线：名单之外 / RAINLINE: OUTSIDE THE MANIFEST",
		"非商业《明日方舟》同人；原创假想事件，与官方剧情无关。",
		"角色、敌人、家具原始美术归其原权利人；来源与转换记录随工程提供。",
		"独立制作：游戏设计、工业解谜、关卡、程序、界面与侧视资源重组。",
		"角色骨架经 PixiJS / pixi-spine 离线烘焙；Godot 运行时读取序列帧。",
		"阿米娅：默认服装；凯尔希与 Mon3tr：遗石；德克萨斯：缄默德克萨斯。",
		"水月与能天使采用已取得的战斗模型。移动使用原生 Move，猎犬使用原生 Run。",
		"渲染与游戏引擎：Godot Engine。第三方工具许可证见 docs。",
		"参赛提交前，须按具体赛事核对同人素材、生成美术与原创性条款。"
	]
	for i in lines.size():text(Vector2(165,230+i*43),lines[i],22 if i==0 else 20,INK if i<2 else MUTED)

func wrapped(at: Vector2,message: String,size: int,color: Color,width: float,spacing: float) -> int:
	var lines: Array=[]
	var line=""
	for character in message:
		if character=="\n":lines.append(line);line="";continue
		if line!="" and font.get_string_size(line+character,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			lines.append(line);line=""
		line+=character
	lines.append(line)
	for i in lines.size():text(at+Vector2(0,i*spacing),lines[i],size,color)
	return lines.size()

func draw_briefing() -> void:
	text(Vector2(155,132),"行动简报 / 名单之外",43)
	text(Vector2(159,171),"RHODES ISLAND / PATIENT TRANSFER",18,ACCENT)
	var rows=game.mission.story.briefing
	for i in rows.size():
		var y=244+i*86
		text(Vector2(159,y),rows[i][0],20,Color("8ac8d0"))
		wrapped(Vector2(290,y),rows[i][1],21,INK,970,30)
		rule(Vector2(159,y+60),1100,Color("35444d"))

func collected_records() -> Array:
	return game.save_data.get("records",[]) if game.mode=="title" else game.records

func draw_records() -> void:
	text(Vector2(155,132),"罗德岛外勤档案",43)
	text(Vector2(159,172),"FIELD REPORTS / "+str(collected_records().size())+" OF 6",18,ACCENT)
	var stage=selected_record/2
	var index=selected_record%2
	var entry=game.mission.story.records[stage][index]
	if "%d_%d" % [stage,index] not in collected_records():
		text(Vector2(565,267),"尚未找到这份记录",26,MUTED)
		return
	text(Vector2(565,238),["七号货站","高架转运线","医疗接驳站"][stage],18,ACCENT)
	text(Vector2(565,288),entry.title,31)
	rule(Vector2(565,315),695,Color("4e646b"))
	wrapped(Vector2(565,365),entry.body,23,Color("dae3e3"),690,39)
	text(Vector2(565,616),"罗德岛医疗部 · 病历交接附件",18,MUTED)

func draw_ending() -> void:
	var ending=game.mission.story.ending
	draw_rect(Rect2(0,0,1440,810),Color(0.015,0.035,0.045,0.94))
	text(Vector2(130,112),"罗德岛医疗部 / 转运报告",20,Color("a1dfcb"))
	text(Vector2(120,224),ending.heading,64)
	text(Vector2(126,305),ending.subheading,38)
	rule(Vector2(130,350),1150,Color("3b6168"))
	text(Vector2(132,399),ending.report,23,Color("c2d9d4"))
	text(Vector2(132,439),ending.reply,23,Color("c2d9d4"))
	text(Vector2(132,480),ending.all_records if game.records.size()==6 else ending.some_records,20,MUTED)
	var columns=[
		["行动用时",format_time(game.run_time)],
		["设备互动",str(game.stats.get("interactions",0))],
		["精准格挡",str(game.stats.parries)],
		["外勤记录",str(game.records.size())+" / 6"],
		["重新部署",str(game.stats.deaths)]
	]
	for i in columns.size():
		text(Vector2(135+i*243,540),columns[i][0],19,MUTED)
		text(Vector2(135+i*243,592),columns[i][1],38,Color("c5e7d9"))
	text(Vector2(135,637),"主要设施恢复  %d / 3" % game.stats.get("puzzles",0),23,Color("9ee9d9"))
	text(Vector2(135,784),"非商业《明日方舟》同人原创支线",18,MUTED)

func clear_menu() -> void:
	if not menu:return
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()
	menu_mode=""

func button(label: String,rect: Rect2,callback: Callable,primary: bool=false) -> Button:
	var b=Button.new()
	b.text=label
	b.position=rect.position
	b.size=rect.size
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",23)
	for state in ["normal","hover","pressed","focus"]:
		var style=StyleBoxFlat.new()
		style.bg_color = Color("cf806f") if primary else Color("193845")
		if state=="hover" or state=="focus":style.bg_color=style.bg_color.lightened(0.15)
		if state=="pressed":style.bg_color=style.bg_color.darkened(0.15)
		style.border_width_bottom=1
		style.border_color=Color("c3d3c9") if primary else Color("537681")
		style.content_margin_left=18
		style.content_margin_right=18
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",Color("102831") if primary else INK)
	b.add_theme_color_override("font_hover_color",Color("08202b") if primary else Color.WHITE)
	b.pressed.connect(callback)
	menu.add_child(b)
	return b

func show_menu(which: String) -> void:
	clear_menu()
	menu_mode=which
	match which:
		"title":
			button("开始行动  →",Rect2(93,427,310,58),func():game.world.show();game.new_game(),true).grab_focus()
			if game.has_save:button("继续行动 / 0"+str(game.saved_stage+1),Rect2(420,427,260,58),func():game.world.show();game.continue_game())
			button("行动手册",Rect2(93,505,180,48),func():show_menu("help"))
			button("线路设置",Rect2(291,505,180,48),func():show_menu("settings"))
			button("制作与资源",Rect2(489,505,190,48),func():show_menu("credits"))
			for i in 5:
				button(game.ROLE_NAMES[i],Rect2(93+i*119,666,109,48),game.select_role.bind(i),i==game.selected_role)
		"pause":
			button("继续行动",Rect2(174,260,340,56),game.resume,true).grab_focus()
			button("行动简报",Rect2(174,334,340,52),func():show_menu("briefing"))
			button("外勤档案",Rect2(174,404,340,52),func():show_menu("records"))
			button("行动手册",Rect2(174,474,340,52),func():show_menu("help"))
			button("线路设置",Rect2(174,544,340,52),func():show_menu("settings"))
			button("返回标题",Rect2(174,614,340,52),game.to_title)
		"dead":
			button("重新部署  →",Rect2(174,345,360,60),game.retry,true).grab_focus()
			button("开启辅助并重试",Rect2(174,425,360,52),func():game.assist=true;game.retry())
			button("返回标题",Rect2(174,497,360,52),game.to_title)
		"settings":
			for i in 2:
				var slider=HSlider.new()
				slider.position=Vector2(430,242+i*70)
				slider.size=Vector2(520,30)
				slider.min_value=0
				slider.max_value=1
				slider.step=0.01
				slider.value=game.music_volume if i==0 else game.sound_volume
				var index=i
				slider.value_changed.connect(func(value):
					if index==0:game.music_volume=value
					else:game.sound_volume=value
					game.update_audio()
					game.write_save())
				menu.add_child(slider)
			button("辅助模式："+("开" if game.assist else "关"),Rect2(960,397,260,48),func():game.assist=not game.assist;game.write_save();show_menu("settings"))
			button("减弱震动："+("开" if game.reduce_motion else "关"),Rect2(960,480,260,48),func():game.reduce_motion=not game.reduce_motion;game.write_save();show_menu("settings"))
			button("返回",Rect2(180,645,240,50),func():show_menu("pause" if game.mode=="play" else "title"),true)
		"records":
			for i in 6:
				var stage=i/2
				var index=i%2
				var found="%d_%d" % [stage,index] in collected_records()
				var label=game.mission.story.records[stage][index].title if found else "未取得"
				button("%02d / %s" % [i+1,label],Rect2(159,220+i*65,340,51),func():selected_record=i;show_menu("records"),i==selected_record).disabled=not found
			button("返回",Rect2(155,708,240,50),func():show_menu("pause" if game.mode=="play" else "title"),true)
		"help","credits","briefing":
			button("返回",Rect2(155,708,240,50),func():show_menu("pause" if game.mode=="play" else "title"),true).grab_focus()
		"ending":
			button("重新执行转运行动",Rect2(134,674,430,58),game.new_game,true).grab_focus()
			button("返回标题",Rect2(591,674,260,58),game.to_title)
	queue_redraw()

func format_time(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds)/60,int(seconds)%60]
