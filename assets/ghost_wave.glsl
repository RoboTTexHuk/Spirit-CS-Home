// shaders/ghost_wave.glsl
// Full working fragment shader for Flutter (Impeller).
// Produces a wavy ghost-like effect around the text "Spirit CShome"
// in white–violet hues on a black background.
//
// Uniforms layout (must match main.dart setFloat order):
// 0: u_resolution.x
// 1: u_resolution.y
// 2: u_time
// 3: u_aspect
// 4: u_pr
// 5: u_pg
// 6: u_pb
// 7: u_sr
// 8: u_sg
// 9: u_sb
// 10: u_glow
// Sampler binding 0: u_text

precision mediump float;

uniform float u_resolution_x;
uniform float u_resolution_y;
uniform float u_time;
uniform float u_aspect;
uniform float u_pr;
uniform float u_pg;
uniform float u_pb;
uniform float u_sr;
uniform float u_sg;
uniform float u_sb;
uniform float u_glow;

layout(binding = 0) uniform sampler2D u_text;

out vec4 fragColor;

vec2 u_resolution() { return vec2(u_resolution_x, u_resolution_y); }

float sdGhost(vec2 p) {
  // Simple SDF for rounded ghost: head + body and wavy bottom.
  float head = length(p - vec2(0.0, 0.25)) - 0.22;
  float body = max(abs(p.x) - 0.28, (p.y + 0.05)) - 0.12;

  // Bottom wave
  float wave = sin((p.x + u_time * 1.6) * 8.0) * 0.04;
  float bottom = p.y + 0.32 + wave;

  float shape = min(max(-body, head), bottom);
  return shape;
}

float glow(float d, float r, float intensity) {
  return pow(r / max(d, 1e-5), intensity);
}

void main() {
  vec2 res = u_resolution();
  vec2 uv = gl_FragCoord.xy / res;

  // Normalize to -1..1 with aspect correction
  vec2 p = uv * 2.0 - 1.0;
  p.x *= res.x / res.y;

  // Wobble and swirl
  float wobble = sin(u_time * 2.0) * 0.03;
  p.x += sin(p.y * 5.0 + u_time * 2.0) * 0.03 + wobble;
  p.y += cos(p.x * 4.0 - u_time * 1.5) * 0.02;

  float d = sdGhost(p);

  // Text mask (slightly scaled/centered)
  vec2 tUV = (uv - 0.5) * vec2(0.92, 0.92) + 0.5;
  vec4 textCol = texture(u_text, tUV);
  float textMask = textCol.a; // 0..1 alpha

  vec3 primary = vec3(u_pr, u_pg, u_pb);
  vec3 secondary = vec3(u_sr, u_sg, u_sb);

  // Inside ghost body
  float inside = smoothstep(0.06, -0.02, d);
  vec3 base = mix(secondary, primary, 0.7) * inside;

  // Edge glow and halo
  float edge = smoothstep(0.09, 0.0, abs(d));
  float halo = glow(abs(d), 0.12, 1.6) * u_glow;
  vec3 glowCol = mix(secondary, primary, 0.5) * (edge * 0.6 + halo * 0.4);

  // Subtle star twinkle
  float stars = fract(sin(dot(uv, vec2(12.9898,78.233))) * 43758.5453);
  float twinkle = smoothstep(0.997, 1.0, stars) * 0.25;

  vec3 color = base + glowCol + vec3(twinkle);

  // Emphasize text mask as bright core
  color += textMask * 0.35;

  // Vignette
  float vign = smoothstep(1.2, 0.2, length(uv - 0.5));
  color *= vign;

  fragColor = vec4(color, 1.0);
}