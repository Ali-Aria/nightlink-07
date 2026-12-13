extends Node3D
const Rail = preload("res://src/railway.gd")
const DEEP = Color("162839")
const BLUE = Color("304f65")
const PALE = Color("97a6b0")
const CREAM = Color("fbe7c1")
const GREEN = Color("9cc6c8")
const AMBER = Color("f2ae66")
const RED = Color("ff4544")
const PINK = Color("ff7293")
const BODY = 0
const GLOW = 1
const CITY = 2
const LEAF = 3
const HULL = 4
const PAVEMENT = 5
const METAL = 6
const DETAIL = 7
const PIPE = 8
const GLASS = 9
var district:=preload("res://src/district.gd").new()

var town_material:ShaderMaterial
var atmosphere:ShaderMaterial
var world_env:Environment
var sun:DirectionalLight3D
var light_timer:=0.
var lamps:Array[OmniLight3D]=[]
var rail: Rail
var rng := RandomNumberGenerator.new()
var batches := {}
var meshlib := []
var signs := []
var switch_lights := []

var tide:=ShaderMaterial.new()
var track_surface:=ShaderMaterial.new()
var shore_height:=Image.create(1024,1024,false,Image.FORMAT_RF)
var font: SystemFont
var latin: SystemFont
var speed_boards := []
var cloud_clock := 0.0
var occupied := {}
var shade: Material
var halo: Material

func setup(r: Rail, cjk: SystemFont, mono: SystemFont):
	rng.seed=21807
	rail=r
	font=cjk
	latin=mono
	_lighting()
	shade=_material(false)
	halo=_material(true)
	var citymat := ShaderMaterial.new()
	town_material=citymat
	citymat.shader=preload("res://src/windows.gdshader")
	var ball:Mesh=district.leaf_mesh()
	var pod:=SphereMesh.new()
	pod.radial_segments=24
	pod.rings=12
	pod.material=shade
	for mat in [shade,halo,citymat]:
		var block:=BoxMesh.new()
		block.material=mat
		meshlib.append(block)
	meshlib.append(ball)
	meshlib.append(pod)
	for j in 2:
		var slab:=BoxMesh.new()
		var surface:=ShaderMaterial.new()
		surface.shader=preload("res://src/finish.gdshader")
		surface.set_shader_parameter("pavement",j==0)
		slab.material=surface
		meshlib.append(slab)
	district.install(self)
	track_surface.shader=preload("res://src/guideway.gdshader")
	for k in 5:
		_track(k)
	for index in 3:
		var wash:=OmniLight3D.new()
		add_child(wash)
		wash.omni_range=7.89
		wash.omni_attenuation=1.19
		wash.light_specular=.966
		wash.light_volumetric_fog_energy=.84
		lamps.append(wash)
	_infrastructure()
	_platform(rail.lines[0].frame(rail.pier),false)
	_platform(rail.lines[4].frame(rail.summit),true)
	_junction()
	_landmarks()
	_towers()
	_waterfront()
	district.waterfront()
	tide.set_shader_parameter("shore",ImageTexture.create_from_image(shore_height))
	_bake()

func _lighting():
	var w:=WorldEnvironment.new()
	add_child(w)
	var e:=Environment.new()
	w.environment=e
	world_env=e
	e.background_mode=Environment.BG_SKY
	e.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=preload("res://src/evening.gdshader")
	e.sky.sky_material=sky
	atmosphere=sky
	e.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	e.sky.radiance_size=Sky.RADIANCE_SIZE_256
	e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution=.72
	e.ambient_light_color=Color("bbc7f8")
	e.ambient_light_energy=1.14
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode=Environment.TONE_MAPPER_ACES
	e.tonemap_exposure=.62
	e.tonemap_white=4.9
	e.fog_enabled=true
	e.fog_density=.00127
	e.fog_light_color=Color("a1b0bf")
	e.fog_light_energy=.68
	e.fog_aerial_perspective=.18
	e.fog_sky_affect=.06
	e.fog_sun_scatter=.049
	e.glow_enabled=true
	e.glow_intensity=.666
	e.glow_strength=.92
	e.glow_bloom=.0
	e.glow_hdr_threshold=1.27
	e.glow_hdr_luminance_cap=3.65
	e.ssr_enabled=true
	e.ssr_max_steps=80
	e.ssr_depth_tolerance=.55
	e.ssao_enabled=true
	e.ssao_radius=1.566
	e.ssao_intensity=2.48
	e.ssao_power=2.27
	e.ssao_detail=1.24
	e.ssao_light_affect=.35
	e.ssil_enabled=true
	e.ssil_radius=3.67
	e.ssil_intensity=.89
	e.volumetric_fog_enabled=true
	e.volumetric_fog_density=.00072
	e.volumetric_fog_albedo=Color("b5c5d3")
	e.volumetric_fog_length=143
	e.volumetric_fog_ambient_inject=.32
	e.volumetric_fog_temporal_reprojection_amount=.77
	e.volumetric_fog_anisotropy=.664
	e.volumetric_fog_sky_affect=.44
	e.adjustment_enabled=true
	e.adjustment_contrast=1.04
	e.adjustment_saturation=.972
	e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	var light:=DirectionalLight3D.new()
	add_child(light)
	sun=light
	light.look_at(Vector3(.083,-.141,1.))
	light.light_angular_distance=.585
	light.light_color=Color("ffd19a")
	light.light_energy=2.23
	light.light_specular=.417
	light.shadow_enabled=true
	light.directional_shadow_max_distance=235
	light.shadow_bias=.05
	light.shadow_normal_bias=1.4
	light.directional_shadow_blend_splits=true
	var fill:=DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees=Vector3(-39,42,0)
	fill.light_color=Color("acd9ff")
	fill.light_energy=.292
	var sea:=MeshInstance3D.new()
	add_child(sea)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(5800,7000)
	sea.position=Vector3(0,-1,-1380)
	sea.mesh=plane
	tide.shader=preload("res://src/tide.gdshader")
	sea.material_override=tide

func _material(bright: bool) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.58
	mat.metallic=.15
	if bright:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

# Static meshes are batched into spatial tiles for frustum and shadow culling.
func block(t: Transform3D, p: Vector3, sz: Vector3, tint: Color, kind:=BODY):
	var xf:=Transform3D(t.basis.scaled_local(sz), t*p)
	var key:=Vector3i(floori(xf.origin.x/212),kind,floori(xf.origin.z/212))
	if not batches.has(key): batches[key]=[]
	if (kind==CITY or kind==PAVEMENT or kind==BODY) and sz.y>=4. and sz.x>1.4 and sz.z>1.4 and xf.origin.y-sz.y*.5<4.12:
		var corner:=Vector2i(floori((xf.origin.x-sz.x*.5+1750.)*.25),floori((xf.origin.z-sz.z*.5+3400.)*.25))
		var cells:=Rect2i(corner,Vector2i(ceili(sz.x*.25),ceili(sz.z*.25))).intersection(Rect2i(0,0,1024,1024))
		var top:=xf.origin.y+sz.y*.5
		for iy in range(cells.position.y,cells.end.y):
			for ix in range(cells.position.x,cells.end.x):
				if shore_height.get_pixel(ix,iy).r<top: shore_height.set_pixel(ix,iy,Color(top,0,0))
	var col:=tint.srgb_to_linear()
	if kind==GLOW: col=Color(col.r*1.86,col.g*1.86,col.b*1.86,1)
	batches[key].append(xf)
	batches[key].append(col)

func beam(a: Vector3,b: Vector3,w: float,h: float,color: Color,kind:=BODY):
	var up:=Vector3.UP if absf((a-b).normalized().y)<.98 else Vector3.RIGHT
	var t:=Transform3D(Basis.looking_at(b-a,up),(a+b)*.5)
	block(t,Vector3.ZERO,Vector3(w,h,a.distance_to(b)),color,kind)

func _bake():
	for key in batches:
		var batch: Array=batches[key]
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=meshlib[key.y]
		m.instance_count=batch.size()/2
		for i in m.instance_count:
			m.set_instance_transform(i,batch[i*2])
			m.set_instance_color(i,batch[i*2+1])
		var mi:=MultiMeshInstance3D.new()
		add_child(mi)
		mi.multimesh=m
		if key.y in [METAL,LEAF,PIPE,GLASS]: mi.visibility_range_end=297.
		if key.y==DETAIL: mi.visibility_range_end=477.
		if key.y==GLASS: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key.y==GLOW: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batches.clear()

func label3(t: Transform3D,p: Vector3,message: String,height: float,color:=CREAM,rot:=0.,en:=false):
	var l:=Label3D.new()
	l.font=latin if en else font
	l.text=message
	l.font_size=86
	l.pixel_size=height/86
	l.modulate=color
	l.outline_size=0
	l.double_sided=false
	l.render_priority=2
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.visibility_range_end=204.
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	l.transform=t*Transform3D(Basis(Vector3.UP,rot),p)
	signs.append(l)
	return l

func _track(k: int):
	var line:=rail.lines[k]
	var tint: Color=[GREEN,AMBER,GREEN,RED,GREEN][k]
	var start: float=-64 if k==0 else 0
	var end:=line.length
	var s:=start
	# Shared centreline frames give the girder, lift strips and guide rails the same curvature.
	var mat:=shade
	for layer in 2:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat if not layer else halo)
		var bands: Array
		if not layer:
			bands=[
				[-1.55,-1.42,1.55,-1.42,BLUE],
				[-1.55,-1.42,-2.65,-.53,BLUE],[1.55,-1.42,2.65,-.53,BLUE],
				[-2.65,-.53,-2.65,-.18,DEEP],[2.65,-.53,2.65,-.18,DEEP],
				[-2.65,-.18,2.65,-.18,Color("233647")]]
			for side in [-1,1]:
				for strip in [[.0,-.165,.48,-.165,BLUE],[.58,-.18,.58,-.07,PALE],[.58,-.07,1.86,-.07,DEEP],[1.86,-.07,1.86,-.18,PALE],[2.03,-.18,2.03,.115,BLUE],[2.03,.115,2.27,.115,PALE],[2.27,.115,2.27,-.18,BLUE],[2.38,-.154,2.61,-.154,PALE]]:
					bands.append([strip[0]*side,strip[1],strip[2]*side,strip[3],strip[4]])
		else:
			bands=[]
			for side in [-1,1]:
				bands.append([side*.677,-.054,side*.752,-.054,tint])
				bands.append([side*1.46,-.052,side*1.596,-.052,tint])
				bands.append([side*2.667,-.26,side*2.667,-.365,tint])
		s=start
		var t:=line.frame(s)
		while s<end-.0001:
			var ns:=minf(s+2.7,end)
			var u:=line.frame(ns)
			for edge in bands:
				var h0: float=edge[1]+k*.002
				var h1: float=edge[3]+k*.002
				var a:=Vector3(edge[0],h0,0)
				var b:=Vector3(edge[2],h1,0)
				var col: Color=edge[4].srgb_to_linear()
				if layer: col=Color(col.r*.77,col.g*.77,col.b*.77,1)
				st.set_color(col)
				var nn := t.basis * Vector3(-(h1-h0), b.x-a.x,0).normalized()
				if nn.dot(t.basis.y)<0: nn=-nn
				st.set_normal(nn)
				var verts:=[t*a,t*b,u*b,u*a]
				var uv:=[Vector2(a.x,s),Vector2(b.x,s),Vector2(b.x,ns),Vector2(a.x,ns)]
				for vertex in [0,1,2,0,2,3]:
					st.set_uv(uv[vertex])
					st.add_vertex(verts[vertex])
			s=ns
			t=u
		var geo:=MeshInstance3D.new()
		add_child(geo)
		geo.mesh=st.commit()
		var surface:= (mat if not layer else halo).duplicate() as StandardMaterial3D
		surface.cull_mode=BaseMaterial3D.CULL_DISABLED
		geo.material_override=surface if layer else track_surface
		geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(int(start),int(end),3):
		var t:=line.frame(i)
		var tp:=t.origin
		if k!=Rail.WALL or i<rail.arc:
			var cell:=Vector2i(roundi(tp.x/20),roundi(tp.z/20))
			occupied[cell]=true
		var in_station: bool=(k==0 and absf(i-rail.pier)<48) or (k==4 and absf(i-rail.summit)<51)
		var index:=roundi((i-start)/3)
		var near_split: bool=(k in [1,2,3] and i<41) or (k in [1,2] and i>end-45)
		if not near_split:
			block(t,Vector3(0,-.146,0),Vector3(4.68,.038,.28),BLUE)
			for j in [-1,1]:
				block(t,Vector3(1.08*j,-.051,0),Vector3(.41,.034,2.745),Color("64666a"),METAL)
				if index%2==0:
					block(t,Vector3(2.18*j,.112,0),Vector3(.39,.126,.41),Color("505358"),METAL)
					block(t,Vector3(2.19*j,.19,0),Vector3(.18,.032,.105),CREAM,GLOW)
			if index%10==0 and not in_station:
				for j in [-1,1]:
					beam(t*Vector3(.405*j,-.124,.72),t*Vector3(.035*j,-.124,0),.082,.032,tint,GLOW)
		if index%12==0 and not near_split:
			if k!=4 or i<=rail.arc+100:
				# Clear the whole world-vertical pier footprint below the sloping deck.
				var inset:float=(1.09+1.925*absf(t.basis.z.y))/maxf(.37,t.basis.y.y)
				var height:=tp.y+3.-inset
				block(Transform3D.IDENTITY,Vector3(tp.x,height*.5-3.,tp.z),Vector3(2.18,height,3.45),Color("737578"),PAVEMENT)
				if inset>1.76:
					beam(tp-Vector3.UP*(inset+.65),t*Vector3(0,-1.71,0),1.89,1.83,BLUE)
				block(t,Vector3(0,-1.69,0),Vector3(4.41,1,4.61),DEEP)
				for side in [-1,1]:
					block(t,Vector3(side*1.9,-1.626,0),Vector3(.88,.118,4.74),Color("c5814d"),METAL)
			elif k==4:
				beam(t*Vector3(0,-1.17,0),tp+Vector3(0,0,-14),2.95,2.5,BLUE)
		if index%6==0 and not near_split and not in_station:
			var side:=1 if index%12==0 else -1
			if k==4 and i>rail.arc-25: side=-1
			_lamp(t,side,tint)
	if k!=4:
		for a in rail.limits[k]:
			if a[0]>0: _board(line.frame(a[0]),a[1])
	else:
		for a in rail.limits[k]:
			if a[0]>0:
				var b=_board(line.frame(a[0]),a[1])
				speed_boards.append([b,a[1],rail.limit(k,a[0],2)])

func _lamp(t: Transform3D, side: int, tint: Color):
	var x:=side*2.55
	block(t,Vector3(x,.002,0),Vector3(.326,.517,.528),Color("616769"),METAL)
	block(t,Vector3(x,.287,0),Vector3(.295,.102,.311),PALE,METAL)
	block(t,Vector3(x,.79,0),Vector3(.126,1.15,.126),Color("72777a"),PIPE)
	block(t,Vector3(x,1.441,0),Vector3(.196,.78,.227),DEEP,METAL)
	block(t,Vector3(x-.031*side,1.455,0),Vector3(.179,.581,.243),tint,GLOW)
	for h in [1.16,1.393,1.768,1.845]:
		block(t,Vector3(x,h,0),Vector3(.236,.036,.292),Color("686b64"),METAL)
	for z in [-1,1]:
		block(t,Vector3(x+.048*side,1.452,.129*z),Vector3(.05,.697,.051),PALE,METAL)
		block(t,Vector3(x,.362,.12*z),Vector3(.062,.057,.061),DEEP,PIPE)

func _board(t: Transform3D,limit: int):
	block(t,Vector3(-2.562,-.341,0),Vector3(1.37,.383,1.021),Color("5a5b5d"),METAL)
	block(t,Vector3(-2.891,.098,0),Vector3(.461,.634,.479),Color("616569"),METAL)
	block(t,Vector3(-2.891,1.16,0),Vector3(.171,3.21,.172),PALE,PIPE)
	for y in [2.373,3.691]:
		block(t,Vector3(-3.31,y,-.139),Vector3(1.98,.108,.127),PALE,METAL)
		block(t,Vector3(-3.31,y,-.14),Vector3(.156,1.61,.164),Color("494d52"),METAL)
	block(t,Vector3(-3.3,4.073,0),Vector3(2.167,.106,.709),Color("525457"),METAL)
	block(t,Vector3(-3.3,3.093,-.064),Vector3(2.088,1.962,.298),Color("474f50"),METAL)
	block(t,Vector3(-3.3,3.093,0),Vector3(1.99,1.855,.24),AMBER,GLOW)
	block(t,Vector3(-3.3,3.093,.036),Vector3(1.859,1.71,.261),DEEP)
	return label3(t,Vector3(-3.3,3.093,.18),str(limit),1.235,CREAM,0,true)


func _platform(t:Transform3D, high:bool):
	district.station(t,high)
	for side in [-1,1]:
		for idx in 8:
			block(t,Vector3(-2.53,.11,side*(46+idx*7.)),Vector3(.151,.167,1.36),AMBER if high else GREEN,GLOW)
	if high:
		_buffer(t.translated_local(Vector3(0,0,-73)))
	else:
		block(t,Vector3(0,-1.69,0),Vector3(16.42,2.6,65),Color("5e6364"),PAVEMENT)
		for side in [-1,1]:
			block(t,Vector3(0,-33,side*22),Vector3(10,63,12),DEEP,CITY)

func _buffer(t: Transform3D):
	block(t,Vector3(0,.92,0),Vector3(5.61,1.9,1.57),DEEP)
	for j in range(-3,4):
		block(t,Vector3(j*.785,1.36,.806),Vector3(.658,.45,.19),RED if j%2==0 else CREAM,GLOW)
	for j in [-1,1]:
		block(t,Vector3(j*1.83,2.66,0),Vector3(.215,1.622,.251),RED,GLOW)

func _junction():
	for offset in [164,66]:
		var t:=rail.lines[0].frame(rail.fork-offset)
		for j in [-1,1]:
			block(t,Vector3(j*9.23,.042,0),Vector3(.442,2.392,.491),PALE,METAL)
			beam(t*Vector3(j*9.21,.581,0),t*Vector3(j*1.63,-1.88,0),.447,.595,BLUE,METAL)
		t=t.translated_local(Vector3(0,1.75,0))
		block(t,Vector3(0,-2.486,0),Vector3(19.423,.572,1.336),Color("636368"),METAL)
		for side in [-1,1]:
			beam(t*Vector3(1.162*side,-4.011,0),t*Vector3(9.23*side,-2.488,0),.411,.424,PALE,METAL)
			block(t,Vector3(9.23*side,3.47,0),Vector3(.342,8.26,.421),Color("656865"),METAL)
			block(t,Vector3(9.23*side,.21,0),Vector3(.834,1.34,.883),PALE,PAVEMENT)
			block(t,Vector3(9.23*side,.909,0),Vector3(.752,.142,.733),DEEP,METAL)
			beam(t*Vector3(9.23*side,5.91,-.138),t*Vector3(5.12*side,7.49,-.138),.231,.232,PALE,METAL)
			for h in [7.241,9.398]: block(t,Vector3(4.691*side,h,-.104),Vector3(9.434,.224,.597),PALE,METAL)
			beam(t*Vector3(5.381*side,7.27,0),t*Vector3(9.32*side,9.319,0),.19,.24,PALE,METAL)
			beam(t*Vector3(9.32*side,7.27,0),t*Vector3(5.381*side,9.319,0),.19,.24,PALE,METAL)
			for j in 5:
				block(t,Vector3(9.46*side,1.731+j*.58,0),Vector3(.289,.064,.631),PALE,METAL)
			block(t,Vector3(9.23*side,4.57,.205),Vector3(.17,2.62,.133),AMBER if side<0 else GREEN,GLOW)
		block(t,Vector3(0,8.28,0),Vector3(10.76,2.11,.41),DEEP)
		for j in [-1,1]:
			var c:=AMBER if j<0 else GREEN
			block(t,Vector3(j*2.67,9.38,0),Vector3(5.23,.127,.46),c,GLOW)
			label3(t,Vector3(j*2.66,8.478,.252),"↖ 急坡线" if j<0 else "海湾线 ↗",.933,c)
			label3(t,Vector3(j*2.66,7.673,.252),"A   /   1.16 KM" if j<0 else "D   /   2.17 KM",.487,CREAM,0,true)
	var red_sign:=rail.lines[3].frame(43)
	beam(red_sign*Vector3(-4.96,.09,0),red_sign*Vector3(-1.38,-1.38,0),.377,.415,PALE,METAL)
	beam(red_sign*Vector3(-4.96,6.21,0),red_sign*Vector3(1.1,9.68,0),.326,.299,PALE,METAL)
	red_sign=red_sign.translated_local(Vector3(0,3.96,0))
	block(red_sign,Vector3(-3.46,-4.293,0),Vector3(3.836,.47,1.242),Color("686974"),METAL)
	block(red_sign,Vector3(0,5.91,0),Vector3(9.64,1.936,.43),DEEP)
	block(red_sign,Vector3(-4.99,.896,0),Vector3(.528,10.27,.52),Color("896860"),METAL)
	block(red_sign,Vector3(-4.99,2.061,.272),Vector3(.095,4.17,.062),RED,GLOW)
	block(red_sign,Vector3(-.11,6.898,0),Vector3(10.21,.21,.634),PALE,METAL)
	label3(red_sign,Vector3(0,5.952,.28),"待 避 线    /    减 速",.869,Color("ff9777"))
	_buffer(rail.lines[3].frame(159))
	var pivot:=rail.lines[0].frame(rail.fork-17)
	for j in [-1,0,1]:
		var lens:=MeshInstance3D.new()
		lens.mesh=BoxMesh.new()
		add_child(lens)
		lens.transform=pivot*Transform3D(Basis.IDENTITY.scaled(Vector3(1.42,.058,1.65)),Vector3(j*1.49,.2,0))
		lens.material_override=StandardMaterial3D.new()
		lens.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		switch_lights.append(lens)

func _towers():
	var day=[Color("1b4963"),Color("304765"),Color("603557"),Color("374e60"),Color("593c50")]
	for i in 39:
		for j in 57:
			var x: float= (i-15)*59.+rng.randf_range(-12,12)
			var z: float= 254-j*57.+rng.randf_range(-9,9)
			var cell:=Vector2i(roundi(x/20),roundi(z/20))
			var skip:=false
			for ix in range(-2,3):
				for iz in range(-2,3):
					if occupied.has(cell+Vector2i(ix,iz)): skip=true
			if skip: continue
			# The open shipping channel, rooftop market and upper air districts.
			var sea: bool=(x>200 and z< -1560 and z> -2240) or (z< -246 and z> -490) or (z< -904 and z> -1168)
			if sea and absf(x)<884: continue
			if absf(x)<89. and z< -2320.: continue
			if z>-520 and z<30 and x> -126 and x<172: continue
			if rng.randf()<.223: continue
			var h:=rng.randf_range(24,95)
			if absf(x)>320 or z< -2020:
				h*=rng.randf_range(1.,2.24)
			if z< -2350: h*=rng.randf_range(1.,1.89)
			if z< -2390 and absf(x)<146: h=minf(h,206)
			if rng.randf()<.077: h*=1.375
			if z> -820 and x<125 and x> -235: h=minf(h,72.)
			if x> -238 and x<-122 and z>-237 and z< -95: h=minf(h,48.)
			var size:=Vector3(rng.randf_range(19,39),h,rng.randf_range(18,37))
			var t:=Transform3D(Basis.IDENTITY,Vector3(x,-3.,z))
			var tone: Color=day[rng.randi_range(0,4)]
			t=t.rotated_local(Vector3.UP,rng.randf_range(-.125,.125))
			block(t,Vector3(0,h/2.,0),size,tone,CITY)
			district.building(t,size,i,j,tone)


func _landmarks():
	district.tower()

	for interval in [[0,310,470],[0,1122,1302],[2,1303,1552],[1,660,785]]:
		district.bridge(rail.lines[interval[0]],interval[1],interval[2])

	# Alternating slats shelter the deep cut. Harbour branch crosses floating gardens.
	district.hillside(rail.lines[1])
	for spec in [[0,136,1],[0,502,-1],[0,673,1],[0,1000,-1],[0,1376,1],[2,271,-1],[2,453,1],[2,807,-1],[2,1040,1],[2,1670,1],[2,1900,-1],[1,536,1],[1,869,-1],[4,80,-1]]:
		var t:=rail.lines[spec[0]].frame(spec[1])
		var center:=t*Vector3(29*spec[2],-13,0)
		var landing:=Transform3D(Basis.IDENTITY,center)
		district.garden(landing)
	district.landmarks()

func _moving_mesh(parent: Node3D,p: Vector3,sz: Vector3,c: Color,kind:=BODY):
	var mesh:=MeshInstance3D.new()
	mesh.mesh=meshlib[kind]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=c
	if kind==GLOW:
		mat.emission_enabled=true
		mat.emission=c
		mat.emission_energy_multiplier=2.
	mesh.material_override=mat
	parent.add_child(mesh)
	mesh.transform=Transform3D(Basis.IDENTITY.scaled(sz),p)
	return mesh


func update(d,dt):
	cloud_clock+=dt
	_daylight(d,dt)
	_track_lights(d)
	var frame:Transform3D=d.frame()
	track_surface.set_shader_parameter("car",frame.origin)
	track_surface.set_shader_parameter("axis",frame.basis.z)
	district.animate(cloud_clock)
	for j in 3:
		var on: bool=d.selected==[1,0,2][j]
		switch_lights[j].material_override.albedo_color=[AMBER,RED,GREEN][j] if on else DEEP
	for data in speed_boards:
		data[0].text=str(data[2] if d.path==2 else data[1])



func _infrastructure():
	# Local details share instancing tiles, so the far skyline avoids drawing small clamps.
	for k in 5:
		var line:=rail.lines[k]
		var beginning:int=-48 if k==0 else 0
		for j in range(beginning,ceili(line.length)-2,3):
			var t:=line.frame(j)
			var in_stop:bool=(k==0 and absf(j-rail.pier)<32) or (k==4 and absf(j-rail.summit)<32)
			if (k in [1,2,3] and j<38) or (k in [1,2] and j>line.length-37): continue
			for side in [-1,1]:
				block(t,Vector3(side*1.246,-.022,0),Vector3(.348,.096,.283),Color("777a77"),METAL)
				block(t,Vector3(side*1.246,.037,0),Vector3(.162,.033,.087),DEEP,METAL)
				block(t,Vector3(side*1.787,.002,0),Vector3(.104,.044,2.994),Color("9da2a4"),METAL)
				block(t,Vector3(side*.925,-.012,0),Vector3(.128,.019,2.932),Color("858780"),METAL)
				block(t,Vector3(side*2.347,-.066,0),Vector3(.069,.054,3.05),Color("bf712d"),METAL)
				if in_stop: continue
				block(t,Vector3(side*2.618,-.628,0),Vector3(.156,.129,3.03),PALE,METAL)
				block(t,Vector3(side*2.472,-.833,0),Vector3(.114,.085,3.06),BLUE,METAL)
				block(t,Vector3(side*2.55,-.772,0),Vector3(.296,.516,.196),Color("424b52"),METAL)
				if j%12==0:
					block(t,Vector3(side*2.37,.019,0),Vector3(.285,.231,.708),Color("677078"),METAL)
					block(t,Vector3(side*2.38,.137,0),Vector3(.199,.038,.324),Color("d7902d"),METAL)
					block(t,Vector3(side*2.72,-.635,0),Vector3(.062,.331,.772),Color("9e663b"),METAL)
				if j%36==0 and (k!=4 or j<rail.arc):
					for dx in [-1,1]:
						beam(t*Vector3(.472*side,-5.151,.88*dx),t*Vector3(2.05*side,-1.859,1.881*dx),.373,.842,PALE,METAL)
					block(t,Vector3(side*1.09,-3.165,0),Vector3(.482,2.38,3.804),Color("505a5e"),METAL)
					block(t,Vector3(side*1.251,-4.461,0),Vector3(.217,.179,3.821),Color("cd812f"),METAL)
	# Vertical buttresses, inspection ladder and cable trays behind the wall ascent.
	for j in range(63):
		var t:=rail.lines[4].frame(rail.vertical-32+j*5.97)
		for side in [-1,1]:
			var x:float=3.26*side
			block(t,Vector3(x,-3.839,0),Vector3(.387,.863,6.019),Color("8a959c"),METAL)
			block(t,Vector3(x,-3.371,0),Vector3(.234,.116,5.921),Color("ce8956"),METAL)
			block(t,Vector3(x,-4.75,0),Vector3(.789,1.72,.212),BLUE,METAL)
			if j%2==0:
				beam(t*Vector3(x,-3.72,0),t*Vector3(side*1.614,-.933,0),.36,.524,PALE,METAL)
				beam(t*Vector3(x,-3.72,4.1),t*Vector3(side*1.613,-.934,0),.196,.331,BLUE,METAL)
			block(t,Vector3(side*6.512,-5.49,0),Vector3(.476,1.34,5.911),BLUE,METAL)
			block(t,Vector3(side*6.515,-4.788,0),Vector3(.066,.085,4.68),Color("ffcf75"),GLOW)


func _daylight(d,dt):
	# Distance controls the dusk palette. Stopping to line up a door never starts a timer.
	var u:=0.
	match d.section:
		0: u=clampf(.395*d.s/rail.fork,0.,.395)
		1,2: u=.395+.428*d.s/rail.lines[d.section].length
		3: u=.395
		4: u=.823+.177*clampf(d.s/rail.summit,0.,1.)
	var twilight:=smoothstep(.014,1.,u)
	light_timer+=dt
	if light_timer>.34 or dt==0:
		atmosphere.set_shader_parameter("twilight",twilight)
		atmosphere.set_shader_parameter("drift",cloud_clock*.003)
		town_material.set_shader_parameter("twilight",twilight)
		tide.set_shader_parameter("twilight",twilight)
		light_timer=0.
	sun.look_at(Vector3(.083,-.134+.125*twilight,1))
	sun.light_color=Color("ffcd94").lerp(Color("ff8f51"),twilight)
	sun.light_energy=lerpf(2.68,.09,twilight)
	world_env.fog_light_color=Color("8fa6b7").lerp(Color("4d6a88"),twilight)
	world_env.fog_light_energy=lerpf(.498,.432,twilight)
	world_env.tonemap_exposure=lerpf(.639,.804,twilight)
	world_env.ambient_light_color=Color("b6d0ea").lerp(Color("9cb9d9"),twilight)
	world_env.ambient_light_sky_contribution=.645-.229*twilight
	world_env.ambient_light_energy=1.061+.17*twilight
	world_env.glow_intensity=.793+.115*twilight

func _waterfront():
	# Service viaducts between islands and low piers with navigation lights.
	var ground:=Transform3D.IDENTITY
	for z in [-92,-554,-846,-1261,-1708,-2140,-2393]:
		var length:float=1800. if z<-1620 else 1290.
		district.road(z,length)
		block(ground,Vector3(42,7.1,z),Vector3(length,2.86,13.87),DEEP)
		for side in [-1,1]:
			block(ground,Vector3(42,8.467,z+6.7*side),Vector3(length,.791,.613),PALE)
			block(ground,Vector3(42,8.897,z+6.717*side),Vector3(length,.117,.173),BLUE)
			for i in range(-17,24):
				var x:float=i*36.
				if absf(x-42)>length*.5: continue
				var t:=Transform3D(Basis.IDENTITY,Vector3(x,0,z))
				block(t,Vector3(0,3,4.*side),Vector3(2.387,11.73,2.468),BLUE)
				block(t,Vector3(0,12.273,6.54*side),Vector3(.154,8.32,.158),PALE)
				block(t,Vector3(0,16.42,5.62*side),Vector3(.384,.223,2.132),CREAM,GLOW)
				for j in 4:
					var px:float=8.74*j-12.38
					block(t,Vector3(px,8.536,3.1*side),Vector3(3.48,.046,.155),PALE)
					rng.randf() # Preserve the original seed sequence for the static cargo ships.
	for spec in [[-69,-322],[136,-262],[232,-426],[57,-1088],[513,-1666],[364,-1899],[225,-2056]]:
		var t:=Transform3D(Basis(Vector3.UP,rng.randf_range(-1.,1.)),Vector3(spec[0],0,spec[1]))
		block(t,Vector3(0,.076,0),Vector3(9.12,3.49,47.1),Color("51312b"))
		block(t,Vector3(0,1.263,0),Vector3(9.347,1.51,47.33),Color("354850"))
		for side in [-1,1]:
			block(t,Vector3(side*4.471,2.319,0),Vector3(.156,.836,46.93),PALE)
			block(t,Vector3(side*4.371,8.104,12.975),Vector3(.174,5.776,.196),PALE)
			for j in 14:
				block(t,Vector3(side*4.549,2.963,1.574*j-3.37),Vector3(.106,1.21,.154),PALE,DETAIL)
			block(t,Vector3(side*4.554,3.559,7.201),Vector3(.118,.108,21.462),PALE,DETAIL)
		for j in range(-2,3):
			block(t,Vector3(j*1.6,5.331,13.),Vector3(.205,1.481,7.54),BLUE,DETAIL)
		block(t,Vector3(0,10.157,13.),Vector3(4.41,.21,.18),PALE,DETAIL)
		block(t,Vector3(0,1.8,0),Vector3(9.5,.363,47.166),Color("986b4b"))
		block(t,Vector3(0,3.88,13),Vector3(7,4.,7.28),PALE)
		block(t,Vector3(0,5.389,13),Vector3(7.246,1.056,7.384),CREAM,GLOW)
		block(t,Vector3(0,6.217,13),Vector3(7.582,.458,7.642),DEEP)
		block(t,Vector3(0,8.76,13),Vector3(.276,6.42,.278),PALE)
		block(t,Vector3(0,12.14,13),Vector3(.512,.549,.521),RED,GLOW)
		for i in 4:
			for j in 3:
				block(t,Vector3(j*2.714-2.714,3.493,4-i*6.217),Vector3(2.514,3.,5.977),[Color("873d32"),Color("26384f"),Color("a96d36")][rng.randi_range(0,2)],BODY)
				if i+j<3: block(t,Vector3(j*2.714-2.714,6.593,4-i*6.217),Vector3(2.514,3.,5.977),[Color("a44622"),Color("86765e"),PALE][j],BODY)


func _track_lights(d):
	var base:float=-64. if d.section==0 else 0.
	var nearest:=roundi((d.s-base)/18.)
	for id in range(nearest-1,nearest+2):
		var light:=lamps[posmod(id,3)]
		var s:=base+id*18.
		var k:int=d.section
		var clear:bool=s>base and s<rail.lines[k].length and absf(d.station_delta())>43.
		if (k in [1,2,3] and s<41.) or (k in [1,2] and s>rail.lines[k].length-45.): clear=false
		light.visible=clear
		if not clear: continue
		var side:=1. if id%2==0 else -1.
		if k==4 and s>rail.arc-25: side=-1.
		var at:=rail.lines[k].frame(s)
		light.position=at*Vector3(2.437*side,1.593,0.)
		light.light_color=[Color("9eebff"),Color("ffb275"),Color("8bebff"),Color("ff6969"),Color("a3dbff")][k]
		light.light_energy=2.69 if k==4 else 1.63

