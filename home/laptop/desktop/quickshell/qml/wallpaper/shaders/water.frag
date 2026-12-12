#version 440
// Still water seen from above, in the theme's colours: a dark gradient
// with slow drifting depth and faint caustic light.
// See ../Wallpaper.qml.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;          // px
    float time;        // s
    vec4 deep;         // shadowed water
    vec4 shallow;      // open water
    vec4 sky;          // sky reflected near the top
    vec4 light;        // caustics
};

const float TAU = 6.28318530718;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
    return v;
}

// The classic tiling water caustic: bright threads where light focuses.
float caustic(vec2 uv, float t) {
    vec2 p = mod(uv * TAU, TAU) - 250.0;
    vec2 i = p;
    float c = 1.0;
    float inten = 0.005;
    for (int n = 0; n < 4; n++) {
        float tt = t * (1.0 - (3.5 / float(n + 1)));
        i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
        c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / inten), p.y / (cos(i.y + tt) / inten)));
    }
    c /= 4.0;
    c = 1.17 - pow(c, 1.4);
    return pow(abs(c), 8.0);
}

void main() {
    vec2 p = qt_TexCoord0 * res;
    float t = time;

    vec2 uv = p / res.y;

    // Depth: slow drifting patches, darker towards the bottom.
    float depth = fbm(uv * 1.6 + vec2(t * 0.012, -t * 0.008));
    // Shadowed in the middle, lighter towards the bottom (like the old
    // wallpaper's foreground).
    float lift = smoothstep(0.45, 1.0, qt_TexCoord0.y) * 0.35;
    vec3 col = mix(deep.rgb, shallow.rgb, clamp(0.25 + depth * 0.85 + lift, 0.0, 1.0));

    // The sky reflects in the far water: a band across the top, bluest at
    // the edge, its lower edge wavering.
    float y = p.y / res.y + (noise(vec2(p.x / res.y * 3.0, t * 0.05)) - 0.5) * 0.03;
    col = mix(col, sky.rgb, smoothstep(0.48, 0.0, y) * 0.95);

    // Caustics, faint, a little stronger where the water is shallow.
    // (Warped, so the tiling pattern never visibly repeats.)
    vec2 warp = vec2(fbm(uv * 0.7 + 1.7), fbm(uv * 0.7 + 8.3)) - 0.5;
    float c = caustic(uv * 1.15 + warp * 0.9 + vec2(0.0, t * 0.004), t * 0.22);
    col += light.rgb * c * (0.10 + 0.10 * depth);

    // Vignette.
    vec2 v = qt_TexCoord0 - 0.5;
    col *= 1.0 - dot(v, v) * 0.12;

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
