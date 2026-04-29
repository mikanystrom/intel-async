MODULE m3__MipsSeq;

(*
FINGERPRINT 2.965761092111827e18
*)

<*NOWARN*>IMPORT CspCompiledProcess AS Process;
<*NOWARN*>IMPORT CspCompiledScheduler1 AS Scheduler;
<*NOWARN*>IMPORT CspSim;
<*NOWARN*>IMPORT CspString, Fmt;
<*NOWARN*>IMPORT CspBoolean;
<*NOWARN*>IMPORT CspIntrinsics;
<*NOWARN*>IMPORT CspDebug, Debug;
<*NOWARN*>IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT NativeInt AS NativeIntOps, DynamicInt AS DynamicIntOps;
<*NOWARN*>IMPORT Word;
<*NOWARN*>IMPORT Text;
<*NOWARN*>IMPORT CspChannel;
IMPORT UInt32Ops;
IMPORT UInt4Ops;
IMPORT UInt7Ops;
IMPORT UInt3Ops;
IMPORT UInt10Ops;
IMPORT UInt9Ops;
IMPORT UInt6Ops;
IMPORT UInt5Ops;
IMPORT UInt46Ops;
IMPORT UInt45Ops;
IMPORT UInt66Ops;
IMPORT SInt34Ops;
IMPORT UInt2Ops;
IMPORT UInt72Ops;
IMPORT UInt71Ops;
IMPORT UInt70Ops;
IMPORT UInt65Ops;
IMPORT UInt42Ops;
IMPORT UInt40Ops;
IMPORT UInt39Ops;
IMPORT UInt38Ops;
IMPORT UInt13Ops;
IMPORT UInt12Ops;
IMPORT UInt34Ops;
IMPORT UInt1Ops;
IMPORT UInt18Ops;
IMPORT UInt17Ops;
IMPORT UInt23Ops;
IMPORT UInt22Ops;
IMPORT UInt33Ops;
IMPORT UInt16Ops;
IMPORT UInt26Ops;
IMPORT UInt32;
IMPORT NodeUInt1 AS Node1;
IMPORT UInt4;
IMPORT UInt7;
IMPORT UInt3;
IMPORT UInt10;
IMPORT UInt9;
IMPORT UInt6;
IMPORT UInt5;
IMPORT UInt46;
IMPORT UInt45;
IMPORT UInt66;
IMPORT SInt34;
IMPORT UInt2;
IMPORT UInt72;
IMPORT UInt71;
IMPORT UInt70;
IMPORT UInt65;
IMPORT UInt42;
IMPORT UInt40;
IMPORT UInt39;
IMPORT UInt38;
IMPORT UInt13;
IMPORT UInt12;
IMPORT UInt34;
IMPORT UInt1;
IMPORT UInt18;
IMPORT UInt17;
IMPORT UInt23;
IMPORT UInt22;
IMPORT UInt33;
IMPORT UInt32Chan;
IMPORT UInt16;
IMPORT UInt26;
IMPORT Mpz;


REVEAL
  Frame = PubFrame BRANDED Brand & " Frame " OBJECT
    (* shared locals list *)
    m3__reg                                  : ARRAY [ 16_0 .. 16_1F ] OF UInt33.T (*(var1 (decl1 (id reg) (array (range 0 31) (integer #f #f 33 ())) none))*);
    m3__mem                                  : ARRAY [ 16_0 .. 16_FFFF ] OF UInt9.T (*(var1 (decl1 (id mem) (array (range 0 65535) (integer #f #f 9 ())) none))*);
    m3__prod_45_uniquify_45_temp16           : UInt65.T (*(var1 (decl1 (id prod-uniquify-temp16) (integer #f #f 65 ()) none))*);
    m3__run_45_pass_45_temp48                : UInt66.T (*(var1 (decl1 (id run-pass-temp48) (integer #f #f 66 ()) none))*);
    m3__prod_45_uniquify_45_temp17           : UInt65.T (*(var1 (decl1 (id prod-uniquify-temp17) (integer #f #f 65 ()) none))*);
    m3__jr                                   : UInt71.T (*(var1 (decl1 (id jr) (integer #f #f 71 ()) none))*);
    m3__run_45_pass_45_temp226               : UInt72.T (*(var1 (decl1 (id run-pass-temp226) (integer #f #f 72 ()) none))*);
    m3__run_45_pass_45_temp228               : UInt71.T (*(var1 (decl1 (id run-pass-temp228) (integer #f #f 71 ()) none))*);
    m3__run_45_pass_45_temp229               : UInt70.T (*(var1 (decl1 (id run-pass-temp229) (integer #f #f 70 ()) none))*);
    m3__run_45_pass_45_temp28                : UInt71.T (*(var1 (decl1 (id run-pass-temp28) (integer #f #f 71 ()) none))*);
    m3__run_45_pass_45_temp76                : UInt70.T (*(var1 (decl1 (id run-pass-temp76) (integer #f #f 70 ()) none))*);
    m3__run_45_pass_45_temp77                : UInt65.T (*(var1 (decl1 (id run-pass-temp77) (integer #f #f 65 ()) none))*);
    m3__pc                                   : UInt33.T (*(var1 (decl1 (id pc) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if142          : UInt1.T (*(var1 (decl1 (id implement-local-if142) (integer #f #f 1 ()) none))*);
    m3__exc_95_code                          : UInt4.T (*(var1 (decl1 (id exc_code) (integer #f #f 4 ()) none))*);
    m3__in_95_delay_95_slot                  : UInt2.T (*(var1 (decl1 (id in_delay_slot) (integer #f #f 2 ()) none))*);
    m3__cp0                                  : ARRAY [ 16_0 .. 16_1F ] OF UInt33.T (*(var1 (decl1 (id cp0) (array (range 0 31) (integer #f #f 33 ())) none))*);
    m3__branch_95_pending                    : UInt2.T (*(var1 (decl1 (id branch_pending) (integer #f #f 2 ()) none))*);
    m3__branch_95_target                     : UInt33.T (*(var1 (decl1 (id branch_target) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if143          : UInt1.T (*(var1 (decl1 (id implement-local-if143) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp89                : UInt34.T (*(var1 (decl1 (id run-pass-temp89) (integer #f #f 34 ()) none))*);
    m3__remove_45_do99                       : UInt1.T (*(var1 (decl1 (id remove-do99) (integer #f #f 1 ()) none))*);
    m3__running                              : UInt2.T (*(var1 (decl1 (id running) (integer #f #f 2 ()) none))*);
    m3__do_45_not_45_done_45_remove_45_do98  : UInt1.T (*(var1 (decl1 (id do-not-done-remove-do98) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp90                : UInt33.T (*(var1 (decl1 (id run-pass-temp90) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp91                : UInt33.T (*(var1 (decl1 (id run-pass-temp91) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp92                : UInt33.T (*(var1 (decl1 (id run-pass-temp92) (integer #f #f 33 ()) none))*);
    m3__instr                                : UInt33.T (*(var1 (decl1 (id instr) (integer #f #f 33 ()) none))*);
    m3__op                                   : UInt7.T (*(var1 (decl1 (id op) (integer #f #f 7 ()) none))*);
    m3__hi                                   : UInt33.T (*(var1 (decl1 (id hi) (integer #f #f 33 ()) none))*);
    m3__lo                                   : UInt33.T (*(var1 (decl1 (id lo) (integer #f #f 33 ()) none))*);

    (* dynamic scratchpad *)
    a, b, c                                  : DynamicInt.T;

    (* closures *)
    m3__L266_Cl                              : Closure;
    m3__L258_Cl                              : Closure;
    m3__END_Cl                               : Closure;
    m3__L268_Cl                              : Closure;
    m3__L264_Cl                              : Closure;
    m3__L262_Cl                              : Closure;
    m3__L260_Cl                              : Closure;
    m3__L269_Cl                              : Closure;
    m3__START_Cl                             : Closure;

    (* fork counters *)

  OVERRIDES
    start := Start;
  END;


TYPE Block = PROCEDURE (cl : Closure) : BOOLEAN;


TYPE
  Closure = Process.Closure OBJECT
    frame  :  Frame;
    block  :  Block;
  OVERRIDES
    run := Run;
  END;

PROCEDURE Run(cl : Closure) = BEGIN EVAL cl.block(cl) END Run;

TYPE struct_m3__hilo_95_result = RECORD
  m3__hi                                   : UInt32.T (*(decl1 (id hi) (integer 0 0 32 ()) none ())*);
  m3__lo                                   : UInt32.T (*(decl1 (id lo) (integer 0 0 32 ()) none ())*);
END;

PROCEDURE struct_m3__hilo_95_result_unpack_dynamic(VAR s : struct_m3__hilo_95_result; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt32Ops.unpack_dynamic(s.m3__lo , x , scratch );
x := UInt32Ops.unpack_dynamic(s.m3__hi , x , scratch );
    RETURN x
  END struct_m3__hilo_95_result_unpack_dynamic;

CONST struct_m3__hilo_95_result_unpack_wide = struct_m3__hilo_95_result_unpack_dynamic;

PROCEDURE struct_m3__hilo_95_result_unpack_native(VAR s : struct_m3__hilo_95_result; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt32Ops.unpack_native(s.m3__lo , x );
x := UInt32Ops.unpack_native(s.m3__hi , x );
    RETURN x
  END struct_m3__hilo_95_result_unpack_native;

PROCEDURE struct_m3__hilo_95_result_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__hilo_95_result) : DynamicInt.T =
  BEGIN
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__hi);
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__lo);
    RETURN x
  END struct_m3__hilo_95_result_pack_dynamic;

CONST struct_m3__hilo_95_result_pack_wide = struct_m3__hilo_95_result_pack_dynamic;

PROCEDURE struct_m3__hilo_95_result_pack_native(x : NativeInt.T; READONLY s : struct_m3__hilo_95_result) : NativeInt.T =
  BEGIN
x := UInt32Ops.pack_native(x , s.m3__hi);
x := UInt32Ops.pack_native(x , s.m3__lo);
    RETURN x
  END struct_m3__hilo_95_result_pack_native;

PROCEDURE struct_m3__hilo_95_result_initialize(VAR s : struct_m3__hilo_95_result) = 
  BEGIN
s.m3__hi:= 0;
s.m3__lo:= 0;
  END struct_m3__hilo_95_result_initialize;

PROCEDURE struct_m3__hilo_95_result_assign(VAR tgt : struct_m3__hilo_95_result ; READONLY src : struct_m3__hilo_95_result ) = 
  BEGIN
tgt.m3__hi := src.m3__hi;
tgt.m3__lo := src.m3__lo;
  END struct_m3__hilo_95_result_assign;


TYPE struct_m3__load_95_result = RECORD
  m3__value                                : UInt32.T (*(decl1 (id value) (integer 0 0 32 ()) none ())*);
  m3__dest                                 : UInt5.T (*(decl1 (id dest) (integer 0 0 5 ()) none ())*);
END;

PROCEDURE struct_m3__load_95_result_unpack_dynamic(VAR s : struct_m3__load_95_result; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt5Ops.unpack_dynamic(s.m3__dest , x , scratch );
x := UInt32Ops.unpack_dynamic(s.m3__value , x , scratch );
    RETURN x
  END struct_m3__load_95_result_unpack_dynamic;

CONST struct_m3__load_95_result_unpack_wide = struct_m3__load_95_result_unpack_dynamic;

PROCEDURE struct_m3__load_95_result_unpack_native(VAR s : struct_m3__load_95_result; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt5Ops.unpack_native(s.m3__dest , x );
x := UInt32Ops.unpack_native(s.m3__value , x );
    RETURN x
  END struct_m3__load_95_result_unpack_native;

PROCEDURE struct_m3__load_95_result_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__load_95_result) : DynamicInt.T =
  BEGIN
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__value);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__dest);
    RETURN x
  END struct_m3__load_95_result_pack_dynamic;

CONST struct_m3__load_95_result_pack_wide = struct_m3__load_95_result_pack_dynamic;

PROCEDURE struct_m3__load_95_result_pack_native(x : NativeInt.T; READONLY s : struct_m3__load_95_result) : NativeInt.T =
  BEGIN
x := UInt32Ops.pack_native(x , s.m3__value);
x := UInt5Ops.pack_native(x , s.m3__dest);
    RETURN x
  END struct_m3__load_95_result_pack_native;

PROCEDURE struct_m3__load_95_result_initialize(VAR s : struct_m3__load_95_result) = 
  BEGIN
s.m3__value:= 0;
s.m3__dest:= 0;
  END struct_m3__load_95_result_initialize;

PROCEDURE struct_m3__load_95_result_assign(VAR tgt : struct_m3__load_95_result ; READONLY src : struct_m3__load_95_result ) = 
  BEGIN
tgt.m3__value := src.m3__value;
tgt.m3__dest := src.m3__dest;
  END struct_m3__load_95_result_assign;


TYPE struct_m3__jump_95_result = RECORD
  m3__target                               : UInt32.T (*(decl1 (id target) (integer 0 0 32 ()) none ())*);
  m3__link_95_val                          : UInt32.T (*(decl1 (id link_val) (integer 0 0 32 ()) none ())*);
  m3__link_95_reg                          : UInt5.T (*(decl1 (id link_reg) (integer 0 0 5 ()) none ())*);
  m3__do_95_link                           : UInt1.T (*(decl1 (id do_link) (integer 0 0 1 ()) none ())*);
END;

PROCEDURE struct_m3__jump_95_result_unpack_dynamic(VAR s : struct_m3__jump_95_result; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt1Ops.unpack_dynamic(s.m3__do_95_link , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__link_95_reg , x , scratch );
x := UInt32Ops.unpack_dynamic(s.m3__link_95_val , x , scratch );
x := UInt32Ops.unpack_dynamic(s.m3__target , x , scratch );
    RETURN x
  END struct_m3__jump_95_result_unpack_dynamic;

CONST struct_m3__jump_95_result_unpack_wide = struct_m3__jump_95_result_unpack_dynamic;

PROCEDURE struct_m3__jump_95_result_unpack_native(VAR s : struct_m3__jump_95_result; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt1Ops.unpack_native(s.m3__do_95_link , x );
x := UInt5Ops.unpack_native(s.m3__link_95_reg , x );
x := UInt32Ops.unpack_native(s.m3__link_95_val , x );
x := UInt32Ops.unpack_native(s.m3__target , x );
    RETURN x
  END struct_m3__jump_95_result_unpack_native;

PROCEDURE struct_m3__jump_95_result_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__jump_95_result) : DynamicInt.T =
  BEGIN
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__target);
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__link_95_val);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__link_95_reg);
x := UInt1Ops.pack_dynamic(x , scratch , s.m3__do_95_link);
    RETURN x
  END struct_m3__jump_95_result_pack_dynamic;

CONST struct_m3__jump_95_result_pack_wide = struct_m3__jump_95_result_pack_dynamic;

PROCEDURE struct_m3__jump_95_result_pack_native(x : NativeInt.T; READONLY s : struct_m3__jump_95_result) : NativeInt.T =
  BEGIN
x := UInt32Ops.pack_native(x , s.m3__target);
x := UInt32Ops.pack_native(x , s.m3__link_95_val);
x := UInt5Ops.pack_native(x , s.m3__link_95_reg);
x := UInt1Ops.pack_native(x , s.m3__do_95_link);
    RETURN x
  END struct_m3__jump_95_result_pack_native;

PROCEDURE struct_m3__jump_95_result_initialize(VAR s : struct_m3__jump_95_result) = 
  BEGIN
s.m3__target:= 0;
s.m3__link_95_val:= 0;
s.m3__link_95_reg:= 0;
s.m3__do_95_link:= 0;
  END struct_m3__jump_95_result_initialize;

PROCEDURE struct_m3__jump_95_result_assign(VAR tgt : struct_m3__jump_95_result ; READONLY src : struct_m3__jump_95_result ) = 
  BEGIN
tgt.m3__target := src.m3__target;
tgt.m3__link_95_val := src.m3__link_95_val;
tgt.m3__link_95_reg := src.m3__link_95_reg;
tgt.m3__do_95_link := src.m3__do_95_link;
  END struct_m3__jump_95_result_assign;


TYPE struct_m3__branch_95_result = RECORD
  m3__taken                                : UInt1.T (*(decl1 (id taken) (integer 0 0 1 ()) none ())*);
  m3__target                               : UInt32.T (*(decl1 (id target) (integer 0 0 32 ()) none ())*);
END;

PROCEDURE struct_m3__branch_95_result_unpack_dynamic(VAR s : struct_m3__branch_95_result; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt32Ops.unpack_dynamic(s.m3__target , x , scratch );
x := UInt1Ops.unpack_dynamic(s.m3__taken , x , scratch );
    RETURN x
  END struct_m3__branch_95_result_unpack_dynamic;

CONST struct_m3__branch_95_result_unpack_wide = struct_m3__branch_95_result_unpack_dynamic;

PROCEDURE struct_m3__branch_95_result_unpack_native(VAR s : struct_m3__branch_95_result; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt32Ops.unpack_native(s.m3__target , x );
x := UInt1Ops.unpack_native(s.m3__taken , x );
    RETURN x
  END struct_m3__branch_95_result_unpack_native;

PROCEDURE struct_m3__branch_95_result_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__branch_95_result) : DynamicInt.T =
  BEGIN
x := UInt1Ops.pack_dynamic(x , scratch , s.m3__taken);
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__target);
    RETURN x
  END struct_m3__branch_95_result_pack_dynamic;

CONST struct_m3__branch_95_result_pack_wide = struct_m3__branch_95_result_pack_dynamic;

PROCEDURE struct_m3__branch_95_result_pack_native(x : NativeInt.T; READONLY s : struct_m3__branch_95_result) : NativeInt.T =
  BEGIN
x := UInt1Ops.pack_native(x , s.m3__taken);
x := UInt32Ops.pack_native(x , s.m3__target);
    RETURN x
  END struct_m3__branch_95_result_pack_native;

PROCEDURE struct_m3__branch_95_result_initialize(VAR s : struct_m3__branch_95_result) = 
  BEGIN
s.m3__taken:= 0;
s.m3__target:= 0;
  END struct_m3__branch_95_result_initialize;

PROCEDURE struct_m3__branch_95_result_assign(VAR tgt : struct_m3__branch_95_result ; READONLY src : struct_m3__branch_95_result ) = 
  BEGIN
tgt.m3__taken := src.m3__taken;
tgt.m3__target := src.m3__target;
  END struct_m3__branch_95_result_assign;


TYPE struct_m3__alu_95_result = RECORD
  m3__value                                : UInt32.T (*(decl1 (id value) (integer 0 0 32 ()) none ())*);
  m3__dest                                 : UInt5.T (*(decl1 (id dest) (integer 0 0 5 ()) none ())*);
  m3__reg_95_write                         : UInt1.T (*(decl1 (id reg_write) (integer 0 0 1 ()) none ())*);
  m3__exc_95_code                          : UInt3.T (*(decl1 (id exc_code) (integer 0 0 3 ()) none ())*);
END;

PROCEDURE struct_m3__alu_95_result_unpack_dynamic(VAR s : struct_m3__alu_95_result; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt3Ops.unpack_dynamic(s.m3__exc_95_code , x , scratch );
x := UInt1Ops.unpack_dynamic(s.m3__reg_95_write , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__dest , x , scratch );
x := UInt32Ops.unpack_dynamic(s.m3__value , x , scratch );
    RETURN x
  END struct_m3__alu_95_result_unpack_dynamic;

CONST struct_m3__alu_95_result_unpack_wide = struct_m3__alu_95_result_unpack_dynamic;

PROCEDURE struct_m3__alu_95_result_unpack_native(VAR s : struct_m3__alu_95_result; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt3Ops.unpack_native(s.m3__exc_95_code , x );
x := UInt1Ops.unpack_native(s.m3__reg_95_write , x );
x := UInt5Ops.unpack_native(s.m3__dest , x );
x := UInt32Ops.unpack_native(s.m3__value , x );
    RETURN x
  END struct_m3__alu_95_result_unpack_native;

PROCEDURE struct_m3__alu_95_result_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__alu_95_result) : DynamicInt.T =
  BEGIN
x := UInt32Ops.pack_dynamic(x , scratch , s.m3__value);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__dest);
x := UInt1Ops.pack_dynamic(x , scratch , s.m3__reg_95_write);
x := UInt3Ops.pack_dynamic(x , scratch , s.m3__exc_95_code);
    RETURN x
  END struct_m3__alu_95_result_pack_dynamic;

CONST struct_m3__alu_95_result_pack_wide = struct_m3__alu_95_result_pack_dynamic;

PROCEDURE struct_m3__alu_95_result_pack_native(x : NativeInt.T; READONLY s : struct_m3__alu_95_result) : NativeInt.T =
  BEGIN
x := UInt32Ops.pack_native(x , s.m3__value);
x := UInt5Ops.pack_native(x , s.m3__dest);
x := UInt1Ops.pack_native(x , s.m3__reg_95_write);
x := UInt3Ops.pack_native(x , s.m3__exc_95_code);
    RETURN x
  END struct_m3__alu_95_result_pack_native;

PROCEDURE struct_m3__alu_95_result_initialize(VAR s : struct_m3__alu_95_result) = 
  BEGIN
s.m3__value:= 0;
s.m3__dest:= 0;
s.m3__reg_95_write:= 0;
s.m3__exc_95_code:= 0;
  END struct_m3__alu_95_result_initialize;

PROCEDURE struct_m3__alu_95_result_assign(VAR tgt : struct_m3__alu_95_result ; READONLY src : struct_m3__alu_95_result ) = 
  BEGIN
tgt.m3__value := src.m3__value;
tgt.m3__dest := src.m3__dest;
tgt.m3__reg_95_write := src.m3__reg_95_write;
tgt.m3__exc_95_code := src.m3__exc_95_code;
  END struct_m3__alu_95_result_assign;


TYPE struct_m3__jtype_95_fields = RECORD
  m3__op                                   : UInt6.T (*(decl1 (id op) (integer 0 0 6 ()) none ())*);
  m3__target                               : UInt26.T (*(decl1 (id target) (integer 0 0 26 ()) none ())*);
END;

PROCEDURE struct_m3__jtype_95_fields_unpack_dynamic(VAR s : struct_m3__jtype_95_fields; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt26Ops.unpack_dynamic(s.m3__target , x , scratch );
x := UInt6Ops.unpack_dynamic(s.m3__op , x , scratch );
    RETURN x
  END struct_m3__jtype_95_fields_unpack_dynamic;

CONST struct_m3__jtype_95_fields_unpack_wide = struct_m3__jtype_95_fields_unpack_dynamic;

PROCEDURE struct_m3__jtype_95_fields_unpack_native(VAR s : struct_m3__jtype_95_fields; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt26Ops.unpack_native(s.m3__target , x );
x := UInt6Ops.unpack_native(s.m3__op , x );
    RETURN x
  END struct_m3__jtype_95_fields_unpack_native;

PROCEDURE struct_m3__jtype_95_fields_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__jtype_95_fields) : DynamicInt.T =
  BEGIN
x := UInt6Ops.pack_dynamic(x , scratch , s.m3__op);
x := UInt26Ops.pack_dynamic(x , scratch , s.m3__target);
    RETURN x
  END struct_m3__jtype_95_fields_pack_dynamic;

CONST struct_m3__jtype_95_fields_pack_wide = struct_m3__jtype_95_fields_pack_dynamic;

PROCEDURE struct_m3__jtype_95_fields_pack_native(x : NativeInt.T; READONLY s : struct_m3__jtype_95_fields) : NativeInt.T =
  BEGIN
x := UInt6Ops.pack_native(x , s.m3__op);
x := UInt26Ops.pack_native(x , s.m3__target);
    RETURN x
  END struct_m3__jtype_95_fields_pack_native;

PROCEDURE struct_m3__jtype_95_fields_initialize(VAR s : struct_m3__jtype_95_fields) = 
  BEGIN
s.m3__op:= 0;
s.m3__target:= 0;
  END struct_m3__jtype_95_fields_initialize;

PROCEDURE struct_m3__jtype_95_fields_assign(VAR tgt : struct_m3__jtype_95_fields ; READONLY src : struct_m3__jtype_95_fields ) = 
  BEGIN
tgt.m3__op := src.m3__op;
tgt.m3__target := src.m3__target;
  END struct_m3__jtype_95_fields_assign;


TYPE struct_m3__itype_95_fields = RECORD
  m3__op                                   : UInt6.T (*(decl1 (id op) (integer 0 0 6 ()) none ())*);
  m3__rs                                   : UInt5.T (*(decl1 (id rs) (integer 0 0 5 ()) none ())*);
  m3__rt                                   : UInt5.T (*(decl1 (id rt) (integer 0 0 5 ()) none ())*);
  m3__imm                                  : UInt16.T (*(decl1 (id imm) (integer 0 0 16 ()) none ())*);
END;

PROCEDURE struct_m3__itype_95_fields_unpack_dynamic(VAR s : struct_m3__itype_95_fields; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt16Ops.unpack_dynamic(s.m3__imm , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__rt , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__rs , x , scratch );
x := UInt6Ops.unpack_dynamic(s.m3__op , x , scratch );
    RETURN x
  END struct_m3__itype_95_fields_unpack_dynamic;

CONST struct_m3__itype_95_fields_unpack_wide = struct_m3__itype_95_fields_unpack_dynamic;

PROCEDURE struct_m3__itype_95_fields_unpack_native(VAR s : struct_m3__itype_95_fields; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt16Ops.unpack_native(s.m3__imm , x );
x := UInt5Ops.unpack_native(s.m3__rt , x );
x := UInt5Ops.unpack_native(s.m3__rs , x );
x := UInt6Ops.unpack_native(s.m3__op , x );
    RETURN x
  END struct_m3__itype_95_fields_unpack_native;

PROCEDURE struct_m3__itype_95_fields_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__itype_95_fields) : DynamicInt.T =
  BEGIN
x := UInt6Ops.pack_dynamic(x , scratch , s.m3__op);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__rs);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__rt);
x := UInt16Ops.pack_dynamic(x , scratch , s.m3__imm);
    RETURN x
  END struct_m3__itype_95_fields_pack_dynamic;

CONST struct_m3__itype_95_fields_pack_wide = struct_m3__itype_95_fields_pack_dynamic;

PROCEDURE struct_m3__itype_95_fields_pack_native(x : NativeInt.T; READONLY s : struct_m3__itype_95_fields) : NativeInt.T =
  BEGIN
x := UInt6Ops.pack_native(x , s.m3__op);
x := UInt5Ops.pack_native(x , s.m3__rs);
x := UInt5Ops.pack_native(x , s.m3__rt);
x := UInt16Ops.pack_native(x , s.m3__imm);
    RETURN x
  END struct_m3__itype_95_fields_pack_native;

PROCEDURE struct_m3__itype_95_fields_initialize(VAR s : struct_m3__itype_95_fields) = 
  BEGIN
s.m3__op:= 0;
s.m3__rs:= 0;
s.m3__rt:= 0;
s.m3__imm:= 0;
  END struct_m3__itype_95_fields_initialize;

PROCEDURE struct_m3__itype_95_fields_assign(VAR tgt : struct_m3__itype_95_fields ; READONLY src : struct_m3__itype_95_fields ) = 
  BEGIN
tgt.m3__op := src.m3__op;
tgt.m3__rs := src.m3__rs;
tgt.m3__rt := src.m3__rt;
tgt.m3__imm := src.m3__imm;
  END struct_m3__itype_95_fields_assign;


TYPE struct_m3__rtype_95_fields = RECORD
  m3__op                                   : UInt6.T (*(decl1 (id op) (integer 0 0 6 ()) none ())*);
  m3__rs                                   : UInt5.T (*(decl1 (id rs) (integer 0 0 5 ()) none ())*);
  m3__rt                                   : UInt5.T (*(decl1 (id rt) (integer 0 0 5 ()) none ())*);
  m3__rd                                   : UInt5.T (*(decl1 (id rd) (integer 0 0 5 ()) none ())*);
  m3__sa                                   : UInt5.T (*(decl1 (id sa) (integer 0 0 5 ()) none ())*);
  m3__fn                                   : UInt6.T (*(decl1 (id fn) (integer 0 0 6 ()) none ())*);
END;

PROCEDURE struct_m3__rtype_95_fields_unpack_dynamic(VAR s : struct_m3__rtype_95_fields; x, scratch : DynamicInt.T) : DynamicInt.T =
  BEGIN
x := UInt6Ops.unpack_dynamic(s.m3__fn , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__sa , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__rd , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__rt , x , scratch );
x := UInt5Ops.unpack_dynamic(s.m3__rs , x , scratch );
x := UInt6Ops.unpack_dynamic(s.m3__op , x , scratch );
    RETURN x
  END struct_m3__rtype_95_fields_unpack_dynamic;

CONST struct_m3__rtype_95_fields_unpack_wide = struct_m3__rtype_95_fields_unpack_dynamic;

PROCEDURE struct_m3__rtype_95_fields_unpack_native(VAR s : struct_m3__rtype_95_fields; x : NativeInt.T) : NativeInt.T =
  BEGIN
x := UInt6Ops.unpack_native(s.m3__fn , x );
x := UInt5Ops.unpack_native(s.m3__sa , x );
x := UInt5Ops.unpack_native(s.m3__rd , x );
x := UInt5Ops.unpack_native(s.m3__rt , x );
x := UInt5Ops.unpack_native(s.m3__rs , x );
x := UInt6Ops.unpack_native(s.m3__op , x );
    RETURN x
  END struct_m3__rtype_95_fields_unpack_native;

PROCEDURE struct_m3__rtype_95_fields_pack_dynamic(x, scratch : DynamicInt.T; READONLY s : struct_m3__rtype_95_fields) : DynamicInt.T =
  BEGIN
x := UInt6Ops.pack_dynamic(x , scratch , s.m3__op);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__rs);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__rt);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__rd);
x := UInt5Ops.pack_dynamic(x , scratch , s.m3__sa);
x := UInt6Ops.pack_dynamic(x , scratch , s.m3__fn);
    RETURN x
  END struct_m3__rtype_95_fields_pack_dynamic;

CONST struct_m3__rtype_95_fields_pack_wide = struct_m3__rtype_95_fields_pack_dynamic;

PROCEDURE struct_m3__rtype_95_fields_pack_native(x : NativeInt.T; READONLY s : struct_m3__rtype_95_fields) : NativeInt.T =
  BEGIN
x := UInt6Ops.pack_native(x , s.m3__op);
x := UInt5Ops.pack_native(x , s.m3__rs);
x := UInt5Ops.pack_native(x , s.m3__rt);
x := UInt5Ops.pack_native(x , s.m3__rd);
x := UInt5Ops.pack_native(x , s.m3__sa);
x := UInt6Ops.pack_native(x , s.m3__fn);
    RETURN x
  END struct_m3__rtype_95_fields_pack_native;

PROCEDURE struct_m3__rtype_95_fields_initialize(VAR s : struct_m3__rtype_95_fields) = 
  BEGIN
s.m3__op:= 0;
s.m3__rs:= 0;
s.m3__rt:= 0;
s.m3__rd:= 0;
s.m3__sa:= 0;
s.m3__fn:= 0;
  END struct_m3__rtype_95_fields_initialize;

PROCEDURE struct_m3__rtype_95_fields_assign(VAR tgt : struct_m3__rtype_95_fields ; READONLY src : struct_m3__rtype_95_fields ) = 
  BEGIN
tgt.m3__op := src.m3__op;
tgt.m3__rs := src.m3__rs;
tgt.m3__rt := src.m3__rt;
tgt.m3__rd := src.m3__rd;
tgt.m3__sa := src.m3__sa;
tgt.m3__fn := src.m3__fn;
  END struct_m3__rtype_95_fields_assign;



(* CHP-3 procedure declarations *)
PROCEDURE exec_rtype(instr: INTEGER; rs_val: INTEGER; rt_val: INTEGER; pc: INTEGER; VAR branch_pending: INTEGER; VAR branch_target: INTEGER; VAR hi: INTEGER; VAR lo: INTEGER; VAR syscall_pending: INTEGER; VAR syscall_num: INTEGER) =
  VAR r: INTEGER;
BEGIN
  r := (*field-assign:reg_write*)r;
  r := (*field-assign:exc_code*)r;
  r := (*field-assign:dest*)r;
  syscall_pending := FALSE;
  IF (*field:fn*)instr = 33 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 32 # 0 THEN
    r := (*field-assign:value*)r;
    IF (*?:call-qualified*) # 0 THEN
      r := (*field-assign:exc_code*)r;
      r := (*field-assign:reg_write*)r;
    ELSE
      (* ? *)
    END;
  ELSIF (*field:fn*)instr = 35 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 34 # 0 THEN
    r := (*field-assign:value*)r;
    IF (*?:call-qualified*) # 0 THEN
      r := (*field-assign:exc_code*)r;
      r := (*field-assign:reg_write*)r;
    ELSE
      (* ? *)
    END;
  ELSIF (*field:fn*)instr = 36 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 37 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 38 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 39 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 42 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 43 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 0 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 2 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 3 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 4 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 6 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 7 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 8 # 0 THEN
    branch_pending := TRUE;
    branch_target := rs_val;
    r := (*field-assign:reg_write*)r;
  ELSIF (*field:fn*)instr = 9 # 0 THEN
    branch_pending := TRUE;
    branch_target := rs_val;
    r := (*field-assign:dest*)r;
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 24 # 0 THEN
    VAR prod: INTEGER;
    VAR a_neg: INTEGER := rs_val >= (*field:SIGN_BIT*)MipsArith;
    VAR b_neg: INTEGER := rt_val >= (*field:SIGN_BIT*)MipsArith;
    VAR a_abs: INTEGER;
    VAR b_abs: INTEGER;
    IF a_neg # 0 THEN
      a_abs := Word.And(Word.Plus(Word.Minus((*field:MASK*)MipsArith, rs_val), 1), (*field:MASK*)MipsArith);
    ELSE
      (* ? *)
    END;
    IF b_neg # 0 THEN
      b_abs := Word.And(Word.Plus(Word.Minus((*field:MASK*)MipsArith, rt_val), 1), (*field:MASK*)MipsArith);
    ELSE
      (* ? *)
    END;
    prod := a_abs * b_abs;
    lo := Word.And(prod, (*field:MASK*)MipsArith);
    hi := Word.And(Word.RightShift(prod, 32), (*field:MASK*)MipsArith);
    IF a_neg # b_neg # 0 THEN
      VAR neg_lo: INTEGER;
      VAR carry: INTEGER;
      neg_lo := Word.And(Word.Plus((*?:bit-xor*), 1), (*field:MASK*)MipsArith);
      IF lo = 0 # 0 THEN
        carry := 1;
      ELSE
        (* ? *)
      END;
      hi := Word.And(Word.Plus((*?:bit-xor*), carry), (*field:MASK*)MipsArith);
      lo := neg_lo;
    ELSE
      (* ? *)
    END;
    r := (*field-assign:reg_write*)r;
  ELSIF (*field:fn*)instr = 25 # 0 THEN
    VAR prod: INTEGER;
    prod := rs_val * rt_val;
    lo := Word.And(prod, (*field:MASK*)MipsArith);
    hi := Word.And(Word.RightShift(prod, 32), (*field:MASK*)MipsArith);
    r := (*field-assign:reg_write*)r;
  ELSIF (*field:fn*)instr = 26 # 0 THEN
    IF rt_val # 0 # 0 THEN
      VAR a_neg: INTEGER := rs_val >= (*field:SIGN_BIT*)MipsArith;
      VAR b_neg: INTEGER := rt_val >= (*field:SIGN_BIT*)MipsArith;
      VAR a_abs: INTEGER;
      VAR b_abs: INTEGER;
      VAR q: INTEGER;
      VAR rem: INTEGER;
      IF a_neg # 0 THEN
        a_abs := Word.And(Word.Minus(0, rs_val), (*field:MASK*)MipsArith);
      ELSE
        (* ? *)
      END;
      IF b_neg # 0 THEN
        b_abs := Word.And(Word.Minus(0, rt_val), (*field:MASK*)MipsArith);
      ELSE
        (* ? *)
      END;
      q := a_abs DIV b_abs;
      rem := a_abs MOD b_abs;
      IF a_neg # b_neg # 0 THEN
        lo := Word.And(Word.Minus(0, q), (*field:MASK*)MipsArith);
      ELSE
        (* ? *)
      END;
      IF a_neg # 0 THEN
        hi := Word.And(Word.Minus(0, rem), (*field:MASK*)MipsArith);
      ELSE
        (* ? *)
      END;
    ELSE
      (* ? *)
    END;
    r := (*field-assign:reg_write*)r;
  ELSIF (*field:fn*)instr = 27 # 0 THEN
    IF rt_val # 0 # 0 THEN
      lo := rs_val DIV rt_val;
      hi := rs_val MOD rt_val;
    ELSE
      (* ? *)
    END;
    r := (*field-assign:reg_write*)r;
  ELSIF (*field:fn*)instr = 16 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 18 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:fn*)instr = 12 # 0 THEN
    syscall_pending := TRUE;
    r := (*field-assign:reg_write*)r;
  ELSE
    (* ? *)
  END;
  exec_rtype := r;
END exec_rtype;

PROCEDURE exec_itype(instr: INTEGER; rs_val: INTEGER) =
  VAR r: INTEGER;
  VAR imm: INTEGER;
BEGIN
  r := (*field-assign:reg_write*)r;
  r := (*field-assign:exc_code*)r;
  r := (*field-assign:dest*)r;
  imm := (*?:call-qualified*);
  IF (*field:op*)instr = 9 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:op*)instr = 10 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:op*)instr = 11 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:op*)instr = 12 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:op*)instr = 13 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:op*)instr = 14 # 0 THEN
    r := (*field-assign:value*)r;
  ELSIF (*field:op*)instr = 15 # 0 THEN
    r := (*field-assign:value*)r;
  ELSE
    (* ? *)
  END;
  exec_itype := r;
END exec_itype;

PROCEDURE exec_branch(instr: INTEGER; rs_val: INTEGER; rt_val: INTEGER; pc: INTEGER; VAR branch_pending: INTEGER; VAR branch_target: INTEGER; VAR reg: INTEGER) =
  VAR taken: INTEGER;
  VAR off: INTEGER;
BEGIN
  off := Word.LeftShift((*?:call-qualified*), 2);
  taken := FALSE;
  IF (*field:op*)instr = 4 # 0 THEN
    taken := rs_val = rt_val;
  ELSIF (*field:op*)instr = 5 # 0 THEN
    taken := rs_val # rt_val;
  ELSIF (*field:op*)instr = 6 # 0 THEN
    taken := Word.Or(rs_val = 0, rs_val >= (*field:SIGN_BIT*)MipsArith);
  ELSIF (*field:op*)instr = 7 # 0 THEN
    taken := Word.And(rs_val # 0, rs_val < (*field:SIGN_BIT*)MipsArith);
  ELSIF (*field:op*)instr = 1 # 0 THEN
    IF (*field:rt*)instr = 0 # 0 THEN
      taken := rs_val >= (*field:SIGN_BIT*)MipsArith;
    ELSIF (*field:rt*)instr = 1 # 0 THEN
      taken := rs_val < (*field:SIGN_BIT*)MipsArith;
    ELSIF (*field:rt*)instr = 16 # 0 THEN
      taken := rs_val >= (*field:SIGN_BIT*)MipsArith;
      (*?:array-access*) := Word.And(Word.Plus(pc, 8), (*field:MASK*)MipsArith);
    ELSIF (*field:rt*)instr = 17 # 0 THEN
      taken := rs_val < (*field:SIGN_BIT*)MipsArith;
      (*?:array-access*) := Word.And(Word.Plus(pc, 8), (*field:MASK*)MipsArith);
    ELSE
      (* ? *)
    END;
  ELSE
    (* ? *)
  END;
  IF taken # 0 THEN
    branch_pending := TRUE;
    branch_target := Word.And(Word.Plus(Word.Plus(pc, 4), off), (*field:MASK*)MipsArith);
  ELSE
    (* ? *)
  END;
END exec_branch;

PROCEDURE exec_jump(instr: INTEGER; pc: INTEGER; VAR branch_pending: INTEGER; VAR branch_target: INTEGER; VAR reg: INTEGER) =
BEGIN
  branch_pending := TRUE;
  IF (*field:op*)instr = 2 # 0 THEN
    branch_target := Word.Or(Word.And(Word.Plus(pc, 4), 4026531840), Word.LeftShift((*field:target*)instr, 2));
  ELSIF (*field:op*)instr = 3 # 0 THEN
    branch_target := Word.Or(Word.And(Word.Plus(pc, 4), 4026531840), Word.LeftShift((*field:target*)instr, 2));
    (*?:array-access*) := Word.And(Word.Plus(pc, 8), (*field:MASK*)MipsArith);
  ELSE
    (* ? *)
  END;
END exec_jump;

PROCEDURE exec_load(instr: INTEGER; rs_val: INTEGER; mem: INTEGER; VAR reg: INTEGER) =
  VAR base: INTEGER;
  VAR value: INTEGER;
BEGIN
  base := Word.And(Word.Plus(rs_val, (*?:call-qualified*)), (*field:MASK*)MipsArith);
  IF (*field:op*)instr = 35 # 0 THEN
    value := Word.Or(Word.Or(Word.Or(Word.LeftShift((*?:array-access*), 24), Word.LeftShift((*?:array-access*), 16)), Word.LeftShift((*?:array-access*), 8)), (*?:array-access*));
  ELSIF (*field:op*)instr = 33 # 0 THEN
    value := (*?:call-qualified*);
  ELSIF (*field:op*)instr = 37 # 0 THEN
    value := Word.Or(Word.LeftShift((*?:array-access*), 8), (*?:array-access*));
  ELSIF (*field:op*)instr = 32 # 0 THEN
    value := (*?:call-qualified*);
  ELSIF (*field:op*)instr = 36 # 0 THEN
    value := (*?:array-access*);
  ELSE
    (* ? *)
  END;
  IF (*field:rt*)instr # 0 # 0 THEN
    (*?:array-access*) := value;
  ELSE
    (* ? *)
  END;
END exec_load;

PROCEDURE exec_store(instr: INTEGER; rs_val: INTEGER; rt_val: INTEGER; VAR mem: INTEGER) =
  VAR base: INTEGER;
BEGIN
  base := Word.And(Word.Plus(rs_val, (*?:call-qualified*)), (*field:MASK*)MipsArith);
  IF (*field:op*)instr = 43 # 0 THEN
    (*?:array-access*) := Word.And(Word.RightShift(rt_val, 24), 255);
    (*?:array-access*) := Word.And(Word.RightShift(rt_val, 16), 255);
    (*?:array-access*) := Word.And(Word.RightShift(rt_val, 8), 255);
    (*?:array-access*) := Word.And(rt_val, 255);
  ELSIF (*field:op*)instr = 41 # 0 THEN
    (*?:array-access*) := Word.And(Word.RightShift(rt_val, 8), 255);
    (*?:array-access*) := Word.And(rt_val, 255);
  ELSIF (*field:op*)instr = 40 # 0 THEN
    (*?:array-access*) := Word.And(rt_val, 255);
  ELSE
    (* ? *)
  END;
END exec_store;

PROCEDURE exec_cop0(instr: INTEGER; VAR reg: INTEGER; VAR cp0: INTEGER) =
BEGIN
  IF (*field:rs*)instr = 0 # 0 THEN
    IF (*field:rt*)instr # 0 # 0 THEN
      (*?:array-access*) := (*?:array-access*);
    ELSE
      (* ? *)
    END;
  ELSIF (*field:rs*)instr = 4 # 0 THEN
    (*?:array-access*) := (*?:array-access*);
  ELSIF (*field:fn*)instr = 16 # 0 THEN
    (*?:array-access*) := Word.And((*?:array-access*), Word.And((*?:bit-not*), (*field:MASK*)MipsArith));
  ELSE
    (* ? *)
  END;
END exec_cop0;

PROCEDURE handle_exception(exc_code: INTEGER; pc: INTEGER; in_delay_slot: INTEGER; VAR cp0: INTEGER; VAR branch_pending: INTEGER; VAR branch_target: INTEGER) =
BEGIN
  IF in_delay_slot # 0 THEN
    (*?:array-access*) := Word.And(Word.Minus(pc, 4), (*field:MASK*)MipsArith);
    (*?:array-access*) := Word.Or(Word.LeftShift(ord(exc_code), 2), Word.LeftShift(1, 31));
  ELSE
    (* ? *)
  END;
  (*?:array-access*) := Word.Or((*?:array-access*), Word.LeftShift(1, 1));
  branch_pending := TRUE;
  branch_target := 2147483776;
END handle_exception;

PROCEDURE decode_and_execute(instr: INTEGER; VAR reg: INTEGER; VAR mem: INTEGER; VAR cp0: INTEGER; VAR hi: INTEGER; VAR lo: INTEGER; VAR pc: INTEGER; VAR branch_pending: INTEGER; VAR branch_target: INTEGER; VAR in_delay_slot: INTEGER; VAR exc_code: INTEGER; VAR syscall_pending: INTEGER; VAR syscall_num: INTEGER) =
  VAR op: INTEGER;
  VAR ri: INTEGER;
BEGIN
  in_delay_slot := branch_pending;
  IF branch_pending # 0 THEN
    branch_pending := FALSE;
  END;
  exc_code := 0;
  syscall_pending := FALSE;
  ri := instr;
  op := (*field:op*)ri;
  IF (*?:set-member*) # 0 THEN
    VAR ar: INTEGER;
    ar := exec_rtype(ri, (*?:array-access*), (*?:array-access*), pc, branch_pending, branch_target, hi, lo, syscall_pending, syscall_num);
    exc_code := (*field:exc_code*)ar;
    IF Word.And(Word.And((*field:reg_write*)ar, (*field:dest*)ar # 0), exc_code = 0) # 0 THEN
      (*?:array-access*) := (*field:value*)ar;
    END;
    IF syscall_pending # 0 THEN
      syscall_num := (*?:array-access*);
    END;
  ELSIF (*?:set-member*) # 0 THEN
    VAR ii: INTEGER;
    ii := instr;
    exec_branch(ii, (*?:array-access*), (*?:array-access*), pc, branch_pending, branch_target, reg);
  ELSIF (*?:set-member*) # 0 THEN
    VAR ji: INTEGER;
    ji := instr;
    exec_jump(ji, pc, branch_pending, branch_target, reg);
  ELSIF (*?:set-member*) # 0 THEN
    VAR ii: INTEGER;
    ii := instr;
    exec_load(ii, (*?:array-access*), mem, reg);
  ELSIF (*?:set-member*) # 0 THEN
    VAR ii: INTEGER;
    ii := instr;
    exec_store(ii, (*?:array-access*), (*?:array-access*), mem);
  ELSIF (*?:set-member*) # 0 THEN
    VAR ii: INTEGER;
    VAR ar: INTEGER;
    ii := instr;
    ar := exec_itype(ii, (*?:array-access*));
    exc_code := (*field:exc_code*)ar;
    IF Word.And((*field:reg_write*)ar, (*field:dest*)ar # 0) # 0 THEN
      (*?:array-access*) := (*field:value*)ar;
    END;
  ELSIF op = 16 # 0 THEN
    exec_cop0(ri, reg, cp0);
  ELSE
    (* ? *)
  END;
  (*?:array-access*) := 0;
END decode_and_execute;

PROCEDURE sign_ext(x: INTEGER; n: INTEGER) =
  VAR mask: INTEGER;
  VAR sign_bit: INTEGER;
BEGIN
  mask := Word.Minus(Word.LeftShift(1, n), 1);
  sign_bit := Word.LeftShift(1, Word.Minus(n, 1));
  IF Word.And(x, sign_bit) # 0 # 0 THEN
    sign_ext := Word.And(Word.Or(x, (*?:bit-xor*)), MASK);
  ELSE
    (* ? *)
  END;
END sign_ext;

PROCEDURE signed_lt(a: INTEGER; b: INTEGER) =
BEGIN
  IF Word.And(a >= SIGN_BIT, b < SIGN_BIT) # 0 THEN
    signed_lt := 1;
  ELSIF Word.And(a < SIGN_BIT, b >= SIGN_BIT) # 0 THEN
    signed_lt := 0;
  ELSIF a < b # 0 THEN
    signed_lt := 1;
  ELSE
    (* ? *)
  END;
END signed_lt;

PROCEDURE arith_shr(x: INTEGER; amt: INTEGER) =
BEGIN
  IF x >= SIGN_BIT # 0 THEN
    arith_shr := Word.And(Word.Or(Word.RightShift(x, amt), Word.LeftShift(MASK, Word.Minus(N, amt))), MASK);
  ELSE
    (* ? *)
  END;
END arith_shr;

PROCEDURE add_overflows(a: INTEGER; b: INTEGER) =
  VAR sum: INTEGER;
BEGIN
  sum := Word.And(Word.Plus(a, b), MASK);
  IF Word.And(Word.And(a >= SIGN_BIT, b >= SIGN_BIT), sum < SIGN_BIT) # 0 THEN
    add_overflows := TRUE;
  ELSIF Word.And(Word.And(a < SIGN_BIT, b < SIGN_BIT), sum >= SIGN_BIT) # 0 THEN
    add_overflows := TRUE;
  ELSE
    (* ? *)
  END;
END add_overflows;

PROCEDURE sub_overflows(a: INTEGER; b: INTEGER) =
BEGIN
  sub_overflows := add_overflows(a, Word.And(Word.Minus(0, b), MASK));
END sub_overflows;


PROCEDURE Build( name : TEXT;
    (* port list *)
    m3__LoadAddr                             :  UInt32Chan.Ref (*:= NIL*) ;
    (*(port-definition LoadAddr out (channel standard.channel.bd (32) 1 4294967296 f ((port-definition C out (structure standard.channel.bdc ((port-definition q out (node #f 1)) (port-definition a in (node #f 1))))) (port-definition D out (node #t 32)))))*)
    m3__LoadData                             :  UInt32Chan.Ref (*:= NIL*) ;
    (*(port-definition LoadData in (channel standard.channel.bd (32) 1 4294967296 f ((port-definition C out (structure standard.channel.bdc ((port-definition q out (node #f 1)) (port-definition a in (node #f 1))))) (port-definition D out (node #t 32)))))*)
    m3__Result                               :  UInt32Chan.Ref (*:= NIL*) ;
    (*(port-definition Result out (channel standard.channel.bd (32) 1 4294967296 f ((port-definition C out (structure standard.channel.bdc ((port-definition q out (node #f 1)) (port-definition a in (node #f 1))))) (port-definition D out (node #t 32)))))*)
    m3__Vdd                                  :  Node1.Ref (*:= NIL*) ;
    (*(port-definition Vdd in (node #f 1))*)
    m3__GND                                  :  Node1.Ref (*:= NIL*) ;
    (*(port-definition GND in (node #f 1))*)
    m3___95_RESET                            :  Node1.Ref (*:= NIL*) ;
    (*(port-definition _RESET in (node #f 1))*)
    m3__START                                :  Node1.Ref (*:= NIL*) ;
    (*(port-definition START in (node #f 1))*)
    m3__DLY                                  :  Node1.Ref (*:= NIL*) ;
    (*(port-definition DLY in (node #f 1))*)
    m3__CAPTURE                              :  Node1.Ref (*:= NIL*) ;
    (*(port-definition CAPTURE in (node #f 1))*)
    m3__PASSTHRU                             :  Node1.Ref (*:= NIL*) ;
    (*(port-definition PASSTHRU in (node #f 1))*)
    m3__INJECT                               :  Node1.Ref (*:= NIL*) ;
    (*(port-definition INJECT in (node #f 1))*)
) : Frame  = 
  BEGIN
    WITH frame = NEW(Frame,
                     typeName := Brand,
                     name := name,
                     id := Process.NextFrameId()
                     ,m3__LoadAddr := m3__LoadAddr
                     ,m3__LoadData := m3__LoadData
                     ,m3__Result := m3__Result
                     ,m3__Vdd := m3__Vdd
                     ,m3__GND := m3__GND
                     ,m3___95_RESET := m3___95_RESET
                     ,m3__START := m3__START
                     ,m3__DLY := m3__DLY
                     ,m3__CAPTURE := m3__CAPTURE
                     ,m3__PASSTHRU := m3__PASSTHRU
                     ,m3__INJECT := m3__INJECT
                     ,a := Mpz.New()
                     ,b := Mpz.New()
                     ,c := Mpz.New()
      ) DO

frame.dummy := NEW(Closure, name := "**DUMMY**", frameId := frame.id, fr := frame);
CspSim.RegisterProcess(frame);

frame.m3__prod_45_uniquify_45_temp16 := Mpz.New();
frame.m3__run_45_pass_45_temp48 := Mpz.New();
frame.m3__prod_45_uniquify_45_temp17 := Mpz.New();
frame.m3__jr := Mpz.New();
frame.m3__run_45_pass_45_temp226 := Mpz.New();
frame.m3__run_45_pass_45_temp228 := Mpz.New();
frame.m3__run_45_pass_45_temp229 := Mpz.New();
frame.m3__run_45_pass_45_temp28 := Mpz.New();
frame.m3__run_45_pass_45_temp76 := Mpz.New();
frame.m3__run_45_pass_45_temp77 := Mpz.New();
BEGIN
 END;
     frame.m3__LoadData.markReader(frame)
     ;

     frame.m3__LoadAddr.markWriter(frame)
     ;
     frame.m3__Result.markWriter(frame)
     ;

     frame.m3__L266_Cl      := NEW(Closure,
                                   name    := "L266",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L266,
                                   text    := Text_m3__L266);

     CspSim.RegisterClosure(frame.m3__L266_Cl);

     frame.m3__L258_Cl      := NEW(Closure,
                                   name    := "L258",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L258,
                                   text    := Text_m3__L258);

     CspSim.RegisterClosure(frame.m3__L258_Cl);

     frame.m3__END_Cl       := NEW(Closure,
                                   name    := "END",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__END,
                                   text    := Text_m3__END);

     CspSim.RegisterClosure(frame.m3__END_Cl);

     frame.m3__L268_Cl      := NEW(Closure,
                                   name    := "L268",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L268,
                                   text    := Text_m3__L268);

     CspSim.RegisterClosure(frame.m3__L268_Cl);

     frame.m3__L264_Cl      := NEW(Closure,
                                   name    := "L264",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L264,
                                   text    := Text_m3__L264);

     CspSim.RegisterClosure(frame.m3__L264_Cl);

     frame.m3__L262_Cl      := NEW(Closure,
                                   name    := "L262",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L262,
                                   text    := Text_m3__L262);

     CspSim.RegisterClosure(frame.m3__L262_Cl);

     frame.m3__L260_Cl      := NEW(Closure,
                                   name    := "L260",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L260,
                                   text    := Text_m3__L260);

     CspSim.RegisterClosure(frame.m3__L260_Cl);

     frame.m3__L269_Cl      := NEW(Closure,
                                   name    := "L269",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__L269,
                                   text    := Text_m3__L269);

     CspSim.RegisterClosure(frame.m3__L269_Cl);

     frame.m3__START_Cl     := NEW(Closure,
                                   name    := "START",
                                   id      := Process.NextId(),
                                   frameId := frame.id,
                                   fr      := frame,
                                   frame   := frame,
                                   block   := Block_m3__START,
                                   text    := Text_m3__START);

     CspSim.RegisterClosure(frame.m3__START_Cl);

      RETURN frame
    END(*WITH*)
  END Build;


PROCEDURE Start(frame : Frame) = 
  BEGIN
     frame.m3__LoadAddr := CspChannel.CheckSurrogate(frame.m3__LoadAddr , frame)
     ;
     frame.m3__LoadData := CspChannel.CheckSurrogate(frame.m3__LoadData , frame)
     ;
     frame.m3__Result := CspChannel.CheckSurrogate(frame.m3__Result , frame)
     ;

    Scheduler.Schedule(frame.m3__START_Cl)
  END Start;

VAR Text_m3__START := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(83, CHAR), VAL(84, CHAR), VAL(65, CHAR), VAL(82, CHAR), VAL(84, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(97, CHAR), VAL(100, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(117, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(107, CHAR), VAL(95, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(107, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(95, CHAR), VAL(108, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(107, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(107, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(117, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(95, CHAR), VAL(119, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(116, CHAR), VAL(121, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(102, CHAR), VAL(105, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(100, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(116, CHAR), VAL(121, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(102, CHAR), VAL(105, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(100, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(115, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(109, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(99, CHAR), VAL(116, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(116, CHAR), VAL(121, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(102, CHAR), VAL(105, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(100, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(115, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(100, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(97, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(108, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(102, CHAR), VAL(110, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(114, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label START)
    (structdecl
        hilo_result
        (decl1 (id hi) (integer 0 0 32 ()) none ())
        (decl1 (id lo) (integer 0 0 32 ()) none ())
    )
    (structdecl
        load_result
        (decl1 (id value) (integer 0 0 32 ()) none ())
        (decl1 (id dest) (integer 0 0 5 ()) none ())
    )
    (structdecl
        jump_result
        (decl1 (id target) (integer 0 0 32 ()) none ())
        (decl1 (id link_val) (integer 0 0 32 ()) none ())
        (decl1 (id link_reg) (integer 0 0 5 ()) none ())
        (decl1 (id do_link) (integer 0 0 1 ()) none ())
    )
    (structdecl
        branch_result
        (decl1 (id taken) (integer 0 0 1 ()) none ())
        (decl1 (id target) (integer 0 0 32 ()) none ())
    )
    (structdecl
        alu_result
        (decl1 (id value) (integer 0 0 32 ()) none ())
        (decl1 (id dest) (integer 0 0 5 ()) none ())
        (decl1 (id reg_write) (integer 0 0 1 ()) none ())
        (decl1 (id exc_code) (integer 0 0 3 ()) none ())
    )
    (structdecl
        jtype_fields
        (decl1 (id op) (integer 0 0 6 ()) none ())
        (decl1 (id target) (integer 0 0 26 ()) none ())
    )
    (structdecl
        itype_fields
        (decl1 (id op) (integer 0 0 6 ()) none ())
        (decl1 (id rs) (integer 0 0 5 ()) none ())
        (decl1 (id rt) (integer 0 0 5 ()) none ())
        (decl1 (id imm) (integer 0 0 16 ()) none ())
    )
    (structdecl
        rtype_fields
        (decl1 (id op) (integer 0 0 6 ()) none ())
        (decl1 (id rs) (integer 0 0 5 ()) none ())
        (decl1 (id rt) (integer 0 0 5 ()) none ())
        (decl1 (id rd) (integer 0 0 5 ()) none ())
        (decl1 (id sa) (integer 0 0 5 ()) none ())
        (decl1 (id fn) (integer 0 0 6 ()) none ())
    )
    (assign (id pc) 0)
    (assign (id hi) 0)
    (assign (id lo) 0)
    (assign (id running) 0)
    (assign (id branch_pending) 0)
    (assign (id branch_target) 0)
    (assign (id pc) 0)
    (assign (id running) 1)
    (assign (id branch_pending) 0)
    (assign (id remove-do99) (id running))
    (assign (id do-not-done-remove-do98) (id remove-do99))
    (goto L269)
)

 *)

PROCEDURE Block_m3__START(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:START" , frame.name))
      END;
      BEGIN END;(*m3cws*)
      (* (structdecl hilo_result (decl1 (id hi) (integer 0 0 32 ()) none ()) (decl1 (id lo) (integer 0 0 32 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl load_result (decl1 (id value) (integer 0 0 32 ()) none ()) (decl1 (id dest) (integer 0 0 5 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl jump_result (decl1 (id target) (integer 0 0 32 ()) none ()) (decl1 (id link_val) (integer 0 0 32 ()) none ()) (decl1 (id link_reg) (integer 0 0 5 ()) none ()) (decl1 (id do_link) (integer 0 0 1 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl branch_result (decl1 (id taken) (integer 0 0 1 ()) none ()) (decl1 (id target) (integer 0 0 32 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl alu_result (decl1 (id value) (integer 0 0 32 ()) none ()) (decl1 (id dest) (integer 0 0 5 ()) none ()) (decl1 (id reg_write) (integer 0 0 1 ()) none ()) (decl1 (id exc_code) (integer 0 0 3 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl jtype_fields (decl1 (id op) (integer 0 0 6 ()) none ()) (decl1 (id target) (integer 0 0 26 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl itype_fields (decl1 (id op) (integer 0 0 6 ()) none ()) (decl1 (id rs) (integer 0 0 5 ()) none ()) (decl1 (id rt) (integer 0 0 5 ()) none ()) (decl1 (id imm) (integer 0 0 16 ()) none ())) *)

      BEGIN END;(*m3cws*)
      (* (structdecl rtype_fields (decl1 (id op) (integer 0 0 6 ()) none ()) (decl1 (id rs) (integer 0 0 5 ()) none ()) (decl1 (id rt) (integer 0 0 5 ()) none ()) (decl1 (id rd) (integer 0 0 5 ()) none ()) (decl1 (id sa) (integer 0 0 5 ()) none ()) (decl1 (id fn) (integer 0 0 6 ()) none ())) *)

      frame.m3__pc := 0;(*m3cws*)
      (* (assign (id pc) 0) *)

      frame.m3__hi := 0;(*m3cws*)
      (* (assign (id hi) 0) *)

      frame.m3__lo := 0;(*m3cws*)
      (* (assign (id lo) 0) *)

      frame.m3__running := 0;(*m3cws*)
      (* (assign (id running) 0) *)

      frame.m3__branch_95_pending := 0;(*m3cws*)
      (* (assign (id branch_pending) 0) *)

      frame.m3__branch_95_target := 0;(*m3cws*)
      (* (assign (id branch_target) 0) *)

      frame.m3__pc := 0;(*m3cws*)
      (* (assign (id pc) 0) *)

      frame.m3__running := 1;(*m3cws*)
      (* (assign (id running) 1) *)

      frame.m3__branch_95_pending := 0;(*m3cws*)
      (* (assign (id branch_pending) 0) *)

      frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
      (* (assign (id remove-do99) (id running)) *)

      frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
      (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

      Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
      (* (goto L269) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__START;(*m3wb*)

VAR Text_m3__L269 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(69, CHAR), VAL(78, CHAR), VAL(68, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L269)
    (local-if
        ((id do-not-done-remove-do98)
            (sequence
                (assign (id implement-local-if144) (not (id do-not-done-remove-do98)))
                (assign (id implement-local-if145) (id remove-do99))
                (local-if
                    ((id implement-local-if144)
                        (sequence
                            (assign (id remove-do99) (id running))
                            (assign (id do-not-done-remove-do98) (id remove-do99))
                            (goto L269)
                        )
                    )
                    ((id implement-local-if145)
                        (sequence
                            (assign (id instr) 0)
                            (assign (id op) 0)
                            (assign (id in_delay_slot) 0)
                            (assign (id exc_code) 0)
                            (assign (id in_delay_slot) (id branch_pending))
                            (assign (id implement-local-if100) (id branch_pending))
                            (local-if
                                ((id implement-local-if100)
                                    (sequence
                                        (assign (id branch_pending) 0)
                                        (assign (id exc_code) 0)
                                    )
                                )
                                (else
                                    (assign (id exc_code) 0)
                                )
                            )
                            (goto L258)
                        )
                    )
                )
            )
        )
        (else
            skip
        )
    )
    (goto END)
)

 *)

PROCEDURE Block_m3__L269(cl : Closure) : BOOLEAN =
  VAR
    m3__implement_45_local_45_if100          : UInt1.T (*(var1 (decl1 (id implement-local-if100) (integer #f #f 1 ()) none))*);
    m3__implement_45_local_45_if145          : UInt1.T (*(var1 (decl1 (id implement-local-if145) (integer #f #f 1 ()) none))*);
    m3__implement_45_local_45_if144          : UInt1.T (*(var1 (decl1 (id implement-local-if144) (integer #f #f 1 ()) none))*);
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L269" , frame.name))
      END;
      IF FALSE THEN
ELSIF ( frame.m3__do_45_not_45_done_45_remove_45_do98 # 0 ) THEN
        BEGIN
        m3__implement_45_local_45_if144 := (Word.And(Word.Not( frame.m3__do_45_not_45_done_45_remove_45_do98 ) , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id implement-local-if144) (not (id do-not-done-remove-do98))) *)

        m3__implement_45_local_45_if145 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id implement-local-if145) (id remove-do99)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if144 # 0 ) THEN
        BEGIN
        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if145 # 0 ) THEN
        BEGIN
        frame.m3__instr := 0;(*m3cws*)
        (* (assign (id instr) 0) *)

        frame.m3__op := 0;(*m3cws*)
        (* (assign (id op) 0) *)

        frame.m3__in_95_delay_95_slot := 0;(*m3cws*)
        (* (assign (id in_delay_slot) 0) *)

        frame.m3__exc_95_code := 0;(*m3cws*)
        (* (assign (id exc_code) 0) *)

        frame.m3__in_95_delay_95_slot := frame.m3__branch_95_pending;(*m3cws*)
        (* (assign (id in_delay_slot) (id branch_pending)) *)

        m3__implement_45_local_45_if100 := frame.m3__branch_95_pending;(*m3cws*)
        (* (assign (id implement-local-if100) (id branch_pending)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if100 # 0 ) THEN
        BEGIN
        frame.m3__branch_95_pending := 0;(*m3cws*)
        (* (assign (id branch_pending) 0) *)

        frame.m3__exc_95_code := 0;(*m3cws*)
        (* (assign (id exc_code) 0) *)

END
;(*m3cws*)
        (* (sequence (assign (id branch_pending) 0) (assign (id exc_code) 0)) *)

ELSE
        frame.m3__exc_95_code := 0;(*m3cws*)
        (* (assign (id exc_code) 0) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if100) (sequence (assign (id branch_pending) 0) (assign (id exc_code) 0))) (else (assign (id exc_code) 0))) *)

        Scheduler.Release (cl.frame.m3__L258_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L258) *)

END
;(*m3cws*)
        (* (sequence (assign (id instr) 0) (assign (id op) 0) (assign (id in_delay_slot) 0) (assign (id exc_code) 0) (assign (id in_delay_slot) (id branch_pending)) (assign (id implement-local-if100) (id branch_pending)) (local-if ((id implement-local-if100) (sequence (assign (id branch_pending) 0) (assign (id exc_code) 0))) (else (assign (id exc_code) 0))) (goto L258)) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if144) (sequence (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if145) (sequence (assign (id instr) 0) (assign (id op) 0) (assign (id in_delay_slot) 0) (assign (id exc_code) 0) (assign (id in_delay_slot) (id branch_pending)) (assign (id implement-local-if100) (id branch_pending)) (local-if ((id implement-local-if100) (sequence (assign (id branch_pending) 0) (assign (id exc_code) 0))) (else (assign (id exc_code) 0))) (goto L258)))) *)

END
;(*m3cws*)
        (* (sequence (assign (id implement-local-if144) (not (id do-not-done-remove-do98))) (assign (id implement-local-if145) (id remove-do99)) (local-if ((id implement-local-if144) (sequence (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if145) (sequence (assign (id instr) 0) (assign (id op) 0) (assign (id in_delay_slot) 0) (assign (id exc_code) 0) (assign (id in_delay_slot) (id branch_pending)) (assign (id implement-local-if100) (id branch_pending)) (local-if ((id implement-local-if100) (sequence (assign (id branch_pending) 0) (assign (id exc_code) 0))) (else (assign (id exc_code) 0))) (goto L258))))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
      (* (local-if ((id do-not-done-remove-do98) (sequence (assign (id implement-local-if144) (not (id do-not-done-remove-do98))) (assign (id implement-local-if145) (id remove-do99)) (local-if ((id implement-local-if144) (sequence (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if145) (sequence (assign (id instr) 0) (assign (id op) 0) (assign (id in_delay_slot) 0) (assign (id exc_code) 0) (assign (id in_delay_slot) (id branch_pending)) (assign (id implement-local-if100) (id branch_pending)) (local-if ((id implement-local-if100) (sequence (assign (id branch_pending) 0) (assign (id exc_code) 0))) (else (assign (id exc_code) 0))) (goto L258)))))) (else skip)) *)

      Scheduler.Release (cl.frame.m3__END_Cl); RETURN TRUE;(*m3cws*)
      (* (goto END) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L269;(*m3wb*)

VAR Text_m3__L260 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(118, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(111, CHAR), VAL(97, CHAR), VAL(100, CHAR), VAL(68, CHAR), VAL(97, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(57, CHAR), VAL(48, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(111, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(42, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(42, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(42, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(47, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(37, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(47, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(37, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(113, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(95, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(45, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(47, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(37, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(114, CHAR), VAL(116, CHAR), VAL(121, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(106, CHAR), VAL(117, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(105, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(106, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(97, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(108, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(101, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(105, CHAR), VAL(116, CHAR), VAL(121, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(51, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(115, CHAR), VAL(116, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(50, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(54, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(61, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(50, CHAR), VAL(52, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(62, CHAR), VAL(62, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(105, CHAR), VAL(45, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(51, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(51, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(45, CHAR), VAL(97, CHAR), VAL(99, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(55, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(49, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(115, CHAR), VAL(107, CHAR), VAL(105, CHAR), VAL(112, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(69, CHAR), VAL(78, CHAR), VAL(68, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L260)
    (recv (id LoadData) (id instr))
    (assign (id ri_tmp) (id instr))
    (assign (id run-pass-temp35) (>> (id ri_tmp) 26))
    (assign (id op) (& (id run-pass-temp35) 63))
    (assign (id implement-local-if134) (!= (id exc_code) 0))
    (assign (id run-pass-temp169) (>> 1 (id op)))
    (assign (id run-pass-temp168) (& (id run-pass-temp169) 1))
    (assign (id implement-local-if135) (!= (id run-pass-temp168) 0))
    (assign (id run-pass-temp171) (>> 242 (id op)))
    (assign (id run-pass-temp170) (& (id run-pass-temp171) 1))
    (assign (id implement-local-if136) (!= (id run-pass-temp170) 0))
    (assign (id run-pass-temp173) (>> 12 (id op)))
    (assign (id run-pass-temp172) (& (id run-pass-temp173) 1))
    (assign (id implement-local-if137) (!= (id run-pass-temp172) 0))
    (assign (id run-pass-temp175) (>> 253403070464 (id op)))
    (assign (id run-pass-temp174) (& (id run-pass-temp175) 1))
    (assign (id implement-local-if138) (!= (id run-pass-temp174) 0))
    (assign (id run-pass-temp177) (>> 12094627905536 (id op)))
    (assign (id run-pass-temp176) (& (id run-pass-temp177) 1))
    (assign (id implement-local-if139) (!= (id run-pass-temp176) 0))
    (assign (id run-pass-temp179) (>> 65024 (id op)))
    (assign (id run-pass-temp178) (& (id run-pass-temp179) 1))
    (assign (id implement-local-if140) (!= (id run-pass-temp178) 0))
    (assign (id implement-local-if141) (== (id op) 16))
    (local-if
        ((id implement-local-if134)
            (sequence
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if135)
            (sequence
                (assign (id ar-uniquify-temp2) 0)
                (assign (id ri-uniquify-temp0) (id instr))
                (assign (id run-pass-temp180) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if117) (== (id run-pass-temp180) 8))
                (assign (id run-pass-temp181) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if118) (== (id run-pass-temp181) 9))
                (assign (id run-pass-temp182) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if119) (== (id run-pass-temp182) 24))
                (assign (id run-pass-temp183) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if120) (== (id run-pass-temp183) 25))
                (assign (id run-pass-temp184) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if121) (== (id run-pass-temp184) 26))
                (assign (id run-pass-temp185) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if122) (== (id run-pass-temp185) 27))
                (assign (id run-pass-temp186) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if123) (== (id run-pass-temp186) 16))
                (assign (id run-pass-temp187) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if124) (== (id run-pass-temp187) 18))
                (assign (id run-pass-temp188) (& (id ri-uniquify-temp0) 63))
                (assign (id implement-local-if125) (== (id run-pass-temp188) 12))
                (local-if
                    ((id implement-local-if117)
                        (sequence
                            (assign (id branch_pending) 1)
                            (assign (id run-pass-temp36) (>> (id ri-uniquify-temp0) 21))
                            (assign (id run-pass-temp18) (& (id run-pass-temp36) 31))
                            (assign (id branch_target) (array-access (id reg) (id run-pass-temp18)))
                        )
                    )
                    ((id implement-local-if118)
                        (sequence
                            (assign (id branch_pending) 1)
                            (assign (id run-pass-temp37) (>> (id ri-uniquify-temp0) 21))
                            (assign (id run-pass-temp19) (& (id run-pass-temp37) 31))
                            (assign (id branch_target) (array-access (id reg) (id run-pass-temp19)))
                            (assign (id run-pass-temp190) (>> (id ri-uniquify-temp0) 11))
                            (assign (id run-pass-temp189) (& (id run-pass-temp190) 31))
                            (assign (id implement-local-if101) (!= (id run-pass-temp189) 0))
                            (local-if
                                ((id implement-local-if101)
                                    (sequence
                                        (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11))
                                        (assign (id run-pass-temp20) (& (id run-pass-temp38) 31))
                                        (assign (id run-pass-temp39) (+ (id pc) 8))
                                        (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295))
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    ((id implement-local-if119)
                        (sequence
                            (assign (id prod-uniquify-temp16) 0)
                            (assign (id a_neg-uniquify-temp14) 0)
                            (assign (id b_neg-uniquify-temp12) 0)
                            (assign (id a_abs-uniquify-temp10) 0)
                            (assign (id b_abs-uniquify-temp8) 0)
                            (assign (id run-pass-temp191) (>> (id ri-uniquify-temp0) 21))
                            (assign (id run-pass-temp146) (& (id run-pass-temp191) 31))
                            (assign (id run-pass-temp40) (array-access (id reg) (id run-pass-temp146)))
                            (assign (id a_neg-uniquify-temp14) (>= (id run-pass-temp40) 2147483648))
                            (assign (id run-pass-temp192) (>> (id ri-uniquify-temp0) 16))
                            (assign (id run-pass-temp147) (& (id run-pass-temp192) 31))
                            (assign (id run-pass-temp41) (array-access (id reg) (id run-pass-temp147)))
                            (assign (id b_neg-uniquify-temp12) (>= (id run-pass-temp41) 2147483648))
                            (assign (id implement-local-if102) (id a_neg-uniquify-temp14))
                            (local-if
                                ((id implement-local-if102)
                                    (sequence
                                        (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21))
                                        (assign (id run-pass-temp148) (& (id run-pass-temp193) 31))
                                        (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148)))
                                        (assign (id run-pass-temp42) (- 0 (id run-pass-temp43)))
                                        (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295))
                                        (assign (id implement-local-if103) (id b_neg-uniquify-temp12))
                                        (local-if
                                            ((id implement-local-if103)
                                                (sequence
                                                    (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16))
                                                    (assign (id run-pass-temp149) (& (id run-pass-temp194) 31))
                                                    (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149)))
                                                    (assign (id run-pass-temp45) (- 0 (id run-pass-temp46)))
                                                    (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295))
                                                )
                                            )
                                            (else
                                                (sequence
                                                    (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16))
                                                    (assign (id run-pass-temp22) (& (id run-pass-temp47) 31))
                                                    (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))
                                                )
                                            )
                                        )
                                        (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8)))
                                        (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12)))
                                        (local-if
                                            ((id implement-local-if104)
                                                (sequence
                                                    (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16)))
                                                    (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615))
                                                )
                                            )
                                            (else
                                                skip
                                            )
                                        )
                                        (assign (id lo) (& (id prod-uniquify-temp16) 4294967295))
                                        (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32))
                                        (assign (id hi) (& (id run-pass-temp49) 4294967295))
                                    )
                                )
                                (else
                                    (sequence
                                        (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21))
                                        (assign (id run-pass-temp21) (& (id run-pass-temp44) 31))
                                        (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21)))
                                        (assign (id implement-local-if103) (id b_neg-uniquify-temp12))
                                        (local-if
                                            ((id implement-local-if103)
                                                (sequence
                                                    (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16))
                                                    (assign (id run-pass-temp149) (& (id run-pass-temp194) 31))
                                                    (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149)))
                                                    (assign (id run-pass-temp45) (- 0 (id run-pass-temp46)))
                                                    (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295))
                                                )
                                            )
                                            (else
                                                (sequence
                                                    (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16))
                                                    (assign (id run-pass-temp22) (& (id run-pass-temp47) 31))
                                                    (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))
                                                )
                                            )
                                        )
                                        (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8)))
                                        (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12)))
                                        (local-if
                                            ((id implement-local-if104)
                                                (sequence
                                                    (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16)))
                                                    (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615))
                                                )
                                            )
                                            (else
                                                skip
                                            )
                                        )
                                        (assign (id lo) (& (id prod-uniquify-temp16) 4294967295))
                                        (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32))
                                        (assign (id hi) (& (id run-pass-temp49) 4294967295))
                                    )
                                )
                            )
                        )
                    )
                    ((id implement-local-if120)
                        (sequence
                            (assign (id prod-uniquify-temp17) 0)
                            (assign (id run-pass-temp195) (>> (id ri-uniquify-temp0) 21))
                            (assign (id run-pass-temp150) (& (id run-pass-temp195) 31))
                            (assign (id run-pass-temp50) (array-access (id reg) (id run-pass-temp150)))
                            (assign (id run-pass-temp196) (>> (id ri-uniquify-temp0) 16))
                            (assign (id run-pass-temp151) (& (id run-pass-temp196) 31))
                            (assign (id run-pass-temp51) (array-access (id reg) (id run-pass-temp151)))
                            (assign (id prod-uniquify-temp17) ( * (id run-pass-temp50) (id run-pass-temp51)))
                            (assign (id lo) (& (id prod-uniquify-temp17) 4294967295))
                            (assign (id run-pass-temp52) (>> (id prod-uniquify-temp17) 32))
                            (assign (id hi) (& (id run-pass-temp52) 4294967295))
                        )
                    )
                    ((id implement-local-if121)
                        (sequence
                            (assign (id run-pass-temp251) (>> (id ri-uniquify-temp0) 16))
                            (assign (id run-pass-temp249) (& (id run-pass-temp251) 31))
                            (assign (id run-pass-temp197) (array-access (id reg) (id run-pass-temp249)))
                            (assign (id implement-local-if109) (!= (id run-pass-temp197) 0))
                            (local-if
                                ((id implement-local-if109)
                                    (sequence
                                        (assign (id a_neg-uniquify-temp15) 0)
                                        (assign (id b_neg-uniquify-temp13) 0)
                                        (assign (id a_abs-uniquify-temp11) 0)
                                        (assign (id b_abs-uniquify-temp9) 0)
                                        (assign (id q) 0)
                                        (assign (id r) 0)
                                        (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21))
                                        (assign (id run-pass-temp152) (& (id run-pass-temp198) 31))
                                        (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152)))
                                        (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648))
                                        (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16))
                                        (assign (id run-pass-temp153) (& (id run-pass-temp199) 31))
                                        (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153)))
                                        (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648))
                                        (assign (id implement-local-if105) (id a_neg-uniquify-temp15))
                                        (local-if
                                            ((id implement-local-if105)
                                                (sequence
                                                    (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21))
                                                    (assign (id run-pass-temp154) (& (id run-pass-temp200) 31))
                                                    (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154)))
                                                    (assign (id run-pass-temp55) (- 0 (id run-pass-temp56)))
                                                    (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295))
                                                    (assign (id implement-local-if106) (id b_neg-uniquify-temp13))
                                                    (local-if
                                                        ((id implement-local-if106)
                                                            (sequence
                                                                (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16))
                                                                (assign (id run-pass-temp155) (& (id run-pass-temp201) 31))
                                                                (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155)))
                                                                (assign (id run-pass-temp58) (- 0 (id run-pass-temp59)))
                                                                (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295))
                                                            )
                                                        )
                                                        (else
                                                            (sequence
                                                                (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16))
                                                                (assign (id run-pass-temp24) (& (id run-pass-temp60) 31))
                                                                (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))
                                                            )
                                                        )
                                                    )
                                                    (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9)))
                                                    (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9)))
                                                    (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13)))
                                                    (local-if
                                                        ((id implement-local-if107)
                                                            (sequence
                                                                (assign (id run-pass-temp61) (- 0 (id q)))
                                                                (assign (id lo) (& (id run-pass-temp61) 4294967295))
                                                            )
                                                        )
                                                        (else
                                                            (assign (id lo) (id q))
                                                        )
                                                    )
                                                    (assign (id implement-local-if108) (id a_neg-uniquify-temp15))
                                                    (local-if
                                                        ((id implement-local-if108)
                                                            (sequence
                                                                (assign (id run-pass-temp62) (- 0 (id r)))
                                                                (assign (id hi) (& (id run-pass-temp62) 4294967295))
                                                            )
                                                        )
                                                        (else
                                                            (assign (id hi) (id r))
                                                        )
                                                    )
                                                )
                                            )
                                            (else
                                                (sequence
                                                    (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21))
                                                    (assign (id run-pass-temp23) (& (id run-pass-temp57) 31))
                                                    (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23)))
                                                    (assign (id implement-local-if106) (id b_neg-uniquify-temp13))
                                                    (local-if
                                                        ((id implement-local-if106)
                                                            (sequence
                                                                (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16))
                                                                (assign (id run-pass-temp155) (& (id run-pass-temp201) 31))
                                                                (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155)))
                                                                (assign (id run-pass-temp58) (- 0 (id run-pass-temp59)))
                                                                (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295))
                                                            )
                                                        )
                                                        (else
                                                            (sequence
                                                                (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16))
                                                                (assign (id run-pass-temp24) (& (id run-pass-temp60) 31))
                                                                (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))
                                                            )
                                                        )
                                                    )
                                                    (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9)))
                                                    (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9)))
                                                    (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13)))
                                                    (local-if
                                                        ((id implement-local-if107)
                                                            (sequence
                                                                (assign (id run-pass-temp61) (- 0 (id q)))
                                                                (assign (id lo) (& (id run-pass-temp61) 4294967295))
                                                            )
                                                        )
                                                        (else
                                                            (assign (id lo) (id q))
                                                        )
                                                    )
                                                    (assign (id implement-local-if108) (id a_neg-uniquify-temp15))
                                                    (local-if
                                                        ((id implement-local-if108)
                                                            (sequence
                                                                (assign (id run-pass-temp62) (- 0 (id r)))
                                                                (assign (id hi) (& (id run-pass-temp62) 4294967295))
                                                            )
                                                        )
                                                        (else
                                                            (assign (id hi) (id r))
                                                        )
                                                    )
                                                )
                                            )
                                        )
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    ((id implement-local-if122)
                        (sequence
                            (assign (id run-pass-temp252) (>> (id ri-uniquify-temp0) 16))
                            (assign (id run-pass-temp250) (& (id run-pass-temp252) 31))
                            (assign (id run-pass-temp202) (array-access (id reg) (id run-pass-temp250)))
                            (assign (id implement-local-if110) (!= (id run-pass-temp202) 0))
                            (local-if
                                ((id implement-local-if110)
                                    (sequence
                                        (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21))
                                        (assign (id run-pass-temp156) (& (id run-pass-temp203) 31))
                                        (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156)))
                                        (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16))
                                        (assign (id run-pass-temp157) (& (id run-pass-temp204) 31))
                                        (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157)))
                                        (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64)))
                                        (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21))
                                        (assign (id run-pass-temp158) (& (id run-pass-temp205) 31))
                                        (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158)))
                                        (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16))
                                        (assign (id run-pass-temp159) (& (id run-pass-temp206) 31))
                                        (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159)))
                                        (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66)))
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    ((id implement-local-if123)
                        (sequence
                            (assign (id run-pass-temp208) (>> (id ri-uniquify-temp0) 11))
                            (assign (id run-pass-temp207) (& (id run-pass-temp208) 31))
                            (assign (id implement-local-if111) (!= (id run-pass-temp207) 0))
                            (local-if
                                ((id implement-local-if111)
                                    (sequence
                                        (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11))
                                        (assign (id run-pass-temp25) (& (id run-pass-temp67) 31))
                                        (assign (array-access (id reg) (id run-pass-temp25)) (id hi))
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    ((id implement-local-if124)
                        (sequence
                            (assign (id run-pass-temp210) (>> (id ri-uniquify-temp0) 11))
                            (assign (id run-pass-temp209) (& (id run-pass-temp210) 31))
                            (assign (id implement-local-if112) (!= (id run-pass-temp209) 0))
                            (local-if
                                ((id implement-local-if112)
                                    (sequence
                                        (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11))
                                        (assign (id run-pass-temp26) (& (id run-pass-temp68) 31))
                                        (assign (array-access (id reg) (id run-pass-temp26)) (id lo))
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    ((id implement-local-if125)
                        (sequence
                            (assign (id run-pass-temp211) (array-access (id reg) 2))
                            (assign (id implement-local-if113) (== (id run-pass-temp211) 1))
                            (assign (id run-pass-temp212) (array-access (id reg) 2))
                            (assign (id implement-local-if114) (== (id run-pass-temp212) 11))
                            (assign (id run-pass-temp213) (array-access (id reg) 2))
                            (assign (id implement-local-if115) (== (id run-pass-temp213) 10))
                            (local-if
                                ((id implement-local-if113)
                                    (sequence
                                        (assign (id run-pass-temp90) (array-access (id reg) 4))
                                        (goto L262)
                                    )
                                )
                                ((id implement-local-if114)
                                    (sequence
                                        (assign (id run-pass-temp91) (array-access (id reg) 4))
                                        (goto L264)
                                    )
                                )
                                ((id implement-local-if115)
                                    (sequence
                                        (assign (id run-pass-temp92) (array-access (id reg) 4))
                                        (goto L266)
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp214) (>> (id ri-uniquify-temp0) 16))
                            (assign (id run-pass-temp160) (& (id run-pass-temp214) 31))
                            (assign (id run-pass-temp70) (array-access (id reg) (id run-pass-temp160)))
                            (assign (id run-pass-temp215) (>> (id ri-uniquify-temp0) 21))
                            (assign (id run-pass-temp161) (& (id run-pass-temp215) 31))
                            (assign (id run-pass-temp69) (array-access (id reg) (id run-pass-temp161)))
                            (assign (id ar-uniquify-temp2) (proc-call exec_rtype (id ri-uniquify-temp0) (id run-pass-temp69) (id run-pass-temp70)))
                            (assign (id exc_code) (& (id ar-uniquify-temp2) 7))
                            (assign (id run-pass-temp220) (>> (id ar-uniquify-temp2) 3))
                            (assign (id run-pass-temp218) (& (id run-pass-temp220) 1))
                            (assign (id run-pass-temp222) (>> (id ar-uniquify-temp2) 4))
                            (assign (id run-pass-temp221) (& (id run-pass-temp222) 31))
                            (assign (id run-pass-temp219) (!= (id run-pass-temp221) 0))
                            (assign (id run-pass-temp216) (& (id run-pass-temp218) (id run-pass-temp219)))
                            (assign (id run-pass-temp217) (== (id exc_code) 0))
                            (assign (id implement-local-if116) (& (id run-pass-temp216) (id run-pass-temp217)))
                            (local-if
                                ((id implement-local-if116)
                                    (sequence
                                        (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4))
                                        (assign (id run-pass-temp27) (& (id run-pass-temp71) 31))
                                        (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9))
                                        (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295))
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if136)
            (sequence
                (assign (id ii-uniquify-temp4) (id instr))
                (assign (id run-pass-temp223) (>> (id ii-uniquify-temp4) 16))
                (assign (id run-pass-temp162) (& (id run-pass-temp223) 31))
                (assign (id run-pass-temp74) (array-access (id reg) (id run-pass-temp162)))
                (assign (id run-pass-temp224) (>> (id ii-uniquify-temp4) 21))
                (assign (id run-pass-temp163) (& (id run-pass-temp224) 31))
                (assign (id run-pass-temp73) (array-access (id reg) (id run-pass-temp163)))
                (assign (id br) (proc-call exec_branch (id ii-uniquify-temp4) (id run-pass-temp73) (id run-pass-temp74) (id pc)))
                (assign (id run-pass-temp225) (>> (id br) 32))
                (assign (id implement-local-if126) (& (id run-pass-temp225) 1))
                (local-if
                    ((id implement-local-if126)
                        (sequence
                            (assign (id branch_pending) 1)
                            (assign (id branch_target) (& (id br) 4294967295))
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if137)
            (sequence
                (assign (id ji) (id instr))
                (assign (id jr) (proc-call exec_jump (id ji) (id pc)))
                (assign (id branch_pending) 1)
                (assign (id run-pass-temp75) (>> (id jr) 38))
                (assign (id branch_target) (& (id run-pass-temp75) 4294967295))
                (assign (id run-pass-temp226) (& (id jr) 1))
                (assign (id run-pass-temp229) (>> (id jr) 1))
                (assign (id run-pass-temp228) (& (id run-pass-temp229) 31))
                (assign (id run-pass-temp227) (!= (id run-pass-temp228) 0))
                (assign (id implement-local-if127) (& (id run-pass-temp226) (id run-pass-temp227)))
                (local-if
                    ((id implement-local-if127)
                        (sequence
                            (assign (id run-pass-temp76) (>> (id jr) 1))
                            (assign (id run-pass-temp28) (& (id run-pass-temp76) 31))
                            (assign (id run-pass-temp77) (>> (id jr) 6))
                            (assign (array-access (id reg) (id run-pass-temp28)) (& (id run-pass-temp77) 4294967295))
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if138)
            (sequence
                (assign (id ii-uniquify-temp5) (id instr))
                (assign (id run-pass-temp230) (>> (id ii-uniquify-temp5) 21))
                (assign (id run-pass-temp164) (& (id run-pass-temp230) 31))
                (assign (id run-pass-temp78) (array-access (id reg) (id run-pass-temp164)))
                (assign (id lr) (proc-call exec_load (id ii-uniquify-temp5) (id run-pass-temp78) (id mem)))
                (assign (id run-pass-temp231) (& (id lr) 31))
                (assign (id implement-local-if128) (!= (id run-pass-temp231) 0))
                (local-if
                    ((id implement-local-if128)
                        (sequence
                            (assign (id run-pass-temp29) (& (id lr) 31))
                            (assign (id run-pass-temp79) (>> (id lr) 5))
                            (assign (array-access (id reg) (id run-pass-temp29)) (& (id run-pass-temp79) 4294967295))
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if139)
            (sequence
                (assign (id ii-uniquify-temp6) (id instr))
                (assign (id run-pass-temp232) (>> (id ii-uniquify-temp6) 16))
                (assign (id run-pass-temp165) (& (id run-pass-temp232) 31))
                (assign (id run-pass-temp95) (array-access (id reg) (id run-pass-temp165)))
                (assign (id run-pass-temp233) (>> (id ii-uniquify-temp6) 21))
                (assign (id run-pass-temp166) (& (id run-pass-temp233) 31))
                (assign (id run-pass-temp94) (array-access (id reg) (id run-pass-temp166)))
                (eval
                    (proc-call
                        exec_store
                        (id ii-uniquify-temp6)
                        (id run-pass-temp94)
                        (id run-pass-temp95)
                        (id mem)
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if140)
            (sequence
                (assign (id ii-uniquify-temp7) (id instr))
                (assign (id run-pass-temp234) (>> (id ii-uniquify-temp7) 21))
                (assign (id run-pass-temp167) (& (id run-pass-temp234) 31))
                (assign (id run-pass-temp80) (array-access (id reg) (id run-pass-temp167)))
                (assign (id ar-uniquify-temp3) (proc-call exec_itype (id ii-uniquify-temp7) (id run-pass-temp80)))
                (assign (id run-pass-temp237) (>> (id ar-uniquify-temp3) 3))
                (assign (id run-pass-temp235) (& (id run-pass-temp237) 1))
                (assign (id run-pass-temp239) (>> (id ar-uniquify-temp3) 4))
                (assign (id run-pass-temp238) (& (id run-pass-temp239) 31))
                (assign (id run-pass-temp236) (!= (id run-pass-temp238) 0))
                (assign (id implement-local-if129) (& (id run-pass-temp235) (id run-pass-temp236)))
                (local-if
                    ((id implement-local-if129)
                        (sequence
                            (assign (id run-pass-temp81) (>> (id ar-uniquify-temp3) 4))
                            (assign (id run-pass-temp30) (& (id run-pass-temp81) 31))
                            (assign (id run-pass-temp82) (>> (id ar-uniquify-temp3) 9))
                            (assign (array-access (id reg) (id run-pass-temp30)) (& (id run-pass-temp82) 4294967295))
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        ((id implement-local-if141)
            (sequence
                (assign (id ri-uniquify-temp1) (id instr))
                (assign (id run-pass-temp241) (>> (id ri-uniquify-temp1) 21))
                (assign (id run-pass-temp240) (& (id run-pass-temp241) 31))
                (assign (id implement-local-if131) (== (id run-pass-temp240) 0))
                (assign (id run-pass-temp243) (>> (id ri-uniquify-temp1) 21))
                (assign (id run-pass-temp242) (& (id run-pass-temp243) 31))
                (assign (id implement-local-if132) (== (id run-pass-temp242) 4))
                (assign (id run-pass-temp244) (& (id ri-uniquify-temp1) 63))
                (assign (id implement-local-if133) (== (id run-pass-temp244) 16))
                (local-if
                    ((id implement-local-if131)
                        (sequence
                            (assign (id run-pass-temp246) (>> (id ri-uniquify-temp1) 16))
                            (assign (id run-pass-temp245) (& (id run-pass-temp246) 31))
                            (assign (id implement-local-if130) (!= (id run-pass-temp245) 0))
                            (local-if
                                ((id implement-local-if130)
                                    (sequence
                                        (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11))
                                        (assign (id run-pass-temp32) (& (id run-pass-temp83) 31))
                                        (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16))
                                        (assign (id run-pass-temp31) (& (id run-pass-temp84) 31))
                                        (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32)))
                                    )
                                )
                                (else
                                    skip
                                )
                            )
                        )
                    )
                    ((id implement-local-if132)
                        (sequence
                            (assign (id run-pass-temp85) (>> (id ri-uniquify-temp1) 16))
                            (assign (id run-pass-temp34) (& (id run-pass-temp85) 31))
                            (assign (id run-pass-temp86) (>> (id ri-uniquify-temp1) 11))
                            (assign (id run-pass-temp33) (& (id run-pass-temp86) 31))
                            (assign (array-access (id cp0) (id run-pass-temp33)) (array-access (id reg) (id run-pass-temp34)))
                        )
                    )
                    ((id implement-local-if133)
                        (sequence
                            (assign (id run-pass-temp87) (array-access (id cp0) 12))
                            (assign (array-access (id cp0) 12) (& (id run-pass-temp87) 4294967293))
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        (else
            (sequence
                (assign (id exc_code) 10)
                (assign (id implement-local-if142) (!= (id exc_code) 0))
                (local-if
                    ((id implement-local-if142)
                        (eval
                            (proc-call
                                handle_exception
                                (id exc_code)
                                (id pc)
                                (id in_delay_slot)
                                (id cp0)
                                (id branch_pending)
                                (id branch_target)
                            )
                        )
                    )
                    (else
                        skip
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
    )
    (goto END)
)

 *)

PROCEDURE Block_m3__L260(cl : Closure) : BOOLEAN =
  VAR
    m3__run_45_pass_45_temp87                : UInt33.T (*(var1 (decl1 (id run-pass-temp87) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp33                : UInt23.T (*(var1 (decl1 (id run-pass-temp33) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp86                : UInt22.T (*(var1 (decl1 (id run-pass-temp86) (integer #f #f 22 ()) none))*);
    m3__run_45_pass_45_temp34                : UInt18.T (*(var1 (decl1 (id run-pass-temp34) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp85                : UInt17.T (*(var1 (decl1 (id run-pass-temp85) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp31                : UInt18.T (*(var1 (decl1 (id run-pass-temp31) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp84                : UInt17.T (*(var1 (decl1 (id run-pass-temp84) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp32                : UInt23.T (*(var1 (decl1 (id run-pass-temp32) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp83                : UInt22.T (*(var1 (decl1 (id run-pass-temp83) (integer #f #f 22 ()) none))*);
    m3__implement_45_local_45_if130          : UInt1.T (*(var1 (decl1 (id implement-local-if130) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp245               : UInt18.T (*(var1 (decl1 (id run-pass-temp245) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp246               : UInt17.T (*(var1 (decl1 (id run-pass-temp246) (integer #f #f 17 ()) none))*);
    m3__implement_45_local_45_if133          : UInt1.T (*(var1 (decl1 (id implement-local-if133) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp244               : UInt34.T (*(var1 (decl1 (id run-pass-temp244) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if132          : UInt1.T (*(var1 (decl1 (id implement-local-if132) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp242               : UInt13.T (*(var1 (decl1 (id run-pass-temp242) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp243               : UInt12.T (*(var1 (decl1 (id run-pass-temp243) (integer #f #f 12 ()) none))*);
    m3__implement_45_local_45_if131          : UInt1.T (*(var1 (decl1 (id implement-local-if131) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp240               : UInt13.T (*(var1 (decl1 (id run-pass-temp240) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp241               : UInt12.T (*(var1 (decl1 (id run-pass-temp241) (integer #f #f 12 ()) none))*);
    m3__ri_45_uniquify_45_temp1              : UInt33.T (*(var1 (decl1 (id ri-uniquify-temp1) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp82                : UInt33.T (*(var1 (decl1 (id run-pass-temp82) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp30                : UInt39.T (*(var1 (decl1 (id run-pass-temp30) (integer #f #f 39 ()) none))*);
    m3__run_45_pass_45_temp81                : UInt38.T (*(var1 (decl1 (id run-pass-temp81) (integer #f #f 38 ()) none))*);
    m3__implement_45_local_45_if129          : UInt1.T (*(var1 (decl1 (id implement-local-if129) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp236               : UInt1.T (*(var1 (decl1 (id run-pass-temp236) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp238               : UInt39.T (*(var1 (decl1 (id run-pass-temp238) (integer #f #f 39 ()) none))*);
    m3__run_45_pass_45_temp239               : UInt38.T (*(var1 (decl1 (id run-pass-temp239) (integer #f #f 38 ()) none))*);
    m3__run_45_pass_45_temp235               : UInt40.T (*(var1 (decl1 (id run-pass-temp235) (integer #f #f 40 ()) none))*);
    m3__run_45_pass_45_temp237               : UInt39.T (*(var1 (decl1 (id run-pass-temp237) (integer #f #f 39 ()) none))*);
    m3__ar_45_uniquify_45_temp3              : UInt42.T (*(var1 (decl1 (id ar-uniquify-temp3) (integer #f #f 42 ()) none))*);
    m3__run_45_pass_45_temp80                : UInt33.T (*(var1 (decl1 (id run-pass-temp80) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp167               : UInt13.T (*(var1 (decl1 (id run-pass-temp167) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp234               : UInt12.T (*(var1 (decl1 (id run-pass-temp234) (integer #f #f 12 ()) none))*);
    m3__ii_45_uniquify_45_temp7              : UInt33.T (*(var1 (decl1 (id ii-uniquify-temp7) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp94                : UInt33.T (*(var1 (decl1 (id run-pass-temp94) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp166               : UInt13.T (*(var1 (decl1 (id run-pass-temp166) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp233               : UInt12.T (*(var1 (decl1 (id run-pass-temp233) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp95                : UInt33.T (*(var1 (decl1 (id run-pass-temp95) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp165               : UInt18.T (*(var1 (decl1 (id run-pass-temp165) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp232               : UInt17.T (*(var1 (decl1 (id run-pass-temp232) (integer #f #f 17 ()) none))*);
    m3__ii_45_uniquify_45_temp6              : UInt33.T (*(var1 (decl1 (id ii-uniquify-temp6) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp79                : UInt33.T (*(var1 (decl1 (id run-pass-temp79) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp29                : UInt39.T (*(var1 (decl1 (id run-pass-temp29) (integer #f #f 39 ()) none))*);
    m3__implement_45_local_45_if128          : UInt1.T (*(var1 (decl1 (id implement-local-if128) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp231               : UInt39.T (*(var1 (decl1 (id run-pass-temp231) (integer #f #f 39 ()) none))*);
    m3__lr                                   : UInt38.T (*(var1 (decl1 (id lr) (integer #f #f 38 ()) none))*);
    m3__run_45_pass_45_temp78                : UInt33.T (*(var1 (decl1 (id run-pass-temp78) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp164               : UInt13.T (*(var1 (decl1 (id run-pass-temp164) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp230               : UInt12.T (*(var1 (decl1 (id run-pass-temp230) (integer #f #f 12 ()) none))*);
    m3__ii_45_uniquify_45_temp5              : UInt33.T (*(var1 (decl1 (id ii-uniquify-temp5) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if127          : UInt1.T (*(var1 (decl1 (id implement-local-if127) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp227               : UInt1.T (*(var1 (decl1 (id run-pass-temp227) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp75                : UInt33.T (*(var1 (decl1 (id run-pass-temp75) (integer #f #f 33 ()) none))*);
    m3__ji                                   : UInt33.T (*(var1 (decl1 (id ji) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if126          : UInt1.T (*(var1 (decl1 (id implement-local-if126) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp225               : UInt2.T (*(var1 (decl1 (id run-pass-temp225) (integer #f #f 2 ()) none))*);
    m3__br                                   : UInt34.T (*(var1 (decl1 (id br) (integer #f #f 34 ()) none))*);
    m3__run_45_pass_45_temp73                : UInt33.T (*(var1 (decl1 (id run-pass-temp73) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp163               : UInt13.T (*(var1 (decl1 (id run-pass-temp163) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp224               : UInt12.T (*(var1 (decl1 (id run-pass-temp224) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp74                : UInt33.T (*(var1 (decl1 (id run-pass-temp74) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp162               : UInt18.T (*(var1 (decl1 (id run-pass-temp162) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp223               : UInt17.T (*(var1 (decl1 (id run-pass-temp223) (integer #f #f 17 ()) none))*);
    m3__ii_45_uniquify_45_temp4              : UInt33.T (*(var1 (decl1 (id ii-uniquify-temp4) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp72                : UInt33.T (*(var1 (decl1 (id run-pass-temp72) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp27                : UInt39.T (*(var1 (decl1 (id run-pass-temp27) (integer #f #f 39 ()) none))*);
    m3__run_45_pass_45_temp71                : UInt38.T (*(var1 (decl1 (id run-pass-temp71) (integer #f #f 38 ()) none))*);
    m3__implement_45_local_45_if116          : UInt1.T (*(var1 (decl1 (id implement-local-if116) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp217               : UInt1.T (*(var1 (decl1 (id run-pass-temp217) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp216               : UInt40.T (*(var1 (decl1 (id run-pass-temp216) (integer #f #f 40 ()) none))*);
    m3__run_45_pass_45_temp219               : UInt1.T (*(var1 (decl1 (id run-pass-temp219) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp221               : UInt39.T (*(var1 (decl1 (id run-pass-temp221) (integer #f #f 39 ()) none))*);
    m3__run_45_pass_45_temp222               : UInt38.T (*(var1 (decl1 (id run-pass-temp222) (integer #f #f 38 ()) none))*);
    m3__run_45_pass_45_temp218               : UInt40.T (*(var1 (decl1 (id run-pass-temp218) (integer #f #f 40 ()) none))*);
    m3__run_45_pass_45_temp220               : UInt39.T (*(var1 (decl1 (id run-pass-temp220) (integer #f #f 39 ()) none))*);
    m3__run_45_pass_45_temp69                : UInt33.T (*(var1 (decl1 (id run-pass-temp69) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp161               : UInt13.T (*(var1 (decl1 (id run-pass-temp161) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp215               : UInt12.T (*(var1 (decl1 (id run-pass-temp215) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp70                : UInt33.T (*(var1 (decl1 (id run-pass-temp70) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp160               : UInt18.T (*(var1 (decl1 (id run-pass-temp160) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp214               : UInt17.T (*(var1 (decl1 (id run-pass-temp214) (integer #f #f 17 ()) none))*);
    m3__implement_45_local_45_if115          : UInt1.T (*(var1 (decl1 (id implement-local-if115) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp213               : UInt33.T (*(var1 (decl1 (id run-pass-temp213) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if114          : UInt1.T (*(var1 (decl1 (id implement-local-if114) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp212               : UInt33.T (*(var1 (decl1 (id run-pass-temp212) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if113          : UInt1.T (*(var1 (decl1 (id implement-local-if113) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp211               : UInt33.T (*(var1 (decl1 (id run-pass-temp211) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp26                : UInt23.T (*(var1 (decl1 (id run-pass-temp26) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp68                : UInt22.T (*(var1 (decl1 (id run-pass-temp68) (integer #f #f 22 ()) none))*);
    m3__implement_45_local_45_if112          : UInt1.T (*(var1 (decl1 (id implement-local-if112) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp209               : UInt23.T (*(var1 (decl1 (id run-pass-temp209) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp210               : UInt22.T (*(var1 (decl1 (id run-pass-temp210) (integer #f #f 22 ()) none))*);
    m3__run_45_pass_45_temp25                : UInt23.T (*(var1 (decl1 (id run-pass-temp25) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp67                : UInt22.T (*(var1 (decl1 (id run-pass-temp67) (integer #f #f 22 ()) none))*);
    m3__implement_45_local_45_if111          : UInt1.T (*(var1 (decl1 (id implement-local-if111) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp207               : UInt23.T (*(var1 (decl1 (id run-pass-temp207) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp208               : UInt22.T (*(var1 (decl1 (id run-pass-temp208) (integer #f #f 22 ()) none))*);
    m3__run_45_pass_45_temp66                : UInt33.T (*(var1 (decl1 (id run-pass-temp66) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp159               : UInt18.T (*(var1 (decl1 (id run-pass-temp159) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp206               : UInt17.T (*(var1 (decl1 (id run-pass-temp206) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp65                : UInt33.T (*(var1 (decl1 (id run-pass-temp65) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp158               : UInt13.T (*(var1 (decl1 (id run-pass-temp158) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp205               : UInt12.T (*(var1 (decl1 (id run-pass-temp205) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp64                : UInt33.T (*(var1 (decl1 (id run-pass-temp64) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp157               : UInt18.T (*(var1 (decl1 (id run-pass-temp157) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp204               : UInt17.T (*(var1 (decl1 (id run-pass-temp204) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp63                : UInt33.T (*(var1 (decl1 (id run-pass-temp63) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp156               : UInt13.T (*(var1 (decl1 (id run-pass-temp156) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp203               : UInt12.T (*(var1 (decl1 (id run-pass-temp203) (integer #f #f 12 ()) none))*);
    m3__implement_45_local_45_if110          : UInt1.T (*(var1 (decl1 (id implement-local-if110) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp202               : UInt33.T (*(var1 (decl1 (id run-pass-temp202) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp250               : UInt18.T (*(var1 (decl1 (id run-pass-temp250) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp252               : UInt17.T (*(var1 (decl1 (id run-pass-temp252) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp23                : UInt13.T (*(var1 (decl1 (id run-pass-temp23) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp57                : UInt12.T (*(var1 (decl1 (id run-pass-temp57) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp62                : SInt34.T (*(var1 (decl1 (id run-pass-temp62) (integer #f #t 34 ()) none))*);
    m3__implement_45_local_45_if108          : UInt1.T (*(var1 (decl1 (id implement-local-if108) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp61                : SInt34.T (*(var1 (decl1 (id run-pass-temp61) (integer #f #t 34 ()) none))*);
    m3__implement_45_local_45_if107          : UInt1.T (*(var1 (decl1 (id implement-local-if107) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp24                : UInt18.T (*(var1 (decl1 (id run-pass-temp24) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp60                : UInt17.T (*(var1 (decl1 (id run-pass-temp60) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp58                : SInt34.T (*(var1 (decl1 (id run-pass-temp58) (integer #f #t 34 ()) none))*);
    m3__run_45_pass_45_temp59                : UInt33.T (*(var1 (decl1 (id run-pass-temp59) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp155               : UInt18.T (*(var1 (decl1 (id run-pass-temp155) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp201               : UInt17.T (*(var1 (decl1 (id run-pass-temp201) (integer #f #f 17 ()) none))*);
    m3__implement_45_local_45_if106          : UInt1.T (*(var1 (decl1 (id implement-local-if106) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp55                : SInt34.T (*(var1 (decl1 (id run-pass-temp55) (integer #f #t 34 ()) none))*);
    m3__run_45_pass_45_temp56                : UInt33.T (*(var1 (decl1 (id run-pass-temp56) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp154               : UInt13.T (*(var1 (decl1 (id run-pass-temp154) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp200               : UInt12.T (*(var1 (decl1 (id run-pass-temp200) (integer #f #f 12 ()) none))*);
    m3__implement_45_local_45_if105          : UInt1.T (*(var1 (decl1 (id implement-local-if105) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp54                : UInt33.T (*(var1 (decl1 (id run-pass-temp54) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp153               : UInt18.T (*(var1 (decl1 (id run-pass-temp153) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp199               : UInt17.T (*(var1 (decl1 (id run-pass-temp199) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp53                : UInt33.T (*(var1 (decl1 (id run-pass-temp53) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp152               : UInt13.T (*(var1 (decl1 (id run-pass-temp152) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp198               : UInt12.T (*(var1 (decl1 (id run-pass-temp198) (integer #f #f 12 ()) none))*);
    m3__r                                    : UInt33.T (*(var1 (decl1 (id r) (integer #f #f 33 ()) none))*);
    m3__q                                    : UInt33.T (*(var1 (decl1 (id q) (integer #f #f 33 ()) none))*);
    m3__b_95_abs_45_uniquify_45_temp9        : UInt33.T (*(var1 (decl1 (id b_abs-uniquify-temp9) (integer #f #f 33 ()) none))*);
    m3__a_95_abs_45_uniquify_45_temp11       : UInt33.T (*(var1 (decl1 (id a_abs-uniquify-temp11) (integer #f #f 33 ()) none))*);
    m3__b_95_neg_45_uniquify_45_temp13       : UInt2.T (*(var1 (decl1 (id b_neg-uniquify-temp13) (integer #f #f 2 ()) none))*);
    m3__a_95_neg_45_uniquify_45_temp15       : UInt2.T (*(var1 (decl1 (id a_neg-uniquify-temp15) (integer #f #f 2 ()) none))*);
    m3__implement_45_local_45_if109          : UInt1.T (*(var1 (decl1 (id implement-local-if109) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp197               : UInt33.T (*(var1 (decl1 (id run-pass-temp197) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp249               : UInt18.T (*(var1 (decl1 (id run-pass-temp249) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp251               : UInt17.T (*(var1 (decl1 (id run-pass-temp251) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp52                : UInt33.T (*(var1 (decl1 (id run-pass-temp52) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp51                : UInt33.T (*(var1 (decl1 (id run-pass-temp51) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp151               : UInt18.T (*(var1 (decl1 (id run-pass-temp151) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp196               : UInt17.T (*(var1 (decl1 (id run-pass-temp196) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp50                : UInt33.T (*(var1 (decl1 (id run-pass-temp50) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp150               : UInt13.T (*(var1 (decl1 (id run-pass-temp150) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp195               : UInt12.T (*(var1 (decl1 (id run-pass-temp195) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp21                : UInt13.T (*(var1 (decl1 (id run-pass-temp21) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp44                : UInt12.T (*(var1 (decl1 (id run-pass-temp44) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp49                : UInt33.T (*(var1 (decl1 (id run-pass-temp49) (integer #f #f 33 ()) none))*);
    m3__implement_45_local_45_if104          : UInt1.T (*(var1 (decl1 (id implement-local-if104) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp22                : UInt18.T (*(var1 (decl1 (id run-pass-temp22) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp47                : UInt17.T (*(var1 (decl1 (id run-pass-temp47) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp45                : SInt34.T (*(var1 (decl1 (id run-pass-temp45) (integer #f #t 34 ()) none))*);
    m3__run_45_pass_45_temp46                : UInt33.T (*(var1 (decl1 (id run-pass-temp46) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp149               : UInt18.T (*(var1 (decl1 (id run-pass-temp149) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp194               : UInt17.T (*(var1 (decl1 (id run-pass-temp194) (integer #f #f 17 ()) none))*);
    m3__implement_45_local_45_if103          : UInt1.T (*(var1 (decl1 (id implement-local-if103) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp42                : SInt34.T (*(var1 (decl1 (id run-pass-temp42) (integer #f #t 34 ()) none))*);
    m3__run_45_pass_45_temp43                : UInt33.T (*(var1 (decl1 (id run-pass-temp43) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp148               : UInt13.T (*(var1 (decl1 (id run-pass-temp148) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp193               : UInt12.T (*(var1 (decl1 (id run-pass-temp193) (integer #f #f 12 ()) none))*);
    m3__implement_45_local_45_if102          : UInt1.T (*(var1 (decl1 (id implement-local-if102) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp41                : UInt33.T (*(var1 (decl1 (id run-pass-temp41) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp147               : UInt18.T (*(var1 (decl1 (id run-pass-temp147) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp192               : UInt17.T (*(var1 (decl1 (id run-pass-temp192) (integer #f #f 17 ()) none))*);
    m3__run_45_pass_45_temp40                : UInt33.T (*(var1 (decl1 (id run-pass-temp40) (integer #f #f 33 ()) none))*);
    m3__run_45_pass_45_temp146               : UInt13.T (*(var1 (decl1 (id run-pass-temp146) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp191               : UInt12.T (*(var1 (decl1 (id run-pass-temp191) (integer #f #f 12 ()) none))*);
    m3__b_95_abs_45_uniquify_45_temp8        : UInt33.T (*(var1 (decl1 (id b_abs-uniquify-temp8) (integer #f #f 33 ()) none))*);
    m3__a_95_abs_45_uniquify_45_temp10       : UInt33.T (*(var1 (decl1 (id a_abs-uniquify-temp10) (integer #f #f 33 ()) none))*);
    m3__b_95_neg_45_uniquify_45_temp12       : UInt2.T (*(var1 (decl1 (id b_neg-uniquify-temp12) (integer #f #f 2 ()) none))*);
    m3__a_95_neg_45_uniquify_45_temp14       : UInt2.T (*(var1 (decl1 (id a_neg-uniquify-temp14) (integer #f #f 2 ()) none))*);
    m3__run_45_pass_45_temp39                : UInt34.T (*(var1 (decl1 (id run-pass-temp39) (integer #f #f 34 ()) none))*);
    m3__run_45_pass_45_temp20                : UInt23.T (*(var1 (decl1 (id run-pass-temp20) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp38                : UInt22.T (*(var1 (decl1 (id run-pass-temp38) (integer #f #f 22 ()) none))*);
    m3__implement_45_local_45_if101          : UInt1.T (*(var1 (decl1 (id implement-local-if101) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp189               : UInt23.T (*(var1 (decl1 (id run-pass-temp189) (integer #f #f 23 ()) none))*);
    m3__run_45_pass_45_temp190               : UInt22.T (*(var1 (decl1 (id run-pass-temp190) (integer #f #f 22 ()) none))*);
    m3__run_45_pass_45_temp19                : UInt13.T (*(var1 (decl1 (id run-pass-temp19) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp37                : UInt12.T (*(var1 (decl1 (id run-pass-temp37) (integer #f #f 12 ()) none))*);
    m3__run_45_pass_45_temp18                : UInt13.T (*(var1 (decl1 (id run-pass-temp18) (integer #f #f 13 ()) none))*);
    m3__run_45_pass_45_temp36                : UInt12.T (*(var1 (decl1 (id run-pass-temp36) (integer #f #f 12 ()) none))*);
    m3__implement_45_local_45_if125          : UInt1.T (*(var1 (decl1 (id implement-local-if125) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp188               : UInt34.T (*(var1 (decl1 (id run-pass-temp188) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if124          : UInt1.T (*(var1 (decl1 (id implement-local-if124) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp187               : UInt34.T (*(var1 (decl1 (id run-pass-temp187) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if123          : UInt1.T (*(var1 (decl1 (id implement-local-if123) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp186               : UInt34.T (*(var1 (decl1 (id run-pass-temp186) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if122          : UInt1.T (*(var1 (decl1 (id implement-local-if122) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp185               : UInt34.T (*(var1 (decl1 (id run-pass-temp185) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if121          : UInt1.T (*(var1 (decl1 (id implement-local-if121) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp184               : UInt34.T (*(var1 (decl1 (id run-pass-temp184) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if120          : UInt1.T (*(var1 (decl1 (id implement-local-if120) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp183               : UInt34.T (*(var1 (decl1 (id run-pass-temp183) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if119          : UInt1.T (*(var1 (decl1 (id implement-local-if119) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp182               : UInt34.T (*(var1 (decl1 (id run-pass-temp182) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if118          : UInt1.T (*(var1 (decl1 (id implement-local-if118) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp181               : UInt34.T (*(var1 (decl1 (id run-pass-temp181) (integer #f #f 34 ()) none))*);
    m3__implement_45_local_45_if117          : UInt1.T (*(var1 (decl1 (id implement-local-if117) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp180               : UInt34.T (*(var1 (decl1 (id run-pass-temp180) (integer #f #f 34 ()) none))*);
    m3__ri_45_uniquify_45_temp0              : UInt33.T (*(var1 (decl1 (id ri-uniquify-temp0) (integer #f #f 33 ()) none))*);
    m3__ar_45_uniquify_45_temp2              : UInt42.T (*(var1 (decl1 (id ar-uniquify-temp2) (integer #f #f 42 ()) none))*);
    m3__implement_45_local_45_if141          : UInt1.T (*(var1 (decl1 (id implement-local-if141) (integer #f #f 1 ()) none))*);
    m3__implement_45_local_45_if140          : UInt1.T (*(var1 (decl1 (id implement-local-if140) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp178               : UInt18.T (*(var1 (decl1 (id run-pass-temp178) (integer #f #f 18 ()) none))*);
    m3__run_45_pass_45_temp179               : UInt17.T (*(var1 (decl1 (id run-pass-temp179) (integer #f #f 17 ()) none))*);
    m3__implement_45_local_45_if139          : UInt1.T (*(var1 (decl1 (id implement-local-if139) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp176               : UInt46.T (*(var1 (decl1 (id run-pass-temp176) (integer #f #f 46 ()) none))*);
    m3__run_45_pass_45_temp177               : UInt45.T (*(var1 (decl1 (id run-pass-temp177) (integer #f #f 45 ()) none))*);
    m3__implement_45_local_45_if138          : UInt1.T (*(var1 (decl1 (id implement-local-if138) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp174               : UInt40.T (*(var1 (decl1 (id run-pass-temp174) (integer #f #f 40 ()) none))*);
    m3__run_45_pass_45_temp175               : UInt39.T (*(var1 (decl1 (id run-pass-temp175) (integer #f #f 39 ()) none))*);
    m3__implement_45_local_45_if137          : UInt1.T (*(var1 (decl1 (id implement-local-if137) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp172               : UInt6.T (*(var1 (decl1 (id run-pass-temp172) (integer #f #f 6 ()) none))*);
    m3__run_45_pass_45_temp173               : UInt5.T (*(var1 (decl1 (id run-pass-temp173) (integer #f #f 5 ()) none))*);
    m3__implement_45_local_45_if136          : UInt1.T (*(var1 (decl1 (id implement-local-if136) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp170               : UInt10.T (*(var1 (decl1 (id run-pass-temp170) (integer #f #f 10 ()) none))*);
    m3__run_45_pass_45_temp171               : UInt9.T (*(var1 (decl1 (id run-pass-temp171) (integer #f #f 9 ()) none))*);
    m3__implement_45_local_45_if135          : UInt1.T (*(var1 (decl1 (id implement-local-if135) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp168               : UInt3.T (*(var1 (decl1 (id run-pass-temp168) (integer #f #f 3 ()) none))*);
    m3__run_45_pass_45_temp169               : UInt2.T (*(var1 (decl1 (id run-pass-temp169) (integer #f #f 2 ()) none))*);
    m3__implement_45_local_45_if134          : UInt1.T (*(var1 (decl1 (id implement-local-if134) (integer #f #f 1 ()) none))*);
    m3__run_45_pass_45_temp35                : UInt7.T (*(var1 (decl1 (id run-pass-temp35) (integer #f #f 7 ()) none))*);
    m3__ri_95_tmp                            : UInt33.T (*(var1 (decl1 (id ri_tmp) (integer #f #f 33 ()) none))*);
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L260" , frame.name))
      END;
      VAR toRecv : UInt32Chan.Item; BEGIN IF NOT UInt32Chan.Recv( frame.m3__LoadData , toRecv , cl ) THEN RETURN FALSE END;
UInt33Ops.FromWordArray(frame.m3__instr , toRecv) END;(*m3cws*)
      (* (recv (id LoadData) (id instr)) *)

      m3__ri_95_tmp := frame.m3__instr;(*m3cws*)
      (* (assign (id ri_tmp) (id instr)) *)

      m3__run_45_pass_45_temp35 := Word.Shift( m3__ri_95_tmp , -( 26 ) );(*m3cws*)
      (* (assign (id run-pass-temp35) (>> (id ri_tmp) 26)) *)

      frame.m3__op := Word.And( m3__run_45_pass_45_temp35 , 63 );(*m3cws*)
      (* (assign (id op) (& (id run-pass-temp35) 63)) *)

      m3__implement_45_local_45_if134 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
      (* (assign (id implement-local-if134) (!= (id exc_code) 0)) *)

      m3__run_45_pass_45_temp169 := Word.Shift( 1 , -( frame.m3__op ) );(*m3cws*)
      (* (assign (id run-pass-temp169) (>> 1 (id op))) *)

      m3__run_45_pass_45_temp168 := Word.And( m3__run_45_pass_45_temp169 , 1 );(*m3cws*)
      (* (assign (id run-pass-temp168) (& (id run-pass-temp169) 1)) *)

      m3__implement_45_local_45_if135 := ORD( m3__run_45_pass_45_temp168 # 0 );(*m3cws*)
      (* (assign (id implement-local-if135) (!= (id run-pass-temp168) 0)) *)

      m3__run_45_pass_45_temp171 := Word.Shift( 242 , -( frame.m3__op ) );(*m3cws*)
      (* (assign (id run-pass-temp171) (>> 242 (id op))) *)

      m3__run_45_pass_45_temp170 := Word.And( m3__run_45_pass_45_temp171 , 1 );(*m3cws*)
      (* (assign (id run-pass-temp170) (& (id run-pass-temp171) 1)) *)

      m3__implement_45_local_45_if136 := ORD( m3__run_45_pass_45_temp170 # 0 );(*m3cws*)
      (* (assign (id implement-local-if136) (!= (id run-pass-temp170) 0)) *)

      m3__run_45_pass_45_temp173 := Word.Shift( 12 , -( frame.m3__op ) );(*m3cws*)
      (* (assign (id run-pass-temp173) (>> 12 (id op))) *)

      m3__run_45_pass_45_temp172 := Word.And( m3__run_45_pass_45_temp173 , 1 );(*m3cws*)
      (* (assign (id run-pass-temp172) (& (id run-pass-temp173) 1)) *)

      m3__implement_45_local_45_if137 := ORD( m3__run_45_pass_45_temp172 # 0 );(*m3cws*)
      (* (assign (id implement-local-if137) (!= (id run-pass-temp172) 0)) *)

      m3__run_45_pass_45_temp175 := Word.Shift( 253403070464 , -( frame.m3__op ) );(*m3cws*)
      (* (assign (id run-pass-temp175) (>> 253403070464 (id op))) *)

      m3__run_45_pass_45_temp174 := Word.And( m3__run_45_pass_45_temp175 , 1 );(*m3cws*)
      (* (assign (id run-pass-temp174) (& (id run-pass-temp175) 1)) *)

      m3__implement_45_local_45_if138 := ORD( m3__run_45_pass_45_temp174 # 0 );(*m3cws*)
      (* (assign (id implement-local-if138) (!= (id run-pass-temp174) 0)) *)

      m3__run_45_pass_45_temp177 := Word.Shift( 12094627905536 , -( frame.m3__op ) );(*m3cws*)
      (* (assign (id run-pass-temp177) (>> 12094627905536 (id op))) *)

      m3__run_45_pass_45_temp176 := Word.And( m3__run_45_pass_45_temp177 , 1 );(*m3cws*)
      (* (assign (id run-pass-temp176) (& (id run-pass-temp177) 1)) *)

      m3__implement_45_local_45_if139 := ORD( m3__run_45_pass_45_temp176 # 0 );(*m3cws*)
      (* (assign (id implement-local-if139) (!= (id run-pass-temp176) 0)) *)

      m3__run_45_pass_45_temp179 := Word.Shift( 65024 , -( frame.m3__op ) );(*m3cws*)
      (* (assign (id run-pass-temp179) (>> 65024 (id op))) *)

      m3__run_45_pass_45_temp178 := Word.And( m3__run_45_pass_45_temp179 , 1 );(*m3cws*)
      (* (assign (id run-pass-temp178) (& (id run-pass-temp179) 1)) *)

      m3__implement_45_local_45_if140 := ORD( m3__run_45_pass_45_temp178 # 0 );(*m3cws*)
      (* (assign (id implement-local-if140) (!= (id run-pass-temp178) 0)) *)

      m3__implement_45_local_45_if141 := ORD( frame.m3__op = 16 );(*m3cws*)
      (* (assign (id implement-local-if141) (== (id op) 16)) *)

      IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if134 # 0 ) THEN
        BEGIN
        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if135 # 0 ) THEN
        BEGIN
        m3__ar_45_uniquify_45_temp2 := 0;(*m3cws*)
        (* (assign (id ar-uniquify-temp2) 0) *)

        m3__ri_45_uniquify_45_temp0 := frame.m3__instr;(*m3cws*)
        (* (assign (id ri-uniquify-temp0) (id instr)) *)

        m3__run_45_pass_45_temp180 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp180) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if117 := ORD( m3__run_45_pass_45_temp180 = 8 );(*m3cws*)
        (* (assign (id implement-local-if117) (== (id run-pass-temp180) 8)) *)

        m3__run_45_pass_45_temp181 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp181) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if118 := ORD( m3__run_45_pass_45_temp181 = 9 );(*m3cws*)
        (* (assign (id implement-local-if118) (== (id run-pass-temp181) 9)) *)

        m3__run_45_pass_45_temp182 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp182) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if119 := ORD( m3__run_45_pass_45_temp182 = 24 );(*m3cws*)
        (* (assign (id implement-local-if119) (== (id run-pass-temp182) 24)) *)

        m3__run_45_pass_45_temp183 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp183) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if120 := ORD( m3__run_45_pass_45_temp183 = 25 );(*m3cws*)
        (* (assign (id implement-local-if120) (== (id run-pass-temp183) 25)) *)

        m3__run_45_pass_45_temp184 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp184) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if121 := ORD( m3__run_45_pass_45_temp184 = 26 );(*m3cws*)
        (* (assign (id implement-local-if121) (== (id run-pass-temp184) 26)) *)

        m3__run_45_pass_45_temp185 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp185) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if122 := ORD( m3__run_45_pass_45_temp185 = 27 );(*m3cws*)
        (* (assign (id implement-local-if122) (== (id run-pass-temp185) 27)) *)

        m3__run_45_pass_45_temp186 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp186) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if123 := ORD( m3__run_45_pass_45_temp186 = 16 );(*m3cws*)
        (* (assign (id implement-local-if123) (== (id run-pass-temp186) 16)) *)

        m3__run_45_pass_45_temp187 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp187) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if124 := ORD( m3__run_45_pass_45_temp187 = 18 );(*m3cws*)
        (* (assign (id implement-local-if124) (== (id run-pass-temp187) 18)) *)

        m3__run_45_pass_45_temp188 := Word.And( m3__ri_45_uniquify_45_temp0 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp188) (& (id ri-uniquify-temp0) 63)) *)

        m3__implement_45_local_45_if125 := ORD( m3__run_45_pass_45_temp188 = 12 );(*m3cws*)
        (* (assign (id implement-local-if125) (== (id run-pass-temp188) 12)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if117 # 0 ) THEN
        BEGIN
        frame.m3__branch_95_pending := 1;(*m3cws*)
        (* (assign (id branch_pending) 1) *)

        m3__run_45_pass_45_temp36 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp36) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp18 := Word.And( m3__run_45_pass_45_temp36 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp18) (& (id run-pass-temp36) 31)) *)

        frame.m3__branch_95_target := frame.m3__reg[m3__run_45_pass_45_temp18];(*m3cws*)
        (* (assign (id branch_target) (array-access (id reg) (id run-pass-temp18))) *)

END
;(*m3cws*)
        (* (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp36) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp18) (& (id run-pass-temp36) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp18)))) *)

ELSIF ( m3__implement_45_local_45_if118 # 0 ) THEN
        BEGIN
        frame.m3__branch_95_pending := 1;(*m3cws*)
        (* (assign (id branch_pending) 1) *)

        m3__run_45_pass_45_temp37 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp37) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp19 := Word.And( m3__run_45_pass_45_temp37 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp19) (& (id run-pass-temp37) 31)) *)

        frame.m3__branch_95_target := frame.m3__reg[m3__run_45_pass_45_temp19];(*m3cws*)
        (* (assign (id branch_target) (array-access (id reg) (id run-pass-temp19))) *)

        m3__run_45_pass_45_temp190 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp190) (>> (id ri-uniquify-temp0) 11)) *)

        m3__run_45_pass_45_temp189 := Word.And( m3__run_45_pass_45_temp190 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp189) (& (id run-pass-temp190) 31)) *)

        m3__implement_45_local_45_if101 := ORD( m3__run_45_pass_45_temp189 # 0 );(*m3cws*)
        (* (assign (id implement-local-if101) (!= (id run-pass-temp189) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if101 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp38 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) *)

        m3__run_45_pass_45_temp20 := Word.And( m3__run_45_pass_45_temp38 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) *)

        m3__run_45_pass_45_temp39 := ( frame.m3__pc + 8 );(*m3cws*)
        (* (assign (id run-pass-temp39) (+ (id pc) 8)) *)

        frame.m3__reg[m3__run_45_pass_45_temp20] := (Word.And(Word.And( m3__run_45_pass_45_temp39 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) (assign (id run-pass-temp39) (+ (id pc) 8)) (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if101) (sequence (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) (assign (id run-pass-temp39) (+ (id pc) 8)) (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295)))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp37) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp19) (& (id run-pass-temp37) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp19))) (assign (id run-pass-temp190) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp189) (& (id run-pass-temp190) 31)) (assign (id implement-local-if101) (!= (id run-pass-temp189) 0)) (local-if ((id implement-local-if101) (sequence (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) (assign (id run-pass-temp39) (+ (id pc) 8)) (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295)))) (else skip))) *)

ELSIF ( m3__implement_45_local_45_if119 # 0 ) THEN
        BEGIN
        Mpz.set(frame.m3__prod_45_uniquify_45_temp16, m3__constant0);(*m3cws*)
        (* (assign (id prod-uniquify-temp16) 0) *)

        m3__a_95_neg_45_uniquify_45_temp14 := 0;(*m3cws*)
        (* (assign (id a_neg-uniquify-temp14) 0) *)

        m3__b_95_neg_45_uniquify_45_temp12 := 0;(*m3cws*)
        (* (assign (id b_neg-uniquify-temp12) 0) *)

        m3__a_95_abs_45_uniquify_45_temp10 := 0;(*m3cws*)
        (* (assign (id a_abs-uniquify-temp10) 0) *)

        m3__b_95_abs_45_uniquify_45_temp8 := 0;(*m3cws*)
        (* (assign (id b_abs-uniquify-temp8) 0) *)

        m3__run_45_pass_45_temp191 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp191) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp146 := Word.And( m3__run_45_pass_45_temp191 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp146) (& (id run-pass-temp191) 31)) *)

        m3__run_45_pass_45_temp40 := frame.m3__reg[m3__run_45_pass_45_temp146];(*m3cws*)
        (* (assign (id run-pass-temp40) (array-access (id reg) (id run-pass-temp146))) *)

        m3__a_95_neg_45_uniquify_45_temp14 := ORD( m3__run_45_pass_45_temp40 >= 2147483648 );(*m3cws*)
        (* (assign (id a_neg-uniquify-temp14) (>= (id run-pass-temp40) 2147483648)) *)

        m3__run_45_pass_45_temp192 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp192) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp147 := Word.And( m3__run_45_pass_45_temp192 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp147) (& (id run-pass-temp192) 31)) *)

        m3__run_45_pass_45_temp41 := frame.m3__reg[m3__run_45_pass_45_temp147];(*m3cws*)
        (* (assign (id run-pass-temp41) (array-access (id reg) (id run-pass-temp147))) *)

        m3__b_95_neg_45_uniquify_45_temp12 := ORD( m3__run_45_pass_45_temp41 >= 2147483648 );(*m3cws*)
        (* (assign (id b_neg-uniquify-temp12) (>= (id run-pass-temp41) 2147483648)) *)

        m3__implement_45_local_45_if102 := m3__a_95_neg_45_uniquify_45_temp14;(*m3cws*)
        (* (assign (id implement-local-if102) (id a_neg-uniquify-temp14)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if102 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp193 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp148 := Word.And( m3__run_45_pass_45_temp193 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) *)

        m3__run_45_pass_45_temp43 := frame.m3__reg[m3__run_45_pass_45_temp148];(*m3cws*)
        (* (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) *)

        m3__run_45_pass_45_temp42 := ( 0 - m3__run_45_pass_45_temp43 );(*m3cws*)
        (* (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) *)

        m3__a_95_abs_45_uniquify_45_temp10 := Word.And( m3__run_45_pass_45_temp42 , 4294967295 );(*m3cws*)
        (* (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) *)

        m3__implement_45_local_45_if103 := m3__b_95_neg_45_uniquify_45_temp12;(*m3cws*)
        (* (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if103 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp194 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp149 := Word.And( m3__run_45_pass_45_temp194 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) *)

        m3__run_45_pass_45_temp46 := frame.m3__reg[m3__run_45_pass_45_temp149];(*m3cws*)
        (* (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) *)

        m3__run_45_pass_45_temp45 := ( 0 - m3__run_45_pass_45_temp46 );(*m3cws*)
        (* (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) *)

        m3__b_95_abs_45_uniquify_45_temp8 := Word.And( m3__run_45_pass_45_temp45 , 4294967295 );(*m3cws*)
        (* (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp47 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp22 := Word.And( m3__run_45_pass_45_temp47 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) *)

        m3__b_95_abs_45_uniquify_45_temp8 := frame.m3__reg[m3__run_45_pass_45_temp22];(*m3cws*)
        (* (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) *)

        Mpz.set_si(frame.a, m3__a_95_abs_45_uniquify_45_temp10); Mpz.set_si(frame.b, m3__b_95_abs_45_uniquify_45_temp8); Mpz.mul(frame.m3__prod_45_uniquify_45_temp16 , frame.a , frame.b);(*m3cws*)
        (* (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) *)

        m3__implement_45_local_45_if104 := ORD( m3__a_95_neg_45_uniquify_45_temp14 # m3__b_95_neg_45_uniquify_45_temp12 );(*m3cws*)
        (* (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if104 # 0 ) THEN
        BEGIN
        Mpz.set(frame.a, m3__constant1); Mpz.sub(frame.m3__run_45_pass_45_temp48 , frame.a , frame.m3__prod_45_uniquify_45_temp16);(*m3cws*)
        (* (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) *)

        BEGIN
Mpz.set(frame.b, m3__constant2); Mpz.and(frame.m3__prod_45_uniquify_45_temp16 , frame.m3__run_45_pass_45_temp48 , frame.b);
UInt65.ForceRange(frame.m3__prod_45_uniquify_45_temp16 , frame.m3__prod_45_uniquify_45_temp16)
END
;(*m3cws*)
        (* (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) *)

        Mpz.and( frame.c , frame.m3__prod_45_uniquify_45_temp16 , m3__constant3 ); frame.m3__lo := (Word.And(Mpz.ToInteger(frame.c) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) *)

        Mpz.ShiftNegMpz( frame.c , frame.m3__prod_45_uniquify_45_temp16 , m3__constant4 ); m3__run_45_pass_45_temp49 := Mpz.ToInteger(frame.c);(*m3cws*)
        (* (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) *)

        frame.m3__hi := Word.And( m3__run_45_pass_45_temp49 , 4294967295 );(*m3cws*)
        (* (assign (id hi) (& (id run-pass-temp49) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp44 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp21 := Word.And( m3__run_45_pass_45_temp44 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) *)

        m3__a_95_abs_45_uniquify_45_temp10 := frame.m3__reg[m3__run_45_pass_45_temp21];(*m3cws*)
        (* (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) *)

        m3__implement_45_local_45_if103 := m3__b_95_neg_45_uniquify_45_temp12;(*m3cws*)
        (* (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if103 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp194 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp149 := Word.And( m3__run_45_pass_45_temp194 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) *)

        m3__run_45_pass_45_temp46 := frame.m3__reg[m3__run_45_pass_45_temp149];(*m3cws*)
        (* (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) *)

        m3__run_45_pass_45_temp45 := ( 0 - m3__run_45_pass_45_temp46 );(*m3cws*)
        (* (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) *)

        m3__b_95_abs_45_uniquify_45_temp8 := Word.And( m3__run_45_pass_45_temp45 , 4294967295 );(*m3cws*)
        (* (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp47 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp22 := Word.And( m3__run_45_pass_45_temp47 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) *)

        m3__b_95_abs_45_uniquify_45_temp8 := frame.m3__reg[m3__run_45_pass_45_temp22];(*m3cws*)
        (* (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) *)

        Mpz.set_si(frame.a, m3__a_95_abs_45_uniquify_45_temp10); Mpz.set_si(frame.b, m3__b_95_abs_45_uniquify_45_temp8); Mpz.mul(frame.m3__prod_45_uniquify_45_temp16 , frame.a , frame.b);(*m3cws*)
        (* (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) *)

        m3__implement_45_local_45_if104 := ORD( m3__a_95_neg_45_uniquify_45_temp14 # m3__b_95_neg_45_uniquify_45_temp12 );(*m3cws*)
        (* (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if104 # 0 ) THEN
        BEGIN
        Mpz.set(frame.a, m3__constant5); Mpz.sub(frame.m3__run_45_pass_45_temp48 , frame.a , frame.m3__prod_45_uniquify_45_temp16);(*m3cws*)
        (* (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) *)

        BEGIN
Mpz.set(frame.b, m3__constant6); Mpz.and(frame.m3__prod_45_uniquify_45_temp16 , frame.m3__run_45_pass_45_temp48 , frame.b);
UInt65.ForceRange(frame.m3__prod_45_uniquify_45_temp16 , frame.m3__prod_45_uniquify_45_temp16)
END
;(*m3cws*)
        (* (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) *)

        Mpz.and( frame.c , frame.m3__prod_45_uniquify_45_temp16 , m3__constant7 ); frame.m3__lo := (Word.And(Mpz.ToInteger(frame.c) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) *)

        Mpz.ShiftNegMpz( frame.c , frame.m3__prod_45_uniquify_45_temp16 , m3__constant8 ); m3__run_45_pass_45_temp49 := Mpz.ToInteger(frame.c);(*m3cws*)
        (* (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) *)

        frame.m3__hi := Word.And( m3__run_45_pass_45_temp49 , 4294967295 );(*m3cws*)
        (* (assign (id hi) (& (id run-pass-temp49) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if102) (sequence (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295)))) (else (sequence (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295))))) *)

END
;(*m3cws*)
        (* (sequence (assign (id prod-uniquify-temp16) 0) (assign (id a_neg-uniquify-temp14) 0) (assign (id b_neg-uniquify-temp12) 0) (assign (id a_abs-uniquify-temp10) 0) (assign (id b_abs-uniquify-temp8) 0) (assign (id run-pass-temp191) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp146) (& (id run-pass-temp191) 31)) (assign (id run-pass-temp40) (array-access (id reg) (id run-pass-temp146))) (assign (id a_neg-uniquify-temp14) (>= (id run-pass-temp40) 2147483648)) (assign (id run-pass-temp192) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp147) (& (id run-pass-temp192) 31)) (assign (id run-pass-temp41) (array-access (id reg) (id run-pass-temp147))) (assign (id b_neg-uniquify-temp12) (>= (id run-pass-temp41) 2147483648)) (assign (id implement-local-if102) (id a_neg-uniquify-temp14)) (local-if ((id implement-local-if102) (sequence (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295)))) (else (sequence (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295)))))) *)

ELSIF ( m3__implement_45_local_45_if120 # 0 ) THEN
        BEGIN
        Mpz.set(frame.m3__prod_45_uniquify_45_temp17, m3__constant9);(*m3cws*)
        (* (assign (id prod-uniquify-temp17) 0) *)

        m3__run_45_pass_45_temp195 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp195) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp150 := Word.And( m3__run_45_pass_45_temp195 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp150) (& (id run-pass-temp195) 31)) *)

        m3__run_45_pass_45_temp50 := frame.m3__reg[m3__run_45_pass_45_temp150];(*m3cws*)
        (* (assign (id run-pass-temp50) (array-access (id reg) (id run-pass-temp150))) *)

        m3__run_45_pass_45_temp196 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp196) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp151 := Word.And( m3__run_45_pass_45_temp196 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp151) (& (id run-pass-temp196) 31)) *)

        m3__run_45_pass_45_temp51 := frame.m3__reg[m3__run_45_pass_45_temp151];(*m3cws*)
        (* (assign (id run-pass-temp51) (array-access (id reg) (id run-pass-temp151))) *)

        Mpz.set_si(frame.a, m3__run_45_pass_45_temp50); Mpz.set_si(frame.b, m3__run_45_pass_45_temp51); Mpz.mul(frame.m3__prod_45_uniquify_45_temp17 , frame.a , frame.b);(*m3cws*)
        (* (assign (id prod-uniquify-temp17) ( * (id run-pass-temp50) (id run-pass-temp51))) *)

        Mpz.and( frame.c , frame.m3__prod_45_uniquify_45_temp17 , m3__constant10 ); frame.m3__lo := (Word.And(Mpz.ToInteger(frame.c) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id lo) (& (id prod-uniquify-temp17) 4294967295)) *)

        Mpz.ShiftNegMpz( frame.c , frame.m3__prod_45_uniquify_45_temp17 , m3__constant11 ); m3__run_45_pass_45_temp52 := Mpz.ToInteger(frame.c);(*m3cws*)
        (* (assign (id run-pass-temp52) (>> (id prod-uniquify-temp17) 32)) *)

        frame.m3__hi := Word.And( m3__run_45_pass_45_temp52 , 4294967295 );(*m3cws*)
        (* (assign (id hi) (& (id run-pass-temp52) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id prod-uniquify-temp17) 0) (assign (id run-pass-temp195) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp150) (& (id run-pass-temp195) 31)) (assign (id run-pass-temp50) (array-access (id reg) (id run-pass-temp150))) (assign (id run-pass-temp196) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp151) (& (id run-pass-temp196) 31)) (assign (id run-pass-temp51) (array-access (id reg) (id run-pass-temp151))) (assign (id prod-uniquify-temp17) ( * (id run-pass-temp50) (id run-pass-temp51))) (assign (id lo) (& (id prod-uniquify-temp17) 4294967295)) (assign (id run-pass-temp52) (>> (id prod-uniquify-temp17) 32)) (assign (id hi) (& (id run-pass-temp52) 4294967295))) *)

ELSIF ( m3__implement_45_local_45_if121 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp251 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp251) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp249 := Word.And( m3__run_45_pass_45_temp251 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp249) (& (id run-pass-temp251) 31)) *)

        m3__run_45_pass_45_temp197 := frame.m3__reg[m3__run_45_pass_45_temp249];(*m3cws*)
        (* (assign (id run-pass-temp197) (array-access (id reg) (id run-pass-temp249))) *)

        m3__implement_45_local_45_if109 := ORD( m3__run_45_pass_45_temp197 # 0 );(*m3cws*)
        (* (assign (id implement-local-if109) (!= (id run-pass-temp197) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if109 # 0 ) THEN
        BEGIN
        m3__a_95_neg_45_uniquify_45_temp15 := 0;(*m3cws*)
        (* (assign (id a_neg-uniquify-temp15) 0) *)

        m3__b_95_neg_45_uniquify_45_temp13 := 0;(*m3cws*)
        (* (assign (id b_neg-uniquify-temp13) 0) *)

        m3__a_95_abs_45_uniquify_45_temp11 := 0;(*m3cws*)
        (* (assign (id a_abs-uniquify-temp11) 0) *)

        m3__b_95_abs_45_uniquify_45_temp9 := 0;(*m3cws*)
        (* (assign (id b_abs-uniquify-temp9) 0) *)

        m3__q := 0;(*m3cws*)
        (* (assign (id q) 0) *)

        m3__r := 0;(*m3cws*)
        (* (assign (id r) 0) *)

        m3__run_45_pass_45_temp198 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp152 := Word.And( m3__run_45_pass_45_temp198 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) *)

        m3__run_45_pass_45_temp53 := frame.m3__reg[m3__run_45_pass_45_temp152];(*m3cws*)
        (* (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) *)

        m3__a_95_neg_45_uniquify_45_temp15 := ORD( m3__run_45_pass_45_temp53 >= 2147483648 );(*m3cws*)
        (* (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) *)

        m3__run_45_pass_45_temp199 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp153 := Word.And( m3__run_45_pass_45_temp199 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) *)

        m3__run_45_pass_45_temp54 := frame.m3__reg[m3__run_45_pass_45_temp153];(*m3cws*)
        (* (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) *)

        m3__b_95_neg_45_uniquify_45_temp13 := ORD( m3__run_45_pass_45_temp54 >= 2147483648 );(*m3cws*)
        (* (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) *)

        m3__implement_45_local_45_if105 := m3__a_95_neg_45_uniquify_45_temp15;(*m3cws*)
        (* (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if105 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp200 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp154 := Word.And( m3__run_45_pass_45_temp200 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) *)

        m3__run_45_pass_45_temp56 := frame.m3__reg[m3__run_45_pass_45_temp154];(*m3cws*)
        (* (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) *)

        m3__run_45_pass_45_temp55 := ( 0 - m3__run_45_pass_45_temp56 );(*m3cws*)
        (* (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) *)

        m3__a_95_abs_45_uniquify_45_temp11 := Word.And( m3__run_45_pass_45_temp55 , 4294967295 );(*m3cws*)
        (* (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) *)

        m3__implement_45_local_45_if106 := m3__b_95_neg_45_uniquify_45_temp13;(*m3cws*)
        (* (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if106 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp201 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp155 := Word.And( m3__run_45_pass_45_temp201 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) *)

        m3__run_45_pass_45_temp59 := frame.m3__reg[m3__run_45_pass_45_temp155];(*m3cws*)
        (* (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) *)

        m3__run_45_pass_45_temp58 := ( 0 - m3__run_45_pass_45_temp59 );(*m3cws*)
        (* (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) *)

        m3__b_95_abs_45_uniquify_45_temp9 := Word.And( m3__run_45_pass_45_temp58 , 4294967295 );(*m3cws*)
        (* (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp60 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp24 := Word.And( m3__run_45_pass_45_temp60 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) *)

        m3__b_95_abs_45_uniquify_45_temp9 := frame.m3__reg[m3__run_45_pass_45_temp24];(*m3cws*)
        (* (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) *)

        m3__q := ( m3__a_95_abs_45_uniquify_45_temp11 DIV m3__b_95_abs_45_uniquify_45_temp9 );(*m3cws*)
        (* (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) *)

        m3__r := ( m3__a_95_abs_45_uniquify_45_temp11 MOD m3__b_95_abs_45_uniquify_45_temp9 );(*m3cws*)
        (* (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) *)

        m3__implement_45_local_45_if107 := ORD( m3__a_95_neg_45_uniquify_45_temp15 # m3__b_95_neg_45_uniquify_45_temp13 );(*m3cws*)
        (* (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if107 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp61 := ( 0 - m3__q );(*m3cws*)
        (* (assign (id run-pass-temp61) (- 0 (id q))) *)

        frame.m3__lo := Word.And( m3__run_45_pass_45_temp61 , 4294967295 );(*m3cws*)
        (* (assign (id lo) (& (id run-pass-temp61) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295))) *)

ELSE
        frame.m3__lo := m3__q;(*m3cws*)
        (* (assign (id lo) (id q)) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) *)

        m3__implement_45_local_45_if108 := m3__a_95_neg_45_uniquify_45_temp15;(*m3cws*)
        (* (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if108 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp62 := ( 0 - m3__r );(*m3cws*)
        (* (assign (id run-pass-temp62) (- 0 (id r))) *)

        frame.m3__hi := Word.And( m3__run_45_pass_45_temp62 , 4294967295 );(*m3cws*)
        (* (assign (id hi) (& (id run-pass-temp62) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295))) *)

ELSE
        frame.m3__hi := m3__r;(*m3cws*)
        (* (assign (id hi) (id r)) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp57 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp23 := Word.And( m3__run_45_pass_45_temp57 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) *)

        m3__a_95_abs_45_uniquify_45_temp11 := frame.m3__reg[m3__run_45_pass_45_temp23];(*m3cws*)
        (* (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) *)

        m3__implement_45_local_45_if106 := m3__b_95_neg_45_uniquify_45_temp13;(*m3cws*)
        (* (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if106 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp201 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp155 := Word.And( m3__run_45_pass_45_temp201 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) *)

        m3__run_45_pass_45_temp59 := frame.m3__reg[m3__run_45_pass_45_temp155];(*m3cws*)
        (* (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) *)

        m3__run_45_pass_45_temp58 := ( 0 - m3__run_45_pass_45_temp59 );(*m3cws*)
        (* (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) *)

        m3__b_95_abs_45_uniquify_45_temp9 := Word.And( m3__run_45_pass_45_temp58 , 4294967295 );(*m3cws*)
        (* (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp60 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp24 := Word.And( m3__run_45_pass_45_temp60 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) *)

        m3__b_95_abs_45_uniquify_45_temp9 := frame.m3__reg[m3__run_45_pass_45_temp24];(*m3cws*)
        (* (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) *)

        m3__q := ( m3__a_95_abs_45_uniquify_45_temp11 DIV m3__b_95_abs_45_uniquify_45_temp9 );(*m3cws*)
        (* (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) *)

        m3__r := ( m3__a_95_abs_45_uniquify_45_temp11 MOD m3__b_95_abs_45_uniquify_45_temp9 );(*m3cws*)
        (* (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) *)

        m3__implement_45_local_45_if107 := ORD( m3__a_95_neg_45_uniquify_45_temp15 # m3__b_95_neg_45_uniquify_45_temp13 );(*m3cws*)
        (* (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if107 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp61 := ( 0 - m3__q );(*m3cws*)
        (* (assign (id run-pass-temp61) (- 0 (id q))) *)

        frame.m3__lo := Word.And( m3__run_45_pass_45_temp61 , 4294967295 );(*m3cws*)
        (* (assign (id lo) (& (id run-pass-temp61) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295))) *)

ELSE
        frame.m3__lo := m3__q;(*m3cws*)
        (* (assign (id lo) (id q)) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) *)

        m3__implement_45_local_45_if108 := m3__a_95_neg_45_uniquify_45_temp15;(*m3cws*)
        (* (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if108 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp62 := ( 0 - m3__r );(*m3cws*)
        (* (assign (id run-pass-temp62) (- 0 (id r))) *)

        frame.m3__hi := Word.And( m3__run_45_pass_45_temp62 , 4294967295 );(*m3cws*)
        (* (assign (id hi) (& (id run-pass-temp62) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295))) *)

ELSE
        frame.m3__hi := m3__r;(*m3cws*)
        (* (assign (id hi) (id r)) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))))) *)

END
;(*m3cws*)
        (* (sequence (assign (id a_neg-uniquify-temp15) 0) (assign (id b_neg-uniquify-temp13) 0) (assign (id a_abs-uniquify-temp11) 0) (assign (id b_abs-uniquify-temp9) 0) (assign (id q) 0) (assign (id r) 0) (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if109) (sequence (assign (id a_neg-uniquify-temp15) 0) (assign (id b_neg-uniquify-temp13) 0) (assign (id a_abs-uniquify-temp11) 0) (assign (id b_abs-uniquify-temp9) 0) (assign (id q) 0) (assign (id r) 0) (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))))))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp251) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp249) (& (id run-pass-temp251) 31)) (assign (id run-pass-temp197) (array-access (id reg) (id run-pass-temp249))) (assign (id implement-local-if109) (!= (id run-pass-temp197) 0)) (local-if ((id implement-local-if109) (sequence (assign (id a_neg-uniquify-temp15) 0) (assign (id b_neg-uniquify-temp13) 0) (assign (id a_abs-uniquify-temp11) 0) (assign (id b_abs-uniquify-temp9) 0) (assign (id q) 0) (assign (id r) 0) (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))))))) (else skip))) *)

ELSIF ( m3__implement_45_local_45_if122 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp252 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp252) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp250 := Word.And( m3__run_45_pass_45_temp252 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp250) (& (id run-pass-temp252) 31)) *)

        m3__run_45_pass_45_temp202 := frame.m3__reg[m3__run_45_pass_45_temp250];(*m3cws*)
        (* (assign (id run-pass-temp202) (array-access (id reg) (id run-pass-temp250))) *)

        m3__implement_45_local_45_if110 := ORD( m3__run_45_pass_45_temp202 # 0 );(*m3cws*)
        (* (assign (id implement-local-if110) (!= (id run-pass-temp202) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if110 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp203 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp156 := Word.And( m3__run_45_pass_45_temp203 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) *)

        m3__run_45_pass_45_temp63 := frame.m3__reg[m3__run_45_pass_45_temp156];(*m3cws*)
        (* (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) *)

        m3__run_45_pass_45_temp204 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp157 := Word.And( m3__run_45_pass_45_temp204 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) *)

        m3__run_45_pass_45_temp64 := frame.m3__reg[m3__run_45_pass_45_temp157];(*m3cws*)
        (* (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) *)

        frame.m3__lo := ( m3__run_45_pass_45_temp63 DIV m3__run_45_pass_45_temp64 );(*m3cws*)
        (* (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) *)

        m3__run_45_pass_45_temp205 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp158 := Word.And( m3__run_45_pass_45_temp205 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) *)

        m3__run_45_pass_45_temp65 := frame.m3__reg[m3__run_45_pass_45_temp158];(*m3cws*)
        (* (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) *)

        m3__run_45_pass_45_temp206 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp159 := Word.And( m3__run_45_pass_45_temp206 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) *)

        m3__run_45_pass_45_temp66 := frame.m3__reg[m3__run_45_pass_45_temp159];(*m3cws*)
        (* (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) *)

        frame.m3__hi := ( m3__run_45_pass_45_temp65 MOD m3__run_45_pass_45_temp66 );(*m3cws*)
        (* (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66)))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if110) (sequence (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66))))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp252) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp250) (& (id run-pass-temp252) 31)) (assign (id run-pass-temp202) (array-access (id reg) (id run-pass-temp250))) (assign (id implement-local-if110) (!= (id run-pass-temp202) 0)) (local-if ((id implement-local-if110) (sequence (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66))))) (else skip))) *)

ELSIF ( m3__implement_45_local_45_if123 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp208 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp208) (>> (id ri-uniquify-temp0) 11)) *)

        m3__run_45_pass_45_temp207 := Word.And( m3__run_45_pass_45_temp208 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp207) (& (id run-pass-temp208) 31)) *)

        m3__implement_45_local_45_if111 := ORD( m3__run_45_pass_45_temp207 # 0 );(*m3cws*)
        (* (assign (id implement-local-if111) (!= (id run-pass-temp207) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if111 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp67 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) *)

        m3__run_45_pass_45_temp25 := Word.And( m3__run_45_pass_45_temp67 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) *)

        frame.m3__reg[m3__run_45_pass_45_temp25] := frame.m3__hi;(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp25)) (id hi)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) (assign (array-access (id reg) (id run-pass-temp25)) (id hi))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if111) (sequence (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) (assign (array-access (id reg) (id run-pass-temp25)) (id hi)))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp208) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp207) (& (id run-pass-temp208) 31)) (assign (id implement-local-if111) (!= (id run-pass-temp207) 0)) (local-if ((id implement-local-if111) (sequence (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) (assign (array-access (id reg) (id run-pass-temp25)) (id hi)))) (else skip))) *)

ELSIF ( m3__implement_45_local_45_if124 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp210 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp210) (>> (id ri-uniquify-temp0) 11)) *)

        m3__run_45_pass_45_temp209 := Word.And( m3__run_45_pass_45_temp210 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp209) (& (id run-pass-temp210) 31)) *)

        m3__implement_45_local_45_if112 := ORD( m3__run_45_pass_45_temp209 # 0 );(*m3cws*)
        (* (assign (id implement-local-if112) (!= (id run-pass-temp209) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if112 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp68 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) *)

        m3__run_45_pass_45_temp26 := Word.And( m3__run_45_pass_45_temp68 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) *)

        frame.m3__reg[m3__run_45_pass_45_temp26] := frame.m3__lo;(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp26)) (id lo)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) (assign (array-access (id reg) (id run-pass-temp26)) (id lo))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if112) (sequence (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) (assign (array-access (id reg) (id run-pass-temp26)) (id lo)))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp210) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp209) (& (id run-pass-temp210) 31)) (assign (id implement-local-if112) (!= (id run-pass-temp209) 0)) (local-if ((id implement-local-if112) (sequence (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) (assign (array-access (id reg) (id run-pass-temp26)) (id lo)))) (else skip))) *)

ELSIF ( m3__implement_45_local_45_if125 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp211 := frame.m3__reg[16_2];(*m3cws*)
        (* (assign (id run-pass-temp211) (array-access (id reg) 2)) *)

        m3__implement_45_local_45_if113 := ORD( m3__run_45_pass_45_temp211 = 1 );(*m3cws*)
        (* (assign (id implement-local-if113) (== (id run-pass-temp211) 1)) *)

        m3__run_45_pass_45_temp212 := frame.m3__reg[16_2];(*m3cws*)
        (* (assign (id run-pass-temp212) (array-access (id reg) 2)) *)

        m3__implement_45_local_45_if114 := ORD( m3__run_45_pass_45_temp212 = 11 );(*m3cws*)
        (* (assign (id implement-local-if114) (== (id run-pass-temp212) 11)) *)

        m3__run_45_pass_45_temp213 := frame.m3__reg[16_2];(*m3cws*)
        (* (assign (id run-pass-temp213) (array-access (id reg) 2)) *)

        m3__implement_45_local_45_if115 := ORD( m3__run_45_pass_45_temp213 = 10 );(*m3cws*)
        (* (assign (id implement-local-if115) (== (id run-pass-temp213) 10)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if113 # 0 ) THEN
        BEGIN
        frame.m3__run_45_pass_45_temp90 := frame.m3__reg[16_4];(*m3cws*)
        (* (assign (id run-pass-temp90) (array-access (id reg) 4)) *)

        Scheduler.Release (cl.frame.m3__L262_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L262) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp90) (array-access (id reg) 4)) (goto L262)) *)

ELSIF ( m3__implement_45_local_45_if114 # 0 ) THEN
        BEGIN
        frame.m3__run_45_pass_45_temp91 := frame.m3__reg[16_4];(*m3cws*)
        (* (assign (id run-pass-temp91) (array-access (id reg) 4)) *)

        Scheduler.Release (cl.frame.m3__L264_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L264) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp91) (array-access (id reg) 4)) (goto L264)) *)

ELSIF ( m3__implement_45_local_45_if115 # 0 ) THEN
        BEGIN
        frame.m3__run_45_pass_45_temp92 := frame.m3__reg[16_4];(*m3cws*)
        (* (assign (id run-pass-temp92) (array-access (id reg) 4)) *)

        Scheduler.Release (cl.frame.m3__L266_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L266) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp92) (array-access (id reg) 4)) (goto L266)) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if113) (sequence (assign (id run-pass-temp90) (array-access (id reg) 4)) (goto L262))) ((id implement-local-if114) (sequence (assign (id run-pass-temp91) (array-access (id reg) 4)) (goto L264))) ((id implement-local-if115) (sequence (assign (id run-pass-temp92) (array-access (id reg) 4)) (goto L266))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp211) (array-access (id reg) 2)) (assign (id implement-local-if113) (== (id run-pass-temp211) 1)) (assign (id run-pass-temp212) (array-access (id reg) 2)) (assign (id implement-local-if114) (== (id run-pass-temp212) 11)) (assign (id run-pass-temp213) (array-access (id reg) 2)) (assign (id implement-local-if115) (== (id run-pass-temp213) 10)) (local-if ((id implement-local-if113) (sequence (assign (id run-pass-temp90) (array-access (id reg) 4)) (goto L262))) ((id implement-local-if114) (sequence (assign (id run-pass-temp91) (array-access (id reg) 4)) (goto L264))) ((id implement-local-if115) (sequence (assign (id run-pass-temp92) (array-access (id reg) 4)) (goto L266))) (else skip))) *)

ELSE
        BEGIN
        m3__run_45_pass_45_temp214 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp214) (>> (id ri-uniquify-temp0) 16)) *)

        m3__run_45_pass_45_temp160 := Word.And( m3__run_45_pass_45_temp214 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp160) (& (id run-pass-temp214) 31)) *)

        m3__run_45_pass_45_temp70 := frame.m3__reg[m3__run_45_pass_45_temp160];(*m3cws*)
        (* (assign (id run-pass-temp70) (array-access (id reg) (id run-pass-temp160))) *)

        m3__run_45_pass_45_temp215 := Word.Shift( m3__ri_45_uniquify_45_temp0 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp215) (>> (id ri-uniquify-temp0) 21)) *)

        m3__run_45_pass_45_temp161 := Word.And( m3__run_45_pass_45_temp215 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp161) (& (id run-pass-temp215) 31)) *)

        m3__run_45_pass_45_temp69 := frame.m3__reg[m3__run_45_pass_45_temp161];(*m3cws*)
        (* (assign (id run-pass-temp69) (array-access (id reg) (id run-pass-temp161))) *)

        m3__ar_45_uniquify_45_temp2 := m3__exec_95_rtype(m3__ri_45_uniquify_45_temp0, m3__run_45_pass_45_temp69, m3__run_45_pass_45_temp70);(*m3cws*)
        (* (assign (id ar-uniquify-temp2) (proc-call exec_rtype (id ri-uniquify-temp0) (id run-pass-temp69) (id run-pass-temp70))) *)

        frame.m3__exc_95_code := (Word.And(Word.And( m3__ar_45_uniquify_45_temp2 , 7 ) , UInt4.Mask)) ;(*m3cws*)
        (* (assign (id exc_code) (& (id ar-uniquify-temp2) 7)) *)

        m3__run_45_pass_45_temp220 := Word.Shift( m3__ar_45_uniquify_45_temp2 , -( 3 ) );(*m3cws*)
        (* (assign (id run-pass-temp220) (>> (id ar-uniquify-temp2) 3)) *)

        m3__run_45_pass_45_temp218 := Word.And( m3__run_45_pass_45_temp220 , 1 );(*m3cws*)
        (* (assign (id run-pass-temp218) (& (id run-pass-temp220) 1)) *)

        m3__run_45_pass_45_temp222 := Word.Shift( m3__ar_45_uniquify_45_temp2 , -( 4 ) );(*m3cws*)
        (* (assign (id run-pass-temp222) (>> (id ar-uniquify-temp2) 4)) *)

        m3__run_45_pass_45_temp221 := Word.And( m3__run_45_pass_45_temp222 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp221) (& (id run-pass-temp222) 31)) *)

        m3__run_45_pass_45_temp219 := ORD( m3__run_45_pass_45_temp221 # 0 );(*m3cws*)
        (* (assign (id run-pass-temp219) (!= (id run-pass-temp221) 0)) *)

        m3__run_45_pass_45_temp216 := Word.And( m3__run_45_pass_45_temp218 , m3__run_45_pass_45_temp219 );(*m3cws*)
        (* (assign (id run-pass-temp216) (& (id run-pass-temp218) (id run-pass-temp219))) *)

        m3__run_45_pass_45_temp217 := ORD( frame.m3__exc_95_code = 0 );(*m3cws*)
        (* (assign (id run-pass-temp217) (== (id exc_code) 0)) *)

        m3__implement_45_local_45_if116 := (Word.And(Word.And( m3__run_45_pass_45_temp216 , m3__run_45_pass_45_temp217 ) , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id implement-local-if116) (& (id run-pass-temp216) (id run-pass-temp217))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if116 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp71 := Word.Shift( m3__ar_45_uniquify_45_temp2 , -( 4 ) );(*m3cws*)
        (* (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) *)

        m3__run_45_pass_45_temp27 := Word.And( m3__run_45_pass_45_temp71 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) *)

        m3__run_45_pass_45_temp72 := Word.Shift( m3__ar_45_uniquify_45_temp2 , -( 9 ) );(*m3cws*)
        (* (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) *)

        frame.m3__reg[m3__run_45_pass_45_temp27] := Word.And( m3__run_45_pass_45_temp72 , 4294967295 );(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if116) (sequence (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295)))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp214) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp160) (& (id run-pass-temp214) 31)) (assign (id run-pass-temp70) (array-access (id reg) (id run-pass-temp160))) (assign (id run-pass-temp215) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp161) (& (id run-pass-temp215) 31)) (assign (id run-pass-temp69) (array-access (id reg) (id run-pass-temp161))) (assign (id ar-uniquify-temp2) (proc-call exec_rtype (id ri-uniquify-temp0) (id run-pass-temp69) (id run-pass-temp70))) (assign (id exc_code) (& (id ar-uniquify-temp2) 7)) (assign (id run-pass-temp220) (>> (id ar-uniquify-temp2) 3)) (assign (id run-pass-temp218) (& (id run-pass-temp220) 1)) (assign (id run-pass-temp222) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp221) (& (id run-pass-temp222) 31)) (assign (id run-pass-temp219) (!= (id run-pass-temp221) 0)) (assign (id run-pass-temp216) (& (id run-pass-temp218) (id run-pass-temp219))) (assign (id run-pass-temp217) (== (id exc_code) 0)) (assign (id implement-local-if116) (& (id run-pass-temp216) (id run-pass-temp217))) (local-if ((id implement-local-if116) (sequence (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295)))) (else skip))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if117) (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp36) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp18) (& (id run-pass-temp36) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp18))))) ((id implement-local-if118) (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp37) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp19) (& (id run-pass-temp37) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp19))) (assign (id run-pass-temp190) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp189) (& (id run-pass-temp190) 31)) (assign (id implement-local-if101) (!= (id run-pass-temp189) 0)) (local-if ((id implement-local-if101) (sequence (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) (assign (id run-pass-temp39) (+ (id pc) 8)) (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295)))) (else skip)))) ((id implement-local-if119) (sequence (assign (id prod-uniquify-temp16) 0) (assign (id a_neg-uniquify-temp14) 0) (assign (id b_neg-uniquify-temp12) 0) (assign (id a_abs-uniquify-temp10) 0) (assign (id b_abs-uniquify-temp8) 0) (assign (id run-pass-temp191) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp146) (& (id run-pass-temp191) 31)) (assign (id run-pass-temp40) (array-access (id reg) (id run-pass-temp146))) (assign (id a_neg-uniquify-temp14) (>= (id run-pass-temp40) 2147483648)) (assign (id run-pass-temp192) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp147) (& (id run-pass-temp192) 31)) (assign (id run-pass-temp41) (array-access (id reg) (id run-pass-temp147))) (assign (id b_neg-uniquify-temp12) (>= (id run-pass-temp41) 2147483648)) (assign (id implement-local-if102) (id a_neg-uniquify-temp14)) (local-if ((id implement-local-if102) (sequence (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295)))) (else (sequence (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295))))))) ((id implement-local-if120) (sequence (assign (id prod-uniquify-temp17) 0) (assign (id run-pass-temp195) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp150) (& (id run-pass-temp195) 31)) (assign (id run-pass-temp50) (array-access (id reg) (id run-pass-temp150))) (assign (id run-pass-temp196) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp151) (& (id run-pass-temp196) 31)) (assign (id run-pass-temp51) (array-access (id reg) (id run-pass-temp151))) (assign (id prod-uniquify-temp17) ( * (id run-pass-temp50) (id run-pass-temp51))) (assign (id lo) (& (id prod-uniquify-temp17) 4294967295)) (assign (id run-pass-temp52) (>> (id prod-uniquify-temp17) 32)) (assign (id hi) (& (id run-pass-temp52) 4294967295)))) ((id implement-local-if121) (sequence (assign (id run-pass-temp251) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp249) (& (id run-pass-temp251) 31)) (assign (id run-pass-temp197) (array-access (id reg) (id run-pass-temp249))) (assign (id implement-local-if109) (!= (id run-pass-temp197) 0)) (local-if ((id implement-local-if109) (sequence (assign (id a_neg-uniquify-temp15) 0) (assign (id b_neg-uniquify-temp13) 0) (assign (id a_abs-uniquify-temp11) 0) (assign (id b_abs-uniquify-temp9) 0) (assign (id q) 0) (assign (id r) 0) (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))))))) (else skip)))) ((id implement-local-if122) (sequence (assign (id run-pass-temp252) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp250) (& (id run-pass-temp252) 31)) (assign (id run-pass-temp202) (array-access (id reg) (id run-pass-temp250))) (assign (id implement-local-if110) (!= (id run-pass-temp202) 0)) (local-if ((id implement-local-if110) (sequence (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66))))) (else skip)))) ((id implement-local-if123) (sequence (assign (id run-pass-temp208) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp207) (& (id run-pass-temp208) 31)) (assign (id implement-local-if111) (!= (id run-pass-temp207) 0)) (local-if ((id implement-local-if111) (sequence (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) (assign (array-access (id reg) (id run-pass-temp25)) (id hi)))) (else skip)))) ((id implement-local-if124) (sequence (assign (id run-pass-temp210) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp209) (& (id run-pass-temp210) 31)) (assign (id implement-local-if112) (!= (id run-pass-temp209) 0)) (local-if ((id implement-local-if112) (sequence (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) (assign (array-access (id reg) (id run-pass-temp26)) (id lo)))) (else skip)))) ((id implement-local-if125) (sequence (assign (id run-pass-temp211) (array-access (id reg) 2)) (assign (id implement-local-if113) (== (id run-pass-temp211) 1)) (assign (id run-pass-temp212) (array-access (id reg) 2)) (assign (id implement-local-if114) (== (id run-pass-temp212) 11)) (assign (id run-pass-temp213) (array-access (id reg) 2)) (assign (id implement-local-if115) (== (id run-pass-temp213) 10)) (local-if ((id implement-local-if113) (sequence (assign (id run-pass-temp90) (array-access (id reg) 4)) (goto L262))) ((id implement-local-if114) (sequence (assign (id run-pass-temp91) (array-access (id reg) 4)) (goto L264))) ((id implement-local-if115) (sequence (assign (id run-pass-temp92) (array-access (id reg) 4)) (goto L266))) (else skip)))) (else (sequence (assign (id run-pass-temp214) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp160) (& (id run-pass-temp214) 31)) (assign (id run-pass-temp70) (array-access (id reg) (id run-pass-temp160))) (assign (id run-pass-temp215) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp161) (& (id run-pass-temp215) 31)) (assign (id run-pass-temp69) (array-access (id reg) (id run-pass-temp161))) (assign (id ar-uniquify-temp2) (proc-call exec_rtype (id ri-uniquify-temp0) (id run-pass-temp69) (id run-pass-temp70))) (assign (id exc_code) (& (id ar-uniquify-temp2) 7)) (assign (id run-pass-temp220) (>> (id ar-uniquify-temp2) 3)) (assign (id run-pass-temp218) (& (id run-pass-temp220) 1)) (assign (id run-pass-temp222) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp221) (& (id run-pass-temp222) 31)) (assign (id run-pass-temp219) (!= (id run-pass-temp221) 0)) (assign (id run-pass-temp216) (& (id run-pass-temp218) (id run-pass-temp219))) (assign (id run-pass-temp217) (== (id exc_code) 0)) (assign (id implement-local-if116) (& (id run-pass-temp216) (id run-pass-temp217))) (local-if ((id implement-local-if116) (sequence (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295)))) (else skip))))) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ar-uniquify-temp2) 0) (assign (id ri-uniquify-temp0) (id instr)) (assign (id run-pass-temp180) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if117) (== (id run-pass-temp180) 8)) (assign (id run-pass-temp181) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if118) (== (id run-pass-temp181) 9)) (assign (id run-pass-temp182) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if119) (== (id run-pass-temp182) 24)) (assign (id run-pass-temp183) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if120) (== (id run-pass-temp183) 25)) (assign (id run-pass-temp184) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if121) (== (id run-pass-temp184) 26)) (assign (id run-pass-temp185) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if122) (== (id run-pass-temp185) 27)) (assign (id run-pass-temp186) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if123) (== (id run-pass-temp186) 16)) (assign (id run-pass-temp187) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if124) (== (id run-pass-temp187) 18)) (assign (id run-pass-temp188) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if125) (== (id run-pass-temp188) 12)) (local-if ((id implement-local-if117) (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp36) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp18) (& (id run-pass-temp36) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp18))))) ((id implement-local-if118) (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp37) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp19) (& (id run-pass-temp37) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp19))) (assign (id run-pass-temp190) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp189) (& (id run-pass-temp190) 31)) (assign (id implement-local-if101) (!= (id run-pass-temp189) 0)) (local-if ((id implement-local-if101) (sequence (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) (assign (id run-pass-temp39) (+ (id pc) 8)) (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295)))) (else skip)))) ((id implement-local-if119) (sequence (assign (id prod-uniquify-temp16) 0) (assign (id a_neg-uniquify-temp14) 0) (assign (id b_neg-uniquify-temp12) 0) (assign (id a_abs-uniquify-temp10) 0) (assign (id b_abs-uniquify-temp8) 0) (assign (id run-pass-temp191) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp146) (& (id run-pass-temp191) 31)) (assign (id run-pass-temp40) (array-access (id reg) (id run-pass-temp146))) (assign (id a_neg-uniquify-temp14) (>= (id run-pass-temp40) 2147483648)) (assign (id run-pass-temp192) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp147) (& (id run-pass-temp192) 31)) (assign (id run-pass-temp41) (array-access (id reg) (id run-pass-temp147))) (assign (id b_neg-uniquify-temp12) (>= (id run-pass-temp41) 2147483648)) (assign (id implement-local-if102) (id a_neg-uniquify-temp14)) (local-if ((id implement-local-if102) (sequence (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295)))) (else (sequence (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295))))))) ((id implement-local-if120) (sequence (assign (id prod-uniquify-temp17) 0) (assign (id run-pass-temp195) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp150) (& (id run-pass-temp195) 31)) (assign (id run-pass-temp50) (array-access (id reg) (id run-pass-temp150))) (assign (id run-pass-temp196) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp151) (& (id run-pass-temp196) 31)) (assign (id run-pass-temp51) (array-access (id reg) (id run-pass-temp151))) (assign (id prod-uniquify-temp17) ( * (id run-pass-temp50) (id run-pass-temp51))) (assign (id lo) (& (id prod-uniquify-temp17) 4294967295)) (assign (id run-pass-temp52) (>> (id prod-uniquify-temp17) 32)) (assign (id hi) (& (id run-pass-temp52) 4294967295)))) ((id implement-local-if121) (sequence (assign (id run-pass-temp251) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp249) (& (id run-pass-temp251) 31)) (assign (id run-pass-temp197) (array-access (id reg) (id run-pass-temp249))) (assign (id implement-local-if109) (!= (id run-pass-temp197) 0)) (local-if ((id implement-local-if109) (sequence (assign (id a_neg-uniquify-temp15) 0) (assign (id b_neg-uniquify-temp13) 0) (assign (id a_abs-uniquify-temp11) 0) (assign (id b_abs-uniquify-temp9) 0) (assign (id q) 0) (assign (id r) 0) (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))))))) (else skip)))) ((id implement-local-if122) (sequence (assign (id run-pass-temp252) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp250) (& (id run-pass-temp252) 31)) (assign (id run-pass-temp202) (array-access (id reg) (id run-pass-temp250))) (assign (id implement-local-if110) (!= (id run-pass-temp202) 0)) (local-if ((id implement-local-if110) (sequence (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66))))) (else skip)))) ((id implement-local-if123) (sequence (assign (id run-pass-temp208) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp207) (& (id run-pass-temp208) 31)) (assign (id implement-local-if111) (!= (id run-pass-temp207) 0)) (local-if ((id implement-local-if111) (sequence (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) (assign (array-access (id reg) (id run-pass-temp25)) (id hi)))) (else skip)))) ((id implement-local-if124) (sequence (assign (id run-pass-temp210) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp209) (& (id run-pass-temp210) 31)) (assign (id implement-local-if112) (!= (id run-pass-temp209) 0)) (local-if ((id implement-local-if112) (sequence (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) (assign (array-access (id reg) (id run-pass-temp26)) (id lo)))) (else skip)))) ((id implement-local-if125) (sequence (assign (id run-pass-temp211) (array-access (id reg) 2)) (assign (id implement-local-if113) (== (id run-pass-temp211) 1)) (assign (id run-pass-temp212) (array-access (id reg) 2)) (assign (id implement-local-if114) (== (id run-pass-temp212) 11)) (assign (id run-pass-temp213) (array-access (id reg) 2)) (assign (id implement-local-if115) (== (id run-pass-temp213) 10)) (local-if ((id implement-local-if113) (sequence (assign (id run-pass-temp90) (array-access (id reg) 4)) (goto L262))) ((id implement-local-if114) (sequence (assign (id run-pass-temp91) (array-access (id reg) 4)) (goto L264))) ((id implement-local-if115) (sequence (assign (id run-pass-temp92) (array-access (id reg) 4)) (goto L266))) (else skip)))) (else (sequence (assign (id run-pass-temp214) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp160) (& (id run-pass-temp214) 31)) (assign (id run-pass-temp70) (array-access (id reg) (id run-pass-temp160))) (assign (id run-pass-temp215) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp161) (& (id run-pass-temp215) 31)) (assign (id run-pass-temp69) (array-access (id reg) (id run-pass-temp161))) (assign (id ar-uniquify-temp2) (proc-call exec_rtype (id ri-uniquify-temp0) (id run-pass-temp69) (id run-pass-temp70))) (assign (id exc_code) (& (id ar-uniquify-temp2) 7)) (assign (id run-pass-temp220) (>> (id ar-uniquify-temp2) 3)) (assign (id run-pass-temp218) (& (id run-pass-temp220) 1)) (assign (id run-pass-temp222) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp221) (& (id run-pass-temp222) 31)) (assign (id run-pass-temp219) (!= (id run-pass-temp221) 0)) (assign (id run-pass-temp216) (& (id run-pass-temp218) (id run-pass-temp219))) (assign (id run-pass-temp217) (== (id exc_code) 0)) (assign (id implement-local-if116) (& (id run-pass-temp216) (id run-pass-temp217))) (local-if ((id implement-local-if116) (sequence (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295)))) (else skip))))) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if136 # 0 ) THEN
        BEGIN
        m3__ii_45_uniquify_45_temp4 := frame.m3__instr;(*m3cws*)
        (* (assign (id ii-uniquify-temp4) (id instr)) *)

        m3__run_45_pass_45_temp223 := Word.Shift( m3__ii_45_uniquify_45_temp4 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp223) (>> (id ii-uniquify-temp4) 16)) *)

        m3__run_45_pass_45_temp162 := Word.And( m3__run_45_pass_45_temp223 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp162) (& (id run-pass-temp223) 31)) *)

        m3__run_45_pass_45_temp74 := frame.m3__reg[m3__run_45_pass_45_temp162];(*m3cws*)
        (* (assign (id run-pass-temp74) (array-access (id reg) (id run-pass-temp162))) *)

        m3__run_45_pass_45_temp224 := Word.Shift( m3__ii_45_uniquify_45_temp4 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp224) (>> (id ii-uniquify-temp4) 21)) *)

        m3__run_45_pass_45_temp163 := Word.And( m3__run_45_pass_45_temp224 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp163) (& (id run-pass-temp224) 31)) *)

        m3__run_45_pass_45_temp73 := frame.m3__reg[m3__run_45_pass_45_temp163];(*m3cws*)
        (* (assign (id run-pass-temp73) (array-access (id reg) (id run-pass-temp163))) *)

        m3__br := m3__exec_95_branch(m3__ii_45_uniquify_45_temp4, m3__run_45_pass_45_temp73, m3__run_45_pass_45_temp74, frame.m3__pc);(*m3cws*)
        (* (assign (id br) (proc-call exec_branch (id ii-uniquify-temp4) (id run-pass-temp73) (id run-pass-temp74) (id pc))) *)

        m3__run_45_pass_45_temp225 := Word.Shift( m3__br , -( 32 ) );(*m3cws*)
        (* (assign (id run-pass-temp225) (>> (id br) 32)) *)

        m3__implement_45_local_45_if126 := (Word.And(Word.And( m3__run_45_pass_45_temp225 , 1 ) , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id implement-local-if126) (& (id run-pass-temp225) 1)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if126 # 0 ) THEN
        BEGIN
        frame.m3__branch_95_pending := 1;(*m3cws*)
        (* (assign (id branch_pending) 1) *)

        frame.m3__branch_95_target := (Word.And(Word.And( m3__br , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id branch_target) (& (id br) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id branch_pending) 1) (assign (id branch_target) (& (id br) 4294967295))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if126) (sequence (assign (id branch_pending) 1) (assign (id branch_target) (& (id br) 4294967295)))) (else skip)) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ii-uniquify-temp4) (id instr)) (assign (id run-pass-temp223) (>> (id ii-uniquify-temp4) 16)) (assign (id run-pass-temp162) (& (id run-pass-temp223) 31)) (assign (id run-pass-temp74) (array-access (id reg) (id run-pass-temp162))) (assign (id run-pass-temp224) (>> (id ii-uniquify-temp4) 21)) (assign (id run-pass-temp163) (& (id run-pass-temp224) 31)) (assign (id run-pass-temp73) (array-access (id reg) (id run-pass-temp163))) (assign (id br) (proc-call exec_branch (id ii-uniquify-temp4) (id run-pass-temp73) (id run-pass-temp74) (id pc))) (assign (id run-pass-temp225) (>> (id br) 32)) (assign (id implement-local-if126) (& (id run-pass-temp225) 1)) (local-if ((id implement-local-if126) (sequence (assign (id branch_pending) 1) (assign (id branch_target) (& (id br) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if137 # 0 ) THEN
        BEGIN
        m3__ji := frame.m3__instr;(*m3cws*)
        (* (assign (id ji) (id instr)) *)

        frame.m3__jr := m3__exec_95_jump(m3__ji, frame.m3__pc);(*m3cws*)
        (* (assign (id jr) (proc-call exec_jump (id ji) (id pc))) *)

        frame.m3__branch_95_pending := 1;(*m3cws*)
        (* (assign (id branch_pending) 1) *)

        Mpz.ShiftNegMpz( frame.c , frame.m3__jr , m3__constant12 ); m3__run_45_pass_45_temp75 := Mpz.ToInteger(frame.c);(*m3cws*)
        (* (assign (id run-pass-temp75) (>> (id jr) 38)) *)

        frame.m3__branch_95_target := Word.And( m3__run_45_pass_45_temp75 , 4294967295 );(*m3cws*)
        (* (assign (id branch_target) (& (id run-pass-temp75) 4294967295)) *)

        Mpz.set(frame.b, m3__constant13); Mpz.and(frame.m3__run_45_pass_45_temp226 , frame.m3__jr , frame.b);(*m3cws*)
        (* (assign (id run-pass-temp226) (& (id jr) 1)) *)

        Mpz.set(frame.b, m3__constant14); Mpz.ShiftNegMpz(frame.m3__run_45_pass_45_temp229 , frame.m3__jr , frame.b);(*m3cws*)
        (* (assign (id run-pass-temp229) (>> (id jr) 1)) *)

        Mpz.set(frame.b, m3__constant15); Mpz.and(frame.m3__run_45_pass_45_temp228 , frame.m3__run_45_pass_45_temp229 , frame.b);(*m3cws*)
        (* (assign (id run-pass-temp228) (& (id run-pass-temp229) 31)) *)

        m3__run_45_pass_45_temp227 := ORD( Mpz.cmp( frame.m3__run_45_pass_45_temp228 , m3__constant16 ) # 0 );(*m3cws*)
        (* (assign (id run-pass-temp227) (!= (id run-pass-temp228) 0)) *)

        Mpz.and( frame.c , frame.m3__run_45_pass_45_temp226 , DynamicInt.ConvertNativeInt(frame.b, m3__run_45_pass_45_temp227) ); m3__implement_45_local_45_if127 := (Word.And(Mpz.ToInteger(frame.c) , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id implement-local-if127) (& (id run-pass-temp226) (id run-pass-temp227))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if127 # 0 ) THEN
        BEGIN
        Mpz.set(frame.b, m3__constant17); Mpz.ShiftNegMpz(frame.m3__run_45_pass_45_temp76 , frame.m3__jr , frame.b);(*m3cws*)
        (* (assign (id run-pass-temp76) (>> (id jr) 1)) *)

        Mpz.set(frame.b, m3__constant18); Mpz.and(frame.m3__run_45_pass_45_temp28 , frame.m3__run_45_pass_45_temp76 , frame.b);(*m3cws*)
        (* (assign (id run-pass-temp28) (& (id run-pass-temp76) 31)) *)

        Mpz.set(frame.b, m3__constant19); Mpz.ShiftNegMpz(frame.m3__run_45_pass_45_temp77 , frame.m3__jr , frame.b);(*m3cws*)
        (* (assign (id run-pass-temp77) (>> (id jr) 6)) *)

        Mpz.and( frame.c , frame.m3__run_45_pass_45_temp77 , m3__constant20 ); frame.m3__reg[Mpz.ToInteger(frame.m3__run_45_pass_45_temp28)] := (Word.And(Mpz.ToInteger(frame.c) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp28)) (& (id run-pass-temp77) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp76) (>> (id jr) 1)) (assign (id run-pass-temp28) (& (id run-pass-temp76) 31)) (assign (id run-pass-temp77) (>> (id jr) 6)) (assign (array-access (id reg) (id run-pass-temp28)) (& (id run-pass-temp77) 4294967295))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if127) (sequence (assign (id run-pass-temp76) (>> (id jr) 1)) (assign (id run-pass-temp28) (& (id run-pass-temp76) 31)) (assign (id run-pass-temp77) (>> (id jr) 6)) (assign (array-access (id reg) (id run-pass-temp28)) (& (id run-pass-temp77) 4294967295)))) (else skip)) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ji) (id instr)) (assign (id jr) (proc-call exec_jump (id ji) (id pc))) (assign (id branch_pending) 1) (assign (id run-pass-temp75) (>> (id jr) 38)) (assign (id branch_target) (& (id run-pass-temp75) 4294967295)) (assign (id run-pass-temp226) (& (id jr) 1)) (assign (id run-pass-temp229) (>> (id jr) 1)) (assign (id run-pass-temp228) (& (id run-pass-temp229) 31)) (assign (id run-pass-temp227) (!= (id run-pass-temp228) 0)) (assign (id implement-local-if127) (& (id run-pass-temp226) (id run-pass-temp227))) (local-if ((id implement-local-if127) (sequence (assign (id run-pass-temp76) (>> (id jr) 1)) (assign (id run-pass-temp28) (& (id run-pass-temp76) 31)) (assign (id run-pass-temp77) (>> (id jr) 6)) (assign (array-access (id reg) (id run-pass-temp28)) (& (id run-pass-temp77) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if138 # 0 ) THEN
        BEGIN
        m3__ii_45_uniquify_45_temp5 := frame.m3__instr;(*m3cws*)
        (* (assign (id ii-uniquify-temp5) (id instr)) *)

        m3__run_45_pass_45_temp230 := Word.Shift( m3__ii_45_uniquify_45_temp5 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp230) (>> (id ii-uniquify-temp5) 21)) *)

        m3__run_45_pass_45_temp164 := Word.And( m3__run_45_pass_45_temp230 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp164) (& (id run-pass-temp230) 31)) *)

        m3__run_45_pass_45_temp78 := frame.m3__reg[m3__run_45_pass_45_temp164];(*m3cws*)
        (* (assign (id run-pass-temp78) (array-access (id reg) (id run-pass-temp164))) *)

        m3__lr := m3__exec_95_load(m3__ii_45_uniquify_45_temp5, m3__run_45_pass_45_temp78, frame.m3__mem);(*m3cws*)
        (* (assign (id lr) (proc-call exec_load (id ii-uniquify-temp5) (id run-pass-temp78) (id mem))) *)

        m3__run_45_pass_45_temp231 := Word.And( m3__lr , 31 );(*m3cws*)
        (* (assign (id run-pass-temp231) (& (id lr) 31)) *)

        m3__implement_45_local_45_if128 := ORD( m3__run_45_pass_45_temp231 # 0 );(*m3cws*)
        (* (assign (id implement-local-if128) (!= (id run-pass-temp231) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if128 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp29 := Word.And( m3__lr , 31 );(*m3cws*)
        (* (assign (id run-pass-temp29) (& (id lr) 31)) *)

        m3__run_45_pass_45_temp79 := Word.Shift( m3__lr , -( 5 ) );(*m3cws*)
        (* (assign (id run-pass-temp79) (>> (id lr) 5)) *)

        frame.m3__reg[m3__run_45_pass_45_temp29] := Word.And( m3__run_45_pass_45_temp79 , 4294967295 );(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp29)) (& (id run-pass-temp79) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp29) (& (id lr) 31)) (assign (id run-pass-temp79) (>> (id lr) 5)) (assign (array-access (id reg) (id run-pass-temp29)) (& (id run-pass-temp79) 4294967295))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if128) (sequence (assign (id run-pass-temp29) (& (id lr) 31)) (assign (id run-pass-temp79) (>> (id lr) 5)) (assign (array-access (id reg) (id run-pass-temp29)) (& (id run-pass-temp79) 4294967295)))) (else skip)) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ii-uniquify-temp5) (id instr)) (assign (id run-pass-temp230) (>> (id ii-uniquify-temp5) 21)) (assign (id run-pass-temp164) (& (id run-pass-temp230) 31)) (assign (id run-pass-temp78) (array-access (id reg) (id run-pass-temp164))) (assign (id lr) (proc-call exec_load (id ii-uniquify-temp5) (id run-pass-temp78) (id mem))) (assign (id run-pass-temp231) (& (id lr) 31)) (assign (id implement-local-if128) (!= (id run-pass-temp231) 0)) (local-if ((id implement-local-if128) (sequence (assign (id run-pass-temp29) (& (id lr) 31)) (assign (id run-pass-temp79) (>> (id lr) 5)) (assign (array-access (id reg) (id run-pass-temp29)) (& (id run-pass-temp79) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if139 # 0 ) THEN
        BEGIN
        m3__ii_45_uniquify_45_temp6 := frame.m3__instr;(*m3cws*)
        (* (assign (id ii-uniquify-temp6) (id instr)) *)

        m3__run_45_pass_45_temp232 := Word.Shift( m3__ii_45_uniquify_45_temp6 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp232) (>> (id ii-uniquify-temp6) 16)) *)

        m3__run_45_pass_45_temp165 := Word.And( m3__run_45_pass_45_temp232 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp165) (& (id run-pass-temp232) 31)) *)

        m3__run_45_pass_45_temp95 := frame.m3__reg[m3__run_45_pass_45_temp165];(*m3cws*)
        (* (assign (id run-pass-temp95) (array-access (id reg) (id run-pass-temp165))) *)

        m3__run_45_pass_45_temp233 := Word.Shift( m3__ii_45_uniquify_45_temp6 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp233) (>> (id ii-uniquify-temp6) 21)) *)

        m3__run_45_pass_45_temp166 := Word.And( m3__run_45_pass_45_temp233 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp166) (& (id run-pass-temp233) 31)) *)

        m3__run_45_pass_45_temp94 := frame.m3__reg[m3__run_45_pass_45_temp166];(*m3cws*)
        (* (assign (id run-pass-temp94) (array-access (id reg) (id run-pass-temp166))) *)

        m3__exec_95_store(m3__ii_45_uniquify_45_temp6, m3__run_45_pass_45_temp94, m3__run_45_pass_45_temp95, frame.m3__mem);(*m3cws*)
        (* (eval (proc-call exec_store (id ii-uniquify-temp6) (id run-pass-temp94) (id run-pass-temp95) (id mem))) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ii-uniquify-temp6) (id instr)) (assign (id run-pass-temp232) (>> (id ii-uniquify-temp6) 16)) (assign (id run-pass-temp165) (& (id run-pass-temp232) 31)) (assign (id run-pass-temp95) (array-access (id reg) (id run-pass-temp165))) (assign (id run-pass-temp233) (>> (id ii-uniquify-temp6) 21)) (assign (id run-pass-temp166) (& (id run-pass-temp233) 31)) (assign (id run-pass-temp94) (array-access (id reg) (id run-pass-temp166))) (eval (proc-call exec_store (id ii-uniquify-temp6) (id run-pass-temp94) (id run-pass-temp95) (id mem))) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if140 # 0 ) THEN
        BEGIN
        m3__ii_45_uniquify_45_temp7 := frame.m3__instr;(*m3cws*)
        (* (assign (id ii-uniquify-temp7) (id instr)) *)

        m3__run_45_pass_45_temp234 := Word.Shift( m3__ii_45_uniquify_45_temp7 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp234) (>> (id ii-uniquify-temp7) 21)) *)

        m3__run_45_pass_45_temp167 := Word.And( m3__run_45_pass_45_temp234 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp167) (& (id run-pass-temp234) 31)) *)

        m3__run_45_pass_45_temp80 := frame.m3__reg[m3__run_45_pass_45_temp167];(*m3cws*)
        (* (assign (id run-pass-temp80) (array-access (id reg) (id run-pass-temp167))) *)

        m3__ar_45_uniquify_45_temp3 := m3__exec_95_itype(m3__ii_45_uniquify_45_temp7, m3__run_45_pass_45_temp80);(*m3cws*)
        (* (assign (id ar-uniquify-temp3) (proc-call exec_itype (id ii-uniquify-temp7) (id run-pass-temp80))) *)

        m3__run_45_pass_45_temp237 := Word.Shift( m3__ar_45_uniquify_45_temp3 , -( 3 ) );(*m3cws*)
        (* (assign (id run-pass-temp237) (>> (id ar-uniquify-temp3) 3)) *)

        m3__run_45_pass_45_temp235 := Word.And( m3__run_45_pass_45_temp237 , 1 );(*m3cws*)
        (* (assign (id run-pass-temp235) (& (id run-pass-temp237) 1)) *)

        m3__run_45_pass_45_temp239 := Word.Shift( m3__ar_45_uniquify_45_temp3 , -( 4 ) );(*m3cws*)
        (* (assign (id run-pass-temp239) (>> (id ar-uniquify-temp3) 4)) *)

        m3__run_45_pass_45_temp238 := Word.And( m3__run_45_pass_45_temp239 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp238) (& (id run-pass-temp239) 31)) *)

        m3__run_45_pass_45_temp236 := ORD( m3__run_45_pass_45_temp238 # 0 );(*m3cws*)
        (* (assign (id run-pass-temp236) (!= (id run-pass-temp238) 0)) *)

        m3__implement_45_local_45_if129 := (Word.And(Word.And( m3__run_45_pass_45_temp235 , m3__run_45_pass_45_temp236 ) , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id implement-local-if129) (& (id run-pass-temp235) (id run-pass-temp236))) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if129 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp81 := Word.Shift( m3__ar_45_uniquify_45_temp3 , -( 4 ) );(*m3cws*)
        (* (assign (id run-pass-temp81) (>> (id ar-uniquify-temp3) 4)) *)

        m3__run_45_pass_45_temp30 := Word.And( m3__run_45_pass_45_temp81 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp30) (& (id run-pass-temp81) 31)) *)

        m3__run_45_pass_45_temp82 := Word.Shift( m3__ar_45_uniquify_45_temp3 , -( 9 ) );(*m3cws*)
        (* (assign (id run-pass-temp82) (>> (id ar-uniquify-temp3) 9)) *)

        frame.m3__reg[m3__run_45_pass_45_temp30] := Word.And( m3__run_45_pass_45_temp82 , 4294967295 );(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp30)) (& (id run-pass-temp82) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp81) (>> (id ar-uniquify-temp3) 4)) (assign (id run-pass-temp30) (& (id run-pass-temp81) 31)) (assign (id run-pass-temp82) (>> (id ar-uniquify-temp3) 9)) (assign (array-access (id reg) (id run-pass-temp30)) (& (id run-pass-temp82) 4294967295))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if129) (sequence (assign (id run-pass-temp81) (>> (id ar-uniquify-temp3) 4)) (assign (id run-pass-temp30) (& (id run-pass-temp81) 31)) (assign (id run-pass-temp82) (>> (id ar-uniquify-temp3) 9)) (assign (array-access (id reg) (id run-pass-temp30)) (& (id run-pass-temp82) 4294967295)))) (else skip)) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ii-uniquify-temp7) (id instr)) (assign (id run-pass-temp234) (>> (id ii-uniquify-temp7) 21)) (assign (id run-pass-temp167) (& (id run-pass-temp234) 31)) (assign (id run-pass-temp80) (array-access (id reg) (id run-pass-temp167))) (assign (id ar-uniquify-temp3) (proc-call exec_itype (id ii-uniquify-temp7) (id run-pass-temp80))) (assign (id run-pass-temp237) (>> (id ar-uniquify-temp3) 3)) (assign (id run-pass-temp235) (& (id run-pass-temp237) 1)) (assign (id run-pass-temp239) (>> (id ar-uniquify-temp3) 4)) (assign (id run-pass-temp238) (& (id run-pass-temp239) 31)) (assign (id run-pass-temp236) (!= (id run-pass-temp238) 0)) (assign (id implement-local-if129) (& (id run-pass-temp235) (id run-pass-temp236))) (local-if ((id implement-local-if129) (sequence (assign (id run-pass-temp81) (>> (id ar-uniquify-temp3) 4)) (assign (id run-pass-temp30) (& (id run-pass-temp81) 31)) (assign (id run-pass-temp82) (>> (id ar-uniquify-temp3) 9)) (assign (array-access (id reg) (id run-pass-temp30)) (& (id run-pass-temp82) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSIF ( m3__implement_45_local_45_if141 # 0 ) THEN
        BEGIN
        m3__ri_45_uniquify_45_temp1 := frame.m3__instr;(*m3cws*)
        (* (assign (id ri-uniquify-temp1) (id instr)) *)

        m3__run_45_pass_45_temp241 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp241) (>> (id ri-uniquify-temp1) 21)) *)

        m3__run_45_pass_45_temp240 := Word.And( m3__run_45_pass_45_temp241 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp240) (& (id run-pass-temp241) 31)) *)

        m3__implement_45_local_45_if131 := ORD( m3__run_45_pass_45_temp240 = 0 );(*m3cws*)
        (* (assign (id implement-local-if131) (== (id run-pass-temp240) 0)) *)

        m3__run_45_pass_45_temp243 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 21 ) );(*m3cws*)
        (* (assign (id run-pass-temp243) (>> (id ri-uniquify-temp1) 21)) *)

        m3__run_45_pass_45_temp242 := Word.And( m3__run_45_pass_45_temp243 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp242) (& (id run-pass-temp243) 31)) *)

        m3__implement_45_local_45_if132 := ORD( m3__run_45_pass_45_temp242 = 4 );(*m3cws*)
        (* (assign (id implement-local-if132) (== (id run-pass-temp242) 4)) *)

        m3__run_45_pass_45_temp244 := Word.And( m3__ri_45_uniquify_45_temp1 , 63 );(*m3cws*)
        (* (assign (id run-pass-temp244) (& (id ri-uniquify-temp1) 63)) *)

        m3__implement_45_local_45_if133 := ORD( m3__run_45_pass_45_temp244 = 16 );(*m3cws*)
        (* (assign (id implement-local-if133) (== (id run-pass-temp244) 16)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if131 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp246 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp246) (>> (id ri-uniquify-temp1) 16)) *)

        m3__run_45_pass_45_temp245 := Word.And( m3__run_45_pass_45_temp246 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp245) (& (id run-pass-temp246) 31)) *)

        m3__implement_45_local_45_if130 := ORD( m3__run_45_pass_45_temp245 # 0 );(*m3cws*)
        (* (assign (id implement-local-if130) (!= (id run-pass-temp245) 0)) *)

        IF FALSE THEN
ELSIF ( m3__implement_45_local_45_if130 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp83 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) *)

        m3__run_45_pass_45_temp32 := Word.And( m3__run_45_pass_45_temp83 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) *)

        m3__run_45_pass_45_temp84 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) *)

        m3__run_45_pass_45_temp31 := Word.And( m3__run_45_pass_45_temp84 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) *)

        frame.m3__reg[m3__run_45_pass_45_temp31] := frame.m3__cp0[m3__run_45_pass_45_temp32];(*m3cws*)
        (* (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32)))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if130) (sequence (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32))))) (else skip)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp246) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp245) (& (id run-pass-temp246) 31)) (assign (id implement-local-if130) (!= (id run-pass-temp245) 0)) (local-if ((id implement-local-if130) (sequence (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32))))) (else skip))) *)

ELSIF ( m3__implement_45_local_45_if132 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp85 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 16 ) );(*m3cws*)
        (* (assign (id run-pass-temp85) (>> (id ri-uniquify-temp1) 16)) *)

        m3__run_45_pass_45_temp34 := Word.And( m3__run_45_pass_45_temp85 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp34) (& (id run-pass-temp85) 31)) *)

        m3__run_45_pass_45_temp86 := Word.Shift( m3__ri_45_uniquify_45_temp1 , -( 11 ) );(*m3cws*)
        (* (assign (id run-pass-temp86) (>> (id ri-uniquify-temp1) 11)) *)

        m3__run_45_pass_45_temp33 := Word.And( m3__run_45_pass_45_temp86 , 31 );(*m3cws*)
        (* (assign (id run-pass-temp33) (& (id run-pass-temp86) 31)) *)

        frame.m3__cp0[m3__run_45_pass_45_temp33] := frame.m3__reg[m3__run_45_pass_45_temp34];(*m3cws*)
        (* (assign (array-access (id cp0) (id run-pass-temp33)) (array-access (id reg) (id run-pass-temp34))) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp85) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp34) (& (id run-pass-temp85) 31)) (assign (id run-pass-temp86) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp33) (& (id run-pass-temp86) 31)) (assign (array-access (id cp0) (id run-pass-temp33)) (array-access (id reg) (id run-pass-temp34)))) *)

ELSIF ( m3__implement_45_local_45_if133 # 0 ) THEN
        BEGIN
        m3__run_45_pass_45_temp87 := frame.m3__cp0[16_C];(*m3cws*)
        (* (assign (id run-pass-temp87) (array-access (id cp0) 12)) *)

        frame.m3__cp0[16_C] := Word.And( m3__run_45_pass_45_temp87 , 4294967293 );(*m3cws*)
        (* (assign (array-access (id cp0) 12) (& (id run-pass-temp87) 4294967293)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp87) (array-access (id cp0) 12)) (assign (array-access (id cp0) 12) (& (id run-pass-temp87) 4294967293))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if131) (sequence (assign (id run-pass-temp246) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp245) (& (id run-pass-temp246) 31)) (assign (id implement-local-if130) (!= (id run-pass-temp245) 0)) (local-if ((id implement-local-if130) (sequence (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32))))) (else skip)))) ((id implement-local-if132) (sequence (assign (id run-pass-temp85) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp34) (& (id run-pass-temp85) 31)) (assign (id run-pass-temp86) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp33) (& (id run-pass-temp86) 31)) (assign (array-access (id cp0) (id run-pass-temp33)) (array-access (id reg) (id run-pass-temp34))))) ((id implement-local-if133) (sequence (assign (id run-pass-temp87) (array-access (id cp0) 12)) (assign (array-access (id cp0) 12) (& (id run-pass-temp87) 4294967293)))) (else skip)) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id ri-uniquify-temp1) (id instr)) (assign (id run-pass-temp241) (>> (id ri-uniquify-temp1) 21)) (assign (id run-pass-temp240) (& (id run-pass-temp241) 31)) (assign (id implement-local-if131) (== (id run-pass-temp240) 0)) (assign (id run-pass-temp243) (>> (id ri-uniquify-temp1) 21)) (assign (id run-pass-temp242) (& (id run-pass-temp243) 31)) (assign (id implement-local-if132) (== (id run-pass-temp242) 4)) (assign (id run-pass-temp244) (& (id ri-uniquify-temp1) 63)) (assign (id implement-local-if133) (== (id run-pass-temp244) 16)) (local-if ((id implement-local-if131) (sequence (assign (id run-pass-temp246) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp245) (& (id run-pass-temp246) 31)) (assign (id implement-local-if130) (!= (id run-pass-temp245) 0)) (local-if ((id implement-local-if130) (sequence (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32))))) (else skip)))) ((id implement-local-if132) (sequence (assign (id run-pass-temp85) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp34) (& (id run-pass-temp85) 31)) (assign (id run-pass-temp86) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp33) (& (id run-pass-temp86) 31)) (assign (array-access (id cp0) (id run-pass-temp33)) (array-access (id reg) (id run-pass-temp34))))) ((id implement-local-if133) (sequence (assign (id run-pass-temp87) (array-access (id cp0) 12)) (assign (array-access (id cp0) 12) (& (id run-pass-temp87) 4294967293)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSE
        BEGIN
        frame.m3__exc_95_code := 10;(*m3cws*)
        (* (assign (id exc_code) 10) *)

        frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
        (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

ELSE
        BEGIN (*skip*) END;(*m3cws*)
        (* skip *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id exc_code) 10) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

END;(*m3cws*)
      (* (local-if ((id implement-local-if134) (sequence (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if135) (sequence (assign (id ar-uniquify-temp2) 0) (assign (id ri-uniquify-temp0) (id instr)) (assign (id run-pass-temp180) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if117) (== (id run-pass-temp180) 8)) (assign (id run-pass-temp181) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if118) (== (id run-pass-temp181) 9)) (assign (id run-pass-temp182) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if119) (== (id run-pass-temp182) 24)) (assign (id run-pass-temp183) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if120) (== (id run-pass-temp183) 25)) (assign (id run-pass-temp184) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if121) (== (id run-pass-temp184) 26)) (assign (id run-pass-temp185) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if122) (== (id run-pass-temp185) 27)) (assign (id run-pass-temp186) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if123) (== (id run-pass-temp186) 16)) (assign (id run-pass-temp187) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if124) (== (id run-pass-temp187) 18)) (assign (id run-pass-temp188) (& (id ri-uniquify-temp0) 63)) (assign (id implement-local-if125) (== (id run-pass-temp188) 12)) (local-if ((id implement-local-if117) (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp36) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp18) (& (id run-pass-temp36) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp18))))) ((id implement-local-if118) (sequence (assign (id branch_pending) 1) (assign (id run-pass-temp37) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp19) (& (id run-pass-temp37) 31)) (assign (id branch_target) (array-access (id reg) (id run-pass-temp19))) (assign (id run-pass-temp190) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp189) (& (id run-pass-temp190) 31)) (assign (id implement-local-if101) (!= (id run-pass-temp189) 0)) (local-if ((id implement-local-if101) (sequence (assign (id run-pass-temp38) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp20) (& (id run-pass-temp38) 31)) (assign (id run-pass-temp39) (+ (id pc) 8)) (assign (array-access (id reg) (id run-pass-temp20)) (& (id run-pass-temp39) 4294967295)))) (else skip)))) ((id implement-local-if119) (sequence (assign (id prod-uniquify-temp16) 0) (assign (id a_neg-uniquify-temp14) 0) (assign (id b_neg-uniquify-temp12) 0) (assign (id a_abs-uniquify-temp10) 0) (assign (id b_abs-uniquify-temp8) 0) (assign (id run-pass-temp191) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp146) (& (id run-pass-temp191) 31)) (assign (id run-pass-temp40) (array-access (id reg) (id run-pass-temp146))) (assign (id a_neg-uniquify-temp14) (>= (id run-pass-temp40) 2147483648)) (assign (id run-pass-temp192) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp147) (& (id run-pass-temp192) 31)) (assign (id run-pass-temp41) (array-access (id reg) (id run-pass-temp147))) (assign (id b_neg-uniquify-temp12) (>= (id run-pass-temp41) 2147483648)) (assign (id implement-local-if102) (id a_neg-uniquify-temp14)) (local-if ((id implement-local-if102) (sequence (assign (id run-pass-temp193) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp148) (& (id run-pass-temp193) 31)) (assign (id run-pass-temp43) (array-access (id reg) (id run-pass-temp148))) (assign (id run-pass-temp42) (- 0 (id run-pass-temp43))) (assign (id a_abs-uniquify-temp10) (& (id run-pass-temp42) 4294967295)) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295)))) (else (sequence (assign (id run-pass-temp44) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp21) (& (id run-pass-temp44) 31)) (assign (id a_abs-uniquify-temp10) (array-access (id reg) (id run-pass-temp21))) (assign (id implement-local-if103) (id b_neg-uniquify-temp12)) (local-if ((id implement-local-if103) (sequence (assign (id run-pass-temp194) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp149) (& (id run-pass-temp194) 31)) (assign (id run-pass-temp46) (array-access (id reg) (id run-pass-temp149))) (assign (id run-pass-temp45) (- 0 (id run-pass-temp46))) (assign (id b_abs-uniquify-temp8) (& (id run-pass-temp45) 4294967295)))) (else (sequence (assign (id run-pass-temp47) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp22) (& (id run-pass-temp47) 31)) (assign (id b_abs-uniquify-temp8) (array-access (id reg) (id run-pass-temp22)))))) (assign (id prod-uniquify-temp16) ( * (id a_abs-uniquify-temp10) (id b_abs-uniquify-temp8))) (assign (id implement-local-if104) (!= (id a_neg-uniquify-temp14) (id b_neg-uniquify-temp12))) (local-if ((id implement-local-if104) (sequence (assign (id run-pass-temp48) (- 18446744073709551616 (id prod-uniquify-temp16))) (assign (id prod-uniquify-temp16) (& (id run-pass-temp48) 18446744073709551615)))) (else skip)) (assign (id lo) (& (id prod-uniquify-temp16) 4294967295)) (assign (id run-pass-temp49) (>> (id prod-uniquify-temp16) 32)) (assign (id hi) (& (id run-pass-temp49) 4294967295))))))) ((id implement-local-if120) (sequence (assign (id prod-uniquify-temp17) 0) (assign (id run-pass-temp195) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp150) (& (id run-pass-temp195) 31)) (assign (id run-pass-temp50) (array-access (id reg) (id run-pass-temp150))) (assign (id run-pass-temp196) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp151) (& (id run-pass-temp196) 31)) (assign (id run-pass-temp51) (array-access (id reg) (id run-pass-temp151))) (assign (id prod-uniquify-temp17) ( * (id run-pass-temp50) (id run-pass-temp51))) (assign (id lo) (& (id prod-uniquify-temp17) 4294967295)) (assign (id run-pass-temp52) (>> (id prod-uniquify-temp17) 32)) (assign (id hi) (& (id run-pass-temp52) 4294967295)))) ((id implement-local-if121) (sequence (assign (id run-pass-temp251) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp249) (& (id run-pass-temp251) 31)) (assign (id run-pass-temp197) (array-access (id reg) (id run-pass-temp249))) (assign (id implement-local-if109) (!= (id run-pass-temp197) 0)) (local-if ((id implement-local-if109) (sequence (assign (id a_neg-uniquify-temp15) 0) (assign (id b_neg-uniquify-temp13) 0) (assign (id a_abs-uniquify-temp11) 0) (assign (id b_abs-uniquify-temp9) 0) (assign (id q) 0) (assign (id r) 0) (assign (id run-pass-temp198) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp152) (& (id run-pass-temp198) 31)) (assign (id run-pass-temp53) (array-access (id reg) (id run-pass-temp152))) (assign (id a_neg-uniquify-temp15) (>= (id run-pass-temp53) 2147483648)) (assign (id run-pass-temp199) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp153) (& (id run-pass-temp199) 31)) (assign (id run-pass-temp54) (array-access (id reg) (id run-pass-temp153))) (assign (id b_neg-uniquify-temp13) (>= (id run-pass-temp54) 2147483648)) (assign (id implement-local-if105) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if105) (sequence (assign (id run-pass-temp200) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp154) (& (id run-pass-temp200) 31)) (assign (id run-pass-temp56) (array-access (id reg) (id run-pass-temp154))) (assign (id run-pass-temp55) (- 0 (id run-pass-temp56))) (assign (id a_abs-uniquify-temp11) (& (id run-pass-temp55) 4294967295)) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r)))))) (else (sequence (assign (id run-pass-temp57) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp23) (& (id run-pass-temp57) 31)) (assign (id a_abs-uniquify-temp11) (array-access (id reg) (id run-pass-temp23))) (assign (id implement-local-if106) (id b_neg-uniquify-temp13)) (local-if ((id implement-local-if106) (sequence (assign (id run-pass-temp201) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp155) (& (id run-pass-temp201) 31)) (assign (id run-pass-temp59) (array-access (id reg) (id run-pass-temp155))) (assign (id run-pass-temp58) (- 0 (id run-pass-temp59))) (assign (id b_abs-uniquify-temp9) (& (id run-pass-temp58) 4294967295)))) (else (sequence (assign (id run-pass-temp60) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp24) (& (id run-pass-temp60) 31)) (assign (id b_abs-uniquify-temp9) (array-access (id reg) (id run-pass-temp24)))))) (assign (id q) (/ (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id r) (% (id a_abs-uniquify-temp11) (id b_abs-uniquify-temp9))) (assign (id implement-local-if107) (!= (id a_neg-uniquify-temp15) (id b_neg-uniquify-temp13))) (local-if ((id implement-local-if107) (sequence (assign (id run-pass-temp61) (- 0 (id q))) (assign (id lo) (& (id run-pass-temp61) 4294967295)))) (else (assign (id lo) (id q)))) (assign (id implement-local-if108) (id a_neg-uniquify-temp15)) (local-if ((id implement-local-if108) (sequence (assign (id run-pass-temp62) (- 0 (id r))) (assign (id hi) (& (id run-pass-temp62) 4294967295)))) (else (assign (id hi) (id r))))))))) (else skip)))) ((id implement-local-if122) (sequence (assign (id run-pass-temp252) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp250) (& (id run-pass-temp252) 31)) (assign (id run-pass-temp202) (array-access (id reg) (id run-pass-temp250))) (assign (id implement-local-if110) (!= (id run-pass-temp202) 0)) (local-if ((id implement-local-if110) (sequence (assign (id run-pass-temp203) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp156) (& (id run-pass-temp203) 31)) (assign (id run-pass-temp63) (array-access (id reg) (id run-pass-temp156))) (assign (id run-pass-temp204) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp157) (& (id run-pass-temp204) 31)) (assign (id run-pass-temp64) (array-access (id reg) (id run-pass-temp157))) (assign (id lo) (/ (id run-pass-temp63) (id run-pass-temp64))) (assign (id run-pass-temp205) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp158) (& (id run-pass-temp205) 31)) (assign (id run-pass-temp65) (array-access (id reg) (id run-pass-temp158))) (assign (id run-pass-temp206) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp159) (& (id run-pass-temp206) 31)) (assign (id run-pass-temp66) (array-access (id reg) (id run-pass-temp159))) (assign (id hi) (% (id run-pass-temp65) (id run-pass-temp66))))) (else skip)))) ((id implement-local-if123) (sequence (assign (id run-pass-temp208) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp207) (& (id run-pass-temp208) 31)) (assign (id implement-local-if111) (!= (id run-pass-temp207) 0)) (local-if ((id implement-local-if111) (sequence (assign (id run-pass-temp67) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp25) (& (id run-pass-temp67) 31)) (assign (array-access (id reg) (id run-pass-temp25)) (id hi)))) (else skip)))) ((id implement-local-if124) (sequence (assign (id run-pass-temp210) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp209) (& (id run-pass-temp210) 31)) (assign (id implement-local-if112) (!= (id run-pass-temp209) 0)) (local-if ((id implement-local-if112) (sequence (assign (id run-pass-temp68) (>> (id ri-uniquify-temp0) 11)) (assign (id run-pass-temp26) (& (id run-pass-temp68) 31)) (assign (array-access (id reg) (id run-pass-temp26)) (id lo)))) (else skip)))) ((id implement-local-if125) (sequence (assign (id run-pass-temp211) (array-access (id reg) 2)) (assign (id implement-local-if113) (== (id run-pass-temp211) 1)) (assign (id run-pass-temp212) (array-access (id reg) 2)) (assign (id implement-local-if114) (== (id run-pass-temp212) 11)) (assign (id run-pass-temp213) (array-access (id reg) 2)) (assign (id implement-local-if115) (== (id run-pass-temp213) 10)) (local-if ((id implement-local-if113) (sequence (assign (id run-pass-temp90) (array-access (id reg) 4)) (goto L262))) ((id implement-local-if114) (sequence (assign (id run-pass-temp91) (array-access (id reg) 4)) (goto L264))) ((id implement-local-if115) (sequence (assign (id run-pass-temp92) (array-access (id reg) 4)) (goto L266))) (else skip)))) (else (sequence (assign (id run-pass-temp214) (>> (id ri-uniquify-temp0) 16)) (assign (id run-pass-temp160) (& (id run-pass-temp214) 31)) (assign (id run-pass-temp70) (array-access (id reg) (id run-pass-temp160))) (assign (id run-pass-temp215) (>> (id ri-uniquify-temp0) 21)) (assign (id run-pass-temp161) (& (id run-pass-temp215) 31)) (assign (id run-pass-temp69) (array-access (id reg) (id run-pass-temp161))) (assign (id ar-uniquify-temp2) (proc-call exec_rtype (id ri-uniquify-temp0) (id run-pass-temp69) (id run-pass-temp70))) (assign (id exc_code) (& (id ar-uniquify-temp2) 7)) (assign (id run-pass-temp220) (>> (id ar-uniquify-temp2) 3)) (assign (id run-pass-temp218) (& (id run-pass-temp220) 1)) (assign (id run-pass-temp222) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp221) (& (id run-pass-temp222) 31)) (assign (id run-pass-temp219) (!= (id run-pass-temp221) 0)) (assign (id run-pass-temp216) (& (id run-pass-temp218) (id run-pass-temp219))) (assign (id run-pass-temp217) (== (id exc_code) 0)) (assign (id implement-local-if116) (& (id run-pass-temp216) (id run-pass-temp217))) (local-if ((id implement-local-if116) (sequence (assign (id run-pass-temp71) (>> (id ar-uniquify-temp2) 4)) (assign (id run-pass-temp27) (& (id run-pass-temp71) 31)) (assign (id run-pass-temp72) (>> (id ar-uniquify-temp2) 9)) (assign (array-access (id reg) (id run-pass-temp27)) (& (id run-pass-temp72) 4294967295)))) (else skip))))) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if136) (sequence (assign (id ii-uniquify-temp4) (id instr)) (assign (id run-pass-temp223) (>> (id ii-uniquify-temp4) 16)) (assign (id run-pass-temp162) (& (id run-pass-temp223) 31)) (assign (id run-pass-temp74) (array-access (id reg) (id run-pass-temp162))) (assign (id run-pass-temp224) (>> (id ii-uniquify-temp4) 21)) (assign (id run-pass-temp163) (& (id run-pass-temp224) 31)) (assign (id run-pass-temp73) (array-access (id reg) (id run-pass-temp163))) (assign (id br) (proc-call exec_branch (id ii-uniquify-temp4) (id run-pass-temp73) (id run-pass-temp74) (id pc))) (assign (id run-pass-temp225) (>> (id br) 32)) (assign (id implement-local-if126) (& (id run-pass-temp225) 1)) (local-if ((id implement-local-if126) (sequence (assign (id branch_pending) 1) (assign (id branch_target) (& (id br) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if137) (sequence (assign (id ji) (id instr)) (assign (id jr) (proc-call exec_jump (id ji) (id pc))) (assign (id branch_pending) 1) (assign (id run-pass-temp75) (>> (id jr) 38)) (assign (id branch_target) (& (id run-pass-temp75) 4294967295)) (assign (id run-pass-temp226) (& (id jr) 1)) (assign (id run-pass-temp229) (>> (id jr) 1)) (assign (id run-pass-temp228) (& (id run-pass-temp229) 31)) (assign (id run-pass-temp227) (!= (id run-pass-temp228) 0)) (assign (id implement-local-if127) (& (id run-pass-temp226) (id run-pass-temp227))) (local-if ((id implement-local-if127) (sequence (assign (id run-pass-temp76) (>> (id jr) 1)) (assign (id run-pass-temp28) (& (id run-pass-temp76) 31)) (assign (id run-pass-temp77) (>> (id jr) 6)) (assign (array-access (id reg) (id run-pass-temp28)) (& (id run-pass-temp77) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if138) (sequence (assign (id ii-uniquify-temp5) (id instr)) (assign (id run-pass-temp230) (>> (id ii-uniquify-temp5) 21)) (assign (id run-pass-temp164) (& (id run-pass-temp230) 31)) (assign (id run-pass-temp78) (array-access (id reg) (id run-pass-temp164))) (assign (id lr) (proc-call exec_load (id ii-uniquify-temp5) (id run-pass-temp78) (id mem))) (assign (id run-pass-temp231) (& (id lr) 31)) (assign (id implement-local-if128) (!= (id run-pass-temp231) 0)) (local-if ((id implement-local-if128) (sequence (assign (id run-pass-temp29) (& (id lr) 31)) (assign (id run-pass-temp79) (>> (id lr) 5)) (assign (array-access (id reg) (id run-pass-temp29)) (& (id run-pass-temp79) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if139) (sequence (assign (id ii-uniquify-temp6) (id instr)) (assign (id run-pass-temp232) (>> (id ii-uniquify-temp6) 16)) (assign (id run-pass-temp165) (& (id run-pass-temp232) 31)) (assign (id run-pass-temp95) (array-access (id reg) (id run-pass-temp165))) (assign (id run-pass-temp233) (>> (id ii-uniquify-temp6) 21)) (assign (id run-pass-temp166) (& (id run-pass-temp233) 31)) (assign (id run-pass-temp94) (array-access (id reg) (id run-pass-temp166))) (eval (proc-call exec_store (id ii-uniquify-temp6) (id run-pass-temp94) (id run-pass-temp95) (id mem))) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if140) (sequence (assign (id ii-uniquify-temp7) (id instr)) (assign (id run-pass-temp234) (>> (id ii-uniquify-temp7) 21)) (assign (id run-pass-temp167) (& (id run-pass-temp234) 31)) (assign (id run-pass-temp80) (array-access (id reg) (id run-pass-temp167))) (assign (id ar-uniquify-temp3) (proc-call exec_itype (id ii-uniquify-temp7) (id run-pass-temp80))) (assign (id run-pass-temp237) (>> (id ar-uniquify-temp3) 3)) (assign (id run-pass-temp235) (& (id run-pass-temp237) 1)) (assign (id run-pass-temp239) (>> (id ar-uniquify-temp3) 4)) (assign (id run-pass-temp238) (& (id run-pass-temp239) 31)) (assign (id run-pass-temp236) (!= (id run-pass-temp238) 0)) (assign (id implement-local-if129) (& (id run-pass-temp235) (id run-pass-temp236))) (local-if ((id implement-local-if129) (sequence (assign (id run-pass-temp81) (>> (id ar-uniquify-temp3) 4)) (assign (id run-pass-temp30) (& (id run-pass-temp81) 31)) (assign (id run-pass-temp82) (>> (id ar-uniquify-temp3) 9)) (assign (array-access (id reg) (id run-pass-temp30)) (& (id run-pass-temp82) 4294967295)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) ((id implement-local-if141) (sequence (assign (id ri-uniquify-temp1) (id instr)) (assign (id run-pass-temp241) (>> (id ri-uniquify-temp1) 21)) (assign (id run-pass-temp240) (& (id run-pass-temp241) 31)) (assign (id implement-local-if131) (== (id run-pass-temp240) 0)) (assign (id run-pass-temp243) (>> (id ri-uniquify-temp1) 21)) (assign (id run-pass-temp242) (& (id run-pass-temp243) 31)) (assign (id implement-local-if132) (== (id run-pass-temp242) 4)) (assign (id run-pass-temp244) (& (id ri-uniquify-temp1) 63)) (assign (id implement-local-if133) (== (id run-pass-temp244) 16)) (local-if ((id implement-local-if131) (sequence (assign (id run-pass-temp246) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp245) (& (id run-pass-temp246) 31)) (assign (id implement-local-if130) (!= (id run-pass-temp245) 0)) (local-if ((id implement-local-if130) (sequence (assign (id run-pass-temp83) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp32) (& (id run-pass-temp83) 31)) (assign (id run-pass-temp84) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp31) (& (id run-pass-temp84) 31)) (assign (array-access (id reg) (id run-pass-temp31)) (array-access (id cp0) (id run-pass-temp32))))) (else skip)))) ((id implement-local-if132) (sequence (assign (id run-pass-temp85) (>> (id ri-uniquify-temp1) 16)) (assign (id run-pass-temp34) (& (id run-pass-temp85) 31)) (assign (id run-pass-temp86) (>> (id ri-uniquify-temp1) 11)) (assign (id run-pass-temp33) (& (id run-pass-temp86) 31)) (assign (array-access (id cp0) (id run-pass-temp33)) (array-access (id reg) (id run-pass-temp34))))) ((id implement-local-if133) (sequence (assign (id run-pass-temp87) (array-access (id cp0) 12)) (assign (array-access (id cp0) 12) (& (id run-pass-temp87) 4294967293)))) (else skip)) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) (else (sequence (assign (id exc_code) 10) (assign (id implement-local-if142) (!= (id exc_code) 0)) (local-if ((id implement-local-if142) (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target)))) (else skip)) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)))) *)

      Scheduler.Release (cl.frame.m3__END_Cl); RETURN TRUE;(*m3cws*)
      (* (goto END) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L260;(*m3wb*)

VAR Text_m3__L262 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(82, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(69, CHAR), VAL(78, CHAR), VAL(68, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L262)
    (send (id Result) (id run-pass-temp90))
    (assign (id implement-local-if142) (!= (id exc_code) 0))
    (local-if
        ((id implement-local-if142)
            (sequence
                (eval
                    (proc-call
                        handle_exception
                        (id exc_code)
                        (id pc)
                        (id in_delay_slot)
                        (id cp0)
                        (id branch_pending)
                        (id branch_target)
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        (else
            (sequence
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
    )
    (goto END)
)

 *)

PROCEDURE Block_m3__L262(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L262" , frame.name))
      END;
      VAR toSend : UInt32Chan.Item; BEGIN
UInt33Ops.ToWordArray(frame.m3__run_45_pass_45_temp90 , toSend);
IF NOT UInt32Chan.Send( frame.m3__Result , toSend , cl ) THEN RETURN FALSE END
END;(*m3cws*)
      (* (send (id Result) (id run-pass-temp90)) *)

      frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
      (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

      IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        BEGIN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSE
        BEGIN
        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

END;(*m3cws*)
      (* (local-if ((id implement-local-if142) (sequence (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) (else (sequence (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)))) *)

      Scheduler.Release (cl.frame.m3__END_Cl); RETURN TRUE;(*m3cws*)
      (* (goto END) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L262;(*m3wb*)

VAR Text_m3__L264 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(82, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(49, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(69, CHAR), VAL(78, CHAR), VAL(68, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L264)
    (send (id Result) (id run-pass-temp91))
    (assign (id implement-local-if142) (!= (id exc_code) 0))
    (local-if
        ((id implement-local-if142)
            (sequence
                (eval
                    (proc-call
                        handle_exception
                        (id exc_code)
                        (id pc)
                        (id in_delay_slot)
                        (id cp0)
                        (id branch_pending)
                        (id branch_target)
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        (else
            (sequence
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
    )
    (goto END)
)

 *)

PROCEDURE Block_m3__L264(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L264" , frame.name))
      END;
      VAR toSend : UInt32Chan.Item; BEGIN
UInt33Ops.ToWordArray(frame.m3__run_45_pass_45_temp91 , toSend);
IF NOT UInt32Chan.Send( frame.m3__Result , toSend , cl ) THEN RETURN FALSE END
END;(*m3cws*)
      (* (send (id Result) (id run-pass-temp91)) *)

      frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
      (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

      IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        BEGIN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSE
        BEGIN
        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

END;(*m3cws*)
      (* (local-if ((id implement-local-if142) (sequence (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) (else (sequence (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)))) *)

      Scheduler.Release (cl.frame.m3__END_Cl); RETURN TRUE;(*m3cws*)
      (* (goto END) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L264;(*m3wb*)

VAR Text_m3__L268 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(82, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(51, CHAR), VAL(55, CHAR), VAL(51, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(50, CHAR), VAL(56, CHAR), VAL(53, CHAR), VAL(53, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(33, CHAR), VAL(61, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(118, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(112, CHAR), VAL(114, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(45, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(104, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(95, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(112, CHAR), VAL(116, CHAR), VAL(105, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(101, CHAR), VAL(120, CHAR), VAL(99, CHAR), VAL(95, CHAR), VAL(99, CHAR), VAL(111, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(99, CHAR), VAL(112, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(112, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(95, CHAR), VAL(100, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(121, CHAR), VAL(95, CHAR), VAL(115, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(105, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(108, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(108, CHAR), VAL(111, CHAR), VAL(99, CHAR), VAL(97, CHAR), VAL(108, CHAR), VAL(45, CHAR), VAL(105, CHAR), VAL(102, CHAR), VAL(49, CHAR), VAL(52, CHAR), VAL(51, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(98, CHAR), VAL(114, CHAR), VAL(97, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(104, CHAR), VAL(95, CHAR), VAL(116, CHAR), VAL(97, CHAR), VAL(114, CHAR), VAL(103, CHAR), VAL(101, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(43, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(38, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(56, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(52, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(52, CHAR), VAL(57, CHAR), VAL(54, CHAR), VAL(55, CHAR), VAL(50, CHAR), VAL(57, CHAR), VAL(53, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(110, CHAR), VAL(105, CHAR), VAL(110, CHAR), VAL(103, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(105, CHAR), VAL(103, CHAR), VAL(110, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(45, CHAR), VAL(110, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(110, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(111, CHAR), VAL(118, CHAR), VAL(101, CHAR), VAL(45, CHAR), VAL(100, CHAR), VAL(111, CHAR), VAL(57, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(57, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(69, CHAR), VAL(78, CHAR), VAL(68, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L268)
    (send (id Result) 3735928559)
    (assign (id running) 0)
    (assign (id implement-local-if142) (!= (id exc_code) 0))
    (local-if
        ((id implement-local-if142)
            (sequence
                (eval
                    (proc-call
                        handle_exception
                        (id exc_code)
                        (id pc)
                        (id in_delay_slot)
                        (id cp0)
                        (id branch_pending)
                        (id branch_target)
                    )
                )
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
        (else
            (sequence
                (assign (id implement-local-if143) (id in_delay_slot))
                (local-if
                    ((id implement-local-if143)
                        (assign (id pc) (id branch_target))
                    )
                    (else
                        (sequence
                            (assign (id run-pass-temp89) (+ (id pc) 4))
                            (assign (id pc) (& (id run-pass-temp89) 4294967295))
                        )
                    )
                )
                (assign (id remove-do99) (id running))
                (assign (id do-not-done-remove-do98) (id remove-do99))
                (goto L269)
            )
        )
    )
    (goto END)
)

 *)

PROCEDURE Block_m3__L268(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L268" , frame.name))
      END;
      IF NOT UInt32Chan.SendNative( frame.m3__Result, 16_DEADBEEF , cl) THEN RETURN FALSE END;(*m3cws*)
      (* (send (id Result) 3735928559) *)

      frame.m3__running := 0;(*m3cws*)
      (* (assign (id running) 0) *)

      frame.m3__implement_45_local_45_if142 := ORD( frame.m3__exc_95_code # 0 );(*m3cws*)
      (* (assign (id implement-local-if142) (!= (id exc_code) 0)) *)

      IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if142 # 0 ) THEN
        BEGIN
        m3__handle_95_exception(frame.m3__exc_95_code, frame.m3__pc, frame.m3__in_95_delay_95_slot, frame.m3__cp0, frame.m3__branch_95_pending, frame.m3__branch_95_target);(*m3cws*)
        (* (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) *)

        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

ELSE
        BEGIN
        frame.m3__implement_45_local_45_if143 := frame.m3__in_95_delay_95_slot;(*m3cws*)
        (* (assign (id implement-local-if143) (id in_delay_slot)) *)

        IF FALSE THEN
ELSIF ( frame.m3__implement_45_local_45_if143 # 0 ) THEN
        frame.m3__pc := frame.m3__branch_95_target;(*m3cws*)
        (* (assign (id pc) (id branch_target)) *)

ELSE
        BEGIN
        frame.m3__run_45_pass_45_temp89 := ( frame.m3__pc + 4 );(*m3cws*)
        (* (assign (id run-pass-temp89) (+ (id pc) 4)) *)

        frame.m3__pc := (Word.And(Word.And( frame.m3__run_45_pass_45_temp89 , 4294967295 ) , UInt33.Mask)) ;(*m3cws*)
        (* (assign (id pc) (& (id run-pass-temp89) 4294967295)) *)

END
;(*m3cws*)
        (* (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))) *)

END;(*m3cws*)
        (* (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) *)

        frame.m3__remove_45_do99 := frame.m3__running;(*m3cws*)
        (* (assign (id remove-do99) (id running)) *)

        frame.m3__do_45_not_45_done_45_remove_45_do98 := (Word.And(frame.m3__remove_45_do99 , UInt1.Mask)) ;(*m3cws*)
        (* (assign (id do-not-done-remove-do98) (id remove-do99)) *)

        Scheduler.Release (cl.frame.m3__L269_Cl); RETURN TRUE;(*m3cws*)
        (* (goto L269) *)

END
;(*m3cws*)
        (* (sequence (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)) *)

END;(*m3cws*)
      (* (local-if ((id implement-local-if142) (sequence (eval (proc-call handle_exception (id exc_code) (id pc) (id in_delay_slot) (id cp0) (id branch_pending) (id branch_target))) (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269))) (else (sequence (assign (id implement-local-if143) (id in_delay_slot)) (local-if ((id implement-local-if143) (assign (id pc) (id branch_target))) (else (sequence (assign (id run-pass-temp89) (+ (id pc) 4)) (assign (id pc) (& (id run-pass-temp89) 4294967295))))) (assign (id remove-do99) (id running)) (assign (id do-not-done-remove-do98) (id remove-do99)) (goto L269)))) *)

      Scheduler.Release (cl.frame.m3__END_Cl); RETURN TRUE;(*m3cws*)
      (* (goto END) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L268;(*m3wb*)

VAR Text_m3__END := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(69, CHAR), VAL(78, CHAR), VAL(68, CHAR), VAL(41, CHAR) });
(* 
(label END)

 *)

PROCEDURE Block_m3__END(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:END" , frame.name))
      END;
    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__END;(*m3wb*)

VAR Text_m3__L258 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(53, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(111, CHAR), VAL(97, CHAR), VAL(100, CHAR), VAL(65, CHAR), VAL(100, CHAR), VAL(100, CHAR), VAL(114, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(112, CHAR), VAL(99, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(48, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L258)
    (send (id LoadAddr) (id pc))
    (goto L260)
)

 *)

PROCEDURE Block_m3__L258(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L258" , frame.name))
      END;
      VAR toSend : UInt32Chan.Item; BEGIN
UInt33Ops.ToWordArray(frame.m3__pc , toSend);
IF NOT UInt32Chan.Send( frame.m3__LoadAddr , toSend , cl ) THEN RETURN FALSE END
END;(*m3cws*)
      (* (send (id LoadAddr) (id pc)) *)

      Scheduler.Release (cl.frame.m3__L260_Cl); RETURN TRUE;(*m3cws*)
      (* (goto L260) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L258;(*m3wb*)

VAR Text_m3__L266 := Text.FromChars(ARRAY OF CHAR { VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(113, CHAR), VAL(117, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(99, CHAR), VAL(101, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(108, CHAR), VAL(97, CHAR), VAL(98, CHAR), VAL(101, CHAR), VAL(108, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(54, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(115, CHAR), VAL(101, CHAR), VAL(110, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(82, CHAR), VAL(101, CHAR), VAL(115, CHAR), VAL(117, CHAR), VAL(108, CHAR), VAL(116, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(105, CHAR), VAL(100, CHAR), VAL(32, CHAR), VAL(114, CHAR), VAL(117, CHAR), VAL(110, CHAR), VAL(45, CHAR), VAL(112, CHAR), VAL(97, CHAR), VAL(115, CHAR), VAL(115, CHAR), VAL(45, CHAR), VAL(116, CHAR), VAL(101, CHAR), VAL(109, CHAR), VAL(112, CHAR), VAL(57, CHAR), VAL(50, CHAR), VAL(41, CHAR), VAL(41, CHAR), VAL(32, CHAR), VAL(40, CHAR), VAL(103, CHAR), VAL(111, CHAR), VAL(116, CHAR), VAL(111, CHAR), VAL(32, CHAR), VAL(76, CHAR), VAL(50, CHAR), VAL(54, CHAR), VAL(56, CHAR), VAL(41, CHAR), VAL(41, CHAR) });
(* 
(sequence
    (label L266)
    (send (id Result) (id run-pass-temp92))
    (goto L268)
)

 *)

PROCEDURE Block_m3__L266(cl : Closure) : BOOLEAN =
  VAR
  BEGIN
    WITH frame = cl.frame DO
      IF CspDebug.DebugSchedule THEN
         Debug.Out(Fmt.F("start %s:L266" , frame.name))
      END;
      VAR toSend : UInt32Chan.Item; BEGIN
UInt33Ops.ToWordArray(frame.m3__run_45_pass_45_temp92 , toSend);
IF NOT UInt32Chan.Send( frame.m3__Result , toSend , cl ) THEN RETURN FALSE END
END;(*m3cws*)
      (* (send (id Result) (id run-pass-temp92)) *)

      Scheduler.Release (cl.frame.m3__L268_Cl); RETURN TRUE;(*m3cws*)
      (* (goto L268) *)

    END(*WITH*);
    <*NOWARN*>RETURN TRUE(*handle fall-thru*)
  END Block_m3__L266;(*m3wb*)

VAR m3__constant5 := Mpz.InitScan("10000000000000000", 16);
VAR m3__constant4 := Mpz.InitScan("20", 16);
VAR m3__constant7 := Mpz.InitScan("ffffffff", 16);
VAR m3__constant6 := Mpz.InitScan("ffffffffffffffff", 16);
VAR m3__constant1 := Mpz.InitScan("10000000000000000", 16);
VAR m3__constant0 := Mpz.InitScan("0", 16);
VAR m3__constant3 := Mpz.InitScan("ffffffff", 16);
VAR m3__constant2 := Mpz.InitScan("ffffffffffffffff", 16);
VAR m3__constant9 := Mpz.InitScan("0", 16);
VAR m3__constant8 := Mpz.InitScan("20", 16);
VAR m3__constant20 := Mpz.InitScan("ffffffff", 16);
VAR m3__constant19 := Mpz.InitScan("6", 16);
VAR m3__constant18 := Mpz.InitScan("1f", 16);
VAR m3__constant13 := Mpz.InitScan("1", 16);
VAR m3__constant12 := Mpz.InitScan("26", 16);
VAR m3__constant11 := Mpz.InitScan("20", 16);
VAR m3__constant10 := Mpz.InitScan("ffffffff", 16);
VAR m3__constant17 := Mpz.InitScan("1", 16);
VAR m3__constant16 := Mpz.InitScan("0", 16);
VAR m3__constant15 := Mpz.InitScan("1f", 16);
VAR m3__constant14 := Mpz.InitScan("1", 16);

BEGIN END m3__MipsSeq.
