(* Copyright (c) 2026 Mika Nystrom.  All rights reserved.         *)
(* SPDX-License-Identifier: Apache-2.0                            *)

MODULE Litho;

IMPORT Grid2D, Math;
IMPORT LongRealComplex AS C;

REVEAL
  T = Public BRANDED "Litho" OBJECT
    params : Params;
    target : REF ARRAY OF REF ARRAY OF LONGREAL;
    pupilG : Grid2D.T;       (* cached pupil in frequency space *)
    n      : CARDINAL;
  OVERRIDES
    init           := Init;
    pupil          := Pupil;
    forward        := Forward;
    aerialIntensity := AerialIntensity;
    resist         := Resist;
    cost           := Cost;
    gradient       := Gradient;
    step           := Step;
    optimize       := Optimize;
  END;

(* Build the ideal circular pupil transfer function.
   In frequency space, pixel (i,j) corresponds to spatial frequency
   (fx, fy) where fx = (i - n/2) / (n * pitch), centered via
   fftshift convention.  The pupil passes frequencies where
   sqrt(fx^2 + fy^2) <= NA / lambda. *)

PROCEDURE BuildPupil (READONLY p: Params): Grid2D.T =
  VAR
    g      := NEW(Grid2D.T).init(p.n);
    n      := p.n;
    half   := n DIV 2;
    cutoff := p.na / p.lambda;
    scale  := 1.0D0 / (FLOAT(n, LONGREAL) * p.pitch);
    fi, fj : LONGREAL;
    ii, jj : INTEGER;
  BEGIN
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        (* Map to centered frequency indices *)
        ii := i; IF ii >= half THEN ii := ii - n; END;
        jj := j; IF jj >= half THEN jj := jj - n; END;
        fi := FLOAT(ii, LONGREAL) * scale;
        fj := FLOAT(jj, LONGREAL) * scale;
        IF Math.sqrt(fi * fi + fj * fj) <= cutoff THEN
          g.setReal(i, j, 1.0D0);
        ELSE
          g.setReal(i, j, 0.0D0);
        END;
      END;
    END;
    RETURN g;
  END BuildPupil;

(* Extract target as a 2D LONGREAL array. *)

PROCEDURE ExtractTarget (target: Grid2D.T): REF ARRAY OF REF ARRAY OF LONGREAL =
  VAR
    n      := target.size();
    result := NEW(REF ARRAY OF REF ARRAY OF LONGREAL, n);
  BEGIN
    FOR i := 0 TO n - 1 DO
      result[i] := NEW(REF ARRAY OF LONGREAL, n);
      FOR j := 0 TO n - 1 DO
        result[i][j] := target.getReal(i, j);
      END;
    END;
    RETURN result;
  END ExtractTarget;

PROCEDURE Init (self: T; READONLY params: Params; target: Grid2D.T): T =
  BEGIN
    self.params := params;
    self.n := params.n;
    self.target := ExtractTarget(target);
    self.pupilG := BuildPupil(params);
    RETURN self;
  END Init;

PROCEDURE Pupil (self: T): Grid2D.T =
  BEGIN
    RETURN self.pupilG;
  END Pupil;

(* Coherent forward model: E = IFFT(FFT(M) .* H) *)

PROCEDURE Forward (self: T; mask: Grid2D.T): Grid2D.T =
  VAR
    spec := mask.copy();
  BEGIN
    spec.fftForward();
    spec.mulPointwise(self.pupilG);
    spec.fftInverse();
    RETURN spec;
  END Forward;

PROCEDURE AerialIntensity (self: T; mask: Grid2D.T):
    REF ARRAY OF REF ARRAY OF LONGREAL =
  VAR
    field := self.forward(mask);
  BEGIN
    RETURN field.intensity();
  END AerialIntensity;

(* Sigmoid resist model: sigma(a * (I - I_th)) *)

PROCEDURE Resist (self: T; intensity: REF ARRAY OF REF ARRAY OF LONGREAL):
    REF ARRAY OF REF ARRAY OF LONGREAL =
  VAR
    n      := self.n;
    a      := self.params.steepness;
    ith    := self.params.threshold;
    result := NEW(REF ARRAY OF REF ARRAY OF LONGREAL, n);
    arg    : LONGREAL;
  BEGIN
    FOR i := 0 TO n - 1 DO
      result[i] := NEW(REF ARRAY OF LONGREAL, n);
      FOR j := 0 TO n - 1 DO
        arg := -a * (intensity[i][j] - ith);
        IF arg > 500.0D0 THEN
          result[i][j] := 0.0D0;
        ELSIF arg < -500.0D0 THEN
          result[i][j] := 1.0D0;
        ELSE
          result[i][j] := 1.0D0 / (1.0D0 + Math.exp(arg));
        END;
      END;
    END;
    RETURN result;
  END Resist;

(* L2 cost: sum over pixels of (resist - target)^2 *)

PROCEDURE Cost (self: T; mask: Grid2D.T): LONGREAL =
  VAR
    ai    := self.aerialIntensity(mask);
    ri    := self.resist(ai);
    n     := self.n;
    total := 0.0D0;
    diff  : LONGREAL;
  BEGIN
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        diff := ri[i][j] - self.target[i][j];
        total := total + diff * diff;
      END;
    END;
    RETURN total;
  END Cost;

(* Adjoint gradient for coherent imaging (single kernel, k=1):
   dJ/dM = 2 * Re{ conj(h) ** [ (Ir - It) * a*Ir*(1-Ir) * (M*h) ] }
   where ** is correlation (= convolution with conjugated kernel)
   and h is the PSF (pupil in frequency domain).

   In frequency domain:
   dJ/dM = 2 * IFFT( conj(H) .* FFT( residual .* field ) )   (real part) *)

PROCEDURE Gradient (self: T; mask: Grid2D.T): Grid2D.T =
  VAR
    n      := self.n;
    a      := self.params.steepness;
    field  := self.forward(mask);    (* complex E at wafer *)
    ai     := field.intensity();     (* |E|^2 *)
    ri     := self.resist(ai);       (* sigmoid output *)
    weight : Grid2D.T;
    spec   : Grid2D.T;
    grad   : Grid2D.T;
    diff, dSig, w : LONGREAL;
    c      : C.T;
  BEGIN
    (* Build the weighted residual: (Ir - It) * a*Ir*(1-Ir) *)
    weight := NEW(Grid2D.T).init(n);
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        diff := ri[i][j] - self.target[i][j];
        dSig := a * ri[i][j] * (1.0D0 - ri[i][j]);
        w := 2.0D0 * diff * dSig;
        (* Multiply weight by the complex field E(x,y) *)
        c := field.get(i, j);
        weight.set(i, j, C.Scale(c, w));
      END;
    END;

    (* Transform to frequency domain, multiply by conj(H), transform back *)
    spec := weight;
    spec.fftForward();

    (* Multiply by conjugate of pupil *)
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        c := C.Mul(spec.get(i, j), C.Conj(self.pupilG.get(i, j)));
        spec.set(i, j, c);
      END;
    END;

    spec.fftInverse();

    (* Extract real part as the gradient *)
    grad := NEW(Grid2D.T).init(n);
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        grad.setReal(i, j, spec.get(i, j).re);
      END;
    END;

    RETURN grad;
  END Gradient;

(* Gradient descent step with clamping to [0, 1]. *)

PROCEDURE Step (self: T; mask: Grid2D.T; alpha: LONGREAL): Grid2D.T =
  VAR
    grad   := self.gradient(mask);
    n      := self.n;
    result := NEW(Grid2D.T).init(n);
    val    : LONGREAL;
  BEGIN
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        val := mask.getReal(i, j) - alpha * grad.getReal(i, j);
        IF val < 0.0D0 THEN val := 0.0D0; END;
        IF val > 1.0D0 THEN val := 1.0D0; END;
        result.setReal(i, j, val);
      END;
    END;
    RETURN result;
  END Step;

PROCEDURE Optimize (self: T; mask: Grid2D.T; alpha: LONGREAL;
                    nIter: CARDINAL): Grid2D.T =
  VAR m := mask;
  BEGIN
    FOR iter := 1 TO nIter DO
      m := self.step(m, alpha);
    END;
    RETURN m;
  END Optimize;

BEGIN
END Litho.
