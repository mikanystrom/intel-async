// Stage_tb.sv — Testbench for pipeline stage (adds 1 to input)
// Sends values 0-9, verifies output is value + 1
`timescale 1ns/1ps

module Stage_tb;

  logic clk, rst_n;
  logic       L_valid, L_ready;
  logic [7:0] L_data;
  logic       R_valid, R_ready;
  logic [7:0] R_data;

  Stage dut (
    .clk(clk), .rst_n(rst_n),
    .L_valid(L_valid), .L_data(L_data), .L_ready(L_ready),
    .R_valid(R_valid), .R_data(R_data), .R_ready(R_ready)
  );

  // Clock: 10ns period
  initial clk = 0;
  always #5 clk = ~clk;

  integer errors;

  // --- Sender: drive L port ---
  task automatic send_one(input [7:0] val);
    L_valid = 1;
    L_data  = val;
    do @(posedge clk); while (!L_ready);
    L_valid = 0;
    L_data  = 8'hxx;
  endtask

  // --- Receiver: accept from R port ---
  task automatic recv_one(output [7:0] val);
    R_ready = 1;
    do @(posedge clk); while (!R_valid);
    val = R_data;
    R_ready = 0;
  endtask

  // --- Main test ---
  initial begin
    errors = 0;

    // Reset
    rst_n   = 0;
    L_valid = 0;
    L_data  = '0;
    R_ready = 0;
    repeat (3) @(posedge clk);
    rst_n = 1;
    @(posedge clk);

    // Send 10 values (0..9), verify output = input + 1
    fork
      // Sender
      begin
        for (int i = 0; i < 10; i++) begin
          send_one(i[7:0]);
        end
      end
      // Receiver
      begin
        for (int i = 0; i < 10; i++) begin
          logic [7:0] got;
          logic [7:0] exp;
          exp = i[7:0] + 8'd1;
          recv_one(got);
          if (got !== exp) begin
            $display("FAIL: stage[%0d] expected %0d got %0d", i, exp, got);
            errors++;
          end
        end
      end
    join

    repeat (2) @(posedge clk);
    if (errors == 0)
      $display("PASS: Stage — 10 values verified (output = input + 1)");
    else
      $display("FAIL: Stage — %0d errors", errors);
    $finish;
  end

  // Timeout
  initial begin
    #10000;
    $display("FAIL: Stage — timeout");
    $finish;
  end

endmodule
