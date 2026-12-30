// Source: https://github.com/mattakins/Pixel_Transparency/blob/main/GLSL/src/grids/lcd-grid-v2/cache_x.glsl

// LCD Grid v2 – X Integral Cache
// Adapted from lcd-cgwg/lcd-grid-v2.slang.
// GLSL port of cache_x.slang. The preset gives this pass a floating-point
// buffer and the alias PTIntegratedX.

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
void main() { gl_Position = MVPMatrix * VertexCoord; vTexCoord = outputCoord(); }
#elif defined(FRAGMENT)
// LCD Grid v2 – Integral Coefficients
// Adapted from lcd-cgwg/lcd-grid-v2.slang.
// GLSL ES 1.00 has no array initialisers, so each polynomial is written out
// term by term in the original summation order.

// integral of (1 - x^2 - x^4 + x^6)^2
float intsmear_func_x(float z)
{
    float z2 = z*z;
    float zn = z;
    float ret = 0.0;
    ret += zn*1.0;       zn *= z2;
    ret += zn*(-2.0/3.0); zn *= z2;
    ret += zn*(-1.0/5.0); zn *= z2;
    ret += zn*(4.0/7.0);  zn *= z2;
    ret += zn*(-1.0/9.0); zn *= z2;
    ret += zn*(-2.0/11.0); zn *= z2;
    ret += zn*(1.0/13.0);
    return ret;
}

// integral of (1 - 2x^4 + x^6)^2
float intsmear_func_y(float z)
{
    float z2 = z*z;
    float zn = z;
    float ret = 0.0;
    ret += zn*1.0;        zn *= z2;
    ret += zn*0.0;        zn *= z2;
    ret += zn*(-4.0/5.0); zn *= z2;
    ret += zn*(2.0/7.0);  zn *= z2;
    ret += zn*(4.0/9.0);  zn *= z2;
    ret += zn*(-4.0/11.0); zn *= z2;
    ret += zn*(1.0/13.0);
    return ret;
}

float intsmear_x(float x, float dx, float d)
{
    float zl = clamp((x-dx*0.5)/d,-1.0,1.0);
    float zh = clamp((x+dx*0.5)/d,-1.0,1.0);
    return d * ( intsmear_func_x(zh) - intsmear_func_x(zl) )/dx;
}

float intsmear_y(float x, float dx, float d)
{
    float zl = clamp((x-dx*0.5)/d,-1.0,1.0);
    float zh = clamp((x+dx*0.5)/d,-1.0,1.0);
    return d * ( intsmear_func_y(zh) - intsmear_func_y(zl) )/dx;
}

void main() {
    vec2 frag = outputPixel() + vec2(0.5);
    vec2 viewport_texel = vec2(1.0) / FinalViewportSize;
    vec2 original_texel = vec2(1.0) / OrigInputSize;
    float coordinate = frag.x / FinalViewportSize.x / original_texel.x - 0.4999;
    float origin = floor(coordinate);
    float phase = (coordinate - origin) * 3.0;
    float width = viewport_texel.x / original_texel.x * 3.0;
    if (floor(frag.y) == 1.0) phase -= 3.0;
    vec3 weights = vec3(intsmear_x(phase + 1.0, width, 1.5),
                        intsmear_x(phase, width, 1.5),
                        intsmear_x(phase - 1.0, width, 1.5));
    if (BGR > 0.5) weights = weights.bgr;
    FragColor = vec4(weights, origin);
}
#endif
