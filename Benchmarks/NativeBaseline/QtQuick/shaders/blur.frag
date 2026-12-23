#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 along;
    float sigma;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec4 sum = texture(source, qt_TexCoord0);
    float total = 1.0;
    int reach = int(ceil(sigma * 3.0));
    for (int i = 1; i <= reach; i++) {
        float weight = exp(-float(i * i) / (2.0 * sigma * sigma));
        sum += (texture(source, qt_TexCoord0 - along * float(i)) + texture(source, qt_TexCoord0 + along * float(i))) * weight;
        total += 2.0 * weight;
    }
    fragColor = sum / total;
}
