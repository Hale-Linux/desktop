#version 440
// The sky of the night: a great halo behind thin cloud, like an eclipse.
//
// A halo has a sharp inner edge (slightly warm), a soft outer falloff (slightly cool) and a darker
// sky inside. One cloud field drives every unevenness. Everything is computed in linear light.
// Lengths are pixels of the reference picture, in which the ring has a radius of 600.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;     // pixels of the screen, like size and centre
    vec2 size;
    vec2 centre;
    vec2 cover;       // the part of the cloud picture that is on the screen
    float opening;    // width of the gap, radians
    float openAt;     // where it faces
    float broken;     // 1: cut in two
    float cutAt;
    vec2 slip;        // how far one half moved, in radii
    float foot;       // the halo sinks into haze from three times this height down to it
    float tinted;     // 1: the sky has the colours below, which a person chose; 0: those of Hale
    vec4 above;       // from the top
    vec4 between;
    vec4 beneath;     // to the bottom
    vec4 mist;        // the cloud
    vec4 rim;         // the ring
    vec4 edge;        // its inner edge
    vec4 cool;        // the light around it
};
layout(binding = 1) uniform sampler2D cloud;

float ramp(float from, float to, float x) {
    x = clamp((x - from) / (to - from), 0.0, 1.0);
    return x * x * (3.0 - 2.0 * x);
}

float away(float a, float b) {
    return abs(mod(a - b + 9.42477796, 6.28318531) - 3.14159265);
}

vec3 linear(vec3 v) {
    return mix(v / 12.92, pow((v + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), v));
}

// Light of the ring at the distance s from its edge (near: for the thin crest, never thinner than
// the screen can show), g from its end: positive on the ring, negative beyond it.
vec3 ring(float s, float near, float g, float nearEnd, float angle, float veil, float low, float strength, out float spread) {
    float side = 0.5 + 0.5 * cos(angle + 2.0);
    float haze = 0.15 + 0.85 * ramp(1.03, 0.60, low);
    float power = ((0.070 + 0.31 * side * side) * (0.42 + 0.98 * veil) + 0.05 * veil) * haze * strength;
    float keen = 0.75 + 0.9 * (1.0 - veil);
    float gate = ramp(-1.2, 1.2, nearEnd), wideGate = ramp(-60.0, 110.0, g);

    float crest;
    if (nearEnd < 0.0) {
        float e = length(vec2(nearEnd, near));
        crest = 0.80 * exp(-e * e / 1.4) + 0.20 * exp(-e / 7.0) * (0.5 + 0.5 * near / (e + 0.01));
        gate = 1.0;
    } else if (near < 0.0) {
        crest = exp(-near * near / 1.1025);
    } else {
        crest = 0.80 * exp(-pow(near / (1.5 * (2.0 - keen * 0.7)), 1.25)) + 0.20 * exp(-near / 9.0);
    }
    float wide = s >= 0.0
        ? 0.024 * exp(-s / 22.0) + 0.0085 * exp(-s / 90.0) + 0.0032 * exp(-s / 320.0)
        : 0.017 * exp(s / 9.0) + 0.0022 * exp(s / 130.0);
    float t = power * crest * gate, p = power * wide * (0.45 + 1.1 * veil) * wideGate;
    float k = ramp(-1.6, 2.6, near), m = ramp(4.0, 90.0, s);
    spread = p;
    if (tinted > 0.0) {
        return t * mix(linear(edge.rgb), linear(rim.rgb), k) * 1.5;
    }
    return t * vec3(1.0 - 0.02 * k, 0.70 + 0.20 * k, 0.40 + 0.38 * k)
         + p * vec3(0.96 - 0.16 * m, 0.90 - 0.01 * m, 0.80 + 0.22 * m);
}

vec3 display(vec3 v) {
    v = clamp(v, 0.0, 1.0);
    return mix(v * 12.92, 1.055 * pow(v, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), v));
}

// Two values of an even noise, added: hides the steps between neighbouring colours.
float grain(vec2 p) {
    float a = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
    float b = fract(52.9829189 * fract(dot(p + vec2(47.0, 17.0), vec2(0.00583715, 0.06711056))));
    return a + b - 1.0;
}

void main() {
    vec2 at = qt_TexCoord0 * size, from = at - centre;
    float unit = 600.0 / radius, fine = min(1.0, unit);
    float d = length(from), s = d - radius, angle = atan(from.y, from.x);
    float low = qt_TexCoord0.y;
    float veil = texture(cloud, 0.5 + (qt_TexCoord0 - 0.5) * cover).r;
    float rise = ramp(foot, foot * 3.0, size.y - at.y);

    // The sky: the same cloud runs through; only the band just inside the ring is darker.
    float ground = 0.0098 + 0.0030 * low * low + 0.0038 * veil * (0.55 + 0.45 * low);
    float g = 10000.0, nearEnd = 10000.0;
    if (opening > 0.0) {
        float along = (away(angle, openAt) - opening * 0.5) * radius;
        g = along * unit;
        nearEnd = along * fine;
    }
    float w = s * unit;
    float shade = 1.0, moon = 0.0, spread = 0.0, spreads = 0.0;
    if (w < 0.0) {
        float dark = 0.19 * exp(w / 230.0) * (1.0 - ramp(-2.0, 2.0, w)) * (0.25 + 0.75 * ramp(-60.0, 110.0, g));
        shade = 1.0 - dark * (1.0 - broken) * rise;
        ground *= shade;
        // the moon itself, hidden behind cloud
        float m = d * unit;
        moon = exp(-m * m / 96000.0) * (0.35 + 0.9 * veil);
        ground += 0.0036 * moon;
    }
    vec3 light = ground * vec3(0.92, 1.0, 1.20);
    if (tinted > 0.0) {
        vec3 paper = mix(mix(above.rgb, between.rgb, ramp(0.0, 0.58, low)), beneath.rgb, ramp(0.58, 1.0, low));
        // The cloud thins out where words can stand.
        float cloudy = (0.55 * veil * ramp(0.04, 0.2, low) * ramp(0.04, 0.2, 1.0 - low) + 0.25 * moon) * (0.55 + 0.45 * low);
        light = linear(mix(paper, mist.rgb, clamp(cloudy, 0.0, 0.8))) * shade;
    }

    vec3 halo = vec3(0.0);
    if (broken > 0.0) {
        for (int i = 0; i < 2; ++i) {
            float way = i == 0 ? 1.0 : -1.0;
            vec2 q = from - way * slip * radius;
            float r = radius * 0.85, a = atan(q.y, q.x);
            float along = (1.57079633 - away(a, cutAt + way * 1.57079633)) * r;
            float e = length(q) - r;
            halo += ring(e * unit, e * fine, along * unit, along * fine, a, veil, low, 1.0, spread);
            spreads += spread;
        }
    } else {
        halo = ring(w, s * fine, g, nearEnd, angle, veil, low, 1.0 + 0.2 * min(1.0, opening), spread);
        spreads = spread;
    }
    if (tinted > 0.0) {
        // Light over a coloured ground: it may not wash the colour out.
        light = mix(light, linear(cool.rgb), clamp(spreads * 9.0, 0.0, 0.5) * rise);
    }
    light += halo * rise;
    fragColor = vec4(display(light) + grain(floor(at)) * (0.95 / 255.0), 1.0) * qt_Opacity;
}
