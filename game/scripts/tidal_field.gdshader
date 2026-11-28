shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float flow_time = 0.0;
uniform float empowered = 0.0;
void fragment() {
	vec2 uv = UV;
	float edge = smoothstep(0.0, 0.045, uv.x) * (1.0-smoothstep(0.955,1.0,uv.x));
	edge *= smoothstep(0.0,0.16,uv.y)*(1.0-smoothstep(0.68,1.0,uv.y));
	vec2 flow = vec2(uv.x*3.2-flow_time*0.16,uv.y*0.8+flow_time*0.075);
	vec4 a = texture(TEXTURE, fract(flow));
	vec4 b = texture(TEXTURE, fract(flow * vec2(0.73, 1.2) + vec2(flow_time * 0.05, 0.37)));
	float foam=clamp((a.r*a.a*1.5+b.r*b.a*0.9)*edge,0.0,0.8);
	vec3 tint=mix(vec3(0.28,0.78,1.0),vec3(0.48,0.58,1.0),empowered);
	COLOR=vec4(tint,foam)*COLOR;
}
