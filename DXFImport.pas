unit DXFImport;

interface

uses WPTForm2;

type
 TDXFImportResult = record
  Imported, Skipped, NewLayers: Integer;
 end;

function ImportDXF(Map: TForm2; const FileName: String): TDXFImportResult;

implementation

uses System.SysUtils, System.Classes, System.Math, System.Types, System.Generics.Collections, Collect,
 newResource, newLayersTable, newProperties, newFontScale, EcDot, EcDot2, EcLot, WpTwigs, WpArcs, newForm0, newProcs, DXFRegion;

const
 ImportGroup = 'DXF Импорт';
 DefaultRGB = 0;
 ImportLayerPriority = 0.01;
 ImportEllipses = False;

type
 TDXFTag = record
  Code: Integer;
  Value: String;
 end;

 TDXFPoint = record
  X, Y, Z, Bulge: Double;
  class function Create(AX, AY, AZ: Double): TDXFPoint; static;
 end;

 TDXFTransform = record
  A, B, C, D, X, Y, Z, SZ: Double;
  function IsSimilarity: Boolean;
  function Apply(const P: TDXFPoint): TDXFPoint;
  function Compose(const Local: TDXFTransform): TDXFTransform;
 end;

 TDXFBlock = record
  First, Stop: Integer;
  Base: TDXFPoint;
 end;

 TDXFShapeKind = (dkLine, dkArea, dkPoint, dkText);
 TDXFCurve = (dcNone, dcCircle, dcArc);

 TDXFShape = record
  Kind: TDXFShapeKind;
  Curve: TDXFCurve;
  Center: TDXFPoint;
  Layer, Text, Font: String;
  Vertices: TArray<TDXFPoint>;
  OtherContours: TArray<TArray<TDXFPoint>>;
  Color, Align: Integer;
  Width, Height, Angle: Double;
  Closed, Bold, Italic, Underline: Boolean;
 end;

 TDXFReader = class
 private
  FTags: TArray<TDXFTag>;
  FBlocks: TDictionary<String, TDXFBlock>;
  FLayers: TDictionary<String, Integer>;
  FFonts: TDictionary<String, String>;
  FShapes: TList<TDXFShape>;
  FVisitedBlocks: TDictionary<String, Byte>;
  FSkipped: Integer;
  FMeters: Double;
  FFormat: TFormatSettings;
  procedure LoadTags(const FileName: String);
  procedure ReadTables(First, Stop: Integer);
  procedure ReadBlocks(First, Stop: Integer);
  function NextEntity(First, Stop: Integer): Integer;
  function Group(First, Stop, Code: Integer; const DefaultValue: String = ''): String;
  function Number(First, Stop, Code: Integer; DefaultValue: Double = 0): Double;
  function Point(First, Stop, Code: Integer; Elevation: Double = 0): TDXFPoint;
  function ReadColor(First, Stop, InheritedColor: Integer; const Layer: String): Integer;
  function Vertices(First, Stop, Count: Integer; Elevation: Double): TArray<TDXFPoint>;
  procedure ReadEntities(First, Stop: Integer; const Transform: TDXFTransform; const InsertLayer: String; InsertColor: Integer);
  function ReadEntity(First, Stop, Next: Integer; const Transform: TDXFTransform; const InsertLayer: String; InsertColor: Integer): Boolean;
  function ReadInsert(First, Stop: Integer; const Transform: TDXFTransform; const Layer: String; Color: Integer): Boolean;
  function ReadHatch(First, Stop: Integer; out Boundary: TArray<TDXFPoint>): Boolean;
  function ReadRegion(First, Stop: Integer; var Shape: TDXFShape): Boolean;
  procedure ReadText(First, Stop: Integer; const Kind: String; var Shape: TDXFShape);
  procedure AddShape(var Shape: TDXFShape; const Transform: TDXFTransform);
 public
  constructor Create;
  destructor Destroy; override;
  procedure Read(const FileName: String);
  function AddToMap(Map: TForm2): TDXFImportResult;
 end;

class function TDXFPoint.Create(AX, AY, AZ: Double): TDXFPoint;
begin
 Result := Default(TDXFPoint);
 Result.X := AX;
 Result.Y := AY;
 Result.Z := AZ;
end;

function TDXFTransform.IsSimilarity: Boolean;
var
 SX, SY: Double;
begin
 SX := Hypot(A, C);
 SY := Hypot(B, D);
 Result := (SX > 0) and (SY > 0) and (Abs(SX - SY) <= Max(SX, SY) * 1E-9);
 if Result then Result := Abs((A / SX) * (B / SY) + (C / SX) * (D / SY)) <= 1E-9;
end;

function TDXFTransform.Apply(const P: TDXFPoint): TDXFPoint;
begin
 Result := TDXFPoint.Create(A * P.X + B * P.Y + X, C * P.X + D * P.Y + Y, SZ * P.Z + Z);
end;

function TDXFTransform.Compose(const Local: TDXFTransform): TDXFTransform;
begin
 Result.A := A * Local.A + B * Local.C;
 Result.B := A * Local.B + B * Local.D;
 Result.C := C * Local.A + D * Local.C;
 Result.D := C * Local.B + D * Local.D;
 Result.X := A * Local.X + B * Local.Y + X;
 Result.Y := C * Local.X + D * Local.Y + Y;
 Result.Z := SZ * Local.Z + Z;
 Result.SZ := SZ * Local.SZ;
end;

function DecodeUnicode(const Value: String): String;
var
 I, Code: Integer;
begin
 if not Value.Contains('\U+') then exit(Value);
 Result := '';
 I := 1;
 while I <= Length(Value) do begin
  if (Copy(Value, I, 3) = '\U+') and (I + 6 <= Length(Value)) and TryStrToInt('$' + Copy(Value, I + 3, 4), Code) then begin
   Result := Result + Char(Code);
   Inc(I, 7);
  end else begin
   Result := Result + Value[I];
   Inc(I);
  end;
 end;
end;

function ACIColor(Index: Integer): Integer;
const
 Basic: array[1..9] of Integer = ($FF0000,$FFFF00,$00FF00,$00FFFF,$0000FF,$FF00FF,$FFFFFF,$808080,$C0C0C0);
 Gray: array[250..255] of Integer = ($333333,$505050,$696969,$828282,$BEBEBE,$FFFFFF);
 Levels: array[0..4] of Integer = (255,165,127,76,38);
var
 H, Low, Mid, HighValue, R, G, B: Integer;
begin
 if Index in [1..9] then exit(Basic[Index]);
 if Index in [250..255] then exit(Gray[Index]);
 if (Index < 10) or (Index > 249) then exit(DefaultRGB);
 H := Index div 10 - 1;
 HighValue := Levels[(Index mod 10) div 2];
 Low := HighValue * (Index mod 2) div 2;
 Mid := Low + (HighValue - Low) * (H mod 4) div 4;
 case H div 4 of
  0: begin R := HighValue; G := Mid; B := Low; end;
  1: begin R := HighValue - Mid + Low; G := HighValue; B := Low; end;
  2: begin R := Low; G := HighValue; B := Mid; end;
  3: begin R := Low; G := HighValue - Mid + Low; B := HighValue; end;
  4: begin R := Mid; G := Low; B := HighValue; end;
 else begin R := HighValue; G := Low; B := HighValue - Mid + Low; end;
 end;
 Result := (R shl 16) or (G shl 8) or B;
end;

function DxfUnitMeters(Units: Integer): Double;
begin
 case Units of
  1: Result := 0.0254;
  2: Result := 0.3048;
  3: Result := 1609.344;
  4: Result := 0.001;
  5: Result := 0.01;
  7: Result := 1000;
  8: Result := 0.0000000254;
  9: Result := 0.0000254;
  10: Result := 0.9144;
  11: Result := 1E-10;
  12: Result := 1E-9;
  13: Result := 1E-6;
  14: Result := 0.1;
  15: Result := 10;
  16: Result := 100;
  17: Result := 1E9;
  18: Result := 149597870700;
  19: Result := 9.4607304725808E15;
  20: Result := 3.08567758149137E16;
  21: Result := 1200 / 3937;
  22: Result := 100 / 3937;
  23: Result := 3600 / 3937;
  24: Result := 6336000 / 3937;
 else Result := 1;
 end;
end;

constructor TDXFReader.Create;
begin
 inherited;
 FFormat := TFormatSettings.Invariant;
 FBlocks := TDictionary<String, TDXFBlock>.Create;
 FLayers := TDictionary<String, Integer>.Create;
 FFonts := TDictionary<String, String>.Create;
 FShapes := TList<TDXFShape>.Create;
 FVisitedBlocks := TDictionary<String, Byte>.Create;
 FMeters := 1;
end;

destructor TDXFReader.Destroy;
begin
 FVisitedBlocks.Free;
 FShapes.Free;
 FFonts.Free;
 FLayers.Free;
 FBlocks.Free;
 inherited;
end;

procedure TDXFReader.LoadTags(const FileName: String);
var
 Lines: TStringList;
 Stream: TFileStream;
 Bytes: TBytes;
 Encoding: TEncoding;
 I, Code, Page, Version: Integer;
 Header, Value: String;
begin
 Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
 try
  SetLength(Bytes, Stream.Size);
  Stream.ReadBuffer(Bytes, Length(Bytes));
 finally
  Stream.Free;
 end;
 Header := TEncoding.ASCII.GetString(Bytes, 0, Min(Length(Bytes), 16384));
 if Header.StartsWith('AutoCAD Binary DXF') then raise EReadError.Create('Поддерживается текстовый DXF');
 Lines := TStringList.Create;
 try
  Lines.Text := Header;
  Page := 1252;
  Version := 0;
  for I := 0 to Lines.Count - 3 do begin
   Value := Trim(Lines[I]);
   if Value = '$ACADVER' then Version := StrToIntDef(Copy(Trim(Lines[I + 2]), 3, MaxInt), 0);
   if Value = '$DWGCODEPAGE' then begin
    Value := UpperCase(Trim(Lines[I + 2]));
    Page := StrToIntDef(Copy(Value, LastDelimiter('_', Value) + 1, MaxInt), Page);
   end;
  end;
  if (Version >= 1021) or ((Length(Bytes) >= 3) and (Bytes[0] = $EF) and (Bytes[1] = $BB) and (Bytes[2] = $BF)) then Page := 65001;
  Encoding := TEncoding.GetEncoding(Page);
  try
   Value := Encoding.GetString(Bytes);
   if (Value <> '') and (Value[1] = #$FEFF) then Delete(Value, 1, 1);
   Lines.Text := Value;
  finally
   Encoding.Free;
  end;
  if (Lines.Count = 0) or Odd(Lines.Count) then raise EReadError.Create('В DXF нарушены пары кодов и значений');
  SetLength(FTags, Lines.Count div 2);
  for I := 0 to High(FTags) do begin
   if not TryStrToInt(Trim(Lines[2 * I]), Code) then raise EReadError.CreateFmt('Неверный код DXF в строке %d', [2 * I + 1]);
   FTags[I].Code := Code;
   FTags[I].Value := Lines[2 * I + 1];
  end;
 finally
  Lines.Free;
 end;
end;

function TDXFReader.NextEntity(First, Stop: Integer): Integer;
begin
 Result := First + 1;
 while (Result < Stop) and (FTags[Result].Code <> 0) do Inc(Result);
end;

function TDXFReader.Group(First, Stop, Code: Integer; const DefaultValue: String): String;
var
 I: Integer;
begin
 for I := First to Stop - 1 do
  if FTags[I].Code = Code then exit(Trim(FTags[I].Value));
 Result := DefaultValue;
end;

function TDXFReader.Number(First, Stop, Code: Integer; DefaultValue: Double): Double;
var
 S: String;
begin
 S := Group(First, Stop, Code);
 if S = '' then exit(DefaultValue);
 if not TryStrToFloat(S, Result, FFormat) or IsNan(Result) or IsInfinite(Result) then raise EReadError.CreateFmt('Неверное число DXF в группе %d', [Code]);
end;

function TDXFReader.Point(First, Stop, Code: Integer; Elevation: Double): TDXFPoint;
begin
 Result := TDXFPoint.Create(Number(First, Stop, Code), Number(First, Stop, Code + 10), Number(First, Stop, Code + 20, Elevation));
end;

function TDXFReader.ReadColor(First, Stop, InheritedColor: Integer; const Layer: String): Integer;
var
 Index: Integer;
begin
 Result := Trunc(Number(First, Stop, 420, -1));
 if Result >= 0 then Result := Result and $FFFFFF
 else begin
  Index := Abs(Trunc(Number(First, Stop, 62, 256)));
  if (Index = 0) and (InheritedColor >= 0) then Result := InheritedColor
  else if (Index > 0) and (Index < 256) then Result := ACIColor(Index)
  else if not FLayers.TryGetValue(Layer.ToUpperInvariant, Result) then Result := DefaultRGB;
 end;
 // Пока цвет DXF, зависящий от фона, отображаем чёрным.
 if Result = $FFFFFF then Result := DefaultRGB;
end;

procedure TDXFReader.ReadTables(First, Stop: Integer);
var
 I, Next: Integer;
 Kind, Name, Font: String;
begin
 I := First;
 while I < Stop do begin
  Next := NextEntity(I, Stop);
  Kind := Trim(FTags[I].Value);
  Name := DecodeUnicode(Group(I + 1, Next, 2)).ToUpperInvariant;
  if (Kind = 'LAYER') and (Name <> '') then FLayers.AddOrSetValue(Name, ReadColor(I + 1, Next, -1, Name));
  if (Kind = 'STYLE') and (Name <> '') then begin
   Font := DecodeUnicode(Group(I + 1, Next, 3));
   if Font <> '' then FFonts.AddOrSetValue(Name, ChangeFileExt(ExtractFileName(Font), ''));
  end;
  I := Next;
 end;
end;

procedure TDXFReader.ReadBlocks(First, Stop: Integer);
var
 I, Next: Integer;
 Block: TDXFBlock;
 Name: String;
begin
 I := First;
 while I < Stop do begin
  Next := NextEntity(I, Stop);
  if Trim(FTags[I].Value) = 'BLOCK' then begin
   Name := DecodeUnicode(Group(I + 1, Next, 2, Group(I + 1, Next, 3))).ToUpperInvariant;
   Block.Base := Point(I + 1, Next, 10);
   Block.First := Next;
   while (Next < Stop) and (Trim(FTags[Next].Value) <> 'ENDBLK') do Next := NextEntity(Next, Stop);
   if Next >= Stop then raise EReadError.Create('В DXF нет конца блока');
   Block.Stop := Next;
   if Name <> '' then FBlocks.AddOrSetValue(Name, Block);
   Next := NextEntity(Next, Stop);
  end;
  I := Next;
 end;
end;

procedure TDXFReader.Read(const FileName: String);
var
 I, First, Stop, EntitiesFirst, EntitiesStop: Integer;
 Section: String;
 Transform: TDXFTransform;
 HasEOF: Boolean;
begin
 LoadTags(FileName);
 I := 0;
 EntitiesFirst := -1;
 EntitiesStop := -1;
 HasEOF := False;
 while I <= High(FTags) do begin
  if (FTags[I].Code = 0) and (Trim(FTags[I].Value) = 'EOF') then begin
   HasEOF := True;
   break;
  end;
  if (FTags[I].Code <> 0) or (Trim(FTags[I].Value) <> 'SECTION') then begin
   Inc(I);
   continue;
  end;
  First := NextEntity(I, Length(FTags));
  Section := Group(I + 1, First, 2);
  Stop := First;
  while (Stop < Length(FTags)) and (Trim(FTags[Stop].Value) <> 'ENDSEC') do Stop := NextEntity(Stop, Length(FTags));
  if Stop >= Length(FTags) then raise EReadError.Create('В DXF нет конца секции');
  if Section = 'HEADER' then begin
   for I := First - 1 downto 0 do begin
    if FTags[I].Code = 0 then break;
    if (FTags[I].Code = 9) and (Trim(FTags[I].Value) = '$INSUNITS') then FMeters := DxfUnitMeters(Trunc(Number(I + 1, I + 2, 70)));
   end;
  end else if Section = 'TABLES' then ReadTables(First, Stop)
  else if Section = 'BLOCKS' then ReadBlocks(First, Stop)
  else if Section = 'ENTITIES' then begin
   EntitiesFirst := First;
   EntitiesStop := Stop;
  end;
  I := Stop + 1;
 end;
 if (EntitiesFirst < 0) or not HasEOF then raise EReadError.Create('Файл DXF неполный или не содержит секцию ENTITIES');
 Transform := Default(TDXFTransform);
 Transform.A := FMeters;
 Transform.D := FMeters;
 Transform.SZ := FMeters;
 ReadEntities(EntitiesFirst, EntitiesStop, Transform, '', -1);
end;

function TDXFReader.Vertices(First, Stop, Count: Integer; Elevation: Double): TArray<TDXFPoint>;
var
 I, Index: Integer;
 Value: Double;
begin
 if (Count < 0) or (Count > Stop - First) then raise EReadError.Create('Неверное число вершин DXF');
 SetLength(Result, Count);
 Index := -1;
 for I := First to Stop - 1 do begin
  if FTags[I].Code = 10 then begin
   Inc(Index);
   if Index = Count then break;
   Result[Index].Z := Elevation;
  end;
  if (Index < 0) or not (FTags[I].Code in [10, 20, 42]) then continue;
  Value := Number(I, I + 1, FTags[I].Code);
  case FTags[I].Code of
   10: Result[Index].X := Value;
   20: Result[Index].Y := Value;
   42: Result[Index].Bulge := Value;
  end;
 end;
 if Index < Count - 1 then raise EReadError.Create('В DXF не хватает вершин полилинии');
end;

function EllipseVertices(const Center: TDXFPoint; MajorX, MajorY, Ratio, StartAngle, Sweep: Double): TArray<TDXFPoint>;
var
 I, Count: Integer;
 SinA, CosA: Double;
begin
 Count := Max(2, Ceil(Abs(Sweep) / (Pi / 36)));
 SetLength(Result, Count + 1);
 for I := 0 to Count do begin
  SinCos(StartAngle + Sweep * I / Count, SinA, CosA);
  Result[I] := TDXFPoint.Create(Center.X + MajorX * CosA - MajorY * Ratio * SinA, Center.Y + MajorY * CosA + MajorX * Ratio * SinA, Center.Z);
 end;
end;

function ArcVertices(const Center: TDXFPoint; Radius, StartAngle, Sweep: Double): TArray<TDXFPoint>;
begin
 Result := EllipseVertices(Center, Radius, 0, 1, StartAngle, Sweep);
end;

procedure CheckPoint(const P: TDXFPoint);
begin
 if IsNan(P.X) or IsInfinite(P.X) or IsNan(P.Y) or IsInfinite(P.Y) or IsNan(P.Z) or IsInfinite(P.Z) then raise EReadError.Create('Координаты DXF выходят за допустимый диапазон');
end;

procedure TDXFReader.AddShape(var Shape: TDXFShape; const Transform: TDXFTransform);
var
 Points: TList<TDXFPoint>;
 I, J, Count: Integer;
 A, B, Center, V: TDXFPoint;
 Arc: TArray<TDXFPoint>;
 DX, DY, Offset, Radius, Sweep, SinA, CosA, SX, SY: Double;
begin
 Count := Length(Shape.Vertices);
 if Count = 0 then exit;
 if Shape.Curve <> dcNone then Shape.Center := Transform.Apply(Shape.Center);
 if Shape.Kind in [dkLine, dkArea] then begin
  if Count < 2 + Ord(Shape.Kind = dkArea) then exit;
  Points := TList<TDXFPoint>.Create;
  try
   Points.Capacity := Count;
   for I := 0 to Count - 1 do begin
    A := Shape.Vertices[I];
    Points.Add(Transform.Apply(A));
    if (Abs(A.Bulge) < 1E-10) or ((I = Count - 1) and not Shape.Closed) then continue;
    B := Shape.Vertices[(I + 1) mod Count];
    DX := B.X - A.X;
    DY := B.Y - A.Y;
    if (DX = 0) and (DY = 0) then continue;
    Offset := (1 / A.Bulge - A.Bulge) / 4;
    Center := TDXFPoint.Create((A.X + B.X) / 2 - DY * Offset, (A.Y + B.Y) / 2 + DX * Offset, A.Z);
    Radius := Hypot(A.X - Center.X, A.Y - Center.Y);
    Sweep := 4 * ArcTan(A.Bulge);
    Arc := ArcVertices(Center, Radius, ArcTan2(A.Y - Center.Y, A.X - Center.X), Sweep);
    for J := 1 to High(Arc) - 1 do begin
     V := Arc[J];
     V.Z := A.Z + (B.Z - A.Z) * J / High(Arc);
     Points.Add(Transform.Apply(V));
    end;
   end;
   if Shape.Closed then begin
    A := Points.First;
    B := Points.Last;
    if (A.X <> B.X) or (A.Y <> B.Y) or (A.Z <> B.Z) then Points.Add(A);
   end;
   Shape.Vertices := Points.ToArray;
  finally
   Points.Free;
  end;
  Shape.Width := Shape.Width * Hypot(Transform.A, Transform.C);
 end else begin
  Shape.Vertices[0] := Transform.Apply(Shape.Vertices[0]);
  if Shape.Kind = dkText then begin
   SinCos(Shape.Angle, SinA, CosA);
   DX := Transform.A * CosA + Transform.B * SinA;
   DY := Transform.C * CosA + Transform.D * SinA;
   SX := Hypot(DX, DY);
   SY := Hypot(-Transform.A * SinA + Transform.B * CosA, -Transform.C * SinA + Transform.D * CosA);
   if (SX <= 0) or (SY <= 0) then exit;
   Shape.Angle := -ArcTan2(DY, DX);
   Shape.Height := Shape.Height * SY;
   Shape.Width := Shape.Width * SX / SY;
  end;
 end;
 for V in Shape.Vertices do CheckPoint(V);
 for I := 0 to High(Shape.OtherContours) do
  for J := 0 to High(Shape.OtherContours[I]) do begin
   V := Transform.Apply(Shape.OtherContours[I][J]);
   CheckPoint(V);
   Shape.OtherContours[I][J] := V;
  end;
 FShapes.Add(Shape);
end;

function TDXFReader.ReadHatch(First, Stop: Integer; out Boundary: TArray<TDXFPoint>): Boolean;
var
 I, Start, Count: Integer;
 Radius, StartAngle, EndAngle, Sweep, Elevation: Double;
begin
 Result := False;
 if (Number(First, Stop, 70) <> 1) or (Number(First, Stop, 91) <> 1) then exit;
 Elevation := Number(First, Stop, 30);
 Start := First;
 while (Start < Stop) and (FTags[Start].Code <> 92) do Inc(Start);
 if Start >= Stop then exit;
 Count := Trunc(Number(Start, Stop, 93));
 if Trunc(Number(Start, Stop, 92)) and 2 <> 0 then begin
  I := Start;
  while (I < Stop) and (FTags[I].Code <> 93) do Inc(I);
  Boundary := Vertices(I + 1, Stop, Count, Elevation);
  exit(Length(Boundary) >= 3);
 end;
 if (Count <> 1) or (Number(Start, Stop, 72) <> 2) then exit;
 Radius := Number(Start, Stop, 40);
 StartAngle := Number(Start, Stop, 50);
 EndAngle := Number(Start, Stop, 51);
 Sweep := EndAngle - StartAngle;
 if (Radius <= 0) or (Abs(Abs(Sweep) - 360) > 1E-6) then exit;
 Boundary := ArcVertices(Point(Start, Stop, 10, Elevation), Radius, DegToRad(StartAngle), 2 * Pi);
 Result := True;
end;

function TDXFReader.ReadRegion(First, Stop: Integer; var Shape: TDXFShape): Boolean;
var
 I, RingIndex, J: Integer;
 Model: TStringBuilder;
 Rings: TDXFRegionContours;
 Ring: TArray<TDXFPoint>;
begin
 Result := False;
 Model := TStringBuilder.Create;
 try
  for I := First to Stop - 1 do
   case FTags[I].Code of
    1: begin
     if Model.Length > 0 then Model.AppendLine;
     Model.Append(FTags[I].Value);
    end;
    3: Model.Append(FTags[I].Value);
   end;
  if not ReadDXFRegionSAT(Model.ToString, Rings) then exit;
 finally
  Model.Free;
 end;
 Shape.Closed := True;
 Shape.Kind := dkLine;
 SetLength(Shape.OtherContours, Length(Rings) - 1);
 for RingIndex := 0 to High(Rings) do begin
  SetLength(Ring, Length(Rings[RingIndex]));
  for J := 0 to High(Ring) do
   with Rings[RingIndex][J] do Ring[J] := TDXFPoint.Create(X, Y, Z);
  if RingIndex = 0 then Shape.Vertices := Ring else Shape.OtherContours[RingIndex - 1] := Ring;
  Ring := nil;
 end;
 Result := True;
end;

procedure TDXFReader.ReadText(First, Stop: Integer; const Kind: String; var Shape: TDXFShape);
var
 Raw, Style, Control, Item: String;
 I, J, PosPipe, Attachment, H, V: Integer;
 Direction: TDXFPoint;
begin
 Shape.Kind := dkText;
 Shape.Height := Number(First, Stop, 40);
 Shape.Angle := DegToRad(Number(First, Stop, 50));
 Shape.Width := 1;
 Style := DecodeUnicode(Group(First, Stop, 7, 'STANDARD')).ToUpperInvariant;
 if not FFonts.TryGetValue(Style, Shape.Font) then Shape.Font := 'Arial';
 Raw := '';
 Shape.Vertices := [Point(First, Stop, 10)];
 if Kind = 'MTEXT' then begin
  for I := First to Stop - 1 do
   if FTags[I].Code in [1, 3] then Raw := Raw + FTags[I].Value;
  Attachment := EnsureRange(Trunc(Number(First, Stop, 71, 1)), 1, 9) - 1;
  Shape.Align := (Attachment mod 3) * 4 + 3 - Attachment div 3;
  Direction := Point(First, Stop, 11);
  if (Direction.X <> 0) or (Direction.Y <> 0) then Shape.Angle := ArcTan2(Direction.Y, Direction.X);
 end else begin
  Raw := Group(First, Stop, 1);
  H := EnsureRange(Trunc(Number(First, Stop, 72)), 0, 2);
  if Kind = 'TEXT' then V := Trunc(Number(First, Stop, 73)) else V := Trunc(Number(First, Stop, 74));
  V := EnsureRange(V, 0, 3);
  Shape.Align := H * 4 + V;
  Shape.Width := Number(First, Stop, 41, 1);
  if (H <> 0) or (V <> 0) then Shape.Vertices[0] := Point(First, Stop, 11);
 end;
 Raw := DecodeUnicode(Raw);
 Raw := Raw.Replace('%%d', '°', [rfIgnoreCase]).Replace('%%p', '±', [rfIgnoreCase]).Replace('%%c', 'Ø', [rfIgnoreCase]);
 if Kind <> 'MTEXT' then begin
  Shape.Text := Raw;
  exit;
 end;
 I := 1;
 while I <= Length(Raw) do begin
  if CharInSet(Raw[I], ['{', '}']) then begin
   Inc(I);
   continue;
  end;
  if (Raw[I] <> '\') or (I = Length(Raw)) then begin
   Shape.Text := Shape.Text + Raw[I];
   Inc(I);
   continue;
  end;
  Inc(I);
  case Raw[I] of
   'P': Shape.Text := Shape.Text + #13#10;
   '~': Shape.Text := Shape.Text + ' ';
   '\', '{', '}': Shape.Text := Shape.Text + Raw[I];
   'L': Shape.Underline := True;
   'l', 'O', 'o', 'K', 'k': ;
  else
   if CharInSet(Raw[I], ['f', 'F', 'W', 'H', 'C', 'c', 'Q', 'T', 'A', 'S', 'p']) then begin
    J := I + 1;
    while (J <= Length(Raw)) and (Raw[J] <> ';') do Inc(J);
    Control := Copy(Raw, I + 1, J - I - 1);
    if Raw[I] in ['f', 'F'] then begin
     PosPipe := Pos('|', Control);
     if PosPipe = 0 then Shape.Font := Control else begin
      Shape.Font := Copy(Control, 1, PosPipe - 1);
      for Item in Control.Split(['|']) do begin
       if Item = 'b1' then Shape.Bold := True;
       if Item = 'i1' then Shape.Italic := True;
      end;
     end;
    end else if Raw[I] = 'W' then Shape.Width := StrToFloatDef(Control.TrimRight(['x']), Shape.Width, FFormat)
    else if Raw[I] = 'S' then Shape.Text := Shape.Text + Control.Replace('#', '/').Replace('^', '/');
    I := J;
   end else Shape.Text := Shape.Text + Raw[I];
  end;
  Inc(I);
 end;
end;

function TDXFReader.ReadInsert(First, Stop: Integer; const Transform: TDXFTransform; const Layer: String; Color: Integer): Boolean;
var
 Name: String;
 Block: TDXFBlock;
 Local: TDXFTransform;
 P: TDXFPoint;
 CosA, SinA, SX, SY: Double;
begin
 Result := False;
 Name := DecodeUnicode(Group(First, Stop, 2)).ToUpperInvariant;
 if not FBlocks.TryGetValue(Name, Block) or FVisitedBlocks.ContainsKey(Name) or (FVisitedBlocks.Count >= 64) then exit;
 if (Number(First, Stop, 70, 1) > 1) or (Number(First, Stop, 71, 1) > 1) then exit;
 SX := Number(First, Stop, 41, 1);
 SY := Number(First, Stop, 42, 1);
 Local.SZ := Number(First, Stop, 43, 1);
 if (SX = 0) or (SY = 0) or (Local.SZ = 0) then exit;
 SinCos(DegToRad(Number(First, Stop, 50)), SinA, CosA);
 P := Point(First, Stop, 10);
 Local.A := CosA * SX;
 Local.B := -SinA * SY;
 Local.C := SinA * SX;
 Local.D := CosA * SY;
 Local.X := P.X - Local.A * Block.Base.X - Local.B * Block.Base.Y;
 Local.Y := P.Y - Local.C * Block.Base.X - Local.D * Block.Base.Y;
 Local.Z := P.Z - Local.SZ * Block.Base.Z;
 FVisitedBlocks.Add(Name, 0);
 try
  ReadEntities(Block.First, Block.Stop, Transform.Compose(Local), Layer, Color);
 finally
  FVisitedBlocks.Remove(Name);
 end;
 Result := True;
end;

function TDXFReader.ReadEntity(First, Stop, Next: Integer; const Transform: TDXFTransform; const InsertLayer: String; InsertColor: Integer): Boolean;
var
 Shape: TDXFShape;
 Kind: String;
 P: TDXFPoint;
 Flags, I, Last, Count: Integer;
 Radius, StartAngle, Sweep, Elevation, NormalZ: Double;
 EntityTransform, OCS: TDXFTransform;
begin
 Result := False;
 Kind := Trim(FTags[First].Value);
 Inc(First);
 if (Number(First, Stop, 67) <> 0) or (Number(First, Stop, 210) <> 0) or (Number(First, Stop, 220) <> 0) then exit;
 EntityTransform := Transform;
 NormalZ := Number(First, Stop, 230, 1);
 if NormalZ <> 1 then begin
  if (NormalZ <> -1) or ((Kind <> 'CIRCLE') and (Kind <> 'ARC')) then exit;
  OCS := Default(TDXFTransform);
  OCS.A := -1;
  OCS.D := 1;
  OCS.SZ := -1;
  EntityTransform := Transform.Compose(OCS);
 end;
 Shape := Default(TDXFShape);
 Shape.Kind := dkLine;
 Shape.Layer := DecodeUnicode(Group(First, Stop, 8, '0'));
 if (Shape.Layer = '0') and (InsertLayer <> '') then Shape.Layer := InsertLayer;
 Shape.Color := ReadColor(First, Stop, InsertColor, Shape.Layer);
 if Kind = 'INSERT' then exit(ReadInsert(First, Stop, Transform, Shape.Layer, Shape.Color));
 if Kind = 'LINE' then Shape.Vertices := [Point(First, Stop, 10), Point(First, Stop, 11)]
 else if Kind = 'LWPOLYLINE' then begin
  Shape.Closed := Trunc(Number(First, Stop, 70)) and 1 <> 0;
  Shape.Width := Number(First, Stop, 43);
  Shape.Vertices := Vertices(First, Stop, Trunc(Number(First, Stop, 90)), Number(First, Stop, 38));
 end else if Kind = 'POLYLINE' then begin
  Flags := Trunc(Number(First, Stop, 70));
  if Flags and 112 <> 0 then exit;
  Shape.Closed := Flags and 1 <> 0;
  Shape.Width := Number(First, Stop, 40);
  Elevation := Number(First, Stop, 30);
  SetLength(Shape.Vertices, Next - Stop);
  Count := 0;
  I := Stop;
  while (I < Next) and (Trim(FTags[I].Value) = 'VERTEX') do begin
   Last := NextEntity(I, Next);
   P := Point(I + 1, Last, 10, Elevation);
   P.Bulge := Number(I + 1, Last, 42);
   Shape.Vertices[Count] := P;
   Inc(Count);
   I := Last;
  end;
  SetLength(Shape.Vertices, Count);
 end else if (Kind = 'CIRCLE') or (Kind = 'ARC') then begin
  Radius := Number(First, Stop, 40);
  if Radius <= 0 then exit;
  StartAngle := 0;
  Sweep := 360;
  Shape.Closed := Kind = 'CIRCLE';
  if not Shape.Closed then begin
   StartAngle := Number(First, Stop, 50);
   Sweep := Number(First, Stop, 51) - StartAngle;
   Sweep := Frac(Sweep / 360) * 360;
   if Sweep <= 0 then Sweep := Sweep + 360;
  end;
  Shape.Closed := SameValue(Sweep, 360, 1E-9);
  if EntityTransform.IsSimilarity then begin
   if Shape.Closed then Shape.Curve := dcCircle else Shape.Curve := dcArc;
  end else if not ImportEllipses then exit;
  Shape.Center := Point(First, Stop, 10);
  Shape.Vertices := ArcVertices(Shape.Center, Radius, DegToRad(StartAngle), DegToRad(Sweep));
 end else if Kind = 'ELLIPSE' then begin
  if not ImportEllipses then exit;
  P := Point(First, Stop, 11);
  Radius := Number(First, Stop, 40);
  if (Radius <= 0) or (Radius > 1) or ((P.X = 0) and (P.Y = 0)) then exit;
  StartAngle := Number(First, Stop, 41);
  Sweep := Number(First, Stop, 42, 2 * Pi) - StartAngle;
  if Sweep <= 0 then Sweep := 2 * Pi * (1 + Frac(Sweep / (2 * Pi)));
  Sweep := Min(Sweep, 2 * Pi);
  Shape.Closed := SameValue(Sweep, 2 * Pi, 1E-10);
  Shape.Vertices := EllipseVertices(Point(First, Stop, 10), P.X, P.Y, Radius, StartAngle, Sweep);
 end else if Kind = 'POINT' then begin
  Shape.Kind := dkPoint;
  Shape.Vertices := [Point(First, Stop, 10)];
 end else if (Kind = 'TEXT') or (Kind = 'MTEXT') or (Kind = 'ATTRIB') or (Kind = 'ATTDEF') then begin
  if (Kind = 'ATTDEF') and (Trunc(Number(First, Stop, 70)) and 2 = 0) then exit(True);
  if ((Kind = 'ATTDEF') or (Kind = 'ATTRIB')) and (Trunc(Number(First, Stop, 70)) and 1 <> 0) then exit(True);
  ReadText(First, Stop, Kind, Shape);
  if (Trim(Shape.Text) = '') or (Shape.Height <= 0) then exit;
 end else if Kind = 'HATCH' then begin
  if not ReadHatch(First, Stop, Shape.Vertices) then exit;
  Shape.Kind := dkArea;
  Shape.Closed := True;
 end else if Kind = 'REGION' then begin
  if not ReadRegion(First, Stop, Shape) then exit;
 end else exit;
 Count := FShapes.Count;
 AddShape(Shape, EntityTransform);
 Result := FShapes.Count > Count;
end;

procedure TDXFReader.ReadEntities(First, Stop: Integer; const Transform: TDXFTransform; const InsertLayer: String; InsertColor: Integer);
var
 I, EntityStop, Next: Integer;
 Kind, AttributeLayer: String;
 AttributeColor: Integer;
begin
 I := First;
 AttributeColor := InsertColor;
 AttributeLayer := InsertLayer;
 while I < Stop do begin
  Kind := Trim(FTags[I].Value);
  EntityStop := NextEntity(I, Stop);
  Next := EntityStop;
  if Kind = 'POLYLINE' then begin
   while (Next < Stop) and (Trim(FTags[Next].Value) = 'VERTEX') do Next := NextEntity(Next, Stop);
   if (Next < Stop) and (Trim(FTags[Next].Value) = 'SEQEND') then Next := NextEntity(Next, Stop);
  end;
  if Kind = 'INSERT' then begin
   AttributeLayer := DecodeUnicode(Group(I + 1, EntityStop, 8, '0'));
   if (AttributeLayer = '0') and (InsertLayer <> '') then AttributeLayer := InsertLayer;
   AttributeColor := ReadColor(I + 1, EntityStop, InsertColor, AttributeLayer);
  end;
  if Kind = 'ATTRIB' then begin
   if not ReadEntity(I, EntityStop, Next, Transform, AttributeLayer, AttributeColor) then Inc(FSkipped);
  end else if Kind <> 'SEQEND' then
   if not ReadEntity(I, EntityStop, Next, Transform, InsertLayer, InsertColor) then Inc(FSkipped);
  I := Next;
 end;
end;

function CreateLinearTwig(Map: TForm2; const Vertices: TArray<TDXFPoint>): TTwig;
var
 V: TDXFPoint;
begin
 Result := TTwig.Create(Map.Selector, 0);
 for V in Vertices do Result.Insert(TDot.CreateZ(V.X, -V.Y, V.Z, 0));
 Result.SetMinMax;
end;

function CreateDXFTwig(Map: TForm2; const Shape: TDXFShape): TTwig;
var
 A, B, C, Mid: TDXFPoint;
 CircleData: TCircRecord;
 ArcData: TArcRecord;
 Arc: TTwigArc;
 Circle: TTwigCircle;
begin
 if Shape.Curve = dcNone then exit(CreateLinearTwig(Map, Shape.Vertices));
 A := Shape.Vertices[0];
 C := Shape.Center;
 if Shape.Curve = dcCircle then begin
  CircleData := TCircRecord.Create(C.X, -C.Y, A.X, -A.Y);
  try
   Circle := TTwigCircle.Create(Map.Selector, 0, CircleData);
  finally
   CircleData.Free;
  end;
  try
   Circle.C.Z := C.Z;
   Circle.R.Z := A.Z;
   TDot(Circle.TwigCoord[2]).Z := C.Z;
   Circle.Calculate;
  except
   Circle.Free;
   raise;
  end;
  exit(Circle);
 end;
 B := Shape.Vertices[High(Shape.Vertices)];
 Mid := Shape.Vertices[High(Shape.Vertices) div 2];
 ArcData := TArcRecord.Create(C.X, -C.Y, A.X, -A.Y, B.X, -B.Y, Mid.X, -Mid.Y);
 try
  Arc := TTwigArc.Create(Map.Selector, 0, ArcData);
 finally
  ArcData.Free;
 end;
 try
  Arc.C.Z := C.Z;
  Arc.A.Z := A.Z;
  Arc.B.Z := B.Z;
  Arc.D.Z := Mid.Z;
  Arc.ArcCreate(True);
  Arc.MiddlePointSet;
  Arc.DOld.XDot := Arc.D.XDot;
  Arc.DOld.YDot := Arc.D.YDot;
  Arc.DOld.Z := Mid.Z;
 except
  Arc.Free;
  raise;
 end;
 Result := Arc;
end;

function GMFColor(RGB: Integer): Integer;
begin
 if RGB = 0 then exit(0);
 Result := Integer(Cardinal($FF000000) or Cardinal(RGB));
end;

function TDXFReader.AddToMap(Map: TForm2): TDXFImportResult;
var
 Table: TLayerTable;
 Layers: TDictionary<String, TResource>;
 Layer, Parent: TResource;
 Shape: TDXFShape;
 Contour: TArray<TDXFPoint>;
 V: TDXFPoint;
 Lot: TLot;
 Twig: TTwig;
 PointDot: TPointDot;
 TextDot: TDotText;
 Font: TFontViewEx;
 FontIndex, I, Color, NewLayerCount: Integer;
 Name, ColorValue: AnsiString;
 Key, GroupKey: String;
 //
 function CreateLayer(const LayerName: AnsiString; RGB: Integer; Group: TResource): TResource;
 var
  RGBRec: TRgbRec;
  Sign: TZnakInd;
 begin
  RGBRec.ARGB[1] := Byte(RGB shr 16);
  RGBRec.ARGB[2] := Byte(RGB shr 8);
  RGBRec.ARGB[3] := Byte(RGB);
  Sign.LInd := -1;
  Sign.SPInd := -1;
  Result := TResource.Create(0, PAnsiChar(LayerName), 1 + ImportLayerPriority, RGBRec, -1, Sign, 1, 0, 0, '', '', '', False);
  Result.LineColor := GMFColor(RGB);
  Result.ZnakKoef := 1;
  Table.AddLayer(Result, Group);
 end;
begin
 Result := Default(TDXFImportResult);
 Result.Skipped := FSkipped;
 if FShapes.Count = 0 then exit;
 if (Map = nil) or (Map.LayerTable = nil) or (Map.Twigs = nil) or (Map.Selector = nil) or (Map.FontColEx = nil) then raise EArgumentException.Create('Для импорта откройте карту GMF');
 Table := Map.LayerTable;
 Layers := TDictionary<String, TResource>.Create;
 try
  for I := 0 to Table.L2Count - 1 do begin
   Layer := Table.LinearLayer[I];
   if Layer <> nil then Layers.TryAdd(String(Layer.RecString).ToUpperInvariant, Layer);
  end;
  Parent := nil;
  GroupKey := String(ImportGroup).ToUpperInvariant;
  Layers.TryGetValue(GroupKey, Parent);
  if (Parent <> nil) and (Parent.Parent <> nil) then
   for Shape in FShapes do
    if not Layers.ContainsKey(String(AnsiString(Shape.Layer)).ToUpperInvariant) then raise EReadError.Create('Имя «DXF Импорт» уже занято подслоем');
  NewLayerCount := 0;
  for Shape in FShapes do begin
   Name := AnsiString(Shape.Layer);
   Key := String(Name).ToUpperInvariant;
   if not Layers.TryGetValue(Key, Layer) then begin
    if Parent = nil then begin
     Parent := CreateLayer(ImportGroup, DefaultRGB, nil);
     Layers.Add(GroupKey, Parent);
    end;
    if Key = GroupKey then Layer := Parent else begin
     if not FLayers.TryGetValue(Shape.Layer.ToUpperInvariant, Color) then Color := Shape.Color;
     Layer := CreateLayer(Name, Color, Parent);
     Layers.Add(Key, Layer);
     Inc(NewLayerCount);
    end;
   end;
  // ClassBuildII вычисляет ранг ветви по дробной части Rang слоя.
   if Round(Frac(Layer.Rang) * 100) <= 0 then Layer.Rang := Trunc(Layer.Rang) + ImportLayerPriority;
   Color := GMFColor(Shape.Color);
   ColorValue := AnsiString(IntToStr(Color));
   V := Shape.Vertices[0];
   case Shape.Kind of
    dkLine, dkArea: begin
     Twig := CreateDXFTwig(Map, Shape);
     Map.Twigs.Insert(TWG_Twig, Twig);
     Lot := TLot.Create(Layer.ID, Layer, 1);
     Lot.Selector := Map.Selector;
     Lot.TypeLot := 1 + Ord(Shape.Kind = dkArea);
     Lot.Insert(Twig.ParentIndex);
     for Contour in Shape.OtherContours do begin
      Twig := CreateLinearTwig(Map, Contour);
      Map.Twigs.Insert(TWG_Twig, Twig);
      Lot.Insert(Twig.ParentIndex);
      for V in Contour do Map.Selector.AddCoord(V.X, -V.Y);
     end;
     Lot.SetMinMax(Map.Twigs);
     Lot.NLot := 10000000;
     Lot.Properties := TProperties.Create;
     Lot.Properties.AddProperty('Тип линии', '-1');
     Lot.Properties.AddProperty('Цвет', ColorValue);
     if Shape.Kind = dkArea then Lot.Properties.AddProperty('Цвет заливки', ColorValue);
     if Shape.Width > 0 then Lot.Properties.AddProperty('Толщина', AnsiString(FloatToStr(Shape.Width, FFormat)));
     Map.Twigs.Insert(TWG_Lot, Lot, False);
    end;
    dkPoint: begin
     PointDot := TPointDot.CreateTaheo(Layer, -1, '', V.X, -V.Y, V.Z);
     PointDot.Selector := Map.Selector;
     PointDot.Properties := TProperties.Create;
     TProperties(PointDot.Properties).AddProperty('Знак', '-1');
     TProperties(PointDot.Properties).AddProperty('Цвет', ColorValue);
     Map.Twigs.Insert(TWG_Point, PointDot);
    end;
    dkText: begin
     FontIndex := Map.FontColEx.AddFont(0, AnsiString(Shape.Font), Shape.Height, Shape.Width, Char_Set, Ord(Shape.Bold), Ord(Shape.Italic), Ord(Shape.Underline));
     Font := Map.FontColEx[FontIndex];
     TextDot := TDotText.Create(V.X, -V.Y, AnsiString(Shape.Text), Shape.Height, Color, Shape.Align, Shape.Angle, Font);
     TextDot.Code := Layer.ID;
     TextDot.ClassHandle := Layer;
     TextDot.Selector := Map.Selector;
     TextDot.Text.FontIndex := FontIndex;
     TextDot.XKoef := Shape.Width;
     TextDot.Z := V.Z;
     Map.Twigs.Insert(TWG_Point, TextDot);
    end;
   end;
   for V in Shape.Vertices do Map.Selector.AddCoord(V.X, -V.Y);
   Inc(Result.Imported);
  end;
  Result.NewLayers := NewLayerCount;
 finally
  Layers.Free;
 end;
end;

function ImportDXF(Map: TForm2; const FileName: String): TDXFImportResult;
var
 Reader: TDXFReader;
begin
 Reader := TDXFReader.Create;
 try
  Reader.Read(FileName);
  Result := Reader.AddToMap(Map);
 finally
  Reader.Free;
 end;
end;

end.
