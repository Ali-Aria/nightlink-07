shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
varying vec3 coord;
varying vec3 axis;
varying vec3 tint;
varying flat vec3 size;
uniform bool pavement = false;
float hash(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float n(vec2 p){
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1.,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(NORMAL);
	size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	coord=VERTEX*size;
	tint=COLOR.rgb;
}
void fragment(){
	vec2 plane=axis.y>.5?coord.xz:(axis.x>.5?coord.zy:coord.xy);
	vec2 wh=axis.y>.5?size.xz:(axis.x>.5?size.zy:size.xy);
	vec2 uv=plane+.5*wh;
	float dist=length(VERTEX);
	float detail=1.-smoothstep(52.,150.,dist);
	float grain=hash(floor(uv*157.));
	float rough=n(uv*31.7);
	float streak=n(uv*vec2(18.24,1.45))*.46+n(uv*vec2(3.12,.42))*.54;
	float ao=min(.5*wh.x-abs(plane.x),.5*wh.y-abs(plane.y));
	float edge=1.-smoothstep(.001,.017,ao);
	float v=hash(floor(world.xz*.05))*.05;
	vec2 tile=pavement?vec2(.646,.996):vec2(2.23,1.27);
	vec2 line=min(fract(uv/tile),1.-fract(uv/tile))*tile;
	float panels=float(pavement||(size.y>6.&&size.x>1.));
	float groove=(1.-smoothstep(.003,.014,min(line.x,line.y)))*detail*panels;
	float variance=hash(floor(uv/tile));
	vec3 metal=tint*(.723+.32*streak+.079*variance+.26*(rough-.5)*detail+.16*(grain-.5)*detail);
	metal+=vec3(.049,.054,.059)*edge*detail;
	metal*=1.-groove*.677;
	float metallic=(pavement?.183:.475)*(1.-.76*panels);
	ALBEDO=metal;
	METALLIC=metallic;
	ROUGHNESS=clamp(.254+.188*rough+.21*(1.-streak)+.073*panels-.135*edge+.118*(grain-.5),.22,.9);
	SPECULAR=.51;
}
