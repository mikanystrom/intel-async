MODULE CastNil;
IMPORT CastType;

REVEAL
  T = CastType.T BRANDED Brand OBJECT
  OVERRIDES
    typeName := TN;
    toText   := TT;
  END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "nil" END TN;

PROCEDURE TT (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "nil" END TT;

PROCEDURE New () : T =
  BEGIN RETURN NEW(T) END New;

BEGIN
END CastNil.
