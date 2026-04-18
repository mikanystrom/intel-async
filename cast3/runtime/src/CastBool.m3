MODULE CastBool;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : BOOLEAN;
  OVERRIDES
    typeName := TN;
    toText   := TT;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "bool" END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    IF self.val THEN RETURN "bool: true"
    ELSE RETURN "bool: false" END
  END TT;

PROCEDURE Get (self : T) : BOOLEAN =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : BOOLEAN) =
  BEGIN self.val := v END Set;

PROCEDURE New (val : BOOLEAN) : T =
  BEGIN RETURN NEW(T, val := val) END New;

PROCEDURE FromBool (b : BOOLEAN) : T =
  BEGIN RETURN New(b) END FromBool;

PROCEDURE IsTrue (b : T) : BOOLEAN =
  BEGIN RETURN b.val END IsTrue;

BEGIN
END CastBool.
