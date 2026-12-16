shader_type spatial;
render_mode specular_disabled;
uniform vec4 pigment : source_color;
uniform bool timber = false;
varying vec3 local;
void vertex(){local = VERTEX;}
void fragment(){
    float edge = smoothstep(0.12,0.23,abs(dot(NORMAL,VIEW)));
    float grain = fract(sin(dot(floor(local*115.0),vec3(17.2,91.7,41.1)))*4375.3);
    float fibres = sin(local.z*89.0+sin(local.x*2.6+local.z*4.0)*2.5);
    vec3 base = pigment.rgb*(0.96+grain*0.08+(timber ? fibres*0.09 : 0.0));
    ALBEDO = mix(vec3(0.069,0.036,0.048),base,edge);
}
void light(){
    float facing = dot(NORMAL,LIGHT);
    float band = 0.12+0.42*smoothstep(0.21,0.24,facing)+0.26*smoothstep(0.78,0.81,facing);
    DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*ATTENUATION*band/PI;
}
