extends Node3D
# Index order also defines the menu and hotkeys.
const ACTIVE=[
["战术墨镜","追踪视野内的敌人，射击不消耗弹药",7.,"f2b558"],
["龙神之刃","拔刀后左键横斩，造成 200% 角色伤害",8.,"92e6d5"],
["故乡之眼","双眼发射贯穿红光，每秒造成 150% 伤害",6.,"ff745e"],
["肾上腺素","移动 +30%   射速 +35%   换弹速度 +50%",10.,"f0db95"],
["眼睛手串","黑雨降临，持续侵蚀交战区域内的感染者",8.,"bc9ce8"]]
const ITEMS=[
["纳米机器人","每 8 秒修复 5 点护甲，解锁 20 点容量",65],
["吸血鬼精酿","普通击杀有 10% 几率恢复 6 点生命",55],
["义腿","Ctrl 滑铲，起步短暂无敌，冷却 3 秒",55],
["义手","F 钩向实体或敌人，距离 20 米，冷却 6 秒",65],
["声纳","雷达每半秒标出 25 米内的感染者",55],
["硕士之剑","每 10 次发射追加一道 120% 穿透剑气",65],
["放大镜","投掷物掉率从 5% 提升至 9%",55],
["板甲","解锁 60 护甲上限，立刻获得 40 护甲",45],
["红色蘑菇","生命上限 +20，回复 20 点生命",35],
["磨制子弹","角色伤害 +15%，同时提高枪械与技能伤害",45],
["高速机件","枪械射速 +15%",30],
["强化枪管","枪械直击伤害 +20%",35],
["贯穿组件","额外贯穿一个目标，伤害逐次衰减",40],
["扩容弹匣","弹匣容量 +25%",30]]
const NAMES=["手雷","热熔手雷","易伤药水"]
const COLOR=["91b285","ff8b3a","d983ea"]
const PAIRS=[[5,10,"高速剑气"],[0,7,"自动修复"],[2,3,"立体机动"],[1,8,"血液循环"],[9,11,"重击"],[4,6,"战场搜寻"]]
const MATCH=[[5,10],[3,2],[9,3],[5,13],[4,6]]
var vest=Node3D.new()
var knife=Node3D.new()
var slots=[]
var marks=[]
var dome=MeshInstance3D.new()
var rain=CPUParticles3D.new()
func shape(root,mesh,pos,s,col,glow=false):
	var o=MeshInstance3D.new()
	o.mesh=mesh
	o.position=pos
	o.scale=s
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.roughness=.52
	if glow:
		m.emission_enabled=true
		m.emission=Color(col)
		m.emission_energy_multiplier=1.55
	o.material_override=m
	root.add_child(o)
	return o
func box(root,p,s,c,lit=false):return shape(root,BoxMesh.new(),p,s,c,lit)
func pack(obj,id):
	var col=COLOR[id]
	var mesh=SphereMesh.new() if id!=1 else CylinderMesh.new()
	shape(obj,mesh,Vector3.ZERO,Vector3(.085,.058,.081),["46513d","5c4337","4c2248"][id])
	for i in [-1,0,1]:
		shape(obj,CylinderMesh.new(),Vector3(0,.026*i,0),Vector3(.043,.004,.042),col if i==1 else "262827",i==1)
	shape(obj,CylinderMesh.new(),Vector3(0,.063,0),Vector3(.023,.013,.023),"222628")
	if id==2:
		shape(obj,CylinderMesh.new(),Vector3(0,.081,0),Vector3(.018,.009,.018),col,true)
	else:
		box(obj,Vector3(.03,.035,0),Vector3(.012,.106,.02),"77776a").rotation.z=.25
		var ring=TorusMesh.new()
		ring.inner_radius=.67
		shape(obj,ring,Vector3(-.023,.073,0),Vector3.ONE*.019,"a9a799").rotation.x=PI/2
func _ready():
	add_child(vest)
	add_child(knife)
	vest.visible=false
	knife.visible=false
	box(vest,Vector3(0,-.57,-.078),Vector3(.505,.37,.126),"202927")
	for j in 8:box(vest,Vector3(0,-.402-j*.045,-.153),Vector3(.489,.029,.028),"404336")
	for i in range(-5,6):
		var o=Vector3(i*.043,-.379,-.096)
		box(vest,o,Vector3(.037,.024,.117),"444837" if i%2==0 else "34392c")
		box(vest,o+Vector3(0,.014,-.013),Vector3(.033,.003,.029),"222721")
	for side in [-1,1]:
		box(vest,Vector3(side*.215,-.48,-.17),Vector3(.035,.19,.036),"202120")
		for j in 4:box(vest,Vector3(side*.215,-.413-.046*j,-.193),Vector3(.047,.01,.015),"7c785a")
	for i in 3:
		var mount=Node3D.new()
		vest.add_child(mount)
		mount.position=Vector3((i-1)*.141,-.416,-.234)
		box(mount,Vector3(0,-.073,.047),Vector3(.124,.135,.052),"32382b")
		box(mount,Vector3(0,-.071,-.012),Vector3(.113,.05,.088),"484939")
		marks.append(box(mount,Vector3(0,.016,.007),Vector3(.114,.003,.018),"f6c577",true))
		var holder=Node3D.new()
		mount.add_child(holder)
		slots.append(holder)
	box(knife,Vector3.ZERO,Vector3(.033,.25,.035),"26222a")
	box(knife,Vector3(0,.123,0),Vector3(.12,.014,.09),"bf874a")
	box(knife,Vector3(0,.481,0),Vector3(.017,.72,.04),"a1acb1")
	box(knife,Vector3(-.01,.481,0),Vector3(.005,.72,.041),"9de9da",true)
	for i in 8:box(knife,Vector3(0,-.1+i*.026,0),Vector3(.039,.009,.04),"8f673d").rotation.z=.21
	box(knife,Vector3(.028,-.043,0),Vector3(.118,.137,.108),"37382e")
	add_child(dome)
	dome.mesh=SphereMesh.new()
	dome.scale=Vector3.ONE*88
	var m=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_FRONT
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color("090917")
	dome.material_override=m
	add_child(rain)
	rain.amount=1050
	rain.lifetime=.7
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(13,2,13)
	rain.direction=Vector3(.14,-1,0)
	rain.spread=3.
	rain.initial_velocity_min=20.
	rain.initial_velocity_max=23.
	rain.mesh=BoxMesh.new()
	rain.mesh.size=Vector3(.009,.37,.009)
	rain.mesh.material=StandardMaterial3D.new()
	rain.mesh.material.albedo_color=Color("a9b4d4")
	dome.hide()
	rain.emitting=false
func refresh(bag,selected):
	for i in 3:
		for child in slots[i].get_children():child.free()
		if bag[i]>=0:pack(slots[i],bag[i])
		marks[i].visible=i==selected and bag[i]>=0
func hover(cam,bag):
	if not vest.visible:return -1
	for i in 3:
		var offset=cam.to_local(slots[i].global_position)
		if bag[i]>=0 and offset.z<0 and absf(offset.x)<.061 and absf(offset.y)<.088:return i
	return -1

