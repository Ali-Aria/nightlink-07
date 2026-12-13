extends RefCounted

# Distances are always metres along the sampled centreline, including the turnout.
const MAIN = 0
const SHORT = 1
const LONG = 2
const REFUGE = 3
const WALL = 4
const RADIUS = 93.0
const LOCK = 12.0

class Track:
	var pts := PackedVector3Array()
	var lengths := PackedFloat32Array()
	var length := 0.0
	func _init(p: Vector3):
		pts.append(p)
		lengths.append(0.0)
	func add(p: Vector3):
		length += p.distance_to(pts[-1])
		pts.append(p)
		lengths.append(length)
		return length
	func bez(a: Vector3, b: Vector3, c: Vector3):
		var begin := pts[-1]
		var count := ceili((begin.distance_to(a) + a.distance_to(b) + b.distance_to(c)) * 1.5)
		for i in range(1, count+1):
			add(begin.bezier_interpolate(a,b,c,float(i)/count))
		return length
	func pos(s: float) -> Vector3:
		if s <= 0:
			return pts[0] + (pts[1]-pts[0]).normalized()*s
		if s >= length:
			return pts[-1] + (pts[-1]-pts[-2]).normalized()*(s-length)
		var i := clampi(lengths.bsearch(s), 1, lengths.size()-1)
		return pts[i-1].lerp(pts[i], inverse_lerp(lengths[i-1],lengths[i],s))
	func axis(s: float) -> Basis:
		var f := (pos(s+1)-pos(s-1)).normalized()
		var x := f.cross(Vector3.UP).normalized() if f.y < 0.99995 else Vector3.RIGHT
		var bend := (pos(s+12) + pos(s-12) - 2*pos(s)).dot(x)
		var bank := clampf(bend*0.085,-0.115,0.115)
		return Basis(x, x.cross(f), -f).rotated(f,bank)
	func frame(s: float) -> Transform3D:
		return Transform3D(axis(s),pos(s))

var lines: Array[Track] = []
var pier: float
var fork: float
var arc: float
var vertical: float
var summit: float
var limits: Array
var grade_start: float
var long_turn: float
var bridge: float

func _init():
	var main := Track.new(Vector3(0,57,0))
	main.bez(Vector3(0,57,-128),Vector3(105,54,-162),Vector3(105,54,-275))
	main.bez(Vector3(105,54,-376),Vector3(-52,61,-436),Vector3(-52,61,-540))
	main.bez(Vector3(-52,61,-654),Vector3(0,64,-656),Vector3(0,64,-742))
	pier = main.add(Vector3(0,64,-817))
	main.add(Vector3(0,64,-886))
	main.bez(Vector3(0,64,-1038),Vector3(-147,53,-1028),Vector3(-147,53,-1135))
	main.bez(Vector3(-147,53,-1264),Vector3(0,64,-1234),Vector3(0,64,-1360))
	fork = main.add(Vector3(0,64,-1410))
	var a := Track.new(main.pts[-1])
	a.bez(Vector3(0,64,-1480),Vector3(-168,69,-1516),Vector3(-168,82,-1610))
	grade_start = a.length
	a.bez(Vector3(-168,95,-1704),Vector3(-58,206,-1740),Vector3(-58,206,-1830))
	a.bez(Vector3(-58,206,-1918),Vector3(-198,144,-1956),Vector3(-198,144,-2042))
	a.bez(Vector3(-198,144,-2164),Vector3(0,144,-2180),Vector3(0,144,-2290))
	var b := Track.new(main.pts[-1])
	b.bez(Vector3(0,64,-1515),Vector3(194,71,-1560),Vector3(316,77,-1560))
	b.bez(Vector3(461,84,-1560),Vector3(521,89,-1440),Vector3(645,92,-1440))
	long_turn = b.length
	b.bez(Vector3(862,97,-1440),Vector3(878,111,-1790),Vector3(653,116,-1790))
	bridge = b.length
	b.bez(Vector3(376,122,-1790),Vector3(405,131,-2080),Vector3(220,136,-2080))
	b.bez(Vector3(90,139.5,-2080),Vector3(0,144,-2170),Vector3(0,144,-2290))
	var refuge := Track.new(main.pts[-1])
	refuge.add(Vector3(0,64,-1580))
	var wall := Track.new(a.pts[-1])
	arc = wall.add(Vector3(0,144,-2490))
	for i in range(1,321):
		var angle := PI*0.5*i/320
		wall.add(Vector3(0,144+RADIUS*(1-cos(angle)),-2490-RADIUS*sin(angle)))
	vertical = wall.length
	summit = wall.add(Vector3(0,463,-2490-RADIUS))
	wall.add(Vector3(0,551,-2490-RADIUS))
	lines = [main,a,b,refuge,wall]
	# Segment speed boards. Their positions also drive the signs and the preview.
	limits = [
		[[0,62],[235,43],[507,70],[pier-109,32],[pier+12,72],[pier+249,51],[fork-240,68],[fork-92,45]],
		[[0,57],[grade_start-15,39],[grade_start+164,58],[grade_start+276,35],[a.length-270,63]],
		[[0,83],[328,66],[long_turn-59,82],[long_turn+168,55],[bridge-25,88],[bridge+320,62],[b.length-260,80]],
		[[0,32]], [[0,64],[arc-62,46],[vertical+16,38]]
	]

func speed_list(section: int, path: int) -> Array:
	if section == WALL and path == LONG:
		return [[0,78],[arc-62,54],[vertical+16,59]]
	return limits[section]

func limit(section: int, s: float, path: int) -> int:
	var value: int = speed_list(section,path)[0][1]
	for board in speed_list(section,path):
		if s < board[0]: break
		value = board[1]
	return value

func upcoming(section: int, s: float, path: int) -> Vector2:
	for board in speed_list(section,path):
		if s < board[0]:
			return Vector2(board[0]-s,board[1])
	if section == SHORT or section == LONG:
		return Vector2(lines[section].length-s,limit(WALL,0,path))
	return Vector2(INF,0)

