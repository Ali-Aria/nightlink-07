# Headless geometry check against the actual static instances built by the game.
# Separate from keyboard replays. Samples three heights across the loading gauge.
extends SceneTree
class InspectPort extends "res://src/harbor.gd":
	func _bake(): pass
var spatial:={}
var found:={}
var proximity:={}
var rail
var body:=AABB(-Vector3.ONE*.5,Vector3.ONE)
var tested:=0
var samples:=0
func cell(v:Vector3) -> Vector3i:
	return Vector3i((v/16.).floor())
func _initialize(): call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	g.port.free()
	g.port=InspectPort.new()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	rail=g.rail
	for line in rail.lines:
		for m in range(0,int(line.length)+1,5):
			var at:=cell(line.pos(m))
			for x in range(-2,3):
				for y in range(-1,3):
					for z in range(-2,3):
						spatial[at+Vector3i(x,y,z)]=[]
	var id:=0
	for tile in g.port.batches:
		var k=tile.y
		var batch:Array=g.port.batches[tile]
		if k in [3,4,9]: continue
		for i in range(0,batch.size(),2):
			id+=1
			var t:Transform3D=batch[i]
			var box:AABB=t*body
			var a=cell(box.position)
			var b=cell(box.end)
			var data=[]
			for x in range(a.x,b.x+1):
				for y in range(a.y,b.y+1):
					for z in range(a.z,b.z+1):
						var key=Vector3i(x,y,z)
						if not spatial.has(key): continue
						if data.is_empty():
							data=[id,t.affine_inverse(),t.origin,t.basis.get_scale(),k,box]
							tested+=1
						spatial[key].append(data)
	for line_index in 5:
		var line=rail.lines[line_index]
		var finish=line.length-14. if line_index==3 else (rail.summit+62. if line_index==4 else line.length)
		var d=g.d
		d.section=line_index
		d.boarded=line_index!=0
		d.v=14.
		d.started=true
		g.intro=0.
		for i in range(0,int(finish)+1):
			d.s=i
			var t=line.frame(i)
			g._camera(.05,t)
			samples+=1
			var nearby:Dictionary={}
			for offset in [Vector3(-1.58,.66,0),Vector3(1.58,.66,0),Vector3(-1.58,3.39,0),Vector3(1.58,3.39,0)]:
				nearby[cell(t*offset)]=true
			for key in nearby:
				for item in spatial.get(key,[]):
					if found.has(item[0]) or not item[5].grow(2.68).has_point(t.origin+t.basis.y*1.81): continue
					var inv:Transform3D=item[1]*t
					for h in [.661,1.4,2.3,3.36]:
						var a:Vector3=inv*Vector3(-1.576,h,0.)
						var b:Vector3=inv*Vector3(1.576,h,0.)
						if body.intersects_segment(a,b)!=null:
							found[item[0]]=true
							if found.size()<16: print("IN GAUGE line ",line_index," m ",i," at ",item[2]," size ",item[3]," kind ",item[4])
							break
			var camera:Vector3=g.cam.position
			var target:Vector3=t*Vector3(0,1.87,0.)
			var ray:Vector3=camera.lerp(target,.83)
			var keys:Dictionary={}
			for j in 7: keys[cell(camera.lerp(ray,j/6.))]=true
			for key in keys:
				for item in spatial.get(key,[]):
					if proximity.has(item[0]) or item[3].length()<1.4: continue
					if item[5].intersects_segment(camera,ray)==null: continue
					if body.intersects_segment(item[1]*camera,item[1]*ray)!=null:
						proximity[item[0]]=true
						if proximity.size()<18: print("SIGHTLINE line ",line_index," m ",i," at ",item[2]," size ",item[3]," kind ",item[4])
	print("Sampled ",samples," positions at 1 m spacing against ",tested," nearby static boxes. Occupied car envelope ",found.size(),". Solid objects on default cruise camera centre ray ",proximity.size(),".")
	quit(1 if found.size()>0 or proximity.size()>0 or tested<1000 else 0)

