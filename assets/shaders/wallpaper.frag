#version 440
// Built-in wallpapers: simple generic backgrounds tinted by the active colour preset.
// Rendered on the GPU only when the background needs repainting: no image memory at all.
// Rebuild: dev/build-shaders.sh

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // pixels
    vec4 bg;
    vec4 fg;
    vec4 accent;
    vec4 accent2;
    float mode;      // 0 plain, 1 glow, 2 gradient, 3 contour, 4 grid
    float grain;     // 0..1
    float scale;     // 1 on screen; < 1 in thumbnails so details keep their proportions
};

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 3; i++) { v += a * vnoise(p); p = p * 2.03 + 17.1; a *= 0.45; }
    return v;
}

// Soft radial glow: quadratic falloff.
float glow(vec2 p, vec2 c, float r) {
    float t = clamp(1.0 - length(p - c) / r, 0.0, 1.0);
    return t * t;
}

// Dot grid: ~1.2px-radius dots every `step` px.
float dots(vec2 p, float step) {
    vec2 g = mod(p, step) - step * 0.5;
    return 1.0 - smoothstep(0.9, 1.8, length(g));
}

void main() {
    vec2 p = qt_TexCoord0 * res / scale;     // logical pixels, y down
    vec2 r = res / scale;
    vec3 col = bg.rgb;
    int m = int(mode + 0.5);

    if (m == 1) {
        // Glow: two soft light sources in opposite corners.
        col += accent.rgb * 0.18 * glow(p, vec2(r.x * 0.85, 0.0), r.x * 0.7);
        col += accent2.rgb * 0.10 * glow(p, vec2(0.0, r.y), r.x * 0.6);
    } else if (m == 2) {
        // Gradient: a slow vertical fade into a faint tint of the secondary accent.
        float t = p.y / r.y;
        col = mix(bg.rgb, mix(bg.rgb, accent2.rgb, 0.08), smoothstep(0.0, 0.5, t));
        col = mix(col, bg.rgb * 0.45, smoothstep(0.55, 1.0, t));
        col += accent.rgb * 0.04 * glow(p, vec2(r.x * 0.5, 0.0), r.x * 0.5);
    } else if (m == 3) {
        // Contour: topographic lines; every fifth one carries the secondary accent.
        float n = fbm(p / 760.0 + 3.7) * 16.0;
        float f = fract(n), w = fwidth(n);
        float line = 1.0 - smoothstep(0.0, w * 1.2, min(f, 1.0 - f));
        bool major = mod(floor(n + 0.5), 5.0) < 0.5;
        col = mix(col, major ? accent2.rgb : fg.rgb, (major ? 0.22 : 0.07) * line);
        col += accent.rgb * 0.07 * glow(p, vec2(r.x, r.y), r.x * 0.6);
    } else if (m == 4) {
        // Grid: an even dot grid fading toward the edges, one warm corner.
        float mask = 1.0 - smoothstep(0.0, length(r) * 0.6, length(p - r * 0.5));
        col = mix(col, fg.rgb, 0.17 * dots(p, 24.0) * mask);
        col += accent.rgb * 0.07 * glow(p, vec2(0.0, 0.0), r.x * 0.45);
    }

    // Vignette, then a static film grain.
    float v = length((qt_TexCoord0 - 0.5) * vec2(1.0, r.y / r.x));
    col *= 1.0 - 0.25 * smoothstep(0.35, 0.9, v);
    col += (hash(floor(qt_TexCoord0 * res)) - 0.5) * 0.045 * grain;

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
