`timescale 1ns/1ps
module tb_natural_random;
    reg clk = 0, rst = 1, start = 0, shift_en = 0, din = 0;
    wire dout, done;
    reg [127:0] nat_A, nat_B;
    reg [511:0] C_nat;   // C_nat[(15-e)*32 +: 32] = element e, host order
    integer r, c, k, e, t, errs, bad, seed;
    reg signed [31:0] exp_val;

    systolic_top dut (.clk(clk), .rst(rst), .start(start), .shift_en(shift_en),
                      .din(din), .dout(dout), .done(done));

    always #5 clk = ~clk;

    task send_vec(input [127:0] v);
        integer b;
        begin
            for (b = 127; b >= 0; b = b - 1) begin
                @(negedge clk); shift_en = 1; din = v[b];
                @(negedge clk); shift_en = 0; din = 0;
            end
        end
    endtask

    initial begin
        errs = 0;
        seed = 12345;
        rst = 1; #10 rst = 0;

        for (t = 0; t < 100; t = t + 1) begin
            // Random bytes, element e stored at slot (15-e), natural order.
            for (e = 0; e < 16; e = e + 1) begin
                nat_A[(15-e)*8 +: 8] = $random(seed);
                nat_B[(15-e)*8 +: 8] = $random(seed);
            end

            send_vec(nat_A);
            send_vec(nat_B);
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            wait (done);

            for (e = 0; e < 512; e = e + 1) begin
                C_nat[511 - e] = dout;
                @(negedge clk); shift_en = 1;
                @(negedge clk); shift_en = 0;
            end

            bad = 0;
            for (r = 0; r < 4; r = r + 1)
                for (c = 0; c < 4; c = c + 1) begin
                    exp_val = 0;
                    for (k = 0; k < 4; k = k + 1)
                        exp_val = exp_val + $signed(nat_A[(15-(r*4+k))*8 +: 8])
                                          * $signed(nat_B[(15-(k*4+c))*8 +: 8]);
                    if ($signed(C_nat[(15-(r*4+c))*32 +: 32]) !== exp_val)
                        bad = bad + 1;
                end
            if (bad != 0) begin
                errs = errs + 1;
                $display("FAIL trial=%0d (%0d of 16 wrong)", t, bad);
            end
        end

        $display("NATURAL RANDOM: 100 runs, %0d failed", errs);
        if (errs == 0) $display("NATURAL RANDOM PASSED");
        else           $display("NATURAL RANDOM FAILED");
        $finish;
    end
endmodule
