// Laser: a thin red beam running across the item. It wobbles and flickers, with a bright white core.
// origin is where the ray enters the item's box (-1 to 1 on every axis). time counts seconds.

vec4 object(vec3 origin, vec3 dir, float time) {
    float wobble = sin(time * 3.0) * 0.25;
    float flicker = 0.6 + 0.4 * sin(time * 40.0);
    float t = 0.0;
    float acc = 0.0;
    for (int i = 0; i < 96; i++) {
        vec3 p = origin + dir * t;
        if (max(abs(p.x), max(abs(p.y), abs(p.z))) > 1.0) break;
        float dist = length(vec2(p.y - wobble, p.z));
        float along = smoothstep(-1.0, -0.9, p.x) * (1.0 - smoothstep(0.9, 1.0, p.x));
        acc += (exp(-dist * dist * 900.0) * 0.12 * flicker + exp(-dist * dist * 40.0) * 0.02) * along;
        t += 0.03;
    }
    vec3 col = mix(vec3(1.0, 0.2, 0.1), vec3(1.0), clamp(acc * 2.0, 0.0, 1.0));
    return vec4(col, clamp(acc * 2.0, 0.0, 1.0));
}
