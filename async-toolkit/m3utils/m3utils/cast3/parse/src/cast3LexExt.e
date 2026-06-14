%source cast3.t cast3.l
%import cast3Tok cast3Lex
%module {
IMPORT Rd, Text, Thread;
<* FATAL Rd.Failure, Thread.Alerted *>

CONST CHRLPAREN = VAL(40, CHAR);  (* '(' *)
CONST CHRRPAREN = VAL(41, CHAR);  (* ')' *)
CONST CHRSTAR   = VAL(42, CHAR);  (* '*' *)

PROCEDURE SkipNestedComment(rd: Rd.T; startDepth: INTEGER) =
  VAR depth := startDepth; prev, c: CHAR;
  BEGIN
    prev := VAL(32, CHAR);
    TRY
      WHILE depth > 0 DO
        c := Rd.GetChar(rd);
        IF prev = CHRLPAREN AND c = CHRSTAR THEN
          INC(depth); prev := VAL(32, CHAR);
        ELSIF prev = CHRSTAR AND c = CHRRPAREN THEN
          DEC(depth); prev := VAL(32, CHAR);
        ELSE
          prev := c;
        END;
      END;
    EXCEPT
    | Rd.EndOfFile =>
    END;
  END SkipNestedComment;
}

skip {
  VAR txt := self.getText(); len: INTEGER;
  BEGIN
    IF txt # NIL THEN
      len := Text.Length(txt);
      VAR cs := -1; depth := 0; i, lastClose: INTEGER; BEGIN
        FOR k := 0 TO len - 2 DO
          IF Text.GetChar(txt, k) = CHRLPAREN AND Text.GetChar(txt, k+1) = CHRSTAR THEN
            cs := k; EXIT;
          END;
        END;
        IF cs >= 0 THEN
          lastClose := -1;
          FOR j := len - 2 TO cs + 2 BY -1 DO
            IF Text.GetChar(txt, j) = CHRSTAR AND Text.GetChar(txt, j+1) = CHRRPAREN THEN
              lastClose := j; EXIT;
            END;
          END;
          i := cs + 2;
          WHILE i < len - 1 DO
            IF i = lastClose THEN
              INC(i, 2);
            ELSIF Text.GetChar(txt, i) = CHRLPAREN AND i + 1 < len AND Text.GetChar(txt, i+1) = CHRSTAR THEN
              INC(depth); INC(i, 2);
            ELSIF Text.GetChar(txt, i) = CHRSTAR AND i + 1 < len AND Text.GetChar(txt, i+1) = CHRRPAREN THEN
              DEC(depth); INC(i, 2);
            ELSE
              INC(i);
            END;
          END;
          IF depth > 0 THEN
            SkipNestedComment(self.getRd(), depth);
          END;
        END;
      END;
    END;
    RETURN NIL;
  END;
}

T_IDENT: { val : TEXT }
T_IDENT { RETURN NEW(T_IDENT, val := $) }

T_INTEGER: { val : TEXT }
T_INTEGER { RETURN NEW(T_INTEGER, val := $) }

T_HEX_LIT: { val : TEXT }
T_HEX_LIT { RETURN NEW(T_HEX_LIT, val := $) }

T_BIN_LIT: { val : TEXT }
T_BIN_LIT { RETURN NEW(T_BIN_LIT, val := $) }

T_OCT_LIT: { val : TEXT }
T_OCT_LIT { RETURN NEW(T_OCT_LIT, val := $) }

T_STRING_LIT: { val : TEXT }
T_STRING_LIT { RETURN NEW(T_STRING_LIT, val := $) }

T_BASED_LIT: { val : TEXT }
T_BASED_LIT { RETURN NEW(T_BASED_LIT, val := $) }
