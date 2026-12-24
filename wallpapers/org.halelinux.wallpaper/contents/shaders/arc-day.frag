#version 440
// The working arc by day: bronze, growing inward from the true outer circle, with a round head.

layout(location = 0) in vec2 from;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 centre;
    vec2 size;
    float head;
    float span;
    float thick;
    float pixel;
    vec4 ink;
    float foot;
    float tinted;
};

void main() {
    float unit = 600.0 / radius;
    float a = mod(atan(from.y, from.x) - (head - span) + 6.28318531, 6.28318531);
    if (a > span + 0.6) {
        a -= 6.28318531;
    }
    float full = thick / unit, back = full * 0.5 / radius;
    float t = clamp(a / (span - back), 0.0, 1.0);
    float w = 2.0 / unit + (full - 2.0 / unit) * pow(t, 1.15);
    float d = length(from);
    float covered = clamp(radius - d + 0.5, 0.0, 1.0) * clamp(d - (radius - w) + 0.5, 0.0, 1.0);
    if (a > span - back) {
        vec2 tip = (radius - full * 0.5) * vec2(cos(head - back), sin(head - back));
        covered = clamp(full * 0.5 - length(from - tip) + 0.5, 0.0, 1.0);
    } else if (a <= 0.0) {
        covered = 0.0;
    }
    float rise = smoothstep(foot, foot * 3.0, size.y - centre.y - from.y);
    fragColor = vec4(ink.rgb, 1.0) * covered * rise * qt_Opacity;
}
