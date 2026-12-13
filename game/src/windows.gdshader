shader_type spatial;
uniform float twilight=0.;
varying vec3 world;
varying vec3 dir;
varying vec3 coord;
varying vec3 tint;
varying flat float key;
varying flat vec3 extent;
float hash(vec2 p){
	vec3 b=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	b+=dot(b,b.yzx+33.33);
	return fract((b.x+b.y)*b.z);
}
float band(float p,float edge,float pixel){
	return smoothstep(edge-pixel*.55,edge+pixel*.55,p);
}
float stripe(float p,float pos,float width,float pixel){
	return 1.-band(abs(p-pos),width,pixel);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	dir=normalize(mat3(MODEL_MATRIX)*NORMAL);
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	coord=VERTEX*extent;
	tint=COLOR.rgb;
	key=hash(floor(MODEL_MATRIX[3].xz)+vec2(3.7,1.91));
}
// Trace a finite room behind the glazing, including its ceiling lighting and blinds.
vec3 room(vec2 pane,vec2 id,vec2 pix,vec3 ray,vec2 span,float level,float floor_id,float on,vec3 lamp,float blind){
	float part=3.+floor(2.99*floor_id);
	vec2 size=vec2(span.x*part,span.y);
	vec2 uv=vec2((mod(id.x,part)+pane.x)/part,pane.y);
	vec3 v=ray/vec3(size,4.85);
	vec3 q=vec3(uv,.0);
	vec3 len=(step(vec3(0.),v)-q)/mix(vec3(.00001),v,step(vec3(.00001),abs(v)));
	float hit=min(min(len.x,len.y),len.z);
	vec3 p=clamp(q+hit*v,vec3(.0),vec3(1.));
	float aa=max(pix.x*.38,pix.y*.57);
	float side=step(len.x,hit);
	float sky=step(len.y,hit)*step(.5,p.y);
	float floorplane=step(len.y,hit)*(1.-sky);
	vec2 wall=vec2(mix(p.x,p.z,side),p.y);
	float edge=min(min(wall.x,1.-wall.x),min(wall.y,1.-wall.y));
	float detail=hash(floor(vec2(wall.x*9.,wall.y*4.))+floor_id*177.);
	float ao=.53+.47*smoothstep(0.,.18,edge);
	float trim=stripe(wall.x,.68,.074,aa)*step(wall.y,.71);
	float shelf=step(wall.y,.442)*step(wall.x,.49);
	float base=(.23+.236*wall.y)*ao*(1.-.55*trim)*(1.-.58*shelf)*(.93+.07*detail);
	base*=1.-.39*side;
	base=mix(base,.195,sky);
	base=mix(base,.048,floorplane);
	vec2 tiles=fract(p.xz*vec2(4.,3.));
	float spot=stripe(tiles.x,.5,.365,aa*3.)*stripe(tiles.y,.497,.088,aa*3.);
	base+=sky*spot*(2.26+level*1.29);
	base+=.31*sky*exp(-abs(tiles.y-.5)*5.);
	// Office silhouettes on a second, shallower plane give independent parallax.
	vec2 desk=uv+v.xy*.348/max(.001,v.z);
	vec2 line=fract(desk*vec2(3.,1.));
	float ledge=stripe(desk.y,.242,.015,aa);
	float monitor=stripe(line.x,.5,.174,aa*2.)*stripe(desk.y,.345,.061,aa);
	float chair=stripe(line.x,.156,.072,aa*2.)*step(desk.y,.338);
	float in_front=step(.348,p.z);
	base*=1.-.865*clamp(ledge+monitor+chair,0.,1.)*in_front;
	base*=1.-.49*step(desk.y,.192)*in_front;
	float venetian=band(pane.y,1.08-.9*pow(blind,2.36),pix.y);
	float slats=.063*stripe(fract(pane.y*27.),.5,.36,pix.y*27.);
	base=mix(base,.09+.079*floor_id+slats,venetian);
	return lamp*on*base*(.32+.83*level);
}
void fragment(){
	float seed=key;
	float d=length(VERTEX);
	float close=1.-smoothstep(96.,272.,d);
	bool facade=extent.y>510.;
	bool office=seed>.43||facade;
	float width=facade?1.675:(office?1.59+floor(seed*8.)*.069:2.86+seed);
	float story=facade?3.75:(office?3.786+seed*.421:3.12+seed*.67);
	vec2 dims=vec2(width,story);
	vec2 grid=vec2(abs(dir.x)>.5?coord.z:coord.x,world.y)/dims;
	vec2 id=floor(grid);
	vec2 uv=fract(grid);
	vec2 pix=clamp(fwidth(grid),vec2(.001),vec2(.446));
	vec2 dist=abs(uv-.5);
	float order=hash(id+seed*143.);
	float level=hash(vec2(id.y,seed*97.));
	float zone=hash(vec2(floor(id.x*(office?.18:.534)),id.y)+seed*53.);
	float blind=hash(id+seed*7.18);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	float side=abs(dir.x)>.5?eye.z:eye.x;
	float up=smoothstep(4.,91.,world.y);
	float wx=office?.478:.276+seed*.222;
	float wy=office?.381:.301;
	float win=(1.-band(dist.x,wx,pix.x))*(1.-band(dist.y,wy,pix.y));
	float mullion=max(band(dist.x,wx-.012,pix.x),band(dist.y,wy-.016,pix.y));
	if(!office && seed>.12)win*=step(.096,fract((id.x+.5)/7.));
	float height=coord.y/extent.y+.5;
	float normal_graze=1.-clamp(dot(dir,eye),0.,1.);
	vec3 reflected=reflect(-eye,dir);
	reflected.y+=.013*(order-.5);
	float az=atan(reflected.x,reflected.z);
	float horiz=reflected.y;
	float sky=0.;
	float reflection=0.;
	for(int i=0;i<3;i++){
		float k=float(i);
		float f=az*(5.37+7.41*k)+k*7.46;
		float b=hash(vec2(floor(f),k+seed*2.));
		float y=.47*b*b+.073*k-.129-world.y*.00072;
		float border=1.-smoothstep(.0,.007,horiz-y);
		sky=max(sky,border);
		reflection+=border*(.018+.116*b)*step(.875,hash(vec2(floor(f*13.),floor(horiz*97.+b*6.))));
	}
	vec3 haze=mix(vec3(1.124,.612,.396),vec3(.127,.283,.424),smoothstep(.0,.39,horiz));
	haze=mix(haze,vec3(.034,.07,.14),twilight);
	haze*=.52+.42*max(.0,-reflected.z);
	vec3 skyline=mix(haze,vec3(.029,.046,.071),sky)+vec3(1.,.69,.414)*reflection;
	float glint=pow(max(0.,dot(reflected,normalize(vec3(-.083,.118-.188*twilight,-1.)))),137.);
	skyline+=vec3(3.66,1.238,.51)*glint*(1.-sky)*(1.-twilight);
	float faceval=hash(floor(grid*vec2(.5,.333)));
	vec3 cladding=office?vec3(.056,.073,.081):vec3(.283,.254,.216);
	cladding+=tint*.395;
	cladding*=.71+faceval*.225;
	cladding*=.59+.41*smoothstep(.0,.145,uv.y);
	float joint=band(dist.x,.488,pix.x);
	float seam=band(dist.y,.488,pix.y);
	cladding*=1.-.418*max(joint,seam);
	if(office){
		cladding*=.49+.51*band(dist.y,.412,pix.y);
		cladding+=stripe(uv.y,.045,.012,pix.y)*vec3(.142,.135,.111);
		if(seed>.81)cladding+=stripe(uv.y,.12,.041,pix.y)*vec3(.083,.072,.057);
	}else{
		cladding*=1.-.37*stripe(uv.y,.846,.047,pix.y);
		cladding+=vec3(.079)*stripe(uv.y,.162,.026,pix.y);
	}
	float transom=stripe(uv.y,.691,.007,pix.y)*float(office);
	if(!office||seed>.76)transom=max(transom,stripe(uv.x,.576,.012,pix.x));
	float detail=max(mullion,transom);
	vec3 glass=vec3(.011,.03,.047)*(.574+.72*zone)+tint*.12;
	vec3 lamp=mix(vec3(.578,.8,1.),vec3(1.16,.676,.312),smoothstep(.13,.481,zone*.614+level*.386));
	lamp=mix(lamp,vec3(1.11,.423,.139),.689*step(.821,level));
	lamp=mix(lamp,vec3(.649,.85,1.),.73*step(.742,hash(vec2(seed,id.y))));
	float on=smoothstep(.462-.052*twilight,.586-.018*twilight,zone*.45+order*.225+level*.325);
	vec3 interior=lamp*on*(.066+.22*level)*(.614+.386*uv.y);
	if(close>.0&&win>.01){
		vec3 ray=vec3(-side,-eye.y,max(.013,dot(eye,dir)));
		interior=mix(interior,room(uv,id,pix,ray,dims,level,hash(vec2(seed,id.y)),on,lamp,blind),close);
	}
	float gloss=.152+.548*normal_graze*normal_graze;
	vec3 emit=interior*(1.107+.901*twilight)*(1.-.65*normal_graze);
	emit+=skyline*(.77+.32*blind)*gloss;
	emit*=1.-.947*detail;
	float far=1.-smoothstep(351.,1170.,d);
	float area=mix(office?.696:.397,win,far);
	vec3 material=mix(cladding,glass,area);
	float floor_ao=.546+.454*smoothstep(.0,.291,height);
	if(abs(dir.y)>.5){
		material=vec3(.105,.118,.124)*(.49+.51*step(.034,fract(coord.x*.28)));
		area=0.;
	}
	ALBEDO=material*floor_ao*mix(.5,1.,smoothstep(1.,9.,world.y));
	EMISSION=emit*area*(.56+.44*up)*(.68+.32*far);
	METALLIC=.157+.53*area;
	SPECULAR=.47;
	ROUGHNESS=mix(.727,.16+.076*order,area);
}
