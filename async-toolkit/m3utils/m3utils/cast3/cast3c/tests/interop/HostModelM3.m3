(* HostModelM3.m3 — M3 foreign process: register-mapped host model.

   Demonstrates the FPI pattern:
   1. Look up ports by Atom.T name from the port table.
   2. Use CastPort.Recv to block-receive a command.
   3. Process the command (here: bitwise complement).
   4. Use CastPort.Send to block-send the response.

   This runs on its own thread; the CHP scheduler handles the
   synchronization.  The process can do arbitrary M3 computation
   including file I/O, network access, etc. *)

MODULE HostModelM3;
IMPORT AtomCastPortTbl, CastPort, CastObject, CastOrdinal, CastM3;
IMPORT Atom, IO, Fmt, Word;

VAR
  CmdAtom  := Atom.FromText("Cmd");
  RespAtom := Atom.FromText("Resp");

PROCEDURE Run (ports : AtomCastPortTbl.T) =
  VAR
    cmdPort, respPort : CastPort.T;
    cmd  : CastObject.T;
    val  : CARDINAL;
    resp : CARDINAL;
    found : BOOLEAN;
  BEGIN
    found := ports.get(CmdAtom, cmdPort);
    <*ASSERT found*>
    found := ports.get(RespAtom, respPort);
    <*ASSERT found*>

    LOOP
      (* Block-receive a 32-bit command *)
      cmd := CastPort.Recv(cmdPort);
      val := CastM3.ToCardinal(NARROW(cmd, CastOrdinal.T));

      IO.Put("HostModel: received command 0x"
             & Fmt.Unsigned(val, 16) & "\n");

      (* Process: return bitwise complement *)
      resp := Word.Not(val);

      IO.Put("HostModel: sending response 0x"
             & Fmt.Unsigned(resp, 16) & "\n");

      (* Block-send the response *)
      CastPort.Send(respPort, CastM3.FromCardinal(resp));
    END;
  END Run;

BEGIN
END HostModelM3.
