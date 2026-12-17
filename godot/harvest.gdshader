shader_type spatial;
render_mode specular_disabled;
void fragment(){
    float facing = max(0.0,dot(NORMAL,VIEW));
    float rim = pow(1.0-facing,3.0);
    ALBEDO = mix(vec3(.052,.018,.034),COLOR.rgb,smoothstep(.06,.19,facing));
    EMISSION = ALBEDO*(vec3(.16,.105,.12)+vec3(.46,.32,.13)*rim);
}
void light(){
    float n = dot(NORMAL,LIGHT);
    float diffuse = .17 + .47*smoothstep(.08,.22,n)+.23*smoothstep(.64,.77,n);
    float glint = smoothstep(.94,.99,dot(NORMAL,normalize(LIGHT+VIEW)));
    DIFFUSE_LIGHT += (ALBEDO*diffuse + .12*glint*ALBEDO)*LIGHT_COLOR*ATTENUATION/PI;
}
