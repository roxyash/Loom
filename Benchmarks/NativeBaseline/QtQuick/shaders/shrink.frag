#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 area;
    vec2 texel;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec4 sum = vec4(0.0);
    for (int y = 0; y < 4; y++) {
        for (int x = 0; x < 4; x++) {
            vec2 at = area.xy + qt_TexCoord0 * area.zw + (vec2(x, y) - 1.5) * 2.0 * texel;
            sum += texture(source, clamp(at, area.xy + 0.5 * texel, area.xy + area.zw - 0.5 * texel));
        }
    }
    fragColor = sum / 16.0;
}
