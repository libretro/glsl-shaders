// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/lcd-grid-v2/sunlight_shimmer.glsl

// LCD Grid v2 – Sunlight Shimmer Final Pass

// Pixel Transparency core v3.1 by mattakins
// Copyright (C) 2025-2026 Matt Akins.
// License: MIT

#pragma parameter PT_GRID				"== GRID - LCD Grid v2 == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter RSUBPIX_R				"      ↳ Red subpixel color: R" 1.0 0.0 1.0 0.01
#pragma parameter RSUBPIX_G				"          ↳ G" 0.0 0.0 1.0 0.01
#pragma parameter RSUBPIX_B				"          ↳ B" 0.0 0.0 1.0 0.01
#pragma parameter GSUBPIX_R				"      ↳ Green subpixel color: R" 0.0 0.0 1.0 0.01
#pragma parameter GSUBPIX_G				"          ↳ G" 1.0 0.0 1.0 0.01
#pragma parameter GSUBPIX_B				"          ↳ B" 0.0 0.0 1.0 0.01
#pragma parameter BSUBPIX_R				"      ↳ Blue subpixel color: R" 0.0 0.0 1.0 0.01
#pragma parameter BSUBPIX_G				"          ↳ G" 0.0 0.0 1.0 0.01
#pragma parameter BSUBPIX_B				"          ↳ B" 1.0 0.0 1.0 0.01
#pragma parameter gain					"      ↳ Gain"                    1.0 0.5 2.0 0.05
#pragma parameter gamma					"      ↳ LCD gamma"               3.0 0.5 5.0 0.1
#pragma parameter blacklevel			"      ↳ Black level"            0.05 0.0 0.5 0.01
#pragma parameter ambient				"      ↳ Ambient"                 0.0 0.0 0.5 0.01
#pragma parameter BGR					"      ↳ BGR subpixel order (OFF/ON)"                     0 0 1 1
#pragma parameter PT_GRID_BRIGHTNESS	"      ↳ Line brightness (0=Dark, 1=Light)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_COLOR_MIX		"      ↳ Line visibility on color pixels (Soft only)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_WHITE_MIX		"      ↳ Line visibility on white pixels (Soft only)" 0.0 0.0 1.0 0.05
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
#pragma parameter PT_SUNLIGHT_ENABLE 	"== SUNLIGHT SHIMMER == (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_GLARE_ENABLE 		"      ↳ Glare (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_GLARE_INTENSITY 	"          ↳ Strength" 0.15 0.0 1.0 0.05
#pragma parameter PT_GLARE_SIZE			"          ↳ Spread" 0.25 0.05 1.0 0.05
#pragma parameter PT_RAINBOW_ENABLE 	"      ↳ Rainbow shimmer (OFF/ON)" 1.0 0.0 1.0 1.0
#pragma parameter PT_RAINBOW_INTENSITY 	"          ↳ Intensity" 0.15 0.0 1.0 0.01
#pragma parameter PT_FILM_TUNING 		"          ↳ Color shift" 1.0 0.5 2.0 0.05
#pragma parameter PT_LIGHT_SPREAD 		"          ↳ Band density" 1.8 0.5 4.0 0.1
#pragma parameter PT_FILM_NOISE 		"          ↳ Film splotchiness" 0.5 0.0 1.0 0.05
#pragma parameter PT_FILM_SCALE 		"          ↳ Splotch size" 0.6 0.1 3.0 0.05
#pragma parameter PT_RAINBOW_COLORS 	"          ↳ Colors (3=Fast, 7=Full)" 7.0 3.0 7.0 2.0
#pragma parameter PT_REFLECT_ENABLE     "      ↳ Reflection (OFF/ON)" 0.0 0.0 1.0 1.0
#pragma parameter PT_REFLECT_INTENSITY  "          ↳ Strength" 0.08 0.0 0.5 0.01
#pragma parameter PT_REFLECT_SPREAD     "          ↳ Spread (lower = sharper)" 0.6 0.1 1.0 0.05
#pragma parameter PT_REFLECT_BIAS       "          ↳ Ambient floor" 0.02 0.0 0.2 0.005
#pragma parameter PT_REFLECT_WARM       "          ↳ Warm tint" 0.3 0.0 1.0 0.05
#pragma parameter PT_LIGHT_HEIGHT 		"      ↳ Light source distance (0=Flat, 1=Far)" 0.0 0.0 1.0 0.05
#pragma parameter PT_LIGHT_RANGE 		"          ↳ Tilt range" 0.6 0.0 2.0 0.05
#pragma parameter PT_LIGHT_X 			"          ↳ X" 0.5 -1.0 2.0 0.01
#pragma parameter PT_LIGHT_Y 			"          ↳ Y" 0.5 -1.0 2.0 0.01

#define PT_GRID_OPAQUE
#define PT_LIGHT_FIELD
#define PT_CUSTOM_LCD
// LCD Grid v2 – Parameters

// Each family declares PT_GRID first so it heads the grid section, and
// includes this file after its own controls so these close the section. They
// mix grid brightness into pixel transparency. In Accurate placement the LCD
// input is grid-free, so they have no effect there.

// Final-pass transparency shared by all grids. Source sampling stays nearest.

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
uniform float PT_GRID;
uniform float RSUBPIX_R;
uniform float RSUBPIX_G;
uniform float RSUBPIX_B;
uniform float GSUBPIX_R;
uniform float GSUBPIX_G;
uniform float GSUBPIX_B;
uniform float BSUBPIX_R;
uniform float BSUBPIX_G;
uniform float BSUBPIX_B;
uniform float gain;
uniform float gamma;
uniform float blacklevel;
uniform float ambient;
uniform float BGR;
uniform float PT_GRID_BRIGHTNESS;
uniform float PT_GRID_COLOR_MIX;
uniform float PT_GRID_WHITE_MIX;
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
uniform float PT_SUNLIGHT_ENABLE;
uniform float PT_GLARE_ENABLE;
uniform float PT_GLARE_INTENSITY;
uniform float PT_GLARE_SIZE;
uniform float PT_RAINBOW_ENABLE;
uniform float PT_RAINBOW_INTENSITY;
uniform float PT_FILM_TUNING;
uniform float PT_LIGHT_SPREAD;
uniform float PT_FILM_NOISE;
uniform float PT_FILM_SCALE;
uniform float PT_RAINBOW_COLORS;
uniform float PT_REFLECT_ENABLE;
uniform float PT_REFLECT_INTENSITY;
uniform float PT_REFLECT_SPREAD;
uniform float PT_REFLECT_BIAS;
uniform float PT_REFLECT_WARM;
uniform float PT_LIGHT_HEIGHT;
uniform float PT_LIGHT_RANGE;
uniform float PT_LIGHT_X;
uniform float PT_LIGHT_Y;
#else
#define PT_GRID 0.0
#define RSUBPIX_R 1.0
#define RSUBPIX_G 0.0
#define RSUBPIX_B 0.0
#define GSUBPIX_R 0.0
#define GSUBPIX_G 1.0
#define GSUBPIX_B 0.0
#define BSUBPIX_R 0.0
#define BSUBPIX_G 0.0
#define BSUBPIX_B 1.0
#define gain 1.0
#define gamma 3.0
#define blacklevel 0.05
#define ambient 0.0
#define BGR 0.0
#define PT_GRID_BRIGHTNESS 0.0
#define PT_GRID_COLOR_MIX 0.0
#define PT_GRID_WHITE_MIX 0.0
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
#define PT_SUNLIGHT_ENABLE 1.0
#define PT_GLARE_ENABLE 1.0
#define PT_GLARE_INTENSITY 0.15
#define PT_GLARE_SIZE 0.25
#define PT_RAINBOW_ENABLE 1.0
#define PT_RAINBOW_INTENSITY 0.15
#define PT_FILM_TUNING 1.0
#define PT_LIGHT_SPREAD 1.8
#define PT_FILM_NOISE 0.5
#define PT_FILM_SCALE 0.6
#define PT_RAINBOW_COLORS 7.0
#define PT_REFLECT_ENABLE 0.0
#define PT_REFLECT_INTENSITY 0.08
#define PT_REFLECT_SPREAD 0.6
#define PT_REFLECT_BIAS 0.02
#define PT_REFLECT_WARM 0.3
#define PT_LIGHT_HEIGHT 0.0
#define PT_LIGHT_RANGE 0.6
#define PT_LIGHT_X 0.5
#define PT_LIGHT_Y 0.5
#endif

uniform vec3 Accelerometer;

// Constant across the pass; integer cells are rounded on use.
COMPAT_VARYING vec2 shadow_origin;
COMPAT_VARYING vec2 shadow_offset_uv;
COMPAT_VARYING vec2 shadow_phase_low;
COMPAT_VARYING vec2 shadow_phase_high;
COMPAT_VARYING vec3 backing_palette;
COMPAT_VARYING vec3 polarizer_color;
#ifdef PT_LIGHT_FIELD
COMPAT_VARYING vec2 light_pos;
COMPAT_VARYING vec2 light_coord;
#endif

// The final pass reads its previous pass as Source: LightField with Sunlight,
// otherwise LCDInput.
#ifdef PT_LIGHT_FIELD
#define LightFieldTexture Texture
#define LightFieldTextureSize TextureSize
#define LightFieldInputSize InputSize
#else
#define LCDInputTexture Texture
#define LCDInputTextureSize TextureSize
#define LCDInputInputSize InputSize
#endif

#if defined(VERTEX)

#ifdef PT_CUSTOM_LCD
void prepareLCD();
#endif

// Extract tilt as a normalized 2D vector.
// Returns values in -1 to 1 range. Returns vec2(0.0) if input is near-zero.
vec2 getOrientedTilt(vec3 accel) {
    float magnitude = length(accel);
    if (magnitude < 0.01) return vec2(0.0);
    vec3 dir = accel / magnitude;
    return vec2(-dir.x, dir.y);
}

void main() {
    gl_Position = MVPMatrix * VertexCoord;
#ifdef PT_CUSTOM_LCD
    prepareLCD();
#endif
    if (PT_PALETTE < 1.5) backing_palette = vec3(0.651, 0.675, 0.518);
    else if (PT_PALETTE < 2.5) backing_palette = vec3(0.72, 0.73, 0.66);
    else if (PT_PALETTE < 3.5) backing_palette = vec3(0.766, 0.73, 0.763);
    else backing_palette = vec3(0.76); // Aluminum (spectrally neutral)
    // Normalize brightness across palette modes (match Warm1's max channel).
    backing_palette *= 0.675 / max(backing_palette.r, max(backing_palette.g, backing_palette.b));
    // Front polarizer tint for light crossing it twice: the single-pass tint
    // (0.97, 1.0, 0.93) squared. Intensity 0.5 approximates a single pass.
    polarizer_color = mix(vec3(1.0), vec3(0.94, 1.0, 0.865), PT_POLARIZER_TINT);

    vTexCoord = outputCoord();
    vec2 texel = vec2(1.0) / OutputSize;

    // Resolution scale for shadow compensation (reference: 640x480)
    float scale_x = OutputSize.x / 640.0;
    float scale_y = OutputSize.y / 480.0;
    float shadow_scale_factor = sqrt(scale_x * scale_y);

    // Get raw gravity tilt (-1 to 1 per axis, or 0 if no sensor data)
    vec2 gravity = vec2(0.0);
    bool has_sensors = false;

    if (PT_ACCEL_ENABLE > 0.5) {
        vec3 accel = Accelerometer;
        has_sensors = length(accel) > 0.01;
        if (has_sensors) {
            gravity = getOrientedTilt(accel);
            gravity = clamp(gravity * PT_ACCEL_SENSITIVITY, vec2(-1.0), vec2(1.0));
        }
    }

    // Shadow offset: motion or static.
    vec2 shadow_offset_raw;
    if (PT_SHADOW_MOTION > 0.5 && PT_ACCEL_ENABLE > 0.5 && has_sensors) {
        vec2 base = vec2(PT_SHADOW_MOTION_X, PT_SHADOW_MOTION_Y);
        shadow_offset_raw = base + gravity * PT_SHADOW_MAX_OFFSET;
    } else {
        shadow_offset_raw = vec2(PT_SHADOW_OFFSET_X, PT_SHADOW_OFFSET_Y);
    }
    vec2 native_offset = -shadow_offset_raw * shadow_scale_factor * texel * OrigInputSize;
    vec2 native_radius = PT_SHADOW_BLUR > 0.1
        ? PT_SHADOW_BLUR * shadow_scale_factor * texel * OrigInputSize : vec2(0.0);
    shadow_origin = floor(native_offset);
    // The viewport-scaled offset is uniform across output pixels.
    shadow_offset_uv = -shadow_offset_raw * shadow_scale_factor * texel;
    vec2 fraction = fract(native_radius);
    shadow_phase_low = min(fraction, vec2(1.0) - fraction);
    shadow_phase_high = max(fraction, vec2(1.0) - fraction);
#ifdef PT_LIGHT_FIELD
    light_pos = vec2(PT_LIGHT_X, PT_LIGHT_Y)
        + vec2(gravity.x, -gravity.y) * PT_LIGHT_RANGE;
    light_coord = (vTexCoord * (LightFieldInputSize - vec2(1.0)) + vec2(0.5)) / LightFieldTextureSize;
#endif
}
#endif

#if defined(FRAGMENT)
uniform sampler2D Texture;
#ifdef PT_LIGHT_FIELD
uniform sampler2D LCDInputTexture;
uniform vec2 LCDInputTextureSize;
uniform vec2 LCDInputInputSize;
#endif
uniform sampler2D PixelShadowCacheTexture;
uniform vec2 PixelShadowCacheTextureSize;
uniform sampler2D OrigTexture;

// ITU-R BT.709 perceptual luminance weights
#define LUMA_R 0.2126
#define LUMA_G 0.7152
#define LUMA_B 0.0722

float getPerceptualBrightness(vec3 color) {
    return (LUMA_R * color.r) + (LUMA_G * color.g) + (LUMA_B * color.b);
}

float getGameBoyRGBSum(vec3 color) {
    return (color.r + color.g + color.b) / 3.0;
}

float getBrightness(vec3 color) {
    if (PT_BRIGHTNESS_MODE < 0.5) {
        return getGameBoyRGBSum(color);
    } else {
        return getPerceptualBrightness(color);
    }
}

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float paperNoise(vec2 uv, float scale) {
    vec2 p = uv * scale * 512.0;
    if (PT_PAPER_NOISE_FAST < 0.5) {
        float n = hash(p) * 0.5 + hash(p * 2.0) * 0.25;
        return n * (7.0 / 6.0);
    }
    float n = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    for (int i = 0; i < 3; i++) {
        n += hash(p * frequency) * amplitude;
        amplitude *= 0.5;
        frequency *= 2.0;
    }
    return n;
}

vec3 generateProceduralBackground(vec2 uv) {
    vec3 baseColor = vec3(PT_BACKING_BRIGHTNESS);
    const float grainIntensity = 0.065;
    const float scale = 0.25;
    float grain = paperNoise(uv, scale);
    float grainOffset = (grain - 0.4375) * grainIntensity;
    return baseColor + vec3(grainOffset);
}

// The cache window includes every shifted source cell, even beyond screen edges.
float cachedShadow(vec2 center) {
    vec2 size = OrigInputSize;
    vec2 native = center * OrigInputSize;
    vec2 cell = clamp(floor(native) - floor(shadow_origin + vec2(0.5)), vec2(0.0), size);
    vec2 position = fract(native);
    vec2 phase = vec2(greaterThanEqual(position, shadow_phase_low))
        + vec2(greaterThanEqual(position, shadow_phase_high));
    vec4 values = fetchTexel(PixelShadowCacheTexture, vec2(3.0 * cell.x + phase.x, cell.y),
                             PixelShadowCacheTextureSize);
    return phase.y < 0.5 ? values.x : (phase.y < 1.5 ? values.y : values.z);
}

vec4 sampleLCD();

// Set by renderPixelTransparency and the final stages, written out by main().
vec4 pt_color;

bool renderPixelTransparency(out vec3 original_pixel, out float original_brightness) {
    original_pixel = vec3(1.0);
    original_brightness = 1.0;
    vec4 lcd_color = sampleLCD();

    vec4 output_color = lcd_color;

    if (PT_ENABLE < 0.5) {
        pt_color = output_color;
        return false;
    }

    original_pixel = COMPAT_TEXTURE(OrigTexture, vTexCoord * OrigInputSize / OrigTextureSize).rgb;

    // Debug: replace game image with white to isolate shader effects
    if (PT_HIDE_CONTENT > 0.5) {
        lcd_color = vec4(1.0);
        original_pixel = vec3(1.0);
        output_color = lcd_color;
    }

    float original_luma = getPerceptualBrightness(original_pixel);
    original_brightness = PT_BRIGHTNESS_MODE < 0.5
        ? getGameBoyRGBSum(original_pixel) : original_luma;
    // Highlight adjustment — negative dims lcd_color before compositing
    if (PT_HIGHLIGHTS < -0.001) {
        float luma = getPerceptualBrightness(lcd_color.rgb);
        lcd_color.rgb *= max(1.0 + PT_HIGHLIGHTS * luma, 0.0);
        output_color.rgb = lcd_color.rgb;
    }

    bool current_is_white = (original_luma > PT_THRESHOLD && min(min(original_pixel.r, original_pixel.g), original_pixel.b) > PT_THRESHOLD * 0.9);
    bool should_apply = (PT_PIXEL_MODE < 0.5) ? current_is_white : true;

    // Resolve transparency early so zero grid mix skips LCD brightness work.
    float grid_mix = current_is_white ? PT_GRID_WHITE_MIX : PT_GRID_COLOR_MIX;
    float pixel_alpha = 0.0;

    if (PT_PIXEL_MODE > 0.5 && PT_PIXEL_MODE < 1.5) {
        float no_grid_alpha = (PT_BASE_ALPHA * original_brightness) * 2.665;
        if (current_is_white && PT_WHITE_BOOST > 0.5) {
            no_grid_alpha = max(no_grid_alpha, PT_WHITE_TRANSPARENCY);
        }

        if (grid_mix <= 0.0) {
            pixel_alpha = clamp(no_grid_alpha, 0.0, 1.0);
        } else {
            float grid_alpha = (PT_BASE_ALPHA * getBrightness(lcd_color.rgb)) * 2.665;
            if (current_is_white && PT_WHITE_BOOST > 0.5) {
                grid_alpha = max(grid_alpha, PT_WHITE_TRANSPARENCY);
            }
            pixel_alpha = clamp(mix(no_grid_alpha, grid_alpha, grid_mix), 0.0, 1.0);
        }
    } else if (should_apply) {
        float no_grid_alpha = (original_brightness / 3.0) + PT_BASE_ALPHA;
        if (current_is_white && PT_WHITE_BOOST > 0.5) {
            no_grid_alpha = max(no_grid_alpha, PT_WHITE_TRANSPARENCY);
        }

        if (grid_mix <= 0.0) {
            pixel_alpha = clamp(no_grid_alpha, 0.0, 1.0);
        } else {
            float grid_alpha = (getBrightness(lcd_color.rgb) / 3.0) + PT_BASE_ALPHA;
            if (current_is_white && PT_WHITE_BOOST > 0.5) {
                grid_alpha = max(grid_alpha, PT_WHITE_TRANSPARENCY);
            }
            pixel_alpha = clamp(mix(no_grid_alpha, grid_alpha, grid_mix), 0.0, 1.0);
        }
    }

    vec4 background = vec4(0.0);
    if (should_apply && pixel_alpha > 0.0) {
        background = vec4(generateProceduralBackground(vTexCoord), 1.0);
    }

    // Drop shadows (suppressed in debug mode 2)
    if (should_apply && pixel_alpha > 0.0 && PT_SHADOW_OPACITY > 0.0 && PT_SHADOW_ENABLE > 0.5 && PT_HIDE_CONTENT < 1.5) {
        vec2 shadow_offset = shadow_offset_uv;

        float shadow_strength = cachedShadow(vTexCoord + shadow_offset) * PT_SHADOW_OPACITY;

        // Deadzone — suppress faint shadows from near-white pixels
        float deadzone = (1.0 - PT_THRESHOLD) * PT_SHADOW_OPACITY;
        if (deadzone > 0.001) {
            shadow_strength = smoothstep(0.0, deadzone, shadow_strength) * shadow_strength;
        }

        background.rgb = mix(background.rgb, background.rgb * 0.2, shadow_strength);
    }

    // Background tinting
    if (should_apply && pixel_alpha > 0.0 && PT_PALETTE > 0.5) {
        vec3 bg_palette_color = backing_palette;

        vec3 tinted_background = clamp(
                vec3(
                    bg_palette_color.r + mix(-1.0, 1.0, background.r),
                    bg_palette_color.g + mix(-1.0, 1.0, background.g),
                    bg_palette_color.b + mix(-1.0, 1.0, background.b)
                ), 0.0, 1.0
            );

        background.rgb = mix(background.rgb, tinted_background, PT_PALETTE_INTENSITY);
    }

    if (should_apply && pixel_alpha > 0.0) {
        output_color.rgb = mix(lcd_color.rgb, background.rgb, pixel_alpha);
    }

    // === Shared post-compositing ===

    // === Polarizer Tint ===
    // Iodine-PVA front polarizer, double-pass tint (set in the vertex stage).
    if (PT_POLARIZER > 0.5 && PT_POLARIZER_TINT > 0.001) {
        vec3 polarizer = polarizer_color;
        output_color.rgb *= polarizer;
    }

    // Highlight adjustment — positive brightens after compositing (pure visual lift)
    if (PT_HIGHLIGHTS > 0.001) {
        float luma = getPerceptualBrightness(output_color.rgb);
        output_color.rgb = clamp(output_color.rgb * (1.0 + PT_HIGHLIGHTS * luma), 0.0, 1.0);
    }

    // Saturation
    if (abs(PT_SATURATION - 1.0) > 0.001) {
        float luma = getPerceptualBrightness(output_color.rgb);
        output_color.rgb = clamp(mix(vec3(luma), output_color.rgb, PT_SATURATION), 0.0, 1.0);
    }

    // Anti-banding dither — breaks up 8-bit quantization artifacts in smooth gradients
    // Leave dither to the final light pass when used in the split Shimmer pipeline.

    pt_color = output_color;
    return true;
}
#endif
// LCD Grid v2 – Grid
// Adapted from LCD Grid v2 by cgwg.

COMPAT_VARYING vec3 grid_red;
COMPAT_VARYING vec3 grid_green;
COMPAT_VARYING vec3 grid_blue;
COMPAT_VARYING float grid_line_linear;

#if defined(VERTEX)
void prepareLCD() {
    grid_red = pow(vec3(RSUBPIX_R, RSUBPIX_G, RSUBPIX_B), vec3(2.2));
    grid_green = pow(vec3(GSUBPIX_R, GSUBPIX_G, GSUBPIX_B), vec3(2.2));
    grid_blue = pow(vec3(BSUBPIX_R, BSUBPIX_G, BSUBPIX_B), vec3(2.2));
    grid_line_linear = pow(PT_GRID_BRIGHTNESS, 2.2);
}
#endif

#if defined(FRAGMENT)
uniform sampler2D PTIntegratedXTexture;
uniform vec2 PTIntegratedXTextureSize;
uniform vec2 PTIntegratedXInputSize;
uniform sampler2D PTIntegratedYTexture;
uniform vec2 PTIntegratedYTextureSize;
uniform vec2 PTIntegratedYInputSize;

vec3 gridLinear(vec3 color) {
    return pow(gain * color + vec3(blacklevel), vec3(gamma)) + vec3(ambient);
}

// Inverse of gridLinear.
vec3 gridDisplay(vec3 color) {
    vec3 encoded = pow(max(color - vec3(ambient), vec3(0.0)), vec3(1.0 / gamma));
    return (encoded - vec3(blacklevel)) / gain;
}

vec3 gridEncode(vec3 color) {
    return pow(mat3(grid_red, grid_green, grid_blue) * color, vec3(1.0 / 2.2));
}

// Fill only the uncovered subpixel area; retain the original dark-line path.
vec3 gridEncodeLines(vec3 color, vec4 left, vec4 right, vec4 vertical) {
    if (PT_GRID_BRIGHTNESS > 0.0) {
        vec3 coverage = (left.rgb + right.rgb) * (vertical.x + vertical.y);
        vec3 gaps = clamp(vec3(1.0) - coverage, 0.0, 1.0);
        vec3 linear = mat3(grid_red, grid_green, grid_blue) * color;
        return pow(linear + grid_line_linear * gaps, vec3(1.0 / 2.2));
    }
    return gridEncode(color);
}

void gridWeights(vec2 uv, out vec4 left, out vec4 right, out vec4 vertical) {
    vec2 extent = vec2(PTIntegratedXInputSize.x, PTIntegratedYInputSize.y);
    vec2 pixel = clamp(floor(uv * extent), vec2(0.0), extent - vec2(1.0));
    left = fetchTexel(PTIntegratedXTexture, vec2(pixel.x, 0.0), PTIntegratedXTextureSize);
    right = fetchTexel(PTIntegratedXTexture, vec2(pixel.x, 1.0), PTIntegratedXTextureSize);
    vertical = fetchTexel(PTIntegratedYTexture, vec2(0.0, pixel.y), PTIntegratedYTextureSize);
}

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    vec4 left, right, vertical;
    gridWeights(uv, left, right, vertical);
    vec3 linearColor = gridLinear(color);
    // Preserve the source shader's summation order, including non-diagonal matrices.
    vec3 weighted = linearColor * left.rgb * vertical.x + linearColor * right.rgb * vertical.y
                  + linearColor * left.rgb * vertical.y + linearColor * right.rgb * vertical.x;
    return gridEncodeLines(weighted, left, right, vertical);
}
#endif

#if defined(FRAGMENT)
#ifdef PT_CUSTOM_LCD
vec4 finishGrid(vec4 color) {
    if (PT_GRID > 0.5) {
        // Gamma-based grids require nonnegative display colour.
        color.rgb = applyGrid(max(color.rgb, vec3(0.0)), vTexCoord, OutputSize);
#ifdef PT_GRID_OPAQUE
        color.a = 1.0;
#endif
    }
    return color;
}
#endif

#ifdef PT_LIGHT_FIELD

// Apply optical tint to full-resolution game pixels and LCD detail.
// Screen order: the rainbow tints light that passes through the pixels, the
// opaque grid gaps block it, and the front sheen and glare sit on top.
vec4 applyCachedSunlight(vec4 output_color, vec3 original_pixel, float original_brightness, bool effects_enabled) {
    bool lit = effects_enabled && PT_SUNLIGHT_ENABLE > 0.5 &&
        (PT_RAINBOW_ENABLE > 0.5 || PT_GLARE_ENABLE > 0.5 || PT_REFLECT_ENABLE > 0.5);
    vec4 light_sample = vec4(0.0);
    float dist_sq = 0.0;

    if (lit) {
        light_sample = COMPAT_TEXTURE(LightFieldTexture, light_coord);
        float aspect_ratio = OutputSize.x / OutputSize.y;
        vec2 to_light = (vTexCoord - light_pos) * vec2(aspect_ratio, 1.0);
        if (PT_REFLECT_ENABLE > 0.5) {
            dist_sq = dot(to_light, to_light);
        }

        // Rainbow effect — QWP chromatic dispersion with 3D light source geometry.
        if (PT_RAINBOW_ENABLE > 0.5 && PT_RAINBOW_INTENSITY > 0.001 && any(notEqual(output_color.rgb, vec3(0.0)))) {
            vec3 tint = light_sample.rgb;
            float tint_strength = PT_RAINBOW_INTENSITY;

            // Brightness gating — rainbow light double-passes through the LC layer,
            // so dark pixels attenuate the reflection. Linear with 0.03 floor from
            // ~30:1 contrast ratio of reflective TFT.
            float reflectivity = mix(0.03, 1.0, original_brightness);
            tint_strength *= reflectivity;

            // Color filter: the rainbow light crosses the pixel's colour filter
            // twice, in and out.
            tint *= original_pixel * original_pixel;

            // Luminance-preserving tint blend:
            // Multiply by the spectral tint (shifts color), then restore original luminance.
            vec3 tinted = output_color.rgb * mix(vec3(1.0), tint, tint_strength);
            float orig_luma = getPerceptualBrightness(output_color.rgb);
            float tinted_luma = getPerceptualBrightness(tinted);
            if (tinted_luma > 0.001) {
                tinted *= orig_luma / tinted_luma;
            }
            output_color.rgb = tinted;
        }
    }

    output_color = finishGrid(output_color);

    if (lit) {
        // Ambient front-surface reflection — broad sheen centered on the light source.
        if (PT_REFLECT_ENABLE > 0.5) {
            float spread_sq = PT_REFLECT_SPREAD * PT_REFLECT_SPREAD;
            float reflect_strength = exp(-dist_sq / (2.0 * spread_sq));
            reflect_strength = reflect_strength * PT_REFLECT_INTENSITY + PT_REFLECT_BIAS;
            vec3 reflect_color = mix(vec3(1.0), vec3(1.0, 0.95, 0.85), PT_REFLECT_WARM);
            output_color.rgb += reflect_color * reflect_strength;
        }

        // Specular glare — soft white hotspot centered on the light source.
        if (PT_GLARE_ENABLE > 0.5 && PT_GLARE_INTENSITY > 0.001) {
            float glare_strength = light_sample.a;
            output_color.rgb = mix(output_color.rgb, vec3(1.0), clamp(glare_strength, 0.0, 0.85));
        }
    }
    return output_color;
}
#endif

vec4 sampleLCD() {
    return COMPAT_TEXTURE(LCDInputTexture, vTexCoord * LCDInputInputSize / LCDInputTextureSize);
}

void main() {
    vec3 original_pixel;
    float original_brightness;
    bool effects_enabled = renderPixelTransparency(original_pixel, original_brightness);
#ifdef PT_LIGHT_FIELD
    // Sunlight places the grid between the rainbow and the front-surface glare.
    pt_color = applyCachedSunlight(pt_color, original_pixel, original_brightness, effects_enabled);
#else
    pt_color = finishGrid(pt_color);
#endif
    // Dither whenever Pixel Transparency runs, including with Sunlight off; nothing when it is disabled.
#ifdef PT_LIGHT_FIELD
    if (effects_enabled)
#else
    if (effects_enabled && PT_DEFER_DITHER < 0.5)
#endif
        pt_color.rgb += (hash(outputPixel() + vec2(0.5)) - 0.5) / 255.0;
    FragColor = pt_color;
}
#endif
