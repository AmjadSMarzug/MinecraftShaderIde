// Shockwave: a ring of pushed space rolls out from the middle of the view every three seconds.
// Stars behind it bend around the ring, then settle back. dir is the way you look, time counts seconds.

float swHash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 sky(vec3 dir, float time) {
    // project the view onto a plane in front of the camera, so the middle of the view is 0,0
    vec2 uv = dir.xy / max(-dir.z, 0.05);
    float r = length(uv);

    // the wave: radius grows over the cycle and the ring fades out as it gets further away
    float cycle = mod(time, 3.0) / 3.0;
    float waveRadius = cycle * 2.2;
    float ring = exp(-pow((r - waveRadius) / 0.08, 2.0)) * (1.0 - cycle);

    // warp the space: pull each point toward the centre as the ring passes, which bends everything behind it
    vec2 push = (r > 1e-4 ? uv / r : vec2(0.0)) * ring * 0.18;
    vec2 warped = uv - push;

    // stars on a grid in the warped space
    vec2 cell = floor(warped * 40.0);
    float star = step(0.97, swHash(cell)) * smoothstep(0.35, 0.0, length(fract(warped * 40.0) - 0.5));
    vec3 space = mix(vec3(0.01, 0.02, 0.06), vec3(0.03, 0.05, 0.12), smoothstep(-0.2, 0.8, dir.y));

    vec3 col = space + vec3(0.9, 0.95, 1.0) * star;
    col += vec3(0.45, 0.8, 1.0) * ring * 0.6;
    return clamp(col, 0.0, 1.0);
}
