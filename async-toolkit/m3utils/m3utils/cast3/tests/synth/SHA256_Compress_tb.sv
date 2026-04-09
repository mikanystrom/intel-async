// SHA256_Compress_tb.sv — Test with NIST FIPS 180-4 "abc" vector
//
// SHA-256("abc"):
//   Message after padding: 61626380 00000000 ... 00000018 (512 bits)
//   Initial hash H(0): 6a09e667 bb67ae85 3c6ef372 a54ff53a
//                       510e527f 9b05688c 1f83d9ab 5be0cd19
//   Expected H(1):      ba7816bf 8f01cfea 414140de 5dae2223
//                       b00361a3 96177a9c b410ff61 f20015ad
`timescale 1ns/1ps

module SHA256_Compress_tb;

  logic        clk, rst_n;
  logic        block_valid, block_ready;
  logic [511:0] block_data;
  logic        state_valid, state_ready;
  logic [255:0] state_data;
  logic        result_valid, result_ready;
  logic [255:0] result_data;

  SHA256_Compress dut (.*);

  initial clk = 0;
  always #5 clk = ~clk;

  // "abc" padded to 512 bits (FIPS 180-4 §5.1.1):
  // 0x61626380 00000000 00000000 00000000
  // 0x00000000 00000000 00000000 00000000
  // 0x00000000 00000000 00000000 00000000
  // 0x00000000 00000000 00000000 00000018
  localparam [511:0] ABC_BLOCK =
    {32'h61626380, 32'h00000000, 32'h00000000, 32'h00000000,
     32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000,
     32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000,
     32'h00000000, 32'h00000000, 32'h00000000, 32'h00000018};

  // Initial hash value H(0) — FIPS 180-4 §5.3.3
  localparam [255:0] H0 =
    {32'h6a09e667, 32'hbb67ae85, 32'h3c6ef372, 32'ha54ff53a,
     32'h510e527f, 32'h9b05688c, 32'h1f83d9ab, 32'h5be0cd19};

  // Expected output H(1) = SHA-256("abc")
  localparam [255:0] EXPECTED =
    {32'hba7816bf, 32'h8f01cfea, 32'h414140de, 32'h5dae2223,
     32'hb00361a3, 32'h96177a9c, 32'hb410ff61, 32'hf20015ad};

  initial begin
    rst_n = 0;
    block_valid = 0; block_data = '0;
    state_valid = 0; state_data = '0;
    result_ready = 0;
    repeat (3) @(posedge clk);
    rst_n = 1;
    @(posedge clk);

    // Send block and state in parallel
    fork
      begin
        block_valid = 1;
        block_data  = ABC_BLOCK;
        do @(posedge clk); while (!block_ready);
        block_valid = 0;
      end
      begin
        state_valid = 1;
        state_data  = H0;
        do @(posedge clk); while (!state_ready);
        state_valid = 0;
      end
    join

    // Wait for result
    result_ready = 1;
    do @(posedge clk); while (!result_valid);

    if (result_data === EXPECTED) begin
      $display("PASS: SHA-256(\"abc\") = %064h", result_data);
    end else begin
      $display("FAIL: SHA-256(\"abc\")");
      $display("  got:      %064h", result_data);
      $display("  expected: %064h", EXPECTED);
    end

    result_ready = 0;
    repeat (2) @(posedge clk);
    $finish;
  end

  // Timeout
  initial begin
    #100000;
    $display("FAIL: SHA-256 — timeout");
    $finish;
  end

endmodule
