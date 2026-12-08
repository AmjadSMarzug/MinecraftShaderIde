// Trail Particle: a glowing spark that loops through the item and leaves a fading trail behind it.
// The trail is the spark's earlier positions, each smaller and dimmer than the one before.
// origin is where the ray enters the item's box (-1 to 1 on every axis). time counts seconds.

vec3 sparkPath(float t) {
    return vec3(cos(t * 1.3) * 0.55, sin(t * 2.1) * 0.35, sin(t * 0.7) * 0.45);
}

vec4 object(vec3 origin, vec3 dir, float time) {
    float t = 0.0;
    float acc = 0.0;
    for (int i = 0; i < 56; i++) {
        vec3 p = origin + dir * t;
        if (max(abs(p.x), max(abs(p.y), abs(p.z))) > 1.0) break;
        float dens = 0.0;
        for (int k = 0; k < 12; k++) {
            float age = float(k) / 12.0;
            vec3 q = sparkPath(time - float(k) * 0.05);
            float rad = 0.06 * (1.0 - age) + 0.01;
            float d = length(p - q);
            dens += exp(-d * d / (rad * rad)) * pow(1.0 - age, 2.0);
        }
        acc += dens * 0.04;
        t += 0.04;
    }
    vec3 col = mix(vec3(1.0, 0.85, 0.4), vec3(1.0, 0.35, 0.1), clamp(acc, 0.0, 1.0));
    return vec4(min(col * acc * 1.4, vec3(1.0)), clamp(acc * 1.4, 0.0, 1.0));
}
