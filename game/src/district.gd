extends RefCounted
# Environment kits use the harbor's spatial multimeshes. All coordinates are metres.
const BODY=0
const GLOW=1
const CITY=2
const LEAF=3
const PAVE=5
const STEEL=6
const MID=7
const TUBE=8
const GLASS=9
const COAL=Color("252c30")
const IRON=Color("41474b")
const ALU=Color("959393")
const PAINT=Color("b9b6a9")
const RUST=Color("844534")
const YELLOW=Color("cd873c")
const LIGHT=Color("ffd79a")
const COOL=Color("cae1ed")
const TAIL=Color("ff3426")
const PORT=Color("294451")
const BLACK=Color("151d21")
var w
var rng:=RandomNumberGenerator.new()
var traffic:=[]
var near_rail:={}


func install(harbor):
	w=harbor
	rng.seed=36801
	var box:=BoxMesh.new()
	box.material=w.shade
	w.meshlib.append(box)
	var post:=CylinderMesh.new()
	post.radial_segments=10
	post.rings=0
	post.material=w.shade
	w.meshlib.append(post)
	var screen:=BoxMesh.new()
	var glass:=StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo=true
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(1.,1.,1.,.26)
	glass.metallic=.39
	glass.roughness=.099
	glass.cull_mode=BaseMaterial3D.CULL_BACK
	screen.material=glass
	w.meshlib.append(screen)
	for path in w.rail.lines:
		for s in range(0,int(path.length)+1,56):
			var p:Vector3=path.pos(s)
			for i in range(-3,4):
				for j in range(-3,4):
					near_rail[Vector2i(roundi(p.x/100.)+i,roundi(p.z/100.)+j)]=true

func leaf_mesh():
	var geo:=SurfaceTool.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://src/leaves.gdshader")
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	geo.set_material(mat)
	var prng:=RandomNumberGenerator.new()
	prng.seed=951
	for j in 28:
		var axis:=Vector3(prng.randf_range(-1.,1.),prng.randf_range(-.5,1.),prng.randf_range(-1.,1.)).normalized()
		var p:=axis*prng.randf_range(.13,.38)
		for i in 9:
			var leaf:=Vector3(prng.randf_range(-1.,1.),prng.randf_range(-.52,.59),prng.randf_range(-1.,1.)).normalized()
			var shift:=p+leaf*prng.randf_range(.0,.115)
			var span:=leaf.cross(Vector3.UP).normalized()*prng.randf_range(.032,.079)
			var mid:=shift+leaf*.079
			var tip:=shift+leaf*prng.randf_range(.159,.224)-Vector3.UP*.046
			var up:=(axis*.55+Vector3.UP*.57+leaf*.34).normalized()
			geo.set_normal(up)
			for a in [shift,mid-span,tip,shift,tip,mid+span]:
				geo.add_vertex(a)
	return geo.commit()

func b(t:Transform3D,x:float,y:float,z:float,sx:float,sy:float,sz:float,c:Color,k:=BODY):
	w.block(t,Vector3(x,y,z),Vector3(sx,sy,sz),c,k)

func rod(t:Transform3D,p:Vector3,q:Vector3,width:float,c:Color,k:=MID):
	w.beam(t*p,t*q,width,width,c,k)

func building(t:Transform3D,sz:Vector3,i:int,j:int,tone:Color):
	var x:=sz.x
	var z:=sz.z
	var h:=sz.y
	var a:=x*.5
	var e:=z*.5
	var style:=rng.randi_range(0,6)
	var frame:Color=[ALU,IRON,Color("987e66"),Color("69635d"),PAINT,Color("ac998a"),PORT][style]
	var bulk:float=rng.randf_range(7.,17.)
	var lit:Color=LIGHT if (i+j)%4 else COOL
	var near:=near_rail.has(Vector2i(roundi(t.origin.x/100.),roundi(t.origin.z/100.)))
	# Shared embankments and commercial podia under the tower blocks.
	b(t,0,2,0,62.,9.2+.047*style,60.,IRON)
	b(t,0,6.6+.034*style,0,61.8,.44,59.8,ALU)
	b(t,0,bulk*.5+2.,0,x+9.,bulk,z+8.,Color("334758"),CITY)
	b(t,0,bulk+2.,0,x+9.8,.727,z+8.8,frame)
	b(t,0,h,0,x+.63,.73,z+.62,frame)
	if style in [0,1,4,6]:
		var steps:=1+(i+j)%3
		var top:=h
		for l in steps:
			var cap:=minf(h*.136,18.)*rng.randf_range(.53,1.22)
			var f:=.86-l*.192
			b(t,.057*x,top+.5*cap,-z*.06,f*x,cap,f*z,tone,CITY)
			b(t,.057*x,top+cap,-z*.06,f*x+.37,.62,f*z+.33,IRON)
			top+=cap
			if l==0 and j%3==0: b(t,.057*x,top-.8,-z*.06,f*x+.11,.121,f*z+.11,lit,GLOW)
		if h>128 and j%2:
			b(t,0,top+7.,0,.396,16.,.396,IRON)
			b(t,0,top+15.8,0,.38,.59,.38,TAIL,GLOW)
	else:
		var bh:=minf(14.,h*.207)
		b(t,-x*.12,h+bh*.43,0,x*.435,bh,z*.542,IRON)
		b(t,-x*.12,h+bh*.94,0,x*.442,.63,z*.553,frame)
		b(t,x*.19,h*.65,-e,x*.56,h*.74,z*.364,tone,CITY)
	if style in [1,2,5]:
		var oy:=h*.74
		b(t,0,oy,0,x+1.26,3.25,z+1.26,COAL)
		b(t,0,oy+1.392,0,x+1.78,.446,z+1.774,ALU)
	if not near: return
	for side in [-1,1]:
		for end in [-1,1]:
			b(t,side*(a-.245),h*.5,end*e,.667,h,.718,frame,MID)
		b(t,0,h+.61,side*e,x,.821,.224,frame,MID)
		b(t,a*side,h+.61,0,.222,.84,z,frame,MID)
		b(t,side*28.74,7.23,0,.21,.876,54.47,IRON,MID)
		b(t,0,7.23,side*28.74,54.47,.876,.21,IRON,MID)
		if (i+j)%3==0:
			b(t,0,bulk+1.292,side*(e+4.1),x+8.,.154,.194,lit,GLOW)
		for l in range(3):
			var xx:float=(l-1)*.183*x
			b(t,xx,h+1.85,side*(e-2.61),3.227,3.05,2.58,ALU,MID)
			b(t,xx,h+2.,side*(e-1.282),2.75,1.94,.126,COAL,MID)
			b(t,xx,h+3.381,side*(e-2.61),2.04,.371,2.04,COAL,TUBE)
			for k in 4: b(t,xx,h+1.291+.375*k,side*(e-1.216),2.68,.114,.159,IRON,STEEL)
		if style in [0,3,4]:
			var spacing:=2.619 if style==3 else 4.153
			var n:=ceili((x-1.)/spacing)
			for l in range(1,n):
				var xx:=x*l/n-a
				b(t,xx,h*.5,side*(e+.24),.317 if style else .6,h+.39,.78,frame,MID)
			var nz:=ceili((z-1.)/spacing)
			for l in range(1,nz):
				b(t,side*(a+.19),h*.5,z*l/nz-e,.663,h,.28,frame,MID)
		elif style in [1,2]:
			for l in range(1,ceili(h/5.4)):
				var y:=l*5.4
				if y<bulk+3.: continue
				b(t,.128*x,y,side*(e+1.12),x*.607,.275,2.33,frame,MID)
				b(t,.128*x,y+.561,side*(e+2.173),x*.607,.967,.115,IRON,MID)
				b(t,.128*x,y+1.07,side*(e+2.17),x*.61,.138,.161,PAINT,STEEL)
			b(t,-a*.57,h*.51,side*(e+.748),x*.189,h,1.91,frame,MID)
		else:
			b(t,side*(a+.47),h*.55,0,1.835,h*.956,z*.36,frame,MID)
			for k in range(-2,3): b(t,side*(a+1.395),h*.565,k*.072*z,.42,h*.85,.518,COAL,MID)
	if style in [4,5,6]:
		for l in range(2,ceili(h/6.83)):
			var y:=l*6.83
			if y<bulk+3: continue
			b(t,0,y,0,x+.91,.389,z+.911,frame,MID)
	if style==2 or style==6:
		var p:=Vector3(a*.721,h+2.26,e*.72)
		for side in [-1,1]:
			b(t,p.x+side*1.355,p.y+2.3,p.z,.136,10.,.16,ALU,MID)
			b(t,p.x+side*1.355,p.y+5.21,p.z,.512,2.798,.341,PAINT,MID)
		b(t,p.x,p.y+4.,p.z,.259,13.,.272,IRON,MID)
		b(t,p.x,p.y+10.59,p.z,.261,.46,.272,TAIL,GLOW)
		for l in 3: b(t,p.x,p.y+2+l*1.47,p.z,3.3,.13,.137,IRON,MID)

func garden(t:Transform3D):
	var h:=t.origin.y+3.
	b(t,0,-h*.5,0,30.,h,36.,Color("285675"),CITY)
	b(t,0,-h+4,0,34.2,13.,40.,IRON)
	b(t,0,.0,0,33.,1.06,38.,ALU,PAVE)
	for side in [-1,1]:
		b(t,side*16.,1.1,0,.66,1.39,37.,IRON,STEEL)
		b(t,0,1.1,side*18.74,32.,1.39,.446,IRON,STEEL)
		b(t,side*15.01,-h*.5,0,.81,h,2.3,ALU,MID)
		for i in range(-3,4): b(t,side*15.13,-h*.5,i*5.,.46,h,.34,ALU,MID)
		for i in range(1,ceili(h/8.)):
			b(t,0,-8.*i,0,31.64,.45,37.48,PAINT,MID)
		for i in range(-2,3):
			b(t,side*15.827,2.16,i*7.,.133,2.84,.13,IRON,TUBE)
			b(t,side*15.827,3.548,i*7.,.26,.248,.24,LIGHT,GLOW)
		for dz in [-1,1]:
			b(t,side*8.31,.84,dz*8.93,10.75,.67,13.6,COAL,PAVE)
			b(t,side*8.31,1.15,dz*8.93,10.16,.1,13.,Color("394137"),MID)
			for row in 2:
				for col in 2:
					var p:=Vector3(side*(5.32+5.87*row)+rng.randf_range(-.76,.76),1.,dz*(5.2+6.89*col)+rng.randf_range(-.85,.85))
					tree(t,p,rng.randf_range(5.64,10.8))

func tree(t:Transform3D,p:Vector3,h:float):
	var bark:=Color("4f4036")
	var leaf:Color=[Color("877940"),Color("546037"),Color("424f26"),Color("414f2d"),Color("635d28")][rng.randi_range(0,4)]
	var base:=p+Vector3.UP*.628*h
	rod(t,p,base,.033*h,bark,STEEL)
	for j in 8:
		var angle:=2.4*j
		var reach:=h*(.294-j*.026)
		var tip:=p+Vector3(cos(angle)*reach,h*(.531+.063*j),sin(angle)*reach)
		var start:=p+Vector3.UP*(.281+j*.043)*h
		rod(t,start,tip,.127,bark,STEEL)
		for k in 4:
			var v:=Vector3(sin(angle+1.59*k),rng.randf_range(.1,.83),cos(angle+1.59*k))
			var pt:=tip+v*.123*h
			rod(t,tip,pt,.051,bark,STEEL)
			var scale:=rng.randf_range(.215,.349)*h
			var xf:=Transform3D(Basis(Vector3.UP,angle+k),pt)
			w.block(t*xf,Vector3.ZERO,Vector3(scale,scale*.96,scale),leaf.lightened(.009*j+.007*k),LEAF)


func tower():
	# The running surface is 7 metres in front of the glazed south facade.
	var t:=Transform3D(Basis.IDENTITY,Vector3(-16,0,-2626))
	b(t,0,277,0,97,556,72,Color("1b3d50"),CITY)
	for side in [-1,1]:
		b(t,side*47,269,-2.,13.,538.,45.,Color("33373a"),CITY)
		b(t,side*39.2,273,-26.,19.,546.,34.,IRON)
		for j in 9:
			b(t,side*(34.7+j*1.73),279.,20.,.34,548.,1.21,ALU,MID)
		for j in 17:
			b(t,side*53.5,23.+j*30,-1.,1.,.51,45.,ALU,MID)
	# Slim aluminium pressure caps, horizontal transoms and paired structural ribs.
	for n in range(-28,29):
		var x:=n*1.675
		b(t,x,279.,36.103,.087,552.,.276,ALU,STEEL)
		if n%8!=0: continue
		for s in [-1,1]:
			b(t,x+s*.44,278.,36.574,.224,554.,1.185,IRON,STEEL)
			b(t,x+s*.44,278.,37.253,.336,554.,.266,ALU,STEEL)
			b(t,x+s*.58,278.,37.266,.076,554.,.282,PAINT,STEEL)
		b(t,x,277.,36.446,.74,554.,.532,BLACK)
		for l in range(9,37):
			b(t,x,15.*l,36.96,1.42,.48,.69,IRON,STEEL)
			b(t,x,15.*l+.115,37.36,1.28,.069,.096,COOL if n%3 else LIGHT,GLOW)
	for l in range(27,147):
		var y:=3.75*l
		b(t,0,y,36.228,96.86,.137,.295,IRON,STEEL)
		b(t,0,y+.197,36.027,96.83,.326,.112,COAL,MID)
		b(t,0,y+.432,36.217,96.82,.079,.282,ALU,STEEL)
		if l%8: continue
		# Recessed technical levels. Louvers and maintenance galleries wrap the tower.
		b(t,0,y,0,99.273,3.68,73.19,COAL)
		for k in 10: b(t,0,y-1.366+k*.295,36.687,98.481,.087,.185,ALU,STEEL)
		for side in [-1,1]:
			b(t,0,y+side*1.769,0,100.29,.326,75.734,ALU,MID)
			b(t,0,y+side*1.601,37.63,99.48,.119,.198,IRON,STEEL)
		for j in range(-7,8):
			var x:=6.7*j
			b(t,x,y,37.153,.257,3.328,1.06,IRON,STEEL)
			if j%3!=0:
				b(t,x-3.21,y+.961,37.098,5.821,.36,.564,BLACK,MID)
				b(t,x-3.21,y+.83,37.39,5.637,.12,.082,LIGHT,GLOW)
		if y>=180:
			var x:=26.8 if l%16 else -13.4
			b(t,x,y+6.81,37.012,8.39,10.37,1.549,IRON,STEEL)
			b(t,x,y+7.02,37.851,7.863,9.88,.148,COAL,STEEL)
			w.label3(t,Vector3(x,y+7.68,37.989),"%02d"%roundi(y/4.8),2.963,PAINT,0,true)
			w.label3(t,Vector3(x,y+5.1,37.993),"SOUTH  /  07",.684,LIGHT,0,true)
			for k in range(9): b(t,x-3.18+.792*k,y+3.27,37.96,.327,.45,.131,ALU,STEEL)
		if y<145: continue
		# Offset the braces from the magnetic guideway.
		for j in [-2,-1,0,2]:
			var xx:float=j*13.4
			rod(t,Vector3(xx-.48,y+1.78,37.19),Vector3(xx-12.91,y+28.26,37.19),.396,ALU,STEEL)
			rod(t,Vector3(xx-12.9,y+1.78,37.19),Vector3(xx-.48,y+28.26,37.19),.347,IRON,STEEL)
	for n in range(2,21):
		var y:=26.25*n
		for x in [-36.,-32.,34.,38.]:
			b(t,x,y,37.02,1.93,1.471,1.932,ALU,STEEL)
			b(t,x,y,38.011,1.738,1.261,.09,COAL,STEEL)
			for i in 6: b(t,x,y-.462+i*.177,38.082,1.661,.051,.111,ALU,STEEL)
	b(t,-13,561.,0,59.,12.,41.,IRON)
	for i in 4:
		b(t,-7+i*8,578.,0,.476,35+i*4,.461,ALU,TUBE)
		b(t,-7+i*8,596+i*2,0,.58,.51,.58,TAIL,GLOW)
	# Build-out from the lower tower to support the curved track, without blocking the bend.
	for j in range(7):
		var tr:Transform3D=w.rail.lines[4].frame(w.rail.arc+46+j*16.32)
		var v:=tr.origin
		for side in [-1,1]:
			var q:=tr*Vector3(side*1.373,-2.011,0.)
			var toe:=Vector3(side*2.05,v.y-9.,-2589.)
			if q.z>toe.z+2.:
				w.beam(q,toe,.549,.795,IRON,MID)
				w.beam(q,toe-Vector3.UP*7.62,.386,.462,ALU,MID)
			b(tr,side*2.34,-.83,0,.581,.624,1.365,ALU,STEEL)

func landmarks():
	# Steel transmission masts, observation gallery and tuned mass spire.
	for loc in [[-156.,112.,-201.],[281.,155.,-421.],[-395.,171.,-1103.],[975.,188.,-1750.],[-320.,359.,-2481.]]:
		var t:=Transform3D(Basis.IDENTITY,Vector3(loc[0],0,loc[2]))
		var h:float=loc[1]
		b(t,0,h*.315,0,7.6,h*.63,7.6,IRON)
		b(t,0,3.,0,38.,10.,38.,COAL)
		b(t,0,13.,0,23.,19.,23.,PORT,CITY)
		for i in range(15):
			var a:=i/15.
			var y:=a*h
			var r:=1.27+15.4*pow(1.-a,1.62)
			var r2:=1.27+15.4*pow(maxf(.0,1.-a-1./15.),1.62)
			var c:=RUST if (i/3)%2==0 else PAINT
			for side in [-1,1]:
				for z in [-1,1]:
					var p:=Vector3(side*r,y,z*r)
					var q:=Vector3(side*r2,y+h/15.,z*r2)
					rod(t,p,q,1.21-.65*a,c,BODY)
					rod(t,p,Vector3(-q.x,q.y,q.z),.316,c)
					rod(t,p,Vector3(q.x,q.y,-q.z),.316,c)
				b(t,0,y,side*r,2.*r+.27,.454,.45,c)
				b(t,side*r,y,0,.462,.454,2.*r+.27,c)
		for n in 2:
			var y:=h*(.59+n*.245)
			var r:=24.-n*9.
			b(t,0,y,0,r,5.7,r,PORT,CITY)
			for side in [-1,1]:
				b(t,0,y+side*2.95,0,r+1.32,.72,r+1.32,ALU)
				b(t,0,y+side*2.51,0,r+.18,.159,r+.18,LIGHT,GLOW)
				for j in range(-7,8):
					b(t,j*r/15.,y,side*r*.507,.214,5.346,.211,COAL,MID)
					b(t,side*r*.507,y,j*r/15.,.19,5.346,.211,COAL,MID)
		b(t,0,h-.495,0,3.02,1.267,3.02,IRON)
		for j in 8:
			b(t,0,h*(.99+j*.024),0,2.02-.19*j,h*.024,2.02-.19*j,PAINT if j%2 else RUST)
			if j%3==1: b(t,0,h*(1.+j*.024),0,2.13-.19*j,.514,2.13-.19*j,TAIL,GLOW)
	# A varied second skyline, with setbacks and pairs of enclosed sky bridges.
	for spec in [[-142.,-419.,117.,1.],[335.,-375.,164.,-1.],[-254.,-1041.,145.,-1.],[232.,-1453.,155.,1.],[515.,-1940.,132.,1.],[-236.,-1672.,174.,-1.],[-108.,-2661.,379.,-1.],[-204.,-2446.,302.,-1.]]:
		var t:=Transform3D(Basis(Vector3.UP,.187*spec[3]),Vector3(spec[0],0,spec[1]))
		var h:float=spec[2]
		var side:float=spec[3]
		b(t,0,3.,0,68.,9.,57.,COAL)
		for j in 3:
			var sz:=1.-.224*j
			b(t,0,h*(.34+.124*j),0,43.*sz,h*(.68-.152*j),37.*sz,PORT,CITY)
			b(t,0,h*(.68+.048*j),0,44.*sz,.64,38.*sz,ALU)
		b(t,-12.,h*.51,0.,13.,h*.99,21.,Color("363e41"),CITY)
		for l in range(6): b(t,-17.+2.12*l,h*.52,11.1,.34,h*.97,1.75,PAINT,MID)
		b(t,7.,h*.403,6.,14.,h*.812,26.,PORT,CITY)
		for s in [-1,1]:
			b(t,s*21.5,h*.336,0,.61,.68*h,2.,ALU)
			for j in range(1,ceili(.68*h/9.)):
				b(t,0,j*9.,0,44.,.369,38.,ALU,MID)
		b(t,side*66,h*.276,0,26.,h*.562,29.,IRON,CITY)
		b(t,side*66,2.,0,34.,10.,38.,IRON)
		b(t,side*38,1.87,0,49.,9.74,38.,IRON)
		for j in range(12):
			b(t,side*(20.+j*4.93),3.61,19.21,1.262,5.92,.674,ALU,MID)
			b(t,side*(20.+j*4.93),7.19,18.37,.142,3.,.141,IRON,MID)
			b(t,side*(20.+j*4.93),8.51,18.37,.51,.332,.56,LIGHT,GLOW)
		b(t,side*43,h*.421,0,49.,7.21,6.97,PORT,CITY)
		for y in [-1,1]: b(t,side*43,h*.421+y*3.65,0,49.,.5,7.66,ALU)
		for k in range(8):
			rod(t,Vector3(side*(21.+k*4.),h*.421+3.4*(1-2*(k%2)),3.69),Vector3(side*(25.+k*4.),h*.421-3.4*(1-2*(k%2)),3.69),.211,PAINT)


func waterfront():
	# Lamp-lit quay walls, paint sheds and container cranes line the open channels.
	for parcel in [[-222.,-479.,.0],[279.,-501.,.0],[321.,-198.,PI],[-190.,-902.,PI],[133.,-1189.,0.],[612.,-2241.,0.],[484.,-1661.,PI],[967.,-2034.,-PI*.5]]:
		var t:=Transform3D(Basis(Vector3.UP,parcel[2]),Vector3(parcel[0],0,parcel[1]))
		b(t,0,.76,0,232.,7.37,83.,IRON)
		b(t,0,4.241,0,233.,.721,83.4,ALU,PAVE)
		b(t,0,1.764,41.673,232.,1.116,.437,BLACK,MID)
		for i in range(-11,12):
			b(t,i*10.,2.23,41.83,1.96,4.23,1.,COAL,MID)
			b(t,i*10.,4.9,40.58,.573,.781,.573,YELLOW,TUBE)
			if i%2: continue
			b(t,i*10.,9.37,37.16,.17,9.98,.19,ALU,MID)
			b(t,i*10.,14.33,37.16,.683,.332,1.186,LIGHT,GLOW)
		for i in range(-2,3):
			var x:=i*43.
			b(t,x,10.,-7.,39.12,11.78,34.,Color("755a49"),CITY)
			b(t,x,16.,-7.,40.01,.634,35.,ALU)
			for j in range(-3,4): b(t,x+5.62*j,8.34,10.12,5.043,7.36,.552,IRON,MID)
			for j in 13:
				var tone:Color=[IRON,PORT,RUST,YELLOW,Color("354f50")][rng.randi_range(0,4)]
				for k in rng.randi_range(0,3):
					b(t,x+3.179*j-19.,6.+2.682*k,21.,2.672,2.576,12.,tone,BODY)
		for cx in [-71,34]:
			var gantry:=t.translated_local(Vector3(cx,0.,30.))
			for side in [-1,1]:
				for end in [-1,1]:
					var p:=Vector3(8.6*side,4.62,9.3*end)
					var q:=Vector3(3.73*side,29.,8.63*end)
					rod(gantry,p,q,1.31,RUST,BODY)
					rod(gantry,p,Vector3(q.x,q.y,-q.z),.561,RUST)
				b(gantry,0,21.,9.1*side,16.,1.32,1.66,RUST)
				rod(gantry,Vector3(3.71*side,28.,-12.),Vector3(3.71*side,49.,-3.7),1.22,RUST,BODY)
				rod(gantry,Vector3(3.71*side,28.,7.),Vector3(3.71*side,49.,-3.7),1.22,RUST,BODY)
				for end in [-29.,24.,43.]:
					rod(gantry,Vector3(3.71*side,49.,-3.7),Vector3(3.71*side,30.,end),.194,COAL)
				b(gantry,3.71*side,29.,7.2,1.15,2.27,74.,RUST)
				for k in range(14):
					b(gantry,3.71*side,30.94,-26.+5.*k,.083,1.382,.162,ALU,MID)
				b(gantry,3.71*side,31.62,7.34,.198,.174,73.45,ALU,MID)
				b(gantry,3.71*side,49.1,-3.7,.582,.58,.574,TAIL,GLOW)
				b(gantry,3.71*side,30.19,7.2,1.28,.443,74.,PAINT)
				b(gantry,3.71*side,20.,25.,.094,18.,.107,BLACK,MID)
			b(gantry,0,31.12,-20.,9.,7.,10.,ALU)
			b(gantry,0,11.,25.,8.88,.66,2.87,YELLOW)
			b(gantry,0,29.,43.,8.616,2.13,1.72,RUST)
	# Small commuter ferries move through the shipping lanes.
	for i in range(4):
		var ferry:=Node3D.new()
		w.add_child(ferry)
		var route:Vector3=[Vector3(-12,0,-374),Vector3(286,0,-329),Vector3(-121,0,-1022),Vector3(486,0,-1852)][i]
		var direction:=1 if i%2 else -1
		traffic.append([ferry,route,direction])
		ferry.position=route
		if direction<0: ferry.rotation.y=PI
		w._moving_mesh(ferry,Vector3(0,.06,0),Vector3(24.,2.11,5.92),COAL,4)
		w._moving_mesh(ferry,Vector3(0,.641,0),Vector3(22.18,1.073,5.893),PAINT)
		w._moving_mesh(ferry,Vector3(-.7,1.824,0),Vector3(17.47,1.79,5.483),PAINT)
		w._moving_mesh(ferry,Vector3(-.67,1.94,0),Vector3(17.51,1.06,5.6),PORT)
		w._moving_mesh(ferry,Vector3(-.43,2.752,0),Vector3(18.,.292,5.763),PAINT)
		w._moving_mesh(ferry,Vector3(3.4,3.62,0),Vector3(6.7,1.53,4.22),PAINT)
		w._moving_mesh(ferry,Vector3(3.415,3.79,0),Vector3(6.785,.686,4.32),PORT)
		w._moving_mesh(ferry,Vector3(1.868,5.283,0),Vector3(.155,3.48,.15),IRON)
		w._moving_mesh(ferry,Vector3(1.868,7.01,0),Vector3(.274,.345,.274),TAIL,GLOW)
		for j in range(8): w._moving_mesh(ferry,Vector3(-8.2+j*2.075,1.98,0),Vector3(.124,1.136,5.663),PAINT)
		for side in [-1,1]:
			w._moving_mesh(ferry,Vector3(-.81,2.544,side*2.845),Vector3(15.6,.083,.086),LIGHT,GLOW)
			var wake=w._moving_mesh(ferry,Vector3(-16,-.982,side*4.392),Vector3(34.,.116,1.47),Color("718685"),4)
			wake.rotation.y=side*.154

func animate(time:float):
	if road_mat: road_mat.set_shader_parameter("elapsed",time)
	for data in traffic:
		var target:Node3D=data[0]
		var phase:=.0096*time
		var speed:float=data[2]*cos(phase)
		target.position=data[1]+Vector3(sin(phase)*data[2]*168.,sin(time*.882)*.113,0.)
		target.rotation.y=0. if speed>=0 else PI
		target.rotation.x=sin(time*.755)*.022


func station(t:Transform3D,high:bool):
	var place:="天际站" if high else "栖桥站"
	var en:="SKYLINE" if high else "QIQIAO"
	var platform:="02" if high else "01"
	var accent:=Color("b46534") if high else Color("2d625d")
	var silver:=Color("9a9b9c")
	var bronze:=Color("956445")
	var marking:=Color("e3a336")
	# Individual platform modules, stainless nosing, tactile tiles and service fascia.
	for j in range(-15,16):
		var z:=2.*j
		b(t,5.065,.51,z,6.46,.93,1.977,Color("9e9991"),PAVE)
		b(t,1.937,.968,z,.186,.065,1.987,COAL,STEEL)
		b(t,2.12,.984,z,.097,.019,1.982,PAINT,STEEL)
		b(t,2.437,.984,z,.374,.028,1.984,marking,STEEL)
		b(t,3.06,.982,z,.049,.021,1.988,PAINT,STEEL)
		for i in 5:
			for n in 4:
				b(t,2.309+n*.086,1.003,z+.398*i-.797,.048,.015,.337,Color("ebbb5b"),STEEL)
		b(t,6.981,.982,z,.349,.017,1.985,marking,STEEL)
		for n in range(5): b(t,6.843+.069*n,.996,z,.033,.02,1.97,Color("fcc667"),STEEL)
		b(t,7.66,.99,z,.259,.037,1.989,IRON,STEEL)
		b(t,8.304,.487,z,.145,1.032,1.944,Color("686860"),STEEL)
		b(t,8.39,.717,z,.082,.362,1.804,BLACK,STEEL)
		for n in 3: b(t,8.452,.599+.118*n,z,.081,.039,1.804,ALU,STEEL)
		if j%2==0: b(t,8.387,.289,z,.073,.086,1.062,LIGHT,GLOW)
		b(t,-5.93,.251,z,6.44,1.03,1.986,IRON,PAVE)
		b(t,-2.614,.62,z,.187,.29,1.98,PAINT,STEEL)
		b(t,-6.797,3.602,z,.069,5.73,1.973,PORT,GLASS)
		b(t,-6.698,3.602,z-.999,.127,5.73,.078,silver,STEEL)
		b(t,-6.75,1.057,z,.26,.624,1.987,PAINT,STEEL)
		b(t,-6.727,2.22,z,.182,.054,1.984,silver,STEEL)
		b(t,-6.734,4.941,z,.172,.062,1.984,IRON,STEEL)
		# Roof joists and the narrow clerestory between the roof halves.
		b(t,-5.128,6.963,z,8.09,.212,1.989,IRON,STEEL)
		b(t,-9.602,6.963,z,.849,.098,1.989,PAINT,GLASS)
		b(t,-6.561,6.652,z,9.968,.172,.104,ALU,STEEL)
		for n in 6: b(t,-5.01,6.689,z-.836+n*.333,7.684,.195,.131,bronze,STEEL)
	b(t,-1.122,6.932,0,.26,.617,62.37,Color("cbc6b8"),STEEL)
	b(t,-.971,6.819,0,.064,.12,62.38,IRON,STEEL)
	b(t,-.948,6.786,0,.038,.036,62.38,LIGHT,GLOW)
	b(t,-10.834,6.982,0,1.837,.377,62.11,IRON,STEEL)
	b(t,-9.784,.391,0,5.482,.762,62.,ALU,PAVE)
	b(t,-11.987,1.373,0,.241,1.87,62.,IRON,STEEL)
	for h in [2.307,3.896,5.4]:
		b(t,-11.943,h,0,.136,.163,62.,ALU,STEEL)
	for j in range(-5,6):
		var z:=j*6.
		for x in [-6.496,-11.492]:
			b(t,x,3.522,z,.37,6.117,.433,PAINT,STEEL)
			for dz in [-1,1]:
				b(t,x+.213,3.533,z+.156*dz,.076,6.07,.073,IRON,STEEL)
			b(t,x,1.136,z,.602,.91,.571,IRON,STEEL)
			b(t,x,3.848,z,.446,.277,.482,accent,STEEL)
		rod(t,Vector3(-6.51,5.01,z),Vector3(-1.385,6.617,z),.18,silver,STEEL)
		rod(t,Vector3(-6.51,5.01,z),Vector3(-10.02,6.617,z),.174,silver,STEEL)
		b(t,-6.143,6.393,z,10.607,.249,.266,IRON,STEEL)
		for x in [-9.634,-3.58]:
			b(t,x,6.23,z,.313,.186,5.29,COAL,STEEL)
			b(t,x,6.124,z,.23,.063,4.98,LIGHT if x< -5 else COOL,GLOW)
		if j%2==0:
			_lamp(t,Vector3(-4.98,5.94,z),Color("ffdeb3"),3.46,8.42)
	# Wayfinding mounted on a shared rail. An open section frames the skyline.
	b(t,-4.384,6.144,0,.164,.145,61.52,ALU,STEEL)
	for j in range(-2,3):
		var z:=j*13.14
		var dark:=Color("23282b")
		for side in [-1,1]: b(t,-4.344,5.851,z+2.317*side,.087,.896,.082,ALU,STEEL)
		b(t,-4.342,4.93,z,.263,1.406,6.809,ALU,STEEL)
		b(t,-4.183,4.93,z,.102,1.385,6.768,dark,STEEL)
		b(t,-4.124,5.57,z,.072,.082,6.74,accent,STEEL)
		b(t,-4.118,4.886,z+2.787,.062,1.21,1.076,accent,STEEL)
		w.label3(t,Vector3(-4.061,4.904,z+2.787),platform,.594,COOL,PI*.5,true)
		w.label3(t,Vector3(-4.061,5.094,z+1.01),place,.594,Color("fff7e6"),PI*.5)
		w.label3(t,Vector3(-4.061,4.604,z+1.034),en,.274,COOL,PI*.5,true)
		b(t,-4.082,4.863,z-.184,.039,.884,.029,ALU,STEEL)
		w.label3(t,Vector3(-4.047,5.045,z-1.68),"出口   ↑" if high else "天际站   →",.389,LIGHT,PI*.5)
		w.label3(t,Vector3(-4.047,4.617,z-1.69),"EXIT   96F" if high else "TO   SKYLINE",.199,COOL,PI*.5,true)
	for side in [-1,1]:
		# Glass guard rails at the ends preserve a clear view across the train doors.
		for n in range(13):
			var z:float=side*(7.074+n*1.964)
			b(t,7.982,1.59,z-.92*side,.079,1.214,.082,silver,STEEL)
			b(t,7.982,1.085,z-.92*side,.223,.217,.214,IRON,STEEL)
			if n==12: continue
			b(t,7.998,1.631,z,.028,.93,1.883,PORT,GLASS)
			b(t,7.986,2.185,z,.085,.068,1.99,silver,STEEL)
		for i in range(4):
			var z:float=side*(11.53+4.64*i)
			for n in 6:
				b(t,5.874+n*.109,1.421,z,.089,.088,2.71,bronze,STEEL)
				b(t,6.436+n*.016,1.527+n*.092,z,.072,.079,2.71,bronze,STEEL)
			for end in [-1,1]:
				b(t,6.188,1.19,z+end,.45,.39,.083,IRON,STEEL)
				b(t,6.18,1.633,z+end*1.3,.741,.063,.067,ALU,STEEL)
				b(t,6.18,1.536,z+end*1.3,.082,.216,.068,ALU,STEEL)
			_lamp(t,Vector3(4.03,5.898,z),Color("ffe2bb"),2.68,7.49)
		# Stair markers, validators and vending machines integrated in the far concourse.
		for i in 3:
			var z:float=side*(9.1+i*8.34)
			if i==1: continue
			b(t,-5.956,1.976,z,1.01,2.436,3.142,IRON,STEEL)
			for j in range(-1,2):
				var zz:=z+1.023*j
				b(t,-5.381,2.,zz,.194,2.38,.979,accent if j else bronze,STEEL)
				b(t,-5.253,2.413,zz,.114,.84,.797,BLACK,STEEL)
				b(t,-5.181,2.432,zz,.052,.671,.673,PORT,STEEL)
				b(t,-5.139,2.658,zz,.037,.109,.58,COOL,GLOW)
				b(t,-5.139,1.925,zz+.15,.038,.077,.236,LIGHT,GLOW)
				b(t,-5.139,1.023,zz,.037,.204,.72,COAL,STEEL)
				b(t,-5.173,1.613,zz,.046,.17,.529,BLACK,STEEL)
				for n in 3: b(t,-5.137,2.211+n*.126,zz,.054,.046,.512,COOL if j else LIGHT,GLOW)
			_lamp(t,Vector3(-5.13,3.535,z),Color("c8deff"),1.353,4.73)
		for z in [3.187,15.188,27.188]:
			var pos:float=z*side
			for s in [-1,1]:
				b(t,3.779,.997,pos+s*1.085,2.179,.022,.052,PAINT,STEEL)
				b(t,4.845,1.,pos+s*1.325,.073,.022,.521,PAINT,STEEL)
				w.beam(t*Vector3(4.077,.991,pos+s*.191),t*Vector3(4.354,.991,pos),.052,.02,PAINT,STEEL)
			b(t,3.941,.991,pos,.768,.029,.058,PAINT,STEEL)
			b(t,2.092,1.,pos,.175,.019,1.55,accent,STEEL)
		var z:float=side*29.83
		b(t,-5.382,4.528,z,5.169,1.409,.23,BLACK,STEEL)
		b(t,-5.382,5.158,z,5.162,.122,.278,accent,STEEL)
		w.label3(t,Vector3(-5.382,4.721,z+.142),platform+"    "+place,.64,COOL)
		w.label3(t,Vector3(-5.382,4.162,z+.142),en,.307,LIGHT,0,true)
		# Warm pools of light on the platform, with shadows only in the stop zone.
		_lamp(t,Vector3(4.17,5.743,4.32*side),Color("ffdfaf"),5.64,8.84,true)
		# Keep the near side open for the approaching chase camera.
		for n in range(4):
			var p:float=side*(11.26+5.96*n)
			if high: continue
			b(t,7.931,3.252,p,.131,4.52,.13,IRON,STEEL)
			b(t,7.616,5.456,p,.803,.114,.196,ALU,STEEL)
			b(t,7.348,5.39,p,.417,.097,.166,LIGHT,GLOW)
		for zz in [4.63,14.7,24.1]:
			b(t,5.074,-.287,side*zz,5.93,.497,9.936,IRON,STEEL)
		b(t,0,-.156,side*31.,15.88,.413,.534,IRON,STEEL)
		for sec in range(8):
			var x:=2.238+.758*sec
			b(t,x,.36,side*31.,.672,.77,.046,IRON,STEEL)
			b(t,x,.36,side*31.04,.585,.156,.021,marking,STEEL)
		for post in range(6):
			var x:=2.597+1.066*post
			b(t,x,1.491,side*30.791,.056,1.012,.063,silver,STEEL)
		for y in [1.416,1.954]: b(t,5.24,y,side*30.791,5.491,.052,.061,silver,STEEL)

func _lamp(t:Transform3D,p:Vector3,c:Color,energy:float,radius:float,shadows:=false):
	var light:=OmniLight3D.new()
	w.add_child(light)
	light.position=t*p
	light.light_color=c
	light.light_energy=energy
	light.omni_range=radius
	light.omni_attenuation=1.29
	light.light_specular=.17 if not shadows else .38
	light.distance_fade_enabled=true
	light.distance_fade_begin=62.
	light.distance_fade_length=24.
	light.shadow_enabled=shadows
	light.shadow_normal_bias=.43
	light.shadow_bias=.046
	light.light_size=.282 if shadows else .0
	light.light_volumetric_fog_energy=.44


func bridge(path,start:float,end:float):
	# Box girder with flanges, maintenance deck, cantilever brackets and tension hangers.
	var n:=ceili((end-start)/3.3)
	var red:=Color("8f3c2b")
	for side in [-1,1]:
		for bound in [start,end]:
			var t:Transform3D=path.frame(bound)
			var x:float=9.73*side
			var a:=t*Vector3(x,-6.2,0.)
			w.block(Transform3D.IDENTITY,Vector3(a.x,(a.y-3.)*.5,a.z),Vector3(3.47,a.y+3.,4.07),ALU,PAVE)
			w.block(Transform3D.IDENTITY,Vector3(a.x,1.75,a.z),Vector3(8.43,7.1,9.57),IRON)
			w.block(Transform3D.IDENTITY,Vector3(a.x,4.971,a.z),Vector3(8.62,.98,9.8),PAINT)
			b(t,x,11.4,0,1.59,37.29,2.15,red)
			for sign_z in [-1,1]:
				b(t,x,11.42,1.098*sign_z,1.933,37.3,.189,red,MID)
				for y in range(-5,28,3):
					b(t,x,y,1.218*sign_z,1.936,.206,.178,Color("b76645"),STEEL)
				rod(t,Vector3(x,-6.,sign_z),Vector3(0,-1.57,sign_z),.862,IRON,BODY)
				rod(t,Vector3(x,23.,sign_z),Vector3(0,26.5,sign_z),.74,red,BODY)
				rod(t,Vector3(x,25.8,sign_z),Vector3(0,23.41,sign_z),.457,red,MID)
			b(t,side*4.8,23.182,0,9.68,.621,2.08,red)
			b(t,side*4.8,26.571,0,9.68,.624,2.08,red)
			for j in 6: b(t,side*(.77+1.55*j),24.917,0,.196,3.438,1.849,red,MID)
			for y in [-5.56,4.1,22.82,29.946]:
				b(t,x,y,0.,2.316,.532,3.14,red)
				b(t,x,y+.229,0.,2.492,.14,3.229,ALU,MID)
			b(t,x,30.79,0,1.359,1.04,1.736,IRON,MID)
			b(t,x,31.624,0,.498,.652,.622,TAIL,GLOW)
			b(t,x-.94*side,14.,0,.31,30.742,.521,IRON,MID)
			for j in 29:
				b(t,x-1.14*side,j*.782,.0,.21,.096,.841,ALU,STEEL)
		for i in n:
			var f:=float(i)/n
			var u:=float(i+1)/n
			var t:Transform3D=path.frame(lerpf(start,end,f))
			var v:Transform3D=path.frame(lerpf(start,end,u))
			var y:=6.3+22.7*pow(absf(2.*f-1.),2.)
			var yy:=6.3+22.7*pow(absf(2.*u-1.),2.)
			var x:float=9.73*side
			var top:=Vector3(x,y,0)
			var next:=Vector3(x,yy,0)
			w.beam(t*top,v*next,.296,.286,Color("4d4543"))
			for dz in [-1,1]:
				w.beam(t*(top+Vector3(.273*dz,.133,0)),v*(next+Vector3(.273*dz,.133,0)),.074,.091,ALU,MID)
			if i%2==0:
				rod(t,top,Vector3(7.486*side,-.931,0.),.133,ALU,BODY)
				b(t,x,y,0,.899,.496,.397,red,MID)
				b(t,7.486*side,-.527,0,.466,1.187,.457,IRON,STEEL)
				b(t,4.785*side,-.968,0,5.898,.804,.88,red)
				for k in [-1,1]:
					b(t,4.785*side,-.968+.401*k,0,6.046,.104,1.039,IRON,MID)
				rod(t,Vector3(2.11*side,-1.687,0),Vector3(7.445*side,-.823,0),.292,IRON)
				rod(t,Vector3(7.436*side,-.858,0),Vector3(3.71*side,-.694,3.24),.152,ALU,STEEL)
			for strip in [[3.81,-.444,2.363,.148,Color("797870")],[4.866,-.325,.197,.431,COAL],[3.237,-.639,.143,.447,IRON],[5.108,-.616,.872,.135,ALU],[4.884,.843,.082,.079,ALU],[4.884,.442,.05,.063,ALU],[4.884,.144,.056,.052,ALU],[2.743,-.31,.116,.225,YELLOW]]:
				var p:=Vector3(strip[0]*side,strip[1],0.)
				w.beam(t*p,v*p,strip[2],strip[3],strip[4],PAVE if strip[2]>2. else MID)
			b(t,side*4.884,.292,0,.082,1.206,.085,IRON,STEEL)
			if i%4==0:
				b(t,side*4.884,.85,0,.192,.263,.199,BLACK,MID)
				b(t,side*4.884,.941,0,.179,.113,.176,LIGHT,GLOW)


func hillside(path):
	# The short line climbs past a louvred wind barrier on its western shoulder.
	for i in range(27):
		var t:Transform3D=path.frame(275+i*5.83)
		var v:Transform3D=path.frame(275+(i+1)*5.83)
		b(t,-4.76,3.472,0,.444,11.118,.656,IRON,STEEL)
		for end in [-1,1]:
			b(t,-4.76,3.47,end*.329,.746,11.134,.115,ALU,MID)
			rod(t,Vector3(-4.73,6.139,end*.332),Vector3(-2.176,8.617,end*.332),.168,ALU,STEEL)
		b(t,-3.82,8.936,0,5.74,.387,.883,IRON)
		b(t,-3.82,9.184,0,5.798,.119,1.126,ALU,MID)
		b(t,-4.23,-1.29,0,4.598,.473,1.295,IRON)
		rod(t,Vector3(-4.59,-1.429,0),Vector3(-1.36,-3.496,0),.383,ALU)
		for y in [-.886,1.244,4.511,8.552]:
			b(t,-4.718,y,0,.851,.253,.914,COAL,STEEL)
			for z in [-1,1]: b(t,-4.284,y,z*.28,.052,.113,.114,PAINT,STEEL)
		b(t,-3.59,8.677,0,4.294,.186,.291,COAL,MID)
		b(t,-3.59,8.586,0,3.944,.084,.176,LIGHT,GLOW)
		b(t,-4.417,3.194,0,.164,2.32,.319,BLACK,MID)
		b(t,-4.29,3.185,0,.058,2.017,.144,LIGHT,GLOW)
		if i>=26: continue
		for k in 7:
			var x:float=-6.347+k*.866
			var p:=Vector3(x,9.356,0.)
			w.beam(t*p,v*p,.296,.173,ALU,MID)
		for y in [-.817,.154,2.034,5.391,8.31]:
			var p:=Vector3(-5.031,y,0.)
			w.beam(t*p,v*p,.212,.164,IRON,MID)
		var p:=Vector3(-5.014,3.782,0.)
		w.beam(t*p,v*p,.05,3.614,PORT,GLASS)
		for z in range(6):
			var q:=Vector3(-4.999,.329+z*.257,0.)
			w.beam(t*q,v*q,.126,.127,ALU,STEEL)
		rod(Transform3D.IDENTITY,t*Vector3(-5.,5.51,0.),v*Vector3(-5.,8.34,0.),.133,IRON,STEEL)
		rod(Transform3D.IDENTITY,v*Vector3(-5.,5.51,0.),t*Vector3(-5.,8.34,0.),.133,IRON,STEEL)


# Each road uses a single instanced draw. Pausing and restarting use the game clock.
var road_mat:ShaderMaterial
func road(z:float,length:float):
	if not road_mat:
		road_mat=ShaderMaterial.new()
		road_mat.shader=preload("res://src/viaduct.gdshader")
	var vehicles:=[]
	for j in range(2):
		var spacing:=28. if j else 38.
		for side in [-1,1]:
			for i in floori(length/spacing):
				if rng.randf()<.334: continue
				var base:=i*spacing+rng.randf_range(-4.,4.)
				var speed:float=side*(14.1 if j else 19.6)
				var dz:float=side*(1.692+2.973*j)
				var tint:Color=[ALU,PAINT,COAL,IRON,PORT,RUST][rng.randi_range(0,5)]
				var pieces:=[
					[Vector3(0,.536,0),Vector3(4.458,.851,1.936),tint,0.],
					[Vector3(-.22*side,1.217,0),Vector3(2.397,.589,1.769),BLACK,0.],
					[Vector3(-.283*side,1.526,0),Vector3(2.216,.124,1.76),tint,0.]]
				for sx in [-1,1]:
					for sz in [-1,1]:
						pieces.append([Vector3(side*sx*2.261,.592,.644*sz),Vector3(.138,.221,.591),LIGHT if sx==1 else TAIL,2.8 if sx==1 else 2.18])
				for item in pieces:
					vehicles.append([Transform3D(Basis.IDENTITY.scaled(item[1]),item[0]+Vector3(0.,0.,dz)),item[2].srgb_to_linear(),Color(base,speed,length,item[3])])
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=w.meshlib[0]
	m.instance_count=vehicles.size()
	for i in vehicles.size():
		m.set_instance_transform(i,vehicles[i][0])
		m.set_instance_color(i,vehicles[i][1])
		m.set_instance_custom_data(i,vehicles[i][2])
	m.custom_aabb=AABB(Vector3(-.5*length-3.,-.5,-7.),Vector3(length+6.,3.,14.))
	var node:=MultiMeshInstance3D.new()
	w.add_child(node)
	node.multimesh=m
	node.position=Vector3(42.,8.54,z)
	node.material_override=road_mat
	node.visibility_range_end=583.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

