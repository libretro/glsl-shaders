// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/ags001/input.glsl

// AGS-001 – Grid Input Pass

// Pixel Transparency core v3.1 by mattakins
// Copyright (C) 2025-2026 Matt Akins.
// License: MIT

#pragma parameter PT_GRID				"== GRID - AGS-001 == (0=Soft, 1=Accurate)" 0.0 0.0 1.0 1.0
#pragma parameter reflectionBrightness	"      ↳ Reflection brightness" 0.07 0.0 1.0 0.01
#pragma parameter reflectionDistanceX	"      ↳ Reflection distance X" 0.0 -1.0 1.0 0.005
#pragma parameter reflectionDistanceY	"      ↳ Reflection distance Y" 0.025 -1.0 1.0 0.005
#pragma parameter lightBrightness		"      ↳ Light brightness" 1.0 0.0 1.0 0.01
#pragma parameter PT_GRID_COLOR_MIX		"      ↳ Line visibility on color pixels (Soft only)" 0.0 0.0 1.0 0.05
#pragma parameter PT_GRID_WHITE_MIX		"      ↳ Line visibility on white pixels (Soft only)" 0.0 0.0 1.0 0.05

#define PT_GRID_READS_SOURCE
#define PT_GRID_INPUT
// AGS-001 – Parameters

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
uniform float reflectionBrightness;
uniform float reflectionDistanceX;
uniform float reflectionDistanceY;
uniform float lightBrightness;
uniform float PT_GRID_COLOR_MIX;
uniform float PT_GRID_WHITE_MIX;
#else
#define PT_GRID 0.0
#define reflectionBrightness 0.07
#define reflectionDistanceX 0.0
#define reflectionDistanceY 0.025
#define lightBrightness 1.0
#define PT_GRID_COLOR_MIX 0.0
#define PT_GRID_WHITE_MIX 0.0
#endif

#if defined(VERTEX)
void prepareLCD();
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); prepareLCD(); }
#endif
// AGS-001 – Grid
// Adapted from mGBA AGS-001 and AGS-001 Light by endrift.
// License: MPL-2.0.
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

// mGBA's grid pass runs at 4x source scale; the next pass upscales it bilinearly.
vec3 mgbaColor(vec3 color) {
    return pow(color, vec3(1.6));
}
// One 4x texel's mask. Texels outside the frame are the black border.
vec3 mgbaMask(vec2 texel, vec2 size) {
    if (any(lessThan(texel, vec2(0.0))) || any(greaterThanEqual(texel, size))) return vec3(0.0);
    float x = mod(texel.x, 4.0);
    vec3 column = x == 0.0 ? vec3(1.0, 0.2, 0.2) : x == 1.0 ? vec3(0.2, 1.0, 0.2)
                : x == 2.0 ? vec3(0.2, 0.2, 1.0) : vec3(0.4);
    return mod(texel.y, 4.0) == 3.0 ? column * 0.9 : column;
}
vec3 mgbaTexel(vec2 texel, vec2 size, vec3 color, bool fromSource) {
    vec3 mask = mgbaMask(texel, size);
    if (!fromSource) return mask;
    vec2 cell = (floor(texel * 0.25) + vec2(0.5)) * (vec2(1.0) / OrigInputSize);
    return mgbaColor(gridSource(cell)) * mask;
}
// The bilinear upscale of the 4x buffer. From source it rebuilds the original
// shader, including colour mixing at pixel edges; otherwise it filters only the mask.
vec3 mgbaGrid(vec2 uv, vec3 color, bool fromSource) {
    vec2 size = OrigInputSize * 4.0;
    vec2 position = uv * size - vec2(0.5);
    vec2 texel = floor(position);
    vec2 f = position - floor(position);
    vec3 top = mix(mgbaTexel(texel, size, color, fromSource),
                   mgbaTexel(texel + vec2(1, 0), size, color, fromSource), f.x);
    vec3 bottom = mix(mgbaTexel(texel + vec2(0, 1), size, color, fromSource),
                      mgbaTexel(texel + vec2(1, 1), size, color, fromSource), f.x);
    vec3 filtered = mix(top, bottom, f.y);
    return fromSource ? filtered : mgbaColor(color) * filtered;
}
// AGS-001 front light: edge bleed plus a faint offset reflection of the screen.
vec3 agsLight(vec3 color, vec2 uv) {
    const float speed = 2.0;
    const float decay = 2.0;
    const float coeff = 2.5;
    float sp = pow(speed, lightBrightness);
    float dc = pow(decay, -lightBrightness);
    float s = (sp - dc) / (sp + dc);
    vec2 radius = (uv - vec2(0.5, 0.5)) * vec2(coeff * s);
    radius = pow(abs(radius), vec2(4.0));
    vec3 bleed = vec3(0.12, 0.14, 0.19);
    bleed += (dot(radius, radius) + vec3(0.02, 0.03, 0.05)) * vec3(0.14, 0.18, 0.2);
    color += pow(bleed, pow(vec3(lightBrightness), vec3(-0.5)));
    if (reflectionBrightness > 0.0) {
        vec2 reflection = vec2(reflectionDistanceX, reflectionDistanceY);
        color += mgbaGrid(uv - reflection, vec3(0.0), true) * reflectionBrightness;
    }
    return color;
}

// Soft placement: rebuild the original shader from native pixels.
vec3 gridImage(vec2 uv) {
    return agsLight(mgbaGrid(uv, vec3(0.0), true), uv);
}

// The same operator runs either on native colour or the full-resolution effects.
vec3 applyGrid(vec3 color, vec2 uv, vec2 outputSize) {
    color = mgbaGrid(uv, color, false);
    color = agsLight(color, uv);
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
