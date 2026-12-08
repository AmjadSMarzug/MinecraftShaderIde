// Beam: a glowing column of light rising through the item, brightest in the middle and fading at the ends.
// origin is where the ray enters the item's box (-1 to 1 on every axis). time counts seconds.

vec4 object(vec3 origin, vec3 dir, float time) {
    float t = 0.0;
    float acc = 0.0;
    for (int i = 0; i < 48; i++) {
        vec3 p = origin + dir * t;
        if (max(abs(p.x), max(abs(p.y), abs(p.z))) > 1.0) break;
        float r = length(p.xz);
        float pulse = 0.85 + 0.15 * sin(time * 6.0 + p.y * 4.0);
        float along = smoothstep(-1.0, -0.6, p.y) * (1.0 - smoothstep(0.6, 1.0, p.y));
        acc += exp(-r * r * 40.0) * along * pulse * 0.05;
        t += 0.05;
    }
    vec3 col = vec3(0.25, 0.75, 1.0);
    vec3 lit = col * acc * 1.5 + vec3(acc * acc) * 0.5;
    return vec4(min(lit, vec3(1.0)), clamp(acc * 1.5, 0.0, 1.0));
}
