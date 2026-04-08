// SHA-256 Compression Function — FIPS 180-4 §6.2.2
// Synthesized from CAST-3 CHP spec (dehandshaked architecture)
//
// Architecture: elastic boundary + plain sync 64-round FSM
// - Input: 512-bit message block (16 x 32b), 256-bit state (8 x 32b)
// - Output: 256-bit updated hash (8 x 32b)
// - Internal: one round per cycle, 64 cycles total
// - Message schedule W[t] computed on the fly (16-word shift register)
`default_nettype none

module SHA256_Compress (
  input  logic        clk,
  input  logic        rst_n,
  // Input: message block (512 bits = 16 x 32-bit words)
  input  logic        block_valid,
  input  logic [511:0] block_data,
  output logic        block_ready,
  // Input: current hash state (256 bits = 8 x 32-bit words)
  input  logic        state_valid,
  input  logic [255:0] state_data,
  output logic        state_ready,
  // Output: updated hash (256 bits)
  output logic        result_valid,
  output logic [255:0] result_data,
  input  logic        result_ready
);

// ============================================================
// FSM states
// ============================================================
typedef enum logic [1:0] {
  IDLE,
  COMPUTE,
  DONE
} fsm_t;

fsm_t fsm_r, fsm_n;

// ============================================================
// Boundary: input latches
// ============================================================
logic block_latched_r, state_latched_r;
logic block_latched_n, state_latched_n;
logic [511:0] block_latch_r, block_latch_n;
logic [255:0] state_latch_r, state_latch_n;
logic both_latched;

always_comb begin
  block_ready = ~block_latched_r & (fsm_r == IDLE);
  state_ready = ~state_latched_r & (fsm_r == IDLE);
end

always_comb begin
  block_latched_n = block_latched_r;
  state_latched_n = state_latched_r;
  block_latch_n   = block_latch_r;
  state_latch_n   = state_latch_r;

  if (fsm_r == IDLE) begin
    if (block_valid & ~block_latched_r) begin
      block_latch_n   = block_data;
      block_latched_n = 1'b1;
    end
    if (state_valid & ~state_latched_r) begin
      state_latch_n   = state_data;
      state_latched_n = 1'b1;
    end
  end

  both_latched = block_latched_n & state_latched_n;

  if (both_latched & (fsm_r == IDLE)) begin
    block_latched_n = 1'b0;
    state_latched_n = 1'b0;
  end
end

// ============================================================
// Boundary: output latch
// ============================================================
always_comb begin
  result_valid = (fsm_r == DONE);
end

// ============================================================
// Round constants K[0..63] — FIPS 180-4 §4.2.2
// ============================================================
function automatic [31:0] K(input [5:0] t);
  case (t)
    0:  K = 32'h428a2f98;  1:  K = 32'h71374491;
    2:  K = 32'hb5c0fbcf;  3:  K = 32'he9b5dba5;
    4:  K = 32'h3956c25b;  5:  K = 32'h59f111f1;
    6:  K = 32'h923f82a4;  7:  K = 32'hab1c5ed5;
    8:  K = 32'hd807aa98;  9:  K = 32'h12835b01;
    10: K = 32'h243185be;  11: K = 32'h550c7dc3;
    12: K = 32'h72be5d74;  13: K = 32'h80deb1fe;
    14: K = 32'h9bdc06a7;  15: K = 32'hc19bf174;
    16: K = 32'he49b69c1;  17: K = 32'hefbe4786;
    18: K = 32'h0fc19dc6;  19: K = 32'h240ca1cc;
    20: K = 32'h2de92c6f;  21: K = 32'h4a7484aa;
    22: K = 32'h5cb0a9dc;  23: K = 32'h76f988da;
    24: K = 32'h983e5152;  25: K = 32'ha831c66d;
    26: K = 32'hb00327c8;  27: K = 32'hbf597fc7;
    28: K = 32'hc6e00bf3;  29: K = 32'hd5a79147;
    30: K = 32'h06ca6351;  31: K = 32'h14292967;
    32: K = 32'h27b70a85;  33: K = 32'h2e1b2138;
    34: K = 32'h4d2c6dfc;  35: K = 32'h53380d13;
    36: K = 32'h650a7354;  37: K = 32'h766a0abb;
    38: K = 32'h81c2c92e;  39: K = 32'h92722c85;
    40: K = 32'ha2bfe8a1;  41: K = 32'ha81a664b;
    42: K = 32'hc24b8b70;  43: K = 32'hc76c51a3;
    44: K = 32'hd192e819;  45: K = 32'hd6990624;
    46: K = 32'hf40e3585;  47: K = 32'h106aa070;
    48: K = 32'h19a4c116;  49: K = 32'h1e376c08;
    50: K = 32'h2748774c;  51: K = 32'h34b0bcb5;
    52: K = 32'h391c0cb3;  53: K = 32'h4ed8aa4a;
    54: K = 32'h5b9cca4f;  55: K = 32'h682e6ff3;
    56: K = 32'h748f82ee;  57: K = 32'h78a5636f;
    58: K = 32'h84c87814;  59: K = 32'h8cc70208;
    60: K = 32'h90befffa;  61: K = 32'ha4506ceb;
    62: K = 32'hbef9a3f7;  63: K = 32'hc67178f2;
    default: K = '0;
  endcase
endfunction

// ============================================================
// SHA-256 logical functions — FIPS 180-4 §4.1.2
// ============================================================
function automatic [31:0] Ch(input [31:0] x, y, z);
  Ch = (x & y) ^ (~x & z);
endfunction

function automatic [31:0] Maj(input [31:0] x, y, z);
  Maj = (x & y) ^ (x & z) ^ (y & z);
endfunction

function automatic [31:0] Sigma0(input [31:0] x);
  Sigma0 = {x[1:0], x[31:2]} ^ {x[12:0], x[31:13]} ^ {x[21:0], x[31:22]};
endfunction

function automatic [31:0] Sigma1(input [31:0] x);
  Sigma1 = {x[5:0], x[31:6]} ^ {x[10:0], x[31:11]} ^ {x[24:0], x[31:25]};
endfunction

function automatic [31:0] sigma0(input [31:0] x);
  sigma0 = {x[6:0], x[31:7]} ^ {x[17:0], x[31:18]} ^ (x >> 3);
endfunction

function automatic [31:0] sigma1(input [31:0] x);
  sigma1 = {x[16:0], x[31:17]} ^ {x[18:0], x[31:19]} ^ (x >> 10);
endfunction

// ============================================================
// Internal datapath registers
// ============================================================

// Working variables a..h
logic [31:0] wa_r, wb_r, wc_r, wd_r, we_r, wf_r, wg_r, wh_r;
logic [31:0] wa_n, wb_n, wc_n, wd_n, we_n, wf_n, wg_n, wh_n;

// Message schedule: 16-word shift register (W[t-16]..W[t-1])
logic [31:0] W_r [0:15];
logic [31:0] W_n [0:15];

// Round counter
logic [6:0] round_r, round_n;

// Input state (saved for final addition)
logic [31:0] sa_r, sb_r, sc_r, sd_r, se_r, sf_r, sg_r, sh_r;
logic [31:0] sa_n, sb_n, sc_n, sd_n, se_n, sf_n, sg_n, sh_n;

// Current W[t] value
logic [31:0] Wt;

// Round temporaries (declared as module-level signals, not automatic)
logic [31:0] T1, T2;

// ============================================================
// Internal FSM: plain synchronous, no valid/ready
// ============================================================
always_comb begin
  // Defaults: hold
  fsm_n    = fsm_r;
  wa_n = wa_r; wb_n = wb_r; wc_n = wc_r; wd_n = wd_r;
  we_n = we_r; wf_n = wf_r; wg_n = wg_r; wh_n = wh_r;
  sa_n = sa_r; sb_n = sb_r; sc_n = sc_r; sd_n = sd_r;
  se_n = se_r; sf_n = sf_r; sg_n = sg_r; sh_n = sh_r;
  round_n = round_r;
  for (int i = 0; i < 16; i++) W_n[i] = W_r[i];
  Wt = '0;
  T1 = '0;
  T2 = '0;
  result_data = '0;

  case (fsm_r)
    IDLE: begin
      if (both_latched) begin
        // Load working variables from state input
        // state_latch_n: [255:224]=a, [223:192]=b, ..., [31:0]=h
        wa_n = state_latch_n[255:224];
        wb_n = state_latch_n[223:192];
        wc_n = state_latch_n[191:160];
        wd_n = state_latch_n[159:128];
        we_n = state_latch_n[127:96];
        wf_n = state_latch_n[95:64];
        wg_n = state_latch_n[63:32];
        wh_n = state_latch_n[31:0];

        // Save input state for final addition
        sa_n = state_latch_n[255:224];
        sb_n = state_latch_n[223:192];
        sc_n = state_latch_n[191:160];
        sd_n = state_latch_n[159:128];
        se_n = state_latch_n[127:96];
        sf_n = state_latch_n[95:64];
        sg_n = state_latch_n[63:32];
        sh_n = state_latch_n[31:0];

        // Load message schedule W[0..15] from block
        for (int i = 0; i < 16; i++)
          W_n[i] = block_latch_n[511 - i*32 -: 32];

        round_n = '0;
        fsm_n   = COMPUTE;
      end
    end

    COMPUTE: begin
      // Get W[t]
      if (round_r < 16) begin
        Wt = W_r[round_r[3:0]];
      end else begin
        // Compute W[t] = sigma1(W[t-2]) + W[t-7] + sigma0(W[t-15]) + W[t-16]
        Wt = sigma1(W_r[14]) + W_r[9] + sigma0(W_r[1]) + W_r[0];
      end

      // One round of compression
      T1 = wh_r + Sigma1(we_r) + Ch(we_r, wf_r, wg_r) + K(round_r[5:0]) + Wt;
      T2 = Sigma0(wa_r) + Maj(wa_r, wb_r, wc_r);

      wh_n = wg_r;
      wg_n = wf_r;
      wf_n = we_r;
      we_n = wd_r + T1;
      wd_n = wc_r;
      wc_n = wb_r;
      wb_n = wa_r;
      wa_n = T1 + T2;

      // Shift message schedule for t >= 16
      if (round_r >= 16) begin
        for (int i = 0; i < 15; i++)
          W_n[i] = W_r[i+1];
        W_n[15] = Wt;
      end

      if (round_r == 63)
        fsm_n = DONE;
      else
        round_n = round_r + 1;
    end

    DONE: begin
      // Final addition: H(i) = H(i-1) + working variables
      result_data = {sa_r + wa_r, sb_r + wb_r, sc_r + wc_r, sd_r + wd_r,
                     se_r + we_r, sf_r + wf_r, sg_r + wg_r, sh_r + wh_r};
      if (result_ready)
        fsm_n = IDLE;
    end

    default: fsm_n = IDLE;
  endcase
end

// ============================================================
// Registers
// ============================================================
always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    fsm_r           <= IDLE;
    block_latched_r <= 1'b0;
    state_latched_r <= 1'b0;
    block_latch_r   <= '0;
    state_latch_r   <= '0;
    wa_r <= '0; wb_r <= '0; wc_r <= '0; wd_r <= '0;
    we_r <= '0; wf_r <= '0; wg_r <= '0; wh_r <= '0;
    sa_r <= '0; sb_r <= '0; sc_r <= '0; sd_r <= '0;
    se_r <= '0; sf_r <= '0; sg_r <= '0; sh_r <= '0;
    round_r <= '0;
    for (int i = 0; i < 16; i++) W_r[i] <= '0;
  end else begin
    fsm_r           <= fsm_n;
    block_latched_r <= block_latched_n;
    state_latched_r <= state_latched_n;
    block_latch_r   <= block_latch_n;
    state_latch_r   <= state_latch_n;
    wa_r <= wa_n; wb_r <= wb_n; wc_r <= wc_n; wd_r <= wd_n;
    we_r <= we_n; wf_r <= wf_n; wg_r <= wg_n; wh_r <= wh_n;
    sa_r <= sa_n; sb_r <= sb_n; sc_r <= sc_n; sd_r <= sd_n;
    se_r <= se_n; sf_r <= sf_n; sg_r <= sg_n; sh_r <= sh_n;
    round_r <= round_n;
    for (int i = 0; i < 16; i++) W_r[i] <= W_n[i];
  end
end

endmodule
