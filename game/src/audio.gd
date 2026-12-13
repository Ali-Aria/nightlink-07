extends Node
const DIR:="res://assets/Nightlink07/"
var players:={}
var loops:=["crossing","induction","slip","regen"]

func _ready():
	for id in loops+["start","open","close","arrival","warn","board","alarm","pass","switch"]:
		var sound:=AudioStreamPlayer.new()
		var clip:AudioStreamWAV=load(DIR+id+".wav")
		if loops.has(id):
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=roundi(clip.get_length()*clip.mix_rate)
		sound.stream=clip
		sound.volume_db=-45.
		add_child(sound)
		players[id]=sound

func reset():
	for id in players:
		var p:AudioStreamPlayer=players[id]
		p.stop()
		p.stream_paused=false
		if loops.has(id):
			p.volume_db=-54
			p.play()

func cue(what:String):
	var p:AudioStreamPlayer=players[what]
	p.volume_db={"warn":-16.,"pass":-14.,"board":-19.,"alarm":-13.,"arrival":-7.}.get(what,-11.)
	p.play()

func _set_volume(id:String,level:float,speed:float,dt:float):
	var p:AudioStreamPlayer=players[id]
	p.pitch_scale=lerpf(p.pitch_scale,speed,1.-exp(-5.*dt))
	p.volume_db=lerpf(p.volume_db,linear_to_db(maxf(.001,level)),1.-exp(-7.*dt))

func update(d,dt,is_paused):
	for p in players.values():
		p.stream_paused=is_paused
	if is_paused: return
	var n:=clampf(d.v/24.,0,1.2)
	_set_volume("induction",.026+n*(.113 if d.power else .068),.54+1.79*n+(.13 if d.power else 0.),dt)
	_set_volume("slip",.034+.317*n*n,.71+.565*n,dt)
	_set_volume("regen",minf(1,n*3)*.28 if d.brake else 0.,.86+n*.35,dt)
	_set_volume("crossing",.234 if d.state=="idle" or d.section==4 else .17,1.,dt)

