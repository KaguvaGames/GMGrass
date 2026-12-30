// Seeds and small insects in the light: soft dots in a box that goes with the camera
attribute vec3 in_Position;     // three dice
attribute vec2 in_TextureCoord; // corner
uniform vec4 u_vEye;            // camera, size of the box
uniform vec4 u_vDrift;          // how far the wind took them, time
varying vec3 v_at;
void main()
{
    vec3 p = in_Position * u_vEye.w + u_vDrift.xyz + vec3(sin(u_vDrift.w * 0.9 + in_Position.y * 60.0), cos(u_vDrift.w * 0.7 + in_Position.z * 60.0), sin(u_vDrift.w * 1.1 + in_Position.x * 60.0)) * 0.35;
    p = mod(p - u_vEye.xyz, u_vEye.w) - u_vEye.w * 0.5;
    p.z *= 0.35;
    vec4 v = gm_Matrices[MATRIX_VIEW] * vec4(p + u_vEye.xyz, 1.0);
    float away = length(p);
    v.xy += in_TextureCoord * (0.012 + 0.014 * in_Position.y);
    v_at = vec3(in_TextureCoord, smoothstep(0.8, 2.5, away) * (1.0 - smoothstep(u_vEye.w * 0.3, u_vEye.w * 0.5, away)) * (0.4 + 0.6 * in_Position.x));
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * v;
}
