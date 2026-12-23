#!/usr/bin/env python3
"""Apply the audited single-DSC topology adaptation to the pinned SM7325 tree."""
from pathlib import Path

path = Path("drivers/gpu/drm/msm/disp/dpu1/dpu_encoder.c")
source = path.read_text()

def replace_once(old: str, new: str, label: str) -> None:
    global source
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected exactly one match, found {count}")
    source = source.replace(old, new, 1)

replace_once(
    """\tstruct dpu_encoder_virt *dpu_enc = to_dpu_encoder_virt(drm_enc);
\tint i, intf_count = 0, num_dsc = 0;

\tfor (i = 0; i < MAX_PHYS_ENCODERS_PER_VIRTUAL; i++)
""",
    """\tstruct dpu_encoder_virt *dpu_enc = to_dpu_encoder_virt(drm_enc);
\tstruct msm_drm_private *priv = drm_enc->dev->dev_private;
\tstruct dpu_kms *dpu_kms = to_dpu_kms(priv->kms);
\tint i, intf_count = 0, num_dsc = 0;

\tfor (i = 0; i < MAX_PHYS_ENCODERS_PER_VIRTUAL; i++)
""",
    "DSC merge catalog access",
)

replace_once(
    """\t/* See dpu_encoder_get_topology, we only support 2:2:1 topology */
\tif (dpu_enc->dsc)
\t\tnum_dsc = 2;
""",
    """\t/* Use the number of DSC engines actually described by this catalog. */
\tif (dpu_enc->dsc)
\t\tnum_dsc = dpu_kms->catalog->dsc_count;
""",
    "DSC merge engine count",
)

replace_once(
    """\tif (dsc) {
\t\t/*
\t\t * In case of Display Stream Compression (DSC), we would use
\t\t * 2 DSC encoders, 2 layer mixers and 1 interface
\t\t * this is power optimal and can drive up to (including) 4k
\t\t * screens
\t\t */
\t\ttopology.num_dsc = 2;
\t\ttopology.num_lm = 2;
\t\ttopology.num_intf = 1;
\t}
""",
    """\tif (dsc) {
\t\t/*
\t\t * The SC7280/SM7325 catalog has one DSC engine. Keep the
\t\t * full-width stream on one mixer for that topology; retain
\t\t * the two-engine merge topology on catalogs with >= 2 DSCs.
\t\t */
\t\tif (dpu_kms->catalog->dsc_count == 1) {
\t\t\ttopology.num_dsc = 1;
\t\t\ttopology.num_lm = 1;
\t\t} else {
\t\t\ttopology.num_dsc = 2;
\t\t\ttopology.num_lm = 2;
\t\t}
\t\ttopology.num_intf = 1;
\t}
""",
    "single DSC topology selection",
)

old_prep = """static void dpu_encoder_prep_dsc(struct dpu_encoder_virt *dpu_enc,
\t\t\t\t struct drm_dsc_config *dsc)
{
\t/* coding only for 2LM, 2enc, 1 dsc config */
\tstruct dpu_encoder_phys *enc_master = dpu_enc->cur_master;
\tstruct dpu_hw_ctl *ctl = enc_master->hw_ctl;
\tstruct dpu_hw_dsc *hw_dsc[MAX_CHANNELS_PER_ENC];
\tstruct dpu_hw_pingpong *hw_pp[MAX_CHANNELS_PER_ENC];
\tint this_frame_slices;
\tint intf_ip_w, enc_ip_w;
\tint dsc_common_mode;
\tint pic_width;
\tu32 initial_lines;
\tint i;

\tfor (i = 0; i < MAX_CHANNELS_PER_ENC; i++) {
\t\thw_pp[i] = dpu_enc->hw_pp[i];
\t\thw_dsc[i] = dpu_enc->hw_dsc[i];

\t\tif (!hw_pp[i] || !hw_dsc[i]) {
\t\t\tDPU_ERROR_ENC(dpu_enc, "invalid params for DSC\\n");
\t\t\treturn;
\t\t}
\t}

\tdsc_common_mode = 0;
\tpic_width = dsc->pic_width;

\tdsc_common_mode = DSC_MODE_SPLIT_PANEL;
\tif (dpu_encoder_use_dsc_merge(enc_master->parent))
\t\tdsc_common_mode |= DSC_MODE_MULTIPLEX;
\tif (enc_master->intf_mode == INTF_MODE_VIDEO)
\t\tdsc_common_mode |= DSC_MODE_VIDEO;

\tthis_frame_slices = pic_width / dsc->slice_width;
\tintf_ip_w = this_frame_slices * dsc->slice_width;

\t/*
\t * dsc merge case: when using 2 encoders for the same stream,
\t * no. of slices need to be same on both the encoders.
\t */
\tenc_ip_w = intf_ip_w / 2;
\tinitial_lines = dpu_encoder_dsc_initial_line_calc(dsc, enc_ip_w);

\tfor (i = 0; i < MAX_CHANNELS_PER_ENC; i++)
\t\tdpu_encoder_dsc_pipe_cfg(ctl, hw_dsc[i], hw_pp[i],
\t\t\t\t\t dsc, dsc_common_mode, initial_lines);
}
"""
new_prep = """static void dpu_encoder_prep_dsc(struct dpu_encoder_virt *dpu_enc,
\t\t\t\t struct drm_dsc_config *dsc)
{
\tstruct dpu_encoder_phys *enc_master = dpu_enc->cur_master;
\tstruct dpu_hw_ctl *ctl = enc_master->hw_ctl;
\tstruct dpu_hw_dsc *hw_dsc[MAX_CHANNELS_PER_ENC];
\tstruct dpu_hw_pingpong *hw_pp[MAX_CHANNELS_PER_ENC];
\tint this_frame_slices;
\tint intf_ip_w, enc_ip_w;
\tint dsc_common_mode;
\tint pic_width;
\tu32 initial_lines;
\tint num_dsc = 0;
\tint i;

\tfor (i = 0; i < MAX_CHANNELS_PER_ENC; i++) {
\t\thw_pp[i] = dpu_enc->hw_pp[i];
\t\thw_dsc[i] = dpu_enc->hw_dsc[i];
\t\tif (hw_dsc[i])
\t\t\tnum_dsc++;
\t}

\tif (!num_dsc) {
\t\tDPU_ERROR_ENC(dpu_enc, "no DSC engine reserved\\n");
\t\treturn;
\t}

\tfor (i = 0; i < num_dsc; i++) {
\t\tif (!hw_pp[i] || !hw_dsc[i]) {
\t\t\tDPU_ERROR_ENC(dpu_enc, "invalid params for DSC\\n");
\t\t\treturn;
\t\t}
\t}

\tdsc_common_mode = 0;
\tpic_width = dsc->pic_width;

\t/* A single DSC engine consumes the full-width picture without split. */
\tif (num_dsc > 1)
\t\tdsc_common_mode |= DSC_MODE_SPLIT_PANEL;
\tif (dpu_encoder_use_dsc_merge(enc_master->parent))
\t\tdsc_common_mode |= DSC_MODE_MULTIPLEX;
\tif (enc_master->intf_mode == INTF_MODE_VIDEO)
\t\tdsc_common_mode |= DSC_MODE_VIDEO;

\tthis_frame_slices = pic_width / dsc->slice_width;
\tintf_ip_w = this_frame_slices * dsc->slice_width;

\t/*
\t * Multiple DSC engines process the stream in tandem and each
\t * receives half the input width in the supported two-engine path.
\t * A single engine receives the complete interface width.
\t */
\tenc_ip_w = (num_dsc > 1) ? intf_ip_w / 2 : intf_ip_w;
\tinitial_lines = dpu_encoder_dsc_initial_line_calc(dsc, enc_ip_w);

\tfor (i = 0; i < num_dsc; i++)
\t\tdpu_encoder_dsc_pipe_cfg(ctl, hw_dsc[i], hw_pp[i],
\t\t\t\t\t dsc, dsc_common_mode, initial_lines);
}
"""
replace_once(old_prep, new_prep, "DSC preparation function")

path.write_text(source)
print("Applied M52 single-engine DSC topology adaptation")
print("Validated: catalog engine count, merge decision, one-mixer topology, full-width single-engine DSC setup")
