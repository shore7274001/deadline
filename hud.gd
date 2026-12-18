extends Control
var g
var font=SystemFont.new()
var bold=SystemFont.new()
var buttons=[]
var factor=1.
var offset=Vector2.ZERO
var hover=Vector2.ZERO
const INK="0a1014"
const BG="101b21"
const WHITE="eef3ef"
const MUTED="a2b3b9"
const CYAN="78dfe6"
const AMBER="ffb258"
const RED="ff6650"
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font.font_names=["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Arial"]
	bold.font_names=font.font_names
	bold.font_weight=760
func rect(x,y,w,h,c,alpha=1.):
	var v=Color(c)
	v.a=alpha
	draw_rect(Rect2(x,y,w,h),v)
func text(x,y,s,sz=16,c=WHITE,heavy=false,align=0):
	var f=bold if heavy else font
	var a=str(s)
	var v=Vector2(x-f.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*align*.5,y)
	draw_string(f,v+Vector2(1,2),a,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(0,0,0,.52))
	draw_string(f,v,a,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(c))
func bar(x,y,w,h,v,c):
	rect(x,y,w,h,"89989d",.26)
	rect(x,y,w*clampf(v,0.,1.),h,c)
func line(x,y,a,b,c,w=1.):
	draw_line(Vector2(x,y),Vector2(a,b),Color(c),w,true)
func button(x,y,w,h,title,key,main=false):
	var area=Rect2(x,y,w,h)
	var over=area.has_point(hover)
	buttons.append([area,key])
	rect(x,y,w,h,("ffcb83" if over else AMBER) if main else ("33454d" if over else BG),.98)
	text(x+20,y+h*.5+7,title,19,INK if main else WHITE,true)
	text(x+w-20,y+h*.5+6,"›",25,INK if main else MUTED,true,2)
func press(p):
	var at=(p-offset)/factor
	for b in buttons:
		if not b[0].has_point(at):continue
		var key=b[1]
		if key is int:
			if g.state=="choice":g.pick(key)
			elif g.state=="title":
				if key<3:g.select_weapon(key)
				else:g.active=key-3
				g.sound("weapon_change",-14.)
		else:
			match key:
				"start":g.begin()
				"same":g.begin(g.seed_id)
				"launch":g.begin(38016)
				"exit":get_tree().quit()
				"help":g.previous=g.state;g.set_state("help")
				"back":g.set_state(g.previous)
				"resume":g.set_state("play")
				"home":g.title()
				"cancel":g.close_choice()
		return
func _draw():
	if not g or not g.is_node_ready():return
	factor=minf(size.x/1440.,size.y/810.)
	if factor<=0:return
	offset=(size-Vector2(1440,810)*factor)*.5
	hover=(get_local_mouse_position()-offset)/factor
	buttons=[]
	draw_set_transform(offset,0,Vector2.ONE*factor)
	if g.state=="play":
		gameplay()
		return
	if g.state=="title":
		menu()
		return
	rect(-720,-450,2880,1710,INK,.79)
	if g.state=="choice":choice()
	elif g.state=="stats":stats()
	elif g.state=="help":help()
	else:
		var pause=g.state=="pause"
		var win=g.state=="win"
		text(720,139,"G R E Y L I N E     /     S E C T O R   0 1",17,AMBER,true,1)
		text(720,232,"行动暂停" if pause else ("突破封锁" if win else "行动失败"),63,WHITE,true,1)
		text(720,295,"%02d:%02d    /    %d 米    /    %d 击杀    /    精英 %d    /    事件 %d"%[int(g.clock)/60,int(g.clock)%60,g.meters,g.kills,g.elites,g.event_count],21,WHITE,true,1)
		text(720,341,"旧币 %d       收集道具 %d       撞柱 %d 次       种子 %d"%[g.cash,g.items.size(),g.crashes,g.seed_id],17,MUTED,false,1)
		text(720,388,"首领战利品    "+g.relic if g.relic else ("隔离外环已完成    /    试玩结束" if win else ("倒下原因   "+g.last_reason if g.state=="dead" else "所有装备仅在本局生效")),18,CYAN,true,1)
		if g.path_notes:text(720,421,"   ›   ".join(g.path_notes),15,MUTED,false,1)
		button(492,446,456,59,"继续行动    ENTER" if pause else "新路线    ENTER","resume" if pause else "start",true)
		button(492,520,456,55,"操作说明" if pause else "重试同一地图    R","help" if pause else "same")
		button(492,591,456,55,"返回主界面    T","home")
func menu():
	var coords=PackedVector2Array()
	var shades=PackedColorArray()
	for pos in [Vector2(-680,-550),Vector2(930,-550),Vector2(930,1450),Vector2(-680,1450)]:
		coords.append(pos)
		shades.append(Color(.012,.022,.029,0. if pos.x>0 else 1.))
	draw_polygon(coords,shades)
	rect(-700,-600,1060,2300,"080f13",.65)
	draw_polygon(PackedVector2Array([Vector2(360,-600),Vector2(909,-600),Vector2(909,1600),Vector2(360,1600)]),PackedColorArray([Color(.031,.059,.074,.65),Color(0,0,0,0),Color(0,0,0,0),Color(.031,.059,.074,.65)]))
	text(78,70,"G R E Y L I N E     /     0 1     +     D E M O",16,AMBER,true)
	text(72,163,"灰线",78,WHITE,true)
	text(274,158,"隔离外环",35,AMBER,true)
	text(80,203,"穿过失守的街区，在日落前突破收费站。",19,"c1ced0")
	text(80,262,"01    初始装备",18,WHITE,true)
	text(652,262,"1   /   2   /   3",15,MUTED,true,2)
	for i in 3:
		var x=80+i*195
		var a=Rect2(x,280,182,93)
		buttons.append([a,i])
		var on=g.weapon==i
		rect(x,280,182,93,"2b4147" if on or a.has_point(hover) else BG)
		rect(x,280,182,3,g.TINT[i],1 if on else .2)
		text(x+14,319,g.LABELS[i],22,g.TINT[i] if on else WHITE,true)
		text(x+14,351,["稳定连射   30","近距散射   8","直线贯穿   10"][i],15,MUTED)
	text(80,423,"02    主动道具",18,WHITE,true)
	text(652,423,"Q   切换",15,MUTED,true,2)
	for i in 5:
		var x=80+i*117
		var a=Rect2(x,444,104,93)
		var c=g.Gear.ACTIVE[i][3]
		var on=g.active==i
		buttons.append([a,i+3])
		rect(x,444,104,93,"283842" if on or a.has_point(hover) else BG)
		if on:draw_rect(a,Color(c),false,2.)
		icon(i,Vector2(x+52,475),c)
		text(x+52,520,g.Gear.ACTIVE[i][0],16,WHITE,true,1)
	var item=g.Gear.ACTIVE[g.active]
	text(80,572,"%d 秒    /    "%item[2]+item[1],17,item[3],true)
	button(80,611,572,61,"进入外环     ENTER","launch",true)
	button(80,684,196,49,"随机路线","start")
	button(287,684,185,49,"行动手册","help")
	button(483,684,169,49,"退出","exit")
	text(80,777,"WASD   移动       E   交互       按住 TAB   查看路线与装备",15,MUTED)
	text(1384,777,"F2  镜头     F3  画质     M  静音     F11  全屏",15,WHITE,false,2)
func icon(i,p,c):
	match i:
		0:
			for x in [-12,12]:
				draw_circle(p+Vector2(x,0),9,Color(c),false,3,true)
			draw_line(p+Vector2(-5,-3),p+Vector2(5,-3),Color(c),3,true)
		1:
			draw_line(p+Vector2(-14,15),p+Vector2(13,-15),Color(c),4,true)
			draw_line(p+Vector2(-13,1),p+Vector2(-1,13),Color(c),3,true)
		2:
			for x in [-10,10]:
				draw_line(p+Vector2(x,-9),p+Vector2(0,14),Color(c),3,true)
				draw_circle(p+Vector2(x,-9),4,Color(c))
		3:
			var a=PackedVector2Array()
			for d in [Vector2(-22,0),Vector2(-9,0),Vector2(-4,-13),Vector2(4,12),Vector2(9,0),Vector2(22,0)]:a.append(p+d)
			draw_polyline(a,Color(c),2.6,true)
		4:
			for j in 6:
				var q=p+Vector2.RIGHT.rotated(j*PI/3)*14
				draw_circle(q,5.6,Color(c))
				draw_circle(q,2.8,Color("7d1930"))
				draw_circle(q,1.4,Color(INK))
func gameplay():
	var accent=g.TINT[g.weapon]
	if g.waited<.48:
		for i in 14:
			var alpha=.082*(1.-g.waited/.48)*(1.-i/14.)
			draw_rect(Rect2(i*7,i*7,1440-i*14,810-i*14),Color(1.,.12,.035,alpha),false,16.)
	rect(39,38,189,37,INK,.42)
	bar(44,42,179,8,g.hp/g.max_hp(),RED if g.hp<30 else WHITE)
	if g.max_shield()>0:
		bar(44,55,179,5,g.shield/g.max_shield(),CYAN)
		for j in 5:rect(73+j*30,55,2,5,INK)
	bar(44,66,179,4,g.over/g.Gear.ACTIVE[g.active][2] if g.over>0 else g.charge/100.,AMBER)
	if g.boss_active:
		rect(483,19,474,52,INK,.72)
		text(720,46,"破 门 者     /     "+{"break":"呼唤增援","wind":"即将冲撞","rush":"躲避","hunt":"狂暴" if g.frenzy else "追猎","stun":"撞柱硬直"}.get(g.bull_phase,""),17,AMBER,true,1)
		bar(491,61,458,6,g.boss.life/g.BOSS_HP,RED)
	if g.notice>0:text(720,135,g.message,19,WHITE,true,1)
	elif g.timer>0:text(720,104,("警报 " if g.alarm else "电台 ")+"%.1f s"%g.timer,17,AMBER,true,1)
	if g.nearby:
		text(720,622,"[ E ]   "+g.nearby.name+("  ·  替换" if g.nearby.id=="throw" else ""),20,AMBER,true,1)
	if g.belt>=0:text(720,288,g.Gear.NAMES[g.bag[g.belt]],18,WHITE,true,1)
	if g.held(4):
		var p=Vector2(1325,117)
		draw_circle(p,74,Color(.03,.08,.1,.75))
		draw_circle(p,74,Color(CYAN),false,1.,true)
		draw_circle(p,4,Color(WHITE))
		for e in g.radar:
			var d=(e[0]-g.player.position).rotated(Vector3.UP,-g.yaw)
			draw_circle(p+Vector2(d.x,d.z).limit_length(25)*2.8,5 if e[1]>=4 else 3,Color(RED),e[1]<4,2.)
	if g.crowd>=4:text(720,320,"被包围    /    SHIFT 冲刺突围" if g.dash_cd<=0 else "被包围",17,RED,true,1)
	if g.behind.length()>.32:
		var direction=g.behind.normalized()
		var p=Vector2(720,405)+direction*151
		var edge=direction.orthogonal()*10.
		draw_colored_polygon(PackedVector2Array([p+direction*9,p+edge-direction*6,p-direction*2,p-edge-direction*6]),Color(RED))
	if g.over>0:
		for i in 5:
			draw_rect(Rect2(i*6,i*6,1440-i*12,810-i*12),Color(.13,.75,.99,.14-i*.024),false,8.)
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var start=Vector2(720,405)+direction*(5.+g.kick*6.-g.zoom*3.)
		draw_line(start,start+direction*8,Color("111419"),4.)
		draw_line(start,start+direction*8,Color(WHITE),2.)
		if g.hit>0:
			var a=direction.rotated(.785)
			draw_line(Vector2(720,405)+a*9,Vector2(720,405)+a*18,Color(RED if g.crit else WHITE),3.)
	draw_circle(Vector2(720,405),1.75,Color(WHITE))
	if g.batch_timer>0:
		var y=489+g.batch_timer*9.
		text(720,y,("+ %d  旧币"%g.coin_batch if g.coin_batch else "击杀"),30,AMBER,true,1)
		text(720,y+28,("弱点   " if g.batch_crit else "")+str(g.batch)+" 击杀    /    "+str(g.streak)+" 连击",18,WHITE,true,1)
	if g.refill>0:
		var f=1.-g.refill/g.load_time()
		rect(621,558,198,11,INK,.86)
		rect(714,558,39.6,11,CYAN,.72)
		rect(620+198*f,555,4,17,WHITE)
		text(720,593,"换能中" if g.tried else "在蓝区按 R  完美换能",16,WHITE,true,1)
	if not g.gear.vest.visible and not g.wield(2) and not g.wield(1):
		text(1328,746,"∞" if g.wield(0) else "%02d"%g.ammo,33,AMBER if g.ammo<4 else WHITE,true,2)
		text(1386,746,"/ %d"%g.capacity(),17,WHITE,true,2)
	if g.wield(0):
		var t=g.magnet(-g.camera.global_basis.z)
		if t!=-g.camera.global_basis.z:
			var p=(g.camera.unproject_position(g.camera.position+t*8)-offset)/factor
			draw_circle(p,14,Color(AMBER),false,1.,true)
func choice():
	var store=g.modal=="shop"
	var n=g.options.size()
	text(720,101,"G R E Y L I N E     /     O U T S K I R T S",15,AMBER,true,1)
	text(720,173,g.choice_title,46,WHITE,true,1)
	text(720,216,g.choice_body,18,CYAN,true,1)
	for i in n:
		var opt=g.options[i]
		var cols=2 if store else 1
		var x=163+(i%cols)*566 if store else 320
		var y=252+(i/cols)*99 if store else 335+(i-(n-1)*.5)*113
		var w=548 if store else 800
		var a=Rect2(x,y,w,90)
		buttons.append([a,i])
		rect(x,y,w,90,"294247" if a.has_point(hover) else BG,.96)
		rect(x,y,4,90,AMBER if a.has_point(hover) else "425261")
		text(x+25,y+52,"%02d"%(i+1),18,AMBER,true)
		text(x+78,y+38,opt[0],21,WHITE,true)
		text(x+78,y+66,opt[1],16,MUTED)
		if store and opt[2]>0:text(x+w-20,y+37,str(opt[2])+" 币",17,AMBER,true,2)
	button(550,674,340,52,"结束试玩    ESC" if g.modal=="relic" else "离开    ESC","cancel")
func stats():
	rect(53,42,1334,729,"081115",.95)
	rect(53,42,1334,3,AMBER)
	text(91,109,"隔离外环",35,WHITE,true)
	text(313,106,"01   /   "+["车队入口","外环诊所","维修车间","失联路口","旧加油站","封锁线"][int(g.meters>=48)+int(g.meters>=240)+int(g.meters>=384)+int(g.meters>=480)+int(g.meters>=528)],17,AMBER,true)
	text(1342,107,"%02d:%02d     /     旧币   %03d"%[int(g.clock)/60,int(g.clock)%60,g.cash],21,AMBER,true,2)
	rect(90,137,1250,1,"344449")
	for x in [471,865]:rect(x,166,1,493,"334046")
	text(92,185,"行进路线     /     N ↑",17,CYAN,true)
	line(154,226,154,521,"65767b",2)
	var m=g.meters
	var ymark=521-m*.51
	line(154,ymark,154,521,AMBER,3)
	for p in [[0,"车队入口"],[72,"西侧诊所"],[203,"公交大道"],[312,"东侧维修站"],[421,g.STRINGS[g.event_id] if m>361 else "未知事件"],[499,"行商"],[576,"收费站"]]:
		var y=521-p[0]*.51
		var x=118 if p[0]==72 else (190 if p[0]==312 else 154)
		if x!=154:line(154,y+17,x,y,"63777a",2);line(x,y,154,y-17,"63777a",2)
		draw_circle(Vector2(x,y),5,Color(AMBER if m>=p[0] else MUTED))
		var loot=false
		for crate in g.points:
			if crate.id in ["medloot","techloot","paired"] and absf(crate.p.z+p[0])<1:loot=true
		text(217,y+5,p[1]+("  ·  可领取" if loot else ""),16,WHITE if m>=p[0]-55 else MUTED)
	var here=Vector2(154+g.player.position.x*.86,ymark)
	var direction=Vector2.UP.rotated(-g.yaw)
	draw_colored_polygon(PackedVector2Array([here+direction*13,here-direction*8+direction.orthogonal()*8,here-direction*8-direction.orthogonal()*8]),Color(CYAN))
	text(92,570,"推进    %d / 576 m"%m,17,WHITE,true)
	bar(92,584,331,5,m/576.,AMBER)
	text(92,621,"遭遇    %d / 100"%g.encounter,17,WHITE,true)
	bar(92,636,331,5,g.encounter/100.,CYAN)
	text(508,185,"角色与装备",17,CYAN,true)
	var rows=[["生命","%d / %d"%[ceili(g.hp),g.max_hp()]],["护甲","%d / %d"%[ceili(g.shield),g.max_shield()]],["角色伤害","%d"%g.power_stat()],["移速","%.1f m/s"%(6.52*(1.3 if g.wield(3) else 1.))],["冲刺冷却","%.1f s"%maxf(0,g.dash_cd)],[g.LABELS[g.weapon],"%d / %d"%[g.ammo,g.capacity()]],["直击","%.1f"%(g.BASE[g.weapon]*g.power_stat()*.01*(1.+.2*g.held(11)))+(" ×7" if g.weapon==1 else "")],["射速","%.1f /s"%((1.+.15*g.held(10))*(1.35 if g.wield(3) else 1.)/g.PERIOD[g.weapon])],["换弹","%.2f s"%g.load_time()],["额外贯穿","%d"%((2 if g.weapon==2 else 0)+g.held(12))]]
	if g.held(2):rows.append(["滑铲   CTRL","%.1f s"%maxf(0,g.slide_cd)])
	if g.held(3):rows.append(["钩锁   F","%.1f s"%maxf(0,g.hook_cd)])
	for i in rows.size():
		var y=228+i*35
		text(508,y,rows[i][0],16,MUTED)
		text(824,y,rows[i][1],17,WHITE,true,2)
	var skill=g.Gear.ACTIVE[g.active]
	text(902,185,"Q     "+skill[0],20,skill[3],true)
	text(1342,184,"%.1f s"%g.over if g.over>0 else "%d / 100"%g.charge,17,AMBER,true,2)
	text(902,217,skill[1],16,MUTED)
	bar(902,236,438,4,g.over/skill[2] if g.over>0 else g.charge/100.,skill[3])
	text(902,278,"随身道具    /    悬停查看",16,CYAN,true)
	var j=0
	var combined=[]
	for pair in g.Gear.PAIRS:
		if g.held(pair[0]) and g.held(pair[1]):combined.append(pair[2])
	var detail="联动   "+" · ".join(combined) if combined else "靠近物资按 E 交互"
	for ri in rows.size():
		if Rect2(503,204+ri*35,325,32).has_point(hover):
			detail=["基础 100    红色蘑菇 +%d    污染 −%d"%[20*g.held(8),g.injury],"板甲上限 60   /   纳米机器人每 8 秒修复 5","基础 100    磨制子弹 +%d%%"%(15*g.held(9)),"基础 6.52 m/s    肾上腺素 +30%","Shift 冲刺可挣脱拖链","扩容弹匣 +%d%%"%(25*g.held(13)),"基础 %d    全局 +%d%%    枪管 +%d%%"%[g.BASE[g.weapon],15*g.held(9),20*g.held(11)],"高速机件 +%d%%    肾上腺素 +35%%"%(15*g.held(10)),"蓝区内再次按 R 完美换弹","每次贯穿后伤害递减","滑铲起步短暂无敌","命中实体后拉向目标，空格取消"][ri]
	for i in 14:
		if not g.held(i):continue
		var x=902+(j%2)*224
		var y=293+(j/2)*31
		var hot=Rect2(x,y,217,29).has_point(hover)
		rect(x,y,216,28,"375253" if hot else BG)
		text(x+9,y+20,g.Gear.ITEMS[i][0]+(" ×2" if g.held(i)>1 else ""),15,WHITE)
		if hot:
			detail=g.Gear.ITEMS[i][1]
			for a in g.Gear.PAIRS:
				if i==a[0] or i==a[1]:
					var other=a[1] if i==a[0] else a[0]
					detail+="  ·  "+(a[2] if g.held(other) else "搭配"+g.Gear.ITEMS[other][0])
		j+=1
	text(902,536,detail,13 if detail.length()>29 else 14,AMBER)
	text(902,588,"胸前挂具     /     G 投掷",16,CYAN,true)
	for i in 3:
		text(902+i*147,628,("◆ " if g.selected==i else "")+(g.Gear.NAMES[g.bag[i]] if g.bag[i]>=0 else "空"),17,AMBER if g.selected==i else MUTED)
	rect(90,676,1250,1,"344449")
	var info="向北 %d 米   ·   还差 %d 遭遇值"%[576-m,maxi(0,100-g.encounter)]
	if g.boss_active:info="破门者  %d   /   "%maxi(0,ceili(g.boss.life))+("狂暴" if g.frenzy else "追猎")
	elif m>=573 and g.encounter>=100:info="靠近中央闸机，按 E 挑战破门者"
	text(92,726,info,17,WHITE,true)
	text(780,726,"普通 %d    精英 %d    事件 %d"%[g.kills-g.elites,g.elites,g.event_count],16,MUTED,false,1)
	text(1342,726,"松开 TAB 返回",16,AMBER,true,2)
func help():
	text(310,93,"行动手册     /     日落前过闸",35,AMBER,true)
	var rows=[["目标","向北 576 米，累积 100 点遭遇值，击败破门者"],["遭遇值","普通 +1，精英 +20，事件 +15。引道可补足缺口"],["WASD   /   空格   /   Shift","移动、跳跃、冲刺。沿中央街道前进，岔路可搜楼"],["左键   /   右键   /   R","射击、瞄准、换能。蓝区再次按 R 完美换能"],["Q   /   E","击杀充能后释放主动、靠近物资或行商交互"],["低头   /   G","左键点选胸前实物，G 投出，长按预瞄，右键取消"],["Ctrl   /   F","获得义腿后可滑铲，义手解锁钩锁"],["按住 Tab   /   Esc","查看详细状态与路线、暂停行动"],["F2   /   F3   /   M   /   F11","镜头强度、画质、静音、全屏"]]
	for i in rows.size():
		rect(300,132+i*56,857,50,BG)
		text(321,164+i*56,rows[i][0],17,CYAN,true)
		text(598,164+i*56,rows[i][1],17,WHITE)
	button(548,672,344,53,"返回    ESC","back")

