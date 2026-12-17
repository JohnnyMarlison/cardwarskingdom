shader_type spatial;
render_mode specular_disabled;
uniform vec4 grass : source_color;
varying vec2 ground;
void vertex() {
    ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
float hash_cell(vec2 p) {
    vec3 a = fract(p.xyx * vec3(.124, .117, .153));
    a += dot(a, a.yzx + 31.7);
    return fract((a.x+a.y)*a.z);
}
float patch(vec2 p) {
    vec2 i = floor(p);
    vec2 t = smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(hash_cell(i),hash_cell(i+vec2(1.,0.)),t.x),
               mix(hash_cell(i+vec2(0.,1.)),hash_cell(i+vec2(1.)),t.x),t.y);
}
void fragment() {
    float shade = patch(ground*.76) * .68 + patch(ground*4.)*.22 + patch(ground*16.)*.1;
    vec3 base = grass.rgb * mix(vec3(.54,.74,.76),vec3(1.16,1.06,.87),shade);
    float outskirts = smoothstep(.62,1.16,length(ground*vec2(.129,.161))+.21*(shade-.5));
    float path = smoothstep(.56,.79,shade) * (1.-smoothstep(.25,2.2,abs(abs(ground.y)-2.83)));
    base = mix(base,vec3(.43,.31,.135),path*.52);
    ALBEDO = mix(base, base*vec3(.45,.65,.72),outskirts);
}
