// The last touch: glow, rays from the sun, and darker corners.
precision highp float;
varying vec2 v_at;
uniform sampler2D u_glow;
uniform vec4 u_ray;         // where the sun is on the screen, how strong its rays are, glow
uniform vec4 u_grade;       // contrast, colour, corners, 0
void main()
{
    vec2 at = v_at;
    vec3 c = texture2D(gm_BaseTexture, clamp(at, 0.001, 0.999)).rgb;
    c += texture2D(u_glow, at).rgb * u_ray.w;
    vec3 rays = vec3(0.0);
    vec2 to = (u_ray.xy - v_at) / 18.0;
    vec2 p = v_at + to * fract(sin(dot(v_at, vec2(12.9898, 78.233))) * 43758.5453);
    for (int i = 0; i < 18; i++)
    {
        rays += texture2D(u_glow, clamp(p, 0.001, 0.999)).rgb * (1.0 - float(i) / 24.0);
        p += to * 0.9;
    }
    c += rays / 18.0 * u_ray.z;
    c = c * (1.0 + c * 0.12) / (1.0 + c * 0.32) * 1.12;
    float grey = dot(c, vec3(0.3, 0.55, 0.15));
    c = mix(vec3(grey), c, u_grade.y);
    c = mix(vec3(0.35), c, u_grade.x);
    vec2 q = v_at - 0.5;
    c *= 1.0 - dot(q, q) * u_grade.z;
    gl_FragColor = vec4(c, 1.0);
}
