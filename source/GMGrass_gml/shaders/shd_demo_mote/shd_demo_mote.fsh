precision highp float;
varying vec3 v_at;
uniform vec4 u_colour;
void main()
{
    float a = max(0.0, 1.0 - dot(v_at.xy, v_at.xy));
    gl_FragColor = vec4(u_colour.rgb * a * a * v_at.z * u_colour.a, 0.0);
}
