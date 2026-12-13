extends Node3D

# The origin is between the shoes. Limb origins are shoulder, elbow, hip and knee joints.
var joints:=[]
var coat:Color
var denim:Color
var skin:Color
var hair:Color
var feet:=Color("1e2229")
var lining:Color
var look:int
var human_scale:float
var armature:=Node3D.new()
var crown:=Node3D.new()

func _form(parent:Node3D,center:Vector3,profile:Array,tint:Color,cloth:=true)->MeshInstance3D:
	var geo:=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:=[]
	for row in profile:
		var ring:=PackedVector3Array()
		for i in 14:
			var a:=TAU*i/14.
			var dx:float=row[3] if row.size()>3 else 0.
			ring.append(Vector3(cos(a)*row[1]+dx,row[0],sin(a)*row[2]))
		rings.append(ring)
	for j in range(rings.size()-1):
		for k in 14:
			var n:=(k+1)%14
			for p in [rings[j][k],rings[j][n],rings[j+1][k],rings[j][n],rings[j+1][n],rings[j+1][k]]:
				geo.add_vertex(p)
	geo.generate_normals()
	var obj:=MeshInstance3D.new()
	obj.mesh=geo.commit()
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=tint
	m.roughness=.78 if cloth else .34
	m.metallic=.0 if cloth else .23
	obj.material_override=m
	parent.add_child(obj)
	obj.position=center
	obj.layers=2
	return obj

func _oval(parent:Node3D,p:Vector3,r:Vector3,tint:Color):
	var shapes:=[]
	for i in 9:
		var a:float=PI*i/8.
		shapes.append([-r.y*cos(a),sin(a)*r.x,sin(a)*r.z])
	return _form(parent,p,shapes,tint)

func build(id:int):
	look=id
	coat=[Color("b05840"),Color("265072"),Color("ad7e31"),Color("d5c1ae"),Color("772c2c"),Color("5b8076")][id]
	denim=[Color("27394e"),Color("383947"),Color("26262e"),Color("603b37")][id%4]
	skin=[Color("d49671"),Color("99624c"),Color("dbac88")][id%3]
	hair=[Color("301f21"),Color("121421"),Color("644435")][id%3]
	lining=coat.darkened(.317)
	human_scale=[.971,.995,.928,.905,1.012,.95][id]
	add_child(armature)
	_form(armature,Vector3.ZERO,[[.773,0,0],[.793,.123,.182],[.842,.129,.178],[.906,.122,.162],[1.,.126,.162],[1.116,.121,.176],[1.24,.143,.185],[1.33,.134,.214],[1.381,.115,.183],[1.416,.092,.108],[1.431,0,0]],coat)
	_form(armature,Vector3.ZERO,[[.792,.132,.181],[.811,.131,.182],[.826,.132,.182]],lining)
	_form(armature,Vector3.ZERO,[[1.369,.099,.109],[1.405,.102,.122],[1.456,.111,.113],[1.46,.08,.095]],lining)
	_form(armature,Vector3.ZERO,[[1.394,.071,.076],[1.52,.061,.068]],skin)
	armature.add_child(crown)
	crown.position.y=1.505
	_form(crown,Vector3.ZERO,[[-.024,0,0,-.053],[-.021,.064,.059,-.041],[.034,.102,.088,-.016],[.095,.119,.095,-.007],[.161,.108,.093],[.216,.075,.066],[.232,.01,.01]],skin)
	_oval(crown,Vector3(-.126,.061,0),Vector3(.027,.025,.016),skin)
	_oval(crown,Vector3(.009,.169,.001),Vector3(.137,.097,.115),hair)
	_oval(crown,Vector3(.079,.105,0),Vector3(.064,.109,.104),hair)
	if id==2 or id==3:
		_oval(crown,Vector3(.117,.017,0),Vector3(.071,.182,.102),hair)
		_oval(crown,Vector3(.132,.206,.01),Vector3(.081,.077,.073),hair)
	if id==4:
		_oval(crown,Vector3(0,.197,0),Vector3(.142,.086,.119),Color("202438"))
		_oval(crown,Vector3(-.117,.175,0),Vector3(.091,.012,.114),Color("2a3343"))
	if id in [0,1,3,4]:
		var bag:=Color("20242d") if id!=3 else Color("734638")
		_oval(armature,Vector3(.157,1.161,0),Vector3(.114,.255,.155),bag)
		_oval(armature,Vector3(.223,1.084,0),Vector3(.077,.148,.137),bag.lightened(.08))
		_oval(armature,Vector3(.299,1.118,0),Vector3(.006,.019,.031),Color("c4a876"))
		for side in [-1,1]:
			_oval(armature,Vector3(-.086,1.237,.147*side),Vector3(.037,.152,.031),bag)
			_oval(armature,Vector3(-.008,1.374,.131*side),Vector3(.111,.039,.036),bag)
	else:
		_oval(armature,Vector3(.049,1.355,0),Vector3(.127,.082,.171),lining)
	for side in [-1,1]:
		_oval(crown,Vector3(-.003,.072,.096*side),Vector3(.023,.036,.018),skin)
		_oval(crown,Vector3(-.116,.09,.045*side),Vector3(.009,.007,.011),feet)
		var arm:=Node3D.new()
		armature.add_child(arm)
		arm.position=Vector3(0,1.319,.196*side)
		_form(arm,Vector3.ZERO,[[-.32,.061,.062],[-.288,.07,.066],[-.144,.071,.066],[-.026,.081,.077],[.03,.069,.057],[.063,0,0]],coat)
		var wrist:=Node3D.new()
		arm.add_child(wrist)
		wrist.position.y=-.288
		_form(wrist,Vector3.ZERO,[[-.249,.044,.045],[-.21,.061,.054],[-.154,.057,.056],[-.04,.071,.067],[.017,.064,.058]],coat)
		_form(wrist,Vector3.ZERO,[[-.26,.047,.043],[-.232,.055,.049]],lining)
		_oval(wrist,Vector3(0,-.305,0),Vector3(.044,.078,.037),skin)
		var thigh:=Node3D.new()
		armature.add_child(thigh)
		thigh.position=Vector3(0,.858,.09*side)
		_form(thigh,Vector3.ZERO,[[-.413,.063,.068],[-.345,.076,.074],[-.148,.092,.084],[-.051,.107,.094],[.041,.094,.086],[.09,0,0]],denim)
		var shin:=Node3D.new()
		thigh.add_child(shin)
		shin.position.y=-.403
		_form(shin,Vector3.ZERO,[[-.383,.067,.063],[-.342,.057,.058],[-.224,.067,.062],[-.134,.073,.07],[-.009,.071,.068],[.031,.063,.065]],denim)
		_form(shin,Vector3(-.059,0,0),[[-.451,.117,.056],[-.427,.132,.061],[-.399,.125,.06],[-.361,.069,.058,.042],[-.332,.057,.048,.053]],feet)
		_form(shin,Vector3(-.059,0,0),[[-.454,.123,.056],[-.443,.13,.059]],Color("9b9a94"))
		joints.append([side,thigh,shin,arm,wrist])

func animate(walk:float,sit:float,time:float):
	armature.position.y=-.329*sit+.012*sin(time*2+look)+absf(sin(time*8.8+look))*.052*walk
	crown.rotation.y=.22*sin(time*.95+look*1.7)
	crown.rotation.z=-.03-.13*sit+.03*cos(time*1.61+look)
	for chain in joints:
		var step:float=sin(time*8.8+look)*chain[0]*walk
		chain[1].rotation.z=-1.48*sit+.394*step
		chain[2].rotation.z=1.46*sit+.07+.47*maxf(0,step)
		chain[3].rotation.z=-.48*sit-.38*step+.091+.041*chain[0]
		chain[4].rotation.z=-.42*sit-.345+step*.13
