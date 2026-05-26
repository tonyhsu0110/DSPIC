`timescale 1ns/1ps

module tb_bw_multiplier_7x5;
  logic signed [6:0] a;
  logic signed [4:0] b;
  logic signed [11:0] p;
  logic signed [11:0] expected;
  integer pass_count;

  bw_multiplier_7x5 dut (
    .a(a),
    .b(b),
    .p(p)
  );

  task automatic check(input logic signed [6:0] ta, input logic signed [4:0] tb);
    begin
      a = ta;
      b = tb;
      #1;
      expected = ta * tb;
      if (p !== expected) begin
        $display("FAIL: a=%0d b=%0d p=%0d expected=%0d", ta, tb, p, expected);
        $fatal(1);
      end else begin
        pass_count = pass_count + 1;
        $display("PASS: a=%0d b=%0d p=%0d", ta, tb, p);
      end
    end
  endtask

  initial begin
    pass_count = 0;

    // Four required sign combinations (+,+), (+,-), (-,+), (-,-)
    check(12, 7);
    check(12, -7);
    check(-12, 7);
    check(-12, -7);

    // Additional vectors (total > 20)
    check(0, 0);
    check(1, 1);
    check(-1, 1);
    check(1, -1);
    check(-1, -1);
    check(63, 15);
    check(63, -16);
    check(-64, 15);
    check(-64, -16);
    check(37, 11);
    check(-45, 9);
    check(55, -13);
    check(-31, -8);
    check(22, 3);
    check(-22, 3);
    check(22, -3);
    check(-22, -3);
    check(7, 15);
    check(7, -16);
    check(-7, 15);
    check(-7, -16);
    check(48, 5);
    check(-48, 5);
    check(48, -5);
    check(-48, -5);

    $display("All tests passed. Total vectors = %0d", pass_count);
    $finish;
  end
endmodule
