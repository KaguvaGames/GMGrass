// Beams and halos: light in the air, added to the picture
attribute vec3 in_Position;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
varying vec4 v_colour;
varying vec2 v_at;
void main()
{
    v_colour = in_Colour;
    v_at = in_TextureCoord;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
}
