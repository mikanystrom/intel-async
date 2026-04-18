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
