# Isolated boundary checks. These do not contribute any completion times.
extends SceneTree
const Rail=preload("res://src/railway.gd")
const Drive=preload("res://src/drive.gd")
const DT=1./60.
var rail:=Rail.new()
var fails:=0
func verify(ok:bool, label:String):
	if not ok:
		fails+=1
		print("FAIL ",label)
	else: print("OK   ",label)

func repeat_input(d,frames:int,w:=false,s:=false,e:=false,slow:=false):
	for step in frames: d.tick(DT,w,s,e,slow)

func _init():
	var d=Drive.new(rail)
	repeat_input(d,360)
	verify(d.state=="idle" and d.clock==0 and d.s==0,"No motion before traction")
	repeat_input(d,240,true,false,false,true)
	verify(is_equal_approx(d.speed(),4.5),"Creep speed ceiling")
	d.change_direction()
	verify(not d.reverse,"Reverser blocked while moving")
	repeat_input(d,25,false,true)
	d.change_direction()
	var start=d.s
	repeat_input(d,42,true)
	verify(d.s<start and d.reverse,"Reverse runs only under traction")
	for terminal in [false,true]:
		var station=rail.summit if terminal else rail.pier
		var zone=d.LAST_ZONE if terminal else d.FIRST_ZONE
		for side in [-1,1]:
			for inside in [true,false]:
				var stop=Drive.new(rail)
				stop.state="run"
				stop.boarded=terminal
				stop.path=1 if terminal else 0
				stop.section=4 if terminal else 0
				stop.s=station+side*(zone+(-.01 if inside else .01))
				repeat_input(stop,90,false,true)
				var check=stop.state==("done" if terminal else "load") and stop.doors>.98
				var keep=stop.state=="run" and stop.doors==0
				verify(check if inside else keep,"%.2f m bound / side %d / inside %s" % [zone,side,inside])
		var fly=Drive.new(rail)
		fly.state="run"
		fly.boarded=terminal
		fly.path=1 if terminal else 0
		fly.section=4 if terminal else 0
		fly.s=station-zone
		fly.v=8.5
		repeat_input(fly,105)
		verify(fly.missed==1 and fly.state=="run" and fly.doors==0,"Pass-through rejected at "+str(station))
	for entry in [[1,42.,1],[2,42.,2],[0,38.,3],[2,47.,3]]:
		var p=Drive.new(rail)
		p.s=rail.fork-12.09
		p.state="run"
		p.boarded=true
		p.v=entry[1]/3.6
		if entry[0]: p.choose(entry[0])
		repeat_input(p,7)
		p.choose(2 if entry[0]!=2 else 1)
		repeat_input(p,80)
		verify(p.section==entry[2],"Switch %d at %.1f km/h -> %d, late changes locked" % entry)
	for choose in [1,2]:
		var branch=rail.lines[choose]
		verify(branch.pos(0).distance_to(rail.lines[0].pos(rail.fork))<.001,"Branch start connected "+str(choose))
		verify(branch.pos(branch.length).distance_to(rail.lines[4].pos(0))<.001,"Merge connected "+str(choose))
	var curve=rail.lines[4]
	var peak=0.
	var prev=curve.axis(rail.arc)
	for i in 1500:
		var next=curve.axis(rail.arc+i*.1)
		peak=maxf(peak,rad_to_deg(prev.get_rotation_quaternion().angle_to(next.get_rotation_quaternion())))
		prev=next
	verify(peak<.15 and curve.axis(rail.summit).z.dot(Vector3.DOWN)>.9999,"Wall tangent and rotation, max deg per 0.1 m = %.4f"%peak)
	print("Boundary checks complete, failures=",fails)
	quit(1 if fails else 0)
