extends Control

const Rail = preload("res://src/railway.gd")
const Drive = preload("res://src/drive.gd")
const PAPER = Color("f7f5ed")
const SILVER = Color("cdd2d2")
const GOLD = Color("ffd398")
const ALERT = Color("ff9177")
const GOOD = Color("b5dec5")
const RULE = Color("e9eae658")
const INK = Color("111418")
var g
var d: Drive
var f:=SystemFont.new()
var fn:=SystemFont.new()
var title:=SystemFont.new()
var shade:GradientTexture2D
var lower:GradientTexture2D
var corners:GradientTexture2D

func _gradient(colors:Array, vertical:=false):
	var tex:=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray(colors)
	var stops:=PackedFloat32Array()
	for i in colors.size(): stops.append(float(i)/(colors.size()-1))
	tex.gradient.offsets=stops
	tex.width=2 if vertical else 512
	tex.height=512 if vertical else 2
	tex.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	return tex

func setup(game):
	g=game
	f.font_names=PackedStringArray(["Noto Sans SC","Microsoft YaHei UI","Microsoft YaHei","DengXian","SimHei"])
	f.font_weight=440
	fn.font_names=PackedStringArray(["Bahnschrift","Segoe UI","Arial"])
	fn.font_weight=450
	title.font_names=PackedStringArray(["Noto Serif SC","STZhongsong","SimSun","Microsoft YaHei"])
	title.font_weight=520
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade=_gradient([Color("070a0fdd"),Color("090c11b8"),Color("0a0d1154"),Color("0d101300")])
	lower=_gradient([Color("06090d00"),Color("06090d08"),Color("06090d29"),Color("06090d6a"),Color("06090dab"),Color("07090dde")],true)
	corners=GradientTexture2D.new()
	corners.gradient=Gradient.new()
	corners.gradient.colors=PackedColorArray([Color("050607c4"),Color("07080b00")])
	corners.fill=GradientTexture2D.FILL_RADIAL
	corners.fill_from=Vector2(0,.97)
	corners.fill_to=Vector2(0,.01)
	corners.width=512
	corners.height=320

func _draw():
	d=g.d
	if g.paused:
		_guide()
		return
	if g.scenic: return
	if d.state=="idle":
		_intro()
	elif d.state=="done" and d.dwell>.9:
		_finish()
	else:
		var decision:=d.can_select() and not d.reverse
		var dock:=absf(d.station_delta())<158 and d.state=="run"
		draw_texture_rect(lower,Rect2(0,602,1600,298),false,Color(1,1,1,.83))
		draw_texture_rect(corners,Rect2(0,492,623,408),false)
		var h:=484. if decision or dock else 342.
		draw_texture_rect(corners,Rect2(906,900-h,-694,h),false)
		_dial()
		_journey(decision,dock)
		_alerts()

func _text(x:float,y:float,s:String,px:int=21,col:=PAPER,face:=0,align:=0):
	var family:Font=[f,fn,title][face]
	var width:=family.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var at:=Vector2(roundf(x-width*align*.5),roundf(y))
	draw_string(family,at+Vector2(0,1.6),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(.01,.014,.019,.6*col.a))
	draw_string(family,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
	return width

func _rule(x:float,y:float,x2:float,y2:float,col:=RULE,w:=1.):
	draw_line(Vector2(x,y),Vector2(x2,y2),col,w,true)

func _key(x:float,base:float,key:String,width:=34.,color:=PAPER):
	var rect:=Rect2(x,base-23,width,32)
	draw_rect(rect,Color("0a0c1080"))
	draw_rect(rect,Color(color,.72),false,1.15,true)
	_text(x+width*.5,base+.5,key,20,color,1,1)

func _intro():
	draw_texture_rect(shade,Rect2(0,0,972,900),false)
	draw_texture_rect(lower,Rect2(0,632,1600,268),false,Color(1,1,1,.72))
	_text(85,115,"N I G H T L I N K",20,PAPER,1)
	_rule(254,109,335,109,Color(GOLD,.72))
	_text(354,115,"07",21,GOLD,1)
	_text(79,307,"墙上的末班车",85,PAPER,2)
	_text(86,366,"T H E    L A S T    T R A I N    T O    T H E    S K Y",17,SILVER,1)
	_rule(86,436,124,436,GOLD,1.5)
	_text(87,491,"滨海磁浮    上行末班",23,PAPER)
	_text(87,536,"高架试车线   —   栖桥站   —   天际站",20,SILVER)
	_key(87,758,"W",43,GOLD)
	_text(151,760,"按住发车",26,PAPER)
	_text(87,827,"S  制动          Esc  驾驶指南          M  "+("开启声音" if g.muted else "静音"),18,SILVER)

func _alerts():
	var message:=""
	var color:=GOLD
	if d.protection or d.overspeed>0.:
		color=ALERT
		message="超速保护    正在制动" if d.protection else "超过限速    按 S 制动"
	elif d.advice_left>0 and d.state=="run": message=d.advice.replace("   /   ","    ")
	if message.is_empty(): return
	draw_texture_rect(lower,Rect2(0,0,1600,-174),false,Color(1.,1.,1.,.94))
	_text(800,64,message,23,color,0,1)
	if d.overspeed>0: _rule(680,81,680+240.*clampf(d.overspeed/1.85,0.,1.),81,ALERT,2.)

func _dial():
	var cap:=d.speed_limit()
	var hot:=d.speed()>cap+1 or d.protection
	var center:=Vector2(148,778)
	var radius:=99.
	var a:=deg_to_rad(-206)
	var span:=deg_to_rad(232)
	var speed:=d.speed()
	var limit_color:=ALERT if hot else GOLD
	draw_arc(center,radius,a,a+span,132,Color("ffffff57"),1.8,true)
	draw_arc(center,radius,a,a+span*clampf(speed/100.,0.,1.),124,ALERT if hot else PAPER,3.25,true)
	for i in 51:
		var dir:=Vector2.RIGHT.rotated(a+span*i*.02)
		var long_tick:=i%5==0
		var p:=center+dir*(radius-2)
		draw_line(p,p-dir*(9. if long_tick else 4.),PAPER if long_tick else Color("eeeee99f"),1.55 if long_tick else 1.,true)
		if i%10==0:
			var loc:=center+dir*74.
			_text(loc.x,loc.y+5,str(i*2),15,SILVER,1,1)
	var indicator:=Vector2.RIGHT.rotated(a+span*cap*.01)
	var tip:=center+indicator*(radius-8)
	var offset:=indicator.orthogonal()*4.7
	draw_colored_polygon([tip,tip+indicator*17.+offset,tip+indicator*17.-offset],limit_color)
	_text(center.x,793,str(roundi(speed)),72,ALERT if hot else PAPER,1,1)
	_text(center.x,819,"km/h",18,SILVER,1,1)
	var mode:="惰行"
	if d.state in ["load","done","close"]: mode="驻车"
	elif d.brake==2: mode="急停"
	elif d.brake==1: mode="制动"
	elif d.power: mode="微动" if Input.is_action_pressed("creep") else "牵引"
	elif d.v<.015: mode="驻车"
	_text(147,858,("退行" if d.reverse else "前进")+"   ·   "+mode,18,GOLD if d.reverse or d.brake>0 else PAPER,0,1)
	_text(279,755,"限速",18,SILVER)
	_text(340,757,str(cap),33,limit_color,1)
	var upcoming:=d.upcoming()
	if upcoming.x<210 and upcoming.x<d.station_delta():
		_rule(279,776,473,776)
		_text(279,811,"%d m 后"%ceili(upcoming.x),18,SILVER)
		_text(393,811,("降至 " if upcoming.y<cap else "限速 ")+"%d"%roundi(upcoming.y),19,GOLD if upcoming.y<cap else PAPER)
	elif d.section==Rail.WALL:
		_rule(279,776,386,776)
		_text(279,811,"坡角",18,SILVER)
		_text(340,813,"%d°"%roundi(rad_to_deg(asin(clampf(d.grade,-1.,1.)))),27,PAPER,1)

func _journey(decision:bool,dock:bool):
	var dest:="栖桥站"
	var remain:=d.station_delta()
	var label:="高架试车"
	var bypass:=d.backing_out or d.section==Rail.REFUGE or (d.boarded and d.section==0 and not d.can_select() and not d.selected)
	if d.boarded and d.section==0:
		dest="道岔锁闭点"
		remain=d.switch_delta()
		label="信号故障"
		if remain<0:
			dest="分流点"
			remain=d.rail.fork-d.s
			label="进路锁闭"
	if bypass:
		label="安全待避"
		dest="退回选线区"
		remain=(d.s+60.) if d.section==Rail.REFUGE else maxf(0,48.-d.switch_delta())
	elif d.path:
		dest="天际站"
		label="急坡线" if d.path==1 else "海湾线"
		if d.section!=Rail.WALL: remain=d.rail.lines[d.section].length-d.s+d.rail.summit
		else: label="垂直爬升" if d.s>d.rail.vertical else "上墙区间"
	if d.state in ["load","close","done"]: label="本站"
	var overshot:=remain< -d.zone()
	if overshot: label="越过停车区"
	elif remain<-.005: label="已过中心"
	if d.state in ["load","close","done"]: label="已停稳"
	var width:=441. if dock or decision else 393.
	var x:=1544.-width
	var y:=691. if decision else (714. if dock else 785.)
	var info:=ALERT if overshot else (GOLD if decision or bypass else SILVER)
	_text(x,y-41,label,18,info)
	_text(x,y,dest,30,PAPER)
	_text(1544,y-1,"m",21,SILVER,1,2)
	var display:="%.1f"%absf(remain) if absf(remain)<100 else str(roundi(absf(remain)))
	if d.state in ["load","done","close"]: display="%.2f"%absf(remain)
	_text(1514,y,display,45,ALERT if overshot else PAPER,1,2)
	_rule(x,y+22,1544.,y+22)
	if decision:
		_choice(x)
	elif dock:
		_docking(x,remain)
	else:
		_prompt(x,bypass)

func _prompt(x:float,bypass:bool):
	var hint:=""
	var col:=PAPER
	if d.state=="close": hint="正在关门，按住 W 离站"
	elif d.state=="done": hint="已到达终点，车门解锁"
	elif d.state=="load":
		if d.dwell>=Drive.LOAD_TIME:
			hint="六人已上车，"+("按住 W 离站" if d.launched else "松开再按 W 离站")
			col=GOOD
		else:
			hint="乘客正在上车"
			_rule(x,807,x+393.*clampf(d.dwell/Drive.LOAD_TIME,0,1),807,GOOD,2.)
	elif bypass:
		col=GOLD
		if d.reverse: hint="按住 W 退行，岔前自动换回前进挡"
		elif d.v>.08: hint="未选线或入岔过快，按 S 停车"
		else: hint="按 X 换向，再按 W 退回岔前"
	elif d.reverse:
		hint="W 退行，停稳后按 X 换回前进挡"
	elif d.section==Rail.MAIN and d.boarded:
		hint="驶入"+("急坡线" if d.selected==1 else "海湾线")
	elif d.section==Rail.WALL:
		if d.s>d.rail.vertical: hint="满速制动距离约 "+("18 米" if d.path==1 else "43 米")
		else: hint="W 持续牵引，松开将减速悬停"
	elif d.section in [1,2]:
		var next:=d.upcoming()
		var nd:float=(d.v*d.v-pow(next.y/3.6,2))/(2.*Drive.BRAKE)
		hint="距合流点  %d m"%roundi(d.rail.lines[d.section].length-d.s)
		if d.grade<-.065:
			hint="下坡仍会加速，按 S 控速"
			col=GOLD
		if next.y<d.speed_limit() and next.x<maxf(60.,nd+d.v*2.):
			hint="前方限速 %d km/h，按 S 减速"%int(next.y)
			col=GOLD
	elif d.s<194: hint="W 牵引      松开惰行      S 制动"
	elif d.s<501: hint="持续超速将触发保护制动"
	else: hint="在站台中心前后 3.2 米内停稳"
	_text(x,847,hint,20,col)

func _choice(x:float):
	var hot:=d.switch_delta()<110 and (d.speed()>45 or d.selected==0)
	for i in 2:
		var y:=750.+i*47
		var on:=d.selected==i+1
		var c:=GOLD if on else PAPER
		if on: _rule(x-13,y-23,x-13,y+9,GOLD,3.)
		_key(x,y,"A" if i==0 else "D",35,c)
		_text(x+54,y,"急坡线" if i==0 else "海湾线",22,c)
		_text(x+162,y,"短而陡" if i==0 else "长而平",18,SILVER)
		_text(1544,y,"35 – 63  km/h" if i==0 else "55 – 88  km/h",21,c,1,2)
	var msg:="按 A 或 D 选线" if not d.selected else ("已选急坡线" if d.selected==1 else "已选海湾线")
	if hot: msg="按 S 减速" if d.speed()>45 else "请立即选线"
	_text(x,852,msg+"，以 45 km/h 以下入岔",20,ALERT if hot else GOLD)

func _docking(x:float,dist:float):
	var zone:=d.zone()
	var radius:=maxf(13.,absf(dist)*1.16)
	var off:=dist*(-1. if d.reverse else 1.)
	var bd:=d.stopping_distance()
	var gap:=off-bd
	var cue:="橙点进入绿区时按住 S 制动"
	var col:=PAPER
	if absf(dist)<=zone and d.v<.2:
		cue="保持制动，确认停稳"
		col=GOOD
	elif absf(dist)<zone:
		cue="已进入停靠区，按住 S 停车"
		col=GOLD
	elif off<0:
		cue="按 S 停车，再按 X 换向" if d.v>.08 else "按 X 换向，再按 Shift + W 微动"
		col=ALERT
	elif absf(dist)<13. and d.v<2.46:
		cue="Shift + W 微动，进绿区按 S"
	elif gap<0. and d.v>2.:
		cue="制动偏晚，按空格急停"
		col=ALERT
	elif gap<maxf(1.4,d.v*.59) and d.v>1.8:
		cue="现在按住 S 制动" if d.brake==0 else "保持制动，观察落点"
		col=GOLD
	elif d.v<1.8: cue="按 W 接近停车点"
	var cx:=x+220.
	var scale_px:=214./radius
	var m:=maxf(6.,zone*scale_px)
	_rule(cx-214,771,cx+214,771,SILVER,1.5)
	for i in range(-10,11):
		var dx:=cx+i*21.4
		_rule(dx,767,dx,775,RULE)
	draw_rect(Rect2(cx-m,757,2*m,28),Color("76c1977a"))
	for j in [-1,0,1]: _rule(cx+j*m,757,cx+j*m,785,GOOD,1.6)
	var pos:=clampf(cx-dist*scale_px,cx-214,cx+214)
	var pred:=clampf(pos+bd*scale_px*(-1 if d.reverse else 1),cx-214,cx+214)
	_rule(pos,771,pred,771,GOLD,2.)
	_rule(pos,757,pos,785,PAPER,4.)
	draw_circle(Vector2(pred,771),6,Color("ffb051"),true,-1,true)
	_text(x,811,"制动距离 %.1f m"%bd,17,GOLD)
	_text(1544,811,"容差 ±%s m"%("1.65" if d.boarded else "3.2"),17,GOOD,0,2)
	_text(x,853,cue,22,col)

func _guide():
	draw_rect(Rect2(0,0,1600,900),Color("090b0fa5"))
	draw_texture_rect(shade,Rect2(0,0,1419,900),false)
	_text(110,99,"N I G H T L I N K     0 7",19,GOLD,1)
	_text(108,189,"驾驶指南",54,PAPER,2)
	_text(874,184,"已暂停",19,SILVER,0,2)
	_rule(110,230,874,230)
	var actions:=["W   /   S","SPACE","SHIFT + W","A   /   D","X","C   /   F2","M","R"]
	var labels:=["牵引加速、常用制动，松开惰行","紧急制动","微动至 4.5 km/h，便于对位","预选急坡线、海湾线。入岔限速 45 km/h","停稳后换向，W 退行，S 停车","按住侧看、切换无界面模式","切换声音","从头重开"]
	for i in 8:
		var yy:=287.+i*52
		_text(112,yy,actions[i],22,GOLD,1)
		_text(323,yy,labels[i],22)
	_rule(110,694,874,694)
	_text(112,747,"白线是车位。橙点进入绿色范围时，按住 S 停车。",21,SILVER)
	_key(112,827,"ESC",57)
	_text(191,828,"继续行车",22)

func _finish():
	var total:=roundi(d.clock)
	var err:=absf(d.station_delta())
	var t:=smoothstep(.9,1.48,d.dwell)
	draw_set_transform(Vector2(527*(1.-t),0))
	draw_texture_rect(shade,Rect2(925,0,-675,900),false)
	_text(1101,227,"N I G H T L I N K      0 7",19,GOLD,1)
	_text(1097,319,"末班车已到站",53,PAPER,2)
	_text(1101,373,"栖桥站    —    天际站      ·      六位乘客",21,SILVER)
	_rule(1102,408,1516,408)
	var keys:=["所选路线","行车用时","终站偏差","超速保护 / 越站 / 待避"]
	var vals:=["急坡线" if d.path==1 else "海湾线","%02d : %02d"%[total/60,total%60],"%.2f m"%err,"%d / %d / %d"%[d.incidents,d.missed,d.sidings]]
	for i in 4:
		var y:=459.+i*48
		_text(1102,y,keys[i],20,SILVER)
		_text(1516,y,vals[i],23,GOLD if i==2 else PAPER,0 if not i else 1,2)
	_rule(1102,638,1516,638)
	_key(1102,702,"R",38,GOLD)
	_text(1158,703,"再开一班",22)
	draw_set_transform(Vector2.ZERO)

