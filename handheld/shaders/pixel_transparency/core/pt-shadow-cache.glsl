// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/core/pt-shadow-cache.glsl

/*
  ____  _          _
 |  _ \(_)_  _____| |
 | |_) | \ \/ / _ \ |
 |  __/| |>  <  __/ |
 |_|___|_/_/\_\___|_|
 |_   _| __ __ _ _ __  ___ _ __   __ _ _ __ ___ _ __   ___ _   _
   | || '__/ _` | '_ \/ __| '_ \ / _` | '__/ _ \ '_ \ / __| | | |
   | || | | (_| | | | \__ \ |_) | (_| | | |  __/ | | | (__| |_| |
   |_||_|  \__,_|_| |_|___/ .__/ \__,_|_|  \___|_| |_|\___|\__, |
                          |_|                 SHADOW CACHE  |___/
    v3.1 by mattakins
    Copyright (C) 2025-2026 Matt Akins.
    License: MIT

    Builds the source-cell shadow cache before LCD rendering.
    GLSL port of pt-shadow-cache.slang. The preset gives this pass a
    floating-point buffer and the alias PixelShadowCache.

*/

#pragma parameter PT_ENABLE 			"=== Pixel Transparency v3.1 === (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_HIDE_CONTENT 		" *  More grid styles in presets/pixel_transparency/" 0.0 0.0 2.0 1.0
#pragma parameter PT_DEFER_DITHER 		" *  Turn ON Core > Color Correction & Interframe Blending" 0.0 0.0 1.0 1.0
#pragma parameter NOTE3 				" *  Motion enabled on latest RetroArch nightly build." 0.0 0.0 1.0 1.0
#pragma parameter SECTION1 				"== COLOR ==" 0.0 0.0 1.0 1.0
#pragma parameter PT_PALETTE 			"      ↳ Backing tint (0=OFF, 1/2=Warm, 3/4=Neutral)" 3.0 0.0 4.0 1.0
#pragma parameter PT_PALETTE_INTENSITY 	"          ↳ Intensity" 1.0 0.0 2.0 0.05
#pragma parameter PT_BACKING_BRIGHTNESS "          ↳ Brightness" 0.48 0.20 0.65 0.01
#pragma parameter PT_POLARIZER 			"      ↳ Front polarizer tint (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_POLARIZER_TINT 	"          ↳ Intensity" 1.0 0.0 2.0 0.05
#pragma parameter PT_SATURATION 		"      ↳ Color saturation" 1.0 0.5 1.5 0.05
#pragma parameter PT_HIGHLIGHTS 		"      ↳ Pixel brightness (0=OFF, -Dim / +Bright)" 0.05 -1.0 1.0 0.01
#pragma parameter SECTION2 				"== TRANSPARENCY ==" 0.0 0.0 1.0 1.0
#pragma parameter PT_PIXEL_MODE 		"      ↳ Transparent pixels (0=White only, 1=Bright, 2=All)" 1.0 0.0 2.0 1.0
#pragma parameter PT_BASE_ALPHA 		"          ↳ Transparency amount" 0.20 0.0 1.0 0.01
#pragma parameter PT_THRESHOLD 			"      ↳ White pixel detection threshold" 0.90 0.0 1.0 0.01
#pragma parameter PT_WHITE_BOOST 		"      ↳ Boost white pixel transparency (OFF/ON)" 0.0 0.0 1.0 1.0
#pragma parameter PT_WHITE_TRANSPARENCY "          ↳ Boost amount" 0.50 0.0 1.0 0.01
#pragma parameter PT_BRIGHTNESS_MODE 	"      ↳ Brightness mode (Simple / Natural)" 1.0 0.0 1.0 1.0
#pragma parameter PT_SHADOW_ENABLE 		"== SHADOWS == (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_SHADOW_EDGE_ENABLE "      ↳ Screen edge shadow (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_SHADOW_MOTION 		"      ↳ Motion (OFF/ON) " 1.0 0.0 1.0 1.0
#pragma parameter PT_SHADOW_MAX_OFFSET	"          ↳ Max offset" 2.0 0.0 30.0 0.5
#pragma parameter PT_SHADOW_MOTION_X 	"          ↳ Neutral X" 2.0 -30.0 30.0 0.5
#pragma parameter PT_SHADOW_MOTION_Y 	"          ↳ Neutral Y" 2.0 -30.0 30.0 0.5
#pragma parameter PT_SHADOW_OFFSET_X 	"      ↳ X offset" 3.0 -30.0 30.0 0.5
#pragma parameter PT_SHADOW_OFFSET_Y 	"      ↳ Y offset" 3.0 -30.0 30.0 0.5
#pragma parameter PT_SHADOW_OPACITY 	"      ↳ Opacity" 0.50 0.0 1.0 0.01
#pragma parameter PT_SHADOW_BLUR 		"      ↳ Blur" 2.0 0.0 5.0 0.1
#pragma parameter PT_ACCEL_ENABLE 		"== MOTION == (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_ACCEL_SENSITIVITY 	"      ↳ Tilt sensitivity" 1.0 0.1 5.0 0.05
#pragma parameter SECTION_PERF 			"== PERFORMANCE ==" 0.0 0.0 1.0 1.0
#pragma parameter PT_PAPER_NOISE_FAST 	"      ↳ Background texture (0=Fast, 1=Full)" 1.0 0.0 1.0 1.0
#pragma parameter PT_SHADOW_FAST_BLUR 	"      ↳ Shadow blur (Fast / Smooth)" 1.0 0.0 1.0 1.0

// Shared GLSL setup: runs on GLSL 1.10 to 4.x and GLSL ES 1.00 and 3.00.
// RetroArch compiles each file twice, with VERTEX or FRAGMENT defined.

#ifdef GL_ES
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
#endif

#if defined(VERTEX)
#if __VERSION__ >= 130
#define COMPAT_VARYING out
#define COMPAT_ATTRIBUTE in
#define COMPAT_TEXTURE texture
#else
#define COMPAT_VARYING varying
#define COMPAT_ATTRIBUTE attribute
#define COMPAT_TEXTURE texture2D
#endif
COMPAT_ATTRIBUTE vec4 VertexCoord;
COMPAT_ATTRIBUTE vec4 TexCoord;
#else
#if __VERSION__ >= 130
#define COMPAT_VARYING in
#define COMPAT_TEXTURE texture
out vec4 FragColor;
#else
#define COMPAT_VARYING varying
#define FragColor gl_FragColor
#define COMPAT_TEXTURE texture2D
#endif
#endif

uniform mat4 MVPMatrix;
// Image sizes. Textures can be allocated larger than their image, so texture
// coordinates use the matching TextureSize.
uniform vec2 OutputSize;
uniform vec2 TextureSize;
uniform vec2 InputSize;
uniform vec2 OrigTextureSize;
uniform vec2 OrigInputSize;
uniform vec2 FinalViewportSize;

// RetroArch (1.22 and later) skips binding a pass alias texture whose uniform
// gets location 0, and that sampler then reads Source instead. Passes read
// their previous pass through Source, which is always bound, and keep aliases
// for older passes only.

// Position across this pass's output, 0 to 1 as in the slang version.
COMPAT_VARYING vec2 vTexCoord;

#if defined(VERTEX)
vec2 outputCoord() {
    return TexCoord.xy * TextureSize / InputSize;
}
#else
// Nearest texel by integer cell, the equivalent of texelFetch.
vec4 fetchTexel(sampler2D tex, vec2 cell, vec2 texture_size) {
    return COMPAT_TEXTURE(tex, (cell + vec2(0.5)) / texture_size);
}

// The same with clamp_to_border addressing: cells outside the image are black.
vec4 fetchTexelBorder(sampler2D tex, vec2 cell, vec2 image_size, vec2 texture_size) {
    if (any(lessThan(cell, vec2(0.0))) || any(greaterThanEqual(cell, image_size)))
        return vec4(0.0);
    return fetchTexel(tex, cell, texture_size);
}

// Output pixel index; replaces gl_FragCoord, whose origin differs between
// render targets in OpenGL.
vec2 outputPixel() {
    return floor(vTexCoord * OutputSize);
}
#endif
#ifdef PARAMETER_UNIFORM
uniform float PT_ENABLE;
uniform float PT_HIDE_CONTENT;
uniform float PT_DEFER_DITHER;
uniform float NOTE3;
uniform float SECTION1;
uniform float PT_PALETTE;
uniform float PT_PALETTE_INTENSITY;
uniform float PT_BACKING_BRIGHTNESS;
uniform float PT_POLARIZER;
uniform float PT_POLARIZER_TINT;
uniform float PT_SATURATION;
uniform float PT_HIGHLIGHTS;
uniform float SECTION2;
uniform float PT_PIXEL_MODE;
uniform float PT_BASE_ALPHA;
uniform float PT_THRESHOLD;
uniform float PT_WHITE_BOOST;
uniform float PT_WHITE_TRANSPARENCY;
uniform float PT_BRIGHTNESS_MODE;
uniform float PT_SHADOW_ENABLE;
uniform float PT_SHADOW_EDGE_ENABLE;
uniform float PT_SHADOW_MOTION;
uniform float PT_SHADOW_MAX_OFFSET;
uniform float PT_SHADOW_MOTION_X;
uniform float PT_SHADOW_MOTION_Y;
uniform float PT_SHADOW_OFFSET_X;
uniform float PT_SHADOW_OFFSET_Y;
uniform float PT_SHADOW_OPACITY;
uniform float PT_SHADOW_BLUR;
uniform float PT_ACCEL_ENABLE;
uniform float PT_ACCEL_SENSITIVITY;
uniform float SECTION_PERF;
uniform float PT_PAPER_NOISE_FAST;
uniform float PT_SHADOW_FAST_BLUR;
#else
#define PT_ENABLE 1.0
#define PT_HIDE_CONTENT 0.0
#define PT_DEFER_DITHER 0.0
#define NOTE3 0.0
#define SECTION1 0.0
#define PT_PALETTE 3.0
#define PT_PALETTE_INTENSITY 1.0
#define PT_BACKING_BRIGHTNESS 0.48
#define PT_POLARIZER 1.0
#define PT_POLARIZER_TINT 1.0
#define PT_SATURATION 1.0
#define PT_HIGHLIGHTS 0.05
#define SECTION2 0.0
#define PT_PIXEL_MODE 1.0
#define PT_BASE_ALPHA 0.20
#define PT_THRESHOLD 0.90
#define PT_WHITE_BOOST 0.0
#define PT_WHITE_TRANSPARENCY 0.50
#define PT_BRIGHTNESS_MODE 1.0
#define PT_SHADOW_ENABLE 1.0
#define PT_SHADOW_EDGE_ENABLE 1.0
#define PT_SHADOW_MOTION 1.0
#define PT_SHADOW_MAX_OFFSET 2.0
#define PT_SHADOW_MOTION_X 2.0
#define PT_SHADOW_MOTION_Y 2.0
#define PT_SHADOW_OFFSET_X 3.0
#define PT_SHADOW_OFFSET_Y 3.0
#define PT_SHADOW_OPACITY 0.50
#define PT_SHADOW_BLUR 2.0
#define PT_ACCEL_ENABLE 1.0
#define PT_ACCEL_SENSITIVITY 1.0
#define SECTION_PERF 0.0
#define PT_PAPER_NOISE_FAST 1.0
#define PT_SHADOW_FAST_BLUR 1.0
#endif

// Zero when the frontend has no sensor uniforms, which keeps the static offset.
uniform vec3 Accelerometer;

// Constant across the pass; integer cells are rounded on use.
COMPAT_VARYING vec2 shadow_origin;
COMPAT_VARYING vec2 native_radius;

#if defined(VERTEX)
void main() {
    gl_Position = MVPMatrix * VertexCoord;
    vTexCoord = outputCoord();
    vec2 offset = vec2(PT_SHADOW_OFFSET_X, PT_SHADOW_OFFSET_Y);
    if (PT_ACCEL_ENABLE > 0.5 && PT_SHADOW_MOTION > 0.5) {
        float magnitude = length(Accelerometer);
        if (magnitude > 0.01) {
            vec2 gravity = clamp(vec2(-Accelerometer.x, Accelerometer.y)
                / magnitude * PT_ACCEL_SENSITIVITY, vec2(-1.0), vec2(1.0));
            offset = vec2(PT_SHADOW_MOTION_X, PT_SHADOW_MOTION_Y)
                + gravity * PT_SHADOW_MAX_OFFSET;
        }
    }
    vec2 viewport_texel = vec2(1.0) / FinalViewportSize;
    float scale = sqrt((FinalViewportSize.x / 640.0)
        * (FinalViewportSize.y / 480.0));
    vec2 native_offset = -offset * scale * viewport_texel * OrigInputSize;
    shadow_origin = floor(native_offset);
    native_radius = PT_SHADOW_BLUR > 0.1
        ? PT_SHADOW_BLUR * scale * viewport_texel * OrigInputSize
        : vec2(0.0);
}

#elif defined(FRAGMENT)
uniform sampler2D OrigTexture;

// Shared nearest-filtered kernel for cached cells and samples outside the image.
float adaptiveShadowCaster(vec2 cell, vec2 size) {
    if (any(lessThan(cell, vec2(0.0))) || any(greaterThanEqual(cell, size)))
        return PT_SHADOW_EDGE_ENABLE > 0.5 ? 1.0 : 0.0;
    vec3 color = fetchTexel(OrigTexture, cell, OrigTextureSize).rgb;
    float brightness = PT_BRIGHTNESS_MODE < 0.5
        ? (color.r + color.g + color.b) / 3.0
        : (0.2126 * color.r) + (0.7152 * color.g) + (0.0722 * color.b);
    return 1.0 - brightness;
}

// Integer tap positions keep very narrow phase intervals stable at large sizes.
float shadowPhase(vec2 cell, vec2 phase, vec2 size) {
    vec2 whole = floor(native_radius);
    vec2 lower_first = vec2(lessThanEqual(fract(native_radius), vec2(0.5)));
    vec2 lower_cross = vec2(greaterThanEqual(phase, vec2(2.0)))
        + vec2(equal(phase, vec2(1.0))) * lower_first;
    vec2 upper_cross = vec2(greaterThanEqual(phase, vec2(2.0)))
        + vec2(equal(phase, vec2(1.0))) * (vec2(1.0) - lower_first);
    vec2 low = cell - whole - vec2(1.0) + lower_cross;
    vec2 high = cell + whole + upper_cross;
    // Fast blur: 5-tap cross, Gaussian weights center=4, cardinal=2 (total 12).
    float value = adaptiveShadowCaster(cell, size) * 4.0;
    value += adaptiveShadowCaster(vec2(low.x, cell.y), size) * 2.0;
    value += adaptiveShadowCaster(vec2(high.x, cell.y), size) * 2.0;
    value += adaptiveShadowCaster(vec2(cell.x, low.y), size) * 2.0;
    value += adaptiveShadowCaster(vec2(cell.x, high.y), size) * 2.0;
    if (PT_SHADOW_FAST_BLUR < 0.5) return value / 12.0;
    // Smooth blur: full 3x3 grid, center=4, edge=2, corner=1 (total 16).
    value += adaptiveShadowCaster(low, size);
    value += adaptiveShadowCaster(vec2(high.x, low.y), size);
    value += adaptiveShadowCaster(vec2(low.x, high.y), size);
    value += adaptiveShadowCaster(high, size);
    return value / 16.0;
}

void main() {
    vec2 output_cell = outputPixel();
    vec2 size = OrigInputSize;
    // Three cache texels per source cell; the +0.5 keeps the division exact.
    float window_x = floor((output_cell.x + 0.5) / 3.0);
    float phase = output_cell.x - 3.0 * window_x;
    vec2 window_cell = vec2(window_x, output_cell.y);
    if (any(greaterThan(window_cell, size))) discard;
    vec2 cell = floor(shadow_origin + vec2(0.5)) + window_cell;
    vec2 radius = native_radius;
    if (PT_SHADOW_BLUR <= 0.1) {
        float value = adaptiveShadowCaster(cell, size);
        FragColor = vec4(value, value, value, 1.0);
        return;
    }
    if (all(lessThan(radius, vec2(0.499)))) {
        // Small kernels need only the current cell and its immediate neighbors.
        float side = phase - 1.0;
        float middle = adaptiveShadowCaster(cell, size);
        float up = adaptiveShadowCaster(cell + vec2(0.0, -1.0), size);
        float down = adaptiveShadowCaster(cell + vec2(0.0, 1.0), size);
        float other = adaptiveShadowCaster(cell + vec2(side, 0.0), size);
        if (PT_SHADOW_FAST_BLUR < 0.5) {
            float horizontal = 6.0 * middle + 2.0 * other;
            FragColor = vec4((horizontal + 2.0 * up + 2.0 * middle) / 12.0,
                             (horizontal + 4.0 * middle) / 12.0,
                             (horizontal + 2.0 * middle + 2.0 * down) / 12.0, 1.0);
        } else {
            float hmiddle = 3.0 * middle + other;
            float hup = 3.0 * up + adaptiveShadowCaster(cell + vec2(side, -1.0), size);
            float hdown = 3.0 * down + adaptiveShadowCaster(cell + vec2(side, 1.0), size);
            FragColor = vec4((hup + 3.0 * hmiddle) / 16.0, hmiddle / 4.0,
                             (3.0 * hmiddle + hdown) / 16.0, 1.0);
        }
        return;
    }
    FragColor = vec4(shadowPhase(cell, vec2(phase, 0.0), size),
                     shadowPhase(cell, vec2(phase, 1.0), size),
                     shadowPhase(cell, vec2(phase, 2.0), size), 1.0);
}
#endif
