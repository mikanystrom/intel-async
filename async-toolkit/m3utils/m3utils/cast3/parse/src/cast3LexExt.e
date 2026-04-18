%source cast3.t cast3.l
%import cast3Tok cast3Lex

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
