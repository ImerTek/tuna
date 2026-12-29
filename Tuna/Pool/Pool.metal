#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// The pool of water. The water's surface is a height for each point on a disc of radius 1, and each
// pixel follows a line from the eye until it meets that surface or the wall. Heights are above the
// rim, y is up, and the eye is towards +z.

// The colours from docs/DESIGN.md.
constant float3 lowEdge = float3(0x00, 0x40, 0x7E) / 255;
constant float3 lowCentre = float3(0x00, 0x0D, 0x1C) / 255;
constant float3 highEdge = float3(0xFF, 0x62, 0x36) / 255;
constant float3 highCentre = float3(0xFF, 0xC4, 0x9A) / 255;
/// Warms the join between blue and coral, which would otherwise look violet.
constant float3 highJoin = float3(0xFF, 0x8A, 0x1A) / 255;
constant float3 blue = float3(.05, .46, .80);
constant float3 deepBlue = float3(.01, .16, .36);
constant float3 rimColour = float3(.80, .95, 1.);

constant float wallHeight = .2;

struct Water {
    float height, spin, chop, chopTime, rippleRadius, rippleStrength;

    /// The vortex's two spiral arms, from -1 to 1.
    float swirl(float2 p, float r) const {
        return cos(2 * atan2(p.y, p.x) + 5 * log(r + .12) - spin);
    }

    float surface(float2 p) const {
        float r = length(p);
        float edge = smoothstep(1., .8, r);
        float y = 0;
        if (height != 0) {
            float core = max(0., 1 / (1 + r * r * 11) - .0833) * 1.09;
            y += height * .78 * core + abs(height) * .045 * swirl(p, r) * edge * smoothstep(.02, .25, r);
        }
        if (chop > 0) {
            float t = chopTime;
            y += chop * edge * .0168 * (sin(p.x * 9 + 2 * sin(p.y * 5 + t * 1.3) + t * 3.1)
                + sin(p.y * 12 + 2.3 * sin(p.x * 4 - t * 1.7) - t * 2.7)
                + .6 * sin((p.x * .6 - p.y) * 19 + 1.5 * sin(p.x * 7) - t * 4));
        }
        if (rippleStrength > 0) {
            float d = r - rippleRadius;
            y += rippleStrength * .04 * edge * sin(d * 26) * exp(-49 * d * d);
        }
        return y;
    }

    /// Nothing in the surface is higher than this.
    float top() const {
        return .78 * max(0., height) + .045 * abs(height) + .045 * chop + .04 * rippleStrength + .002;
    }

    float3 normal(float2 p) const {
        float e = .004;
        return normalize(float3(surface(p - float2(e, 0)) - surface(p + float2(e, 0)), 2 * e,
                                surface(p - float2(0, e)) - surface(p + float2(0, e))));
    }
};

static float towardsLight(float3 direction) {
    return dot(direction, normalize(float3(-.5, .75, -.65)));
}

static float3 sky(float3 direction) {
    return mix(float3(.05, .17, .25), float3(.5, .78, .92), smoothstep(-.1, 1., direction.y))
        + smoothstep(.45, 1.05, towardsLight(direction)) * .8;
}

static float3 waterColour(Water water, float2 p, float3 ray, float rim) {
    float r = length(p);
    float size = abs(water.height);
    float3 n = water.normal(p);
    float3 edge = water.height < 0 ? lowEdge : highEdge;
    float3 centre = water.height < 0 ? lowCentre : highCentre;

    float depth = smoothstep(.95, .05, r);
    float k = smoothstep(.12, .5, depth) * smoothstep(0., .3, size);
    float3 body = mix(blue, mix(edge, centre, smoothstep(.45, 1., depth)), k);
    if (water.height > 0) body += 4 * k * (1 - k) * highJoin * .3;
    float light = .6 + .45 * max(0., dot(n, normalize(float3(-.4, .8, -.3))));
    body = mix(mix(deepBlue, body * .3, k), body, light);
    float arms = .5 + .5 * water.swirl(p, r);
    body += mix(blue, edge, k) * .5 * powr(arms, 7) * size * smoothstep(1., .5, r);

    float3 reflected = reflect(ray, n);
    float mirror = .05 + .75 * powr(1 - saturate(dot(n, -ray)), 4);
    float3 colour = mix(body, sky(reflected), mirror) + smoothstep(.6, 1.05, towardsLight(reflected)) * .2;
    colour = mix(colour, rimColour, smoothstep(.955, .985, r) * (.25 + .75 * rim));
    return colour + rim * float3(.10, .22, .28) * smoothstep(.55, 1., r);
}

static float3 wallColour(float3 p, float3 ray, float3 edge, float tint) {
    float k = (p.y + wallHeight) / wallHeight;
    return mix(deepBlue * .6, mix(blue, edge, tint * .35), k * k)
        + powr(saturate(1 - abs(dot(float3(p.x, 0, p.z), -ray))), 3) * .35;
}

/// - tilt: how far the eye is above the water's surface, in radians.
/// - life: from 0 (grey) to 1.
/// - rim: how brightly the rim is lit, from 0 to 1.
[[ stitchable ]] half4 pool(float2 position, half4 background, float4 bounds, float tilt,
                            float height, float spin, float chop, float chopTime,
                            float rippleRadius, float rippleStrength, float life, float rim) {
    Water water = { height, spin, chop, chopTime, rippleRadius, rippleStrength };
    float2 uv = (position - bounds.xy) / bounds.zw * 2 - 1;
    uv.y = -uv.y;

    float3 eye = float3(0, sin(tilt), cos(tilt)) * 4.6 + float3(0, .02, 0);
    float3 forward = normalize(-eye);
    float3 right = float3(1, 0, 0);
    float3 up = cross(right, forward);
    float3 ray = normalize(forward * 3.7 + right * uv.x + up * uv.y);

    float3 edge = height < 0 ? lowEdge : highEdge;
    float tint = smoothstep(0., .75, abs(height));

    // A glow on the table under the pool.
    float3 colour = float3(background.rgb);
    float3 table = eye + ray * ((-.55 - eye.y) / ray.y);
    colour += mix(blue, edge, tint) * .34 * life * exp(-1.6 * dot(table.xz, table.xz))
        * smoothstep(1., .6, length(uv));

    // Where the line enters and leaves the cylinder that holds the pool.
    float a = dot(ray.xz, ray.xz);
    float b = dot(eye.xz, ray.xz);
    float inside = b * b - a * (dot(eye.xz, eye.xz) - 1);
    if (inside > 0) {
        float t = max((-b - sqrt(inside)) / a, (water.top() - eye.y) / ray.y);
        float end = (-b + sqrt(inside)) / a;
        float3 p = eye + ray * t;
        bool isHit = false;
        float3 hit = 0;
        if (t < end && p.y < 0) {
            isHit = p.y > -wallHeight;
            if (isHit) hit = wallColour(p, ray, edge, tint);
        } else if (t < end) {
            // Smaller steps where the surface is steeper, so as not to step through it.
            float stride = .42 / max(1., abs(height));
            for (int i = 0; i < 150 && t <= end; i++) {
                p = eye + ray * t;
                float gap = p.y - water.surface(p.xz);
                isHit = gap < .0015;
                if (isHit) break;
                t += max(gap * stride, .0025);
            }
            if (isHit) hit = waterColour(water, p.xz, ray, rim);
        }
        if (isHit) {
            float grey = dot(hit, float3(.3, .55, .15));
            colour = mix(grey * float3(.55, .66, .72), hit, life);
        }
    }
    return half4(half3(saturate(colour)), 1);
}
