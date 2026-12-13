# Standalone input replay, outside res://. No writes to vehicle, route, camera or clock.
extends SceneTree
var scene
var mode:="short"
var capture:=false
var last:=""
var keys:={}
var pictures:={}
var ready_for_test:=false
var triggered_reset:=false
var wait_after:=0
var checks:=0
var rt:=0
var overrun_proved:=false
var final_overrun:=false
var floor_fps:=999.
var accumulated:=0.
var sampled:=0
var umin:=Vector2(10000,10000)
var umax:=Vector2(-1,-1)
var framing_count:=0
var clipped:=0
var frontmin:=Vector2(10000.,10000.)
var frontmax:=Vector2(-1.,-1.)
func _initialize():
	call_deferred("start")
func start():
	for word in OS.get_cmdline_user_args():
		if word=="capture": capture=true
		else: mode=word
	print("CASE ",mode," / rendering ",DisplayServer.get_name()," / scale ",Engine.time_scale)
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in 32: await process_frame
	if capture: save("start")
	ready_for_test=true
	rt=Time.get_ticks_msec()
func key(code,down):
	# Another test window can take keyboard focus and clear a held action.
	var held={KEY_W:"traction",KEY_S:"service",KEY_SHIFT:"creep"}.get(code,"")
	if keys.get(code,false)==down and (held=="" or Input.is_action_pressed(held)==down): return
	keys[code]=down
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func tap(code):
	key(code,true)
	key(code,false)
func save(label):
	if not capture or pictures.has(label): return
	pictures[label]=true
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	var directory=ProjectSettings.globalize_path("res://../checks") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("../checks").simplify_path()
	var err=im.save_png(directory.path_join(mode+"_"+label+".png"))
	if err!=OK: print("SAVE ERROR ",err)
func log_state(d,txt):
	print("%7.2fs   %s   section %d   s %.2f m   %.2f km/h   station %.3f   door %.2f   selected %d   reverse %s   alerts %d   missed %d   sidings %d" % [d.clock,txt,d.section,d.s,d.speed(),d.station_delta(),d.doors,d.selected,d.reverse,d.incidents,d.missed,d.sidings])
func fail(msg):
	push_error("FAIL "+msg)
	for k in keys: key(k,false)
	ready_for_test=false
	quit(1)
func _process(dt):
	if not ready_for_test or not scene or not scene.d.started: return false
	var d=scene.d
	if capture and d.clock>3 and Engine.get_frames_per_second()>0:
		floor_fps=minf(floor_fps,Engine.get_frames_per_second())
		accumulated+=Engine.get_frames_per_second()
		sampled+=1
	if d.section==4 and d.s>100 and d.s<d.rail.vertical+12 and capture:
		framing_count+=1
		var front=scene.cam.unproject_position(d.frame(9.).origin)
		frontmin=frontmin.min(front)
		frontmax=frontmax.max(front)
		if not root.get_visible_rect().has_point(front): clipped+=1
		for x in [-1.69,1.69]:
			for y in [0.,3.8]:
				for z in [-7.,7.]:
					var p=scene.cam.unproject_position(scene.train.global_transform*Vector3(x,y,z))
					if not root.get_visible_rect().has_point(p): clipped+=1
					umin=umin.min(p)
					umax=umax.max(p)
	return false
func _physics_process(_delta):
	if not ready_for_test: return false
	var d=scene.d
	var r=scene.rail
	checks+=1
	if checks>60*540:
		fail("time limit in test harness")
		return false
	if triggered_reset:
		if d.state!="idle" or d.started or d.s!=0. or d.v!=0. or d.clock!=0. or d.doors or d.boarded or d.reverse or d.incidents or d.missed or d.sidings or d.selected or d.section:
			fail("reset left state")
		elif wait_after>8:
			log_state(d,"RESTARTED cleanly")
			print("PASS ",mode,"   wall_s=",float(Time.get_ticks_msec()-rt)/1000.)
			quit(0)
		wait_after+=1
		return false
	if last!=str(d.section)+d.state+str(d.reverse):
		log_state(d,d.state)
		last=str(d.section)+d.state+str(d.reverse)
	if d.state=="done":
		if not d.boarded or abs(d.station_delta())>d.zone() or d.v!=0 or d.path!=(1 if mode=="short" else 2):
			fail("arrival rules")
			return false
		if d.dwell>1.8: save("terminal")
		if d.dwell>3.9:
			if d.doors<.999 or abs(scene.panels[0][0].position.z-scene.panels[0][1].z)<.8:
				fail("door motion")
				return false
			log_state(d,"ARRIVED")
			if mode=="recovery" and (not overrun_proved or not final_overrun or d.sidings!=1):
				fail("missing recovery")
				return false
			print("PASS ",mode,"    active_seconds=%.3f    first_error=%.3f m    terminal_error=%.3f m    wall_including_exit=%.3f s" % [d.clock,d.first_error,-d.station_delta(),.001*(Time.get_ticks_msec()-rt)])
			if sampled>0:
				print("FPS approx %.1f min %.1f. Bounding rectangle of entire car in %d wall frames "%[accumulated/sampled,floor_fps,framing_count],umin," .. ",umax," on ",root.get_visible_rect().size)
				print("Guideway 9 m ahead ",frontmin," .. ",frontmax,", clipped samples ",clipped)
				if clipped>0:
					fail("wall framing")
					return false
			ready_for_test=false
			quit(0)
		return false
	var w=false
	var s=false
	var creep=false
	var target=d.speed_limit()-1.25
	var nr=d.upcoming()
	var stop_dist=d.station_delta()
	var miss1=(mode in ["recovery","restart"] and not d.boarded and not overrun_proved)
	var miss2=(mode=="recovery" and d.section==4 and not final_overrun)
	var bypass=(mode in ["recovery","siding"] and d.sidings==0)
	if d.state=="load" or d.state=="close":
		if d.state=="load" and (abs(stop_dist)>d.zone() or d.v!=0. or d.missed and not overrun_proved): fail("bad load")
		if d.dwell>1.46: save("boarding")
		w=d.state=="close" or d.dwell>3.93
	elif d.state=="idle":
		w=true
	elif d.section==3 or d.backing_out:
		if not d.reverse:
			if d.s>13.: s=true
			if d.s>12 and d.v<.01:
				log_state(d,"stopped in siding")
				save("siding")
				tap(KEY_X)
		else:
			w=d.speed()<26.
			if d.section==0: save("backing")
	else:
		if d.section==0 and d.s>62: save("elevated")
		if d.section==0 and d.s>374: save("bridge")
		if d.section==2 and d.s>1367: save("seafront")
		if d.section==0 and not d.boarded and stop_dist<36: save("approach")
		if d.can_select() and not d.selected and d.switch_delta()<300 and not bypass:
			tap(KEY_A if mode=="short" else KEY_D)
			log_state(d,"choice")
		if d.section==0 and d.boarded and d.switch_delta()<94: save("junction")
		if d.section in [1,2] and d.s>412: save("diversion")
		if d.section==4:
			if d.s>r.arc-10: save("foot")
			if d.s>r.arc+74: save("wall")
			if d.s>r.vertical+36: save("ascent")
			if d.station_delta()<11: save("precision")
		if (miss1 or miss2) and stop_dist< -11.:
			s=true
			if d.v<.01:
				log_state(d,"overrun rejected")
				if d.doors>0 or d.missed==0 or d.state!="run": fail("overshoot opened doors")
				save("overrun" if miss1 else "last_overrun")
				if mode=="restart":
					key(KEY_S,false)
					key(KEY_W,false)
					tap(KEY_R)
					triggered_reset=true
					return false
				if miss1: overrun_proved=true
				else: final_overrun=true
				tap(KEY_X)
		else:
			if nr.x<200 and nr.y<target:
				var slow_dist=(d.v*d.v-pow((nr.y-1.5)/3.6,2))/(2.*d.BRAKE)
				if nr.x<maxf(4.,slow_dist+d.v*.5):
					target=nr.y-1.6
			if d.boarded and d.section==0 and d.switch_delta()<46.:
				target=minf(target,43.)
			if d.reverse: target=9.5
			w=d.speed()<target-1.
			s=d.speed()>target+1.
			if not (miss1 or miss2):
				var left=stop_dist*(-1. if d.reverse else 1.)
				if left<=d.stopping_distance()+.065 or (abs(stop_dist)<.56 and d.speed()<3):
					s=true
					w=false
				elif left<6 and d.speed()<6:
					creep=true
					w=true
					s=false
			if mode=="restart" and d.s<400: w=true;s=false
	key(KEY_W,w)
	key(KEY_S,s)
	key(KEY_SHIFT,creep)
	return false
