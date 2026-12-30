precision highp float;
varying float v_deep;
varying vec2 v_leaf;
void main()
{
    if (dot(v_leaf, v_leaf) > 1.0) discard;
    vec3 c = fract(clamp(v_deep, 0.0, 0.9999) * vec3(1.0, 255.0, 65025.0));
    gl_FragColor = vec4(c - c.yzz * vec3(1.0 / 255.0, 1.0 / 255.0, 0.0), 1.0);
}
