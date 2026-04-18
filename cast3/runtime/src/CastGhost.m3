MODULE CastGhost;
IMPORT CastType, Process, Fmt;

(* ===== Seq ===== *)

REVEAL
  Seq = PublicSeq BRANDED "CastGhostSeq" OBJECT
    elts : REF ARRAY OF CastType.T;
    cnt  : CARDINAL;
  OVERRIDES
    typeName := SeqTN;
    toText   := SeqTT;
    len      := SeqLen;
    nth      := SeqNth;
    append   := SeqAppend;
  END;

PROCEDURE SeqTN (<*UNUSED*> self : Seq) : TEXT =
  BEGIN RETURN "ghost seq" END SeqTN;

PROCEDURE SeqTT (self : Seq) : TEXT =
  VAR s := "seq[";
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF i > 0 THEN s := s & ", " END;
      IF self.elts[i] = NIL THEN s := s & "NIL"
      ELSE s := s & self.elts[i].toText() END
    END;
    RETURN s & "]"
  END SeqTT;

PROCEDURE SeqLen (self : Seq) : CARDINAL =
  BEGIN RETURN self.cnt END SeqLen;

PROCEDURE SeqNth (self : Seq; i : CARDINAL) : CastType.T =
  BEGIN
    IF i >= self.cnt THEN
      Process.Crash("CastGhost.Seq.nth: index " & Fmt.Int(i) &
                    " out of range")
    END;
    RETURN self.elts[i]
  END SeqNth;

PROCEDURE SeqAppend (self : Seq; val : CastType.T) =
  BEGIN
    IF self.cnt >= NUMBER(self.elts^) THEN
      VAR newCap := MAX(NUMBER(self.elts^) * 2, 8);
          newArr := NEW(REF ARRAY OF CastType.T, newCap);
      BEGIN
        FOR i := 0 TO self.cnt - 1 DO newArr[i] := self.elts[i] END;
        self.elts := newArr
      END
    END;
    self.elts[self.cnt] := val;
    INC(self.cnt)
  END SeqAppend;

PROCEDURE NewSeq () : Seq =
  BEGIN
    RETURN NEW(Seq, elts := NEW(REF ARRAY OF CastType.T, 8), cnt := 0)
  END NewSeq;

(* ===== Set ===== *)

REVEAL
  Set = PublicSet BRANDED "CastGhostSet" OBJECT
    elts : REF ARRAY OF CastType.T;
    cnt  : CARDINAL;
  OVERRIDES
    typeName := SetTN;
    toText   := SetTT;
    card     := SetCard;
    contains := SetContains;
    insert   := SetInsert;
    remove   := SetRemove;
  END;

PROCEDURE SetTN (<*UNUSED*> self : Set) : TEXT =
  BEGIN RETURN "ghost set" END SetTN;

PROCEDURE SetTT (self : Set) : TEXT =
  VAR s := "set{";
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF i > 0 THEN s := s & ", " END;
      IF self.elts[i] = NIL THEN s := s & "NIL"
      ELSE s := s & self.elts[i].toText() END
    END;
    RETURN s & "}"
  END SetTT;

PROCEDURE SetCard (self : Set) : CARDINAL =
  BEGIN RETURN self.cnt END SetCard;

PROCEDURE SetContains (self : Set; val : CastType.T) : BOOLEAN =
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF self.elts[i] = val THEN RETURN TRUE END
    END;
    RETURN FALSE
  END SetContains;

PROCEDURE SetInsert (self : Set; val : CastType.T) =
  BEGIN
    IF SetContains(self, val) THEN RETURN END;
    IF self.cnt >= NUMBER(self.elts^) THEN
      VAR newCap := MAX(NUMBER(self.elts^) * 2, 8);
          newArr := NEW(REF ARRAY OF CastType.T, newCap);
      BEGIN
        FOR i := 0 TO self.cnt - 1 DO newArr[i] := self.elts[i] END;
        self.elts := newArr
      END
    END;
    self.elts[self.cnt] := val;
    INC(self.cnt)
  END SetInsert;

PROCEDURE SetRemove (self : Set; val : CastType.T) =
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF self.elts[i] = val THEN
        self.elts[i] := self.elts[self.cnt - 1];
        DEC(self.cnt);
        RETURN
      END
    END
  END SetRemove;

PROCEDURE NewSet () : Set =
  BEGIN
    RETURN NEW(Set, elts := NEW(REF ARRAY OF CastType.T, 8), cnt := 0)
  END NewSet;

(* ===== Map ===== *)

TYPE
  MapEntry = RECORD
    key, val : CastType.T;
  END;

REVEAL
  Map = PublicMap BRANDED "CastGhostMap" OBJECT
    entries : REF ARRAY OF MapEntry;
    cnt     : CARDINAL;
  OVERRIDES
    typeName := MapTN;
    toText   := MapTT;
    has      := MapHas;
    get      := MapGet;
    put      := MapPut;
  END;

PROCEDURE MapTN (<*UNUSED*> self : Map) : TEXT =
  BEGIN RETURN "ghost map" END MapTN;

PROCEDURE MapTT (self : Map) : TEXT =
  VAR s := "map{";
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF i > 0 THEN s := s & ", " END;
      s := s & self.entries[i].key.toText() & " => " &
           self.entries[i].val.toText()
    END;
    RETURN s & "}"
  END MapTT;

PROCEDURE MapFind (self : Map; key : CastType.T) : INTEGER =
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF self.entries[i].key = key THEN RETURN i END
    END;
    RETURN -1
  END MapFind;

PROCEDURE MapHas (self : Map; key : CastType.T) : BOOLEAN =
  BEGIN RETURN MapFind(self, key) >= 0 END MapHas;

PROCEDURE MapGet (self : Map; key : CastType.T) : CastType.T =
  VAR i := MapFind(self, key);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastGhost.Map.get: key not found")
    END;
    RETURN self.entries[i].val
  END MapGet;

PROCEDURE MapPut (self : Map; key : CastType.T; val : CastType.T) =
  VAR i := MapFind(self, key);
  BEGIN
    IF i >= 0 THEN
      self.entries[i].val := val;
      RETURN
    END;
    IF self.cnt >= NUMBER(self.entries^) THEN
      VAR newCap := MAX(NUMBER(self.entries^) * 2, 8);
          newArr := NEW(REF ARRAY OF MapEntry, newCap);
      BEGIN
        FOR j := 0 TO self.cnt - 1 DO newArr[j] := self.entries[j] END;
        self.entries := newArr
      END
    END;
    self.entries[self.cnt] := MapEntry{key, val};
    INC(self.cnt)
  END MapPut;

PROCEDURE NewMap () : Map =
  BEGIN
    RETURN NEW(Map, entries := NEW(REF ARRAY OF MapEntry, 8), cnt := 0)
  END NewMap;

(* ===== Option ===== *)

REVEAL
  Option = PublicOption BRANDED "CastGhostOption" OBJECT
    val    : CastType.T;
    isSomeVal : BOOLEAN;
  OVERRIDES
    typeName := OptTN;
    toText   := OptTT;
    isSome   := OptIsSome;
    isNone   := OptIsNone;
    unwrap   := OptUnwrap;
  END;

PROCEDURE OptTN (<*UNUSED*> self : Option) : TEXT =
  BEGIN RETURN "ghost option" END OptTN;

PROCEDURE OptTT (self : Option) : TEXT =
  BEGIN
    IF self.isSomeVal THEN
      RETURN "some(" & self.val.toText() & ")"
    ELSE
      RETURN "none"
    END
  END OptTT;

PROCEDURE OptIsSome (self : Option) : BOOLEAN =
  BEGIN RETURN self.isSomeVal END OptIsSome;

PROCEDURE OptIsNone (self : Option) : BOOLEAN =
  BEGIN RETURN NOT self.isSomeVal END OptIsNone;

PROCEDURE OptUnwrap (self : Option) : CastType.T =
  BEGIN
    IF NOT self.isSomeVal THEN
      Process.Crash("CastGhost.Option.unwrap: is None")
    END;
    RETURN self.val
  END OptUnwrap;

PROCEDURE Some (val : CastType.T) : Option =
  BEGIN
    RETURN NEW(Option, val := val, isSomeVal := TRUE)
  END Some;

PROCEDURE None () : Option =
  BEGIN
    RETURN NEW(Option, val := NIL, isSomeVal := FALSE)
  END None;

BEGIN
END CastGhost.
