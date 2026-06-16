(* Copyright (c) 2026 Mika Nystrom.  All rights reserved.         *)
(* SPDX-License-Identifier: Apache-2.0                            *)

MODULE Grid2D;

IMPORT LongRealComplex AS C;
IMPORT FFT;

REVEAL
  T = Public BRANDED "Grid2D" OBJECT
    n   : CARDINAL := 0;
    data: REF ARRAY OF C.T := NIL;
    (* Row-major: element (i,j) is at data[i*n + j]. *)
  OVERRIDES
    init         := Init;
    size         := Size;
    get          := Get;
    set          := Set;
    getReal      := GetReal;
    setReal      := SetReal;
    copy         := Copy;
    clear        := Clear;
    fftForward   := FFTForward;
    fftInverse   := FFTInverse;
    mulPointwise := MulPointwise;
    intensity    := Intensity;
  END;

PROCEDURE Init (self: T; n: CARDINAL): T =
  BEGIN
    self.n := n;
    self.data := NEW(REF ARRAY OF C.T, n * n);
    FOR k := 0 TO n * n - 1 DO
      self.data[k] := C.Zero;
    END;
    RETURN self;
  END Init;

PROCEDURE Size (self: T): CARDINAL =
  BEGIN
    RETURN self.n;
  END Size;

PROCEDURE Get (self: T; i, j: CARDINAL): C.T =
  BEGIN
    RETURN self.data[i * self.n + j];
  END Get;

PROCEDURE Set (self: T; i, j: CARDINAL; READONLY val: C.T) =
  BEGIN
    self.data[i * self.n + j] := val;
  END Set;

PROCEDURE GetReal (self: T; i, j: CARDINAL): LONGREAL =
  BEGIN
    RETURN self.data[i * self.n + j].re;
  END GetReal;

PROCEDURE SetReal (self: T; i, j: CARDINAL; val: LONGREAL) =
  BEGIN
    self.data[i * self.n + j] := C.T{re := val, im := 0.0D0};
  END SetReal;

PROCEDURE Copy (self: T): T =
  VAR
    result := NEW(T);
    nn     := self.n * self.n;
  BEGIN
    result.n := self.n;
    result.data := NEW(REF ARRAY OF C.T, nn);
    FOR k := 0 TO nn - 1 DO
      result.data[k] := self.data[k];
    END;
    RETURN result;
  END Copy;

PROCEDURE Clear (self: T) =
  BEGIN
    FOR k := 0 TO self.n * self.n - 1 DO
      self.data[k] := C.Zero;
    END;
  END Clear;

(* 2D FFT: transform rows, then columns. *)

PROCEDURE FFTForward (self: T) =
  VAR
    fftObj := NEW(FFT.T);
    row    := NEW(FFT.FFTArr, self.n);
    col    := NEW(FFT.FFTArr, self.n);
    n      := self.n;
  BEGIN
    (* Forward FFT on each row *)
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        row[j] := self.data[i * n + j];
      END;
      fftObj.forward(row);
      FOR j := 0 TO n - 1 DO
        self.data[i * n + j] := row[j];
      END;
    END;
    (* Forward FFT on each column *)
    FOR j := 0 TO n - 1 DO
      FOR i := 0 TO n - 1 DO
        col[i] := self.data[i * n + j];
      END;
      fftObj.forward(col);
      FOR i := 0 TO n - 1 DO
        self.data[i * n + j] := col[i];
      END;
    END;
  END FFTForward;

PROCEDURE FFTInverse (self: T) =
  VAR
    fftObj := NEW(FFT.T);
    row    := NEW(FFT.FFTArr, self.n);
    col    := NEW(FFT.FFTArr, self.n);
    n      := self.n;
  BEGIN
    (* Inverse FFT on each column *)
    FOR j := 0 TO n - 1 DO
      FOR i := 0 TO n - 1 DO
        col[i] := self.data[i * n + j];
      END;
      fftObj.inverse(col);
      FOR i := 0 TO n - 1 DO
        self.data[i * n + j] := col[i];
      END;
    END;
    (* Inverse FFT on each row *)
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        row[j] := self.data[i * n + j];
      END;
      fftObj.inverse(row);
      FOR j := 0 TO n - 1 DO
        self.data[i * n + j] := row[j];
      END;
    END;
  END FFTInverse;

PROCEDURE MulPointwise (self: T; other: T) =
  BEGIN
    <* ASSERT self.n = other.n *>
    FOR k := 0 TO self.n * self.n - 1 DO
      self.data[k] := C.Mul(self.data[k], other.data[k]);
    END;
  END MulPointwise;

PROCEDURE Intensity (self: T): REF ARRAY OF REF ARRAY OF LONGREAL =
  VAR
    n      := self.n;
    result := NEW(REF ARRAY OF REF ARRAY OF LONGREAL, n);
    c      : C.T;
  BEGIN
    FOR i := 0 TO n - 1 DO
      result[i] := NEW(REF ARRAY OF LONGREAL, n);
      FOR j := 0 TO n - 1 DO
        c := self.data[i * n + j];
        result[i][j] := c.re * c.re + c.im * c.im;
      END;
    END;
    RETURN result;
  END Intensity;

BEGIN
END Grid2D.
