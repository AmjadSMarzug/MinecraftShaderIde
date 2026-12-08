#version 330
#extension GL_ARB_separate_shader_objects : require

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
#include <minecraft:fog.glsl>
#endif

#include <minecraft:dynamictransforms.glsl>
#include <minecraft:oit.glsl>

uniform sampler2D Sampler0;

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
layout(location = 0) in float sphericalVertexDistance;
layout(location = 1) in float cylindricalVertexDistance;
#endif

layout(location = 2) in vec4 vertexColor;
layout(location = 3) in vec2 texCoord0;

// rpai-merge:begin fragment-declarations v2
layout(location = 4) in vec4 rawColor;
layout(location = 5) in vec4 rtxA0;
layout(location = 6) in vec4 rtxA2;
layout(location = 7) in vec4 rtxW;
layout(location = 8) flat in vec3 rtxFlat;
#include <minecraft:globals.glsl>
// rpai-merge:end fragment-declarations
// rpai-merge:begin fragment-vanilla v2
// #include <minecraft:dynamictransforms.glsl>
// #include <minecraft:oit.glsl>
// uniform sampler2D Sampler0;
// layout(location = 2) in vec4 vertexColor;
// layout(location = 3) in vec2 texCoord0;
// rpai-merge:end fragment-vanilla

#ifndef OIT_ALPHA_ONLY
layout(location = 0) out vec4 fragColor;
#endif

vec4 calculateFinalColor(vec4 color) {
    #ifdef OIT_ACCUMULATE
    color = sampleColorForAccumulation(color);
    #endif

    #if !defined(IS_SEE_THROUGH) && !defined(IS_GUI)

    #ifdef OIT_ACCUMULATE
    vec4 fogColor = vec4(FogColor.rgb * color.a, FogColor.a);
    #else
    vec4 fogColor = FogColor;
    #endif

    color = apply_fog(color, sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd, fogColor);
    #endif

    return color;
}

// Vanilla's own, untouched below this line. Called by our main when the
// gate says a fragment is not one of ours — which is nearly all of them.
void rpe_vanilla_main() {
    #ifdef IS_GRAYSCALE
    vec4 texColor = texture(Sampler0, texCoord0).rrrr;
    #else
    vec4 texColor = texture(Sampler0, texCoord0);
    #endif

    vec4 color = texColor * vertexColor * ColorModulator;

    if (color.a < 0.1) {
        discard;
    }

    #ifdef OIT_ALPHA_ONLY
    executeAlphaOnlyPhase(gl_FragCoord.z, color.a);
    #else
    fragColor = calculateFinalColor(color);
    #endif
}

// rpai-merge:begin fragment-epilogue v2
// rpai-merge:renames main rpe_vanilla_main

const float SIG_R = 0.996078;
const float SIG_B = 0.003922;
const float TOL = 0.001961;

// --- primitives -------------------------------------------------------------

float sdCircle(vec2 p, float r) {
    return length(p) - r;
}

// Outer radius r, wall thickness t growing inward.
float sdRing(vec2 p, float r, float t) {
    float mid = r - t * 0.5;
    return abs(length(p) - mid) - t * 0.5;
}

float sdBox(vec2 p, vec2 b) {
    vec2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// A box inset by the corner radius, then grown back out by it — which is what
// makes the corners round without a separate case.
float sdRoundedBox(vec2 p, vec2 b, float r) {
    r = min(r, min(b.x, b.y));
    return sdBox(p, b - vec2(r)) - r;
}

float sdRegularPolygon(vec2 p, float r, float n) {
    float an = 3.141592653589793 / n;
    vec2 acs = vec2(cos(an), sin(an));
    float bn = mod(atan(p.x, p.y), 2.0 * an) - an;
    p = length(p) * vec2(cos(bn), abs(sin(bn)));
    p -= r * acs;
    p.y += clamp(-p.y, 0.0, r * acs.y);
    return length(p) * sign(p.x);
}

// --- operators --------------------------------------------------------------

float opUnion(float a, float b) { return min(a, b); }
float opSubtract(float a, float b) { return max(a, -b); }
float opIntersect(float a, float b) { return max(a, b); }

// The polynomial smooth-min. `h` is also what the caller blends colour by, so
// the seam between two shapes carries a blend of their two colours rather than
// a hard switch at the midpoint.
float opSmoothUnion(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / max(k, 0.0001), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

float smoothUnionBlend(float a, float b, float k) {
    return clamp(0.5 + 0.5 * (b - a) / max(k, 0.0001), 0.0, 1.0);
}

vec2 rotate2d(vec2 p, float degrees) {
    float a = radians(degrees);
    float s = sin(a);
    float c = cos(a);
    return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}



void dispatch(int id, vec2 cell, vec2 sub, out float d, out vec3 col, out float a) {
    d = 1e6;
    col = vec3(0.0);
    a = 0.0;
}

// ---- Text effects. See Studio's lib/shaders/text-effect.ts. ----
const float rtx_PI = 3.14159265;

struct rtx_Fx {
    vec2 p;     // where in the letter this pixel is, in the letter's own pixels:
                // 0..8 across and down (y DOWN), continuous. Outside 0..8 in
                // the room the effect asked for (pad).
    vec2 q;     // floor(p) + 0.5: the centre of the letter-pixel p is in.
                // Use it for anything that should look like pixel art.
    vec2 size;  // the letter's bitmap, in pixels: vec2(8.0) for the game's font.
    vec2 o;     // the letter's top-left on screen, in letter-pixels. ONE value
                // per letter, so it is the key for anything per-letter: a
                // phase (sin(t - o.x * 0.3)), a random choice (rtx_h2(o)).
    vec2 g;     // o + p: this pixel's place on screen, for a pattern that runs
                // across the whole word (a gradient, rain, a liquid surface).
    float t;    // seconds. Loops after 20 minutes.
    float w;    // how wide the inked part of the letter is (1..8): an "i" is 1,
                // an "m" is 5. For centring a turn, a squash or a fill.
};

vec2 rtxRA;
vec2 rtxRS;
vec2 rtxAt;

// The letter's alpha at letter-pixel p, 0 outside the letter. Bounded by the
// letter's own rectangle in the atlas, so it never reads the next glyph rtx_over.
float rtx_G(vec2 p) {
    if (p.x < 0.0 || p.y < 0.0 || p.x >= rtxRS.x || p.y >= rtxRS.y) return 0.0;
    return texture(Sampler0, (rtxRA + floor(p) + 0.5) / rtxAt).a;
}

// The most of the four neighbours, and of all eight.
float rtx_N4(vec2 p) {
    return max(max(rtx_G(p + vec2(1.0, 0.0)), rtx_G(p - vec2(1.0, 0.0))),
               max(rtx_G(p + vec2(0.0, 1.0)), rtx_G(p - vec2(0.0, 1.0))));
}

float rtx_N8(vec2 p) {
    float m = rtx_N4(p);
    m = max(m, max(rtx_G(p + vec2(1.0, 1.0)), rtx_G(p - vec2(1.0, 1.0))));
    return max(m, max(rtx_G(p + vec2(1.0, -1.0)), rtx_G(p + vec2(-1.0, 1.0))));
}

// How far p is from the nearest inked pixel, up to 3 away (9.0 past that).
float rtx_inkDist(vec2 p) {
    float d = 9.0;
    vec2 base = floor(p);
    for (int y = -3; y <= 3; y++) {
        for (int x = -3; x <= 3; x++) {
            vec2 c = base + vec2(float(x), float(y));
            if (rtx_G(c + 0.5) > 0.5) {
                vec2 e = max(abs(p - (c + 0.5)) - 0.5, 0.0);
                d = min(d, length(e));
            }
        }
    }
    return d;
}

// Hashes, 0..1.
float rtx_h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float rtx_h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float rtx_h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

// Smooth value noise, and four octaves of it.
float rtx_vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 u = fract(p);
    u = u * u * (3.0 - 2.0 * u);
    return mix(mix(rtx_h2(i), rtx_h2(i + vec2(1.0, 0.0)), u.x), mix(rtx_h2(i + vec2(0.0, 1.0)), rtx_h2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float rtx_fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * rtx_vnoise(p);
        p = p * 2.03 + vec2(1.7, 9.2);
        a *= 0.5;
    }
    return v;
}

vec3 rtx_hsv(float h, float s, float v) {
    vec3 k = clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
    return v * mix(vec3(1.0), k, s);
}

// a drawn rtx_over b. Neither premultiplied.
vec4 rtx_over(vec4 a, vec4 b) {
    float o = a.a + b.a * (1.0 - a.a);
    if (o <= 0.0) return vec4(0.0);
    return vec4((a.rgb * a.a + b.rgb * b.a * (1.0 - a.a)) / o, o);
}

// A letter in one colour rtx_over the game's own kind of shadow: a quarter of the
// colour, one pixel down and right. sa is the letter's alpha one pixel up-left.
vec4 rtx_inkShadow(vec3 c, float a, float sa) {
    return rtx_over(vec4(c, a), vec4(c * 0.25, sa));
}

// ---- Toxic Text Effect (text effect 1) ----
vec4 rtx0_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    vec2 g = floor(f.g);
    vec3 c = mix(vec3(0.74, 1.0, 0.25), vec3(0.25, 0.62, 0.08), f.q.y / f.size.y);
    vec2 bp = vec2(f.g.x, f.g.y + f.t * 5.0);
    vec2 cell = floor(bp / 4.0);
    vec2 cen = cell * 4.0 + 1.0 + floor(vec2(rtx_h2(cell + 1.3), rtx_h2(cell + 2.7)) * 2.0) + 0.5;
    float dd = length(floor(bp) + 0.5 - cen);
    if (rtx_h2(cell) > 0.5 && dd < 1.2) c = dd < 0.6 ? vec3(0.95, 1.0, 0.75) : mix(c, vec3(0.9, 1.0, 0.6), 0.6);
    vec4 col = vec4(c, a);
    if (a < 0.5 && rtx_G(f.p + vec2(0.0, 1.0)) + rtx_G(f.p + vec2(0.0, 2.0)) + rtx_G(f.p + vec2(0.0, 3.0)) > 0.5
        && rtx_h3(vec3(g, floor(f.t * 3.0))) > 0.93) {
        col = vec4(0.8, 1.0, 0.45, 0.85);
    }
    return rtx_over(col, vec4(0.5, 1.0, 0.1, rtx_N8(f.p) * (1.0 - a) * (0.28 + 0.1 * sin(f.t * 4.0))));
}

// ---- Electric Text Effect (text effect 2) ----
vec4 rtx1_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    float inner = min(min(rtx_G(f.p + vec2(1.0, 0.0)), rtx_G(f.p - vec2(1.0, 0.0))), min(rtx_G(f.p + vec2(0.0, 1.0)), rtx_G(f.p - vec2(0.0, 1.0))));
    float flash = step(0.88, rtx_h1(floor(f.t * 7.0)));
    vec3 c = mix(vec3(0.85, 1.0, 1.0), vec3(0.3, 0.75, 1.0), a * (1.0 - inner));
    vec4 col = vec4(mix(c, vec3(1.0), flash * 0.6), a);
    float d = rtx_inkDist(f.p);
    if (a < 0.5 && d < 3.0) {
        float k = floor(f.t * 14.0);
        float n = rtx_vnoise(floor(f.g) * 0.55 + vec2(k * 3.7, k * 1.3));
        float line = step(0.5, 1.0 - smoothstep(0.0, 0.06, abs(n - 0.5)));
        col = rtx_over(col, vec4(0.75, 0.95, 1.0, line * (1.0 - d / 3.0)));
        col = rtx_over(col, vec4(0.3, 0.6, 1.0, exp(-d * 1.5) * (0.35 + flash * 0.3)));
    }
    return col;
}

// ---- Party Text Effect (text effect 3) ----
vec4 rtx2_effect(rtx_Fx f) {
    float hid = rtx_h2(f.o);
    float ph = fract(f.t * 1.4 + hid);
    float hop = ph < 0.3 ? sin(ph / 0.3 * rtx_PI) : 0.0;
    vec2 src = f.p + vec2(0.0, floor(hop * 3.0 + 0.5));
    vec4 col = rtx_inkShadow(rtx_hsv(fract(hid + f.t * 0.5), 0.7, 1.0), rtx_G(src), rtx_G(f.p - 1.0));
    vec2 fall = vec2(f.g.x + floor(sin(f.t * 2.0 + floor(f.g.x / 3.0)) * 1.0), f.g.y - f.t * 9.0);
    vec2 cell = floor(fall / 3.0);
    if (rtx_h2(cell) > 0.88 && floor(mod(fall.x, 3.0)) == 1.0 && floor(mod(fall.y, 3.0)) == 1.0 && f.p.y < 2.0) {
        float fade = clamp((f.p.y + 6.0) / 3.0, 0.0, 1.0);
        col = rtx_over(col, vec4(rtx_hsv(rtx_h2(cell + 1.7), 0.75, 1.0), fade));
    }
    return col;
}

// ---- Ghost Text Effect (text effect 4) ----
vec2 rtx3_ghostAt(float t, float x) {
    return vec2(sin(t * 2.4 + x * 0.12) * 2.5, cos(t * 1.9 + x * 0.1) * 1.2);
}
vec4 rtx3_effect(rtx_Fx f) {
    vec4 col = vec4(0.0);
    for (int i = 3; i >= 1; i--) {
        float a = rtx_G(f.p - rtx3_ghostAt(f.t - float(i) * 0.09, f.o.x)) * (0.42 - float(i) * 0.1);
        col = rtx_over(vec4(0.55, 0.85, 1.0, a), col);
    }
    return rtx_over(vec4(0.9, 1.0, 1.0, rtx_G(f.p - rtx3_ghostAt(f.t, f.o.x)) * 0.92), col);
}

// ---- Jelly Text Effect (text effect 5) ----
vec4 rtx4_effect(rtx_Fx f) {
    float k = sin(f.t * 6.0 - f.o.x * 0.4) * 0.22;
    vec2 sc = vec2(1.0 + k, 1.0 - k);
    vec2 c = vec2(f.w * 0.5, f.size.y);
    vec2 src = c + (f.p - c) / sc;
    vec2 ssrc = c + (f.p - 1.0 - c) / sc;
    vec3 col = rtx_G(src - vec2(0.0, 1.0)) < 0.5 ? vec3(1.0, 0.82, 0.94) : vec3(1.0, 0.45, 0.78);
    return rtx_inkShadow(col, rtx_G(src), rtx_G(ssrc));
}

// ---- Candy Marshmellow Text (text effect 6) ----
float rtx5_candyBox(vec2 p) {
    vec2 b = abs(p) - vec2(0.23);
    return length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.46;
}

vec3 rtx5_mallowEdges(vec2 p) {
    vec2 cell = floor(p);
    vec3 d = vec3(12.0);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 c = cell + vec2(float(x), float(y)) + 0.5;
            if (rtx_G(c) > 0.5) {
                vec2 v = p - c;
                d = min(d, vec3(rtx5_candyBox(v), rtx5_candyBox(v - vec2(0.10, 0.27)), rtx5_candyBox(v + vec2(0.08, 0.28))));
            }
        }
    }
    return d;
}
vec4 rtx5_effect(rtx_Fx f) {
    float phase = f.t * 2.0 * rtx_PI / 4.0 - f.o.x * 0.19;
    float lift = 0.32 * sin(phase);
    float stretch = 1.0 + 0.025 * sin(phase);
    vec2 p = f.p;
    p.y = (p.y - 7.0 - lift) / stretch + 7.0;
    p.x = (p.x - f.w * 0.5) * stretch + f.w * 0.5;
    vec3 edge = rtx5_mallowEdges(p);
    float a = 1.0 - smoothstep(-0.035, 0.045, edge.x);
    float rim = 1.0 - smoothstep(0.18, 0.27, edge.x);
    float shadow = rtx_G(p - vec2(0.7, 0.9));
    vec4 col = vec4(0.25, 0.12, 0.21, shadow * 0.8);
    col = rtx_over(vec4(0.48, 0.25, 0.37, rim), col);
    float ribbon = sin((f.o.x + p.x) * 0.55 + p.y * 0.85 - f.t * rtx_PI / 4.0);
    float pink = smoothstep(-0.45, 0.50, ribbon);
    vec3 cream = vec3(1.0, 0.95, 0.86);
    vec3 rose = vec3(1.0, 0.65, 0.78);
    vec3 candy = mix(cream, rose, pink * 0.90);
    float upper = smoothstep(-0.18, 0.12, edge.y);
    float lower = smoothstep(-0.18, 0.12, edge.z);
    candy = mix(candy, vec3(0.88, 0.43, 0.60), lower * 0.35);
    candy = mix(candy, vec3(1.0, 0.99, 0.94), upper * 0.72);
    float sweep = mod(f.o.x + p.x + p.y * 0.6 - f.t * 12.0, 60.0);
    candy = mix(candy, vec3(1.0, 0.99, 0.96), (1.0 - smoothstep(0.0, 2.0, abs(sweep - 5.0))) * 0.22);
    col = rtx_over(vec4(candy, a), col);
    float key = rtx_h2(f.o + 9.3);
    if (key > 0.68) {
        float tw = pow(0.5 + 0.5 * sin(f.t * rtx_PI + key * 6.0), 3.0);
        vec2 sp = vec2(f.w * key, -0.45 + sin(phase + 1.0) * 0.30);
        vec2 delta = abs(f.p - sp);
        float crystal = 1.0 - smoothstep(0.34, 0.43, delta.x + delta.y);
        col = rtx_over(vec4(1.0, 0.83, 0.91, crystal * tw * 0.85), col);
    }
    return col;
}
// ---- Spin Text Effect (text effect 7) ----
vec4 rtx6_effect(rtx_Fx f) {
    
    float ph = fract(f.t * 0.45 - f.o.x * 0.012);
    float a = ph < 0.3 ? smoothstep(0.0, 1.0, ph / 0.3) * 2.0 * rtx_PI : 0.0;
    vec2 c = vec2(f.w * 0.5, 4.0);
    mat2 r = mat2(cos(a), -sin(a), sin(a), cos(a));
    vec2 src = c + r * (f.p - c);
    vec2 ssrc = c + r * (f.p - 1.0 - c);
    return rtx_inkShadow(vec3(1.0, 0.86, 0.45), rtx_G(src), rtx_G(ssrc));
}

// ---- Digital Rain (text effect 8) ----
vec4 rtx7_effect(rtx_Fx f) {
    vec2 g = floor(f.g);
    float sp = 7.0 + 9.0 * rtx_h1(g.x * 1.31);
    float head = mod(f.t * sp + rtx_h1(g.x * 7.7) * 40.0, 24.0);
    float dy = mod(head - g.y, 24.0);
    float br = dy < 1.0 ? 1.4 : exp(-dy * 0.28);
    float a = rtx_G(f.p);
    vec3 c = br > 1.0 ? vec3(0.85, 1.0, 0.88) : mix(vec3(0.1, 0.42, 0.14), vec3(0.4, 1.0, 0.5), br);
    return rtx_over(vec4(c, a), vec4(0.1, 0.9, 0.3, rtx_N8(f.p) * (1.0 - a) * 0.22 * min(br, 1.0)));
}

// ---- Sunset Text Effect (text effect 9) ----
vec3 rtx8_grad3(float s, vec3 a, vec3 b, vec3 c) {
    s = fract(s) * 3.0;
    return s < 1.0 ? mix(a, b, s) : s < 2.0 ? mix(b, c, s - 1.0) : mix(c, a, s - 2.0);
}
vec4 rtx8_effect(rtx_Fx f) {
    vec3 c = rtx8_grad3(floor(f.g.x) * 0.011 - f.t * 0.12,
                   vec3(1.0, 0.56, 0.22), vec3(1.0, 0.27, 0.56), vec3(0.62, 0.32, 1.0));
    c = mix(c, vec3(1.0), (1.0 - f.q.y / f.size.y) * 0.2);
    return rtx_inkShadow(c, rtx_G(f.p), rtx_G(f.p - 1.0));
}

// ---- Glitch Text Effect (text effect 10) ----
vec4 rtx9_effect(rtx_Fx f) {
    float k = floor(f.t * 14.0);
    float burst = step(0.5, rtx_h1(floor(f.t * 2.5) * 1.37));
    float band = floor(f.g.y / 2.0);
    float sh = (rtx_h2(vec2(band, k)) - 0.5) * 7.0 * burst * step(0.6, rtx_h2(vec2(band * 3.1, k + 1.0)));
    vec2 src = f.p - vec2(floor(sh + 0.5), 0.0);
    float sp = 1.0 + burst;
    float r = rtx_G(src + vec2(sp, 0.0));
    float gg = rtx_G(src);
    float b = rtx_G(src - vec2(sp, 0.0));
    float al = max(max(r, gg), b);
    vec3 c = vec3(max(r, gg * 0.95), gg, max(b, gg));
    if (burst > 0.5 && rtx_h3(vec3(floor(f.g), k)) > 0.975) { c = vec3(1.0); al = 1.0; }
    return rtx_over(vec4(c, al), vec4(0.0, 0.0, 0.0, rtx_G(f.p - 1.0) * 0.6));
}

// ---- Starlight Text Effect (text effect 11) ----
vec4 rtx10_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    vec2 g = floor(f.g);
    float n = rtx_fbm(g * 0.12 + vec2(f.t * 0.06, f.t * 0.02));
    float m = rtx_vnoise(g * 0.2 - vec2(f.t * 0.1, 0.0));
    vec3 c = mix(vec3(0.3, 0.18, 0.7), vec3(0.62, 0.5, 1.0), smoothstep(0.3, 0.75, n));
    c = mix(c, vec3(1.0, 0.5, 0.85), smoothstep(0.5, 0.85, m) * 0.75);
    float s = rtx_h2(g);
    if (s > 0.9) c = mix(c, vec3(1.0), 0.5 + 0.5 * sin(f.t * 3.0 + s * 60.0));
    vec4 col = rtx_over(vec4(c, a), vec4(0.04, 0.0, 0.1, rtx_N4(f.p) * (1.0 - a)));
    return rtx_over(col, vec4(0.62, 0.42, 1.0, exp(-rtx_inkDist(f.p) * 0.9) * (1.0 - col.a) * 0.45));
}

// ---- Water (text effect 12) ----

float rtx11_tankSurface(rtx_Fx f, float level, float speed) {
    float x = f.o.x + f.q.x;
    return f.size.y * (1.0 - level)
         + sin(x * 0.55 - f.t * speed) * 0.7
         + sin(x * 0.23 + f.t * speed * 0.6) * 0.5;
}
vec4 rtx11_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    float surf = rtx11_tankSurface(f, 0.56 + 0.06 * sin(f.t * 0.9), 3.2);
    float depth = f.q.y - surf;
    vec3 c;
    if (depth < 0.0) {
        c = rtx_G(f.p - vec2(0.0, 1.0)) < 0.5 ? vec3(0.44, 0.47, 0.56) : vec3(0.27, 0.29, 0.37);
    } else {
        c = mix(vec3(0.16, 0.5, 0.98), vec3(0.06, 0.24, 0.72), clamp(depth / 5.0, 0.0, 1.0));
        if (depth < 1.0) c = vec3(0.42, 0.74, 1.0);
        
        float k = rtx_vnoise(vec2((f.o.x + f.q.x) * 0.5 + f.t * 0.8, f.q.y * 0.7 - f.t * 0.5));
        if (depth >= 1.0 && k > 0.72) c = mix(c, vec3(0.5, 0.8, 1.0), 0.45);
        if (depth >= 1.0 && rtx_h3(vec3(floor(f.g.x), floor(f.g.y + f.t * 3.0), 2.0)) > 0.95) c = vec3(0.75, 0.9, 1.0);
    }
    return rtx_over(vec4(c, a), vec4(0.03, 0.04, 0.08, rtx_G(f.p - 1.0) * 0.85));
}

// ---- Neon Text Effect (text effect 13) ----
vec4 rtx12_effect(rtx_Fx f) {
    float k = floor(f.t * 9.0);
    float on = step(0.1, rtx_h1(k * 0.37 + floor(f.o.y)));
    if (rtx_h2(f.o) > 0.8) on *= step(0.45, rtx_h1(k * 1.7 + f.o.x));
    float core = rtx_G(f.p);
    vec3 tube = vec3(1.0, 0.31, 0.85);
    vec4 col = vec4(tube, exp(-rtx_inkDist(f.p) * 1.1) * 0.7 * on * (1.0 - core));
    vec3 cc = on > 0.5 ? mix(vec3(1.0, 0.86, 0.97), tube, 0.25) : tube * 0.35;
    return rtx_over(vec4(cc, core), col);
}

// ---- Shake Text Effect (text effect 14) ----
vec4 rtx13_effect(rtx_Fx f) {
    float k = floor(f.t * 16.0);
    vec2 j = vec2(rtx_h3(vec3(f.o, k)), rtx_h3(vec3(f.o + 17.0, k))) - 0.5;
    vec2 src = f.p - floor(j * 2.6 + 0.5);
    vec3 c = mix(vec3(1.0, 0.33, 0.33), vec3(1.0, 0.68, 0.5), step(0.86, rtx_h3(vec3(f.o, k + 3.0))));
    return rtx_inkShadow(c, rtx_G(src), rtx_G(src - 1.0));
}

// ---- Bobbing Letters (text effect 15) ----
vec4 rtx14_effect(rtx_Fx f) {
    float y = sin(f.t * 4.0 - f.o.x * 0.33) * 1.75;
    vec2 src = f.p + vec2(0.0, y);
    return rtx_inkShadow(vec3(0.50, 0.91, 1.0), rtx_G(src), rtx_G(src - 1.0));
}

// ---- Flag Text Effect (text effect 16) ----
float rtx15_flagY(float x, float t) { return sin(x * 0.28 - t * 6.0) * 1.2; }
vec4 rtx15_effect(rtx_Fx f) {
    float x = f.o.x + f.q.x;
    vec2 src = vec2(f.p.x, f.p.y + rtx15_flagY(x, f.t));
    vec2 ssrc = vec2(f.p.x - 1.0, f.p.y - 1.0 + rtx15_flagY(x - 1.0, f.t));
    float shade = 0.82 + 0.28 * cos(x * 0.28 - f.t * 6.0);
    return rtx_inkShadow(min(vec3(1.0, 0.34, 0.3) * shade, 1.0), rtx_G(src), rtx_G(ssrc));
}

// ---- Frostbite (text effect 17) ----
vec4 rtx16_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    vec2 g = floor(f.g);
    vec3 c = mix(vec3(0.9, 0.98, 1.0), vec3(0.45, 0.75, 0.95), f.q.y / f.size.y);
    c *= 0.9 + 0.2 * rtx_h2(g);
    c = mix(c, vec3(1.0), a * (1.0 - rtx_G(f.p - vec2(0.0, 1.0))));
    vec4 col = vec4(min(c, 1.0), a);
    float hc = rtx_h2(vec2(g.x, 3.7));
    float up1 = rtx_G(f.p - vec2(0.0, 1.0));
    float up2 = rtx_G(f.p - vec2(0.0, 2.0));
    float ice = (1.0 - a) * (up1 * step(0.5, hc) * 0.85 + (1.0 - up1) * up2 * step(0.8, hc) * 0.6);
    col = rtx_over(col, vec4(0.75, 0.92, 1.0, ice));
    col = rtx_over(col, vec4(0.08, 0.2, 0.36, rtx_N4(f.p) * (1.0 - a) * (1.0 - ice) * 0.75));
    float clock = f.t * 0.9 + rtx_h2(f.o) * 7.0;
    float k = floor(clock);
    if (rtx_h3(vec3(f.o, k)) > 0.6) {
        vec2 sp = vec2(floor(rtx_h3(vec3(f.o, k + 1.0)) * max(f.w, 1.0)), floor(rtx_h3(vec3(f.o, k + 2.0)) * 7.0)) + 0.5;
        float sz = floor(sin(fract(clock) * rtx_PI) * 2.0);
        vec2 d = abs(f.q - sp);
        if ((d.x < 0.5 && d.y <= sz) || (d.y < 0.5 && d.x <= sz)) col = rtx_over(vec4(1.0), col);
    }
    return col;
}

// ---- Dissolve Text Effect (text effect 18) ----
float rtx17_dsMoment(vec2 key) { return 0.6 + rtx_h2(key) * 1.4; }
float rtx17_dsBack(vec2 key) { return 3.6 + rtx_h2(key + 31.0) * 0.8; }
vec4 rtx17_effect(rtx_Fx f) {
    float u = fract(f.t / 5.0 - f.o.x * 0.002) * 5.0;
    vec2 base = floor(f.o);
    vec2 q = floor(f.p);
    float a = rtx_G(f.p);
    float m = rtx17_dsMoment(base + q);
    float back = rtx17_dsBack(base + q);
    vec4 col = vec4(0.0);
    if (a > 0.5 && (u < m || u > back)) {
        float hot = u < m ? 1.0 - smoothstep(0.0, 0.3, m - u) : 1.0 - smoothstep(0.0, 0.25, u - back);
        col = vec4(mix(vec3(0.89, 0.8, 1.0), vec3(1.0, 0.55, 1.0), hot), 1.0);
    }
    for (int k = 1; k <= 9; k++) {
        for (int dx = -1; dx <= 1; dx++) {
            vec2 src = q + vec2(float(dx), float(k));
            if (rtx_G(src + 0.5) < 0.5) continue;
            float sm = rtx17_dsMoment(base + src);
            if (u <= sm || u >= rtx17_dsBack(base + src)) continue;
            float age = u - sm;
            float sway = floor(sin(age * 4.0 + rtx_h2(base + src) * 6.0) + 0.5);
            if (floor(age * 5.0) == float(k) && sway == float(-dx)) {
                col = rtx_over(col, vec4(mix(vec3(1.0, 0.7, 1.0), vec3(0.42, 0.18, 1.0), age / 1.8), 1.0 - age / 2.0));
            }
        }
    }
    return rtx_over(col, vec4(0.1, 0.03, 0.2, rtx_G(f.p - 1.0) * (u < m ? 0.8 : 0.0)));
}

// ---- Rainbow Text Effect (text effect 19) ----
vec4 rtx18_effect(rtx_Fx f) {
    vec3 c = rtx_hsv(fract(floor(f.g.x) * 0.02 - f.t * 0.35), 0.62, 1.0);
    return rtx_inkShadow(c, rtx_G(f.p), rtx_G(f.p - 1.0));
}

// ---- Decrypting Text Effect (text effect 20) ----
vec4 rtx19_effect(rtx_Fx f) {
    float u = fract(f.t / 4.5) * 4.5;
    float at = 0.4 + mod(f.o.x, 160.0) * 0.016;
    if (u > at && u < 3.9) {
        float flash = 1.0 - smoothstep(0.0, 0.25, u - at);
        return rtx_inkShadow(mix(vec3(0.85, 1.0, 0.9), vec3(1.0), flash), rtx_G(f.p), rtx_G(f.p - 1.0));
    }
    
    float k = floor(f.t * 15.0);
    bool box = f.q.x < max(f.w, 3.0) && f.q.y > 1.0 && f.q.y < 7.0;
    float on = box && rtx_h3(vec3(floor(f.p) + f.o * 1.37, k)) > 0.62 ? 1.0 : 0.0;
    return vec4(0.3, 0.95, 0.5, on * 0.9);
}

// ---- Slime Drip Text (text effect 21) ----
float rtx20_oozeMask(vec2 q, float col, float root, float len, float phase, float wide) {
    float live = step(0.0, root);
    float stem = step(abs(q.x - col), 0.1) * step(root + 1.0, q.y) * step(q.y, root + len);
    float tip = step(abs(q.y - root - len), 0.1) * step(abs(q.x - col - 0.5 * wide), 0.1 + 0.5 * wide);
    tip *= step(0.30, phase) * (1.0 - step(0.78, phase));
    float fall = clamp((phase - 0.78) / 0.22, 0.0, 1.0);
    float dropY = root + 4.0 + floor(4.0 * fall * fall);
    float drop = step(abs(q.x - col), 0.1) * step(abs(q.y - dropY), 0.1);
    drop *= step(0.78, phase) * (1.0 - smoothstep(0.94, 1.0, phase));
    return max(stem, max(tip, drop)) * live;
}
vec4 rtx20_effect(rtx_Fx f) {
    vec2 q = f.q;
    float seed = rtx_h2(f.o + vec2(19.0, 7.0));
    float col = floor((0.20 + seed * 0.65) * max(f.w, 1.0)) + 0.5;
    float root = -1.0;
    for (int j = 0; j < 8; j++) {
        float y = float(j) + 0.5;
        if (rtx_G(vec2(col, y)) > 0.5) root = y;
    }
    float phase = fract(f.t * 0.28 + seed);
    float len = 1.0 + floor(3.0 * smoothstep(0.0, 0.70, phase));
    if (phase >= 0.78) len = 1.0;
    float wide = step(3.0, f.w) * step(0.45, phase);
    float ink = rtx_G(q);
    float slime = rtx20_oozeMask(q, col, root, len, phase, wide);
    float a = max(ink, slime);
    float shadow = max(rtx_G(q - 1.0), rtx20_oozeMask(q - 1.0, col, root, len, phase, wide));
    float slimeSide = rtx20_oozeMask(q - vec2(1.0, 0.0), col, root, len, phase, wide);
    float flutter = 0.5 + 0.3 * sin(f.t * 6.2831853 + sin(f.t * 3.14159265)) + 0.2 * sin(f.t * 15.707963 + f.o.x * 0.19);
    float sputter = pow(max(0.0, sin(f.t * 3.14159265 + seed * 6.2831853)), 18.0);
    float light = 0.82 + 0.18 * flutter - 0.21 * sputter;
    float grad = clamp((q.y - 1.0) / 7.0, 0.0, 1.0);
    vec3 c = mix(vec3(0.64, 1.0, 0.10), vec3(0.19, 0.83, 0.025), grad);
    float upper = 1.0 - rtx_G(q - vec2(0.0, 1.0));
    c = mix(c, vec3(0.83, 1.0, 0.36), upper * 0.58);
    float gloss = sin((f.o.x + q.x) * 0.43 - f.t * 1.5707963 + q.y * 0.55);
    c = mix(c, vec3(0.89, 1.0, 0.52), smoothstep(0.91, 1.0, gloss) * 0.30);
    if (ink < 0.5) {
        c = vec3(0.24, 0.88, 0.035);
        if (q.y >= root + len || phase >= 0.78) c = vec3(0.57, 1.0, 0.11);
    }
    c *= light;
    float halo = rtx_N8(q);
    vec4 back = vec4(0.24, 0.77, 0.025, halo * (0.12 + flutter * 0.10));
    float rim = max(rtx_N4(q), slimeSide);
    back = rtx_over(vec4(0.012, 0.045, 0.008, max(rim * 0.93, shadow)), back);
    return rtx_over(vec4(c, a), back);
}
// ---- Coin Flip Text Effect (text effect 22) ----
vec4 rtx21_effect(rtx_Fx f) {
    float ph = fract(f.t * 0.5 - f.o.x * 0.012);
    float cs = cos(ph < 0.35 ? ph / 0.35 * 2.0 * rtx_PI : 0.0);
    float sx = max(abs(cs), 0.06);
    float cx = f.w * 0.5;
    float dx = (f.p.x - cx) / sx;
    float sdx = (f.p.x - 1.0 - cx) / sx;
    vec2 src = vec2(cx + (cs < 0.0 ? -dx : dx), f.p.y);
    vec2 ssrc = vec2(cx + (cs < 0.0 ? -sdx : sdx), f.p.y - 1.0);
    vec3 gold = mix(vec3(1.0, 0.94, 0.56), vec3(0.86, 0.55, 0.12), f.q.y / f.size.y);
    gold *= cs < 0.0 ? 0.62 : 1.0;
    gold = min(gold + (1.0 - sx) * 0.4, 1.0);
    return rtx_inkShadow(gold, rtx_G(src), rtx_G(ssrc));
}

// ---- Fire Text Effect (text effect 23) ----
vec4 rtx22_effect(rtx_Fx f) {
    vec2 q = f.q;
    float heat = 0.0;
    for (int k = 1; k <= 7; k++) {
        float fk = float(k);
        float wob = floor((rtx_vnoise(vec2((f.o.x + q.x) * 0.5, (q.y + fk) * 0.4 + f.t * 6.0)) - 0.5) * 2.6 + 0.5);
        heat = max(heat, rtx_G(vec2(q.x + wob, q.y + fk)) * (1.0 - fk / 8.0));
    }
    heat *= 0.45 + 0.75 * rtx_vnoise(vec2(floor(f.g.x) * 0.55, floor(f.g.y) * 0.5 + f.t * 8.0));
    float lv = floor(heat * 5.0);
    vec4 fire = lv >= 4.0 ? vec4(1.0, 0.97, 0.7, 1.0)
              : lv >= 3.0 ? vec4(1.0, 0.82, 0.24, 1.0)
              : lv >= 2.0 ? vec4(1.0, 0.52, 0.12, 1.0)
              : lv >= 1.0 ? vec4(0.82, 0.2, 0.08, 0.95)
              : heat > 0.08 ? vec4(0.25, 0.1, 0.08, 0.55) : vec4(0.0);
    float a = rtx_G(f.p);
    float fl = rtx_vnoise(vec2(floor(f.g.x) * 0.7, floor(f.g.y) * 0.7 + f.t * 5.0));
    vec3 body = mix(vec3(1.0, 0.98, 0.72), vec3(1.0, 0.62, 0.16), f.q.y / f.size.y);
    body = mix(body, vec3(1.0), step(0.72, fl) * 0.6);
    
    vec4 rim = vec4(0.24, 0.04, 0.0, rtx_N8(f.p) * (1.0 - a));
    return rtx_over(vec4(body, a), rtx_over(rim, fire));
}

// ---- Bloody Tremble (text effect 24) ----
vec4 rtx23_effect(rtx_Fx f) {
    float seed = rtx_h2(f.o);
    float tick = floor(f.t * 12.0);
    float shiver = smoothstep(0.2, 0.85, sin(f.t * 2.4 + seed * 6.28318));
    float jx = floor((rtx_h2(vec2(seed * 73.0, tick)) - 0.5) * (1.3 + shiver) + 0.5);
    float jy = floor((rtx_h2(vec2(seed * 91.0 + 7.0, tick)) - 0.5) * 1.55 + 0.5);
    vec2 src = f.p - vec2(jx, jy);
    vec2 q = floor(src) + 0.5;
    float a = rtx_G(src);
    float rim = rtx_N8(src);
    float trail = 0.0;
    float drop = 0.0;
    float shine = 0.0;
    float dripShadow = 0.0;
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float x = floor((0.23 + fi * 0.52) * max(f.w, 1.0)) + 0.5;
        float bottom = -1.0;
        for (int y = 0; y < 8; y++) {
            float yy = float(y) + 0.5;
            if (rtx_G(vec2(x, yy)) > 0.5) bottom = yy;
        }
        float cycle = fract(f.t * 0.29 + seed + fi * 0.47);
        float len = 0.6 + 3.6 * smoothstep(0.0, 0.76, cycle);
        float fade = 1.0 - smoothstep(0.73, 0.87, cycle);
        float yy = q.y - bottom;
        float stem = step(abs(q.x - x), 0.1) * step(0.5, yy) * step(yy, len) * fade;
        float fall = max(cycle - 0.76, 0.0) / 0.24;
        float beadY = bottom + 4.0 + fall * fall * 4.2;
        float bead = step(abs(q.x - x), 0.1) * step(abs(q.y - beadY), 0.75) * step(0.76, cycle);
        float shStem = step(abs(q.x - 1.0 - x), 0.1) * step(0.5, yy - 1.0) * step(yy - 1.0, len) * fade;
        float shBead = step(abs(q.x - 1.0 - x), 0.1) * step(abs(q.y - 1.0 - beadY), 0.75) * step(0.76, cycle);
        if (bottom >= 0.0 && (i == 0 || (f.w > 3.0 && seed > 0.38))) {
            trail = max(trail, stem);
            drop = max(drop, bead);
            dripShadow = max(dripShadow, max(shStem, shBead));
            shine = max(shine, stem * step(len - 1.2, yy));
        }
    }
    vec3 blood = mix(vec3(0.79, 0.018, 0.044), vec3(0.43, 0.003, 0.022), clamp((q.y - 1.0) / 7.0, 0.0, 1.0));
    float top = 1.0 - rtx_G(src - vec2(0.0, 1.0));
    blood = mix(blood, vec3(1.0, 0.09, 0.13), top * 0.68);
    float glint = sin((f.o.x + q.x) * 0.65 - f.t * 1.6 + q.y * 0.9);
    blood = mix(blood, vec3(1.0, 0.36, 0.34), top * smoothstep(0.90, 1.0, glint) * 0.68);
    vec4 col = vec4(0.055, 0.0, 0.009, max(max(rim * 0.96, rtx_G(src - 1.0)), dripShadow * 0.92));
    vec3 dripColor = mix(vec3(0.58, 0.005, 0.026), vec3(0.91, 0.043, 0.064), max(shine, drop) * 0.65);
    col = rtx_over(vec4(dripColor, max(trail, drop)), col);
    return rtx_over(vec4(blood, a), col);
}
// ---- Halloween Witch Magic (text effect 25) ----
vec4 rtx24_effect(rtx_Fx f) {
    vec2 q = f.q;
    vec2 world = f.o + q;
    float seed = rtx_h2(f.o);
    float a = rtx_G(q);
    float nearInk = rtx_N4(q);
    vec4 col = vec4(0.0);
    vec4 bubbles = vec4(0.0);

    
    if (q.y < 2.0) {
        float rise = clamp((1.5 - q.y) / 7.0, 0.0, 1.0);
        float curl = sin(q.y * 0.78 + f.t * 1.25 + seed * 6.28) * (0.45 + rise * 1.0);
        float center = f.w * 0.5 + curl;
        float width = max(0.9, f.w * 0.31) * (1.0 - rise * 0.48);
        float plume = 1.0 - smoothstep(0.25, 1.45, abs(q.x - center) / width);
        float mist = rtx_vnoise(vec2(world.x * 0.48 + curl * 0.2, q.y * 0.48 + f.t * 1.25));
        float wisps = plume * (0.35 + mist * 0.65) * (1.0 - smoothstep(0.25, 1.0, rise));
        vec3 smoke = mix(vec3(0.40, 0.12, 0.61), vec3(0.65, 0.35, 0.85), mist);
        smoke = mix(smoke, vec3(0.37, 0.78, 0.17), smoothstep(0.54, 0.79, mist) * 0.78);
        col = vec4(smoke, wisps * (seed > 0.22 ? 0.54 : 0.23));
    }

    
    for (int i = 0; i < 2; i++) {
        float k = float(i);
        float phase = fract(f.t * (0.19 + seed * 0.035) + seed + k * 0.5);
        float by = 3.0 - phase * 9.0;
        float bx = 0.5 + rtx_h2(f.o + vec2(k * 13.0, 4.0)) * max(f.w - 1.0, 0.0);
        bx += sin(phase * 6.28 + seed * 8.0 + k) * 0.65;
        vec2 delta = q - vec2(bx, by);
        float r = 0.65 + phase * 0.65;
        float dist = length(delta);
        float ring = 1.0 - smoothstep(0.26, 0.50, abs(dist - r));
        float fade = smoothstep(0.0, 0.15, phase) * (1.0 - smoothstep(0.76, 1.0, phase));
        vec3 bc = k < 0.5 ? vec3(0.51, 1.0, 0.12) : vec3(0.81, 0.40, 1.0);
        if (delta.x < 0.0 && delta.y < 0.0) bc = mix(bc, vec3(0.92, 1.0, 0.76), 0.65);
        bubbles = rtx_over(vec4(bc, ring * fade * 0.78), bubbles);
    }
    col = rtx_over(vec4(bubbles.rgb, bubbles.a * (q.y < 1.0 ? 1.0 : 0.0)), col);

    
    col = rtx_over(vec4(0.035, 0.008, 0.07, rtx_G(q - 1.0) * 0.95), col);
    col = rtx_over(vec4(0.09, 0.015, 0.15, nearInk * (1.0 - a)), col);
    float magic = sin(world.x * 0.19 + q.y * 0.49 - f.t * 1.25);
    float violet = smoothstep(-0.16, 0.63, magic);
    vec3 c = mix(vec3(0.35, 0.98, 0.055), vec3(0.72, 0.20, 1.0), violet);
    float upperEdge = 1.0 - rtx_G(q - vec2(0.0, 1.0));
    float lowerEdge = 1.0 - rtx_G(q + vec2(0.0, 1.0));
    c *= 1.0 - 0.20 * lowerEdge;
    vec3 highlight = mix(vec3(0.85, 1.0, 0.43), vec3(0.95, 0.62, 1.0), violet);
    c = mix(c, highlight, upperEdge * 0.65);
    float shimmer = pow(max(0.0, sin(world.x * 0.61 - q.y * 0.8 - f.t * 2.1)), 14.0);
    c = mix(c, mix(vec3(0.90, 1.0, 0.63), vec3(1.0, 0.81, 1.0), violet), shimmer * 0.52);
    col = rtx_over(vec4(c, a), col);
    col = rtx_over(vec4(bubbles.rgb, bubbles.a * a * 0.42), col);

    
    if (seed > 0.48) {
        float phase = fract(f.t * 0.22 + seed * 3.0);
        vec2 sp = vec2(floor(seed * max(f.w - 1.0, 1.0)) + 0.5, floor(-1.0 - phase * 4.0) + 0.5);
        vec2 d = abs(q - sp);
        float rune = 0.0;
        if (seed > 0.76) {
            if (abs(d.x + d.y - 1.0) < 0.1 || (d.x < 0.1 && d.y == 2.0)) rune = 1.0;
        } else {
            if ((d.x < 0.1 && d.y <= 1.0) || (d.y < 0.1 && d.x <= 1.0)) rune = 1.0;
        }
        float fade = sin(phase * rtx_PI);
        vec3 rc = mix(vec3(0.83, 0.42, 1.0), vec3(0.78, 1.0, 0.35), seed);
        col = rtx_over(vec4(rc, rune * fade * 0.85 * (q.y < 0.0 ? 1.0 : 0.0)), col);
    }
    return col;
}
// ---- Nether Portal Text Effect (text effect 26) ----
vec4 rtx25_effect(rtx_Fx f) {
    vec2 p = f.q;
    float a = rtx_G(p);
    float nearInk = rtx_N4(p);
    float halo = rtx_N8(p);
    vec2 world = f.o + p;
    vec2 cell = floor((world + vec2(0.0, 2.0)) / 9.0);
    vec2 uv = mod(world + vec2(0.0, 2.0), 9.0) - 4.5;
    float phase = rtx_h2(cell) * 6.2831853;
    float angle = atan(uv.y + 0.001, uv.x + 0.001);
    float clock = f.t * (2.0 * rtx_PI / 4.8);
    float curl = sin(length(uv) * 1.12 - angle * 2.0 - clock + phase);
    float mist = rtx_vnoise(world * 0.32 + vec2(cos(clock), sin(clock)) * 0.75);
    float energy = curl * 0.27 + mist * 0.38 + 0.35;
    vec3 c = energy < 0.32 ? vec3(0.40, 0.07, 0.64)
           : energy < 0.51 ? vec3(0.55, 0.11, 0.79)
           : energy < 0.69 ? vec3(0.71, 0.23, 0.93)
           : vec3(0.89, 0.47, 1.0);
    float top = 1.0 - rtx_G(p - vec2(0.0, 1.0));
    c = mix(c, vec3(0.80, 0.36, 0.98), top * 0.28);
    float outer = max(max(rtx_G(p + vec2(2.0, 0.0)), rtx_G(p - vec2(2.0, 0.0))),
                      max(rtx_G(p + vec2(0.0, 2.0)), rtx_G(p - vec2(0.0, 2.0))));
    vec4 col = vec4(0.51, 0.055, 0.82, outer * (0.10 + 0.025 * sin(clock + phase)));
    col = rtx_over(vec4(0.50, 0.055, 0.78, halo * 0.24), col);
    col = rtx_over(vec4(0.07, 0.012, 0.13, rtx_G(p - 1.0)), col);
    col = rtx_over(vec4(0.14, 0.018, 0.23, nearInk * 0.94), col);
    col = rtx_over(vec4(c, a), col);
    float seed = rtx_h2(f.o + vec2(7.0, 3.0));
    float life = fract(f.t / 4.8 + seed);
    float side = seed < 0.5 ? -1.0 : 1.0;
    vec2 pos = vec2(side < 0.0 ? 0.0 : f.w, 5.0 - life * 9.0);
    pos.x += side * (0.5 + 1.5 * life) + sin(life * rtx_PI * 2.0 + seed * 9.0) * 0.5;
    pos = floor(pos) + 0.5;
    float fade = smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.70, 1.0, life));
    vec2 d = abs(p - pos);
    float particle = (d.x < 0.5 && d.y < 0.5) ? fade : 0.0;
    vec2 sd = abs(p - pos - vec2(0.0, 1.0));
    float particleShadow = (sd.x < 0.5 && sd.y < 0.5) ? fade * 0.65 : 0.0;
    vec4 mote = rtx_over(vec4(0.84, 0.34, 1.0, particle), vec4(0.21, 0.025, 0.34, particleShadow));
    return rtx_over(vec4(mote.rgb, mote.a * (1.0 - a)), col);
}
// ---- Typewriter Text Effect (text effect 27) ----
vec4 rtx26_effect(rtx_Fx f) {
    
    
    float speed = 55.0;
    float head = mod(f.t * speed, 640.0);
    float age = (head - f.o.x) / speed;
    if (age < 0.0) return vec4(0.0);
    float pop = exp(-age * 7.0);
    vec2 c = vec2(f.w * 0.5, 7.0);
    float sc = 1.0 + 0.7 * pop;
    vec2 src = c + (f.p - c) / sc;
    vec3 col = mix(vec3(0.93, 0.93, 0.88), vec3(1.0, 1.0, 0.55), pop);
    vec4 o = rtx_inkShadow(col, rtx_G(src), rtx_G(c + (f.p - 1.0 - c) / sc));
    
    if (age < 6.0 / speed && fract(f.t * 2.5) < 0.6
        && f.q.y > 7.0 && f.q.y < 8.0 && f.q.x > f.w + 1.0 && f.q.x < f.w + 6.0) {
        o = rtx_over(vec4(1.0, 1.0, 0.7, 1.0), o);
    }
    return o;
}

// ---- Legendary Text Effect (text effect 28) ----
vec4 rtx27_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    float row = f.q.y / f.size.y;
    vec3 c = row < 0.25 ? vec3(1.0, 0.96, 0.66)
           : row < 0.5 ? vec3(1.0, 0.85, 0.29)
           : row < 0.75 ? vec3(0.94, 0.66, 0.12)
           : vec3(0.72, 0.43, 0.06);
    vec2 g = floor(f.g);
    float band = mod(g.x + g.y * 0.7 - f.t * 70.0, 160.0);
    c = mix(c, vec3(1.0), band < 3.0 ? 0.85 : 0.0);
    vec4 col = rtx_over(vec4(c, a), vec4(0.23, 0.13, 0.0, rtx_N4(f.p) * (1.0 - a)));
    float clock = f.t * 1.3 + rtx_h2(f.o) * 5.0;
    float k = floor(clock);
    if (rtx_h3(vec3(f.o, k)) > 0.7) {
        vec2 sp = vec2(floor(rtx_h3(vec3(f.o, k + 1.0)) * max(f.w, 1.0)), floor(rtx_h3(vec3(f.o, k + 2.0)) * 6.0)) + 0.5;
        float sz = floor(sin(fract(clock) * rtx_PI) * 2.5);
        vec2 d = abs(f.q - sp);
        if ((d.x < 0.5 && d.y <= sz) || (d.y < 0.5 && d.x <= sz)) col = rtx_over(vec4(1.0, 1.0, 0.92, 1.0), col);
    }
    return col;
}

// ---- Hop Letter Effect (text effect 29) ----
vec4 rtx28_effect(rtx_Fx f) {
    float ph = fract(f.t * 0.7 - f.o.x * 0.018);
    float hop = ph < 0.2 ? sin(ph / 0.2 * rtx_PI) : 0.0;
    vec2 src = f.p + vec2(0.0, floor(hop * 4.0 + 0.5));
    vec3 c = mix(vec3(0.56, 1.0, 0.36), vec3(0.88, 1.0, 0.66), hop);
    
    return rtx_over(vec4(c, rtx_G(src)), vec4(vec3(0.14, 0.25, 0.09), rtx_G(f.p - 1.0) * (1.0 - hop * 0.5)));
}

// ---- Sticker Text Effect (text effect 30) ----
vec4 rtx29_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    float edge = (1.0 - a) * rtx_N8(f.p);
    
    vec2 sp = f.p - vec2(1.0, 2.0);
    float sh = max(rtx_G(sp), rtx_N8(sp));
    vec2 g = floor(f.g);
    float gloss = mod(g.x - g.y * 0.8 - f.t * 45.0, 110.0) < 4.0 ? 0.55 : 0.0;
    vec3 ink = mix(vec3(1.0, 0.35, 0.6), vec3(1.0, 0.62, 0.78), rtx_G(f.p - vec2(0.0, 1.0)) < 0.5 ? 1.0 : 0.0);
    vec4 col = vec4(mix(ink, vec3(1.0), gloss), a);
    col = rtx_over(col, vec4(mix(vec3(1.0), vec3(0.85, 0.88, 0.95), step(4.0, f.q.y)), edge));
    return rtx_over(col, vec4(0.05, 0.03, 0.08, sh * 0.55));
}

// ---- Slime Text Effect (text effect 31) ----
vec4 rtx30_effect(rtx_Fx f) {
    float a = rtx_G(f.p);
    vec3 c = rtx_G(f.p - vec2(0.0, 1.0)) < 0.5 ? vec3(0.74, 1.0, 0.64)
           : rtx_G(f.p + vec2(0.0, 1.0)) < 0.5 ? vec3(0.22, 0.6, 0.2) : vec3(0.45, 0.88, 0.38);
    vec4 col = vec4(c, a);
    float bottom = -1.0;
    for (int y = 15; y >= 0; y--) {
        if (float(y) < f.size.y && rtx_G(vec2(f.q.x, float(y) + 0.5)) > 0.5) { bottom = float(y); break; }
    }
    float hc = rtx_h2(vec2(floor(f.g.x), 9.1));
    if (bottom >= 0.0 && a < 0.5 && hc > 0.5) {
        float life = fract(f.t * 0.3 + hc * 13.0);
        float dy = floor(f.q.y) - bottom;
        float len = life < 0.7 ? floor(smoothstep(0.0, 0.7, life) * 4.0) : floor(4.0 * (1.0 - (life - 0.7) / 0.3));
        if (dy >= 1.0 && dy <= len) col = vec4(0.4, 0.85, 0.34, 0.95);
        if (life > 0.7 && abs(dy - floor(5.0 + (life - 0.7) * 24.0)) < 0.5) {
            col = vec4(0.58, 0.96, 0.52, 0.95 * (1.0 - (life - 0.7) / 0.3));
        }
    }
    return rtx_over(col, vec4(0.05, 0.2, 0.05, rtx_G(f.p - 1.0) * 0.6));
}

// ---- Enchanted Text Effect (text effect 32) ----
vec4 rtx31_effect(rtx_Fx f) {
    vec2 g = floor(f.g);
    float s1 = fract((g.x - g.y * 0.6) * 0.045 - f.t * 0.55);
    float s2 = fract((g.x + g.y * 0.4) * 0.03 + f.t * 0.32);
    float glint = smoothstep(0.0, 0.08, s1) * (1.0 - smoothstep(0.08, 0.2, s1))
                + 0.6 * smoothstep(0.0, 0.05, s2) * (1.0 - smoothstep(0.05, 0.14, s2));
    vec3 c = mix(vec3(0.84, 0.5, 1.0), vec3(1.0, 0.94, 1.0), clamp(glint, 0.0, 1.0));
    return rtx_inkShadow(c, rtx_G(f.p), rtx_G(f.p - 1.0));
}


bool rtx_known(int id) {
    return id == 1 || id == 2 || id == 3 || id == 4 || id == 5 || id == 6 || id == 7 || id == 8 || id == 9 || id == 10 || id == 11 || id == 12 || id == 13 || id == 14 || id == 15 || id == 16 || id == 17 || id == 18 || id == 19 || id == 20 || id == 21 || id == 22 || id == 23 || id == 24 || id == 25 || id == 26 || id == 27 || id == 28 || id == 29 || id == 30 || id == 31 || id == 32;
}

vec4 rtx_pad(int id) {
    if (id == 1) return vec4(1.0, 3.0, 1.0, 1.0);
    if (id == 2) return vec4(3.0, 3.0, 3.0, 3.0);
    if (id == 3) return vec4(1.0, 6.0, 2.0, 2.0);
    if (id == 4) return vec4(3.0, 2.0, 4.0, 2.0);
    if (id == 5) return vec4(1.0, 2.0, 2.0, 1.0);
    if (id == 6) return vec4(1.0, 2.0, 1.0, 2.0);
    if (id == 7) return vec4(2.0, 2.0, 3.0, 3.0);
    if (id == 8) return vec4(1.0, 1.0, 1.0, 1.0);
    if (id == 9) return vec4(0.0, 0.0, 1.0, 1.0);
    if (id == 10) return vec4(5.0, 1.0, 6.0, 2.0);
    if (id == 11) return vec4(2.0, 2.0, 2.0, 2.0);
    if (id == 12) return vec4(0.0, 0.0, 1.0, 1.0);
    if (id == 13) return vec4(3.0, 3.0, 3.0, 3.0);
    if (id == 14) return vec4(1.0, 1.0, 2.0, 2.0);
    if (id == 15) return vec4(0.0, 2.0, 1.0, 3.0);
    if (id == 16) return vec4(0.0, 2.0, 1.0, 3.0);
    if (id == 17) return vec4(2.0, 2.0, 2.0, 3.0);
    if (id == 18) return vec4(1.0, 10.0, 2.0, 2.0);
    if (id == 19) return vec4(0.0, 0.0, 1.0, 1.0);
    if (id == 20) return vec4(0.0, 0.0, 1.0, 1.0);
    if (id == 21) return vec4(1.0, 1.0, 2.0, 8.0);
    if (id == 22) return vec4(0.0, 0.0, 1.0, 1.0);
    if (id == 23) return vec4(1.0, 8.0, 2.0, 2.0);
    if (id == 24) return vec4(2.0, 2.0, 2.0, 11.0);
    if (id == 25) return vec4(2.0, 7.0, 2.0, 1.0);
    if (id == 26) return vec4(3.0, 4.0, 3.0, 2.0);
    if (id == 27) return vec4(1.0, 2.0, 7.0, 2.0);
    if (id == 28) return vec4(3.0, 3.0, 3.0, 3.0);
    if (id == 29) return vec4(0.0, 4.0, 1.0, 1.0);
    if (id == 30) return vec4(1.0, 1.0, 3.0, 3.0);
    if (id == 31) return vec4(1.0, 1.0, 2.0, 9.0);
    if (id == 32) return vec4(0.0, 0.0, 1.0, 1.0);
    return vec4(0.0);
}

vec4 rtx_dispatch(int id, rtx_Fx f) {
    if (id == 1) return rtx0_effect(f);
    if (id == 2) return rtx1_effect(f);
    if (id == 3) return rtx2_effect(f);
    if (id == 4) return rtx3_effect(f);
    if (id == 5) return rtx4_effect(f);
    if (id == 6) return rtx5_effect(f);
    if (id == 7) return rtx6_effect(f);
    if (id == 8) return rtx7_effect(f);
    if (id == 9) return rtx8_effect(f);
    if (id == 10) return rtx9_effect(f);
    if (id == 11) return rtx10_effect(f);
    if (id == 12) return rtx11_effect(f);
    if (id == 13) return rtx12_effect(f);
    if (id == 14) return rtx13_effect(f);
    if (id == 15) return rtx14_effect(f);
    if (id == 16) return rtx15_effect(f);
    if (id == 17) return rtx16_effect(f);
    if (id == 18) return rtx17_effect(f);
    if (id == 19) return rtx18_effect(f);
    if (id == 20) return rtx19_effect(f);
    if (id == 21) return rtx20_effect(f);
    if (id == 22) return rtx21_effect(f);
    if (id == 23) return rtx22_effect(f);
    if (id == 24) return rtx23_effect(f);
    if (id == 25) return rtx24_effect(f);
    if (id == 26) return rtx25_effect(f);
    if (id == 27) return rtx26_effect(f);
    if (id == 28) return rtx27_effect(f);
    if (id == 29) return rtx28_effect(f);
    if (id == 30) return rtx29_effect(f);
    if (id == 31) return rtx30_effect(f);
    if (id == 32) return rtx31_effect(f);
    return vec4(0.0);
}

vec4 rtx_fragment() {
    int id = int(rtxFlat.x + 0.5);
    rtxAt = vec2(textureSize(Sampler0, 0));
    // Both corners back, by dividing out their weights. What comes back is a
    // little noisy from fragment to fragment, and everything per-letter is a
    // hash of it, so it is snapped: an atlas address is a whole texel, and a
    // glyph's position on screen a whole quarter of a GUI unit.
    vec4 a0 = rtxA0 / max(rtxW.x, 1e-6);
    vec4 a2 = rtxA2 / max(rtxW.y, 1e-6);
    // A letter in the world (see rtx_world_vertex) is told apart by its ink
    // width being negative.
    bool world = rtxFlat.y < 0.0;
    if (!world) {
        a0.xy = floor(a0.xy * 4.0 + 0.5) * 0.25;
        a2.xy = floor(a2.xy * 4.0 + 0.5) * 0.25;
    }
    rtxRA = floor(a0.zw * rtxAt + 0.5);
    rtxRS = max(floor(a2.zw * rtxAt + 0.5) - rtxRA, vec2(1.0));
    rtx_Fx f;
    // Screen units per letter-pixel: the scale the text is drawn at. A
    // letter in the world may be turned on screen, so it is measured
    // corner to corner, and its pixel is read off the texture coordinate.
    float scale;
    if (world) {
        scale = max(length(a2.xy - a0.xy) / length(rtxRS), 1e-7);
        f.p = texCoord0 * rtxAt - rtxRA;
    } else {
        scale = max((a2.x - a0.x) / rtxRS.x, 1e-3);
        f.p = (rtxW.zw - a0.xy) / scale;
    }
    f.q = floor(f.p) + 0.5;
    f.size = rtxRS;
    f.o = floor(a0.xy / scale + 0.5);
    f.g = f.o + f.p;
    f.t = GameTime * 1200.0;
    f.w = abs(rtxFlat.y);
    vec4 room = rtx_pad(id);
    if (f.p.x < -room.x || f.p.y < -room.y || f.p.x > f.size.x + room.z || f.p.y > f.size.y + room.w) return vec4(0.0);
    vec4 c = rtx_dispatch(id, f);
    return vec4(c.rgb, clamp(c.a, 0.0, 1.0) * rtxFlat.z);
}

void main() {
    // A text effect's letter. See text-effect.ts.
    if (rtxFlat.x > 0.5) {
        vec4 rtxColor = rtx_fragment();
        if (rtxColor.a < 0.004) {
            discard;
        }
#ifdef OIT_ALPHA_ONLY
        executeAlphaOnlyPhase(gl_FragCoord.z, rtxColor.a);
#else
        fragColor = rtxColor;
#endif
        return;
    }

    // THE GATE. Anything that is not one of our overlays leaves here through
    // vanilla's own code, which is why that code is kept rather than rewritten.
    if (abs(rawColor.r - SIG_R) > TOL || abs(rawColor.b - SIG_B) > TOL) {
        rpe_vanilla_main();
        return;
    }

    // Ours. The green channel is which object.
    int id = int(rawColor.g * 255.0 + 0.5);

    // WHERE IN THE CANVAS THIS FRAGMENT IS, in two halves.
    //
    // texCoord0 is NOT 0..1 over the glyph. Every glyph the game draws is
    // stitched into a shared font atlas page, so texCoord0 is a small
    // sub-rectangle of that page at an address assigned at runtime — nothing
    // the pack can know. Reading it as a canvas UV puts every shape in a corner
    // a few pixels across, which renders as an overlay that draws nothing at
    // all.
    //
    // So the COARSE half is read out of the canvas glyph's own texels: the
    // texture is painted with its own texel coordinates, red across and green
    // down, and one texture read gives back the texel this fragment landed on
    // wherever the atlas put it.
    //
    // The FINE half is where inside that texel we are, which is exactly the
    // fractional part of the atlas coordinate — the atlas's own size is the
    // only thing needed to recover it, and the shader can ask for that. This is
    // what keeps the edge a true anti-aliased one at any GUI scale rather than
    // a staircase at texel resolution.
    //
    // The alternative, gl_FragCoord against ScreenSize, needs the GUI scale
    // inferred — exact only for the default "Auto" setting — and would still
    // not know where on the screen the engine chose to draw the line.
    vec2 atlas = vec2(textureSize(Sampler0, 0));
    vec4 canvasTexel = texture(Sampler0, texCoord0);
    vec2 cell = floor(canvasTexel.rg * 255.0 + 0.5);
    vec2 sub = fract(texCoord0 * atlas);

    float d;
    vec3 shapeCol;
    float shapeAlpha;
    dispatch(id, cell, sub, d, shapeCol, shapeAlpha);

    // The canvas glyph's own COLOUR is not drawn: those texels are a coordinate
    // rather than a picture, and they are near-transparent so that the shadow
    // pass — which fails the gate above and goes through vanilla's own code —
    // discards them. The scene IS the output.
    //
    // An object's TEXT is not drawn through here — the engine sends it as
    // ordinary text in an ordinary colour, which fails the gate above.
    if (shapeAlpha < 0.01) {
        discard;
    }
    // 26.3 also compiles this file for its order-independent transparency,
    // whose alpha-only pass has no colour output at all. A HUD is never drawn
    // there, but the file has to compile there.
#ifdef OIT_ALPHA_ONLY
    executeAlphaOnlyPhase(gl_FragCoord.z, shapeAlpha);
#else
    fragColor = vec4(shapeCol, shapeAlpha);
#endif
}
// rpai-merge:end fragment-epilogue
