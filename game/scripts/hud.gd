extends "res://scripts/hud_base.gd"

var display_font: Font
var technical_font: Font
var start_texture: Texture2D

func _ready() -> void:
	super._ready()
	display_font=load("res://assets/fonts/Rajdhani-Bold.ttf")
	technical_font=load("res://assets/fonts/Rajdhani-Medium.ttf")
	start_texture=load("res://assets/ui/interlock_start.png")

func latin(at: Vector2,message: String,size: int=20,color: Color=Color.WHITE) -> void:
	draw_string(display_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func technical(at: Vector2,message: String,size: int=18,color: Color=Color.WHITE) -> void:
	draw_string(technical_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func slanted(rect: Rect2,color: Color,cut: float=15) -> void:
	draw_colored_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end-Vector2(cut,0),Vector2(rect.position.x,rect.end.y)]),color)

func draw_title() -> void:
	# Sharp documentary layout, based on the observed official site/client grammar.
	draw_rect(Rect2(0,0,1440,810),Color(0.02,0.025,0.03,0.28))
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(770,0),Vector2(610,810),Vector2(0,810)]),Color(0.025,0.03,0.035,0.88))
	for x in range(0,1440,90):draw_line(Vector2(x,0),Vector2(x,810),Color(1,1,1,0.035),1)
	for y in range(0,810,90):draw_line(Vector2(0,y),Vector2(1440,y),Color(1,1,1,0.035),1)
	draw_rect(Rect2(0,0,1440,5),Color("eeeeee"))
	draw_rect(Rect2(0,5,94,5),Color("00bce6"))
	latin(Vector2(44,52),"RHODES ISLAND //",20)
	technical(Vector2(44,77),"RAILWAY EMERGENCY RESPONSE SYSTEM",13,Color("b4b4b4"))
	draw_line(Vector2(44,99),Vector2(1396,99),Color(1,1,1,0.32),1)
	# Large clipped type is part of the composition, not decoration behind body text.
	latin(Vector2(580,362),"RAINLINE",162,Color(1,1,1,0.06))
	var art=illustrations[game.ROLES[game.selected_role]]
	var h=685.0
	var w=art.get_width()*h/art.get_height()
	draw_texture_rect(art,Rect2(985-w/2,104,w,h),false,Color(0.96,0.98,1))
	draw_rect(Rect2(42,146,52,25),Color("00bde7"))
	technical(Vector2(51,165),"OP. 07",15,Color("12171a"))
	technical(Vector2(111,165),"OUTSIDE THE MANIFEST / ARKNIGHTS FAN GAME",14,Color("c6c8cb"))
	text(Vector2(34,304),"雨线",126,Color.WHITE)
	draw_rect(Rect2(46,336,321,56),Color("eeeeee"))
	text(Vector2(64,378),"名 单 之 外",34,Color("161b20"))
	latin(Vector2(46,446),"RAINLINE",60,Color.WHITE)
	latin(Vector2(48,482),"LEAVE NO PATIENT BEHIND.",25,Color("00c5ef"))
	text(Vector2(313,531),"罗德岛医疗转运",18,Color("d0d3d6"))
	draw_line(Vector2(48,548),Vector2(464,548),Color(1,1,1,0.3),1)
	
	# Operator dossier label floats on an opaque strip, as in the official operator page.
	draw_rect(Rect2(811,615,329,90),Color(0.015,0.02,0.03,0.85))
	draw_rect(Rect2(811,615,5,90),Color("00bde7"))
	technical(Vector2(832,643),"OPERATOR / 0"+str(game.selected_role+1),16,Color("b5b9bd"))
	text(Vector2(831,679),game.ROLE_NAMES[game.selected_role],30,Color.WHITE)
	text(Vector2(811,735),game.ROLE_DESCS[game.selected_role],17,Color("d4d7d8"))
	latin(Vector2(1220,167),"00",78,Color("00bce5"))
	technical(Vector2(1222,191),"SIGNAL / READY",14)
	for i in 18:
		var x=1220+i*8
		draw_rect(Rect2(x,216,2+(i%3),20),Color(1,1,1,0.6 if i%4 else 0.2))
	text(Vector2(49,664),"选择行动干员",16,Color("9da5a8"))
	draw_rect(Rect2(0,760,1440,50),Color(0.015,0.02,0.025,0.94))
	technical(Vector2(43,791),"ARKNIGHTS FAN PROJECT / LOCAL BUILD 0.8.1",13,Color("9ba2a7"))
	text(Vector2(845,791),"非商业同人 · 官方素材归原权利人",15,Color("9ba2a7"))
	technical(Vector2(1320,790),"F11",15,Color("00bce7"))

func draw_game() -> void:
	if not is_instance_valid(game.player):return
	var p=game.player
	# Top left: white field and dark typography, blue used only for active status.
	slanted(Rect2(22,20,375,87),Color(0.02,0.025,0.03,0.9),18)
	draw_rect(Rect2(22,20,5,87),Color("00bde7"))
	technical(Vector2(42,43),"OPERATOR / ACTIVE",14,Color("a6aeb3"))
	text(Vector2(42,77),game.role_name(),26,Color.WHITE)
	text(Vector2(185,75),{"amiya":"术伤 / 穿透","kaltsit":"医疗 / 真实","texas":"双刀 / 术剑","mizuki":"物伤 / 群控","exusiai":"物伤 / 对空"}[p.role],12,Color("a9c4ce"))
	draw_rect(Rect2(41,88,295,4),Color("464d51"))
	draw_rect(Rect2(41,88,295*p.hp/p.max_hp,4),Color("e8eff1"))
	technical(Vector2(279,76),"%03d" % ceili(p.hp),23,Color("00c4ee") if p.hp>12 else Color("ff975d"))
	# Stage dossier and route nodes.
	draw_rect(Rect2(545,20,350,30),Color("eeeeee"))
	technical(Vector2(557,42),"OPERATION 0%d / RAINLINE" % (game.stage+1),18,Color("171b1d"))
	slanted(Rect2(545,51,350,38),Color(0.015,0.02,0.025,0.88),10)
	text(Vector2(558,79),game.level.title,21,Color.WHITE)
	for i in 3:
		var x=787+i*32
		draw_rect(Rect2(x,65,9,9),Color("00bfe8") if i<game.stage or i==game.stage and game.relay_on else Color("687174"))
		if i<2:draw_line(Vector2(x+12,69),Vector2(x+29,69),Color("788187"),1)
	slanted(Rect2(1195,20,226,61),Color(0.015,0.02,0.025,0.88),12)
	technical(Vector2(1215,47),format_time(game.run_time),25)
	technical(Vector2(1216,68),"ESC / PAUSE",13,Color("aab3b8"))
	for i in 2:draw_rect(Rect2(1377+i*10,37,5,23),Color("eeeeee"))
	# Minimal route line below stage label.
	draw_line(Vector2(545,100),Vector2(895,100),Color(1,1,1,0.25),1)
	draw_line(Vector2(545,100),Vector2(545+350*clampf(p.position.x/game.level_width,0,1),100),Color("00bfe7"),2)
	# Five compact portrait cards retain official character art and a neutral base.
	for i in 5:
		var x=24+i*65
		var active=game.ROLES[i]==p.role
		draw_rect(Rect2(x,704,58,85),Color("eeeeee") if active else Color(0.035,0.04,0.05,0.88))
		draw_texture_rect(avatar[game.ROLES[i]],Rect2(x+3,707,52,55),false,Color.WHITE if active else Color(0.6,0.64,0.68,0.9))
		draw_rect(Rect2(x,768,58,21),Color("00bde7") if active else Color("30383e"))
		technical(Vector2(x+5,785),"0"+str(i+1),14,Color("101b20") if active else Color.WHITE)
		var support_role=game.ROLES[i]
		var cd=game.combat.state(support_role).cooldown
		var label=["Z","X","C","V","B"][i]+" · "+str(int(game.team.COST[support_role]))
		if active:label="主控 U"
		elif cd>0:label="%.1fs" % cd
		text(Vector2(x+2,697),label,13,Color("d6eef2") if game.team.can_pay(support_role) else Color("9ba4ac"))
		if active:draw_colored_polygon(PackedVector2Array([Vector2(x+48,694),Vector2(x+58,704),Vector2(x+38,704)]),Color("00bde7"))
	# Skills form a compact equipment block at bottom right.
	var cards=[
		["U",{"amiya":"术印","kaltsit":"指令","texas":"闪袭","mizuki":"水域","exusiai":"补弹"}[p.role],game.combat.state(p.role).cooldown<=0 and p.resonance>=game.team.COST[p.role],"%.1fs" % game.combat.state(p.role).cooldown if game.combat.state(p.role).cooldown>0 else "%d能量" % int(game.team.COST[p.role])],
		["Q","格挡",p.parry_cd<=0,"精准"],
		["R","爆发",p.resonance>=75 and game.combat.state(p.role).burst<=0,"%.1fs" % game.combat.state(p.role).burst if game.combat.state(p.role).burst>0 else "75能量"]
	]
	for i in 3:
		var x=1058+i*117
		var enabled=cards[i][2]
		slanted(Rect2(x,704,107,85),Color("eeeeee") if enabled else Color(0.04,0.05,0.06,0.93),10)
		technical(Vector2(x+10,735),cards[i][0],27,Color("171e23") if enabled else Color("9ea9ae"))
		text(Vector2(x+45,733),cards[i][1],18,Color("171e23") if enabled else Color("b6c0c4"))
		draw_rect(Rect2(x+9,747,83,1),Color("6b7a80"))
		technical(Vector2(x+10,777),cards[i][3],17,Color("0086ac") if enabled else Color("b7c0c3"))
		if i==2:
			draw_rect(Rect2(x,787,97*p.resonance/100,3),Color("ffb954"))
	text(Vector2(385,724),game.combat.hint(p),16,Color("e1e4dc"))
	draw_rect(Rect2(385,738,610,6),Color("3a464f"))
	draw_rect(Rect2(385,738,610*p.resonance/100,6),Color("a7e8eb"))
	technical(Vector2(385,765),"TEAM ENERGY  %03d / 100" % int(p.resonance),18,Color("c3e7e6"))
	if game.stage==0 and is_instance_valid(game.mission.dispatch) and p.position.x>1980:
		var track=game.mission.dispatch
		var left=Vector2(675,761)
		draw_line(left,left+Vector2(297,0),Color("536873"),1.5,true)
		for station_x in track.Layout.STOPS:
			var at=left+Vector2(297.0*inverse_lerp(2110,12960,station_x),0)
			draw_circle(at,3,Color("acbabe"))
		var cx=clampf(inverse_lerp(2260,12960,track.car.track_x),0,1)
		draw_rect(Rect2(left+Vector2(297*cx-5,-5),Vector2(10,8)),Color("f1bd76"))
		var px=clampf(inverse_lerp(2260,12960,p.position.x),0,1)
		draw_circle(left+Vector2(297*px,6),2.5,Color("7ce5ef"))
	if game.stage==0 and is_instance_valid(game.mission.dispatch) and p.position.x>1980:
		var d=game.mission.dispatch
		var line="待发" if d.state.shuttle_route=="" else "有盖侧线" if d.siding() else "正线"
		text(Vector2(385,788),"医疗短驳  /  "+line+"    "+["七号货棚","摆桥","雾号台","会车场","接应月台"][d.leg],16,Color("c6dbd1"))
		var hull=int(d.state.hull)
		var accent=Color("f58267") if hull<=35 or d.hull_flash>0 else Color("8ad8c0")
		var targeted=d.warning_until>game.clock
		if targeted:
			var warning="前方破甲火力  →" if d.warning_side>0 else "←  后方破甲火力"
			text(Vector2(833,724),warning,16,Color("ffba82"))
		text(Vector2(674,790),"车体 %d" % hull,16,accent)
		draw_rect(Rect2(750,779,106,7),Color("495e63"))
		draw_rect(Rect2(750,779,106*hull/100.0,7),accent)
	text(Vector2(878,788),"记录 %d / 6" % game.records.size(),15,Color("c0bcae"))
	if game.combat.voice.playing and game.combat.voice_caption!="":
		var caption=game.combat.voice_role+"  ·  "+game.combat.voice_caption
		var width=366.0
		var height=32 if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<width-20 else 54
		draw_rect(Rect2(1046,113,width,height),Color(0.015,0.02,0.025,0.84))
		wrapped(Vector2(1057,135),caption,16,Color("e1e5e7"),width-20,21)
	if game.combat.cutin_time>0:
		var fade=minf(1,game.combat.cutin_time*3)
		var x=1052+pow(1-minf(1,(1.25-game.combat.cutin_time)*5),3)*360
		draw_rect(Rect2(x,280,388,150),Color(0.015,0.02,0.025,0.9*fade))
		draw_rect(Rect2(x,280,4,150),Color(0,0.75,0.92,fade))
		draw_texture_rect(avatar[game.combat.cutin_role],Rect2(x+11,296,110,118),false,Color(1,1,1,fade))
		technical(Vector2(x+135,316),"RESONANCE / RELEASE",16,Color("00bde7"))
		text(Vector2(x+135,360),game.combat.cutin_title,25,Color(1,1,1,fade))
		text(Vector2(x+135,398),game.role_name(),18,Color(0.8,0.84,0.86,fade))
	if game.assist:text(Vector2(1233,103),"辅助模式",15,Color("d0c8a9"))
	if game.practice:text(Vector2(1254,103),"关卡演练",15,Color("b7e2df"))
	draw_radio()
	if game.current_tutorial!="" and game.mission.radio.is_empty() and not game.boss_active and not game.industry.in_workshop():
		draw_rect(Rect2(27,128,5,28),Color("e9d477"))
		var length=minf(1060,font.get_string_size(game.current_tutorial,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+32)
		slanted(Rect2(32,128,length,28),Color(0.02,0.025,0.03,0.84),9)
		text(Vector2(43,149),game.current_tutorial,18,Color("dadbd5"))
	if game.boss_active:
		for enemy in game.enemies:
			if is_instance_valid(enemy) and enemy.kind=="boss" and not enemy.dead:
				slanted(Rect2(420,122,600,35),Color(0.025,0.03,0.035,0.9),12)
				text(Vector2(432,147),"封锁队长",22,Color.WHITE)
				technical(Vector2(617,146),"BLOCKADE COMMANDER",17,Color("c8b49d"))
				draw_rect(Rect2(420,162,600,6),Color("343d42"))
				draw_rect(Rect2(420,162,600*maxf(0,enemy.display_hp/enemy.max_hp),6),Color("9b4a3f"))
				draw_rect(Rect2(420,162,600*maxf(0,enemy.hp/enemy.max_hp),6),Color("e7a77e"))
				technical(Vector2(1032,167),["I","II","III"][enemy.phase-1],21,Color("e7a77e"))
	if game.stage!=0 and absf(p.position.x-game.level.relay.x)<180:
		text(Vector2(game.level.relay.x-game.camera_x-95,362),"[ F ] 医疗专线" if not game.relay_on else "医疗专线接通",22,Color("e5f3ec"))
	if absf(p.position.x-game.level.end)<160:
		text(Vector2(game.level.end-game.camera_x-110,390),"[ F ] 发车" if game.stage==2 else "[ F ] 前往下一区域",22,Color.WHITE)
	if not game.toasts.is_empty():
		var message=game.toasts.back()
		var length=font.get_string_size(message.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		var alpha=clampf(message.time,0,1)
		slanted(Rect2(720-length/2-24,194,length+48,39),Color(0.015,0.02,0.025,0.9*alpha),10)
		draw_rect(Rect2(720-length/2-24,194,4,39),Color(0,0.75,0.92,alpha))
		text(Vector2(720-length/2,221),message.text,20,Color(0.94,0.95,0.95,alpha))


func button(label: String,rect: Rect2,callback: Callable,primary: bool=false) -> Button:
	var b=super.button(label,rect,callback,primary)
	for state in ["normal","hover","pressed","focus"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("00b9e4") if primary else Color("e6e8e8")
		if state in ["hover","focus"]:style.bg_color=Color.WHITE if primary else Color("b8dce4")
		if state=="pressed":style.bg_color=Color("9ac8d3")
		style.border_width_left=4 if primary else 1
		style.border_color=Color("ffffff") if primary else Color("7d8b90")
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",Color("18252b"))
	b.add_theme_color_override("font_hover_color",Color("051920"))
	b.add_theme_color_override("font_focus_color",Color("051920"))
	return b

func show_menu(which: String) -> void:
	if which=="shuttle_done":
		clear_menu()
		menu_mode=which
		var sheet=ColorRect.new()
		sheet.color=Color(0.025,0.057,0.074,0.96)
		sheet.position=Vector2(390,198)
		sheet.size=Vector2(660,360)
		menu.add_child(sheet)
		var result=Label.new()
		result.position=Vector2(430,235)
		result.add_theme_font_override("font",font)
		result.add_theme_font_size_override("font_size",30)
		result.text="七号货站　转运交接"
		menu.add_child(result)
		var receipt=Label.new()
		receipt.add_theme_font_override("font",font)
		receipt.add_theme_font_size_override("font_size",19)
		receipt.position=Vector2(432,310)
		var line="有盖侧线" if game.mission.dispatch.siding() else "货运正线"
		receipt.text="%s　 / 　%s\n车体 %d / 100　　到站 12 人　　接诊护士已签收。\n\n「老师傅，你数的是车里的人。把复诊卡给我，你也上车。」" % [line,format_time(game.run_time),int(game.mission.dispatch.state.hull)]
		menu.add_child(receipt)
		button("重新发车",Rect2(433,444,256,60),game.restart_cargo_trial,true)
		button("返回标题",Rect2(720,444,258,60),game.to_title)
		return
	if which=="practice":
		clear_menu();menu_mode=which
		button("01  七号货站 · 从机务间开始",Rect2(465,252,510,52),game.start_cargo_trial.bind(true),true).grab_focus()
		button("       七号货站 · 从列车旁开始",Rect2(465,314,510,46),game.start_cargo_trial)
		button("02  高架转运线 · 蒸汽分流",Rect2(465,380,510,52),game.start_practice.bind(1))
		button("03  医疗接驳站 · 解除封锁",Rect2(465,442,510,52),game.start_practice.bind(2))
		button("       首领战 · 封锁队长",Rect2(465,504,510,46),game.start_practice.bind(2,true))
		button("返回标题",Rect2(465,584,510,52),func():show_menu("title"))
		return
	if which!="title":
		super.show_menu(which)
		return
	clear_menu()
	menu_mode=which
	var start=TextureButton.new()
	start.texture_normal=start_texture
	start.texture_hover=start_texture
	start.position=Vector2(1225,452)
	start.size=Vector2(150,276)
	start.ignore_texture_size=true
	start.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	start.pressed.connect(func():game.world.show();game.new_game())
	menu.add_child(start)
	if game.has_save:button("继续 / 0"+str(game.saved_stage+1),Rect2(1225,327,150,62),func():game.world.show();game.continue_game(),true).add_theme_font_size_override("font_size",20)
	for i in 5:button(game.ROLE_NAMES[i],Rect2(46+i*120,672,110,46),game.select_role.bind(i),i==game.selected_role)
	button("关卡演练",Rect2(46,497,250,46),func():show_menu("practice"),true)
	button("行动手册",Rect2(46,610,170,35),func():show_menu("help"))
	button("线路设置",Rect2(226,610,170,35),func():show_menu("settings"))
	button("制作与资源",Rect2(406,610,190,35),func():show_menu("credits"))
	button("行动简报",Rect2(46,555,170,40),func():show_menu("briefing"))
	if game.has_save:button("外勤档案",Rect2(226,555,170,40),func():show_menu("records"))
	queue_redraw()


func draw_radio() -> void:
	if game.mission.radio.is_empty():return
	var entry=game.mission.radio
	draw_rect(Rect2(28,119,369,78),Color(0.018,0.024,0.031,0.94))
	draw_rect(Rect2(28,119,3,78),Color("00bde7"))
	text(Vector2(41,138),"外勤通讯 / "+entry.speaker,13,Color("8fc1cb"))
	wrapped(Vector2(41,163),entry.text,16,Color("e1e8e9"),342,22)
