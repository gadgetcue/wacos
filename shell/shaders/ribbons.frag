#version 440
// Siri's four waves. A GLSL port of ios-siri-animation (https://github.com/neeldedkawala/ios-siri-animation).
// Copyright (c) 2026 Neel Dedkawala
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
void main() {
	float t = mod(u.time * -2.7, 628.3185), unit = u.w / 2.0, voice = 0.8 + 0.4 * u.level;
	float px = qt_TexCoord0.x * u.w, py = qt_TexCoord0.y * u.h;
	float wx = (px - unit) / unit, nx = wx / 2.3 + 0.5;
	float env = nx > 0.0 && nx < 1.0 ? pow(sin(nx * 3.14159265), 2.8) : 0.0;
	bool strip = u.h < unit * 0.6;
	float v = (py - u.h * 0.5) / (strip ? u.h / 0.9 : unit);
	float soft = strip ? clamp((1.0 - abs(2.0 * py / u.h - 1.0)) / 0.55, 0.0, 1.0) : 1.0;
	soft *= soft * (3.0 - 2.0 * soft);
	float a = clamp(nx / 0.42, 0.0, 1.0), b = clamp((1.0 - nx) / 0.42, 0.0, 1.0);
	float fade = a * a * (3.0 - 2.0 * a) * b * b * (3.0 - 2.0 * b);
	vec3 colors[4] = vec3[4](vec3(0.0, 0.1843, 1.0), vec3(0.0, 1.0, 0.8706), vec3(0.9804, 0.1216, 0.1216), vec3(1.0, 0.5765, 0.0510));
	float highs[4] = float[4](1.30, 0.70, 1.22, 0.72), thicks[4] = float[4](1.35, 0.72, 1.30, 0.75), phases[4] = float[4](0.0, 0.38, 0.75, 1.15);
	vec3 col = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float p = clamp((u.intro - float(i) / 3.0 * 0.42) / 0.58, 0.0, 1.0); p = p * p * (3.0 - 2.0 * p);
		float high = (0.2 + (highs[i] * (1.0 + 0.12 * sin(t * 1.5 + float(i) * 1.3)) - 0.2) * p) * 0.11 * voice;
		float wide = (1.0 + (thicks[i] - 1.0) * p) * 0.056 * env;
		if (wide <= 0.0) continue;
		float line = sin(wx * 1.6 + t - 4.1 * phases[i] * p) * high * env;
		float k = min(1.0, wide / (abs(v + line) + wide * 0.32));
		col += k * sqrt(k) * colors[i];
	}
	fragColor = light(col * fade * 1.15 * soft);
}
