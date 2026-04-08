// Counter_tb.sv — Testbench for counter with elastic output
// Verifies output counts 0, 1, 2, ..., 99, 0, 1, ... (110 values)
`timescale 1ns/1ps

module Counter_tb;

  logic       clk, rst_n;
  logic       Count_valid, Count_ready;
  logic [6:0] Count_data;

  Counter dut (
    .clk(clk), .rst_n(rst_n),
    .Count_valid(Count_valid), .Count_data(Count_data),
    .Count_ready(Count_ready)
  );

  // Clock: 10ns period
  initial clk = 0;
  always #5 clk = ~clk;

  integer errors;
  integer expected;

  // --- Receiver: accept from Count port ---
  task automatic recv_one(output [6:0] val);
    Count_ready = 1;
    do @(posedge clk); while (!Count_valid);
    val = Count_data;
    Count_ready = 0;
  endtask

  // --- Main test ---
  initial begin
    errors = 0;
    expected = 0;

    // Reset
    rst_n = 0;
    Count_ready = 0;
    repeat (3) @(posedge clk);
    rst_n = 1;
    @(posedge clk);

    // Receive 110 values (wraps past 99 back to 0)
    for (int i = 0; i < 110; i++) begin
      logic [6:0] got;
      recv_one(got);
      if (got !== expected[6:0]) begin
        $display("FAIL: count[%0d] expected %0d got %0d", i, expected, got);
        errors++;
        if (errors > 5) begin
          $display("FAIL: Counter — too many errors, stopping");
          $finish;
        end
      end
      expected++;
      if (expected == 100) expected = 0;
    end

    repeat (2) @(posedge clk);
    if (errors == 0)
      $display("PASS: Counter — 110 values verified (0..99, 0..9)");
    else
      $display("FAIL: Counter — %0d errors", errors);
    $finish;
  end

  // Timeout
  initial begin
    #100000;
    $display("FAIL: Counter — timeout");
    $finish;
  end

endmodule
