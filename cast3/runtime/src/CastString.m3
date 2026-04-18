MODULE CastString;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : TEXT;
  OVERRIDES
    typeName := TN;
    toText   := TT;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "string" END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN "string: \"" & self.val & "\"" END TT;

PROCEDURE Get (self : T) : TEXT =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : TEXT) =
  BEGIN self.val := v END Set;

PROCEDURE New (val : TEXT) : T =
  BEGIN RETURN NEW(T, val := val) END New;

PROCEDURE FromText (t : TEXT) : T =
  BEGIN RETURN New(t) END FromText;

BEGIN
END CastString.
