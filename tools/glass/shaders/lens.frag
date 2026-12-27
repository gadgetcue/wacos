#version 140

// Final pass of the WacOS glass effect: the blurred backdrop, bent near the edge of each glass
// shape as a convex lens would bend it. The lens maths follows MacDock's liquid-glass shader:
// a squircle rim profile refracted by Snell's law (index 1.5), with a slight colour split.

#include "sdf.glsl"

uniform sampler2D texUnit;
uniform mat4 colorMatrix;
uniform float offset;
uniform vec2 halfpixel;
uniform vec4 boxes[16];   // centre x, centre y, half width, half height (device pixels)
uniform float radii[16];
uniform int boxCount;
uniform vec4 clipBox;
uniform vec4 clipRadius;
uniform float useClip;
uniform float opacity;
uniform float bend;       // 0 = flat frosted glass, 1 = full edge bending
uniform float scale;      // device pixels per logical pixel
uniform float grain;      // 0 or 1
uniform vec2 texSize;     // size of the backdrop picture in device pixels
uniform float adapt;      // +1 dark appearance, -1 light appearance, 0 off

in vec2 uv;
in vec2 vertex;

out vec4 fragColor;

vec4 soft(vec2 at)
{
    vec4 sum = texture(texUnit, at + vec2(-halfpixel.x * 2.0, 0.0) * offset);
    sum += texture(texUnit, at + vec2(-halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, at + vec2(0.0, halfpixel.y * 2.0) * offset);
    sum += texture(texUnit, at + vec2(halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, at + vec2(halfpixel.x * 2.0, 0.0) * offset);
    sum += texture(texUnit, at + vec2(halfpixel.x, -halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, at + vec2(0.0, -halfpixel.y * 2.0) * offset);
    sum += texture(texUnit, at + vec2(-halfpixel.x, -halfpixel.y) * offset) * 2.0;
    return sum / 12.0;
}

void main(void)
{
    vec2 off = vec2(0.0);
    if (bend > 0.001) {
        for (int i = 0; i < boxCount; i++) {
            vec2 c = vertex - boxes[i].xy;
            vec2 half_ = boxes[i].zw;
            float r = min(radii[i], min(half_.x, half_.y));
            vec2 q = abs(c) - (half_ - r);
            float d;
            vec2 n;
            if (q.x > 0.0 && q.y > 0.0) {
                float l = length(q);
                d = l - r;
                n = q / max(l, 0.0001);
            } else if (q.x > q.y) {
                d = q.x - r;
                n = vec2(1.0, 0.0);
            } else {
                d = q.y - r;
                n = vec2(0.0, 1.0);
            }
            if (d > 0.5) {
                continue;
            }
            n *= vec2(c.x < 0.0 ? -1.0 : 1.0, c.y < 0.0 ? -1.0 : 1.0);
            float m = 2.0 * min(half_.x, half_.y);
            float bezel = max(4.0 * scale, min(20.0 * scale, 0.25 * m));
            float reach = min(0.8 * m, 60.0 * scale) * (0.4 + bend);
            float u = 1.0 - clamp(max(-d, 0.0) / bezel, 0.001, 1.0);
            float slope = 2.5 * u * u * u / pow(max(1.0 - u * u * u * u, 0.00001), 0.75);
            float angle = atan(slope);
            float pull = tan(angle - asin(sin(angle) / 1.5)) / 1.118;
            off = -n * reach * pull;
            break;
        }
    }

    vec2 step_ = vec2(off.x / texSize.x, -off.y / texSize.y);
    vec4 colour = soft(uv + step_);
    if (dot(off, off) > 0.25) {
        colour.r = texture(texUnit, uv + step_ * 1.1).r;
        colour.b = texture(texUnit, uv + step_ * 0.9).b;
    }
    if (grain > 0.5) {
        float g = fract(sin(dot(floor(vertex), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
        colour.rgb += g * 0.05;
    }

    // The glass adapts to what is behind it, so text on it stays readable: under the dark appearance a bright
    // backdrop (a white web page) is dimmed, under the light appearance a dark backdrop is lifted.
    if (adapt != 0.0) {
        float luma = dot(colour.rgb, vec3(0.2126, 0.7152, 0.0722));
        if (adapt > 0.0) {
            colour.rgb *= mix(1.0, 0.38, smoothstep(0.30, 0.95, luma) * adapt);
        } else {
            colour.rgb = mix(colour.rgb, vec3(1.0), smoothstep(0.70, 0.05, luma) * 0.6 * -adapt);
        }
    }

    fragColor = clamp(colour, 0.0, 1.0) * colorMatrix * opacity;

    if (useClip > 0.5) {
        float f = sdfRoundedBox(vertex, clipBox.xy, clipBox.zw, clipRadius);
        float df = fwidth(f);
        fragColor *= 1.0 - clamp(0.5 + f / df, 0.0, 1.0);
    }
}
