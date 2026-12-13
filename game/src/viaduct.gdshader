shader_type spatial;
uniform float elapsed;
varying vec3 base;
varying float watts;
void vertex(){
	// Per instance parameters are initial distance, signed speed, road length and lamp energy.
	float x=mod(INSTANCE_CUSTOM.x+elapsed*INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.z)-.5*INSTANCE_CUSTOM.z;
	VERTEX.x+=x/length(MODEL_MATRIX[0].xyz);
	base=COLOR.rgb;
	watts=INSTANCE_CUSTOM.a;
}
void fragment(){
	ALBEDO=base;
	METALLIC=.34;
	ROUGHNESS=.369;
	EMISSION=watts*base;
}
