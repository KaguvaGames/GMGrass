attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;     // what it is made of, and a number for that
uniform vec4 u_vMove;               // time, wind, how the back bends, which layer of fur
uniform mat4 u_vLight;              // the sun's camera
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_kind;
varying vec3 v_shadow;
varying vec3 v_local;
varying vec2 v_leaf;
void main()
{
    vec3 p = in_Position;
    v_local = p;
    float kind = floor(in_TextureCoord.x + 0.5);
    vec3 n = in_Normal;
    v_leaf = vec2(0.0);
    if (kind == 1.0)
    {
        p += n * u_vMove.w * in_TextureCoord.y;
        p.z -= u_vMove.w * u_vMove.w * in_TextureCoord.y * 0.35;
        p.x -= u_vMove.w * u_vMove.w * in_TextureCoord.y * 0.6;
        p.z += u_vMove.z * p.x * p.x;
    }
    vec4 w = gm_Matrices[MATRIX_WORLD] * vec4(p, 1.0);
    if (kind == 5.0)
    {
        float k = in_TextureCoord.y;
        v_leaf = vec2(mod(k, 2.0) * 2.0 - 1.0, floor(k * 0.5) * 2.0 - 1.0);
        w.xyz += vec3(sin(u_vMove.x * 1.7 + w.x * 0.8 + w.z), cos(u_vMove.x * 1.4 + w.y * 0.7), sin(u_vMove.x * 2.6 + w.x * 2.0)) * u_vMove.y * 0.06;
    }
    v_world = w.xyz;
    v_normal = (gm_Matrices[MATRIX_WORLD] * vec4(n, 0.0)).xyz;
    v_colour = in_Colour;
    v_kind = in_TextureCoord;
    v_shadow = (u_vLight * w).xyz;
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * (gm_Matrices[MATRIX_VIEW] * w);
}
