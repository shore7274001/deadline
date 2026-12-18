extends Node3D
const SIZE=48
const NAMES=["金融环路","铸造街","港东住宅区","纪念公园","龙门货场","城际车站","高架停机坪"]
var env=Environment.new()
var cube=BoxMesh.new()
var chunks={}
var queue=[]
var center=Vector2i(99999,99999)
var key=0
var rng=RandomNumberGenerator.new()
var meshlib={}
var body
var boxes=[]
var font=SystemFont.new()
var canopy=QuadMesh.new()
var sun=DirectionalLight3D.new()
var covers=[]
var shade=PlaneMesh.new()
func _ready():
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC","Arial"]
	font.font_weight=750
	shade.material=ShaderMaterial.new()
	shade.material.shader=preload("res://art/contact.gdshader")
	for id in ["mill","loft","wall","car","bag","bin"]:
		meshlib[id]=load("res://art/"+id+".res")
	for tone in ["bdbdbc","aaa599","abb8c8","eeeeef","ad947f"]:
		var m=meshlib.car.surface_get_material(0).duplicate()
		m.albedo_color=Color(tone)
		covers.append(m)
	var leaf=StandardMaterial3D.new()
	leaf.albedo_texture=preload("res://art/canopy.png")
	leaf.albedo_color=Color("b0b794")
	leaf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf.cull_mode=BaseMaterial3D.CULL_DISABLED
	canopy.material=leaf
	canopy.size=Vector2(4.6,4.3)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://art/city.gdshader")
	var ids={"tar":"worn_asphalt","broken":"road_damaged_clean","stone":"cracked_concrete","metal":"rusty_painted_metal"}
	for id in ids:
		for channel in ["","_n","_a"]:
			var suffix={"":"Diffuse","_n":"nor_gl","_a":"arm"}[channel]
			mat.set_shader_parameter(id+channel,load("res://art/"+ids[id]+"_"+suffix+".jpg"))
	cube.material=mat
	var sky=ShaderMaterial.new()
	sky.shader=preload("res://art/sky.gdshader")
	var noise=NoiseTexture2D.new()
	noise.seamless=true
	noise.noise=FastNoiseLite.new()
	noise.noise.frequency=.008
	noise.noise.fractal_octaves=6
	sky.set_shader_parameter("clouds",noise)
	sky.set_shader_parameter("courtyard",preload("res://art/sky.hdr"))
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy=.93
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.92
	env.adjustment_enabled=true
	env.adjustment_contrast=1.035
	env.adjustment_saturation=.81
	env.fog_enabled=true
	env.fog_density=.008
	env.fog_sky_affect=.12
	env.fog_light_color=Color("849aa4")
	env.fog_light_energy=.59
	env.ssao_enabled=true
	env.ssao_radius=1.32
	env.ssao_intensity=2.35
	env.ssr_enabled=true
	env.glow_enabled=true
	env.glow_intensity=.2
	env.glow_hdr_threshold=1.5
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-25,148,0)
	sun.light_color=Color("ffcf9e")
	sun.light_energy=1.75
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=76
	sun.shadow_blur=1.2
	add_child(sun)

func cell(p):
	return Vector2i(floori(p.x/SIZE),floori(p.z/SIZE))
func zone(c):
	if c.y in [-2,-7,-13] and c.x in [-1,0]:return 2
	if c.x in [-1,0] and c.y in [-1,0]:
		return [4,0,3,6][posmod(c.x+2*c.y+key+3,4)]
	var roll=hash([key,c,817])%15
	return roll-8 if roll>=11 else hash([key,c])%3
func ground(p):
	if zone(cell(p))!=6: return 0.
	var edge=maxf(absf(fposmod(p.x,48.)-24.),absf(fposmod(p.z,48.)-24.))
	return 3.2*clampf((16.-edge)/9.,0.,1.)
func reset(seed_id):
	for n in chunks.values():n.free()
	chunks.clear()
	center=Vector2i(99999,99999)
	key=seed_id
	stream(Vector3.ZERO,true)
func stream(pos,now=false):
	var c=cell(pos)
	if c!=center:
		center=c
		queue.clear()
		for k in chunks.keys():
			if maxi(absi(k.x-c.x),absi(k.y-c.y))>3:
				chunks[k].queue_free()
				chunks.erase(k)
		for i in range(-3,4):
			for j in range(-3,4):
				var a=c+Vector2i(i,j)
				if not chunks.has(a): queue.append(a)
		queue.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))
	while queue:
		build(queue.pop_front())
		if not now:break
func solid(p,s,angle=0.):
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=s
	shape.transform=Transform3D(Basis(Vector3.UP,angle),p)
	body.add_child(shape)
func box(p,s,col,kind=0,block=false,angle=0.):
	boxes.append([Transform3D(Basis(Vector3.UP,angle)*Basis.from_scale(s),p),Color(col),Color(kind,0,0,0)])
	if block:solid(p,s,angle)
func prop(id,p,s,angle=0.,far=79.):
	var n=MeshInstance3D.new()
	n.mesh=meshlib[id]
	var a=n.mesh.get_aabb()
	var b=Basis(Vector3.UP,angle)*Basis.from_scale(s/a.size)
	n.transform=Transform3D(b,p-b*(a.position+a.size*Vector3(.5,0,.5)))
	n.visibility_range_end=far
	n.visibility_range_end_margin=4.
	if far<52:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(n)
	return n
func label(p,angle,title,w=7.):
	box(p,Vector3(w,.9,.22),"233039",4,false,angle)
	var t=Label3D.new()
	t.font=font
	t.font_size=70
	t.pixel_size=.0066
	t.text=title
	t.modulate=Color(1.55,1.43,1.25)
	t.position=p+Vector3(0,0,.125).rotated(Vector3.UP,angle)
	t.rotation.y=angle
	t.outline_size=0
	t.visibility_range_end=69
	body.add_child(t)
func building(p,w,d,style):
	var h=3.35*rng.randi_range(4,10)+(16.75 if style==0 else 0.)
	var tint=["59636a","757373","887f73"][style]
	box(p+Vector3.UP*(h*.5+3.6),Vector3(w,h,d),tint,3)
	solid(p+Vector3.UP*(h+3.6)*.5,Vector3(w,h+3.6,d))
	box(p+Vector3.UP*1.8,Vector3(w,3.6,d),"344048",5)
	for y in [3.56,10.33,h+3.6]:
		box(p+Vector3.UP*y,Vector3(w+.8,.27,d+.8),"666667")
	box(p+Vector3.UP*(h+4.52),Vector3(w*.52,2.13,d*.63),"797c7e",4)
	for s in [-1,1]:
		for t in [-1,1]:
			box(p+Vector3(s*(w*.5-.18),h*.5+1.8,t*(d*.5-.18)),Vector3(.56,h+3.6,.56),"797b7a")
		if style==0:
			for k in [-.28,.28]:
				box(p+Vector3(s*(w*.5+.09),h*.5+3.6,k*d),Vector3(.24,h,.29),"51585b",4)
	for normal in [Vector3(signf(p.x-24),0,0),Vector3(0,0,signf(p.z-24))]:
		var yaw=atan2(normal.x,normal.z)
		var right=Vector3(normal.z,0,-normal.x)
		var front=p+normal*(w*.5 if normal.x else d*.5)
		var span=d if normal.x else w
		var style_id="mill" if style==1 else "loft"
		if style!=0 or normal.z:
			prop(style_id,front+normal*.22+Vector3.UP*3.67,Vector3(span-.31,6.54,.38),yaw,82.)
		for i in 4:
			var a=front+right*((i-1.5)*span*.24)
			box(a+Vector3.UP*1.39+normal*.08,Vector3(span*.235,2.7,.12),"525656" if i!=1 else "26353b",7 if i!=1 else 5,false,yaw)
			box(a+right*span*.12+Vector3.UP*1.36+normal*.12,Vector3(.14,2.7,.24),"353d42",4,false,yaw)
		var names=[["NORTH  BANK","M E T R O","环 城 广 场"],["仓 储 中 心","PORT   /   08","联 合 货 运"],["美 都 商 店","HOTEL    86","岛 屿 咖 啡"]]
		label(front+Vector3.UP*3.1+normal*.24,yaw,names[style][rng.randi()%3],minf(span-.4,8.))
		box(front+Vector3.UP*2.62+normal*.47,Vector3(span*.75,.12,1.17),"252f32",4,false,yaw)
		box(front+Vector3.UP*2.55+normal*.68,Vector3(span*.5,.04,.19),"ffc385",6,false,yaw)
		if style==2:
			for j in 3:
				var bal=front+Vector3.UP*(7.01+j*6.7)+normal*.82
				box(bal,Vector3(span*.64,.18,1.4),"877e72",0,false,yaw)
				box(bal+normal*.65+Vector3.UP*.54,Vector3(span*.62,1.,.08),"3a5159",5,false,yaw)
func contact(p,w,d,angle):
	var node=MeshInstance3D.new()
	node.mesh=shade
	node.position=p+Vector3.UP*.029
	node.rotation.y=angle
	node.scale=Vector3(w*.5,1.,d*.5)
	node.visibility_range_end=59.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(node)
func car(p,angle):
	contact(p,2.94,5.86,angle)
	var n=prop("car",p,Vector3(1.91,1.51,4.65),angle,117.)
	n.material_override=covers[rng.randi()%covers.size()]
	solid(p+Vector3.UP*.47,Vector3(1.89,.94,4.58),angle)
	solid(p+Vector3.UP*1.19,Vector3(1.76,.53,2.8),angle)
func barrier(p,a=0.):
	contact(p,3.42,1.05,a)
	prop("wall",p,Vector3(2.62,1.03,.62),a,112.)
	solid(p+Vector3.UP*.51,Vector3(2.62,1.02,.61),a)
func cargo(p):
	var c=["86452f","4b6065","39505d"][rng.randi()%3]
	box(p+Vector3.UP*1.32,Vector3(2.36,2.64,5.4),c,4,true)
	for side in [-1,1]:
		for j in 13:box(p+Vector3(side*1.19,1.32,j*.39-2.34),Vector3(.09,2.49,.16),c,4)
		for x in [-.78,.78]:box(p+Vector3(x,1.3,side*2.71),Vector3(.08,2.6,.06),"949492",4)
		box(p+Vector3(0,1.82,side*2.72),Vector3(.53,.32,.05),"bc8a45",4)
func site(z):
	if z<3:
		for i in [-1,1]:
			for j in [-1,1]:
				building(Vector3(24+i*8,0,24+j*8),rng.randf_range(11.,13.65),rng.randf_range(11.,13.7),z)
	elif z==4:
		for x in [10,38]:
			for k in [14,34]:
				box(Vector3(x,5.5,k),Vector3(.88,11,.95),"9f512a",4,true)
				box(Vector3(x,1,k),Vector3(1.38,2,1.42),"454949",4,true)
			box(Vector3(x,11,24),Vector3(1.1,1.,22),"96512b",4)
		for k in [14,34]:
			box(Vector3(24,11.82,k),Vector3(32,1.25,1.42),"a56235",4)
			for i in 7:box(Vector3(11+4*i,11.15,k),Vector3(.8,.12,.4),"ffce89",6)
		label(Vector3(24,11.83,34.84),0,"PORT   /   08")
		for i in 4:
			for j in 3:
				if (i+j)%3:
					var pos=Vector3(13+i*7,0,13+j*11)
					cargo(pos)
					if rng.randf()<.44:cargo(pos+Vector3.UP*2.64)
	elif z==5:
		box(Vector3(24,6,24),Vector3(16,.46,32),"3c474a",4,true)
		for i in 10:box(Vector3(24,5.72,10+i*3),Vector3(8,.07,.18),"ffdfaa",6)
		for s in [-1,1]:
			var p=Vector3(24+s*10,0,24+s*5)
			box(p+Vector3.UP*1.8,Vector3(3.21,3.54,20),"a4afaf",4,true)
			box(p+Vector3.UP*2.4,Vector3(3.24,1.25,20.03),"223548",5)
			box(p+Vector3.UP*1.28,Vector3(3.25,.35,20.05),"9c4227",4)
			for i in 10:box(p+Vector3(0,2.4,i*2-9),Vector3(3.3,1.26,.12),"909ba1",4)
			for j in [11,24,37]:box(Vector3(24+s*5,3,j),Vector3(.67,6,.67),"656566",0,true)
		label(Vector3(24,5.34,39.6),0,"城 际 线   /   03")
	elif z==3:
		for sx in [-1,1]:
			for sz in [-1,1]:
				var base=Vector3(24+sx*9,0,24+sz*9)
				box(base,Vector3(12,.23,12),"425038")
				for j in 3:
					var p=base+Vector3((j-1)*3.64,0,rng.randf_range(-3.,3.))
					box(p+Vector3.UP*2.3,Vector3(.29,4.6,.29),"524739",0,true)
					for k in 4:
						var leaf=MeshInstance3D.new()
						leaf.mesh=canopy
						leaf.position=p+Vector3(0,4.4+rng.randf(),0)
						leaf.rotation=Vector3(.23*k,k*1.13,.13*k)
						leaf.visibility_range_end=99
						body.add_child(leaf)
				box(base+Vector3(0,.38,-sz*5.76),Vector3(8,.76,.81),"787974",8,true)
		box(Vector3(24,2.1,24),Vector3(3.1,4.2,3.1),"686b6b",8,true)
	else:
		var p=Vector3(24,3.2,24)
		box(p-Vector3.UP*.15,Vector3(14,.3,14),"747a79",8,true)
		for i in 4:
			var b=Basis(Vector3.UP,i*PI*.5)
			var a=p+b*Vector3(-7,0,-7)
			var c=p+b*Vector3(7,0,-7)
			var d=p+b*Vector3(16,-3.2,-16)
			var e=p+b*Vector3(-16,-3.2,-16)
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v in [a,c,d,a,d,e]:
				st.set_uv(Vector2(v.x,v.z)*.22)
				st.add_vertex(v)
			st.generate_normals()
			var slab=MeshInstance3D.new()
			slab.mesh=st.commit()
			var mat=StandardMaterial3D.new()
			mat.albedo_texture=preload("res://art/road_damaged_clean_Diffuse.jpg")
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			slab.material_override=mat
			body.add_child(slab)
			var shape=CollisionShape3D.new()
			shape.shape=slab.mesh.create_trimesh_shape()
			shape.shape.backface_collision=true
			body.add_child(shape)
		for j in 36:box(p+Vector3.BACK.rotated(Vector3.UP,j*PI/18.)*4.83,Vector3(.87,.04,.26),"eab046",2,false,j*PI/18.)
		for s in [-1,1]:box(p+Vector3.RIGHT*1.2*s,Vector3(.68,.04,5),"dedacf",2)
		box(p,Vector3(2.4,.04,.65),"dedacf",2)
func build(c):
	rng.seed=hash([key,c])
	body=StaticBody3D.new()
	body.position=Vector3(c.x*48,0,c.y*48)
	chunks[c]=body
	boxes.clear()
	box(Vector3(24,-.16,24),Vector3(48,.32,48),"ffffff",1,true)
	box(Vector3(24,.04,24),Vector3(35,.08,35),"989998",8)
	outpost(c)
	for s in [-1,1]:
		for k in 6:
			var q=10+k*5.6
			for x in [.12,3.22]:
				var l=5.57 if x<1 else 2.45
				var col="f2b445" if x<1 else "dedcd9"
				box(Vector3(s*x,.011,q),Vector3(.11,.012,l),col,2)
				box(Vector3(q,.011,s*x),Vector3(l,.012,.11),col,2)
		for k in 8:
			var a=s*(.54+k*.74)
			box(Vector3(a,.014,6),Vector3(.43,.012,2.23),"e3e1de",2)
			box(Vector3(6,.014,a),Vector3(2.23,.012,.43),"e3e1de",2)
		for k in 16:
			box(Vector3(24+s*17.5,.08,8.1+2.1*k),Vector3(.24,.16,2.08),"787978")
			box(Vector3(8.1+2.1*k,.08,24+s*17.5),Vector3(2.08,.16,.24),"787978")
		if c.y==-13:continue
		var p=Vector3(24+s*16.73,0,24+s*12)
		box(p+Vector3.UP*3.62,Vector3(.14,7.24,.14),"434b50",4)
		box(p+Vector3(1.24*s,7.2,0),Vector3(2.68,.12,.11),"51575c",4)
		box(p+Vector3(2.5*s,7.1,0),Vector3(.76,.11,.29),"ffd897",6)
		box(p+Vector3(0,4.48,0),Vector3(.72,1.91,.08),"953f25",4)
	if c.x%2==0 and c.y!=-13:
		for z in [12,36]:
			box(Vector3(7.83,5.77,z),Vector3(.19,11.52,.2),"483e36",4)
			box(Vector3(7.83,11.17,z),Vector3(3.65,.13,.18),"3f3a34",4)
			for line_id in [-1,0,1]:
				var a=Vector3(7.83+1.57*line_id,11.4,z)
				box(a-Vector3.UP*.1,Vector3(.16,.43,.16),"30383a",4)
				for seg in range(1,9):
					var u=seg/8.
					var b=Vector3(a.x,11.4-3.6*u*(1.-u),z+24*u)
					var delta=b-a
					var basis3=Basis(Vector3.RIGHT,-atan2(delta.y,delta.z))
					boxes.append([Transform3D(basis3*Basis.from_scale(Vector3(.032,.032,delta.length()+.001)),(a+b)*.5),Color("171b1e"),Color(0,0,0,0)])
					a=b
	if c==Vector2i.ZERO:
		car(Vector3(-4.69,0,1.3),1.02)
		barrier(Vector3(4.84,0,1.38),-.36)
	if c==Vector2i(0,-1):car(Vector3(4.8,0,37),-.19)
	if c.y not in [-13,-11,-2,-7,-5,-8] and rng.randf()<.8:car(Vector3(5.04 if rng.randf()<.5 else -5.04,0,rng.randf_range(16,29)),rng.randf_range(-.23,.23))
	for i in (0 if c.y in [-12,-13,-2,-7] else rng.randi_range(2,4)):
		barrier(Vector3(12+i*6.3,0,rng.randf_range(-4.35,4.35)),rng.randf_range(-.2,.2))
	prop("bin",Vector3(7.33,.08,9),Vector3(.7,.96,.61),.13,49.)
	prop("bag",Vector3(7.04,.08,8.34),Vector3(.61,.64,.6),1.1,43.)
	prop("bag",Vector3(7.57,.08,8.29),Vector3(.47,.45,.48),.6,43.)
	if c==Vector2i(0,-1) or (c.y not in [-13,-2,-7,-9,-11] and rng.randf()<.22):
		for s in [-1,1]:box(Vector3(7.56*s,3.47,24),Vector3(.8,6.94,2.61),"817f76",0,true)
		box(Vector3(0,8.19,24),Vector3(16,2.92,3.),"273744",5,true)
		for i in range(-4,5):box(Vector3(i*1.92,8.19,24),Vector3(.12,3.,3.1),"495458",4)
		for y in [6.7,9.69]:box(Vector3(0,y,24),Vector3(16,.29,3.29),"646868")
		box(Vector3(0,6.52,25.63),Vector3(15.9,.07,.08),"ffad47",6)
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=cube
	m.instance_count=boxes.size()
	for i in boxes.size():
		m.set_instance_transform(i,boxes[i][0])
		m.set_instance_color(i,boxes[i][1])
		m.set_instance_custom_data(i,boxes[i][2])
	var display=MultiMeshInstance3D.new()
	display.multimesh=m
	body.add_child(display)
	add_child(body)


func interior(side,clinic):
	var mid=Vector3(24,0,24)
	var tint="37776c" if clinic else "a86933"
	var front=mid+Vector3(-side*15,0,0)
	box(mid+Vector3.UP*5.43,Vector3(31,1.1,25),tint,4,true)
	box(mid+Vector3.UP*10,Vector3(29,8,23),"757575",3,true)
	for a in [-1,1]:
		box(mid+Vector3(side*15,2.5,a*7.6),Vector3(.45,5,9),"898783",0,true)
	label(mid+Vector3(side*15,4.,0),-side*PI/2,"出 口    /    EXIT",7.)
	for s in [-1,1]:
		box(mid+Vector3(0,2.5,s*12),Vector3(30,5,.45),"898783",0,true)
		box(front+Vector3(0,2.5,s*7.6),Vector3(.54,5,9),"8b908f",0,true)
		box(front+Vector3(-side*.3,1.68,s*3.25),Vector3(.24,3.4,.22),tint,6)
		box(mid+Vector3(0,1.9,s*8.6),Vector3(.43,3.8,6),"7b7770",0,true)
		box(mid+Vector3(0,1.28,s*11.7),Vector3(30,.48,.14),tint,4)
		for j in 3:
			var pt=mid+Vector3(-10+10*j,4.8,s*4.7)
			box(pt,Vector3(3,.08,.3),"ffe7cc",6)
			var light=OmniLight3D.new()
			light.position=pt-Vector3.UP*.6
			light.light_color=Color("caeee6" if clinic else "ffdab2")
			light.omni_range=8.
			light.light_energy=1.7
			light.distance_fade_enabled=true
			light.distance_fade_begin=36
			body.add_child(light)
		if clinic:
			for j in 3:
				var bed=mid+Vector3(-9+j*9,0,s*8)
				box(bed+Vector3.UP*.54,Vector3(1.8,.91,3.7),"383e40",4,true)
				box(bed+Vector3.UP*1.06,Vector3(1.9,.22,3.8),"c1c7bc")
				box(bed+Vector3(0,1.25,s*1.3),Vector3(1.44,.19,.8),"abb2ab")
		else:
			car(mid+Vector3(7*s,0,s*7),s*.26)
			cargo(mid+Vector3(-7*s,0,s*7))
	label(front+Vector3(-side*.36,3.83,0),-side*PI/2,"+   外 环 诊 所   /   01" if clinic else "修 理 车 间   /   02",10.)
func route_sign(z,title):
	for side in [-1,1]:
		box(Vector3(5.8*side,2.7,z),Vector3(.19,5.4,.23),"545249",4,true)
		box(Vector3(5.8*side,1,z),Vector3(.33,2,.36),"d48238",4,true)
	box(Vector3(0,5.1,z),Vector3(12,.15,.25),"917e54",4)
	label(Vector3(0,4.6,z+.17),0,title,11.9)
	box(Vector3(0,4.09,z+.24),Vector3(11.8,.045,.05),"ffc776",6)
func outpost(c):
	if c.x==0:
		match c.y:
			-2:route_sign(39,"←   诊所   +    /    北行   ↑   车队主街")
			-7:route_sign(39,"↑   公交大道    /    维修车间   →")
			-9:route_sign(29,"↑   失联路口   /   油站   96 m")
			-5,-8:
				for k in [-1,1]:
					car(Vector3(4*k,0,24+7*k),k*.61)
					barrier(Vector3(2.9*k,0,22-7*k),.42*k)
			-1:label(Vector3(0,7.94,25.63),0,"↑    外 环 北 线     /     G A T E    0 1",13)
	if c.y==-2 and c.x==-1:interior(-1,true)
	elif c.y==-7 and c.x==0:interior(1,false)
	elif c.y==-13 and c.x in [-1,0]:
		var side=1 if c.x==0 else -1
		var base=Vector3(48 if side<0 else 0,0,48)
		for z in [-12,-30]:
			var post=base+Vector3(side*7,0,z)
			box(post+Vector3.UP*2.6,Vector3(3.4,5.2,3.7),"857e74",0,true)
			for y in [1.,1.64,4.7]:box(post+Vector3.UP*y,Vector3(3.5,.25,3.81),"ec9b42",4)
		box(base+Vector3(side*22,3,-20),Vector3(2,6,44),"676157",4,true)
		box(base+Vector3(side*10,3,-41),Vector3(23,6,1.4),"595956",4,true)
		box(base+Vector3(side*10,6,-22),Vector3(23,1.1,24),"414443",4,true)
		for z in [-13,-21,-29]:
			box(base+Vector3(side*8,5.42,z),Vector3(13,.14,.23),"ffcd91",6)
		if c.x==0:label(base+Vector3(0,6,-9.8),0,"G A T E    0 1      /      封 锁 检 查 站",16)
	else:site(zone(c))
	if c.x==0 and c.y==-11:
		box(Vector3(0,5.8,4),Vector3(36,.8,1),"5c5c56",4)
		for s in [-1,1]:
			box(Vector3(s*6,2.8,4),Vector3(.8,5.6,.8),"747167",0,true)
		label(Vector3(0,5.2,4.6),0,"隔 离 关 口     /     5 2 m",11)

