shader_type spatial;
render_mode cull_disabled;
uniform vec3 car;
uniform vec3 axis;
varying vec3 p;
varying vec3 tint;
float hash(vec2 v){
	vec3 q=fract(v.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 uv){
	vec2 i=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	tint=COLOR.rgb;
}
void fragment(){
	float u=abs(UV.x);
	float t=UV.y;
	float detail=1.-smoothstep(34.,123.,length(VERTEX));
	float seam=abs(fract((t+1.5)/3.)-.5);
	float cut=(1.-smoothstep(.004,.012,seam))*detail;
	float rail=1.-smoothstep(.077,.121,abs(u-2.15));
	float middle=1.-smoothstep(.466,.495,u);
	float scuff=noise2(UV*vec2(79.43,1.648));
	float stains=noise2(UV*vec2(6.36,.512));
	float grit=hash(floor(UV*184.));
	float grate=step(.348,fract(t*6.06))*step(.085,u)*step(u,.366)*middle;
	float joint=1.-smoothstep(.011,.024,abs(u-.421));
	float pads=1.-smoothstep(.024,.05,length(vec2(u-.396,abs(fract(t)-.5)-.36)));
	vec3 metal=mix(tint,vec3(.133,.142,.153),.248+.16*stains);
	metal+=vec3(.17,.15,.119)*rail*scuff;
	metal+=vec3(.099,.054,.018)*smoothstep(.61,.879,stains)*(1.-rail);
	metal*=.683+.288*stains+.124*scuff+.149*detail*(grit-.5);
	metal*=1.-.789*cut;
	metal*=1.-.47*grate*detail;
	metal+=vec3(.127)*detail*(pads+.57*joint);
	vec3 offset=p-car;
	float along=dot(offset,axis);
	float contact=(1.-smoothstep(5.48,8.,abs(along)))*(1.-smoothstep(1.11,2.41,length(offset-axis*along)));
	ALBEDO=metal*(1.-.66*contact);
	AO=1.-.84*contact;
	METALLIC=.66+.265*rail;
	SPECULAR=.62;
	ROUGHNESS=.242+.203*stains+.083*scuff-.093*rail+.2*cut;
}
