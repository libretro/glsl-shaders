// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/lcd-grid-v2/input.glsl

// LCD Grid v2 – Grid Input Pass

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

#define PT_GRID_CUSTOM_INPUT
// LCD Grid v2 – Parameters

// Each family declares PT_GRID first so it heads the grid section, and
// includes this file after its own controls so these close the section. They
// mix grid brightness into pixel transparency. In Accurate placement the LCD
// input is grid-free, so they have no effect there.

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
#endif

#if defined(VERTEX)
void prepareLCD();
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); prepareLCD(); }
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
#ifndef PT_GRID_READS_SOURCE
uniform sampler2D OrigTexture;
#endif

vec3 originalAt(vec2 cell) {
    return fetchTexelBorder(OrigTexture, cell, OrigInputSize, OrigTextureSize).rgb;
}

#ifndef PT_GRID_CUSTOM_INPUT
void main() {
    if (PT_GRID > 0.5) {
        FragColor = vec4(originalAt(floor(vTexCoord * OrigInputSize)), 1.0);
        return;
    }
#ifdef PT_GRID_READS_SOURCE
    FragColor = vec4(gridImage(vTexCoord), 1.0);
#else
#ifdef PT_GRID_SAMPLE_CENTER
    vec3 source = originalAt(floor(vTexCoord * OrigInputSize));
#else
    vec3 source = COMPAT_TEXTURE(OrigTexture, vTexCoord * OrigInputSize / OrigTextureSize).rgb;
#endif
    FragColor = vec4(applyGrid(source, vTexCoord, OutputSize), 1.0);
#endif
}
#endif
#endif
#if defined(FRAGMENT)
void main() {
    vec4 left, right, vertical;
    gridWeights(vTexCoord, left, right, vertical);
    vec2 origin = vec2(left.a, vertical.z);
    vec3 tl = gridLinear(originalAt(origin));
    vec3 br = gridLinear(originalAt(origin + vec2(1.0, 1.0)));
    vec3 bl = gridLinear(originalAt(origin + vec2(0.0, 1.0)));
    vec3 tr = gridLinear(originalAt(origin + vec2(1.0, 0.0)));
    vec3 color = tl * left.rgb * vertical.x + br * right.rgb * vertical.y
               + bl * left.rgb * vertical.y + tr * right.rgb * vertical.x;
    if (PT_GRID > 0.5) {
        // Accurate keeps the neighbouring-pixel colour mix; the final pass applies coverage.
        vec3 coverage = (left.rgb + right.rgb) * (vertical.x + vertical.y);
        vec3 mixed = mix(tl, color / max(coverage, vec3(1e-4)), step(vec3(1e-4), coverage));
        FragColor = vec4(gridDisplay(mixed), 1.0);
        return;
    }
    FragColor = vec4(gridEncodeLines(color, left, right, vertical), 0.0);
}
#endif
