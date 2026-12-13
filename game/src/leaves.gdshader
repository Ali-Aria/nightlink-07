shader_type spatial;
render_mode cull_disabled;
varying vec3 albedo;
varying vec3 normal_s;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=sin(TIME*1.74+p.x*.78+p.y*.34)+sin(TIME*2.19+p.z*.44);
	VERTEX.x+=.017*wind*(VERTEX.y+.48);
	float v=fract(sin(dot(floor(p*8.),vec3(77.42,39.17,35.41)))*763.22);
	albedo=COLOR.rgb*(.57+.447*v+.91*(VERTEX.y+.12));
	normal_s=normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment(){
	ALBEDO=albedo;
	NORMAL=normalize(normal_s);
	ROUGHNESS=.812;
	SPECULAR=.27;
	BACKLIGHT=ALBEDO*1.28;
}
