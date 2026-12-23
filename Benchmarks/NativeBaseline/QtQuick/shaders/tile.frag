#version 440
layout(location = 0) in vec2 at;
layout(location = 1) in vec2 inside;
layout(location = 2) in vec3 outline;
layout(location = 3) in vec4 tint;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 matrix;
    float opacity;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 d = abs(inside) - outline.xy + outline.z;
    float cover = clamp(0.5 - (length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - outline.z), 0.0, 1.0);
    fragColor = texture(source, at) * tint * cover * opacity;
}
