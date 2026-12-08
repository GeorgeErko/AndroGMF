unit DXFRegion;

interface

type
 TDXFRegionPoint = record
  X, Y, Z: Double;
 end;

 TDXFRegionContours = TArray<TArray<TDXFRegionPoint>>;

function ReadDXFRegionSAT(const Model: String; out Contours: TDXFRegionContours): Boolean;

implementation

uses System.SysUtils, System.Math, System.Classes, System.Generics.Collections;

const
 ASMVersion20800 = 20800;
 ASMVersion21500 = 21500;

type
 TSatRecord = record
  Fields: TArray<String>;
  DataStart: Integer;
  function Name: String;
  function Field(Index: Integer): String;
  function Ref(Index: Integer): Integer;
  function Number(Index: Integer; out Value: Double): Boolean;
  function ReadPoint(Index: Integer; out Value: TDXFRegionPoint): Boolean;
 end;

function TSatRecord.Name: String;
begin
 Result := Fields[0];
end;

function TSatRecord.Field(Index: Integer): String;
begin
 Inc(Index, DataStart);
 if (Index < 0) or (Index >= Length(Fields)) then exit('');
 Result := Fields[Index];
end;

function TSatRecord.Ref(Index: Integer): Integer;
var
 S: String;
begin
 S := Field(Index);
 if not S.StartsWith('$') then exit(-1);
 Result := StrToIntDef(Copy(S, 2, MaxInt), -1);
end;

function TSatRecord.Number(Index: Integer; out Value: Double): Boolean;
begin
 Result := TryStrToFloat(Field(Index), Value, TFormatSettings.Invariant);
 if Result then Result := not IsNan(Value) and not IsInfinite(Value);
end;

function TSatRecord.ReadPoint(Index: Integer; out Value: TDXFRegionPoint): Boolean;
begin
 Result := Number(Index, Value.X) and Number(Index + 1, Value.Y) and Number(Index + 2, Value.Z);
end;

function DecodeSAT(const Encoded: String): String;
var
 Builder: TStringBuilder;
 I: Integer;
 C: Char;
begin
 Builder := TStringBuilder.Create(Length(Encoded));
 try
  I := 1;
  while I <= Length(Encoded) do begin
   C := Encoded[I];
   case C of
    #9, #10, #13, ' ': Builder.Append(C);
    '@': Builder.Append('_');
    '_': Builder.Append('@');
    'A'..'^': begin
     Builder.Append(Char(Ord('^') + Ord('A') - Ord(C)));
     if (C = '^') and (I < Length(Encoded)) and (Encoded[I + 1] = ' ') then Inc(I);
    end;
   else
    Builder.Append(Char(Ord(C) xor $5F));
   end;
   Inc(I);
  end;
  Result := Builder.ToString;
 finally
  Builder.Free;
 end;
end;

function SamePoint(const A, B: TDXFRegionPoint): Boolean;
begin
 Result := (Abs(A.X - B.X) <= 1E-7) and (Abs(A.Y - B.Y) <= 1E-7) and (Abs(A.Z - B.Z) <= 1E-7);
end;

function Reversed(const Sense: String): Boolean;
begin
 Result := (Sense = 'reversed') or (Sense = '1');
end;

function ReadDXFRegionSAT(const Model: String; out Contours: TDXFRegionContours): Boolean;
var
 Lines: TStringList;
 Data: TStringBuilder;
 Records: TList<TSatRecord>;
 Rings: TList<TArray<TDXFRegionPoint>>;
 Words: TArray<String>;
 Line, Raw: String;
 R: TSatRecord;
 I, J, Version, Extra, Face, Surface: Integer;
 Normal: TDXFRegionPoint;
 //
 function ReadVersion: Integer;
 var
  Header: TArray<String>;
 begin
  if Lines.Count < 4 then exit(0);
  Line := Trim(Lines[0]);
  Header := Line.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
  if Length(Header) < 4 then exit(0);
  Result := StrToIntDef(Header[0], 0);
 end;
 //
 function HasRecord(Index: Integer; const Name: String): Boolean;
 begin
  Result := (Index >= 0) and (Index < Records.Count) and (Records[Index].Name = Name);
 end;
 //
 function Vertex(Index: Integer; out Value: TDXFRegionPoint): Boolean;
 var
  P: Integer;
 begin
  if not HasRecord(Index, 'vertex') then exit(False);
  P := Records[Index].Ref(1);
  if (Version = ASMVersion21500) and not HasRecord(P, 'point') then P := Records[Index].Ref(2);
  Result := HasRecord(P, 'point') and Records[P].ReadPoint(0, Value);
 end;
 //
 function AddEdge(Coedge: Integer; Path: TList<TDXFRegionPoint>): Boolean;
 var
  Edge, Curve, EndIndex, CurveField, K, Steps: Integer;
  A, B, C, N, Major, V: TDXFRegionPoint;
  Ratio, Radius, StartAngle, Sweep, Angle: Double;
  Backward, Clockwise: Boolean;
 begin
  Result := False;
  Edge := Records[Coedge].Ref(3);
  if not HasRecord(Edge, 'edge') then exit;
  EndIndex := 1;
  if Version >= 500 then EndIndex := 2;
  if not Vertex(Records[Edge].Ref(0), A) or not Vertex(Records[Edge].Ref(EndIndex), B) then exit;
  if Abs(A.Z - B.Z) > 1E-7 then exit;
  CurveField := 3;
  if Version >= 500 then CurveField := 5;
  Curve := Records[Edge].Ref(CurveField);
  Backward := Reversed(Records[Coedge].Field(4));
  if Backward then begin
   V := A;
   A := B;
   B := V;
  end;
  if Path.Count = 0 then Path.Add(A) else if not SamePoint(A, Path.Last) then exit;
  if HasRecord(Curve, 'ellipse-curve') then begin
   if not Records[Curve].ReadPoint(0, C) or not Records[Curve].ReadPoint(3, N) or not Records[Curve].ReadPoint(6, Major) or not Records[Curve].Number(9, Ratio) then exit;
   if (Abs(N.X) > 1E-9) or (Abs(N.Y) > 1E-9) or (Abs(N.Z) < 1E-9) or (Abs(Major.Z) > 1E-9) or (Abs(Ratio - 1) > 1E-9) then exit;
   Radius := Hypot(Major.X, Major.Y);
   if Radius <= 0 then exit;
   if (Abs(Hypot(A.X - C.X, A.Y - C.Y) - Radius) > 1E-7 * Max(1, Radius)) or (Abs(Hypot(B.X - C.X, B.Y - C.Y) - Radius) > 1E-7 * Max(1, Radius)) then exit;
   Clockwise := (N.Z < 0) xor Reversed(Records[Edge].Field(CurveField + 1)) xor Backward;
   StartAngle := ArcTan2(A.Y - C.Y, A.X - C.X);
   Sweep := ArcTan2(B.Y - C.Y, B.X - C.X) - StartAngle;
   if Clockwise then begin
    if Sweep >= 0 then Sweep := Sweep - 2 * Pi;
   end else if Sweep <= 0 then Sweep := Sweep + 2 * Pi;
   Steps := Max(2, Ceil(Abs(Sweep) / (Pi / 36)));
   for K := 1 to Steps - 1 do begin
    Angle := StartAngle + Sweep * K / Steps;
    V.X := C.X + Radius * Cos(Angle);
    V.Y := C.Y + Radius * Sin(Angle);
    V.Z := A.Z;
    Path.Add(V);
   end;
  end else if not HasRecord(Curve, 'straight-curve') then exit;
  Path.Add(B);
  Result := True;
 end;
 //
 function ApplyBodyTransform(FaceIndex: Integer; Path: TList<TDXFRegionPoint>): Boolean;
 var
  I, Shell, Lump, Body, Transform: Integer;
  RowX, RowY, RowZ, Origin, P, V: TDXFRegionPoint;
 begin
  Result := False;
  Shell := Records[FaceIndex].Ref(2);
  if not HasRecord(Shell, 'shell') then exit;
  Lump := Records[Shell].Ref(4);
  if not HasRecord(Lump, 'lump') then exit;
  Body := Records[Lump].Ref(2);
  if not HasRecord(Body, 'body') then exit;
  Transform := Records[Body].Ref(2);
  if Transform < 0 then exit(True);
  if not HasRecord(Transform, 'transform') then exit;
  if not Records[Transform].ReadPoint(0, RowX) or not Records[Transform].ReadPoint(3, RowY) or not Records[Transform].ReadPoint(6, RowZ) or not Records[Transform].ReadPoint(9, Origin) then exit;
  if (Abs(RowX.Z) > 1E-9) or (Abs(RowY.Z) > 1E-9) or (Abs(RowX.X * RowY.Y - RowX.Y * RowY.X) < 1E-12) then exit;
  for I := 0 to Path.Count - 1 do begin
   P := Path[I];
   V.X := P.X * RowX.X + P.Y * RowY.X + P.Z * RowZ.X + Origin.X;
   V.Y := P.X * RowX.Y + P.Y * RowY.Y + P.Z * RowZ.Y + Origin.Y;
   V.Z := P.Z * RowZ.Z + Origin.Z;
   Path[I] := V;
  end;
  Result := True;
 end;
 //
 function ReadLoop(Index, FaceIndex: Integer): Boolean;
 var
  Path: TList<TDXFRegionPoint>;
  First, Current, Steps: Integer;
 begin
  Result := False;
  First := Records[Index].Ref(1);
  Current := First;
  Steps := 0;
  Path := TList<TDXFRegionPoint>.Create;
  try
   repeat
    if not HasRecord(Current, 'coedge') or (Steps >= Records.Count) or not AddEdge(Current, Path) then exit;
    Current := Records[Current].Ref(0);
    Inc(Steps);
   until Current = First;
   if (Path.Count < 4) or not SamePoint(Path.First, Path.Last) then exit;
   Path[Path.Count - 1] := Path.First;
   if not ApplyBodyTransform(FaceIndex, Path) then exit;
   Rings.Add(Path.ToArray);
   Result := True;
  finally
   Path.Free;
  end;
 end;
begin
 Result := False;
 Contours := nil;
 if Model = '' then exit;
 Lines := TStringList.Create;
 Data := TStringBuilder.Create;
 Records := TList<TSatRecord>.Create;
 Rings := TList<TArray<TDXFRegionPoint>>.Create;
 try
  Lines.Text := Model;
  Version := ReadVersion;
  if Version = 0 then begin
   Lines.Text := DecodeSAT(Model);
   Version := ReadVersion;
  end;
  if ((Version < 400) or (Version > 700)) and (Version <> ASMVersion20800) and (Version <> ASMVersion21500) then exit;
  Extra := 0;
  if Version >= 700 then Extra := 2;
  for I := 3 to Lines.Count - 1 do begin
   Line := Trim(Lines[I]);
   if Line.StartsWith('End-of-ACIS-data') or Line.StartsWith('Begin-of-ACIS-History-data') then break;
   Data.Append(Line).Append(' ');
  end;
  Line := Data.ToString;
  for Raw in Line.Split(['#'], TStringSplitOptions.ExcludeEmpty) do begin
   Words := Raw.Trim.Split([' ', #9, #10, #13], TStringSplitOptions.ExcludeEmpty);
   if Length(Words) = 0 then continue;
   if Words[0].StartsWith('-') then begin
    if not TryStrToInt(Words[0], J) or (-J <> Records.Count) then exit;
    Words := Copy(Words, 1, Length(Words) - 1);
   end;
   if Length(Words) < 2 then exit;
   R.Fields := Words;
   R.DataStart := 2 + Extra;
   if (Version >= 700) and (R.Name = 'transform') then Dec(R.DataStart);
   Records.Add(R);
  end;
  for I := 0 to Records.Count - 1 do begin
   R := Records[I];
   if R.Name <> 'loop' then continue;
   Face := R.Ref(2);
   if not HasRecord(Face, 'face') then exit;
   Surface := Records[Face].Ref(4);
   if not HasRecord(Surface, 'plane-surface') or not Records[Surface].ReadPoint(3, Normal) then exit;
   if (Abs(Normal.X) > 1E-9) or (Abs(Normal.Y) > 1E-9) or (Abs(Normal.Z) < 1E-9) then exit;
   if not ReadLoop(I, Face) then exit;
  end;
  if Rings.Count = 0 then exit;
  Contours := Rings.ToArray;
  Result := True;
 finally
  Rings.Free;
  Records.Free;
  Data.Free;
  Lines.Free;
 end;
end;

end.
