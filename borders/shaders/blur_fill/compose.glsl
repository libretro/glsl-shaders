#version 130

/*
    Blur fill by fishku
    Copyright (C) 2023-2025
    Public domain license (CC0)

    This shader preset allows cropping the image on any side, and filling the
    cropped area with a blurred version of the input image borders.
    This is useful for certain games that do not render a full image to maintain
    the overall aspect ratio and to avoid burn-in.

    The preset also allows you to extend the original content to a larger
    screen. It's recommended to set the video scaling options as follows:
    - Turn integer scaling OFF
    - Set aspect ratio to FULL
    The shader will then take over and handle the proper scaling and aspect
    ratio of the input.

    The preset comes in three variants which differ only in the strength of the
    blur.
    Since the blur strength in the dual filter blur depends on the input
    resolution, and because there is currently no mechanism to set resolution
    based on user parameters, the three variants provide different sampling
    resolutions which affect the strength of the blur.
    Additionally to the resolution, a blur radius parameter controls the
    strength of the blur.

    Changelog:
    v1.12: Use the optimized Pixel AA filter.
    v1.11: Update Pixel-AA code.
    v1.10: Port from Slang to GLSL with minor optimizations.
    v1.9: Add shift option from input transform library.
    v1.8: Add overscale option from crop and scale library.
    v1.7: Refactor for new scaling library. Add rotation support.
    v1.6: Optimize. Update to new Pixel AA version. Tune default blur strength.
    v1.5: Add anti-aliased interpolation for non-integer scaling.
    v1.4: Fix scaling bugs.
    v1.3: Reduce shimmering artifacts.
    v1.2: Fix scaling bugs.
    v1.1: Fix bug with glcore driver.
    v1.0: Initial release.
*/

#if defined(VERTEX)

#if __VERSION__ >= 130
#define COMPAT_VARYING out
#define COMPAT_ATTRIBUTE in
#else
#define COMPAT_VARYING varying
#define COMPAT_ATTRIBUTE attribute
#endif

#ifdef GL_ES
#define COMPAT_PRECISION mediump
#else
#define COMPAT_PRECISION
#endif

COMPAT_ATTRIBUTE vec4 VertexCoord;
COMPAT_ATTRIBUTE vec4 TexCoord;
COMPAT_VARYING vec4 TEX0;

uniform mat4 MVPMatrix;

uniform COMPAT_PRECISION vec2 OrigInputSize;
uniform COMPAT_PRECISION vec2 OrigTextureSize;

uniform COMPAT_PRECISION vec2 InputSize;
uniform COMPAT_PRECISION vec2 TextureSize;

uniform COMPAT_PRECISION vec2 OutputSize;
uniform COMPAT_PRECISION int Rotation;

COMPAT_VARYING vec4 input_corners;
COMPAT_VARYING vec2 tx_coord;
COMPAT_VARYING vec2 tx_to_uv;
COMPAT_VARYING vec2 width_term;
COMPAT_VARYING vec2 sub_tx_offset;
COMPAT_VARYING float trans_curve;

#ifdef PARAMETER_UNIFORM
// From Pixel-AA
uniform COMPAT_PRECISION float PIX_AA_SHARP;
uniform COMPAT_PRECISION float PIX_AA_SUBPX_ORIENTATION;
// From input transform library, scaling section
uniform COMPAT_PRECISION float FORCE_ASPECT_RATIO;
uniform COMPAT_PRECISION float ASPECT_H;
uniform COMPAT_PRECISION float ASPECT_V;
uniform COMPAT_PRECISION float FORCE_INTEGER_SCALING_H;
uniform COMPAT_PRECISION float FORCE_INTEGER_SCALING_V;
uniform COMPAT_PRECISION float OVERSCALE;
// From input transform library, cropping section
uniform COMPAT_PRECISION float OS_CROP_TOP;
uniform COMPAT_PRECISION float OS_CROP_BOTTOM;
uniform COMPAT_PRECISION float OS_CROP_LEFT;
uniform COMPAT_PRECISION float OS_CROP_RIGHT;
// From input transform library, moving section
uniform COMPAT_PRECISION float SHIFT_H;
uniform COMPAT_PRECISION float SHIFT_V;
uniform COMPAT_PRECISION float CENTER_AFTER_CROPPING;
#else
#define WHATEVER 0.0
// TODO
#endif

/*
The following code is copied from:
    Input transformation library v1.2 by fishku

See the original file for a full description.
Added wider range of overscale parameter values.
*/

vec2 get_rotated_size(vec2 x, int rotation) {
    switch (rotation) {
        case 0:
        case 2:
        default:
            return x;
        case 1:
        case 3:
            return x.yx;
    }
}

vec4 get_rotated_crop(vec4 crop, int rotation) {
    switch (rotation) {
        case 0:
        default:
            return crop;
        case 1:
            return crop.yzwx;
        case 2:
            return crop.zwxy;
        case 3:
            return crop.wxyz;
    }
}

vec2 get_rotated_vector(vec2 x, int rotation) {
    switch (rotation) {
        case 0:
        default:
            return x;
        case 1:
            return vec2(-x.y, x.x);
        case 2:
            return -x;
        case 3:
            return vec2(x.y, -x.x);
    }
}

// Get 2 corners of input in texel space, spanning the input image.
// corners.x and .y define the top-left corner, corners.z and .w define the
// bottom-right corner.
vec4 get_input_corners(vec2 input_size, vec4 crop, int rotation) {
    crop = get_rotated_crop(crop, rotation);
    return vec4(crop.y, crop.x, input_size.x - crop.w, input_size.y - crop.z);
}

// Get adjusted center in input pixel coordinate system.
vec2 get_input_center(vec2 input_size, vec4 crop, vec2 shift, int rotation,
                      float center_after_cropping) {
    crop = get_rotated_crop(crop, rotation);
    shift = get_rotated_vector(shift, rotation);
    return (center_after_cropping > 0.5
                ? 0.5 * vec2(crop.y + input_size.x - crop.w, crop.x + input_size.y - crop.z)
                : vec2(0.49999) * input_size) -
           shift;
}

// Scaling from unit output to pixel input space.
vec2 get_scale_o2i(vec2 input_size, vec2 output_size, vec4 crop, int rotation,
                   float center_after_cropping, float force_aspect_ratio, vec2 aspect,
                   vec2 force_integer_scaling, float overscale,
                   bool output_size_is_final_viewport_size) {
    crop = get_rotated_crop(crop, rotation);
    if (output_size_is_final_viewport_size) {
        output_size = get_rotated_size(output_size, rotation);
    }
    aspect = get_rotated_size(aspect, rotation);
    // Aspect ratio before cropping.
    // lambda_1 * input_pixels.x, lambda_2 * input_pixels.y,
    // possibly corrected for forced aspect ratio
    aspect = (force_aspect_ratio < 0.5
                  ? output_size * input_size.yx
                  : (aspect.x < 0.5 || aspect.y < 0.5 ? vec2(1.0)
                                                      : vec2(aspect.x, aspect.y) * input_size.yx));
    // Pixels in input coord. space, after cropping.
    input_size = input_size - (center_after_cropping > 0.5
                                   ? vec2(crop.y + crop.w, crop.x + crop.z)
                                   : 2.0 * vec2(min(crop.y, crop.w), min(crop.x, crop.z)));

    force_integer_scaling = get_rotated_size(force_integer_scaling, rotation);
    float scale_x, scale_y;
    if (output_size.x / (input_size.x * aspect.x) < output_size.y / (input_size.y * aspect.y)) {
        // Scale will be limited by width. Calc x scale, then derive y scale
        // using aspect ratio.
        scale_x = mix(output_size.x / input_size.x,
                      output_size.y * aspect.x / (input_size.y * aspect.y), overscale);
        if (force_integer_scaling.x > 0.5 && scale_x > 1.0) {
            scale_x = floor(scale_x);
        }
        scale_y = scale_x * aspect.y / aspect.x;
        if (force_integer_scaling.y > 0.5 && scale_y > 1.0) {
            scale_y = floor(scale_y);
        }
    } else {
        // Scale will be limited by height.
        scale_y = mix(output_size.y / input_size.y,
                      output_size.x * aspect.y / (input_size.x * aspect.x), overscale);
        if (force_integer_scaling.y > 0.5 && scale_y > 1.0) {
            scale_y = floor(scale_y);
        }
        scale_x = scale_y * aspect.x / aspect.y;
        if (force_integer_scaling.x > 0.5 && scale_x > 1.0) {
            scale_x = floor(scale_x);
        }
    }
    return output_size / vec2(scale_x, scale_y);
}

// From unit output to pixel input space.
// coord_in_input_space = o2i(coord_in_output_space)
// This is used to sample from the input texture in the output pass.
// Version where scale is passed in.
vec2 o2i(vec2 x, vec2 input_size, vec4 crop, vec2 shift, int rotation, float center_after_cropping,
         vec2 scale_o2i) {
    return (x - 0.49999) * scale_o2i +
           get_input_center(input_size, crop, shift, rotation, center_after_cropping);
}

// Version that computes scale.
vec2 o2i(vec2 x, vec2 input_size, vec2 output_size, vec4 crop, vec2 shift, int rotation,
         float center_after_cropping, float force_aspect_ratio, vec2 aspect,
         vec2 force_integer_scaling, float overscale, bool output_size_is_final_viewport_size) {
    return o2i(x, input_size, crop, shift, rotation, center_after_cropping,
               get_scale_o2i(input_size, output_size, crop, rotation, center_after_cropping,
                             force_aspect_ratio, aspect, force_integer_scaling, overscale,
                             output_size_is_final_viewport_size));
}

// Pixel AA sampling is copied from pixel_aa_single_pass.glsl.
void calculate_pixel_aa_params(vec2 tx_per_px, float sharpness,
                               int subpx_orientation, int rotation,
                               inout vec2 width_term, inout float trans_curve,
                               inout vec2 sub_tx_offset) {
    float sharpness_upper = min(1.0, sharpness);
    vec2 width = (1.0 - sharpness_upper) + sharpness_upper * tx_per_px;
    float slope = max(1.0, sharpness);
    vec2 scaled_width = width / slope;
    width_term = scaled_width * scaled_width;
    trans_curve = 4.0 * (1.0 - 1.0 / (slope * slope));

    const vec4 rot_corr = vec4(1.0, 0.0, -1.0, 0.0);
    sub_tx_offset = tx_per_px / 3.0 *
                    vec2(rot_corr[(rotation + subpx_orientation) % 4],
                         rot_corr[(rotation + subpx_orientation + 3) % 4]);
}

void main() {
    gl_Position = MVPMatrix * VertexCoord;
    TEX0.xy = TexCoord.xy;

    vec4 crop = vec4(OS_CROP_TOP, OS_CROP_LEFT, OS_CROP_BOTTOM, OS_CROP_RIGHT);
    vec2 scale_o2i = get_scale_o2i(
        OrigInputSize, OutputSize, crop, Rotation, CENTER_AFTER_CROPPING, FORCE_ASPECT_RATIO,
        vec2(ASPECT_H, ASPECT_V), vec2(FORCE_INTEGER_SCALING_H, FORCE_INTEGER_SCALING_V), OVERSCALE,
        /* output_size_is_final_viewport_size = */ false);
    vec2 shift = vec2(SHIFT_H, SHIFT_V);
    tx_coord = o2i(TEX0.xy * TextureSize / InputSize, OrigInputSize, crop, shift, Rotation,
                   CENTER_AFTER_CROPPING, scale_o2i);
    vec2 tx_per_px = scale_o2i / OutputSize;
    tx_to_uv = 1.0 / OrigTextureSize;
    input_corners = get_input_corners(OrigInputSize, crop, Rotation);

    calculate_pixel_aa_params(tx_per_px, PIX_AA_SHARP, int(PIX_AA_SUBPX_ORIENTATION), Rotation,
                              width_term, trans_curve, sub_tx_offset);
}

#elif defined(FRAGMENT)

#ifdef GL_ES
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
#define COMPAT_PRECISION mediump
#else
#define COMPAT_PRECISION
#endif

#if __VERSION__ >= 130
#define COMPAT_VARYING in
#define COMPAT_TEXTURE texture
out COMPAT_PRECISION vec4 FragColor;
#else
#define COMPAT_VARYING varying
#define FragColor gl_FragColor
#define COMPAT_TEXTURE texture2D
#endif

uniform COMPAT_PRECISION vec2 OrigTextureSize;

uniform COMPAT_PRECISION vec2 InputSize;
uniform COMPAT_PRECISION vec2 TextureSize;

uniform COMPAT_PRECISION vec2 PassPrev7TextureSize;
#define TiledSizePOT PassPrev7TextureSize
uniform COMPAT_PRECISION vec2 PassPrev7InputSize;
#define TiledSize PassPrev7InputSize

uniform COMPAT_PRECISION int Rotation;

uniform sampler2D PassPrev11Texture;
#define SRGBInput PassPrev11Texture
uniform sampler2D PassPrev7Texture;
#define Tiled PassPrev7Texture
uniform sampler2D Texture;
#define Blurred Texture

COMPAT_VARYING vec4 TEX0;

COMPAT_VARYING vec4 input_corners;
COMPAT_VARYING vec2 tx_coord;
COMPAT_VARYING vec2 tx_to_uv;
COMPAT_VARYING vec2 width_term;
COMPAT_VARYING vec2 sub_tx_offset;
COMPAT_VARYING float trans_curve;

#ifdef PARAMETER_UNIFORM
// Own Settings
uniform COMPAT_PRECISION float FILL_GAMMA;
// From Pixel-AA
uniform COMPAT_PRECISION float PIX_AA_SUBPX;
// From input transform library, scaling section
uniform COMPAT_PRECISION float FORCE_INTEGER_SCALING_H;
uniform COMPAT_PRECISION float FORCE_INTEGER_SCALING_V;
// From dual filter blur
uniform COMPAT_PRECISION float BLUR_RADIUS;
#else
#define WHATEVER 0.0
#endif

// Pixel AA sampling is copied from pixel_aa_single_pass.glsl.
// For phase p centered on the texel, the CRT-1tap weight is
// 0.5 + p / sqrt((transition width / slope)^2 + curve * p^2).
vec2 slopestep(vec2 width_term, vec2 phase, float curve) {
    vec2 centered = phase - 0.5;
    return clamp(0.5 + centered * inversesqrt(width_term + curve * centered * centered), 0.0, 1.0);
}

vec3 to_lin(vec3 x) { return pow(x, vec3(2.2)); }
vec4 to_lin(vec4 x) { return pow(x, vec4(2.2)); }

vec3 to_srgb(vec3 x) { return pow(x, vec3(1.0 / 2.2)); }

vec3 pixel_aa_gamma(sampler2D tex, vec2 tx_coord, vec2 tx_to_uv,
                             vec2 width_term,
                             float trans_curve) {
    // Preserve half-texel sample centers on wide and tall textures.
    vec2 period = floor(tx_coord - 0.5);
    vec2 phase = tx_coord - 0.5 - period;

    vec2 offset = slopestep(width_term, phase, trans_curve);

    return to_srgb(
        mix(mix(to_lin(texture(tex, (period + 0.5) * tx_to_uv).rgb),
                to_lin(texture(tex, (period + vec2(1.5, 0.5)) * tx_to_uv).rgb), offset.x),
            mix(to_lin(texture(tex, (period + vec2(0.5, 1.5)) * tx_to_uv).rgb),
                to_lin(texture(tex, (period + 1.5) * tx_to_uv).rgb), offset.x),
            offset.y));
}

// The stripe axis has three distinct weights. On the perpendicular axis
// the red and blue samples use the center (green) weight.
void subpixel_weights(bool horizontal, vec2 red_phase, vec2 green_phase,
                      vec2 blue_phase, vec2 width_term,
                      float trans_curve, out vec2 red_weight,
                      out vec2 green_weight, out vec2 blue_weight) {
    green_weight = slopestep(width_term, green_phase, trans_curve);
    vec2 side_phase = horizontal ? vec2(red_phase.x, blue_phase.x)
                                           : vec2(red_phase.y, blue_phase.y);
    vec2 side_weight =
        slopestep(horizontal ? width_term.xx : width_term.yy, side_phase, trans_curve);
    red_weight = horizontal ? vec2(side_weight.x, green_weight.y)
                            : vec2(green_weight.x, side_weight.x);
    blue_weight = horizontal ? vec2(side_weight.y, green_weight.y)
                             : vec2(green_weight.x, side_weight.y);
}

vec3 pixel_aa_subpx_gamma(sampler2D tex, vec2 tx_coord,
                                   vec2 sub_tx_offset, vec2 tx_to_uv,
                                   vec2 width_term,
                                   float trans_curve) {
    vec4 samples;
    vec3 res;
    vec2 red_pos = tx_coord - sub_tx_offset - 0.5;
    vec2 green_pos = tx_coord - 0.5;
    vec2 blue_pos = tx_coord + sub_tx_offset - 0.5;
    vec2 red_period = floor(red_pos);
    vec2 green_period = floor(green_pos);
    vec2 blue_period = floor(blue_pos);
    vec2 red_weight, green_weight, blue_weight;
    subpixel_weights(sub_tx_offset.y == 0.0, red_pos - red_period, green_pos - green_period,
                     blue_pos - blue_period, width_term, trans_curve,
                     red_weight, green_weight, blue_weight);

    // Red
    samples = vec4(texture(tex, (red_period + 0.5) * tx_to_uv).r,
                   texture(tex, (red_period + vec2(1.5, 0.5)) * tx_to_uv).r,
                   texture(tex, (red_period + vec2(0.5, 1.5)) * tx_to_uv).r,
                   texture(tex, (red_period + 1.5) * tx_to_uv).r);
    samples = to_lin(samples);
    res.r = mix(mix(samples.x, samples.y, red_weight.x),
                mix(samples.z, samples.w, red_weight.x), red_weight.y);

    // Green
    samples = vec4(texture(tex, (green_period + 0.5) * tx_to_uv).g,
                   texture(tex, (green_period + vec2(1.5, 0.5)) * tx_to_uv).g,
                   texture(tex, (green_period + vec2(0.5, 1.5)) * tx_to_uv).g,
                   texture(tex, (green_period + 1.5) * tx_to_uv).g);
    samples = to_lin(samples);
    res.g = mix(mix(samples.x, samples.y, green_weight.x),
                mix(samples.z, samples.w, green_weight.x), green_weight.y);

    // Blue
    samples = vec4(texture(tex, (blue_period + 0.5) * tx_to_uv).b,
                   texture(tex, (blue_period + vec2(1.5, 0.5)) * tx_to_uv).b,
                   texture(tex, (blue_period + vec2(0.5, 1.5)) * tx_to_uv).b,
                   texture(tex, (blue_period + 1.5) * tx_to_uv).b);
    samples = to_lin(samples);
    res.b = mix(mix(samples.x, samples.y, blue_weight.x),
                mix(samples.z, samples.w, blue_weight.x), blue_weight.y);

    return to_srgb(res);
}

void main() {
    if (any(lessThan(tx_coord, input_corners.xy)) ||
        any(greaterThanEqual(tx_coord, input_corners.zw))) {
        if (BLUR_RADIUS > 0.0) {
            // Sample blur.
            FragColor = vec4(COMPAT_TEXTURE(Blurred, TEX0.xy).rgb, 1.0);
        } else {
            // Sample tiled pattern.
            // Do a perfectly sharp (nearest neighbor) resampling.
            FragColor = vec4(
                COMPAT_TEXTURE(Tiled, (floor(TEX0.xy * TextureSize / InputSize * TiledSize) + 0.5) /
                                          TiledSizePOT)
                    .rgb,
                1.0);
        }
        // Adjust background brightness and delinearize in one step.
        FragColor.rgb = pow(FragColor.rgb, vec3(FILL_GAMMA / 2.2));
    } else {
        // Sample original.
        if (FORCE_INTEGER_SCALING_H > 0.5 && FORCE_INTEGER_SCALING_V > 0.5) {
            // Do a perfectly sharp (nearest neighbor) sampling.
            // In this case, we can sample the sRGB input directly.
            FragColor =
                vec4(COMPAT_TEXTURE(SRGBInput, (floor(tx_coord) + 0.5) / OrigTextureSize).rgb, 1.0);
        } else {
            // Do a sharp anti-aliased interpolation.
            // Do a forced gamma correction and interpolate sRGB values to work
            // around some platforms not supporting float FBOs.
            // On platforms where the linear colors are stored intermediately,
            // quantization errors occur. The only way around this is to do more
            // computations in-memory before writing out quantized values.
            // This carries a certain performance cost.
            FragColor.rgb =
                PIX_AA_SUBPX < 0.5
                    ? pixel_aa_gamma(SRGBInput, tx_coord, tx_to_uv, width_term, trans_curve)
                    : pixel_aa_subpx_gamma(SRGBInput, tx_coord, sub_tx_offset, tx_to_uv, width_term,
                                           trans_curve);
        }
    }
}

#endif
