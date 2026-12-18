extends SceneTree
var g
var steps=0
var travel=true
var bought=false
var drift=0
var started=false
func _initialize():
	call_deferred("go")
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	if not g.has_method('begin'):quit(2);return
	g.set_physics_process(false)
	g.muted=true
	g.wind.stop()
	g.active=3
	g.begin(38016)
	var ev=InputEventKey.new()
	ev.keycode=KEY_W;ev.physical_keycode=KEY_W;ev.pressed=true
	Input.parse_input_event(ev)
	await physics_frame
	await physics_frame
	for i in 13200:
		if i%12==0:await physics_frame
		if g.state!="play":
			if g.state=="choice":
				if g.modal=="shop":
					for id in [9,11,10,7,8,13]:
						var slot=g.stock.find(id)
						if slot>=0:g.pick(slot)
					g.close_choice()
					print("traded   ",g.items)
				elif g.modal=="gate":
					g.pick(0)
					print("ENTER gate  ",g.clock," hp=",g.hp," shield=",g.shield," charge=",g.charge)
					continue
				else:g.pick(0)
			else:break
		var aim=null
		var dist=38.
		for enemy in g.enemies:
			var delta=g.head(enemy)-g.camera.position
			if enemy.life>0 and delta.length()<dist and not g.wall(g.camera.position,g.head(enemy)):
				aim=delta
				dist=delta.length()
		var run=not g.boss_active and g.player.position.z> -575.8 and (not aim or dist>30)
		if run!=travel:
			travel=run
			ev.pressed=run
			Input.parse_input_event(ev.duplicate())
			Input.flush_buffered_events()
		if run:
			g.yaw=0;g.pitch=0
		elif aim:
			g.yaw=atan2(-aim.x,-aim.z)
			g.pitch=atan2(aim.y,Vector2(aim.x,aim.z).length())
			g.click=.12
			if g.charge>=100 and (g.meters<475 or g.boss_active):g.activate()
		if g.nearby and g.nearby.id=="shop" and not bought:
			bought=true;g.interact();continue
		if g.refill>0 and g.refill/g.load_time()<.5:g.reload_energy()
		if g.boss_active:
			if not started:
				started=true
				var sidestep=InputEventKey.new()
				sidestep.keycode=KEY_D;sidestep.physical_keycode=KEY_D;sidestep.pressed=true
				Input.parse_input_event(sidestep)
			if g.bull_phase=="rush" and dist<9:g.sprint()
			if i%120==0:print("boss ",g.boss.life," HP ",g.hp," pos ",g.player.position)

		if g.nearby!=null and g.nearby.id in ["starter","charge","gate"]:g.interact()
		if g.state=="play":g._physics_process(1./60.)
		if i%1200==0:print(i," dist=",g.meters," at=",g.player.position," kills=",g.kills," HP=",g.hp," charge=",g.charge)
	print("STOP ",g.state," m=",g.meters," kills=",g.kills," E=",g.encounter," HP=",g.hp," time=",g.clock)
	quit()

