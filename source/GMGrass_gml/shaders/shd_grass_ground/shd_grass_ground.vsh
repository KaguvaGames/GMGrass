// The ground under the grass, with the same heights
attribute vec3 in_Position;     // a place 0 to 8, 0 to 8, and 1 for the rim that hangs down
uniform vec4 u_vNode[81];
uniform vec4 u_vDense[21];
uniform vec4 u_vTile;           // the part's corner from the camera, distance of its places, how deep the rim hangs
uniform vec4 u_vWorld;
uniform vec4 u_vEye;
uniform mat4 u_vLight;
varying vec3 v_pos;
varying vec3 v_normal;
varying vec4 v_root;            // place in the world, density, cut
varying vec4 v_shadow;          // place in the shadow map, pressed
float dense(int k)
{
    int row = k / 4;
    int one = k - row * 4;
    vec4 d = u_vDense[row];
    if (one == 0) return d.x;
    if (one == 1) return d.y;
    if (one == 2) return d.z;
    return d.w;
}
void main()
{
    int i = int(in_Position.x + 0.5);
    int j = int(in_Position.y + 0.5);
    int k = j * 9 + i;
    vec4 node = u_vNode[k];
    int left = i > 0 ? k - 1 : k;
    int right = i < 8 ? k + 1 : k;
    int top = j > 0 ? k - 9 : k;
    int bottom = j < 8 ? k + 9 : k;
    float nx = (u_vNode[left].x - u_vNode[right].x) / (float(right - left) * u_vTile.z);
    float ny = (u_vNode[top].x - u_vNode[bottom].x) / (float((bottom - top) / 9) * u_vTile.z);
    vec2 local = in_Position.xy * u_vTile.z;
    v_pos = vec3(u_vTile.xy + local, node.x - u_vEye.x - in_Position.z * u_vTile.w);
    v_normal = normalize(vec3(nx, ny, 1.0));
    v_root = vec4(u_vWorld.xy + local, dense(k), node.w);
    v_shadow = vec4((u_vLight * vec4(v_pos, 1.0)).xyz, length(node.yz) / 3.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(v_pos, 1.0);
}
