#version 440
// The sky of the morning: pale, with level streaks of cloud, a bronze ring and the sun in its
// middle. Lengths are pixels of the reference picture, in which the ring has a radius of 600.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;
    vec2 centre;
    vec2 cover;
    float opening;
    float openAt;
    float broken;
    float cutAt;
    vec2 slip;
    vec4 above;
    vec4 between;
    vec4 beneath;
    vec4 glow;
    vec4 warm;
    vec4 ink;
    float foot;       // the halo sinks into haze from three times this height down to it
};
layout(binding = 1) uniform sampler2D cloud;

float ramp(float from, float to, float x) {
    x = clamp((x - from) / (to - from), 0.0, 1.0);
    return x * x * (3.0 - 2.0 * x);
}

float away(float a, float b) {
    return abs(mod(a - b + 9.42477796, 6.28318531) - 3.14159265);
}

float grain(vec2 p) {
    float a = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
    float b = fract(52.9829189 * fract(dot(p + vec2(47.0, 17.0), vec2(0.00583715, 0.06711056))));
    return a + b - 1.0;
}

// How much of a pixel the line covers. d: from the centre, r: outer edge, along: from the end.
float line(float d, float r, float along, float stroke) {
    float across = abs(d - (r - stroke * 0.5));
    float e = along < 0.0 ? length(vec2(across, along)) : across;
    return clamp(stroke * 0.5 - e + 0.5, 0.0, 1.0);
}

void main() {
    vec2 at = qt_TexCoord0 * size, from = at - centre;
    float unit = 600.0 / radius;
    float stroke = max(2.0, 2.6 / unit);
    float d = length(from), angle = atan(from.y, from.x);
    float low = qt_TexCoord0.y;

    vec3 colour = mix(mix(above.rgb, between.rgb, ramp(0.0, 0.58, low)), beneath.rgb, ramp(0.58, 1.0, low));
    float streak = (texture(cloud, 0.5 + (qt_TexCoord0 - 0.5) * cover).g - 0.5) * 8.0;
    float fade = clamp(1.15 - abs(low * 1.65 - 0.55), 0.15, 1.0);
    colour += streak * fade * (1.75 / 255.0) * vec3(1.0, 0.98, 0.93);

    // Light outside of the ring, a slightly darker sky inside of it.
    float s = (d - radius) * unit, outside = clamp(d - radius + 0.5, 0.0, 1.0), beyond = max(s, 0.0);
    float rise = ramp(foot, foot * 3.0, size.y - at.y), whole = (1.0 - broken) * rise;
    colour = mix(colour, glow.rgb, outside * whole * 0.62 * (0.72 * exp(-beyond / 40.0) + 0.28 * exp(-beyond / 190.0)));
    colour = mix(colour, warm.rgb, outside * whole * 0.34 * exp(-beyond / 15.0));
    float in_ = d / radius;
    colour -= (1.0 - outside) * whole * (0.55 + 0.45 * in_ * in_) * (4.0 / 255.0) * vec3(1.05, 1.0, 0.86);

    // The sun, in its true size against the halo.
    float m = d * unit;
    colour += exp(-pow(m / 60.0, 1.15)) * (13.0 / 255.0);
    colour = mix(colour, vec3(1.0), clamp(9.0 / unit - d + 0.5, 0.0, 1.0));

    float covered = 0.0;
    if (broken > 0.0) {
        for (int i = 0; i < 2; ++i) {
            float way = i == 0 ? 1.0 : -1.0;
            vec2 q = from - way * slip * radius;
            float r = radius * 0.85;
            float along = (1.57079633 - away(atan(q.y, q.x), cutAt + way * 1.57079633)) * r;
            covered = max(covered, line(length(q), r, along, stroke));
        }
    } else {
        float along = opening > 0.0 ? (away(angle, openAt) - opening * 0.5) * radius : 1.0;
        covered = line(d, radius, along, stroke);
    }
    colour = mix(colour, ink.rgb, covered * rise);
    fragColor = vec4(colour + grain(floor(at)) * (0.9 / 255.0), 1.0) * qt_Opacity;
}
