extends Node3D
const IDs=["walker","runner","siren","crawl","runner","walker"]
const SIZE=[1.,.99,1.04,.55,1.36,1.92]
const WIDTH=[1.,1.,1.,.74,1.66,2.48]
const HP=[64.,48.,89.,43.,249.,1850.]
const SPEED=[1.45,3.33,1.75,3.5,1.25,1.56]
const TONES=["a9bccb","b79e8c","c6c89e","d7b2a0","998b79"]
var batches=[]
var count=[]
func _ready():
	for i in 12:
		var id=IDs[i%6]
		var obj=MultiMeshInstance3D.new()
		var mesh=load("res://art/"+id+("_far" if i>=6 else "")+".res")
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://art/horde.gdshader")
		mat.set_shader_parameter("skin",mesh.surface_get_material(0).albedo_texture)
		mat.set_shader_parameter("detail",mesh.surface_get_material(0).normal_texture)
		mat.set_shader_parameter("crawler",id=="crawl")
		mat.set_shader_parameter("robe",id=="siren")
		mat.set_shader_parameter("office",id=="runner")
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.use_custom_data=true
		m.mesh=mesh
		m.instance_count=290
		m.visible_instance_count=0
		obj.multimesh=m
		obj.material_override=mat
		if i>=6:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj)
		batches.append(m)
		count.append(0)
func render(enemies,eye,axis):
	count.fill(0)
	for e in enemies:
		var rel=e.p-eye
		if rel.dot(axis)<-2.5:continue
		var t=e.t
		var i=t+(6 if rel.length_squared()>129 and t!=5 else 0)
		var j=count[i]
		if j>=290:continue
		var h=SIZE[t]
		var w=WIDTH[t]
		var b=Basis(Vector3.UP,e.yaw)*Basis(Vector3.RIGHT,-e.fall*1.5)*Basis.from_scale(Vector3(w,h,w))
		var m=batches[i]
		m.set_instance_transform(j,Transform3D(b,e.p+Vector3.UP*(h*(.94-.79*e.fall)-(.035 if t in [1,4] else 0.))))
		var tint=Color(TONES[e.id%5]).srgb_to_linear()
		if t==4:tint=Color(.34,.38,.45)
		if t==5:tint=Color(.68,.26,.15)
		if e.burn>0:tint=Color(1.65,.29,.055)
		if e.chill>0:tint=Color(.16,.61,1.35)
		m.set_instance_color(j,tint)
		m.set_instance_custom_data(j,Color(e.phase,e.gait,sin(e.swing*PI),e.pain))
		count[i]+=1
	for i in 12:batches[i].visible_instance_count=count[i]
