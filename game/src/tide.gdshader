shader_type spatial;
render_mode cull_disabled;
varying vec3 w;
uniform float twilight=0.;
uniform sampler2D shore : filter_nearest, repeat_disable;
float hash(vec2 p){
	vec3 b=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	b+=dot(b,b.yzx+33.33);
	return fract((b.x+b.y)*b.z);
}
float n(vec2 p){
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1.,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=w.xz;
	vec3 ray=normalize(w-CAMERA_POSITION_WORLD);
	float dist=length(w-CAMERA_POSITION_WORLD);
	float detail=1.-smoothstep(150.,570.,dist);
	vec2 wind=vec2(TIME*.182,TIME*.477);
	float ripples=n(uv*vec2(1.4,6.1)+wind)*.6+n(uv*vec2(2.8,11.)-wind*1.4)*.4;
	float swell=n(uv*vec2(.18,.716)-wind*.38);
	float wave=n(uv*vec2(.416,1.81)+wind*.7);
	vec3 world_n=normalize(vec3(.074*(wave-.5)+.048*(swell-.5), 1., (ripples-.5)*.131*detail+.068*(swell-.5)+.117*(wave-.5)));
	NORMAL=mat3(VIEW_MATRIX)*world_n;
	vec3 ref=reflect(ray,world_n);
	vec3 sun=normalize(vec3(-.083,.118-.188*twilight,-1.));
	float bright=pow(max(.0,dot(ref,sun)),1050.);
	float warm=pow(max(.0,dot(normalize(ref.xz),sun.xz)),38.);
	// Traverse a compact height field of the generated shoreline in the reflected direction.
	float hit=0.;
	float shade=0.;
	float reach=1.1;
	vec3 q=w;
	for(int i=0;i<31;i++){
		q=w+ref*reach;
		vec2 at=(q.xz+vec2(1750.,3400.))/4096.;
		float top=textureLod(shore,at,0.).r;
		if(top>max(.1,q.y)){
			hit=1.;
			shade=clamp(q.y/top,.0,1.);
			break;
		}
		reach+=3.7+reach*.098;
	}
	float fade=1.-smoothstep(232.,515.,reach);
	float glancing=pow(1.-clamp(-ray.y,0.,1.),3.);
	vec3 tint=mix(vec3(.008,.038,.049),vec3(.011,.021,.037),twilight);
	vec3 sky=mix(vec3(.24,.293,.327),vec3(.023,.041,.087),twilight);
	sky+=vec3(.253,.074,.013)*warm*(.32+.69*wave)*(1.-twilight);
	sky+=bright*vec3(4.73,2.135,.617)*(1.-twilight);
	vec3 town=vec3(.024,.042,.058)*(.34+.69*shade);
	float light=hash(floor(q.xz*.294+floor(q.y*.25)));
	town+=smoothstep(.824,1.,light)*vec3(.285,.129,.053)*(.4+.531*twilight)*(.52+wave);
	vec3 reflection=mix(sky,town,hit*fade*.946);
	ALBEDO=tint;
	METALLIC=.134;
	SPECULAR=.256;
	ROUGHNESS=.183+.041*wave;
	EMISSION=reflection*(.392+.54*glancing)*(.893+.351*wave);

}
