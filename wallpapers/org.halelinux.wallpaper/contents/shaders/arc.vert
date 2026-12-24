#version 440
// Bends a flat strip along the ring, so that only the pixels of the moving arc are drawn.

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 from;       // from the centre of the ring, in pixels
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 centre;
    vec2 size;
    float head;       // where the heavy end is, radians
    float span;       // length of the arc, radians
    float thick;      // of the heavy end, reference pixels
    float pixel;      // pixels of the screen for one of the item
    vec4 ink;
    float foot;       // see night.frag
    float tinted;
};
out gl_PerVertex { vec4 gl_Position; };

void main() {
    float unit = 600.0 / radius;
    float past = 110.0 / 600.0;
    float angle = head - span + (span + past) * qt_MultiTexCoord0.x;
    // Straight pieces run inside of the circle; the outer edge gets a little more to cover it.
    float r = radius + mix(-46.0, 140.0, qt_MultiTexCoord0.y) / unit;
    from = r * vec2(cos(angle), sin(angle));
    gl_Position = qt_Matrix * vec4((centre + from) / pixel, 0.0, 1.0);
}
