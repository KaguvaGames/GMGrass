attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
uniform vec4 u_vMove;
varying float v_deep;
varying vec2 v_leaf;
void main()
{
    vec3 p = in_Position;
    float kind = floor(in_TextureCoord.x + 0.5);
    v_leaf = vec2(0.0);
    if (kind == 1.0) p.z += u_vMove.z * p.x * p.x;
    if (kind == 5.0) v_leaf = vec2(mod(in_TextureCoord.y, 2.0) * 2.0 - 1.0, floor(in_TextureCoord.y * 0.5) * 2.0 - 1.0);
    vec4 w = gm_Matrices[MATRIX_WORLD] * vec4(p, 1.0);
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * (gm_Matrices[MATRIX_VIEW] * w);
    v_deep = gl_Position.z;
}
