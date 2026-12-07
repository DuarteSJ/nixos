#version 440
// Still water seen from above, in the theme's colours: a dark gradient
// with slow drifting depth, faint caustic light, and up to eight ripples
// (from clicks) that bend the light and catch a highlight on their crest.
// The water is one endless plane: `pan` slides the view along it (one
// screen width per workspace), and ripples live on the plane, not the
// screen.  See ../Water.qml.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;          // px
    float time;        // s
    float pan;         // px: where along the plane the screen looks
    vec4 deep;         // shadowed water
    vec4 shallow;      // open water
    vec4 sky;          // sky reflected near the top
    vec4 light;        // caustics
    vec4 crest;        // ripple highlights
    // Ripples: x, y (px, on the plane), start time (s), strength (0 = unused).
    vec4 r0; vec4 r1; vec4 r2; vec4 r3;
    vec4 r4; vec4 r5; vec4 r6; vec4 r7;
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

// One ripple: a short wave train travelling outwards and fading.
// Returns its slope (xy) at p; z = crest brightness.
vec3 ripple(vec2 p, vec4 r) {
    if (r.w <= 0.0) return vec3(0.0);
    float age = time - r.z;
    if (age < 0.0 || age > 3.5) return vec3(0.0);
    vec2 d = p - r.xy;
    float dist = length(d);
    float front = age * 190.0;
    float x = dist - front;
    float w = 26.0 + age * 14.0;
    float env = exp(-(x * x) / (w * w)) * exp(-age * 1.15) * r.w;
    float k = 0.11;
    float h = sin(x * k) * env;
    float dh = (k * cos(x * k) - sin(x * k) * 2.0 * x / (w * w)) * env;
    vec2 dir = dist > 0.001 ? d / dist : vec2(0.0);
    return vec3(dir * dh, max(0.0, h));
}

void main() {
    vec2 p = qt_TexCoord0 * res + vec2(pan, 0.0);     // on the plane
    float t = time;

    vec3 rp = ripple(p, r0) + ripple(p, r1) + ripple(p, r2) + ripple(p, r3)
            + ripple(p, r4) + ripple(p, r5) + ripple(p, r6) + ripple(p, r7);
    vec2 slope = rp.xy;

    // Light refracts through the surface: ripples shift what's seen below.
    vec2 q = p + slope * 38.0;
    vec2 uv = q / res.y;

    // Depth: slow drifting patches, darker towards the bottom.
    float depth = fbm(uv * 1.6 + vec2(t * 0.012, -t * 0.008));
    // Shadowed in the middle, lighter towards the bottom (like the old
    // wallpaper's foreground).
    float lift = smoothstep(0.45, 1.0, qt_TexCoord0.y) * 0.35;
    vec3 col = mix(deep.rgb, shallow.rgb, clamp(0.25 + depth * 0.85 + lift, 0.0, 1.0));

    // The sky reflects in the far water: a band across the top, bluest at
    // the edge, wobbling with the ripples (q, not p).
    float y = q.y / res.y + (noise(vec2(q.x / res.y * 3.0, t * 0.05)) - 0.5) * 0.03;
    col = mix(col, sky.rgb, smoothstep(0.48, 0.0, y) * 0.95);

    // Caustics, faint, a little stronger where the water is shallow.
    // (Warped, so the tiling pattern never visibly repeats.)
    vec2 warp = vec2(fbm(uv * 0.7 + 1.7), fbm(uv * 0.7 + 8.3)) - 0.5;
    float c = caustic(uv * 1.15 + warp * 0.9 + vec2(0.0, t * 0.004), t * 0.22);
    col += light.rgb * c * (0.10 + 0.10 * depth);

    // Ripple crests catch the light; their slopes shade the water a touch.
    col += crest.rgb * pow(rp.z, 1.6) * 0.22;
    col *= 1.0 + dot(slope, vec2(-0.6, -0.8)) * 1.8;

    // Vignette.
    vec2 v = qt_TexCoord0 - 0.5;
    col *= 1.0 - dot(v, v) * 0.12;

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
