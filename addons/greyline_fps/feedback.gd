extends Node3D
## Call update_motion after the caller computes its base camera pose.
## Never use the visual pose for the gameplay ray or the player's yaw.
const SHAKE = preload("res://addons/greyline_fps/vendor/whumpkit_shake_3d.gd")
const IMPACT = preload("res://addons/greyline_fps/vendor/impact.tscn")
const LIMIT = 48
const PER_FRAME = 5
var motion := 1.0
var shake = SHAKE.new()
var probe := Camera3D.new()
var phase := 0.0
var bob := 0.0
var drop := 0.0
var lag := Vector3.ZERO
var tilt := 0.0
var speed_y := 0.0
var on_ground := true
var pool: Array[Decal] = []
var cursor := 0
var last_frame := -1
var emitted := 0

func _ready():
	# The probe receives all incremental Whumpkit changes, never the gameplay camera.
	# Outside the scene tree it cannot activate itself as the viewport camera.
	shake.camera = probe
	shake.auto_process = false
	shake.ignore_time_scale = false
	shake.max_offset = Vector2.ZERO
	shake.max_angles = Vector3(.88,.45,1.32)
	shake.frequency = 21.
	shake.decay = 3.4
	add_child(shake)
	shake.set_process(false)

func _exit_tree():
	shake.stop()
	shake.camera = null
	probe.free()

func reset():
	shake.stop()
	probe.rotation = Vector3.ZERO
	phase = 0.
	bob = 0.
	lag = Vector3.ZERO
	drop = 0.
	tilt = 0.
	speed_y = 0.
	on_ground = true
	emitted = 0
	cursor = 0
	for mark in pool:
		mark.visible = false
		mark.get_child(0).emitting = false

func pulse(strength:float):
	if motion<=0.: return
	# Automatic bursts can only sustain a bounded vibration.
	shake.trauma = minf(.77, maxf(strength, shake.trauma + strength*.18))

func update_motion(dt:float,local_velocity:Vector3,grounded:bool,aim:float,turn:Vector2,base:Transform3D,camera:Camera3D) -> Vector3:
	# Distance-based step phase adapted from SimpleFPSController (CC0).
	var focus := 1.-.84*clampf(aim,0.,1.)
	var speed := minf(Vector2(local_velocity.x,local_velocity.z).length(),9.)
	if grounded:
		phase = fmod(phase + dt*speed*2.34,TAU*2.)
		if not on_ground and speed_y < -2.:
			drop = -minf(.093,-speed_y*.009)
			pulse(minf(.58,-speed_y*.048))
	# Velocity lag and landing recovery adapted from Kenney Starter Kit FPS (MIT).
	bob = lerpf(bob, minf(1.,speed/5.) if grounded else 0.,1.-exp(-14.*dt))
	drop *= exp(-12.*dt)
	speed_y = local_velocity.y
	on_ground = grounded
	tilt = lerpf(tilt,clampf(-local_velocity.x*.003,-.027,.027),1.-exp(-10.*dt))
	var target := -local_velocity.limit_length(9.)*Vector3(.004,.004,.002)
	target += Vector3(-turn.x,turn.y,0.).limit_length(.07)
	lag = lag.lerp(target,1.-exp(-14.*dt))
	shake.step(dt)
	var sway := Vector3(cos(phase*.5)*.012*bob,sin(phase)*.016*bob+drop,0.)
	var amount := clampf(motion,0.,1.)*focus
	var view := base
	view.origin += base.basis*sway*amount
	view.basis = base.basis*Basis.from_euler((probe.rotation+Vector3(0,0,tilt))*amount)
	camera.transform = view
	return (lag-sway*.47)*amount

# A fixed ring instead of a static list. Each slot tracks a streamed surface
# by a weak reference so unloading a block cannot leave floating marks.
func mark_hit(point:Vector3, normal:Vector3, owner_node:Node3D, size_m:=.115) -> bool:
	if not is_instance_valid(owner_node) or normal.length_squared()<.001: return false
	var frame := Engine.get_process_frames()
	if frame!=last_frame:
		last_frame=frame
		emitted=0
	if emitted>=PER_FRAME: return false
	emitted+=1
	var mark:Decal
	if pool.size()<LIMIT:
		mark = IMPACT.instantiate()
		mark.distance_fade_enabled = true
		mark.distance_fade_begin = 22.
		mark.distance_fade_length = 9.
		mark.normal_fade = .72
		add_child(mark)
		pool.append(mark)
	else:
		mark = pool[cursor]
		cursor=(cursor+1)%LIMIT
	var n := normal.normalized()
	var ref := Vector3.FORWARD if absf(n.y)>.95 else Vector3.UP
	var x := ref.cross(n).normalized()
	var rot := Basis(x,n,x.cross(n)).rotated(n,float(hash(point)%628)*.01)
	mark.global_transform=Transform3D(rot,point)
	mark.size=Vector3(size_m,.066,size_m)
	mark.visible=true
	mark.set_meta("anchor",weakref(owner_node))
	var burst:GPUParticles3D=mark.get_child(0)
	burst.restart()
	burst.emitting=true
	return true

func _process(_dt):
	for mark in pool:
		if mark.visible and not is_instance_valid(mark.get_meta("anchor").get_ref()):
			mark.visible=false

