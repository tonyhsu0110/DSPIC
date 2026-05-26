`timescale 1ns/1ps

module fir_symmetric_tree_pipe #(
    parameter NTAPS = 22,
    parameter X_W = 16,
    parameter X_FRAC = 13,
    parameter C_W = 18,
    parameter C_FRAC = 17,
    parameter MAC_W = 21,
    parameter MAC_FRAC = 19,
    parameter PREADD_W = X_W + 1,
    parameter SHIFT_PRODUCT = C_FRAC + X_FRAC - MAC_FRAC
) (
    input wire clk,
    input wire rst_n,
    input wire sample_valid,
    input wire signed [X_W-1:0] x_in,
    output reg y_valid,
    output reg signed [MAC_W-1:0] y_out
);

    localparam PRODUCT_W = PREADD_W + C_W;
    localparam ACC_W = MAC_W + 8;

    reg signed [X_W-1:0] delay_line [0:NTAPS-2];
    reg signed [MAC_W-1:0] stage1 [0:10];
    reg signed [MAC_W-1:0] stage2 [0:5];
    reg signed [MAC_W-1:0] stage3 [0:2];
    reg signed [MAC_W-1:0] stage4 [0:1];
    reg signed [MAC_W-1:0] stage5;
    reg [4:0] valid_pipe;
    integer i;

    function signed [C_W-1:0] coeff_pair;
        input integer idx;
        begin
            case (idx)
                0:  coeff_pair = 18'sd2472;
                1:  coeff_pair = 18'sd2005;
                2:  coeff_pair = -18'sd3055;
                3:  coeff_pair = -18'sd2603;
                4:  coeff_pair = 18'sd2032;
                5:  coeff_pair = 18'sd6307;
                6:  coeff_pair = -18'sd989;
                7:  coeff_pair = -18'sd10932;
                8:  coeff_pair = -18'sd4738;
                9:  coeff_pair = 18'sd24263;
                10: coeff_pair = 18'sd52837;
                default: coeff_pair = {C_W{1'b0}};
            endcase
        end
    endfunction

    function signed [MAC_W-1:0] sat_mac;
        input signed [ACC_W-1:0] value;
        reg signed [ACC_W-1:0] max_value;
        reg signed [ACC_W-1:0] min_value;
        begin
            max_value = {{(ACC_W-MAC_W){1'b0}}, {1'b0, {(MAC_W-1){1'b1}}}};
            min_value = {{(ACC_W-MAC_W){1'b1}}, {1'b1, {(MAC_W-1){1'b0}}}};
            if (value > max_value) sat_mac = {1'b0, {(MAC_W-1){1'b1}}};
            else if (value < min_value) sat_mac = {1'b1, {(MAC_W-1){1'b0}}};
            else sat_mac = value[MAC_W-1:0];
        end
    endfunction

    function signed [ACC_W-1:0] round_product_to_acc;
        input signed [PRODUCT_W-1:0] value;
        reg signed [PRODUCT_W-1:0] abs_value;
        reg signed [PRODUCT_W-1:0] rounded_abs;
        reg signed [PRODUCT_W-1:0] scaled_value;
        begin
            if (SHIFT_PRODUCT > 0) begin
                abs_value = (value < 0) ? -value : value;
                rounded_abs = abs_value +
                              {{(PRODUCT_W-SHIFT_PRODUCT){1'b0}},
                               {1'b1, {(SHIFT_PRODUCT-1){1'b0}}}};
                scaled_value = rounded_abs >>> SHIFT_PRODUCT;
                if (value < 0) scaled_value = -scaled_value;
            end else if (SHIFT_PRODUCT == 0) begin
                scaled_value = value;
            end else begin
                scaled_value = value <<< (-SHIFT_PRODUCT);
            end
            round_product_to_acc = scaled_value[ACC_W-1:0];
        end
    endfunction

    function signed [X_W-1:0] tap_sample;
        input integer idx;
        begin
            if (idx == 0) tap_sample = x_in;
            else tap_sample = delay_line[idx-1];
        end
    endfunction

    function signed [PREADD_W-1:0] pair_sample;
        input integer idx;
        reg signed [X_W-1:0] a;
        reg signed [X_W-1:0] b;
        begin
            a = tap_sample(idx);
            b = tap_sample(NTAPS-1-idx);
            pair_sample = {a[X_W-1], a} + {b[X_W-1], b};
        end
    endfunction

    function signed [MAC_W-1:0] product_term;
        input integer idx;
        reg signed [PRODUCT_W-1:0] product_full;
        begin
            product_full = pair_sample(idx) * coeff_pair(idx);
            product_term = sat_mac(round_product_to_acc(product_full));
        end
    endfunction

    function signed [MAC_W-1:0] add_sat;
        input signed [MAC_W-1:0] a;
        input signed [MAC_W-1:0] b;
        reg signed [ACC_W-1:0] sum;
        begin
            sum = {{(ACC_W-MAC_W){a[MAC_W-1]}}, a} +
                  {{(ACC_W-MAC_W){b[MAC_W-1]}}, b};
            add_sat = sat_mac(sum);
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_valid <= 1'b0;
            y_out <= {MAC_W{1'b0}};
            valid_pipe <= 5'b0;
            stage5 <= {MAC_W{1'b0}};
            for (i = 0; i < NTAPS-1; i = i + 1) delay_line[i] <= {X_W{1'b0}};
            for (i = 0; i < 11; i = i + 1) stage1[i] <= {MAC_W{1'b0}};
            for (i = 0; i < 6; i = i + 1) stage2[i] <= {MAC_W{1'b0}};
            for (i = 0; i < 3; i = i + 1) stage3[i] <= {MAC_W{1'b0}};
            for (i = 0; i < 2; i = i + 1) stage4[i] <= {MAC_W{1'b0}};
        end else begin
            valid_pipe <= {valid_pipe[3:0], sample_valid};
            y_valid <= valid_pipe[4];
            y_out <= stage5;

            if (sample_valid) begin
                for (i = NTAPS-2; i > 0; i = i - 1) delay_line[i] <= delay_line[i-1];
                delay_line[0] <= x_in;
            end

            stage1[0]  <= product_term(0);
            stage1[1]  <= product_term(1);
            stage1[2]  <= product_term(2);
            stage1[3]  <= product_term(3);
            stage1[4]  <= product_term(4);
            stage1[5]  <= product_term(5);
            stage1[6]  <= product_term(6);
            stage1[7]  <= product_term(7);
            stage1[8]  <= product_term(8);
            stage1[9]  <= product_term(9);
            stage1[10] <= product_term(10);

            stage2[0] <= add_sat(stage1[0], stage1[1]);
            stage2[1] <= add_sat(stage1[2], stage1[3]);
            stage2[2] <= add_sat(stage1[4], stage1[5]);
            stage2[3] <= add_sat(stage1[6], stage1[7]);
            stage2[4] <= add_sat(stage1[8], stage1[9]);
            stage2[5] <= stage1[10];

            stage3[0] <= add_sat(stage2[0], stage2[1]);
            stage3[1] <= add_sat(stage2[2], stage2[3]);
            stage3[2] <= add_sat(stage2[4], stage2[5]);

            stage4[0] <= add_sat(stage3[0], stage3[1]);
            stage4[1] <= stage3[2];

            stage5 <= add_sat(stage4[0], stage4[1]);
        end
    end

endmodule
