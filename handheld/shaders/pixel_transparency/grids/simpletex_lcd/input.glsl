// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/simpletex_lcd/input.glsl

// Simpletex LCD – Grid Input Pass

// Pixel Transparency core v3.1 by mattakins
// Copyright (C) 2025-2026 Matt Akins.
// License: MIT

#pragma parameter PT_GRID				"== GRID - Simpletex LCD == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter GRID_INTENSITY		"      ↳ Intensity" 1.0 0.0 1.0 0.05
#pragma parameter GRID_WIDTH			"      ↳ Width" 1.0 0.0 1.0 0.05
#pragma parameter GRID_BIAS				"      ↳ Bias" 0.0 0.0 1.0 0.05
#pragma parameter DARKEN_GRID			"      ↳ Line shade (0=Light, 1=Dark)" 0.0 0.0 1.0 0.05
#pragma parameter DARKEN_COLOUR			"      ↳ Darken colors" 0.0 0.0 2.0 0.05
#pragma parameter BACKGROUND_INTENSITY	"      ↳ Background intensity" 1.0 0.0 1.0 0.05
#pragma parameter PT_GRID_COLOR_MIX		"      ↳ Line visibility on color pixels (Soft only)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_WHITE_MIX		"      ↳ Line visibility on white pixels (Soft only)" 0.0 0.0 1.0 0.05

#define PT_GRID_SAMPLE_CENTER
// Simpletex LCD – Parameters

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
uniform float GRID_INTENSITY;
uniform float GRID_WIDTH;
uniform float GRID_BIAS;
uniform float DARKEN_GRID;
uniform float DARKEN_COLOUR;
uniform float BACKGROUND_INTENSITY;
uniform float PT_GRID_COLOR_MIX;
uniform float PT_GRID_WHITE_MIX;
#else
#define PT_GRID 0.0
#define GRID_INTENSITY 1.0
#define GRID_WIDTH 1.0
#define GRID_BIAS 0.0
#define DARKEN_GRID 0.0
#define DARKEN_COLOUR 0.0
#define BACKGROUND_INTENSITY 1.0
#define PT_GRID_COLOR_MIX 0.0
#define PT_GRID_WHITE_MIX 0.0
#endif

#if defined(VERTEX)
void prepareLCD();
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); prepareLCD(); }
#endif
// Simpletex LCD – Grid
// Adapted from Simpletex LCD by jdgleaver.
// Line weighting derived from zfast_lcd_standard.
// Original zfast_lcd_standard code copyright (C) 2017 Greg Hogan
// (SoltanGris42).
// License: GPL-2.0-or-later.
//
// The shader files in this folder are under the same license.

#if defined(VERTEX)
void prepareLCD() {
}
#endif

#if defined(FRAGMENT)
uniform sampler2D BACKGROUND;

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    vec2 coordinate = uv * OrigInputSize;
    vec2 distance = abs(floor(coordinate) + vec2(0.5) - coordinate);
    float d2 = max(distance.x, distance.y);
    d2 *= d2;
    float d4 = d2 * d2;
    color = pow(color, vec3(1.0 + DARKEN_COLOUR));
    float weight = 48.0 * (d4 - (8.0 / 3.0 * d4 * d2));
    weight *= (weight + (1.0 - weight) * GRID_WIDTH) * GRID_INTENSITY;
    float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
    weight *= luma + (1.0 - luma) * (1.0 - GRID_BIAS);
    color = mix(color, vec3(1.0 - DARKEN_GRID), weight);
    if (BACKGROUND_INTENSITY > 0.0) {
        vec2 paper = (floor(uv * outputSize) + vec2(0.5)) / 2048.0;
        vec3 background = COMPAT_TEXTURE(BACKGROUND, paper).rgb * color;
        color = mix(color, background, dot(color, vec3(0.2126, 0.7152, 0.0722)) * BACKGROUND_INTENSITY);
    }
    return color;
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
