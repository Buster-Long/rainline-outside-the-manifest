shader_type canvas_item;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hit_color : source_color = vec4(1.0);
void fragment() {
 COLOR.rgb = mix(COLOR.rgb, hit_color.rgb, hit_flash * 0.86);
}
