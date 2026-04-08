// Buffer_tb.sv — Testbench for elastic buffer
// Sends 10 values (0xA0..0xA9), verifies each is forwarded unchanged.
`timescale 1ns/1ps

module Buffer_tb;

  logic clk, rst_n;
  logic       L_valid, L_ready;
  logic [7:0] L_data;
  logic       R_valid, R_ready;
  logic [7:0] R_data;

  Buffer dut (
    .clk(clk), .rst_n(rst_n),
    .L_valid(L_valid), .L_data(L_data), .L_ready(L_ready),
    .R_valid(R_valid), .R_data(R_data), .R_ready(R_ready)
  );

  // Clock: 10ns period
  initial clk = 0;
  always #5 clk = ~clk;

  integer send_count, recv_count, errors;

  // --- Sender: drive L port ---
  task automatic send_one(input [7:0] val);
    L_valid = 1;
    L_data  = val;
    // Wait for handshake (valid & ready on posedge)
    do @(posedge clk); while (!L_ready);
    L_valid = 0;
    L_data  = 8'hxx;
  endtask

  // --- Receiver: accept from R port ---
  task automatic recv_one(output [7:0] val);
    R_ready = 1;
    // Wait for handshake
    do @(posedge clk); while (!R_valid);
    val = R_data;
    R_ready = 0;
  endtask

  // --- Main test ---
  initial begin
    errors = 0;
    send_count = 0;
    recv_count = 0;

    // Reset
    rst_n   = 0;
    L_valid = 0;
    L_data  = '0;
    R_ready = 0;
    repeat (3) @(posedge clk);
    rst_n = 1;
    @(posedge clk);

    // Send 10 values in parallel with receiving
    fork
      // Sender
      begin
        for (int i = 0; i < 10; i++) begin
          send_one(8'hA0 + i[7:0]);
          send_count++;
        end
      end
      // Receiver
      begin
        for (int i = 0; i < 10; i++) begin
          logic [7:0] got;
          recv_one(got);
          recv_count++;
          if (got !== (8'hA0 + i[7:0])) begin
            $display("FAIL: recv[%0d] expected 0x%02x got 0x%02x",
                     i, 8'hA0 + i[7:0], got);
            errors++;
          end
        end
      end
    join

    repeat (2) @(posedge clk);
    if (errors == 0)
      $display("PASS: Buffer — %0d values forwarded correctly", recv_count);
    else
      $display("FAIL: Buffer — %0d errors", errors);
    $finish;
  end

  // Timeout
  initial begin
    #10000;
    $display("FAIL: Buffer — timeout");
    $finish;
  end

endmodule
