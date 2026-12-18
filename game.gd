extends Node3D
const City=preload("res://city.gd")
const Horde=preload("res://horde.gd")
const LABELS=["脉冲投射器","熔火散射器","星轨长矛"]
const ENGLISH=["PULSE","EMBER","LANCE"]
const TINT=["6ce1ee","ffa95e","c5acff"]
const BASE=[32.,18.,104.]
const CAP=[30,8,10]
const PERIOD=[.112,.46,.43]
var city=City.new()
var horde=Horde.new()
var hud=preload("res://hud.gd").new()
var feedback=preload("res://addons/greyline_fps/feedback.gd").new()
var player=CharacterBody3D.new()
var camera=Camera3D.new()
var device=Node3D.new()
var flash=OmniLight3D.new()
var clips={}
var channels=[]
var audio_index=0
var muted=false
var state="title"
var previous="title"
var weapon=0
var seed_id=38016
var enemies=[]
var corpses=[]
var drops=[]
var fx=[]
var acids=[]
var yaw=0.
var pitch=0.
var turn=Vector2.ZERO
var crowd=0
var behind=Vector2.ZERO
var wind=AudioStreamPlayer.new()
var zoom=0.
var kick=0.
var click=0.
var clock=0.
var sector=1
var kills=0

var hp=100.
var shield=35.
var waited=10.
var charge=0.
var over=0.
var safe=0.
var dash=0.
var dash_cd=0.
var dir=Vector3.ZERO
var burst=0.
var ammo=0
var shots=0
var cd=0.
var refill=0.
var boost=0
var tried=false
var counter=0
var streak=0
var combo=0.
var batch=0
var batch_timer=0.
var batch_crit=false
var cue_count=0
var hit=0.
var crit=false
var message=""
var notice=0.
var foot=0.
var rng=RandomNumberGenerator.new()
var sound_rng=RandomNumberGenerator.new()
var spawned=0
var tick=0
var mode_fx=1
var jump_buffer=0.
var coyote=0.
var leap=false
var aim_lock=false
var lighting=true
var death_reason=""
var origin_pos=Vector3.ZERO
var meter=[]
var glove:Node3D
func _ready():
	add_child(city)
	add_child(gear)
	add_child(horde)
	add_child(feedback)
	add_child(player)
	var col=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.34
	col.shape.height=1.8
	col.position.y=.91
	player.add_child(col)
	player.floor_snap_length=.39
	player.collision_layer=2
	player.collision_mask=1
	add_child(camera)
	camera.near=.025
	camera.far=191.
	camera.current=true
	camera.add_child(device)
	camera.add_child(flash)
	var fill=OmniLight3D.new()
	camera.add_child(fill)
	fill.position=Vector3(-.34,.45,-.22)
	fill.omni_range=4.4
	fill.light_color=Color("d7e8ff")
	fill.light_energy=.56
	flash.position=Vector3(.19,-.09,-.8)
	flash.omni_range=4.7
	flash.light_energy=0.
	wind.stream=preload("res://art/wind.wav")
	wind.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wind.stream.loop_end=roundi(wind.stream.get_length()*wind.stream.mix_rate)
	wind.volume_db=-20.
	add_child(wind)
	wind.play()
	for id in ["ding","precision","blaster","blaster_repeater","land","walking","jump_a","weapon_change","enemy_attack","enemy_hurt","enemy_destroy"]:
		clips[id]=load("res://art/"+id+(".wav" if id in ["ding","precision"] else ".ogg"))
	for i in 14:
		var a=AudioStreamPlayer.new()
		add_child(a)
		channels.append(a)
	hud.g=self
	add_child(hud)
	apply_prefs()
	select_weapon(0)
	city.reset(seed_id)
	title()
func apply_prefs():
	feedback.motion=[0.,.68,1.][mode_fx]
	wind.stream_paused=muted
	city.env.ssr_enabled=lighting
	city.env.ssao_enabled=lighting
	city.sun.shadow_enabled=lighting
func sound(id,db=-8.,speed=1.):
	if muted:return
	var cue=id in ["precision","ding"]
	var a=channels[13 if cue else audio_index%13]
	if not cue:audio_index+=1
	a.stream=clips[id]
	a.volume_db=db
	a.pitch_scale=speed
	a.play()
func fabric(p,s,tone,angles=Vector3.ZERO):
	var n=MeshInstance3D.new()
	var blob=SphereMesh.new()
	blob.radial_segments=18
	blob.rings=9
	n.mesh=blob
	n.scale=s
	n.position=p
	n.rotation=angles
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tone)
	m.roughness=.84
	m.normal_enabled=true
	m.normal_texture=preload("res://art/rusty_painted_metal_nor_gl.jpg")
	m.normal_scale=.43
	m.uv1_scale=Vector3(3.,3.,3.)
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glove.add_child(n)
func hands():
	glove=Node3D.new()
	device.add_child(glove)
	fabric(Vector3(-.176,-.174,.035),Vector3(.141,.151,.47),"404336",Vector3(.61,-.52,0))
	for j in 6:
		fabric(Vector3(-.112-.014*j,-.084-.018*j,-.091+.027*j),Vector3(.151,.157,.073),"35372e",Vector3(.57+.13*sin(j*1.41),-.52,.14))
	fabric(Vector3(-.089,-.055,-.112),Vector3(.137,.14,.105),"282925",Vector3(.52,-.56,0))
	fabric(Vector3(-.049,-.012,-.146),Vector3(.125,.132,.19),"2a2c2c",Vector3(.1,-.21,0))
	fabric(Vector3(-.076,.031,-.118),Vector3(.049,.059,.15),"3b3c36",Vector3(-.23,-.16,.16))
	for i in 4:
		fabric(Vector3(-.048,-.021,-.116-i*.032),Vector3(.071,.077,.038),"30332f",Vector3(0,.13,-.75))
	fabric(Vector3(.027,-.073,.202),Vector3(.113,.149,.159),"242727",Vector3(.29,.27,.4))
	for i in 3:
		fabric(Vector3(-.022,-.031-i*.031,.18+i*.008),Vector3(.089,.038,.102),"2a2e2e",Vector3(.1,.24,-.28))
func select_weapon(i):
	weapon=i
	for n in device.get_children():n.free()
	var main=MeshInstance3D.new()
	main.mesh=preload("res://art/pulse.res")
	main.rotation.y=PI
	main.scale=[Vector3(.284,.264,.349),Vector3(.325,.266,.414),Vector3(.26,.254,.493)][i]
	main.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish=main.mesh.surface_get_material(0).duplicate()
	finish.albedo_color=Color(["94a5ab","b98968","858297"][i])
	main.material_override=finish
	device.add_child(main)
	hands()
	meter.clear()
	for s in [-1,1]:
		if i==1:
			var alt=MeshInstance3D.new()
			alt.mesh=preload("res://art/cell.res")
			alt.scale=Vector3(.125,.09,.17)
			alt.position=Vector3(.071*s,.069,-.129)
			device.add_child(alt)
		var strip=MeshInstance3D.new()
		strip.mesh=BoxMesh.new()
		strip.mesh.size=Vector3(.008,.011,.142 if i==2 else .061)
		strip.position=Vector3(.049*s,.115,.128)
		strip.material_override=emissive(TINT[i])
		device.add_child(strip)
	for j in 5:
		var bar=MeshInstance3D.new()
		bar.mesh=BoxMesh.new()
		bar.mesh.size=Vector3(.011,.008,.006)
		bar.position=Vector3((j-2)*.014,.069,[.336,.398,.474][i])
		bar.material_override=emissive(TINT[i])
		device.add_child(bar)
		meter.append(bar)
	flash.light_color=Color(TINT[i])
func clear():
	for item in drops:
		if is_instance_valid(item.light):item.light.free()
	for a in fx+acids+drops:
		if is_instance_valid(a.node):a.node.free()
	fx.clear()
	acids.clear()
	drops.clear()
	enemies.clear()
	corpses.clear()
	feedback.reset()
	flash.light_energy=0.
func set_state(s):
	state=s
	if state!="play":throwing=false
	click=0.
	aim_lock=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if s=="play" else Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()
func title():
	clear()
	city.stream(origin_pos,true)
	reset_points()
	set_state("title")
	camera.position=Vector3(0,1.52,11)
	camera.rotation=Vector3(-.042,-.12,0.)
	camera.fov=67.
	device.visible=false
	var e=make_enemy(0,Vector3(1.07,0,9.39))
	e.yaw=-.56
	e.swing=.15
	e.p.y=-.025
	enemies.append(e)
	horde.render(enemies,camera.position,-camera.basis.z)
func begin(n=0):
	clear()
	seed_id=n if n else randi()%9999999
	rng.seed=seed_id
	city.reset(seed_id)
	player.position=origin_pos
	player.velocity=Vector3.ZERO
	device.visible=true
	yaw=0.;pitch=0.;turn=Vector2.ZERO;zoom=0.;kick=0.;clock=0.
	kills=0;hp=100.;shield=35.;waited=10.
	charge=0.;over=0.;safe=1.;crowd=0;behind=Vector2.ZERO;dash=0.;dash_cd=0.;burst=0.
	ammo=capacity();shots=0;cd=0.;refill=0.;boost=0;tried=false
	sector=1;spawned=0;counter=0;tick=0;streak=0;combo=0.
	batch=0;batch_timer=0.;cue_count=0;hit=0.
	foot=0.;jump_buffer=0.;coyote=0.;leap=false
	set_state("play")
	start_run()
	view(0.)
	render()
func say(s,t=1.55):
	message=s
	notice=t
func capacity():return roundi(CAP[weapon]*(1.+held(13)*.25))
func max_hp():return 100.+20.*held(8)-injury
func max_shield():return 60. if held(7) else (20. if held(0) else 0.)
func load_time():return [1.46,1.73,1.91][weapon]/(1.5 if wield(3) else 1.)
func movement():
	var input=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return input.normalized().rotated(Vector3.UP,yaw)
func sprint():
	if dash_cd>0:return
	slowed=0.
	dir=movement()
	if dir==Vector3.ZERO:dir=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	dash=.19
	safe=maxf(safe,.245)
	dash_cd=2.64
	sound("jump_a",-13.,.68)
	feedback.pulse(.38)
func activate():
	if over>0:
		if active in [1,2]:over=0.
		return
	if charge<100:say("充能不足   /   %d%%"%charge,.7);return
	charge=0.;over=Gear.ACTIVE[active][2];ability_tick=0.
	refill=0;tried=false
	say(Gear.ACTIVE[active][0],.76)
	sound("weapon_change",-4.,.68)
	ring(player.position,Gear.ACTIVE[active][3],4.)
func reload_energy():
	if wield(0) or wield(1) or wield(2):return
	if refill>0:
		if tried:return
		tried=true
		if refill/load_time()>=.33 and refill/load_time()<=.53:
			refill=0.
			ammo=capacity()
			boost=5
			say("完美换能   /   增伤 40%")
			sound("weapon_change",-7.,1.4)
			ring(player.position,"81faff",2.3)
		return
	if ammo>=capacity():return
	tried=false
	refill=load_time()
	sound("weapon_change",-9.)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state in ["play","stats"] and is_node_ready():set_state("pause")
func _input(e):
	if not is_node_ready():return
	if state=="stats" and e is InputEventMouseMotion:hud.queue_redraw()
	if e is InputEventKey and not e.pressed:
		if (e.keycode==KEY_TAB or e.physical_keycode==KEY_TAB) and state=="stats":set_state("play")
		if e.physical_keycode==KEY_G and state=="play" and throwing:throw_now()
	if state=="play" and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
		throwing=false
		if wield(1):over=0.
	if e is InputEventMouseMotion and state=="play":
		var d=e.screen_relative*.00205*(1.-.42*zoom)
		yaw-=d.x
		pitch=clampf(pitch-d.y,-1.44,1.44)
		turn+=d
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:aim_lock=false
		elif state=="play" and belt>=0:
			selected=belt;gear.refresh(bag,selected);sound("weapon_change",-11,1.45);aim_lock=true;click=0.
		elif state=="play" and not aim_lock:click=.095
		elif state!="play":hud.press(e.position)
	if not (e is InputEventKey and e.pressed and not e.echo):return
	var k=e.physical_keycode if e.physical_keycode else e.keycode
	if k==KEY_F11:
		get_window().mode=Window.MODE_FULLSCREEN if get_window().mode!=Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
	if k==KEY_M:
		muted=not muted
		if muted:
			for a in channels:a.stop()
		apply_prefs()
	if k==KEY_F2:
		mode_fx=(mode_fx+1)%3
		apply_prefs()
		say("镜头动态  "+["关闭","轻微","完整"][mode_fx])
	if k==KEY_F3:
		lighting=not lighting
		apply_prefs()
		say("画质  "+("精细" if lighting else "流畅"))
	if k==KEY_TAB and state=="play":
		throwing=false;set_state("stats")
		return
	match state:
		"title":
			if k>=KEY_1 and k<=KEY_3:select_weapon(k-KEY_1)
			if k==KEY_Q:active=(active+1)%5
			if k in [KEY_ENTER,KEY_SPACE]:begin(38016)
		"play":
			match k:
				KEY_ESCAPE:set_state("pause")
				KEY_SHIFT:sprint()
				KEY_Q:activate()
				KEY_E:interact()
				KEY_F:hook()
				KEY_G:
					if bag[selected]>=0:throwing=true
				KEY_CTRL:
					if held(2) and slide_cd<=0 and movement()!=Vector3.ZERO:
						slide=.6;slide_cd=3.;safe=maxf(safe,.22);dir=movement()

				KEY_R:reload_energy()
				KEY_SPACE:jump_buffer=.14;hook_time=0.
		"choice":
			if k>=KEY_1 and k<=KEY_8:pick(k-KEY_1)
			if k==KEY_ESCAPE:close_choice()
		"links","help":
			if k in [KEY_ESCAPE,KEY_ENTER]:set_state(previous)
		"pause","dead","win":
			if k==KEY_ENTER:
				if state=="pause":set_state("play")
				else:begin()
			if k==KEY_ESCAPE:
				if state=="pause":set_state("play")
				else:title()
			if k==KEY_T:title()
			if k==KEY_R and state!="pause":begin(seed_id)
func move(dt):
	var grounded=player.is_on_floor()
	if grounded:coyote=.1
	else:coyote-=dt
	if jump_buffer>0 and coyote>0:
		player.velocity.y=7.62;leap=true;coyote=0.;jump_buffer=0.
		sound("jump_a",-14.)
	jump_buffer-=dt
	player.velocity.y-=22.*dt
	var vel=movement()*6.52*(1.-.055*mini(5,crowd))*(1.-.37*zoom)
	vel*=(1.3 if wield(3) else 1.)*(.54 if slowed>0 else 1.)
	if slide>0:vel=dir*12.
	if dash>0:vel=dir*23.4
	var acc=dt*(225. if dash>0 else (57. if grounded else 22.))
	player.velocity.x=move_toward(player.velocity.x,vel.x,acc)
	player.velocity.z=move_toward(player.velocity.z,vel.z,acc)
	var fall=player.velocity.y
	if hook_time>0:
		hook_time-=dt
		var origin=player.position+Vector3.UP*1.42
		if origin.distance_to(anchor)<1.55:hook_time=0.
		else:
			player.velocity=(anchor-origin).normalized()*26.
			beam(origin,anchor,"9fcbcd",.028,.04)
	player.move_and_slide()
	if player.is_on_floor():
		if fall< -4.5:sound("land",-9.)
		if vel.length()>1.:
			foot-=dt
			if foot<=0:
				foot=.34
				sound("land",-22.,sound_rng.randf_range(.94,1.17))
	if player.position.y< -5:player.position=Vector3(player.position.x,city.ground(player.position)+1.,player.position.z)
	player.position.x=clampf(player.position.x,-55,55)
	player.position.z=clampf(player.position.z,-615,10)
	if boss_active:
		player.position.z=minf(player.position.z,-577)
		player.position.x=clampf(player.position.x,-20,20)
	elif player.position.z<=-575.95:
		player.position.z=-576
		player.position.x=clampf(player.position.x,-55,55)
	city.stream(player.position)
func view(dt):
	var aimed=not throwing and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and refill<=0 and dash<=0
	zoom=move_toward(zoom,1. if aimed else 0.,dt*7.4)
	kick*=exp(-dt*16.)
	var base=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)),player.position+Vector3.UP*1.63)
	if slide>0:base.origin.y-=.56*sin(PI*slide/.6)
	var lag=feedback.update_motion(dt,player.velocity.rotated(Vector3.UP,-yaw),player.is_on_floor(),zoom,turn,base,camera)
	turn=Vector2.ZERO
	var pose=sin(PI*refill/load_time())
	var recoil=kick*(1.-zoom*.61)
	camera.fov=lerpf(76.,[58.,62.,48.][weapon],zoom)+dash*23.+(2. if over>0 else 0.)
	device.position=Vector3(.208*(1.-zoom),-.217+.022*zoom-.124*pose,-.681-.078*weapon+.038*zoom+.044*recoil)+lag
	device.rotation=Vector3(.025+.112*recoil+pose*.32,.092*(1.-zoom)+.38*pose,-pose*.76-.052*recoil)
	glove.position=Vector3(-.056,-.139,.126)*pose
	for i in meter.size():meter[i].visible=ammo*5>i*capacity() and zoom<.69
	flash.light_energy=maxf(0.,flash.light_energy-dt*54.)
func make_enemy(t,p):
	counter+=1
	return {"p":p,"t":t,"id":counter,"yaw":0.,"phase":rng.randf()*6.28,"gait":0.,"swing":0.,"pain":0.,"burn":0.,"chill":0.,"frozen":0.,"fall":0.,"life":Horde.HP[t]*(1.+.113*maxi(sector-1,0)+.0035*pow(maxi(0,sector-1),2)),"marks":0,"wait":rng.randf()+.4,"turn":0.,"avoid":Vector3.ZERO,"blocked":0.,"push":Vector3.ZERO,"seen":true,"struck":false}
func wall(a,b):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
func spawn(t,p):
	var e=make_enemy(t,p)
	e.yaw=atan2(player.position.x-p.x,player.position.z-p.z)
	enemies.append(e)
	spawned+=1
	return e
func hurt(power):
	if safe>0 or state!="play" or victory:return
	var amount=power
	last_reason="破门者冲撞" if bull_phase=="rush" else ("收费站围攻" if boss_active else "感染者近袭")
	var before=shield
	shield=maxf(0.,shield-amount)
	amount=maxf(0.,amount-before)
	hp=maxf(0.,hp-amount)
	safe=.31;waited=0.
	sound("enemy_attack",-9.,.72)
	feedback.pulse(.66)
	if hp<=0:
		apply_prefs()
		set_state("dead")
func brains(dt):
	var bins={}
	for e in enemies:
		if e.life<=0:continue
		var c=Vector2i(floori(e.p.x/1.4),floori(e.p.z/1.4))
		if not bins.has(c):bins[c]=[]
		bins[c].append(e)
	var p=player.position
	crowd=0
	behind=Vector2.ZERO
	for e in enemies:
		if e.life<=0:continue
		e.pain=maxf(0.,e.pain-dt*6.)
		e.wait-=dt;e.chill-=dt;e.frozen-=dt;e.turn-=dt
		var t=e.t
		var d=p-e.p
		d.y=0.
		var dist=d.length()
		var forward=d.normalized()
		e.yaw=atan2(d.x,d.z)
		var height=Horde.SIZE[t]
		var reach=[1.41,1.54,17.,1.43,1.87,2.7][t]
		var eye=e.p+Vector3.UP*(1.5*height)
		if e.turn<=0:
			e.seen=wall(eye,p+Vector3.UP*1.36).is_empty()
			e.turn=.13+rng.randf()*.07
			e.avoid=forward
			var foot_pos=e.p+Vector3.UP*.56
			if wall(foot_pos,foot_pos+forward*1.21):
				e.blocked+=e.turn
				for a in [.82,-.82,1.48,-1.48,2.11,-2.11]:
					var steer=forward.rotated(Vector3.UP,a*(-1 if e.id%2 else 1))
					if wall(foot_pos,foot_pos+steer*1.3).is_empty():
						e.avoid=steer
						break
			elif e.seen:e.blocked=0.
			else:e.blocked+=e.turn
		if e.has("home"):
			if dist>26 or e.p.distance_to(e.home)>15:
				e.p=e.home;e.swing=0.;e.blocked=0.
				continue
		if t==5 and bull(e,dt,dist,forward):continue
		if t!=5 and not e.has("home") and (dist>78 or e.blocked>7.):
			e.life=0
			continue
		if dist<2.1 and e.seen:crowd+=1
		if dist<5. and e.seen and -forward.dot(-camera.basis.z)<.15:
			var local=(-forward).rotated(Vector3.UP,-yaw)
			behind+=Vector2(local.x,local.z)
		if e.frozen>0:continue
		if t==4 and e.has("role") and elite_action(e,dt,dist,forward):continue
		if e.swing<=0 and e.wait<=0 and dist<reach and e.seen:
			e.swing=.001
			e.struck=false
		if e.swing>0:
			e.swing+=dt/[.72,.5,.92,.59,.82,1.07][t]
			if e.swing>=.51 and not e.struck:
				e.struck=true
				if dist<reach+.22 and wall(eye,p+Vector3.UP*1.33).is_empty():
					if t==2:
						var glob=orb(eye,.13,"adf269")
						acids.append({"node":glob,"v":(p+Vector3.UP-eye).normalized()*9.7,"ttl":2.4})
					elif absf(p.y-e.p.y)<1.48*height+.24:
						hurt([15.,12.,0.,11.,26.,38.][t]*(1.+sector*.029))
			if e.swing>=1.:e.swing=0.;e.wait=1.92 if t==2 else .59
		var rate=(2.9 if t==5 else (3.45 if t==4 else Horde.SPEED[t]))*(1.+minf(.65,.03*sector))
		if e.get("weak",0)>clock:e.chill=.1
		if dist<(10. if t==2 and e.seen else 1.12*height+.14):rate=0.
		if e.swing>0:rate*=.15
		var push=Vector3.ZERO
		var at=Vector2i(floori(e.p.x/1.4),floori(e.p.z/1.4))
		for x in [-1,0,1]:
			for z in [-1,0,1]:
				var cell=at+Vector2i(x,z)
				if not bins.has(cell):continue
				for other in bins[cell]:
					if other.id==e.id:continue
					var away=e.p-other.p
					away.y=0.
					var space=.305*(Horde.WIDTH[t]+Horde.WIDTH[other.t])
					var gap=away.length()
					if gap<space:
						push+=away*((space-gap)*10./maxf(.01,gap)) if gap>.001 else Vector3.RIGHT.rotated(Vector3.UP,e.id)*2.
		var step=(e.avoid*rate+push.limit_length(3.8)+e.push)*dt
		e.push=e.push.move_toward(Vector3.ZERO,dt*18.)
		step.y=0.
		var foot_pos=e.p+Vector3.UP*.52
		if step.length_squared()>.000001 and not wall(foot_pos,foot_pos+step+step.normalized()*.25):
			e.p+=step
		var away_from_eye=e.p-p
		away_from_eye.y=0.
		var minimum=[1.06,1.21,1.02,.86,1.58,2.21][t]
		if away_from_eye.length()<minimum:
			var direction=away_from_eye.normalized() if away_from_eye.length()>.01 else Vector3.FORWARD
			var safe_pos=p+direction*minimum
			if wall(p+Vector3.UP*.52,safe_pos+Vector3.UP*.52).is_empty():
				e.p=safe_pos
			else:
				e.blocked+=dt*8.
		e.p.y=city.ground(e.p)
		e.gait=move_toward(e.gait,clampf(rate*.64,0.,1.),dt*7.)
		e.phase+=dt*(rate*3.76+.62)
func center(e):
	return e.p+Vector3.UP*(.98*Horde.SIZE[e.t])
func head(e):
	return e.p+Vector3.UP*(1.655*Horde.SIZE[e.t])+Vector3.BACK.rotated(Vector3.UP,e.yaw)*(.14+.22*sin(e.swing*PI))*Horde.WIDTH[e.t]
func damage(e,amount,critical=false,direct=true):
	if e.life<=0 or victory or state=="dead":return
	if e.t==5:
		if direct and bull_phase=="stun":amount*=1.5
		if bull_phase=="break":amount*=.45
	if e.get("weak",0)>clock:amount*=1.5
	e.life-=amount
	if direct:
		if e.get("role","")=="heal" and critical:e.action=maxf(e.action,2.6)
		e.pain=1.
		hit=.12;crit=critical
	if e.life>0:return
	kills+=1
	streak=streak+1 if combo>0 else 1
	combo=2.8
	if batch_timer<=0:coin_batch=0
	reward(e)
	
	if batch_timer<=0:
		batch=0;batch_crit=false
		batch_timer=.65
		cue_count+=1
		sound("precision" if critical else "ding",-1.)
	batch+=1;batch_crit=batch_crit or critical
	if kills%22==0 and e.t!=5:drop(e.p)
	if corpses.size()<30:corpses.append(e)

func fire():
	if cd>0 or refill>0 or dash>0:return
	if wield(1):slash();return
	if wield(2):return
	if ammo<=0 and not wield(0):reload_energy();return
	var rate=(1.+.15*held(10))*(1.35 if wield(3) else 1.)
	cd=PERIOD[weapon]/rate
	var power=BASE[weapon]
	if boost>0:power*=1.4;boost-=1
	power*=power_stat()*.01*(1.+.20*held(11))
	shots+=1
	if not wield(0):ammo-=1
	if held(5):
		sword_count+=1
		if sword_count%10==0:line_hit(power_stat()*1.2,false)
	var start=player.position+Vector3.UP*1.63
	var basis_view=Basis.from_euler(Vector3(pitch,yaw,0))
	var total=7 if weapon==1 else 1
	for i in total:
		var spread=(.083 if weapon==1 else .009)*(1.-.63*zoom)
		var ray=Vector3(0,0,-1)
		if i==0 and weapon!=1 and (shots%3!=1 or player.velocity.length()>1.):
			ray.x=rng.randf_range(-spread,spread)*.44
			ray.y=rng.randf_range(-spread,spread)*.44
		if i>0:
			var angle=i*2.399+shots*.21
			ray=Vector3(cos(angle)*spread,sin(angle)*spread,-1.)
		ray=(basis_view*ray).normalized()
		if wield(0):ray=magnet(ray)
		var world_hit=wall(start,start+ray*135.)
		var end=world_hit.get("position",start+ray*135.)
		var dist=start.distance_to(end)
		var hits=[]
		for e in enemies:
			if e.life<=0:continue
			var mid=center(e)
			var at=(mid-start).dot(ray)
			if at<0 or at>dist+1.:continue
			var h=head(e)-start
			var t=h.dot(ray)
			var is_head=t>0 and t<dist and (h-ray*t).length()<.204*Horde.WIDTH[e.t]
			var q=start+ray*at-mid
			var radius=Horde.WIDTH[e.t]*(.54 if e.t==3 else .31)
			if not is_head and (at>=dist or Vector2(q.x,q.z).length_squared()>radius*radius or absf(q.y)>.72*Horde.SIZE[e.t]):continue
			hits.append([t if is_head else at,e,is_head])
		hits.sort_custom(func(a,b):return a[0]<b[0])
		var dmg=power
		var through=(2 if weapon==2 else 0)+held(12)
		for h in hits:
			var e=h[1]
			var d=dmg*(2.05 if h[2] else 1.)
			var contact=start+ray*h[0]
			damage(e,d,h[2])
			if i<2:sparks(contact,"aa3821",5)
			if through<=0:
				end=contact
				world_hit={}
				break
			through-=1
			dmg*=.69
		if world_hit and i<3:
			feedback.mark_hit(end,world_hit.normal,world_hit.collider,.13 if weapon!=2 else .19)
			sparks(end,"ffbe73",4)
		beam(camera.global_transform*Vector3(.14*(1.-zoom),-.136,-.83),end,TINT[weapon],.012 if weapon!=2 else .027,.046)
	sound("blaster_repeater" if weapon==0 else "blaster",-11.,[.87,.52,.66][weapon])
	feedback.pulse([.22,.49,.43][weapon])
	kick=minf(1.9,kick+[.58,1.52,1.19][weapon])
	flash.light_energy=[1.9,3.2,2.4][weapon]
	if ammo==0 and not wield(0):reload_energy()
var palette={}
func emissive(color):
	if not palette.has(color):
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(color)
		m.emission_enabled=true
		m.emission=Color(color)
		m.emission_energy_multiplier=1.48
		palette[color]=m
	return palette[color]
var unit=BoxMesh.new()
func orb(pos,radius,col):
	var node=MeshInstance3D.new()
	node.mesh=SphereMesh.new()
	node.mesh.radial_segments=10;node.mesh.rings=5
	node.scale=Vector3.ONE*radius*2.
	node.position=pos
	node.material_override=emissive(col)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
func effect(node,ttl,velocity=Vector3.ZERO,expand=0.):
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	fx.append({"node":node,"ttl":ttl,"v":velocity,"expand":expand})
func beam(a,b,col,thickness,ttl):
	if fx.size()>=135 or a.distance_to(b)<.01:return
	var n=MeshInstance3D.new()
	n.mesh=unit
	n.material_override=emissive(col)
	var axis=(b-a).normalized()
	n.transform=Transform3D(Basis.looking_at(axis,Vector3.RIGHT if absf(axis.y)>.95 else Vector3.UP)*Basis.from_scale(Vector3(thickness,thickness,a.distance_to(b))),(a+b)*.5)
	effect(n,ttl)
func sparks(p,col,n):
	for i in n:
		if fx.size()>113:return
		var a=MeshInstance3D.new()
		a.mesh=unit
		a.material_override=emissive(col)
		a.scale=Vector3(.016,.015,.052)
		a.position=p
		var v=Vector3(sound_rng.randf_range(-2,2),sound_rng.randf_range(0,3),sound_rng.randf_range(-2,2))
		a.rotation=Vector3(v.x,v.y,v.z)
		effect(a,.17,v)
func ring(p,col,radius):
	var a=MeshInstance3D.new()
	a.mesh=TorusMesh.new()
	a.mesh.inner_radius=.96
	a.mesh.outer_radius=1.
	a.mesh.rings=36;a.mesh.ring_segments=5
	a.position=p+Vector3.UP*.18
	a.scale=Vector3.ONE*.2
	a.material_override=emissive(col)
	effect(a,.31,Vector3.ZERO,radius/.31)
func drop(p):
	var a=MeshInstance3D.new()
	a.mesh=preload("res://art/supply.res")
	a.position=p+Vector3.UP*.47
	a.scale=Vector3.ONE*.27
	add_child(a)
	var glow=orb(a.position+Vector3.UP*.31,.066,"72ffb3")
	if drops.size()>=24:
		var old=drops.pop_front()
		old.node.queue_free()
		old.light.queue_free()
	drops.append({"node":a,"light":glow})
func update_fx(dt):
	for a in fx:
		a.ttl-=dt
		if a.ttl<=0:a.node.queue_free()
		elif a.expand>0:a.node.scale+=Vector3.ONE*a.expand*dt
		elif a.v!=Vector3.ZERO:
			a.v.y-=12.*dt
			a.node.position+=a.v*dt
	fx=fx.filter(func(a):return a.ttl>0)
	for a in acids:
		a.ttl-=dt
		var p=a.node.position
		a.node.position+=a.v*dt
		if wall(p,a.node.position):a.ttl=0.
		elif a.node.position.distance_to(player.position+Vector3.UP)<.65:
			hurt(14.+sector*.54);a.ttl=0.
		if a.ttl<=0:a.node.queue_free()
	acids=acids.filter(func(a):return a.ttl>0)
	for a in drops.duplicate():
		a.node.rotate_y(dt)
		var d=a.node.position.distance_to(player.position)
		if d<1.8 or d>90.:
			if d<90.:
				hp=minf(max_hp(),hp+22.)
				sound("weapon_change",-12.,1.46)
				say("拾取  /  医疗补给",.87)
			a.node.queue_free();a.light.queue_free();drops.erase(a)
	for e in corpses:e.fall=minf(1.01,e.fall+dt*1.28)
	corpses=corpses.filter(func(e):return e.fall<1.)
func render():
	horde.render(enemies+corpses,camera.position,-camera.basis.z)
func _physics_process(dt):
	hud.queue_redraw()
	if state=="title":
		clock+=dt
		enemies[0].phase=clock*1.5
		enemies[0].swing=.125+.044*sin(clock*1.26)
		render()
	if state!="play":return
	tick+=1
	clock+=dt
	safe-=dt;dash=maxf(0.,dash-dt);dash_cd-=dt;burst-=dt;cd-=dt
	over=maxf(0.,over-dt);waited+=dt;combo-=dt
	hit-=dt;notice-=dt;batch_timer-=dt
	
	if refill>0:
		refill=maxf(0.,refill-dt)
		if refill<=0:ammo=capacity()
	move(dt)
	view(dt)
	extras(dt)
	if belt<0 and not throwing and not victory and (click>0 or (not aim_lock and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))):
		var old=shots
		fire()
		if shots!=old:click=0.
	click-=dt
	var speed=1.
	brains(dt*speed)
	update_fx(dt)
	enemies=enemies.filter(func(e):return e.life>0)
	if state=="play":
		journey(dt)
	render()


const BOSS_HP=13800.
const Gear=preload("res://gear.gd")
var gear=Gear.new()
var active=0
var cash=0
var encounter=0
var meters=0
var elites=0
var event_count=0
var items=[]
var bag=[-1,-1,-1]
var selected=0
var belt=-1
var vest_yaw=0.
var throwing=false
var missiles=[]
var burns=[]
var slide=0.
var slide_cd=0.
var hook_cd=0.
var hook_time=0.
var anchor=Vector3.ZERO
var slowed=0.
var repair_cd=8.
var radar=[]
var scan_cd=0.
var ability_tick=0.
var slash_clock=0.
var sword_count=0
var points=[]
var nearby=null
var visited={}
var stock=[]
var shop_roll=false
var event_id=0
var path_notes=[]
var last_reason="感染者"
var hint_seen=false
var timer=0.
var alarm=false
var modal=""
var chosen=null
var options=[]
var victory=false
var boss_active=false
var boss=null
var bull_phase=""
var bull_time=0.
var rush_dir=Vector3.ZERO
var frenzy=false
var extra=false
var crashes=0
var support_cd=0.

var coin_batch=0
var choice_title=""
var choice_body=""
var injury=0
var focus_point=null
const STRINGS=["救护车警报","失联电台","污染样本"]
const TROPHIES=["惯性核心","重装背板","回收义肢"]
var relic=""
func reset_points():
	for t in points:
		if is_instance_valid(t.node):t.node.free()
	points.clear()
	nearby=null
	focus_point=null
	for a in missiles+burns:
		if is_instance_valid(a.node):a.node.free()
	missiles.clear()
	burns.clear()
	gear.vest.hide()
	gear.knife.hide()
	gear.dome.hide()
	gear.rain.emitting=false
	city.sun.light_energy=1.75
	city.env.ambient_light_energy=.93
	city.env.fog_light_color=Color("849aa4")
func start_run():
	reset_points()
	visited={}
	path_notes=[];last_reason="感染者";hint_seen=false
	stock=[]
	shop_roll=false
	items=[]
	cash=0;encounter=0;meters=0;elites=0;event_count=0
	bag=[-1,-1,-1];selected=0;belt=-1;throwing=false
	slide=0.;slide_cd=0.;hook_cd=0.;hook_time=0.;slowed=0.;repair_cd=8.
	radar=[];scan_cd=0.;ability_tick=0.;slash_clock=0.;sword_count=0
	timer=0.;alarm=false;modal="";chosen=null;victory=false;boss_active=false;boss=null
	bull_phase="";frenzy=false;crashes=0;support_cd=0.;
	injury=0;relic="";shield=0.
	gear.refresh(bag,selected)
	event_id=0 if seed_id==38016 else rng.randi_range(0,2)
	point("starter","应急物资",Vector3(1.8,0,-42))
	point("clinic","诊所 · 前台",Vector3(-14,.08,-70))
	point("garage","维修站 · 补甲",Vector3(14,.08,-310))
	point("event",STRINGS[event_id],Vector3(-2,0,-421),"ffb15d")
	point("shop","旧油站 · 行商",Vector3(2,0,-499),"ffc55d")
	point("charge","应急充能",Vector3(-2,0,-544))
	point("gate","收费站 · 封锁闸",Vector3(0,0,-577),"ff745e")
	say("向北穿过车队   /   TAB 查看路线",3.)
	road_pack(5,19.)
func point(kind,name_,p,tone="75e3d2",val=-1):
	var root=Node3D.new()
	add_child(root)
	root.position=p
	var data={"id":kind,"name":name_,"p":p,"node":root,"val":val,"color":tone}
	points.append(data)
	if kind=="throw":
		root.position.y+=.18
		var item=Node3D.new()
		root.add_child(item)
		item.scale=Vector3.ONE*2.2
		gear.pack(item,val)
	elif kind=="armor":
		gear.box(root,Vector3(0,.19,0),Vector3(.43,.36,.17),"4e717a")
	elif kind=="gate":
		for side in [-1,1]:
			gear.box(root,Vector3(side*4,1.45,0),Vector3(.4,2.9,.6),"30373b")
			for i in 5:gear.box(root,Vector3(side*4,.45+i*.49,.31),Vector3(.39,.17,.02),tone,true)
		gear.box(root,Vector3(0,1.23,0),Vector3(8,.16,.18),"e8c89a")
	else:
		var mesh=MeshInstance3D.new()
		mesh.mesh=preload("res://art/supply.res")
		root.add_child(mesh)
		mesh.position.y=.48
		mesh.scale=Vector3.ONE*.41
		if kind=="shop":
			for s in [-1,1]:
				gear.box(root,Vector3(s*2,1.55,0),Vector3(.17,3.1,.17),"795f48")
			gear.box(root,Vector3(0,3.1,0),Vector3(5,.19,3.4),"725035")
			gear.box(root,Vector3(0,2.97,.56),Vector3(3,.065,.15),tone,true)
			gear.box(root,Vector3(0,.56,.51),Vector3(3.8,1.08,.64),"45443c")
			var lamp=OmniLight3D.new()
			root.add_child(lamp)
			lamp.position=Vector3(0,2,1)
			lamp.light_color=Color(tone);lamp.omni_range=7;lamp.light_energy=3.
			gear.box(root,Vector3(0,1.25,-.43),Vector3(.54,.82,.35),"293831")
			gear.shape(root,SphereMesh.new(),Vector3(0,1.86,-.43),Vector3(.32,.2,.32),"363533")
			gear.box(root,Vector3(0,1.88,-.28),Vector3(.26,.053,.067),"191e1d")
	var small=kind in ["throw","armor"]
	gear.box(root,Vector3(0,.45 if small else 1.1,0),Vector3(.32 if small else .76,.048,.075),tone,true)
	var t=Label3D.new()
	t.font=city.font;t.font_size=50;t.pixel_size=.0075
	t.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	t.modulate=Color(tone)
	t.text=name_
	t.position.y=.82 if small else 1.8
	if kind=="shop":t.position.y=3.65
	t.visibility_range_end=6 if small else 36
	root.add_child(t)
	data.label=t
	root.visible=false
	return data
func consume(a):
	if a==null or not points.has(a):return
	a.node.queue_free()
	points.erase(a)
	if nearby==a:nearby=null
func held(i):return items.count(i)
func can_get(i):return held(i)<(2 if i>=8 else 1)
func give(i):
	if not can_get(i):cash+=20;return
	items.append(i)
	if i==7:shield=minf(60,shield+40)
	if i==8:hp+=20
	if i==13:ammo=capacity()
	say("获得   /   "+Gear.ITEMS[i][0])
	sound("weapon_change",-8.,1.23)
func roll_pool(pool,n):
	var bag_=[]
	for i in pool:
		if can_get(i) and i not in bag_:bag_.append(i)
	var arr=[]
	while arr.size()<n and bag_.size():arr.append(bag_.pop_at(rng.randi()%bag_.size()))
	return arr
func loot_options(first,pool,n):
	var result=roll_pool(first,1)
	for i in roll_pool(pool,20):
		if i not in result and result.size()<n:result.append(i)
	return result
func refill_shop():
	var old=stock.duplicate()
	stock=[-2]
	for group in [[7,8,9],[0,1,2,3,4,5,6],[10,11,12,13]]:
		var arr=roll_pool(group,2)
		if group[0]==0:
			var good=[]
			for i in Gear.MATCH[active]:
				if group.has(i) and can_get(i):good.append(i)
			for pair in Gear.PAIRS:
				for j in 2:
					if held(pair[j]) and group.has(pair[1-j]) and can_get(pair[1-j]):good.append(pair[1-j])
			if good:arr=loot_options(good,group,2)
		while arr.size()<2:arr.append(-1)
		stock.append_array(arr)
	for i in old.size():
		if old[i]==-1:stock[i]=-1
func menu_choice(kind,title_,info,opts,p=null):
	chosen=p;modal=kind;options=opts;choice_title=title_;choice_body=info
	throwing=false
	set_state("choice")
func close_choice():
	if modal=="relic":set_state("win")
	else:set_state("play")
func present(kind,p,ids):
	var arr=[]
	for i in ids:arr.append([Gear.ITEMS[i][0],Gear.ITEMS[i][1],i])
	menu_choice(kind,p.name,"选一件随身携带，效果立即生效",arr,p)
func shop():
	if not stock:refill_shop()
	if "行商" not in path_notes:path_notes.append("行商")
	var arr=[]
	for i in stock:
		if i==-1:arr.append(["已售出","",0])
		elif i==-2:arr.append(["医疗补给","恢复 30 生命",20])
		else:arr.append([Gear.ITEMS[i][0],Gear.ITEMS[i][1],Gear.ITEMS[i][2]])
	arr.append(["已刷新" if shop_roll else "更新库存","每局一次",10])
	menu_choice("shop","外环行商","旧币   %d      /      生命   %d · %d      /      护甲   %d"%[cash,ceili(hp),max_hp(),ceili(shield)],arr)
func interact():
	if state!="play" or nearby==null:return
	var a=nearby
	match a.id:
		"starter","medloot","techloot","paired":
			var preferred=[0,1,7,8] if a.id=="medloot" else Gear.MATCH[active]
			if a.id=="techloot":preferred=[2,3,10,11,12,13]
			present(a.id,a,loot_options(preferred,range(14),3 if a.id=="starter" else 2))
		"loot":present("loot",a,[a.val])
		"swap":
			if over>0:say("主动效果结束后可换装");return
			menu_choice("swap","替换主动","保留当前充能，原道具留在这里",[[Gear.ACTIVE[a.val][0],Gear.ACTIVE[a.val][1],a.val]],a)
		"clinic":hp=minf(max_hp(),hp+15);consume(a);say("前台药剂   +15")
		"garage":
			if max_shield()<=0:say("需要板甲或纳米机器人");return
			shield=max_shield();consume(a);say("护甲已修复")
		"throw":take_throw(a,true)
		"shop":shop()
		"charge":
			if over>0 or charge>=100:say("结束主动并消耗充能后再使用");return
			charge=100.;consume(a);say("主动已充满")
		"event":
			var info=["引发 8 秒警报，回来领取配合道具","35 秒内接通北侧电源，再返回电台","本局生命上限 −15，选取一件特殊被动"][event_id]
			menu_choice("event",STRINGS[event_id],"完成高风险选项可获得 15 遭遇值",[["接受挑战",info],["安全离开","取走 10 点治疗，结束事件"]],a)
		"switch":
			consume(a)
			point("return","返回电台",Vector3(-2,0,-421),"ffc565")
		"return":
			finish_event();cash+=25;consume(a)
			if not stock:refill_shop()
			var goods=[]
			for p in stock:
				if p>=0:goods.append(Gear.ITEMS[p][0])
			menu_choice("radio","电台上线    /    旧币 +25","行商现有库存    ·    "+"   ".join(goods),[])
		"gate":
			if meters<576 and encounter>=100:say("再靠近闸杆一步");return
			if encounter<100:say("封锁中   /   还需 %d 点遭遇值"%(100-encounter));return
			menu_choice("gate","穿过收费站","过闸后无法返回行商。听见刮地声，利用水泥岛避开冲撞。",[["进入战区","挑战破门者"]],a)
func pick(i):
	if i<0 or i>=options.size():return
	var a=chosen
	if modal=="shop":
		if (i==7 and shop_roll) or (i<7 and stock[i]==-1):return
		var cost=options[i][2]
		if cash<cost:choice_body="旧币不足    /    余额 %d"%cash;return
		if i>0 and i<7 and not can_get(stock[i]):choice_body="已达到携带上限";return
		if i==0 and hp>=max_hp():choice_body="生命已满    /    余额 %d"%cash;return
		cash-=cost
		if i==7:shop_roll=true;refill_shop()
		else:
			if i==0:hp=minf(max_hp(),hp+30)
			else:give(stock[i])
			stock[i]=-1
		shop()
		return
	if modal=="gate":start_boss();return
	if modal=="relic":relic=TROPHIES[i];set_state("win");return
	if modal=="swap":
		var old=active;active=a.val;a.val=old;a.name=Gear.ACTIVE[old][0];a.label.text=a.name
		say("已装备   /   "+Gear.ACTIVE[active][0]);close_choice();return
	if modal=="event":
		consume(a);close_choice()
		if i==1:hp=minf(max_hp(),hp+10);return
		if event_id==0:
			timer=8;alarm=true;road_pack(9,17.);say("警报响起   /   8 秒后回收")
		elif event_id==1:
			timer=35;point("switch","电源开关",Vector3(2,0,-460),"ffc565")
			say("前往北侧电源，再返回电台",3.)
		else:
			injury=15;hp=minf(hp,max_hp());finish_event()
			point("paired","污染样本",a.p,"bc9ce8")
		return
	if modal=="starter":
		if not add_throw(0):point("throw",Gear.NAMES[0],a.p,Gear.COLOR[0],0)
	if modal=="paired" and event_id==0:finish_event()
	give(options[i][2]);consume(a);close_choice()
	if modal=="starter":say("低头点选胸前投掷物   /   G 投出",2.4)
	if modal in ["techloot","medloot"]:path_notes.append("诊所" if modal=="medloot" else "维修站")
func finish_event():
	encounter+=15;event_count+=1;timer=0;alarm=false
	path_notes.append(STRINGS[event_id])
func add_throw(i):
	var slot=bag.find(-1)
	if slot<0:return false
	bag[slot]=i
	if bag[selected]<0:selected=slot
	gear.refresh(bag,selected)
	return true
func take_throw(a,swap=false):
	if not add_throw(a.val):
		if not swap:return
		var old=bag[selected];bag[selected]=a.val
		point("throw",Gear.NAMES[old],a.p,Gear.COLOR[old],old)
		gear.refresh(bag,selected)
	say("收纳   /   "+a.name,.85)
	consume(a)
func road_point(ahead):
	var x=roundf(player.position.x/48.)*48.
	return Vector3(x,0,minf(6.,player.position.z-ahead))
func road_pack(n,ahead):
	var base=road_point(ahead)
	if base.z< -573:base.z=player.position.z+18.
	for i in n:
		var at=base+Vector3((i%5-2)*1.15+rng.randf_range(-.3,.3),0,-(i/5)*1.35)
		var roll=rng.randf()
		var t=0 if roll>.38 else (1 if roll>.09 or meters<65 else 3)
		spawn(t,at)
func elite(pos,kind):
	var e=spawn(4,pos)
	e.home=pos;e.role=kind;e.told=false;e.life=510. if kind!="chain" else 460.
	e.action=3.;e.rush=0.;e.vector=Vector3.ZERO
func reward(e):
	if e.t==5:
		victory=true
		safe=999
		return
	var big=e.t==4
	if over<=0:
		var before=charge
		charge=minf(100.,charge+(20 if big else 4))
		if before<100 and charge>=100:say("Q   "+Gear.ACTIVE[active][0]+" 就绪");sound("weapon_change",-11,1.6)
	if not boss_active:
		encounter+=20 if big else 1
		cash+=12 if big else 1
		coin_batch+=12 if big else 1
	if big:
		elites+=1
		match e.get("role","chain"):
			"heal","iron":
				var doc=e.role=="heal"
				var place=Vector3(-30,.1,-72) if doc else Vector3(30,.1,-312)
				point("medloot" if doc else "techloot","诊所药柜" if doc else "车间藏品",place,"ffc261")
				say("精英已消灭   /   搜查室内金色补给",2.5)
			_:
				var toss=rng.randf()
				if toss<.7:
					var pool=roll_pool(range(7,14) if toss<.45 else range(7),1)
					if pool:point("loot",Gear.ITEMS[pool[0]][0],e.p,"ffc261",pool[0])
				var other=(active+1+rng.randi()%4)%5
				point("swap",Gear.ACTIVE[other][0],e.p+Vector3.RIGHT,"be95ff",other)
	else:
		if held(1) and rng.randf()<.1:hp=minf(max_hp(),hp+6)
		if rng.randf()<(.09 if held(6) else .05):
			var grenade=rng.randi()%3
			point("throw",Gear.NAMES[grenade],e.p,Gear.COLOR[grenade],grenade)
		if max_shield()>0 and rng.randf()<.08:point("armor","护甲片",e.p,"73cbea")
func elite_action(e,dt,d,forward):
	if not e.told and d<20. and e.seen:
		e.told=true
		say({"heal":"护巢者    /    打断它的治疗","iron":"铁壳工    /    诱导冲撞","chain":"拖链者    /    冲刺挣脱"}[e.role],1.5)
	e.action-=dt
	if e.rush>0:
		e.rush-=dt
		var a=e.p+Vector3.UP
		if wall(a,a+e.vector*(dt*11+.75)):
			e.frozen=1.8;e.rush=0.
		elif d<1.6:hurt(22.);e.rush=0.
		else:e.p+=e.vector*dt*11
		return true
	if e.action<=0 and e.seen and d<16:
		e.action=5.
		match e.role:
			"heal":
				ring(e.p,"6ef3a5",6.)
				for enemy in enemies:
					if enemy.t<4 and enemy.life>0 and enemy.p.distance_to(e.p)<6 and not wall(e.p+Vector3.UP,enemy.p+Vector3.UP):
						enemy.life=minf(enemy.life+25,Horde.HP[enemy.t]*1.4)
			"iron":
				e.vector=forward;e.rush=.88;e.frozen=.85
				beam(e.p+Vector3.UP*.25,e.p+forward*10+Vector3.UP*.25,"fc8c35",.05,.85)
			"chain":
				beam(e.p+Vector3.UP,player.position+Vector3.UP,"ff783e",.035,.36)
				slowed=1.7;say("拖链   /   Shift 挣脱",1.)
	return false
func start_boss():
	set_state("play")
	boss_active=true;meters=576
	enemies.clear();corpses.clear()
	reset_points()
	for a in acids:a.node.queue_free()
	acids=[]
	player.position=Vector3(0,.04,-578)
	player.velocity=Vector3.ZERO
	yaw=0;pitch=0;safe=1.;dash=0;hook_time=0;slide=0
	over=0.;timer=0;belt=-1;throwing=false
	device.visible=true
	city.stream(player.position,true)
	boss=spawn(5,Vector3(0,0,-605))
	boss.life=BOSS_HP
	bull_phase="hunt";bull_time=2.3;extra=false
	say("破门者     /     引诱它撞向水泥岛",2.)
	view(0.)
func bull(e,dt,d,forward):
	if not frenzy and e.life<=BOSS_HP*.55:
		frenzy=true
		bull_phase="break";bull_time=2.1;e.swing=0
		say("侧栏破裂   /   注意两翼",2.)
		for side in [-1,1]:
			for j in 3:spawn(1,Vector3(side*17,0,-595+j*2))
		sound("enemy_attack",-2,.48)
	bull_time-=dt
	match bull_phase:
		"break":
			e.gait=.15
			if bull_time<=0:bull_phase="hunt";bull_time=.3
		"hunt":
			if bull_time>0:return false
			if not e.seen and bull_time> -2.:return false
			bull_phase="wind";bull_time=1.3;extra=frenzy;e.swing=0.;rush_dir=forward
			sound("enemy_attack",-3,.6)
		"wind":
			if bull_time>.6:rush_dir=forward
			e.yaw=atan2(rush_dir.x,rush_dir.z)
			if tick%5==0:
				var from=e.p+Vector3.UP*.17
				var to=from+rush_dir*25.
				beam(from,wall(from,to).get("position",to),"ff4521",.075,.11)
			if bull_time<=0:bull_time=1.36;bull_phase="rush";e.struck=false
		"rush":
			var a=e.p+Vector3.UP
			var next=e.p+rush_dir*(20.*dt)
			if wall(a,next+Vector3.UP+rush_dir*.74):
				bull_phase="stun";bull_time=2.;crashes+=1
				ring(e.p,"f4bd67",4);sparks(a,"ffa631",18)
				sound("enemy_destroy",-4,.57)
				say("撞击硬直   /   直击 +50%",1.5)
			else:
				e.p=next;e.phase+=dt*16;e.gait=1
				if d<2.45 and not e.struck:
					hurt(39);e.struck=true
				if bull_time<=0 or e.p.z> -577:
					e.p.z=minf(-577,e.p.z)
					if extra:
						extra=false;bull_phase="wind";bull_time=.96;rush_dir=forward
						sound("enemy_attack",-3,.69)
					else:bull_phase="hunt";bull_time=3.
		"stun":
			e.pain=.6
			if bull_time<=0:bull_phase="hunt";bull_time=3.
	return true
func check_route():
	for packet in [[16,7],[58,8],[96,11],[129,11],[178,10],[216,10],[248,12],[292,12],[341,11],[382,10],[428,12],[475,6]]:
		if meters>=packet[0] and not visited.has(packet[0]):
			visited[packet[0]]=true;road_pack(packet[1],rng.randf_range(19,26))
			break
	if meters>=40 and not visited.has("ward"):
		visited.ward=true
		elite(Vector3(-29,.08,-72),"heal")
		for i in 4:spawn(0,Vector3(-24+i*2,.1,-72+(1 if i%2 else -1)*3))
	if meters>=265 and not visited.has("iron"):
		visited.iron=true;elite(Vector3(30,.1,-312),"iron")
		for i in 5:spawn(1,Vector3(23+i*2,.1,-312+(1 if i%2 else -1)*3))
	if meters>=315 and not visited.has("chain"):
		visited.chain=true;elite(Vector3(-10,0,-337),"chain")
	if meters>=538 and encounter<100 and support_cd<=0:
		var n=0
		for e in enemies:
			if e.p.distance_to(player.position)<32 and e.seen:n+=1
		var count=mini(12-n,100-encounter-n)
		if count>0:road_pack(count,18.)
		support_cd=4
func journey(dt):
	if victory:
		menu_choice("relic","收费站已突破","首领战利品   /   仅记入本次战报，领取后结束试玩",[[TROPHIES[0],"成功闪避后强化下一次直击"],[TROPHIES[1],"破盾后获得快速换能"],[TROPHIES[2],"完美换能保留剩余强化"]])
		return
	if held(4):
		scan_cd-=dt
		if scan_cd<=0:
			scan_cd=.5;radar=[]
			for e in enemies:
				if e.p.distance_to(player.position)<25:radar.append([e.p,e.t])
	if boss_active:return
	if not hint_seen and meters>26:
		hint_seen=true
		say("靠近物资按 E   /   补给在前方道路右侧",2.5)
	meters=maxi(meters,mini(576,roundi(-player.position.z)))
	sector=1+meters/192
	support_cd-=dt
	check_route()
	if timer>0:
		timer-=dt
		if timer<=0:
			if alarm:point("paired","警报柜 · 回收",Vector3(-2,0,-421),"ffce74");say("柜门已打开")
			else:
				for a in points.duplicate():
					if a.id in ["switch","return"]:consume(a)
				say("电台断线")
	nearby=null
	focus_point=null
	var best_dist=3.25
	var front=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	for a in points.duplicate():
		var delta=a.p-player.position
		var dist=delta.length()
		a.node.visible=dist<78.
		if a.id=="gate":
			a.label.text="闸门就绪" if encounter>=100 else "封锁中   /   差 %d 点"%(100-encounter)
		if dist>75:continue
		if dist<1.65:
			if a.id=="armor" and shield<max_shield():shield=minf(max_shield(),shield+12);consume(a);continue
			if a.id=="throw" and bag.has(-1):take_throw(a);continue
		if a.id=="armor":continue
		if a.id=="gate" and dist<=2.1:meters=576
		if dist<best_dist and (dist<1.55 or front.dot(delta.normalized())>.2):
			if not wall(camera.position,a.p+Vector3.UP):
				best_dist=dist;nearby=a
		if a.id not in ["throw","armor"] and delta.dot(front)>0 and (not focus_point or dist<focus_point.p.distance_to(player.position)):
			focus_point=a
func power_stat():return 100.+15.*held(9)
func wield(i):return over>0 and active==i
func line_hit(dmg,laser):
	var src=camera.position
	var ray=-camera.global_basis.z
	var dest=src+ray*115
	dest=wall(src,dest).get("position",dest)
	if laser:
		for side in [-1,1]:
			beam(src+camera.global_basis*Vector3(.069*side,-.047,-.13),dest,"ff0d02",.021,.12)
	else:beam(src+Vector3.DOWN*.15,dest,"95ffcd",.09,.17)
	for e in enemies:
		var rel=center(e)-src
		var k=ray.dot(rel)
		if k>0 and k<src.distance_to(dest) and (rel-k*ray).length()<(1.15 if not laser else .71)*Horde.SIZE[e.t]:
			damage(e,dmg,false,false)
func magnet(ray):
	var weight=.76
	var result=ray
	for e in enemies:
		if e.life<=0:continue
		var d=center(e)-camera.position
		var v=d.normalized().dot(ray)
		if v>weight and not wall(camera.position,center(e)):weight=v;result=d.normalized()
	return result
func slash():
	cd=.43;slash_clock=.36;shots+=1
	sound("weapon_change",-3,1.7);feedback.pulse(.45)
	for e in enemies:
		var v=e.p-player.position
		if v.length()<5.3 and v.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))>.25 and not wall(camera.position,center(e)):
			damage(e,power_stat()*2)
			sparks(center(e),"ff7054",5)
	for k in range(-7,7):
		var a=camera.position+Vector3.FORWARD.rotated(Vector3.UP,yaw+k*.16)*2.
		var b=camera.position+Vector3.FORWARD.rotated(Vector3.UP,yaw+(k+1)*.16)*2.
		beam(a,b,"86f7f1",.025,.12)
func hook():
	if not held(3) or hook_cd>0:return
	var a=camera.position
	var ray=-camera.global_basis.z
	var hit_data=wall(a,a+ray*20)
	var closest=21.
	if hit_data:anchor=hit_data.position;closest=a.distance_to(anchor)
	for e in enemies:
		var v=center(e)-a
		var k=v.dot(ray)
		if k>0 and k<closest and (v-ray*k).length()<1:
			anchor=center(e);closest=k
	if closest<=20 and closest>2.2:
		hook_time=.8;hook_cd=6.;sound("weapon_change",-7,1.22)
func throw_now():
	throwing=false
	if bag[selected]<0:return
	var id=bag[selected]
	var node=Node3D.new()
	add_child(node)
	gear.pack(node,id)
	node.position=camera.position
	var vel=-camera.global_basis.z*18+Vector3.UP*3
	missiles.append({"node":node,"v":vel,"id":id,"ttl":2.6})
	bag[selected]=-1
	for j in 3:
		if bag[j]>=0:selected=j;break
	gear.refresh(bag,selected)
	sound("jump_a",-9,1.5)
func detonate(p,i):
	var radius=[4.,3.,4.][i]
	var c=Gear.COLOR[i]
	ring(p,c,radius);sparks(p,c,19)
	sound("enemy_destroy",-3,.72);feedback.pulse(.58)
	if i==1:
		var a=gear.shape(self,CylinderMesh.new(),p,Vector3(radius,.017,radius),c,true)
		burns.append({"node":a,"ttl":6.})
		return
	for e in enemies:
		var d=e.p.distance_to(p)
		if d>radius or wall(p+Vector3.UP*.22,center(e)):continue
		if i==2:e.weak=clock+5.;e.pain=1.
		else:damage(e,power_stat()*1.3*(1.-.78*d/4.),false,false)
func extras(dt):
	slide-=dt;slide_cd-=dt;hook_cd-=dt;slowed-=dt
	slash_clock=maxf(0,slash_clock-dt)
	if held(0):
		repair_cd-=dt
		if repair_cd<=0:repair_cd=8;shield=minf(max_shield(),shield+5)
	for m in missiles.duplicate():
		var prev=m.node.position
		m.ttl-=dt;m.v.y-=dt*19.
		var next=prev+m.v*dt
		var h=wall(prev,next)
		m.node.rotate_x(dt*7.)
		m.node.position=next
		for e in enemies:
			if center(e).distance_to(next)<.87:m.ttl=0;break
		if h or m.ttl<=0:
			detonate(h.get("position",next)+Vector3.UP*.06,m.id)
			m.node.queue_free();missiles.erase(m)
	for b in burns.duplicate():
		b.ttl-=dt
		if tick%7==0:sparks(b.node.position+Vector3(rng.randf_range(-2,2),0,rng.randf_range(-2,2)),"ff8400",3)
		for e in enemies:
			if e.p.distance_to(b.node.position)<3 and not wall(b.node.position+Vector3.UP*.25,center(e)):
				damage(e,dt*power_stat()*.28,false,false)
		if b.ttl<=0:b.node.queue_free();burns.erase(b)
	if throwing and tick%3==0:
		var pt=camera.position
		var vel=-camera.global_basis.z*18+Vector3.UP*3
		for k in 24:
			var next=pt+vel*.1+Vector3.DOWN*.095
			var h=wall(pt,next)
			if h:next=h.position
			beam(pt,next,"ffbc58",.013,.055)
			if h:break
			pt=next;vel.y-=1.9
	if pitch>-.79 or not gear.vest.visible:vest_yaw=yaw
	vest_yaw=yaw+clampf(wrapf(vest_yaw-yaw,-PI,PI),-.71,.71)
	gear.vest.visible=pitch<-.76 and bag!=[-1,-1,-1]
	gear.vest.position=camera.position
	gear.vest.rotation.y=vest_yaw
	belt=gear.hover(camera,bag)
	gear.knife.visible=wield(1) and not gear.vest.visible
	var f=slash_clock/.36
	gear.knife.transform=camera.transform*Transform3D(Basis.from_euler(Vector3(-.94,-.2,-.44+sin(f*PI)*1.92)),Vector3(.245-sin(f*PI)*.46,-.234,-.39))
	device.visible=not (wield(1) or wield(2) or gear.vest.visible)
	var dark=wield(4)
	if gear.dome.visible!=dark:
		gear.dome.visible=dark
		gear.rain.emitting=dark
		city.sun.light_energy=.39 if dark else 1.75
		city.env.ambient_light_energy=.52 if dark else .93
		city.env.fog_light_color=Color("211934" if dark else "849aa4")
	if dark:
		gear.dome.position=player.position
		gear.rain.position=player.position+Vector3.UP*10
		for e in enemies:
			if e.p.distance_to(player.position)<43 and (not e.has("home") or e.seen):
				damage(e,dt*power_stat()*.12,false,false)
	if wield(2):
		ability_tick-=dt
		if ability_tick<=0:
			ability_tick+=.1;line_hit(power_stat()*.15,true)


