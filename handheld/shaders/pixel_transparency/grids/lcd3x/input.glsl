// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/lcd3x/input.glsl

// LCD3x – Grid Input Pass

// Pixel Transparency core v3.1 by mattakins
// Copyright (C) 2025-2026 Matt Akins.
// License: MIT

#pragma parameter PT_GRID				"== GRID - LCD3x == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter brighten_scanlines	"      ↳ Brighten scanlines" 16.0 1.0 32.0 0.5
#pragma parameter brighten_lcd			"      ↳ Brighten LCD" 4.0 1.0 12.0 0.1
#pragma parameter PT_GRID_BRIGHTNESS	"      ↳ Line brightness (0=Dark, 1=Light)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_COLOR_MIX		"      ↳ Line visibility on color pixels (Soft only)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_WHITE_MIX		"      ↳ Line visibility on white pixels (Soft only)" 0.0 0.0 1.0 0.05

// LCD3x – Parameters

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
uniform float brighten_scanlines;
uniform float brighten_lcd;
uniform float PT_GRID_BRIGHTNESS;
uniform float PT_GRID_COLOR_MIX;
uniform float PT_GRID_WHITE_MIX;
#else
#define PT_GRID 0.0
#define brighten_scanlines 16.0
#define brighten_lcd 4.0
#define PT_GRID_BRIGHTNESS 0.0
#define PT_GRID_COLOR_MIX 0.0
#define PT_GRID_WHITE_MIX 0.0
#endif

#if defined(VERTEX)
void prepareLCD();
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); prepareLCD(); }
#endif
// LCD3x – Grid
// Adapted from LCD3x by Gigaherz.
// License: Public domain.
//
// The files in this folder are under the same license.

#if defined(VERTEX)
void prepareLCD() {
}
#endif

#if defined(FRAGMENT)

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    vec2 angle = uv * (vec2(3.141592654) * vec2(2.0) * OrigInputSize);
    const vec3 offsets = vec3(3.141592654) * vec3(0.5, 0.5 - 2.0 / 3.0, 0.5 - 4.0 / 3.0);
    float y = (brighten_scanlines + sin(angle.y)) / (brighten_scanlines + 1.0);
    vec3 x = (brighten_lcd + sin(angle.x + offsets)) / (brighten_lcd + 1.0);
    return y * x * (color - vec3(PT_GRID_BRIGHTNESS))
         + vec3(PT_GRID_BRIGHTNESS);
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
