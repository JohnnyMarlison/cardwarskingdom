shader_type spatial;
render_mode specular_disabled;
uniform vec4 pigment : source_color;
uniform bool timber = false;
varying vec3 local;
void vertex(){local = VERTEX;}
void fragment(){
    // Чат батча (п.8): контур тоньше, пигмент ярче — объекты поля сочнее.
    float edge = smoothstep(0.06,0.15,abs(dot(NORMAL,VIEW)));
    float grain = 0.5;
    float fibres = sin(local.z*89.0+sin(local.x*2.6+local.z*4.0)*2.5);
    vec3 base = pigment.rgb*(1.06+grain*0.08+(timber ? fibres*0.09 : 0.0));
    base = mix(vec3(dot(base,vec3(0.33))), base, 1.22);  // +насыщенность
    ALBEDO = mix(vec3(0.069,0.036,0.048),base,edge);
}
void light(){
    // Чат батча (п.8): ярче и контрастнее — «не насыщенные» объекты.
    float facing = dot(NORMAL,LIGHT);
    float band = 0.20+0.50*smoothstep(0.21,0.24,facing)+0.30*smoothstep(0.78,0.81,facing);
    DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*ATTENUATION*band/PI;
}
