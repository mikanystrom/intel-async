MODULE CastInt;
IMPORT Mpz, Process;
IMPORT CastType;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : Mpz.T;
  OVERRIDES
    typeName := TN;
    toText   := TT;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    IF self.lo = NIL AND self.hi = NIL THEN
      RETURN "int"
    ELSE
      RETURN "int[" & Mpz.FormatDecimal(self.lo) & ".." &
             Mpz.FormatDecimal(self.hi) & "]"
    END
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    RETURN self.typeName() & ": " & Mpz.FormatDecimal(self.val)
  END TT;

PROCEDURE Get (self : T) : Mpz.T =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    IF self.lo # NIL THEN
      IF Mpz.cmp(v, self.lo) < 0 THEN
        Process.Crash("CastInt.set: value below lo bound")
      END
    END;
    IF self.hi # NIL THEN
      IF Mpz.cmp(v, self.hi) > 0 THEN
        Process.Crash("CastInt.set: value above hi bound")
      END
    END;
    Mpz.set(self.val, v)
  END Set;

PROCEDURE New (lo, hi, val : Mpz.T) : T =
  VAR r := NEW(T, lo := lo, hi := hi, val := Mpz.New());
  BEGIN
    IF lo # NIL AND Mpz.cmp(val, lo) < 0 THEN
      Process.Crash("CastInt.New: initial value below lo")
    END;
    IF hi # NIL AND Mpz.cmp(val, hi) > 0 THEN
      Process.Crash("CastInt.New: initial value above hi")
    END;
    Mpz.set(r.val, val);
    RETURN r
  END New;

PROCEDURE NewWidth (width : CARDINAL; val : Mpz.T) : T =
  VAR lo := Mpz.New(); hi := Mpz.New(); one := Mpz.NewInt(1);
  BEGIN
    (* lo = -2^(W-1), hi = 2^(W-1)-1 *)
    IF width = 0 THEN
      Mpz.set_si(lo, 0);
      Mpz.set_si(hi, 0)
    ELSE
      Mpz.mul_2exp(lo, one, width - 1);
      Mpz.neg(lo, lo);
      Mpz.mul_2exp(hi, one, width - 1);
      Mpz.sub(hi, hi, one)
    END;
    RETURN New(lo, hi, val)
  END NewWidth;

PROCEDURE ToInteger (n : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(n.val) = 0 THEN
      Process.Crash("CastInt.ToInteger: value doesn't fit in INTEGER")
    END;
    RETURN Mpz.get_si(n.val)
  END ToInteger;

BEGIN
  EVAL CastType.TypeName(NIL)
END CastInt.
