// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/authentic_gbc_fast/cache_x.glsl

// Authentic GBC – X Coverage Cache
// Adapted from authentic_gbc/authentic_gbc_fast.slang by fishku.
// Cache one-dimensional grid overlap at the final viewport's pixel spacing.
// GLSL port of cache_x.slang. The preset gives this pass a floating-point
// buffer and the alias PTGridXCache.

// Pixel Transparency core v3.1 by mattakins
// Copyright (C) 2025-2026 Matt Akins.
// License: MIT

#pragma parameter PT_GRID						"== GRID - Authentic GBC == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter AUTH_GBC_BRIG					"      ↳ Add brightness" 0.6 0.0 1.0 0.05
#pragma parameter AUTH_GBC_BLUR					"      ↳ Anti-banding smoothing" 0.3 0.0 1.0 0.05
#pragma parameter AUTH_GBC_SUBPX				"      ↳ Subpixel rendering (OFF/ON)" 0.0 0.0 1.0 1.0
#pragma parameter AUTH_GBC_SUBPX_ORIENTATION	"          ↳ Layout (0=RGB, 1=RGB vert., 2=BGR, 3=BGR vert.)" 0.0 0.0 3.0 1.0
#pragma parameter PT_GRID_STRENGTH				"      ↳ Strength" 1.0 0.0 1.0 0.05
#pragma parameter PT_GRID_BRIGHTNESS			"      ↳ Line brightness (0=Dark, 1=Light)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_COLOR_MIX		"      ↳ Line visibility on color pixels (Soft only)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_WHITE_MIX		"      ↳ Line visibility on white pixels (Soft only)" 0.0 0.0 1.0 0.05

// Authentic GBC – Parameters

// Controls for the integrated Authentic GBC grid. The Authentic GBC controls
// keep upstream's names, defaults and ranges; only their labels are restyled.

// Each family declares PT_GRID first so it heads the grid section, and
// includes this file after its own controls so these close the section. They
// mix grid brightness into pixel transparency. In Accurate placement the LCD
// input is grid-free, so they have no effect there.
#define PT_GRID_AXIS_ONLY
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
uniform float AUTH_GBC_BRIG;
uniform float AUTH_GBC_BLUR;
uniform float AUTH_GBC_SUBPX;
uniform float AUTH_GBC_SUBPX_ORIENTATION;
uniform float PT_GRID_STRENGTH;
uniform float PT_GRID_BRIGHTNESS;
uniform float PT_GRID_COLOR_MIX;
uniform float PT_GRID_WHITE_MIX;
#else
#define PT_GRID 0.0
#define AUTH_GBC_BRIG 0.6
#define AUTH_GBC_BLUR 0.3
#define AUTH_GBC_SUBPX 0.0
#define AUTH_GBC_SUBPX_ORIENTATION 0.0
#define PT_GRID_STRENGTH 1.0
#define PT_GRID_BRIGHTNESS 0.0
#define PT_GRID_COLOR_MIX 0.0
#define PT_GRID_WHITE_MIX 0.0
#endif

// Authentic GBC Fast – Grid
// Adapted from Authentic GBC Fast by fishku.
// Copyright (C) 2024-2025 fishku.
// License: Public domain (CC0).
//
// The files in this folder are under the same license.

// Grid geometry and sampling coordinates shared by the separate stages.
#ifdef PT_GRID_AXIS_ONLY
COMPAT_VARYING vec4 lcd_subpx_rect1;
COMPAT_VARYING vec4 lcd_subpx_rect2;
COMPAT_VARYING vec4 lcd_geometry;
#endif
COMPAT_VARYING vec3 lcd_coord;
COMPAT_VARYING vec2 lcd_scale;

#if defined(VERTEX)
// Authentic GBC – Shared Vertex Setup
// From authentic_gbc/shared.inc by fishku, Copyright (C) 2024-2025, public domain (CC0).
// This is the bulk of the shared vertex shader.

// rot_corr = (1, 0, -1, 0) indexed by a whole number 0 to 3.
float rot_corr(float index) {
    return index < 0.5 ? 1.0 : (index < 1.5 ? 0.0 : (index < 2.5 ? -1.0 : 0.0));
}

void calculate_lcd_params(vec2 source_size, vec2 output_size, float rotation, float use_subpx,
                          float subpx_orientation, float brightness_boost, vec2 tex_coord,
                          inout vec4 lcd_subpx_rect1, inout vec4 lcd_subpx_rect2,
                          inout vec2 subpx_offset_in_px, inout vec2 tx_coord, inout vec2 tx_to_px,
                          inout vec2 tx_orig_offs) {
    subpx_offset_in_px = use_subpx / 3.0 *
                         vec2(rot_corr(mod(rotation + subpx_orientation, 4.0)),
                              rot_corr(mod(rotation + subpx_orientation + 3.0, 4.0)));
    tx_coord = tex_coord * source_size;
    tx_to_px = output_size / source_size;
    // As determined by counting pixels on a photo.
    const vec2 subpx_ratio = vec2(0.296, 0.910);
    const vec2 notch_ratio = vec2(0.115, 0.166);
    // Scale the subpixel and notch sizes with the brightness parameter.
    // The maximally bright numbers are chosen manually.
    vec2 lcd_subpx_size_in_px = tx_to_px * mix(subpx_ratio, vec2(0.75, 0.93), brightness_boost);
    vec2 notch_size_in_px = tx_to_px * mix(notch_ratio, vec2(0.29, 0.17), brightness_boost);
    lcd_subpx_rect1 = vec4(vec2(0.0), lcd_subpx_size_in_px - vec2(0.0, notch_size_in_px.y));
    lcd_subpx_rect2 =
        vec4(notch_size_in_px.x, lcd_subpx_size_in_px.y - notch_size_in_px.y, lcd_subpx_size_in_px);
    tx_orig_offs = (tx_to_px - lcd_subpx_size_in_px) * 0.5;
}

uniform int Rotation;

void prepareLCD() {
    vec2 subpx_offset, tx_coord, tx_to_px, tx_orig_offs;
    vec4 subpx_rect1, subpx_rect2;
    calculate_lcd_params(OrigInputSize, FinalViewportSize, float(Rotation),
                         AUTH_GBC_SUBPX, floor(AUTH_GBC_SUBPX_ORIENTATION),
                         AUTH_GBC_BRIG, outputCoord(), subpx_rect1, subpx_rect2,
                         subpx_offset, tx_coord, tx_to_px, tx_orig_offs);
    float eff_blur = 0.7 * AUTH_GBC_BLUR * min(tx_to_px.x, tx_to_px.y) * 0.5;
    float half_px = 0.5 * clamp(1.0 + eff_blur, 1.0, min(tx_to_px.x, tx_to_px.y));
#ifdef PT_GRID_AXIS_ONLY
    lcd_subpx_rect1 = subpx_rect1;
    lcd_subpx_rect2 = subpx_rect2;
    lcd_geometry = vec4(subpx_offset, tx_orig_offs);
#endif
    lcd_scale = tx_to_px;
    lcd_coord = vec3(tx_coord, half_px);
}
#endif

#if defined(FRAGMENT)
#ifdef PT_GRID_AXIS_ONLY
vec3 overlap(vec3 lo, vec3 hi, vec3 origin, float start, float end) {
    return max(min(hi, origin + end) - max(lo, origin + start), vec3(0.0));
}

void horizontal_coverage(float origin, vec2 tx_to_px, out vec3 first, out vec3 second) {
    vec3 offset = vec3(-lcd_geometry.x, 0.0, lcd_geometry.x);
    vec3 subpixel = vec3(origin) + vec3(lcd_geometry.z - tx_to_px.x / 3.0,
                                       lcd_geometry.z,
                                       lcd_geometry.z + tx_to_px.x / 3.0);
    first = overlap(offset - lcd_coord.z, offset + lcd_coord.z, subpixel,
                    lcd_subpx_rect1.x, lcd_subpx_rect1.z);
    second = overlap(offset - lcd_coord.z, offset + lcd_coord.z, subpixel,
                     lcd_subpx_rect2.x, lcd_subpx_rect2.z);
}

void vertical_coverage(float origin, out vec3 first, out vec3 second) {
    float subpixel = origin + lcd_geometry.w;
    if (lcd_geometry.y == 0.0) {
        first = vec3(max(min(lcd_coord.z, subpixel + lcd_subpx_rect1.w) -
                         max(-lcd_coord.z, subpixel + lcd_subpx_rect1.y), 0.0));
        second = vec3(max(min(lcd_coord.z, subpixel + lcd_subpx_rect2.w) -
                          max(-lcd_coord.z, subpixel + lcd_subpx_rect2.y), 0.0));
    } else {
        vec3 offset = vec3(-lcd_geometry.y, 0.0, lcd_geometry.y);
        first = overlap(offset - lcd_coord.z, offset + lcd_coord.z, vec3(subpixel),
                        lcd_subpx_rect1.y, lcd_subpx_rect1.w);
        second = overlap(offset - lcd_coord.z, offset + lcd_coord.z, vec3(subpixel),
                         lcd_subpx_rect2.y, lcd_subpx_rect2.w);
    }
}

#else
void lcdWeights(out vec2 cell, out vec2 offset, out vec3 w0, out vec3 w1,
                out vec3 w2, out vec3 w3, out float area) {
    vec2 pixel = floor(lcd_coord.xy * lcd_scale);
    vec4 xMeta0 = fetchTexel(PTGridXCacheTexture, vec2(pixel.x, 0.0), PTGridXCacheTextureSize);
    vec3 x0_first = xMeta0.rgb;
    vec4 xMeta1 = fetchTexel(PTGridXCacheTexture, vec2(pixel.x, 1.0), PTGridXCacheTextureSize);
    vec3 x0_second = xMeta1.rgb;
    vec3 x1_first = fetchTexel(PTGridXCacheTexture, vec2(pixel.x, 2.0), PTGridXCacheTextureSize).rgb;
    vec3 x1_second = fetchTexel(PTGridXCacheTexture, vec2(pixel.x, 3.0), PTGridXCacheTextureSize).rgb;
    vec4 yMeta0 = fetchTexel(PTGridYCacheTexture, vec2(0.0, pixel.y), PTGridYCacheTextureSize);
    vec3 y0_first = yMeta0.rgb;
    vec4 yMeta1 = fetchTexel(PTGridYCacheTexture, vec2(1.0, pixel.y), PTGridYCacheTextureSize);
    vec3 y0_second = yMeta1.rgb;
    vec3 y1_first = fetchTexel(PTGridYCacheTexture, vec2(2.0, pixel.y), PTGridYCacheTextureSize).rgb;
    vec3 y1_second = fetchTexel(PTGridYCacheTexture, vec2(3.0, pixel.y), PTGridYCacheTextureSize).rgb;
    cell = vec2(xMeta0.a, yMeta0.a);
    offset = vec2(xMeta1.a, yMeta1.a);
    w0 = x0_first * y0_first + x0_second * y0_second;
    w1 = x1_first * y0_first + x1_second * y0_second;
    w2 = x0_first * y1_first + x0_second * y1_second;
    w3 = x1_first * y1_first + x1_second * y1_second;
    area = 4.0 * lcd_coord.z * lcd_coord.z;
}

vec3 nativeSample(vec2 cell) {
    return fetchTexelBorder(PTLinearColourTexture, cell, PTLinearColourInputSize,
                            PTLinearColourTextureSize).rgb;
}

vec4 sampleLCD() {
    vec2 cell, offset;
    vec3 w0, w1, w2, w3;
    float area;
    lcdWeights(cell, offset, w0, w1, w2, w3, area);
    vec3 sample0 = nativeSample(cell);
    vec3 sample1 = nativeSample(cell + vec2(offset.x, 0.0));
    vec3 sample2 = nativeSample(cell + vec2(0.0, offset.y));
    vec3 sample3 = nativeSample(cell + offset);
    vec3 res = (w0 * sample0 + w1 * sample1 + w2 * sample2 + w3 * sample3) / area;
    bool above = PT_GRID > 0.5;
    // The framebuffer clips and rounds the result to 8 bits.
    if (!above && PT_GRID_STRENGTH == 1.0 &&
        PT_GRID_BRIGHTNESS == 0.0)
        return vec4(sqrt(res), 1.0);
    vec3 coverage = clamp((w0 + w1 + w2 + w3) / area, 0.0, 1.0);
    vec3 covered = vec3(greaterThan(coverage, vec3(0.000001)));
    vec3 native_color = sample0 * (vec3(1.0) - covered)
                      + res / max(coverage, vec3(0.000001)) * covered;
    // In Accurate placement the final pass applies the grid, so pass the native colour through.
    if (above)
        return vec4(sqrt(max(native_color, vec3(0.0))), 1.0);
    float strength = PT_GRID_STRENGTH;
    vec3 lcd_coverage = mix(vec3(1.0), coverage, strength);
    vec3 line = vec3(PT_GRID_BRIGHTNESS);
    vec3 lcd_line_color = line * line;
    vec3 colored = native_color * lcd_coverage + lcd_line_color * (vec3(1.0) - lcd_coverage);
    return vec4(sqrt(max(colored, vec3(0.0))), 1.0);
}
#endif
#endif

#if defined(VERTEX)
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); prepareLCD(); }
#elif defined(FRAGMENT)
void main() {
    vec2 frag = outputPixel() + vec2(0.5);
    float coordinate = frag.x * OrigInputSize.x / FinalViewportSize.x;
    float part = fract(coordinate);
    float neighbor = step(0.5, part) * 2.0 - 1.0;
    vec3 first0, second0, first1, second1;
    horizontal_coverage(-part * lcd_scale.x, lcd_scale, first0, second0);
    horizontal_coverage((neighbor - part) * lcd_scale.x, lcd_scale, first1, second1);
    float stripe = floor(frag.y);
    vec3 value;
    if (stripe == 0.0) value = first0;
    else if (stripe == 1.0) value = second0;
    else if (stripe == 2.0) value = first1;
    else if (stripe == 3.0) value = second1;
    else if (stripe == 4.0) value = first0 + first1;
    else value = second0 + second1;
    // Cache the sampling decisions alongside their weights. At half-cell
    // boundaries, different render targets can round coordinates differently.
    float metadata = stripe == 0.0 ? floor(coordinate) :
                     stripe == 1.0 ? neighbor : 4.0 * lcd_coord.z * lcd_coord.z;
    FragColor = vec4(value, metadata);
}
#endif
