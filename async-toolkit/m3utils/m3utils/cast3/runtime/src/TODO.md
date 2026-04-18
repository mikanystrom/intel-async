# Cast* Runtime TODO

1. Rename CastType → CastObject throughout
2. Add CastOrdinal.T as intermediate type between CastObject
   and CastNat/CastInt/CastEnum — anything that can index
   an array
3. CastArray: all operations use CastOrdinal.T
   - lo() : CastOrdinal.T
   - hi() : CastOrdinal.T
   - length() : CARDINAL
   - get(idx : CastOrdinal.T) : CastObject.T
   - set(idx : CastOrdinal.T; val : CastObject.T)
   - Internally: normalize index by subtracting lo to get
     zero-based CARDINAL offset (handles indices > 2^63)
4. No type descriptors — Cast* is runtime values only.
   Type information lives in the elaborator and CAST-3 source.
5. Use Atom.T for all name lookups (done for CastEnum, CastRecord)
6. Type hierarchy:
   CastObject
     CastOrdinal — compare, succ, pred, ord, val, toInteger
       CastEnum
       CastNumeric — arithmetic, bitwise, intValue()
         CastInt — unbounded or ranged signed
           CastNat — unbounded or ranged, lo >= 0
         CastBits — truncating unsigned
         CastSbits — truncating signed
     CastBool, CastString, CastRecord, CastArray, CastSet,
     CastNil, CastSeq, CastMap, CastOption
7. All CastNumeric operations return unbounded CastInt (as T)
8. All CastNumeric have intValue() returning unbounded value
9. CastNumeric.intValue() return type: circular import issue
   (CastNumeric needs CastInt for return type, CastInt <:
   CastNumeric). Fix with opaque type or return T.
10. CastOrdinal has ord()/val() — not same as toInteger
