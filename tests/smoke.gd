extends SceneTree
var g
var failures=0
func _initialize():call_deferred("go")
func check(cond,label):
	if cond:print("PASS  ",label)
	else:
		failures+=1
		print("FAIL  ",label)
func poi(id):
	for a in g.points:
		if a.id==id:return a
	return null
func use_it(id):
	g.nearby=poi(id)
	g.interact()
func press(k,down=true):
	var evt=InputEventKey.new()
	evt.physical_keycode=k
	evt.keycode=k
	evt.pressed=down
	g._input(evt)
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	if not g.has_method('begin'):quit(2);return
	g.muted=true;g.wind.stop()
	g.set_physics_process(false)
	g.begin(38016)
	await physics_frame
	await physics_frame
	check(g.state=="play" and g.enemies.size()==5,"deploy")
	var dt=1./60
	for i in 10:g._physics_process(dt)
	press(KEY_TAB)
	var old=g.clock
	for j in 12:g._physics_process(dt)
	check(g.clock==old and g.state=="stats","Tab freeze")
	press(KEY_TAB,false)
	check(g.state=="play","Tab release")
	use_it("starter");g.pick(0)
	check(g.bag[0]==0 and g.items.size()==1 and poi("starter")==null,"starter")
	for e in g.enemies:g.damage(e,500)
	check(g.charge==20 and g.encounter==5 and g.cash==5 and g.cue_count==1,"merged kills and income")
	for i in 5:
		g.active=i;g.charge=100;g.over=0;g.activate();g.cd=0;g.refill=0;g.ammo=2
		g.enemies.clear()
		var enemy=g.spawn(0,Vector3(0,0,-3))
		g.extras(.016)
		g.fire()
		check(g.charge==0 and g.over>0 and ((g.ammo==2) if i==0 else true) and (enemy.life<64 or i==3),"ability %d"%i)
		g.over=0
		g.extras(.016)
	g.bag=[0,1,2];g.selected=1;g.gear.refresh(g.bag,1)
	g.pitch=-1.064;g.yaw=0;g.view(.1);g.extras(.016)
	check(g.belt==1,"look down center")
	g.pitch=0;g.view(.016);g.extras(.016)
	g.throw_now()
	for j in 180:g.extras(dt)
	check(g.bag==[0,-1,2] and g.missiles.size()==0 and g.burns.size()==1,"throw and lava")
	g.meters=74
	g.city.stream(Vector3(0,0,-72),true)
	await physics_frame
	g.journey(.016)
	var found=false
	for e in g.enemies.duplicate():
		if e.t==4:
			g.damage(e,1000)
			found=true
	check(found and poi("medloot")!=null,"clinic")
	use_it("medloot");g.pick(0)
	g.items=[]
	g.give(7);g.give(0)
	g.repair_cd=.01;g.extras(.02)
	check(g.shield>=45 and g.max_shield()==60,"armor and nanobots")
	for i in 3:
		g.event_id=i
		if not poi("event"):g.point("event","test",Vector3.ZERO)
		use_it("event");g.pick(0)
		if i==0:g.journey(8.1);use_it("paired");g.pick(0)
		if i==1:use_it("switch");use_it("return");g.close_choice()
		check(g.event_count==i+1,"event %d"%i)
	g.cash=180;use_it("shop")
	g.pick(1);g.pick(7)
	check(g.cash<170 and g.shop_roll and g.stock[1]==-1,"shop")
	g.close_choice()
	g.encounter=99;use_it("gate")
	check(not g.boss_active,"gate requirement")
	g.encounter=100;g.meters=576
	use_it("gate");g.pick(0)
	await physics_frame
	await physics_frame
	check(g.boss_active and g.boss.life==g.BOSS_HP,"enter boss")
	g.boss.p=Vector3(7,0,-597)
	g.bull_phase="rush";g.bull_time=2;g.rush_dir=Vector3.BACK
	for i in 40:g.brains(dt)
	check(g.crashes==1 and g.bull_phase=="stun","pillar stun")
	g.damage(g.boss,g.BOSS_HP*.32)
	g.brains(dt)
	check(g.frenzy and g.enemies.size()==7,"boss phase 2")
	g.damage(g.boss,20000);g.safe=0;g.hurt(1000);g.journey(.02);g.pick(1)
	check(g.state=="win" and g.relic!="","victory overrides attacks")
	g.begin(38016)
	check(not g.items and g.cash==0 and not g.boss_active and g.bag==[-1,-1,-1] and g.shield==0,"new run")
	g.safe=0;g.hurt(555)
	check(g.state=="dead","defeat")
	print("RESULT ",failures)
	quit(failures)

