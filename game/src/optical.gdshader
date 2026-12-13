shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
float grain(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 rgb=textureLod(scene,uv,0.).rgb;
	// Restore small edge details after temporal antialiasing, without sharpening sky gradients.
	vec2 pixel=SCREEN_PIXEL_SIZE;
	vec3 neighbours=textureLod(scene,uv+vec2(pixel.x,0.),0.).rgb+textureLod(scene,uv-vec2(pixel.x,0.),0.).rgb+
		textureLod(scene,uv+vec2(0.,pixel.y),0.).rgb+textureLod(scene,uv-vec2(0.,pixel.y),0.).rgb;
	vec3 sharpen=clamp(rgb-.25*neighbours,vec3(-.118),vec3(.118));
	rgb=clamp(rgb+.304*sharpen,vec3(0.),vec3(1.));
	float luma=dot(rgb,vec3(.22,.68,.1));
	vec2 image=(uv-.5)*vec2(1.1,.89);
	float edge=dot(image,image);
	float falloff=1.-.269*edge-.287*edge*edge;
	vec3 ink=vec3(.005,.013,.014)*(1.-smoothstep(.02,.47,luma));
	vec3 lit=vec3(1.034,1.006,.976)*rgb;
	vec3 cool=vec3(.939,1.032,1.028)*rgb;
	rgb=mix(cool,lit,smoothstep(.09,.68,luma));
	rgb=rgb*falloff+ink;
	float noise=grain(FRAGCOORD.xy+mod(floor(TIME*23.),161.))-.5;
	COLOR=vec4(rgb+noise*.009,1.);
}
