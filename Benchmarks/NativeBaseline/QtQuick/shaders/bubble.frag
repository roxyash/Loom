#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 radii;
    vec4 color;
    vec2 size;
    float margin;
    float sigma;
};

float box(vec2 q)
{
    float radius = q.y < 0.0 ? (q.x < 0.0 ? radii.x : radii.y) : (q.x < 0.0 ? radii.z : radii.w);
    vec2 half_size = size * 0.5 - margin;
    vec2 d = abs(q) - half_size + radius;
    return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

void main()
{
    vec2 q = (qt_TexCoord0 - 0.5) * size;
    float shade = 0.08 * (1.0 - smoothstep(-2.0 * sigma, 2.0 * sigma, box(q - vec2(0.0, 1.0))));
    float cover = clamp(0.5 - box(q), 0.0, 1.0);
    fragColor = (vec4(0.0, 0.0, 0.0, shade) * (1.0 - cover * color.a) + color * cover) * qt_Opacity;
}
