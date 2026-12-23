#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float radius;
    float saturation;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec3 color = texture(source, qt_TexCoord0).rgb;
    color = clamp(mix(vec3(dot(color, vec3(0.2126, 0.7152, 0.0722))), color, saturation), 0.0, 1.0);
    vec2 d = abs(qt_TexCoord0 * size - size * 0.5) - size * 0.5 + radius;
    float cover = clamp(0.5 - (length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius), 0.0, 1.0);
    fragColor = vec4(color, 1.0) * cover * qt_Opacity;
}
