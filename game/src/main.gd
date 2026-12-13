extends Node3D
const Rail = preload("res://src/railway.gd")
const Drive = preload("res://src/drive.gd")
const Port = preload("res://src/harbor.gd")
const Train = preload("res://assets/Nightlink07/Tern07.glb")

var rail:=Rail.new()
var d:=Drive.new(rail)
var port:=Port.new()
var train: Node3D
var cam:=Camera3D.new()
var font:=SystemFont.new()
var digits:=SystemFont.new()
var bogies: Array[Node3D]=[]
var panels: Array = []
var pax: Array = []
var tail_lights: Array = []
var jets: Array = []
var paused := false
var muted := false
var scenic := false
var reverse_view:=0.
var intro:=1.
var station_view:=0.
var anim:=0.
var orbit:=0.
var hud
var audio
var probe:=ReflectionProbe.new()
var portal_lights: Array[OmniLight3D]=[]
var rear_lights: Array[OmniLight3D]=[]

func _ready():
	_controls()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","DengXian","Noto Sans CJK SC","SimHei"])
	font.font_weight=650
	font.allow_system_fallback=true
	digits.font_names=PackedStringArray(["Bahnschrift","DIN Alternate","Segoe UI","Arial"])
	digits.font_weight=650
	add_child(port)
	port.setup(rail,font,digits)
	train=Train.instantiate()
	add_child(train)
	for part in ["Bogie_F","Bogie_R"]:
		bogies.append(train.find_child(part,true,false) as Node3D)
	for door in train.find_children("Door_R_*","Node3D",true,false):
		panels.append([door,door.position,1. if door.name.ends_with("A") else -1.])
	for side in [-1,1]:
		tail_lights.append(port._moving_mesh(train,Vector3(side*.96,1.48,7.072),Vector3(.702,.17,.046),Port.RED,Port.GLOW))
		for k in 3:
			jets.append(port._moving_mesh(train,Vector3(side*(1.424+k*.071),.235+k*.072,5.83),Vector3(.055,.026,1.),Port.GREEN,Port.GLOW))
	_optics()
	_passengers()
	var screen:=CanvasLayer.new()
	add_child(screen)
	hud=preload("res://src/instruments.gd").new()
	var lens:=ColorRect.new()
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var optics:=ShaderMaterial.new()
	optics.shader=preload("res://src/optical.gdshader")
	lens.material=optics
	screen.add_child(lens)
	screen.add_child(hud)
	hud.setup(self)
	cam.near=.13
	cam.far=1850.
	cam.current=true
	add_child(cam)
	if AudioServer.get_driver_name()!="Dummy":
		audio=preload("res://src/audio.gd").new()
		add_child(audio)
	_restart()
	print("N07 | Runtime GLB loaded. ",panels.size()," right leaves, ",bogies.size()," bogies.")

func _controls():
	for pair in [["traction",KEY_W,KEY_UP],["service",KEY_S,KEY_DOWN],["emergency",KEY_SPACE],["creep",KEY_SHIFT],["inspect",KEY_C],["scenic",KEY_F2],["left_line",KEY_A,KEY_LEFT],["right_line",KEY_D,KEY_RIGHT],["reverse_drive",KEY_X],["mute",KEY_M],["pause",KEY_ESCAPE,KEY_F1],["restart",KEY_R]]:
		var action: String=pair[0]
		if InputMap.has_action(action): continue
		InputMap.add_action(action)
		for key in pair.slice(1):
			var ev:=InputEventKey.new()
			ev.physical_keycode=key
			InputMap.action_add_event(action,ev)

func _input(event):
	if not is_node_ready() or event.is_echo(): return
	if event.is_action_pressed("restart"):
		_restart()
	elif event.is_action_pressed("scenic"):
		scenic=not scenic
	elif event.is_action_pressed("mute"):
		muted=not muted
		AudioServer.set_bus_mute(0,muted)
	elif event.is_action_pressed("pause") and d.state!="done":
		paused=not paused
	elif not paused:
		if event.is_action_pressed("left_line"): d.choose(1)
		if event.is_action_pressed("right_line"): d.choose(2)
		if event.is_action_pressed("reverse_drive"): d.change_direction()

func _restart():
	d=Drive.new(rail)
	d.cue.connect(_cue)
	paused=false
	scenic=false
	intro=1.
	station_view=0
	reverse_view=0
	orbit=0
	anim=0
	port.cloud_clock=0
	if audio: audio.reset()
	_pose(0)

func _cue(what: String):
	if audio: audio.cue(what)

func _physics_process(dt):
	if not paused:
		d.tick(dt,Input.is_action_pressed("traction"),Input.is_action_pressed("service"),Input.is_action_pressed("emergency"),Input.is_action_pressed("creep"))

func _process(dt):
	if not paused:
		anim+=dt
		_pose(dt)
	if hud: hud.queue_redraw()
	if audio: audio.update(d,dt,paused)

func _pose(dt: float):
	var t:=d.frame()
	var lift:=.066+sin(anim*2.65)*.023
	train.transform=t.translated_local(Vector3(0,lift,0))
	for i in 2:
		var mount:=d.frame(4.276 if i==0 else -4.276)
		bogies[i].global_transform=mount.translated_local(Vector3(0,.432+lift,0))
	for panel in panels:
		panel[0].position=panel[1]+Vector3(.156*smoothstep(0,.19,d.doors),0,panel[2]*.867*smoothstep(.14,1.,d.doors))
	for tail in tail_lights: tail.visible=d.brake>0
	if probe.global_position.distance_to(t.origin)>26.:
		probe.global_position=t.origin+t.basis.y*2.466
	for lamp in portal_lights:
		lamp.light_energy=.12+d.doors*1.92
	for lamp in rear_lights:
		lamp.light_energy=2.31 if d.brake>0 else .19
	for j in jets.size():
		var streak: Node3D=jets[j]
		var n:=smoothstep(38,88,d.speed())
		streak.visible=n>.04
		streak.scale.z=(1.5+4.*n)*n*(1.3+.35*sin(8*anim+j*2.3))+.001
		streak.position.z=5.53+streak.scale.z*.5
	_move_pax()
	port.update(d,dt)
	_camera(dt,t)

func _camera(dt: float,t: Transform3D):
	intro=move_toward(intro,0.,dt*.345 if d.started else 0.)
	var title:=smoothstep(0,1,intro)
	var want:float=0.
	if d.state in ["load","close","done"]:
		want=1.
	elif absf(d.station_delta())<58:
		want=(1.-smoothstep(4.,58.,absf(d.station_delta())))*(1.-smoothstep(2.,12.,d.v))*.64
	station_view=lerpf(station_view,want,1.-exp(-dt*2.45))
	reverse_view=move_toward(reverse_view,1. if d.reverse else 0.,dt*.63)
	var rv:=smoothstep(0.,1.,reverse_view)
	orbit=lerpf(orbit,1. if Input.is_action_pressed("inspect") else 0.,1.-exp(-dt*3.1))
	var wall:=smoothstep(rail.arc-90.,rail.arc+61.,d.s) if d.section==Rail.WALL else 0.
	var face:=smoothstep(rail.arc+50.,rail.vertical+28.,d.s) if d.section==Rail.WALL else 0.
	var side:=maxf(wall,maxf(orbit,station_view))
	var fast:=smoothstep(36,93,d.speed())
	var distance:=18.4+fast*1.387+wall*5.2
	var pan:=lerpf(.353,1.246,side)+.03*fast
	pan=lerpf(pan,1.357,station_view)
	pan=lerpf(pan,.731,title)
	pan=lerpf(pan,PI-pan,rv)
	var base:=t.origin
	var back:=cos(pan)*distance
	var lateral:=sin(pan)*distance
	var height:=lerpf(7.486,5.155,side)+face*5.8
	height=lerpf(height,3.62+face*3.78,station_view)
	height=lerpf(height,5.863,title)
	var pos:=base+t.basis*Vector3(lateral,height,back)
	var aim_local:=Vector3(-.853,2.297+fast*.45,-3.57)
	aim_local=aim_local.lerp(Vector3(-.146,2.51,-1.452),side)
	aim_local=aim_local.lerp(Vector3(0,2.029,-.16),station_view)
	aim_local.z*=1.-2.*rv
	aim_local=aim_local.lerp(Vector3(-4.12,3.676,1.5),title)
	var ahead:=d.frame(11.6*(1.-2.*rv))
	var lead:=(ahead.origin-base+t.basis.z*11.6*(1.-2.*rv))*.33*(1-side)
	var target:=base+t.basis*aim_local+lead
	var up:=Vector3.UP.lerp(t.basis.y,.26*(1-wall)).normalized()
	cam.global_transform=Transform3D(Basis.looking_at(target-pos,up),pos)
	cam.fov=lerpf(lerpf(47.5+fast*5.,54.6,wall),47.,station_view)
	cam.fov=lerpf(cam.fov,37.25,title)

func _passengers():
	for i in 6:
		var person:=preload("res://src/commuter.gd").new()
		add_child(person)
		person.build(i)
		pax.append(person)

func _move_pax():
	var alight:=d.state=="done"
	var boarding:=d.state=="load"
	var outside:=not d.boarded and d.state!="close"
	var platform:=rail.lines[4].frame(rail.summit) if alight else rail.lines[0].frame(rail.pier)
	for i in pax.size():
		var p=pax[i]
		var rank:=floorf(i/2.)
		var side:=1. if i%2==0 else -1.
		var phase:=0. if outside else 1.
		if boarding:
			phase=smoothstep(.55+rank*.52,3.01+rank*.354,d.dwell)
		if alight:
			phase=1.-smoothstep(.56+(2.-rank)*.39,3.09+(2.-rank)*.38,d.dwell)
		var walk:=sin(phase*PI)
		var in_place:=smoothstep(.803,1.,phase)
		var wait:=platform*Vector3(2.99+1.18*rank,1.,side*(3.2+(rank-1.)*1.05))
		var seat:=Vector3(-.97 if rank<2 else -.69,1.023,side*(.692+rank*.696))
		if rank==2: seat.z=side*2.817
		var entry:Vector3=train.global_transform*Vector3(1.688,1.024,3.2*side)
		var aisle:Vector3=train.global_transform*Vector3(.095,1.023,3.2*side)
		var pos:=wait.lerp(entry,clampf(phase/.39,0,1))
		if phase>.39: pos=entry.lerp(aisle,clampf((phase-.39)/.211,0,1))
		if phase>.601: pos=aisle.lerp(train.global_transform*seat,clampf((phase-.601)/.399,0,1))
		var turn:=PI if alight else in_place*PI
		if rank==2 and phase>.79: turn+=side*.63*in_place
		var b:Basis=(platform.basis if phase<.25 else train.basis)*Basis(Vector3.UP,turn)
		p.global_transform=Transform3D(b.scaled(Vector3.ONE*p.human_scale),pos)
		p.animate(walk,in_place if rank<2 else 0.,anim)

func _omni(at:Vector3,color:Color,energy:float,radius:float)->OmniLight3D:
	var point:=OmniLight3D.new()
	train.add_child(point)
	point.position=at
	point.omni_range=radius
	point.light_color=color
	point.light_energy=energy
	point.light_volumetric_fog_energy=.45
	point.light_specular=.69
	point.omni_attenuation=1.49
	return point

func _optics():
	# Capture the environment without feeding the vehicle back into its own windows.
	var cache:={}
	for piece in train.find_children("*","MeshInstance3D",true,false):
		piece.layers=2
		for i in piece.mesh.get_surface_count():
			var original=piece.mesh.surface_get_material(i)
			if not original: continue
			var label:String=original.resource_name.left(2)
			if label not in ["01","02","03","04","05","19","16","06"]: continue
			if not cache.has(label):
				var mat:StandardMaterial3D=original.duplicate()
				if label=="19":
					mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					mat.cull_mode=BaseMaterial3D.CULL_DISABLED
					mat.albedo_color=Color(.105,.205,.229,.54)
					mat.metallic=.64
					mat.metallic_specular=1.
					mat.roughness=.097
					mat.clearcoat_enabled=true
					mat.clearcoat=.88
					mat.clearcoat_roughness=.108
				elif label in ["05","16"]:
					mat.albedo_color=Color("3c5361" if label=="05" else "456275")
					mat.metallic=.77
					mat.metallic_specular=.98
					mat.roughness=.139
					mat.clearcoat_enabled=true
					mat.clearcoat=1.
					mat.clearcoat_roughness=.124
				elif label!="06":
					mat.clearcoat_enabled=true
					mat.clearcoat=.71
					mat.clearcoat_roughness=.189
				cache[label]=mat
			piece.set_surface_override_material(i,cache[label])
	probe.size=Vector3(74,74,74)
	probe.origin_offset=Vector3(0,.49,0)
	probe.cull_mask=1
	probe.reflection_mask=2
	probe.max_distance=310.
	probe.mesh_lod_threshold=2.69
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.intensity=.94
	add_child(probe)
	probe.position=Vector3(0,59,0)
	for k in [-1,1]:
		var light:=_omni(Vector3(.41,2.619,k*3.13),Color("ffdfa1"),1.6,2.69)
		light.light_cull_mask=2
		portal_lights.append(_omni(Vector3(1.92,2.5,k*3.2),Color("ffe4be"),.1,4.12))
		rear_lights.append(_omni(Vector3(k*1.084,1.408,7.22),Color("ff3117"),.51,2.33))
		for sign in [-1,1]:
			_omni(Vector3(sign*1.8,.407,k*4.22),Color("41ffe5"),.832,1.916)
		var head:=SpotLight3D.new()
		train.add_child(head)
		head.position=Vector3(k*1.,1.45,-7.229)
		head.rotation.x=-.105
		head.light_color=Color("ffedce")
		head.light_energy=19.
		head.spot_range=41.
		head.spot_angle=21.
		head.light_volumetric_fog_energy=.96
		head.spot_attenuation=1.18
	var saloon:=_omni(Vector3(0,2.622,0),Color("ffe5b9"),1.868,3.29)
	saloon.light_cull_mask=2

