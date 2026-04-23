# Cast* Runtime TODO

Items 1-10 DONE (interfaces rewritten).

Remaining:
- Write .m3 implementations for all types
- Resolve circular import for intValue() (return T for now)
- Mpz.T integration: hidden inside implementations, not in interfaces

FFI boundary (April 19, 2026):
- CastPort.Select: multi-port guard selection — DONE (interface)
- CastM3: record/array pack/unpack — DONE (interface)
- CastScheme: Scheme bridge via real mscheme API — DONE (interface)
- CastProcessRep: removed CastType refs, fixed Port types — DONE
