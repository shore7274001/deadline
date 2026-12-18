extends SceneTree
var g
func _initialize():call_deferred("go")
func snap(n):
	g.hud.queue_redraw()
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://preview/"+n+".png")
	print(n)
func at(p,ang=0.,tilt=0.):
	g.player.position=p
	g.yaw=ang;g.pitch=tilt;g.city.stream(p,true)
	await physics_frame
	g.view(.016);g.extras(.016);g.journey(.016);g.render()
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	if not g.has_method('begin'):quit(2);return
	g.set_physics_process(false)
	g.muted=true;g.wind.stop()
	await snap("title")
	g.begin(38016);g.notice=0
	await at(Vector3.ZERO)
	await snap("battle")
	g.enemies.clear()
	g.meters=62;g.charge=88
	await at(Vector3(0,.01,-72),PI/2)
	await snap("clinic")
	g.add_throw(0);g.add_throw(1);g.add_throw(2)
	g.give(0);g.give(5);g.give(7);g.give(3);g.notice=0
	await at(Vector3(-4,0,-72),PI/2,-1.08)
	await snap("belt")
	g.cash=85;g.encounter=90
	g.set_state("stats")
	await snap("tab")
	g.shop()
	await snap("shop")
	g.close_choice()
	g.start_boss()
	g.bull_phase="wind";g.rush_dir=Vector3.BACK
	g.bull_time=.6;g.tick=0;g.notice=0
	g.brains(.017);g.render()
	await snap("boss")
	g.bull_time=6.
	g.damage(g.boss,999999.)
	g.journey(.016);g.pick(0)
	await snap("win")
	quit()

