(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Generate synthetic PLY meshes for curvature validation.
   Writes ASCII PLY to stdout. *)

MODULE Main;

IMPORT Params, Process, Stdio, Wr, Fmt, Math, Thread, Text;

<*FATAL Wr.Failure, Thread.Alerted*>

PROCEDURE Put(t: TEXT) =
  BEGIN Wr.PutText(Stdio.stdout, t); END Put;

PROCEDURE PutR(x: LONGREAL) =
  BEGIN Put(Fmt.LongReal(x, prec := 8)); END PutR;

PROCEDURE GenerateSphere(R: LONGREAL; n: CARDINAL) =
  (* Generate a triangulated hemisphere cap (top half) of radius R.
     The cap extends from the pole to latitude 45 degrees.
     This gives a surface where every point has H = 1/R.
     n = number of subdivisions along each angular direction. *)
  VAR
    nLat := n;
    nLon := 4 * n;
    nVerts := nLat * nLon + 1;  (* +1 for pole *)
    nFaces := nLon + (nLat - 1) * nLon * 2; (* fan + strips *)
    latMax := Math.Pi / 4.0d0;  (* 45 degrees from pole *)
    theta, phi : LONGREAL;
    x, y, z, nx, ny, nz : LONGREAL;
  BEGIN
    (* Header *)
    Put("ply\n");
    Put("format ascii 1.0\n");
    Put("comment Synthetic sphere R=" & Fmt.LongReal(R) & "\n");
    Put("element vertex " & Fmt.Int(nVerts) & "\n");
    Put("property float x\n");
    Put("property float y\n");
    Put("property float z\n");
    Put("property float nx\n");
    Put("property float ny\n");
    Put("property float nz\n");
    Put("element face " & Fmt.Int(nFaces) & "\n");
    Put("property list uchar int vertex_indices\n");
    Put("end_header\n");

    (* Vertices: pole first *)
    Put("0 0 " & Fmt.LongReal(R) & " 0 0 1\n");

    (* Rings from near-pole to equator *)
    FOR i := 1 TO nLat DO
      theta := latMax * FLOAT(i, LONGREAL) / FLOAT(nLat, LONGREAL);
      FOR j := 0 TO nLon - 1 DO
        phi := 2.0d0 * Math.Pi * FLOAT(j, LONGREAL) / FLOAT(nLon, LONGREAL);
        x := R * Math.sin(theta) * Math.cos(phi);
        y := R * Math.sin(theta) * Math.sin(phi);
        z := R * Math.cos(theta);
        nx := Math.sin(theta) * Math.cos(phi);
        ny := Math.sin(theta) * Math.sin(phi);
        nz := Math.cos(theta);
        PutR(x); Put(" "); PutR(y); Put(" "); PutR(z); Put(" ");
        PutR(nx); Put(" "); PutR(ny); Put(" "); PutR(nz); Put("\n");
      END;
    END;

    (* Faces: fan from pole *)
    FOR j := 0 TO nLon - 1 DO
      VAR j1 := 1 + j; j2 := 1 + (j + 1) MOD nLon; BEGIN
        Put("3 0 " & Fmt.Int(j1) & " " & Fmt.Int(j2) & "\n");
      END;
    END;

    (* Faces: strips between rings *)
    FOR i := 0 TO nLat - 2 DO
      VAR base1 := 1 + i * nLon; base2 := 1 + (i + 1) * nLon; BEGIN
        FOR j := 0 TO nLon - 1 DO
          VAR
            a := base1 + j;
            b := base1 + (j + 1) MOD nLon;
            c := base2 + j;
            d := base2 + (j + 1) MOD nLon;
          BEGIN
            Put("3 " & Fmt.Int(a) & " " & Fmt.Int(c) & " " & Fmt.Int(b) & "\n");
            Put("3 " & Fmt.Int(b) & " " & Fmt.Int(c) & " " & Fmt.Int(d) & "\n");
          END;
        END;
      END;
    END;
  END GenerateSphere;

PROCEDURE GenerateParaboloid(a: LONGREAL; extent, step: LONGREAL) =
  (* Generate z = a*(x^2 + y^2) over [-extent..extent]^2.
     Mean curvature H = 2a / (1 + 4a^2(x^2+y^2))^(3/2).
     At origin: H = 2a exactly. *)
  VAR
    n := ROUND(2.0d0 * extent / step) + 1;
    nVerts := n * n;
    nFaces := (n-1) * (n-1) * 2;
    x, y, z : LONGREAL;
    dzdx, dzdy, len : LONGREAL;
  BEGIN
    Put("ply\n");
    Put("format ascii 1.0\n");
    Put("comment Synthetic paraboloid a=" & Fmt.LongReal(a) & "\n");
    Put("element vertex " & Fmt.Int(nVerts) & "\n");
    Put("property float x\n");
    Put("property float y\n");
    Put("property float z\n");
    Put("property float nx\n");
    Put("property float ny\n");
    Put("property float nz\n");
    Put("element face " & Fmt.Int(nFaces) & "\n");
    Put("property list uchar int vertex_indices\n");
    Put("end_header\n");

    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        x := -extent + FLOAT(i, LONGREAL) * step;
        y := -extent + FLOAT(j, LONGREAL) * step;
        z := a * (x * x + y * y);
        dzdx := 2.0d0 * a * x;
        dzdy := 2.0d0 * a * y;
        len := Math.sqrt(dzdx * dzdx + dzdy * dzdy + 1.0d0);
        PutR(x); Put(" "); PutR(y); Put(" "); PutR(z); Put(" ");
        PutR(-dzdx/len); Put(" "); PutR(-dzdy/len); Put(" "); PutR(1.0d0/len);
        Put("\n");
      END;
    END;

    FOR i := 0 TO n - 2 DO
      FOR j := 0 TO n - 2 DO
        VAR
          v00 := i * n + j;
          v10 := (i+1) * n + j;
          v01 := i * n + (j+1);
          v11 := (i+1) * n + (j+1);
        BEGIN
          Put("3 " & Fmt.Int(v00) & " " & Fmt.Int(v10) & " " & Fmt.Int(v01) & "\n");
          Put("3 " & Fmt.Int(v01) & " " & Fmt.Int(v10) & " " & Fmt.Int(v11) & "\n");
        END;
      END;
    END;
  END GenerateParaboloid;

PROCEDURE Run() =
  BEGIN
    IF Params.Count < 2 THEN
      Wr.PutText(Stdio.stderr,
        "usage: genply sphere <R> <n>\n" &
        "       genply paraboloid <a> <extent> <step>\n");
      Process.Exit(1);
    END;

    VAR shape := Params.Get(1); BEGIN
      IF Text.Equal(shape, "sphere") AND Params.Count >= 4 THEN
        GenerateSphere(ScanLR(Params.Get(2)), ROUND(ScanLR(Params.Get(3))));
      ELSIF Text.Equal(shape, "paraboloid") AND Params.Count >= 5 THEN
        GenerateParaboloid(ScanLR(Params.Get(2)),
                           ScanLR(Params.Get(3)),
                           ScanLR(Params.Get(4)));
      ELSE
        Wr.PutText(Stdio.stderr, "unknown shape or missing args\n");
        Process.Exit(1);
      END;
    END;
  END Run;

PROCEDURE ScanLR(t: TEXT): LONGREAL =
  VAR
    val := 0.0d0; frac := 0.0d0; fracDiv := 1.0d0;
    sign := 1.0d0; inFrac := FALSE; ch: CHAR;
  BEGIN
    FOR i := 0 TO Text.Length(t) - 1 DO
      ch := Text.GetChar(t, i);
      IF ch = '-' AND i = 0 THEN sign := -1.0d0;
      ELSIF ch = '.' THEN inFrac := TRUE;
      ELSIF ch >= '0' AND ch <= '9' THEN
        IF inFrac THEN
          fracDiv := fracDiv * 10.0d0;
          frac := frac + FLOAT(ORD(ch) - ORD('0'), LONGREAL) / fracDiv;
        ELSE
          val := val * 10.0d0 + FLOAT(ORD(ch) - ORD('0'), LONGREAL);
        END;
      END;
    END;
    RETURN sign * (val + frac);
  END ScanLR;

BEGIN
  Run();
END Main.
