extends RefCounted

const Rail = preload("res://src/railway.gd")
const BRAKE = 3.15
const A_LIMIT = 45.0
const FIRST_ZONE = 3.2
const LAST_ZONE = 1.65
const STEADY = 0.55
const OPEN_TIME = 0.92
const LOAD_TIME = 3.8
const CLOSE_TIME = 1.08
signal cue(what: String)

var rail: Rail
var section := Rail.MAIN
var s := 0.0
var v := 0.0  # Magnitude. Reverser can only be moved while stationary.
var reverse := false
var started := false
var clock := 0.0
var selected := 0
var path := 0
var boarded := false
var state := "idle"
var stopping := 0.0
var doors := 0.0
var dwell := 0.0
var overspeed := 0.0
var protection := false
var brake := 0
var power := false
var incidents := 0
var sidings := 0
var missed := 0
var last_miss := false
var first_error := 0.0
var advice := ""
var advice_left := 0.0
var launched := false
var grade := 0.0
var announced := false
var last_board := 0
var next_whoosh := 36.0
var backing_out := false

func _init(r: Rail):
	rail = r

func say(line: String, sec := 2.8):
	advice = line
	advice_left = sec

func speed_limit() -> int:
	if reverse: return 31 if backing_out else 12
	return rail.limit(section,s,path)

func zone() -> float:
	return FIRST_ZONE if not boarded else LAST_ZONE

func station_delta() -> float:
	if section == Rail.MAIN and not boarded: return rail.pier - s
	if section == Rail.WALL: return rail.summit - s
	return INF

func switch_delta() -> float:
	return rail.fork-Rail.LOCK-s

func can_select() -> bool:
	return boarded and section == Rail.MAIN and switch_delta() >= 0.0

func speed() -> float:
	return v*3.6

func stopping_distance() -> float:
	return v*v/(2*BRAKE)

func upcoming() -> Vector2:
	if reverse or section == Rail.REFUGE: return Vector2(INF,0)
	return rail.upcoming(section,s,path)

func frame(offset := 0.0) -> Transform3D:
	var loc := s + offset
	if loc < 0.0 and section != Rail.MAIN:
		var prev := path if section == Rail.WALL else Rail.MAIN
		return rail.lines[prev].frame(rail.lines[prev].length+loc)
	if loc > rail.lines[section].length and section != Rail.WALL and section != Rail.REFUGE:
		var after := Rail.WALL if section != Rail.MAIN else (selected if selected else Rail.REFUGE)
		return rail.lines[after].frame(loc-rail.lines[section].length)
	return rail.lines[section].frame(loc)

func choose(which: int):
	if can_select():
		if selected != which:
			selected = which
			cue.emit("switch")
			say("已选左侧急坡线   /   锁闭前可改选" if which==1 else "已选右侧海湾线   /   锁闭前可改选",1.65)
	elif section == Rail.REFUGE:
		say("请先停车，按 X 换向退回岔前")
	elif boarded and path==0 and not reverse:
		say("已越过锁闭点，停车后按 X 退回")
	elif started and not boarded: say("请先在栖桥站接客")

func change_direction():
	if state != "run": return
	if v>0.08:
		say("换向前，请先制动至 0 km/h")
		return
	v=0.0
	reverse = not reverse
	if section==Rail.REFUGE or (boarded and section==Rail.MAIN and switch_delta()<0):
		backing_out = true
	if not reverse and section!=Rail.REFUGE and switch_delta()>=0: backing_out=false
	cue.emit("switch")
	say("倒车挡   /   按 W 退行，S 制动" if reverse else "前进挡   /   按 W 牵引",1.6)

func tick(dt: float, throttle: bool, service: bool, emergency: bool, creep: bool):
	advice_left = maxf(0,advice_left-dt)
	if state=="idle":
		if not throttle: return
		state="run"
		started=true
		cue.emit("start")
	if state!="done": clock+=dt
	if state=="load" or state=="done":
		dwell+=dt
		doors=smoothstep(0.0,OPEN_TIME,dwell)
		if state=="load":
			if not throttle: launched = true
			if dwell>=LOAD_TIME and throttle and launched:
				state="close"
				dwell=0
				cue.emit("close")
		return
	if state=="close":
		dwell+=dt
		doors=1.0-smoothstep(0.1,CLOSE_TIME,dwell)
		if dwell>=CLOSE_TIME:
			dwell=0
			state="run"
			boarded=true
			doors=0
			cue.emit("alarm")
		return
	var cap: float=speed_limit()
	if speed()>cap+1.0 and not protection:
		if overspeed==0: cue.emit("warn")
		overspeed+=dt
		if overspeed>=1.85 or speed()>cap+14:
			protection=true
			incidents+=1
			cue.emit("alarm")
	else:
		overspeed=0.0
	if protection and speed()<=cap-8: protection=false
	grade = -frame().basis.z.y
	brake=2 if emergency or protection else (1 if service else 0)
	power=throttle and brake==0
	var old_v:=v
	if brake>0:
		v=move_toward(v,0,dt*(BRAKE if brake==1 else 5.5))
	elif power:
		var force:=2.45 - minf(v*0.026,0.7) - grade*1.22
		if reverse: force=1.65
		if creep:
			v=move_toward(v,1.25,dt*(BRAKE if v>1.25 else 1.14))
		else:
			if absf(station_delta())<16 and v<2.2: force*=0.55
			v=minf(29.0, v+dt*force)
	else:
		# Regenerative hold prevents rolling back on the wall.
		var friction:=0.13+v*0.005+grade*(0.75 if grade>0 else 1.65)
		if v>0.02: v=clampf(v-friction*dt,0,29.0)
		else: v=0
	s += (v+old_v)*0.5*dt*(-1 if reverse else 1)
	_transition()
	if speed()>40 and s>=next_whoosh:
		next_whoosh=s+53
		cue.emit("pass")
	if last_board!=speed_limit():
		if last_board>0 and not reverse: cue.emit("board")
		last_board=speed_limit()
	var d:=station_delta()
	if d< -zone() and not last_miss:
		missed+=1
		last_miss=true
		advice_left=0
		cue.emit("alarm")
	if d>zone(): last_miss=false
	if absf(d)<=zone() and v<0.18 and not power:
		v=0
		stopping+=dt
		if stopping>=STEADY:
			state="done" if boarded else "load"
			if not boarded: first_error=-d
			reverse=false
			overspeed=0
			protection=false
			last_miss=false
			advice_left=0
			dwell=0
			cue.emit("arrival" if boarded else "open")
	else:
		stopping=0

func _transition():
	if section==Rail.MAIN:
		if not boarded and s>rail.pier+75: _buffer(rail.pier+75)
		if not boarded and s<0: _buffer(0)
		if boarded and s<rail.pier+0.1 and reverse: _buffer(rail.pier+0.1)
		if backing_out and reverse and switch_delta()>=48:
			_buffer(rail.fork-Rail.LOCK-48)
			reverse=false
			backing_out=false
			say("已退回道岔前，按 A 或 D 重新选路")
			cue.emit("switch")
		if boarded and switch_delta()<0 and not announced and not reverse:
			announced=true
			if speed()>A_LIMIT+0.01 or not selected:
				selected=0
				cue.emit("alarm")
			else:
				cue.emit("switch")
		if switch_delta()>=0: announced=false
		if s>=rail.fork:
			s-=rail.fork
			if selected:
				path=selected
				section=path
			else:
				section=Rail.REFUGE
				sidings+=1
			backing_out=false
			advice_left=0
			next_whoosh=29
	elif section==Rail.REFUGE:
		if s>143: _buffer(143)
		if s<=0 and reverse:
			s+=rail.fork
			section=Rail.MAIN
			backing_out=true
			announced=false
	elif section==Rail.SHORT or section==Rail.LONG:
		if s<0: _buffer(0)
		if s>=rail.lines[section].length:
			s-=rail.lines[section].length
			section=Rail.WALL
			cue.emit("start")
			next_whoosh=31
	elif section==Rail.WALL:
		if s<0: _buffer(0)
		if s>rail.summit+56: _buffer(rail.summit+56)

func _buffer(boundary: float):
	s=boundary
	v=0
	power=false
	protection=false
	overspeed=0

