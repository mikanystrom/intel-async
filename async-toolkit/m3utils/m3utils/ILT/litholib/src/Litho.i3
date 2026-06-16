(* Copyright (c) 2026 Mika Nystrom.  All rights reserved.         *)
(* SPDX-License-Identifier: Apache-2.0                            *)

(* Litho -- Coherent imaging forward model and ILT optimization.

   Implements the simplest useful ILT pipeline:
     1. Coherent forward model via FFT (pupil-filtered convolution)
     2. Sigmoid photoresist model
     3. L2 pixel error cost function
     4. Adjoint-method analytical gradient
     5. Gradient descent iteration

   The mask is real-valued (binary or graytone, no phase shifting
   in this first cut).  The pupil is an ideal circular low-pass
   filter parameterized by NA and lambda. *)

INTERFACE Litho;

IMPORT Grid2D;

TYPE
  Params = RECORD
    n      : CARDINAL;    (* grid dimension, power of 2 *)
    na     : LONGREAL;    (* numerical aperture *)
    lambda : LONGREAL;    (* wavelength in same units as pitch *)
    pitch  : LONGREAL;    (* physical size of one grid cell *)
    steepness : LONGREAL; (* sigmoid steepness parameter a *)
    threshold : LONGREAL; (* resist threshold I_th *)
  END;

  (* The state of an ILT optimization run. *)
  T <: Public;
  Public = OBJECT
  METHODS
    init (READONLY params: Params; target: Grid2D.T): T;
    (* Initialize with physical parameters and a target intensity
       pattern.  target should contain 0.0 or 1.0 real values. *)

    pupil (): Grid2D.T;
    (* Return the pupil transfer function in frequency space. *)

    forward (mask: Grid2D.T): Grid2D.T;
    (* Compute aerial image: IFFT(FFT(mask) * H).
       Returns the complex electric field at the wafer. *)

    aerialIntensity (mask: Grid2D.T): REF ARRAY OF REF ARRAY OF LONGREAL;
    (* |forward(mask)|^2 *)

    resist (intensity: REF ARRAY OF REF ARRAY OF LONGREAL):
            REF ARRAY OF REF ARRAY OF LONGREAL;
    (* Apply sigmoid resist model to aerial intensity. *)

    cost (mask: Grid2D.T): LONGREAL;
    (* Evaluate L2 cost: ||resist(|forward(mask)|^2) - target||^2 *)

    gradient (mask: Grid2D.T): Grid2D.T;
    (* Compute adjoint gradient dJ/dM.  Returns a real-valued grid. *)

    step (mask: Grid2D.T; alpha: LONGREAL): Grid2D.T;
    (* One gradient descent step: M <- M - alpha * dJ/dM.
       Returns the updated mask (clamped to [0,1]). *)

    optimize (mask: Grid2D.T; alpha: LONGREAL; nIter: CARDINAL): Grid2D.T;
    (* Run nIter gradient descent steps; returns final mask. *)
  END;

END Litho.
