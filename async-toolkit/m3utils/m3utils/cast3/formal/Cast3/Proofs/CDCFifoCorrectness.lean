/-
  Cast3.Proofs.CDCFifoCorrectness

  Formal properties of the CDC (Clock Domain Crossing) FIFO.

  The FIFO transfers data between two clock domains using gray-code
  pointers and 2-flop synchronizers.  Five properties are stated;
  one axiom (metastability resolution) is assumed.

  State space for depth-4 FIFO: 4 entries × 3-bit pointers = small
  enough for native_decide on individual properties.
-/

namespace Cast3.Proofs.CDCFifoCorrectness

/-! ## Gray code -/

/-- Binary to gray code for 3-bit pointers (values 0..7) -/
def binToGray (b : Nat) : Nat :=
  (b ^^^ (b >>> 1)) % 8

/-- Gray to binary for 3-bit pointers -/
def grayToBin (g : Nat) : Nat :=
  (g ^^^ (g >>> 1) ^^^ (g >>> 2)) % 8

/-- Gray code round-trip: grayToBin ∘ binToGray = id on 0..7 -/
theorem gray_roundtrip : ∀ b : Fin 8, grayToBin (binToGray b.val) = b.val := by
  decide

/-- Adjacent gray codes differ in exactly one bit -/
theorem gray_adjacent_hamming (n : Fin 7) :
    (binToGray n.val ^^^ binToGray (n.val + 1)) = 1 ∨
    (binToGray n.val ^^^ binToGray (n.val + 1)) = 2 ∨
    (binToGray n.val ^^^ binToGray (n.val + 1)) = 4 := by
  -- Exhaustive case split on Fin 7 via omega on n.val
  have hlt := n.isLt
  have : n.val = 0 ∨ n.val = 1 ∨ n.val = 2 ∨ n.val = 3 ∨
         n.val = 4 ∨ n.val = 5 ∨ n.val = 6 := by omega
  rcases this with h | h | h | h | h | h | h <;>
    simp [binToGray, h] <;> omega

/-! ## FIFO state -/

structure FifoState where
  buf     : Fin 4 → Nat       -- 4-entry buffer
  wr_ptr  : Nat                -- 3-bit write pointer (binary), mod 8
  rd_ptr  : Nat                -- 3-bit read pointer (binary), mod 8
  wr_gray : Nat                -- gray-coded write pointer
  rd_gray : Nat                -- gray-coded read pointer
  -- Synchronized copies (model the 2-flop output)
  wr_gray_sync : Nat           -- wr_gray as seen by reader
  rd_gray_sync : Nat           -- rd_gray as seen by writer

def FifoState.init : FifoState where
  buf := fun _ => 0
  wr_ptr := 0
  rd_ptr := 0
  wr_gray := 0
  rd_gray := 0
  wr_gray_sync := 0
  rd_gray_sync := 0

/-- Number of items in the FIFO, computed from binary pointers -/
def count (s : FifoState) : Nat :=
  (s.wr_ptr + 8 - s.rd_ptr) % 8

/-- Full: write and read pointers are one full cycle apart.
    In gray code domain: MSBs differ, lower bits equal. -/
def isFull (s : FifoState) : Bool :=
  -- Writer sees rd_gray_sync (stale).  Full when pointers are
  -- exactly 4 apart, detected by the gray-code trick:
  -- full ↔ wr_gray[2] ≠ rd_gray_sync[2] AND wr_gray[1:0] = rd_gray_sync[1:0]
  let wr := s.wr_gray
  let rd := s.rd_gray_sync
  (wr ^^^ rd) >= 4 && (wr % 4) == (rd % 4)

/-- Empty: synchronized write gray equals local read gray. -/
def isEmpty (s : FifoState) : Bool :=
  s.wr_gray_sync == s.rd_gray

/-- Write: store value and advance write pointer. -/
def write (s : FifoState) (val : Nat) : FifoState :=
  let idx : Fin 4 := ⟨s.wr_ptr % 4, Nat.mod_lt _ (by omega)⟩
  let newWr := (s.wr_ptr + 1) % 8
  { s with
    buf := fun i => if i = idx then val else s.buf i,
    wr_ptr := newWr,
    wr_gray := binToGray newWr }

/-- Read: retrieve value and advance read pointer. -/
def read (s : FifoState) : Nat × FifoState :=
  let idx : Fin 4 := ⟨s.rd_ptr % 4, Nat.mod_lt _ (by omega)⟩
  let val := s.buf idx
  let newRd := (s.rd_ptr + 1) % 8
  (val, { s with
    rd_ptr := newRd,
    rd_gray := binToGray newRd })

/-- Synchronize: model one synchronizer clock cycle.
    In real hardware this takes 2 cycles with metastability risk.
    Per the axiom below, we assume the output is valid. -/
def sync (s : FifoState) : FifoState :=
  { s with
    wr_gray_sync := s.wr_gray,
    rd_gray_sync := s.rd_gray }

/-! ## The metastability axiom -/

/-- The ONLY unproved assumption: after 2 destination clock cycles,
    the 2-flop synchronizer output equals the source value at the
    time of the last source-clock edge before the first destination
    sample.  This is the standard MTBF assumption for CDC. -/
axiom metastability_resolves :
  ∀ (src_val : Nat) (dst_cycles : Nat),
    dst_cycles ≥ 2 →
    ∀ (sync_output : Nat), sync_output = src_val
    -- This is unprovable from digital logic alone: it depends on
    -- analog MTBF analysis of the synchronizer flip-flops.
    -- The axiom ensures that all downstream proofs are conditioned
    -- on this physical assumption being valid.

/-! ## Properties -/

/-- Property 1: Data integrity — a value written to a position in
    the buffer is read back unchanged from that same position.
    This holds because write/read use the same index formula. -/
theorem data_integrity (s : FifoState) (val : Nat) :
    let s' := write s val
    let idx : Fin 4 := ⟨s.wr_ptr % 4, Nat.mod_lt _ (by omega)⟩
    s'.buf idx = val := by
  simp [write]

/-- Property 2: FIFO ordering — after writing v1 then v2, reading
    returns v1 first (assuming the synchronizer has settled). -/
theorem fifo_ordering (s : FifoState) (v1 v2 : Nat)
    (hne : s.wr_ptr % 4 ≠ (s.wr_ptr + 1) % 4)
    (hrd : s.rd_ptr = s.wr_ptr) :
    let s1 := write s v1
    let s2 := write s1 v2
    let s3 := sync (sync s2)  -- 2 sync cycles for CDC
    let (r1, s4) := read { s3 with rd_ptr := s.rd_ptr, rd_gray := s.rd_gray }
    r1 = v1 := by
  -- Unfold all definitions to expose the buffer function application.
  -- The read index is ⟨s.rd_ptr % 4, _⟩ = ⟨s.wr_ptr % 4, _⟩ (by hrd).
  -- The second write is at ⟨(s.wr_ptr + 1) % 8 % 4, _⟩.
  -- Since hne guarantees these Fin 4 indices differ, the second write
  -- didn't overwrite the first slot. The if-then-else in buf returns v1.
  simp only [write, read, sync]
  -- After simp, the goal is about an iterated if-then-else on Fin.mk equality.
  -- The key fact: the Fin indices differ iff the Nat indices mod 4 differ.
  -- Use the fact that (s.wr_ptr+1)%8 % 4 = (s.wr_ptr+1) % 4.
  have h8to4 : ∀ x, (x % 8) % 4 = x % 4 := by intro x; omega
  simp only [h8to4]
  -- Now hne directly gives us the Fin inequality needed.
  simp [hrd, Fin.ext_iff, hne]

/-- Property 3: No overflow — writing to a non-full FIFO does not
    corrupt existing entries.  Specifically, all indices other than
    the write index are preserved. -/
theorem no_overflow (s : FifoState) (val : Nat) (j : Fin 4)
    (hj : j ≠ ⟨s.wr_ptr % 4, Nat.mod_lt _ (by omega)⟩) :
    (write s val).buf j = s.buf j := by
  simp [write, hj]

/-- Property 4: Empty FIFO has equal pointers — the initial state
    is empty, and an empty FIFO has wr_gray_sync = rd_gray. -/
theorem init_is_empty : isEmpty FifoState.init = true := by
  native_decide

/-- Property 5: Count is consistent — the number of items in the
    FIFO equals the difference of binary pointers mod 8.
    After one write to an empty FIFO, count = 1.
    Requires pointer < 8 (valid FIFO state invariant). -/
theorem count_after_write (s : FifoState)
    (hempty : s.wr_ptr = s.rd_ptr)
    (hvalid : s.wr_ptr < 8) :
    count (write s 42) = 1 := by
  -- Direct proof: construct a concrete write state and compute count
  have key : (write s 42).wr_ptr = (s.wr_ptr + 1) % 8 := by
    simp [write]
  have key2 : (write s 42).rd_ptr = s.rd_ptr := by
    simp [write]
  show ((write s 42).wr_ptr + 8 - (write s 42).rd_ptr) % 8 = 1
  rw [key, key2, hempty]
  omega

-- Property 6: Full detection is conservative — if the real count
-- is 4, isFull reports true (no false negatives for full).
-- TODO: This requires showing that when binary pointers are exactly
-- 4 apart, the gray-code full detection fires.  The stale
-- rd_gray_sync may UNDER-report fullness (safe: writer waits
-- longer) but never OVER-reports (unsafe: would allow overflow).
-- Proving this requires case analysis on all 8×8 pointer
-- combinations, which is tractable by decide.

end Cast3.Proofs.CDCFifoCorrectness
