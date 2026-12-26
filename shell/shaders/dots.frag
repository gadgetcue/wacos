#version 440
// Siri's thinking dots: six drops of light that circle, pass through each other, gather and burst. A GLSL port of
// Siri27SiriAnimation (https://github.com/WillSuo-Github/Siri27SiriAnimation), changed to settle without overshoot.
// Copyright (c) 2026 Will Suo
// MIT License
// Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
// documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
// rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
// persons to whom the Software is furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
// WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
// COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
// OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
	mat4 qt_Matrix;
	float qt_Opacity;
	float time;      // seconds
	float level;     // 0..1, how loud the voice is
	float intro;     // 0..1
	float w;         // size in pixels
	float h;
} u;
// light on a dark ground, premultiplied: as opaque as it is bright
vec4 light(vec3 c) { c = clamp(c, 0.0, 1.0); return vec4(c, max(c.r, max(c.g, c.b))) * u.qt_Opacity; }
float hash(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
float settle(float tau, float l) { return tau <= 0.0 ? 0.0 : 1.0 - exp(-l * tau) * (1.0 + l * tau); }
float radius(float i, float seed, float t) { return 0.036 + 0.010 * sin(t * 1.3 + seed * 6.2831853) + 0.005 * sin(t * 2.4 + i * 1.3); }
float merge(float a, float b) { float v = max(0.08 - abs(a - b), 0.0) / 0.08; return min(a, b) - v * v * 0.02; }
float core(float sd) {
	sd = max(sd, 0.0) + 1e-4;
	if (sd >= 0.56) return 0.0;
	float c = min(1.0, 0.0025 / pow(sd, 1.35)), e = clamp((sd - 0.02) / 0.54, 0.0, 1.0);
	return pow(c * (1.0 - e * e * (3.0 - 2.0 * e)), 1.0 / 1.2);
}
void main() {
	vec2 uv = vec2(qt_TexCoord0.x - 0.5, 0.5 - qt_TexCoord0.y);
	if (dot(uv, uv) > 0.25) { fragColor = vec4(0.0); return; }
	float t = u.time, te = mod(t, 6.0), k = mod(floor(t / 6.0), 2.0), tg = mod(t, 12.0);
	float gather = settle((tg - 9.2) * 1.8, 7.5) - settle(tg - 10.0, 4.0);
	float gc = clamp(gather, 0.0, 1.0), tb = tg - 10.0;
	float c01 = clamp((min(tb, 0.0) + 0.3) / 0.3, 0.0, 1.0), charge = c01 * c01 * (3.0 - 2.0 * c01) * gc;
	float flash = tb > 0.0 ? exp(-tb * 7.0) : 0.0;
	float bright = (1.0 - 0.15 * gc) * (1.0 + 0.35 * charge + 1.2 * flash);
	vec3 d = vec3(1e5);
	for (int i = 0; i < 6; i++) {
		float fi = float(i), seed = hash(fi), ang = fi / 6.0 * 6.2831853 + t * 0.35, pair = mod(fi, 3.0);
		float ring = 0.17 + 0.010 * sin(t) + 0.007 * sin(t * 1.3 + seed * 6.2831853);
		bool mover = i < 3 ? mod(k + pair, 2.0) <= 0.5 : mod(k + pair, 2.0) >= 0.5;
		float go = pair * 0.33, back = 0.99 + pair * 0.33;
		float m = mover ? settle(te - go, 4.0) - settle(te - back, 4.0) : 0.0;
		float recoil = mover ? 0.0 : settle(te - go - 0.11, 4.0) - settle(te - back - 0.11, 4.0);
		float size = radius(fi, seed, t);
		size = (size + (0.036 - size) * gc) * (1.0 - 0.18 * charge);
		float fj = mod(fi + 3.0, 6.0);
		float deep = -(ring + 0.035) - 0.12 * radius(fj, hash(fj), t);
		float radial = ring + (deep - ring) * m + 0.035 * recoil;
		radial += (0.008 - radial) * gather;
		float squash = 0.075 * (0.5 + 0.5 * sin(t * 0.9 + fi * 2.0)) * (1.0 - gc), turn = t * 0.35 + fi;
		vec2 dir = vec2(cos(ang), sin(ang));
		float ct = cos(turn), st = sin(turn);
		for (int c = 0; c < 3; c++) {
			vec2 a = uv - (radial + float(c) * 0.0025) * dir;
			vec2 r = vec2((ct * a.x + st * a.y) * (1.0 + squash), (-st * a.x + ct * a.y) * (1.0 - squash));
			d[c] = merge(d[c], length(r) - size);
		}
	}
	fragColor = light(vec3(core(d.r), core(d.g), core(d.b)) * bright);
}
