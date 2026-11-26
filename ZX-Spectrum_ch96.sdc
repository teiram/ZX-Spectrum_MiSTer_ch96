# Specify root clocks
# The Chameleon96 has no FPGA-side oscillator: all 50 MHz refclks are
# derived from the HPS h2f_user1_clk (exposed by sys_top as clk_50m).
create_clock -period "50.0 MHz"  [get_pins -compatibility_mode *|h2f_user1_clk] -name h2f_user1_clk
create_clock -period "100.0 MHz" [get_pins -compatibility_mode *|h2f_user0_clk]
create_clock -period "10.0 MHz"  [get_pins -compatibility_mode *|hdmi_i2c|out_clk] -name hdmi_sck

derive_pll_clocks
derive_clock_uncertainty

# PSRAM bridge CDC. clk_sys (core PLL C0) <-> clk_ram (PSRAM PLL C1) uses
# toggle handshakes; clk_det samples C1 in the phase-shifted capture clock C2.
# These are deliberately asynchronous crossings.
set_false_path -from [get_clocks {*|pll|pll_inst|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}] \
               -to   [get_clocks {*|psram_pll|altera_pll_i|cyclonev_pll|counter[1].output_counter|divclk}]
set_false_path -from [get_clocks {*|psram_pll|altera_pll_i|cyclonev_pll|counter[1].output_counter|divclk}] \
               -to   [get_clocks {*|pll|pll_inst|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
set_false_path -from [get_clocks {*|psram_pll|altera_pll_i|cyclonev_pll|counter[1].output_counter|divclk}] \
               -to   [get_clocks {*|psram_pll|altera_pll_i|cyclonev_pll|counter[2].output_counter|divclk}]

# Decouple different clock groups (to simplify routing)
set_clock_groups -exclusive \
   -group [get_clocks { *|pll|pll_inst|altera_pll_i|*[*].*|divclk}] \
   -group [get_clocks { *|psram_pll|altera_pll_i|*[*].*|divclk}] \
   -group [get_clocks { *|pll_hdmi|pll_hdmi_inst|altera_pll_i|*|*[*].*|divclk}] \
   -group [get_clocks { *|pll_audio|pll_audio_inst|altera_pll_i|*[*].*|divclk}] \
   -group [get_clocks { hdmi_sck}] \
   -group [get_clocks { *|h2f_user0_clk}] \
   -group [get_clocks { h2f_user1_clk}]

set_false_path -to   [get_ports {LED_*}]

set_false_path -to   {sys_top|cfg[*]}
set_false_path -from {sys_top|cfg[*]}
set_false_path -from {sys_top|VSET[*]}
set_false_path -to   {sys_top|wcalc[*] sys_top|hcalc[*]}
set_false_path -to   {sys_top|hdmi_width[*] sys_top|hdmi_height[*]}
set_false_path -to   {sys_top|deb_* sys_top|btn_en sys_top|btn_up}

set_multicycle_path -to {*_osd|osd_vcnt*} -setup 2
set_multicycle_path -to {*_osd|osd_vcnt*} -hold 1

set_false_path -to   {*_osd|v_cnt*}
set_false_path -to   {*_osd|v_osd_start*}
set_false_path -to   {*_osd|v_info_start*}
set_false_path -to   {*_osd|h_osd_start*}
set_false_path -from {*_osd|v_osd_start*}
set_false_path -from {*_osd|v_info_start*}
set_false_path -from {*_osd|h_osd_start*}
set_false_path -from {*_osd|rot*}
set_false_path -from {*_osd|dsp_width*}
set_false_path -to   {*_osd|half}

set_false_path -to   {sys_top|WIDTH[*] sys_top|HFP[*] sys_top|HS[*] sys_top|HBP[*] sys_top|HEIGHT[*] sys_top|VFP[*] sys_top|VS[*] sys_top|VBP[*]}
set_false_path -from {sys_top|WIDTH[*] sys_top|HFP[*] sys_top|HS[*] sys_top|HBP[*] sys_top|HEIGHT[*] sys_top|VFP[*] sys_top|VS[*] sys_top|VBP[*]}
set_false_path -to   {sys_top|FB_BASE[*] sys_top|FB_WIDTH[*] sys_top|FB_HEIGHT[*] sys_top|LFB_HMIN[*] sys_top|LFB_HMAX[*] sys_top|LFB_VMIN[*] sys_top|LFB_VMAX[*]}
set_false_path -from {sys_top|FB_BASE[*] sys_top|FB_WIDTH[*] sys_top|FB_HEIGHT[*] sys_top|LFB_HMIN[*] sys_top|LFB_HMAX[*] sys_top|LFB_VMIN[*] sys_top|LFB_VMAX[*]}
set_false_path -to   {sys_top|vol_att[*] sys_top|scaler_flt[*] sys_top|led_overtake[*] sys_top|led_state[*]}
set_false_path -from {sys_top|vol_att[*] sys_top|scaler_flt[*] sys_top|led_overtake[*] sys_top|led_state[*]}
set_false_path -from {sys_top|aflt_* sys_top|acx* sys_top|acy* sys_top|areset* sys_top|arc*}
set_false_path -from {sys_top|arx* sys_top|ary*}
set_false_path -from {sys_top|vs_line*}
set_false_path -from {sys_top|ColorBurst_Range* sys_top|PhaseInc* sys_top|pal_en sys_top|cvbs sys_top|yc_en}

set_false_path -from {sys_top|ascal|o_ihsize*}
set_false_path -from {sys_top|ascal|o_ivsize*}
set_false_path -from {sys_top|ascal|o_format*}
set_false_path -from {sys_top|ascal|o_hdown}
set_false_path -from {sys_top|ascal|o_vdown}
set_false_path -from {sys_top|ascal|o_hmin* sys_top|ascal|o_hmax* sys_top|ascal|o_vmin* sys_top|ascal|o_vmax* sys_top|ascal|o_vrrmax* sys_top|ascal|o_vrr}
set_false_path -from {sys_top|ascal|o_hdisp* sys_top|ascal|o_vdisp*}
set_false_path -from {sys_top|ascal|o_htotal* sys_top|ascal|o_vtotal*}
set_false_path -from {sys_top|ascal|o_hsstart* sys_top|ascal|o_vsstart* sys_top|ascal|o_hsend* sys_top|ascal|o_vsend*}
set_false_path -from {sys_top|ascal|o_hsize* sys_top|ascal|o_vsize*}

set_false_path -from {sys_top|mcp23009|flg_*}
set_false_path -to   {sys_top|sysmem|fpga_interfaces|clocks_resets|f2h*}

# --------------------------------------------------------------------------
# ZX core multicycle / false paths (the core's CE gating, from ZX-Spectrum.sdc)
# --------------------------------------------------------------------------
set clk_sys {*|pll|pll_inst|altera_pll_i|*[0].*|divclk}
set clk_56m {*|pll|pll_inst|altera_pll_i|*[1].*|divclk}

set_multicycle_path -from [get_clocks $clk_56m] -to [get_clocks $clk_sys] -setup 2
set_multicycle_path -from [get_clocks $clk_56m] -to [get_clocks $clk_sys] -hold 1

# Effective clock is only half of the system clock, so allow 2 clock cycles for the paths in the T80 cpu
set_multicycle_path -from {sys_top|emu|cpu|*} -setup 2
set_multicycle_path -from {sys_top|emu|cpu|*} -hold 1

set_multicycle_path -to   {sys_top|emu|cpu|*} -setup 2
set_multicycle_path -to   {sys_top|emu|cpu|*} -hold 1

# The CE is only active in every 2 clocks, so allow 2 clock cycles
set_multicycle_path -from {sys_top|emu|tape|*} -setup 2
set_multicycle_path -from {sys_top|emu|tape|*} -hold 1

set_multicycle_path -from {sys_top|emu|wd1793|sbuf|*} -setup 2
set_multicycle_path -from {sys_top|emu|wd1793|sbuf|*} -hold 1
set_multicycle_path -from {sys_top|emu|wd1793|edsk_rtl_0|*} -setup 2
set_multicycle_path -from {sys_top|emu|wd1793|edsk_rtl_0|*} -hold 1
set_multicycle_path -from {sys_top|emu|wd1793|layout_r*} -setup 2
set_multicycle_path -from {sys_top|emu|wd1793|layout_r*} -hold 1
set_multicycle_path -from {sys_top|emu|wd1793|disk_track*} -setup 2
set_multicycle_path -from {sys_top|emu|wd1793|disk_track*} -hold 1
set_multicycle_path -from {sys_top|emu|wd1793|edsk_addr*} -setup 2
set_multicycle_path -from {sys_top|emu|wd1793|edsk_addr*} -hold 1
set_multicycle_path -to   {sys_top|emu|wd1793|state[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|wd1793|state[*]} -hold 1
set_multicycle_path -to   {sys_top|emu|wd1793|wait_time[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|wd1793|wait_time[*]} -hold 1

set_false_path -to {sys_top|emu|wd1793|s_seekerr}

set_multicycle_path -from {sys_top|emu|u765|sbuf|*} -setup 2
set_multicycle_path -from {sys_top|emu|u765|sbuf|*} -hold 1
set_multicycle_path -from {sys_top|emu|u765|image_track_offsets_rtl_0|*} -setup 2
set_multicycle_path -from {sys_top|emu|u765|image_track_offsets_rtl_0|*} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|i_*} -setup 2
set_multicycle_path -to   {sys_top|emu|u765|i_*} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|i_*[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|u765|i_*[*]} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|pcn[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|u765|pcn[*]} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|ncn[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|u765|ncn[*]} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|state[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|u765|state[*]} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|status[*]} -setup 2
set_multicycle_path -to   {sys_top|emu|u765|status[*]} -hold 1
set_multicycle_path -to   {sys_top|emu|u765|i_rpm_time[*][*][*]} -setup 8
set_multicycle_path -to   {sys_top|emu|u765|i_rpm_time[*][*][*]} -hold 7

set_multicycle_path -from {sys_top|emu|load} -setup 2
set_multicycle_path -from {sys_top|emu|load} -hold 1

set_multicycle_path -to   {sys_top|emu|turbosound|*} -setup 2
set_multicycle_path -to   {sys_top|emu|turbosound|*} -hold 1
set_multicycle_path -to   {sys_top|emu|saa1099|*} -setup 2
set_multicycle_path -to   {sys_top|emu|saa1099|*} -hold 1

set_false_path -from {sys_top|emu|init_reset}
set_false_path -from {sys_top|emu|hps_io|cfg*}
set_false_path -from {sys_top|emu|hps_io|status*}
set_false_path -from {sys_top|emu|arch_reset}
set_false_path -from {sys_top|emu|snap_loader|snap_reset}
set_false_path -from {sys_top|emu|kbd|Fn*}
set_false_path -from {sys_top|emu|kbd|mod*}
set_false_path -from {sys_top|emu|plus3}
set_false_path -from {sys_top|emu|zx48}
set_false_path -from {sys_top|emu|p1024}
set_false_path -from {sys_top|emu|pf1024}
set_false_path -from {sys_top|emu|hps_io|status[*]}

# --------------------------------------------------------------------------
# QSPI PSRAM on the loan I/O bus.
#
# The loan pads live inside the Cyclone V HPS hard block, so they cannot be
# reached with get_ports (no FPGA-side pins). The psram_qspi_test reference
# validated the pad timing with a virtual source-synchronous psram_clk and
# +/-0.8 ns output delays; that path cannot be re-constrained here, so keep
# the fabric->loan mux paths untimed (the Qys-generated SDC false-paths the
# loan pads). The bridge itself is an internal 200 MHz domain and is already
# timed by derive_pll_clocks.
# --------------------------------------------------------------------------