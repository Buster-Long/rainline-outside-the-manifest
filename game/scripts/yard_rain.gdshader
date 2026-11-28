shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform float camera_x;
uniform float seconds;
uniform float strength;
uniform float wind;
uniform vec2 car_front;
uniform vec2 car_base;
uniform vec2 car_size;
uniform float car_pitch;
uniform float dock_power;
uniform float sky_light;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cover(float x,float lo,float hi) {return smoothstep(lo-16.0,lo+9.0,x)*(1.0-smoothstep(hi-9.0,hi+16.0,x));}
float roof(float x){return max(max(cover(x,530.0,1780.0),cover(x,2010.0,3460.0)),max(cover(x,4720.0,5790.0),max(cover(x,9460.0,10260.0),cover(x,12400.0,13400.0))));}
float drops(vec2 p,float size,float rate,float seed) {
	p.x+=(wind+0.026*sin(seconds*0.83+seed))*p.y;
	vec2 q=(p+vec2(seed, -seconds*rate))/vec2(size,size*3.8);
	vec2 id=floor(q);vec2 f=fract(q);
	float h=hash(id);
	f.y=fract(f.y+hash(id+vec2(5.0,9.0))*0.65);
	float center=0.13+0.74*h;
	return (1.0-smoothstep(0.008,0.052,abs(f.x-center)))*smoothstep(0.04,0.19,f.y)*(1.0-smoothstep(0.19,0.55,f.y))*step(0.44,h);
}
void fragment(){
	vec2 uv=SCREEN_UV;vec2 px=uv*vec2(1440.0,810.0);
	float wx=px.x+camera_x;
	float shade=roof(wx+(px.y-163.0)*wind)*smoothstep(147.0,178.0,px.y);
	float field=drops(vec2(wx*0.64,px.y),19.0,550.0,81.0)*0.16+drops(vec2(wx,px.y),29.0,760.0,12.0)*0.26;
	float fall=field*strength*mix(1.0,0.05,shade);
	vec3 base=texture(scene,uv).rgb;
	float puddle=smoothstep(661.0,668.0,px.y)*(1.0-smoothstep(682.0,705.0,px.y));
	float wet=(0.42+0.58*smoothstep(-0.3,0.65,sin(wx*0.016)+0.5*sin(wx*0.045)))*(1.0-shade*0.75);
	// Water collects in the recess along the platform edge, never across an open gap.
	float gaps=max(cover(wx,3440.0,3640.0),max(cover(wx,5780.0,6005.0),cover(wx,8090.0,8270.0)));
	puddle*=wet*(1.0-gaps);
	float ripple=sin(px.y*1.3+seconds*3.1+wx*0.045)*0.0016;
	vec2 reflected=vec2(uv.x+ripple,(657.0-(px.y-660.0)*2.9)/810.0);
	vec3 mirror=texture(scene,clamp(reflected,vec2(0.001),vec2(0.999))).rgb;
	vec3 col=mix(base,mirror*vec3(0.77,0.91,1.02),puddle*(0.25+0.29*strength));
	vec2 beam=vec2(wx,px.y)-car_front;
	beam=mat2(vec2(cos(car_pitch),-sin(car_pitch)),vec2(sin(car_pitch),cos(car_pitch)))*beam;
	float cone=smoothstep(0.0,12.0,beam.x)*(1.0-smoothstep(8.0,370.0,beam.x));
	float cone_width=5.0+max(0.0,beam.x)*0.113;
	cone*=exp(-pow((beam.y-beam.x*0.046)/cone_width,2.0))*strength;
	float lamp=min(min(abs(wx-2380.0),abs(wx-3300.0)),min(abs(wx-4800.0),min(abs(wx-5560.0),min(abs(wx-9580.0),abs(wx-10080.0)))));
	lamp=min(lamp,min(abs(wx-12520.0),abs(wx-13030.0)));
	float depth=px.y-186.0;
	float shaft=smoothstep(0.0,12.0,depth)*(1.0-smoothstep(60.0,329.0,depth))*exp(-pow(lamp/(16.0+max(depth,0.0)*0.24),2.0));
	if(wx>9020.0)shaft*=mix(0.14,1.0,dock_power);
	float mist=0.70+0.30*sin(wx*0.019+seconds*0.75+px.y*0.018);
	float sky=(1.0-smoothstep(360.0,645.0,px.y))*(1.0-shade);
	vec2 carriage=mat2(vec2(cos(car_pitch),-sin(car_pitch)),vec2(sin(car_pitch),cos(car_pitch)))*(vec2(wx,px.y)-car_base);
	float behind_car=cover(carriage.x,-car_size.x*0.47,car_size.x*0.47)*smoothstep(-car_size.y,-car_size.y+5.0,carriage.y)*(1.0-smoothstep(-12.0,0.0,carriage.y));
	float exposure=(0.07+0.22*sky+0.14*puddle)*(1.0-0.52*shade);
	col+=(vec3(1.0)-base)*vec3(0.64,0.79,1.0)*sky_light*exposure;
	col+=vec3(0.82,0.64,0.36)*(cone*0.23+shaft*0.11*mist*(1.0-behind_car));
	col+=vec3(0.58,0.72,0.82)*fall*(0.62+0.62*cone);
	COLOR=vec4(col,1.0);
}
