`timescale 1ns/1ps

// tb_psram_sdram_zx -- ZX psram_sdram_zx + two APS6404L behavioural models.
//
// Exercises the 8-bit SDRAM-compatible host port with the ZX compact address
// map: chip 1 low RAM/tape, chip 2 normal ROM, Scorpion ROM and
// Dandanator/MMC, including byte-lane isolation and ready handshakes.
//
// Build/run (from ZX-Spectrum_MISTer):
//   sim/tb_psram_sdram_zx.sh

`ifndef T_NS
  `define T_NS 7.7601423198       // 128.863616 MHz
`endif
`ifndef T_REF_NS
  `define T_REF_NS 8.9285714286   // 112 MHz (ZX clk_sys)
`endif
`ifndef PHI0_NS
  `define PHI0_NS 1.16
`endif
`ifndef STEP_NS
  `define STEP_NS 0.1940035580    // VCO/8 for 644.318080 MHz VCO
`endif
`ifndef DSKEW_NS
  `define DSKEW_NS 0.3
`endif
`ifndef DFWD_NS
  `define DFWD_NS 0.4
`endif
`ifndef DBACK_NS
  `define DBACK_NS 0.4
`endif

module pll_dps_model #(
    parameter real  PHI0 = `PHI0_NS,
    parameter real  STEP = `STEP_NS,
    parameter [4:0] CNT  = 5'd2
) (
    input  wire       clk,
    input  wire       scanclk,
    input  wire       phase_en,
    input  wire       updn,
    input  wire [4:0] cntsel,
    output reg        phase_done,
    output wire       clk_cap
);
    real phi;
    reg cap_r;
    initial begin phi = PHI0; phase_done = 1'b1; cap_r = 1'b0; end
    always @(clk) cap_r <= #(phi) clk;
    assign clk_cap = cap_r;

    always @(posedge phase_en) begin
        @(posedge scanclk);
        phase_done = 1'b0;
        if (cntsel == CNT) phi = phi + (updn ? STEP : -STEP);
        #25.0;
        phase_done = 1'b1;
    end
endmodule

module ps_pads #(
    parameter real      DSKEW = `DSKEW_NS,
    parameter real      TACLK = 3.5,
    parameter integer   DEPTH = 1 << 23
) (
    input  wire       sclk_f,
    input  wire       ce_n_f,
    input  wire [3:0] sio_out_f,
    input  wire [3:0] sio_oe_f,
    output wire [3:0] sio_in_b
);
    reg        sclk_d  = 1'b0;
    reg        ce_d    = 1'b1;
    reg [3:0]  sio_fwd = 4'bzzzz;
    tri  [3:0] sio_dev;
    reg [3:0]  sio_back = 4'h0;

    always @(sclk_f)                sclk_d  <= #(`DFWD_NS) sclk_f;
    always @(ce_n_f)                ce_d    <= #(`DFWD_NS + DSKEW) ce_n_f;
    always @(sio_out_f or sio_oe_f) sio_fwd <= #(`DFWD_NS + DSKEW) ((sio_oe_f != 4'h0) ? sio_out_f : 4'bzzzz);
    assign sio_dev = sio_fwd;
    always @(sio_dev)               sio_back <= #(`DBACK_NS) sio_dev;
    assign sio_in_b = sio_back;

    aps6404l_model #(
        .DEPTH(DEPTH), .TACLK_NS(TACLK), .TOH_NS(0.0), .WAIT_EB(5)
    ) u_mem (.sclk(sclk_d), .ce_n(ce_d), .sio(sio_dev));
endmodule

module tb_psram_sdram_zx;
    reg clk     = 1'b0;
    reg clk_ref = 1'b0;
    reg clk_50  = 1'b0;
    always #(`T_NS/2)     clk     = ~clk;
    always #(`T_REF_NS/2) clk_ref = ~clk_ref;
    always #10.0          clk_50  = ~clk_50;

    wire clk_cap;
    reg  init = 1'b1;

    reg  [24:0] addr_r = 25'd0;
    reg  [7:0]  din_r  = 8'd0;
    wire [7:0]  dout;
    reg         rd_r = 1'b0;
    reg         we_r = 1'b0;
    wire        ready;

    wire pll_pen, pll_upd, pll_phdone;
    wire [4:0] pll_cntsel;
    wire cal_done, cal_fail, cal_busy;
    wire [63:0] cal_status;
    wire cal_ready;

    wire p1_sclk, p1_ce_n;
    wire [3:0] p1_sio_out, p1_sio_oe, p1_sio_in;
    wire p2_sclk, p2_ce_n;
    wire [3:0] p2_sio_out, p2_sio_oe, p2_sio_in;

    integer errors = 0;

`ifdef VCD
    initial begin
        $dumpfile("sim/vcd/tb_psram_sdram_zx.vcd");
        $dumpvars(0, tb_psram_sdram_zx);
    end
`endif

    pll_dps_model #(
        .PHI0(`PHI0_NS), .STEP(`STEP_NS), .CNT(5'd2)
    ) u_pll (
        .clk(clk), .scanclk(clk_50),
        .phase_en(pll_pen), .updn(pll_upd), .cntsel(pll_cntsel),
        .phase_done(pll_phdone), .clk_cap(clk_cap)
    );

    psram_sdram_zx #(
        .S(20),
        .PWRUP_CYCLES(2000),
        .RST_CYCLES(400),
        .MID_CYCLES(20),
        .CAL_WORDS(4),
        .CAL_PASSES(1)
    ) dut (
        .init(init),
        .clk(clk),
        .clk_ref(clk_ref),
        .clk_cap(clk_cap),
        .scanclk(clk_50),

        .pll_phase_done(pll_phdone),
        .pll_phase_en(pll_pen),
        .pll_updn(pll_upd),
        .pll_cntsel(pll_cntsel),

        .cal_done(cal_done),
        .cal_fail(cal_fail),
        .cal_busy(cal_busy),
        .cal_status(cal_status),
        .cal_ready(cal_ready),

        .PSRAM_SCLK(p1_sclk),
        .PSRAM_CE_N(p1_ce_n),
        .PSRAM_SIO_OUT(p1_sio_out),
        .PSRAM_SIO_OE(p1_sio_oe),
        .PSRAM_SIO_IN(p1_sio_in),

        .PSRAM2_SCLK(p2_sclk),
        .PSRAM2_CE_N(p2_ce_n),
        .PSRAM2_SIO_OUT(p2_sio_out),
        .PSRAM2_SIO_OE(p2_sio_oe),
        .PSRAM2_SIO_IN(p2_sio_in),

        .addr(addr_r),
        .din(din_r),
        .dout(dout),
        .we(we_r),
        .rd(rd_r),
        .ready(ready)
    );

    ps_pads u_pads1 (
        .sclk_f(p1_sclk), .ce_n_f(p1_ce_n),
        .sio_out_f(p1_sio_out), .sio_oe_f(p1_sio_oe), .sio_in_b(p1_sio_in)
    );
    ps_pads u_pads2 (
        .sclk_f(p2_sclk), .ce_n_f(p2_ce_n),
        .sio_out_f(p2_sio_out), .sio_oe_f(p2_sio_oe), .sio_in_b(p2_sio_in)
    );

    task automatic do_byte(
        input  logic         we_i,
        input  logic [24:0]  addr_i,
        input  logic [7:0]   din_i,
        output logic [7:0]   dout_o
    );
        integer timeout;
        begin
            timeout = 0;
            @(negedge clk_ref);
            while (!ready && timeout < 200000) begin
                @(negedge clk_ref);
                timeout = timeout + 1;
            end
            if (!ready) begin
                $display("FAIL: ready not high before request at %0t", $time);
                errors = errors + 1;
            end

            addr_r = addr_i;
            din_r  = din_i;
            rd_r   = 1'b0;
            we_r   = 1'b0;

            @(negedge clk_ref);
            if (we_i) we_r = 1'b1;
            else      rd_r = 1'b1;

            @(posedge clk_ref);
            @(negedge clk_ref);
            rd_r = 1'b0;
            we_r = 1'b0;

            timeout = 0;
            while (ready && timeout < 200000) begin
                @(negedge clk_ref);
                timeout = timeout + 1;
            end
            while (!ready && timeout < 200000) begin
                @(negedge clk_ref);
                timeout = timeout + 1;
            end
            if (!ready) begin
                $display("FAIL: timeout waiting for ready at %0t", $time);
                errors = errors + 1;
                dout_o = 8'hxx;
            end else begin
                dout_o = dout;
            end
        end
    endtask

    task automatic check_byte(
        input  logic [7:0]  tag_i,
        input  logic [24:0] addr_i,
        input  logic [7:0]  expected_i
    );
        logic [7:0] got;
        begin
            do_byte(1'b0, addr_i, 8'd0, got);
            if (got !== expected_i) begin
                $display("FAIL %0d addr=%h expected=%h got=%h", tag_i, addr_i, expected_i, got);
                errors = errors + 1;
            end else begin
                $display("PASS %0d addr=%h data=%h", tag_i, addr_i, got);
            end
        end
    endtask

    initial begin : main
        logic [7:0] got;
        integer timeout;

        repeat (40) @(negedge clk_ref);
        init = 1'b0;

        timeout = 0;
        while (!cal_ready && timeout < 400000) begin
            @(posedge clk_ref);
            timeout = timeout + 1;
        end
        if (!cal_ready) begin
            $display("FAIL: calibration did not complete");
            errors = errors + 1;
        end else begin
            $display("calibration done: fail=%b busy=%b status=%h", cal_fail, cal_busy, cal_status);
        end
        if (cal_fail) begin
            $display("FAIL: calibration reported failure");
            errors = errors + 1;
        end

        // PSRAM1 low RAM: even/odd byte lanes stay independent.
        do_byte(1'b1, 25'h000100, 8'ha5, got);
        do_byte(1'b1, 25'h000101, 8'h5a, got);
        check_byte(8'd1, 25'h000100, 8'ha5);
        check_byte(8'd2, 25'h000101, 8'h5a);

        // PSRAM1 tape/load region.
        do_byte(1'b1, 25'h004000, 8'hc3, got);
        check_byte(8'd3, 25'h004000, 8'hc3);

        // PSRAM2 normal ROM and Scorpion ROM are distinct compact regions.
        do_byte(1'b1, 25'hA00000, 8'h11, got);
        do_byte(1'b1, 25'hC00000, 8'h22, got);
        check_byte(8'd4, 25'hA00000, 8'h11);
        check_byte(8'd5, 25'hC00000, 8'h22);

        // PSRAM2 Dandanator/MMC region.
        do_byte(1'b1, 25'h1000000, 8'h33, got);
        do_byte(1'b1, 25'h1010000, 8'h44, got);
        check_byte(8'd6, 25'h1000000, 8'h33);
        check_byte(8'd7, 25'h1010000, 8'h44);

        repeat (20) @(posedge clk_ref);
        $display("RESULT: %0d errors", errors);
        $finish;
    end
endmodule
