// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/dot/input.glsl

// Dot – Grid Input Pass

// Pixel Transparency core v3.1 by mattakins
// Copyright (C) 2025-2026 Matt Akins.
// License: MIT

#pragma parameter PT_GRID				"== GRID - Dot == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter gamma					"      ↳ Dot gamma" 2.4 0.0 5.0 0.05
#pragma parameter shine					"      ↳ Dot shine" 0.05 0.0 0.5 0.01
#pragma parameter blend					"      ↳ Dot blend" 0.65 0.0 1.0 0.01
#pragma parameter soft					"      ↳ Dot soft (Soft only)" 0.0 0.0 1.0 0.1
#pragma parameter PT_GRID_COLOR_MIX		"      ↳ Line visibility on color pixels (Soft only)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_WHITE_MIX		"      ↳ Line visibility on white pixels (Soft only)" 0.0 0.0 1.0 0.05

#define PT_GRID_READS_SOURCE
#define PT_GRID_INPUT
// Dot – Parameters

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
uniform float gamma;
uniform float shine;
uniform float blend;
uniform float soft;
uniform float PT_GRID_COLOR_MIX;
uniform float PT_GRID_WHITE_MIX;
#else
#define PT_GRID 0.0
#define gamma 2.4
#define shine 0.05
#define blend 0.65
#define soft 0.0
#define PT_GRID_COLOR_MIX 0.0
#define PT_GRID_WHITE_MIX 0.0
#endif

#if defined(VERTEX)
void prepareLCD();
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); prepareLCD(); }
#endif
// Dot – Grid
// Adapted from Dot by Themaister.
// License: Public domain.
//
// The files in this folder are under the same license.

#if defined(VERTEX)
void prepareLCD() {
}
#endif

#if defined(FRAGMENT)

#ifdef PT_GRID_INPUT
uniform sampler2D OrigTexture;
#endif
vec3 gridSource(vec2 uv) {
    return fetchTexelBorder(OrigTexture, floor(uv * OrigInputSize), OrigInputSize, OrigTextureSize).rgb;
}

vec3 dotLookup(vec2 pixel, vec2 offset, vec3 color) {
    vec2 delta = fract(pixel) - (offset + vec2(0.5, 0.5));
    float bright = dot(color, vec3(0.30, 0.59, 0.11));
    float bloom = mix(1.0 + shine, 1.0 - shine, bright);
    return color * exp(-gamma * sqrt(dot(delta, delta)) * bloom);
}
// Each native pixel glows into its 3x3 neighbourhood. From source it reads
// the neighbours (offset by Dot soft); otherwise all nine taps use one colour.
vec3 dotGrid(vec2 uv, vec3 color, bool fromSource) {
    vec2 pixel = uv * OrigInputSize;
    vec3 mid = vec3(0.0);
    vec3 sum = vec3(0.0);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 offset = vec2(x, y);
            // Sample the texel centre so the tap always matches fract(pixel) at texel edges.
            vec2 cell = floor(pixel + offset * soft) + vec2(0.5);
            vec3 tap = fromSource ? gridSource(cell * (vec2(1.0) / OrigInputSize)) : color;
            vec3 glow = dotLookup(pixel, offset, tap);
            if (x == 0 && y == 0) mid = glow;
            sum += glow;
        }
    }
    return mix(1.2 * mid, sum, blend);
}

// Soft placement: rebuild the original shader from native pixels.
vec3 gridImage(vec2 uv) {
    return dotGrid(uv, vec3(0.0), true);
}

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    return dotGrid(uv, color, false);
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
