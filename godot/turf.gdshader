shader_type spatial;
render_mode specular_disabled;
uniform int realm = 0;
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
    vec2 p = ground + .18*vec2(shade,patch(ground*.33));
    float wave = sin(p.x*2.7+sin(p.y*3.1)+shade*4.0);
    if (realm==1) {
        // Whipped strawberry fondant, vanilla folds and coloured sugar strands.
        float fold = sin(5.0*shade+wave+.7*p.y);
        base = mix(vec3(.52,.107,.227),vec3(.91,.365,.512),.5+.45*fold);
        base = mix(base,vec3(.98,.69,.59),smoothstep(.87,1.,fold)*.55);
        vec2 grain = ground*3.5;
        float seed = hash_cell(floor(grain));
        vec2 d = fract(grain)-.5;
        float a = seed*72.;
        vec2 sprinkle = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
        float mask = 1.-smoothstep(.14,.28,length(sprinkle*vec2(.74,3.)));
        base = mix(base,seed>.92 ? vec3(.24,.71,.68) : vec3(1.,.77,.36),mask*step(.79,seed));
    } else if (realm==2) {
        float pool = smoothstep(.49,.58,shade+.09*wave);
        base = mix(vec3(.059,.142,.079),vec3(.21,.35,.094),shade);
        vec3 water = vec3(.024,.174,.165)+vec3(.058,.14,.101)*smoothstep(.82,.96,sin(38.*shade+p.y*6.));
        base = mix(base,water,pool);
    } else if (realm==3) {
        float seam = abs(sin(p.x*1.8 + wave + 6.*shade));
        base = mix(vec3(.05,.034,.108),vec3(.232,.196,.385),shade);
        base += vec3(.079,.258,.39)*(1.-smoothstep(.0,.078,seam))*smoothstep(.43,.69,shade);
    } else {
        base = mix(base,vec3(.51,.32,.079),outskirts*.54+.07*wave);
    }
    ALBEDO = mix(base, base*vec3(.56,.62,.69),outskirts);
}
