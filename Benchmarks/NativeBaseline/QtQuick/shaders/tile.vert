#version 440
layout(location = 0) in vec4 position;
layout(location = 1) in vec2 coordinate;
layout(location = 2) in vec2 local;
layout(location = 3) in vec3 shape;
layout(location = 4) in vec4 color;
layout(location = 0) out vec2 at;
layout(location = 1) out vec2 inside;
layout(location = 2) out vec3 outline;
layout(location = 3) out vec4 tint;
layout(std140, binding = 0) uniform buf {
    mat4 matrix;
    float opacity;
};

void main()
{
    at = coordinate;
    inside = local;
    outline = shape;
    tint = color;
    gl_Position = matrix * position;
}
