#version 440
// Siri's listening wave. A GLSL port of Siri27SiriAnimation (https://github.com/WillSuo-Github/Siri27SiriAnimation),
// changed to settle without overshoot.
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
void main() {
	float t = u.time, aspect = u.w / u.h;
	float low = clamp(0.45 + 0.45 * sin(t * 0.8) * sin(t * 0.37 + 1.0), 0.0, 1.0);
	float mid = clamp(0.40 + 0.40 * sin(t * 1.7 + 2.0) * sin(t * 0.53), 0.0, 1.0);
	float high = clamp(0.30 + 0.30 * sin(t * 2.9 + 4.0) * sin(t * 0.71 + 2.0), 0.0, 1.0);
	float drift = mod(t, 62.831853) * 2.4, voice = 0.7 + 0.6 * u.level;
	float a1 = (0.32 + 0.06 * low) * voice, a2 = a1 + (0.05 * mid + 0.06 * high) * voice;
	float ab = 2.6 + 0.8 * mid + 0.5 * high, inten = 0.01 * (2.0 + 1.5 * low), soft = 0.01 * (2.5 + 0.4 * mid);
	float wide = max(aspect / 0.6, 1.0), fill = 3.0 * inten;
	float sx = (qt_TexCoord0.x * 2.0 - 1.0) * aspect, ux = sx / 0.6, xn = ux / wide;
	float env = cos(1.5707963 * min(abs(0.9 * xn), 1.0)); env *= env;
	float side = exp(-(xn * 1.7) * (xn * 1.7));
	float screen = 1.0 - qt_TexCoord0.y * 2.0, py = screen / 0.6;
	float e = clamp((abs(screen) - 1.0) / -0.4, 0.0, 1.0), edge = e * e * (3.0 - 2.0 * e);
	float main_ = a1 * env * sin(ux * 1.1 + drift);
	vec3 col = vec3(0.0);
	for (int s = 0; s < 4; s++) {
		float yl = a2 * env * sin(ux + drift - ab + 2.0 * ab * float(s) / 3.0), d = py - yl;
		float gap = max(0.0, max(py - max(main_, yl), min(main_, yl) - py));
		float v = inten / (sqrt(d * d + soft * soft) + 0.03) + fill / (gap + 0.08);
		col += v * (s == 0 ? vec3(1, 0, 0) : s == 1 ? vec3(1, 1, 0) : s == 2 ? vec3(0, 1, 1) : vec3(0, 0, 1));
	}
	float dm = py - main_, white = 0.5 * inten / (sqrt(dm * dm + soft * soft) + 0.03);
	col = col * 0.5 + white;
	col = col * sqrt(max(col, 0.0)) * edge * side;
	fragColor = light(col);
}
