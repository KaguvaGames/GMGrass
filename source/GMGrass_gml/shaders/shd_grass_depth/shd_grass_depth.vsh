// For grass_set_shadow: how far each thing is from the sun. The first attribute must be the position.
attribute vec3 in_Position;
varying float v_deep;
void main() { gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0); v_deep = gl_Position.z; }
