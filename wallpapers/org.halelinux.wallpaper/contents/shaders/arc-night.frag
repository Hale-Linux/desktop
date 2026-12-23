#version 440
// The working arc at night: the light of the halo spread outward. Its inner edge stays crisp, the
// outer one soft. It reads the finished sky and adds to it in linear light.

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
};
layout(binding = 1) uniform sampler2D sky;

float ramp(float a, float b, float x) {
    x = clamp((x - a) / (b - a), 0.0, 1.0);
    return x * x * (3.0 - 2.0 * x);
}

vec3 linear(vec3 v) {
    return mix(v / 12.92, pow((v + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), v));
}

vec3 display(vec3 v) {
    v = clamp(v, 0.0, 1.0);
    return mix(v * 12.92, 1.055 * pow(v, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), v));
}

void main() {
    vec4 below = texture(sky, (centre + from) / size);
    float unit = 600.0 / radius;
    float s = (length(from) - radius) * unit;
    // along the arc, 0 at the thin end and `whole` at the head
    float whole = span * 600.0;
    float a = mod(atan(from.y, from.x) - (head - span) + 6.28318531, 6.28318531);
    if (a > span + 0.6) {
        a -= 6.28318531;
    }
    a *= 600.0;
    if (a <= 0.0) {
        fragColor = below * qt_Opacity;
        return;
    }

    float t = min(1.0, a / whole), w = 1.2 + thick * pow(t, 1.7);
    float inner = 0.0, outer = w, bend = whole - (1.2 + thick) * 0.5;
    if (a > bend) {
        float e = (a - bend) / (whole - bend), y = e < 1.0 ? sqrt(1.0 - e * e) : 0.0;
        inner = w * 0.5 * (1.0 - y);
        outer = w * 0.5 * (1.0 + y);
    }
    float past = max(0.0, a - whole), soft = 0.7 + w * 0.20;
    float body = outer - inner < 0.2 ? 0.0
        : ramp(inner - 1.5, inner + 0.4, s) * (1.0 - ramp(outer - soft, outer + soft * 1.6, s)) * ramp(0.0, 3.0, w);
    float halo = (s > 0.0 ? exp(-s / 34.0) : exp(s / 8.0) * 0.45) * exp(-past * past / 420.0) * (1.0 - ramp(90.0, 140.0, s));
    float b = 0.62 * body * (1.0 - 0.30 * ramp(0.0, 1.0, s / (w + 0.01))) * t * t * (0.35 + 0.65 * t);
    float h = 0.026 * halo * 0.85 * t * t;
    float k = ramp(-1.0, 5.0, s);
    vec3 add = b * vec3(1.0, 0.72 + 0.17 * k, 0.42 + 0.32 * k) + h * vec3(0.95, 0.90, 0.84);
    fragColor = vec4(display(linear(below.rgb) + add), 1.0) * qt_Opacity;
}
