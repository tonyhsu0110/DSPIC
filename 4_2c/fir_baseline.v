`timescale 1ns/1ps

module fir_baseline #(
    parameter NTAPS = 22,
    parameter X_W = 16,
    parameter X_FRAC = 13,
    parameter C_W = 18,
    parameter C_FRAC = 17,
    parameter MAC_W = 21,
    parameter MAC_FRAC = 19,
    parameter SHIFT_PRODUCT = C_FRAC + X_FRAC - MAC_FRAC
) (
    input wire clk,
    input wire rst_n,
    input wire sample_valid,
    input wire signed [X_W-1:0] x_in,
    output reg y_valid,
    output reg signed [MAC_W-1:0] y_out
);

    localparam PRODUCT_W = X_W + C_W;
    localparam ACC_W = MAC_W + 8;

    reg signed [X_W-1:0] delay_line [0:NTAPS-2];

    integer i;
    integer k;

    reg signed [PRODUCT_W-1:0] product_full;
    reg signed [ACC_W-1:0] product_shifted;
    reg signed [MAC_W-1:0] product_q;
    reg signed [MAC_W-1:0] acc_q;
    reg signed [ACC_W-1:0] acc_sum;

    function signed [C_W-1:0] coeff;
        input integer idx;
        begin
            case (idx)
                0:  coeff = 18'sd2472;
                1:  coeff = 18'sd2005;
                2:  coeff = -18'sd3055;
                3:  coeff = -18'sd2603;
                4:  coeff = 18'sd2032;
                5:  coeff = 18'sd6307;
                6:  coeff = -18'sd989;
                7:  coeff = -18'sd10932;
                8:  coeff = -18'sd4738;
                9:  coeff = 18'sd24263;
                10: coeff = 18'sd52837;
                11: coeff = 18'sd52837;
                12: coeff = 18'sd24263;
                13: coeff = -18'sd4738;
                14: coeff = -18'sd10932;
                15: coeff = -18'sd989;
                16: coeff = 18'sd6307;
                17: coeff = 18'sd2032;
                18: coeff = -18'sd2603;
                19: coeff = -18'sd3055;
                20: coeff = 18'sd2005;
                21: coeff = 18'sd2472;
                default: coeff = {C_W{1'b0}};
            endcase
        end
    endfunction

    function signed [MAC_W-1:0] sat_mac;
        input signed [ACC_W-1:0] value;
        reg signed [ACC_W-1:0] max_value;
        reg signed [ACC_W-1:0] min_value;
        begin
            max_value = ({{(ACC_W-MAC_W){1'b0}}, {1'b0, {(MAC_W-1){1'b1}}}});
            min_value = ({{(ACC_W-MAC_W){1'b1}}, {1'b1, {(MAC_W-1){1'b0}}}});

            if (value > max_value) begin
                sat_mac = {1'b0, {(MAC_W-1){1'b1}}};
            end else if (value < min_value) begin
                sat_mac = {1'b1, {(MAC_W-1){1'b0}}};
            end else begin
                sat_mac = value[MAC_W-1:0];
            end
        end
    endfunction

    function signed [ACC_W-1:0] round_product_to_acc;
        input signed [PRODUCT_W-1:0] value;
        reg signed [PRODUCT_W-1:0] abs_value;
        reg signed [PRODUCT_W-1:0] rounded_abs;
        reg signed [PRODUCT_W-1:0] scaled_value;
        begin
            if (SHIFT_PRODUCT > 0) begin
                if (value < 0) begin
                    abs_value = -value;
                end else begin
                    abs_value = value;
                end

                rounded_abs = abs_value +
                              ({{(PRODUCT_W-SHIFT_PRODUCT){1'b0}},
                                {1'b1, {(SHIFT_PRODUCT-1){1'b0}}}});
                scaled_value = rounded_abs >>> SHIFT_PRODUCT;

                if (value < 0) begin
                    scaled_value = -scaled_value;
                end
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
            if (idx == 0) begin
                tap_sample = x_in;
            end else begin
                tap_sample = delay_line[idx-1];
            end
        end
    endfunction

    always @* begin
        acc_q = {MAC_W{1'b0}};

        for (k = 0; k < NTAPS; k = k + 1) begin
            product_full = tap_sample(k) * coeff(k);
            product_shifted = round_product_to_acc(product_full);
            product_q = sat_mac(product_shifted);
            acc_sum = {{(ACC_W-MAC_W){acc_q[MAC_W-1]}}, acc_q} +
                      {{(ACC_W-MAC_W){product_q[MAC_W-1]}}, product_q};
            acc_q = sat_mac(acc_sum);
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_valid <= 1'b0;
            y_out <= {MAC_W{1'b0}};

            for (i = 0; i < NTAPS-1; i = i + 1) begin
                delay_line[i] <= {X_W{1'b0}};
            end
        end else begin
            y_valid <= sample_valid;

            if (sample_valid) begin
                y_out <= acc_q;

                for (i = NTAPS-2; i > 0; i = i - 1) begin
                    delay_line[i] <= delay_line[i-1];
                end
                delay_line[0] <= x_in;
            end
        end
    end

endmodule
