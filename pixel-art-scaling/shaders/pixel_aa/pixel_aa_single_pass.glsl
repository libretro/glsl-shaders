#version 130

// See the main shader file for copyright and other information.

// This single-pass variant mainly exists for best color precision on devices that do not support
// float or srgb framebuffers, where a preliminary linearization pass loses information due to
// quantization.

// clang-format off
#pragma parameter PIX_AA_SETTINGS "=== Pixel AA v1.11 settings ===" 0.0 0.0 1.0 1.0
#pragma parameter PIX_AA_SHARP "Pixel AA sharpening amount" 1.5 0.0 2.0 0.05
#pragma parameter PIX_AA_SUBPX "Enable subpixel AA" 0.0 0.0 1.0 1.0
#pragma parameter PIX_AA_SUBPX_ORIENTATION "Subpixel layout (0=RGB, 1=RGB vert., 2=BGR, 3=BGR vert.)" 0.0 0.0 3.0 1.0
// clang-format on

#ifdef GL_ES
#define PREC_LOW lowp
#define PREC_MED mediump
#define PREC_HIGH highp
#else
#define PREC_LOW
#define PREC_MED
#define PREC_HIGH
#endif

#if defined(VERTEX)

uniform PREC_HIGH mat4 MVPMatrix;
uniform PREC_HIGH vec2 TextureSize;
uniform PREC_HIGH vec2 InputSize;
uniform PREC_HIGH vec2 OutputSize;
uniform PREC_LOW int Rotation;

uniform PREC_HIGH float PIX_AA_SHARP;
uniform PREC_MED float PIX_AA_SUBPX_ORIENTATION;

in PREC_HIGH vec4 VertexCoord;
in PREC_HIGH vec4 TexCoord;

out PREC_HIGH vec2 tx_coord;
flat out PREC_MED vec2 tx_to_uv;
// Rounding the AA weights at mediump can turn faint blends into black.
flat out PREC_HIGH vec2 width_term;
flat out PREC_HIGH vec2 sub_tx_offset;
flat out PREC_HIGH float trans_curve;

void calculate_pixel_aa_params(PREC_HIGH vec2 tx_per_px, PREC_HIGH float sharpness,
                               PREC_LOW int subpx_orientation, PREC_LOW int rotation,
                               inout PREC_HIGH vec2 width_term, inout PREC_HIGH float trans_curve,
                               inout PREC_HIGH vec2 sub_tx_offset) {
    PREC_HIGH float sharpness_upper = min(1.0, sharpness);
    PREC_HIGH vec2 width = (1.0 - sharpness_upper) + sharpness_upper * tx_per_px;
    PREC_HIGH float slope = max(1.0, sharpness);
    PREC_HIGH vec2 scaled_width = width / slope;
    width_term = scaled_width * scaled_width;
    trans_curve = 4.0 * (1.0 - 1.0 / (slope * slope));

    const PREC_MED vec4 rot_corr = vec4(1.0, 0.0, -1.0, 0.0);
    sub_tx_offset = tx_per_px / 3.0 *
                    vec2(rot_corr[(rotation + subpx_orientation) % 4],
                         rot_corr[(rotation + subpx_orientation + 3) % 4]);
}

void main() {
    gl_Position = MVPMatrix * VertexCoord;
    tx_coord = TexCoord.xy * TextureSize;
    tx_to_uv = 1.0 / TextureSize;

    calculate_pixel_aa_params(InputSize / OutputSize, PIX_AA_SHARP, int(PIX_AA_SUBPX_ORIENTATION),
                              Rotation, width_term, trans_curve, sub_tx_offset);
}

#elif defined(FRAGMENT)

#ifdef GL_ES
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
#endif

uniform PREC_LOW sampler2D Texture;

uniform PREC_LOW float PIX_AA_SUBPX;

in PREC_HIGH vec2 tx_coord;
flat in PREC_MED vec2 tx_to_uv;
flat in PREC_HIGH vec2 width_term;
flat in PREC_HIGH vec2 sub_tx_offset;
flat in PREC_HIGH float trans_curve;

out PREC_LOW vec4 FragColor;

// For phase p centered on the texel, the CRT-1tap weight is
// 0.5 + p / sqrt((transition width / slope)^2 + curve * p^2).
PREC_HIGH vec2 slopestep(PREC_HIGH vec2 width_term, PREC_HIGH vec2 phase, PREC_HIGH float curve) {
    PREC_HIGH vec2 centered = phase - 0.5;
    return clamp(0.5 + centered * inversesqrt(width_term + curve * centered * centered), 0.0, 1.0);
}

PREC_LOW vec3 to_lin(PREC_LOW vec3 x) { return pow(x, vec3(2.2)); }
PREC_LOW vec4 to_lin(PREC_LOW vec4 x) { return pow(x, vec4(2.2)); }

PREC_LOW vec3 to_srgb(PREC_LOW vec3 x) { return pow(x, vec3(1.0 / 2.2)); }

PREC_LOW vec3 pixel_aa_gamma(PREC_LOW sampler2D tex, PREC_HIGH vec2 tx_coord, PREC_MED vec2 tx_to_uv,
                             PREC_HIGH vec2 width_term,
                             PREC_HIGH float trans_curve) {
    // Preserve half-texel sample centers on wide and tall textures.
    PREC_HIGH vec2 period = floor(tx_coord - 0.5);
    PREC_HIGH vec2 phase = tx_coord - 0.5 - period;

    PREC_HIGH vec2 offset = slopestep(width_term, phase, trans_curve);

    return to_srgb(
        mix(mix(to_lin(texture(tex, (period + 0.5) * tx_to_uv).rgb),
                to_lin(texture(tex, (period + vec2(1.5, 0.5)) * tx_to_uv).rgb), offset.x),
            mix(to_lin(texture(tex, (period + vec2(0.5, 1.5)) * tx_to_uv).rgb),
                to_lin(texture(tex, (period + 1.5) * tx_to_uv).rgb), offset.x),
            offset.y));
}

// The stripe axis has three distinct weights. On the perpendicular axis
// the red and blue samples use the center (green) weight.
void subpixel_weights(bool horizontal, PREC_HIGH vec2 red_phase, PREC_HIGH vec2 green_phase,
                      PREC_HIGH vec2 blue_phase, PREC_HIGH vec2 width_term,
                      PREC_HIGH float trans_curve, out PREC_HIGH vec2 red_weight,
                      out PREC_HIGH vec2 green_weight, out PREC_HIGH vec2 blue_weight) {
    green_weight = slopestep(width_term, green_phase, trans_curve);
    PREC_HIGH vec2 side_phase = horizontal ? vec2(red_phase.x, blue_phase.x)
                                           : vec2(red_phase.y, blue_phase.y);
    PREC_HIGH vec2 side_weight =
        slopestep(horizontal ? width_term.xx : width_term.yy, side_phase, trans_curve);
    red_weight = horizontal ? vec2(side_weight.x, green_weight.y)
                            : vec2(green_weight.x, side_weight.x);
    blue_weight = horizontal ? vec2(side_weight.y, green_weight.y)
                             : vec2(green_weight.x, side_weight.y);
}

PREC_LOW vec3 pixel_aa_subpx_gamma(PREC_LOW sampler2D tex, PREC_HIGH vec2 tx_coord,
                                   PREC_HIGH vec2 sub_tx_offset, PREC_MED vec2 tx_to_uv,
                                   PREC_HIGH vec2 width_term,
                                   PREC_HIGH float trans_curve) {
    PREC_LOW vec4 samples;
    PREC_LOW vec3 res;
    PREC_HIGH vec2 red_pos = tx_coord - sub_tx_offset - 0.5;
    PREC_HIGH vec2 green_pos = tx_coord - 0.5;
    PREC_HIGH vec2 blue_pos = tx_coord + sub_tx_offset - 0.5;
    // Highp keeps the sharpness-zero weights stable when the RGB phases are packed.
    PREC_HIGH vec2 red_period = floor(red_pos);
    PREC_HIGH vec2 green_period = floor(green_pos);
    PREC_HIGH vec2 blue_period = floor(blue_pos);
    PREC_HIGH vec2 red_weight, green_weight, blue_weight;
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
    FragColor.rgb =
        PIX_AA_SUBPX < 0.5
            ? pixel_aa_gamma(Texture, tx_coord, tx_to_uv, width_term, trans_curve)
            : pixel_aa_subpx_gamma(Texture, tx_coord, sub_tx_offset, tx_to_uv, width_term,
                                   trans_curve);
}

#endif
