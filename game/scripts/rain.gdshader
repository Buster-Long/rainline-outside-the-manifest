shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float camera_x = 0.0;
uniform int stage = 0;
void fragment() {
 vec2 p=UV*vec2(5.0,2.5)+vec2(-TIME*0.17,TIME*0.85);
 p.x+=p.y*0.16;
 float streak=texture(TEXTURE,fract(p)).r;
 float wx=UV.x*1440.0+camera_x;
 float canopy=0.0;
 if(stage==0) {
  float a=smoothstep(530.0,560.0,wx)*(1.0-smoothstep(1750.0,1780.0,wx));
  float b=smoothstep(2010.0,2040.0,wx)*(1.0-smoothstep(3430.0,3460.0,wx));
  canopy=max(a,b)*smoothstep(0.37,0.41,UV.y);
 }
 COLOR=vec4(0.48,0.65,0.73,streak*mix(0.045,0.004,canopy));
}
