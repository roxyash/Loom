#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 radii;
    vec4 fallback;
    vec2 size;
    float ready;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 p = qt_TexCoord0 * size, q = p - size * 0.5;
    float side = max(size.x, size.y);
    vec4 color = ready > 0.5 ? texture(source, (q + side * 0.5) / side) : fallback;
    float radius = q.y < 0.0 ? (q.x < 0.0 ? radii.x : radii.y) : (q.x < 0.0 ? radii.z : radii.w);
    vec2 d = abs(q) - size * 0.5 + radius;
    float cover = clamp(0.5 - (length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius), 0.0, 1.0);
    fragColor = color * cover * qt_Opacity;
}
