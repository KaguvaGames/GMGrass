precision highp float;
varying vec4 v_colour;
varying vec2 v_at;
void main()
{
    float a = max(0.0, 1.0 - dot(v_at, v_at));
    float core = pow(a, 9.0);
    gl_FragColor = vec4((v_colour.rgb * (a * a * 0.8 + core * 0.7) + vec3(core * 0.5)) * v_colour.a, 0.0);
}
