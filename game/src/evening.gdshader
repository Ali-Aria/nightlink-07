shader_type sky;
render_mode use_debanding;

uniform float twilight=0.;
uniform float drift=0.;
float hash(vec2 p){
	vec3 b=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	b+=dot(b,b.yzx+33.33);
	return fract((b.x+b.y)*b.z);
}
float noise2(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float wisps(vec2 p){
	mat2 R=mat2(vec2(1.68,1.27),vec2(-1.27,1.68));
	float v=0.;
	float w=.52;
	for(int j=0;j<6;j++){
		v+=w*noise2(p);
		w*=.493;
		p=R*p+vec2(9.754,-18.8);
	}
	return v;
}
void sky(){
	vec3 d=EYEDIR;
	vec3 SUN=normalize(vec3(-.083,.118-.188*twilight,-1.));
	float y=max(.0,d.y);
	float az=atan(d.x,-d.z);
	float angle=length(d-SUN);
	float blue=smoothstep(.02,1.,twilight);
	float facing=exp(-angle*1.85);
	float haze=exp(-y*10.4);
	vec3 high=mix(vec3(.064,.206,.431),vec3(.012,.047,.119),smoothstep(.045,.76,y));
	vec3 horizon=mix(vec3(1.03,.459,.228),vec3(1.83,.59,.124),facing);
	vec3 col=mix(high,horizon,haze);
	col+=vec3(.261,.135,.121)*exp(-pow(abs(y-.094)*6.83,2.));
	col+=vec3(.662,.281,.075)*facing*facing;
	col+=vec3(1.35,.521,.087)*exp(-angle*14.);
	col+=vec3(1.85,.64,.052)*exp(-angle*32.);
	vec3 deep=mix(vec3(.023,.072,.135),vec3(.002,.016,.056),smoothstep(.07,.502,y));
	deep+=vec3(.59,.196,.105)*exp(-y*14.)*(.73+.74*facing);
	col=mix(col,deep,blue);
	vec2 st=vec2(az*239.,y*241.);
	col+=smoothstep(.981,1.,hash(floor(st)))*(1.-smoothstep(0.,.143,length(fract(st)-.5)))*smoothstep(.154,.587,y)*(.113+.52*blue);
	vec2 cirrus=d.xz/(y+.042)*vec2(1.97,5.02);
	float thin=wisps(cirrus+vec2(11.1,-7.2));
	col+=smoothstep(.437,.82,thin)*(.182-.133*blue)*mix(vec3(.86,.57,.385),vec3(.444,.51,.61),y);
	vec2 uv=d.xz/(y+.042)*vec2(1.226,1.748)+vec2(83.134+drift,11.79);
	uv+=.37*vec2(thin,noise2(uv*1.68))+.13*vec2(wisps(uv*2.317),thin);
	float layer=wisps(uv)*.866+.134*wisps(uv*5.36)+.113*(thin-.5);
	float ahead=wisps(uv+vec2(-.038,-.167))*.866+.134*wisps(uv*5.36+vec2(.08,.8));
	float coverage=smoothstep(.411,.634,layer)*smoothstep(.023,.104,y);
	float rim=clamp(.54+(ahead-layer)*4.49,0.,1.);
	vec3 cloud=mix(vec3(.068,.081,.156),vec3(.63,.514,.409),rim);
	cloud=mix(cloud,vec3(1.041,.418,.143),.229*facing+.316*haze);
	cloud+=vec3(.917,.427,.197)*(1.-smoothstep(.437,.643,layer))*(.365+.922*facing);
	cloud+=vec3(1.47,.521,.098)*exp(-angle*5.47)*pow(rim,3.);
	cloud*=.896+.187*thin;
	cloud=mix(cloud,cloud*vec3(.158,.211,.268)+vec3(.018,.026,.062),blue);
	col=mix(col,cloud,coverage*.84);
	float disc=1.-smoothstep(.0106,.01154,angle);
	col+=disc*vec3(7.8,4.01,1.96)*(1.-.71*coverage);
	for(int i=0;i<4;i++){
		float k=float(i);
		float h=wisps(vec2(az*6.17+k*15.,k*7.))*.094+noise2(vec2(az*274.,k+3.))*.0034-.024*k;
		h+=.012*noise2(vec2(az*35.,k*12.));
		vec3 mountains=mix(vec3(.52,.34,.299)+vec3(.85,.251,.032)*facing,vec3(.061,.099,.151),k*.27);
		mountains=mix(mountains,mountains*vec3(.203,.215,.382),blue);
		col=mix(col,mountains,1.-smoothstep(h-.002,h+.001,d.y));
	}
	COLOR=col;
}
