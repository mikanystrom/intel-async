// GCD_tb.sv — Testbench for dehandshaked Euclidean GCD
// Tests elastic handshake protocol and functional correctness.
`timescale 1ns/1ps

module GCD_tb;

  logic        clk, rst_n;
  logic        A_valid, A_ready;
  logic [31:0] A_data;
  logic        B_valid, B_ready;
  logic [31:0] B_data;
  logic        R_valid, R_ready;
  logic [31:0] R_data;

  GCD dut (
    .clk(clk), .rst_n(rst_n),
    .A_valid(A_valid), .A_data(A_data), .A_ready(A_ready),
    .B_valid(B_valid), .B_data(B_data), .B_ready(B_ready),
    .R_valid(R_valid), .R_data(R_data), .R_ready(R_ready)
  );

  // Clock: 10ns period
  initial clk = 0;
  always #5 clk = ~clk;

  integer errors;

  // --- Send a value on an input port ---
  task automatic send_a(input [31:0] val);
    A_valid = 1;
    A_data  = val;
    do @(posedge clk); while (!A_ready);
    A_valid = 0;
    A_data  = 'x;
  endtask

  task automatic send_b(input [31:0] val);
    B_valid = 1;
    B_data  = val;
    do @(posedge clk); while (!B_ready);
    B_valid = 0;
    B_data  = 'x;
  endtask

  // --- Receive result ---
  task automatic recv_r(output [31:0] val);
    R_ready = 1;
    do @(posedge clk); while (!R_valid);
    val = R_data;
    R_ready = 0;
  endtask

  // --- Compute reference GCD ---
  function automatic [31:0] ref_gcd(input [31:0] a, b);
    automatic logic [31:0] x, y;
    x = a; y = b;
    while (x != y) begin
      if (x > y) x = x - y;
      else        y = y - x;
    end
    return x;
  endfunction

  // --- Run one test case ---
  task automatic test_gcd(input [31:0] a, b, input integer idx);
    logic [31:0] got, expected;
    expected = ref_gcd(a, b);
    fork
      send_a(a);
      send_b(b);
    join
    recv_r(got);
    if (got !== expected) begin
      $display("FAIL: gcd(%0d, %0d) = %0d, expected %0d [test %0d]",
               a, b, got, expected, idx);
      errors++;
    end
  endtask

  // --- Main test ---
  initial begin
    errors = 0;

    // Reset
    rst_n   = 0;
    A_valid = 0; A_data = '0;
    B_valid = 0; B_data = '0;
    R_ready = 0;
    repeat (3) @(posedge clk);
    rst_n = 1;
    @(posedge clk);

    // Test cases: (a, b, expected gcd)
    test_gcd(12, 8, 0);       // gcd(12,8) = 4
    test_gcd(7, 7, 1);        // gcd(7,7) = 7 (equal: 0 iterations)
    test_gcd(100, 75, 2);     // gcd(100,75) = 25
    test_gcd(1, 1000, 3);     // gcd(1,1000) = 1 (worst case for subtraction)
    test_gcd(48, 18, 4);      // gcd(48,18) = 6
    test_gcd(270, 192, 5);    // gcd(270,192) = 6
    test_gcd(17, 13, 6);      // gcd(17,13) = 1 (coprime)
    test_gcd(1024, 512, 7);   // gcd(1024,512) = 512 (power of 2)

    repeat (5) @(posedge clk);
    if (errors == 0)
      $display("PASS: GCD — 8 test cases verified");
    else
      $display("FAIL: GCD — %0d errors", errors);
    $finish;
  end

  // Timeout
  initial begin
    #5000000;
    $display("FAIL: GCD — timeout");
    $finish;
  end

endmodule
