INTERFACE m3__MipsSeq;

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
IMPORT UInt32Chan;
IMPORT NodeUInt1 AS Node1;
CONST Brand    = "m3__MipsSeq";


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
) : Frame ;


PROCEDURE Start(frame : Frame);


TYPE
  Frame <: PubFrame;

  PubFrame = Process.Frame OBJECT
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

  END;


END m3__MipsSeq.
