#include <metal_stdlib>
using namespace metal;

// A stable emulsion seed in display space: no frame-to-frame flicker.
static float opticalHash(float2 p) {
    float3 f = fract(float3(p.xyx) * 0.1031);
    f += dot(f, f.yzx + 33.33);
    return fract((f.x + f.y) * f.z);
}
static float opticalNoise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(opticalHash(i), opticalHash(i + float2(1, 0)), f.x),
               mix(opticalHash(i + float2(0, 1)), opticalHash(i + 1), f.x), f.y);
}
[[ stitchable ]] half4 vekaidOpticsGrain(float2 position, half4 color) {
    float grain = opticalHash(floor(position * 1.9)) - 0.5;
    float smoke = opticalNoise(position * 0.017) - 0.5;
    float fine = opticalNoise(position * 0.085) - 0.5;
    float luminance = dot(float3(color.rgb), float3(0.2126, 0.7152, 0.0722));
    float amplitude = 0.035 + 0.035 * sqrt(max(luminance, 0.0));
    float delta = (grain * amplitude + smoke * 0.024 + fine * 0.012) * float(color.a);
    // Preserve hue and grain, compress bright peaks before any text is composited.
    float alpha = float(color.a);
    float3 rgb = clamp(float3(color.rgb) + delta, 0.0, alpha);
    float peak = max(rgb.r, max(rgb.g, rgb.b)) / max(alpha, 0.0001);
    // A smooth shoulder: no clipped white patches or discontinuity during a morph.
    constexpr float ceiling = 0.072;
    float scale = 1.0 / (1.0 + peak / ceiling);
    return half4(half3(rgb * scale), color.a);
}
