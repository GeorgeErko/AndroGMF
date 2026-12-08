unit DXFExport;

interface

uses System.SysUtils, WPTForm2;

function ExportVisibleLayersToDXF(Map: TForm2; const FileName: String; CorrectionOnly: Boolean = False): Integer;

implementation

uses System.Classes, System.Types, System.Math, System.Generics.Collections, Collect, newResource,
 EcDot, EcDot2, EcLot, ECText, WpTwigs, WpArcs, TwgColle, Lib, Lines3, newBlock, ObjBlockList, DWGText, TextManager, newFontScale, Lines2, newProcs;

const
 RedRGB = $FF0000;
 ColorByBlock = -2;
 LineTypeTableHandle = 'A0';
 LayerTableHandle = 'A1';
 StyleTableHandle = 'A2';
 BlockTableHandle = 'A3';
 ViewportTableHandle = 'A4';
 ViewTableHandle = 'A5';
 UCSTableHandle = 'A6';
 AppIdTableHandle = 'A7';
 DimStyleTableHandle = 'A8';
 ModelBlockHandle = 'B0';
 PaperBlockHandle = 'B1';
 ModelLayoutHandle = 'B2';
 PaperLayoutHandle = 'B3';
 RootDictionaryHandle = 'B4';
 LayoutDictionaryHandle = 'B5';
 PlotStyleDictionaryHandle = 'B6';
 NormalPlotStyleHandle = 'B7';
 StandardTextStyleHandle = 'B8';
 GroupDictionaryHandle = 'B9';
 ModelBlockName = '*Model_Space';
 PaperBlockName = '*Paper_Space';
 CorrectionLayers: array[0..2] of String = ('Корректура_фотофиксация', 'Корректура_новый_элемент', 'Корректура_удаление_элемента');

type
 TDXFVertex = record
  X, Y: Double;
 end;

 TDXFLinePattern = record
  Name: String;
  Dash, Gap: Double;
 end;

 TDXFWriter = class
 private
  FEntities: TStringBuilder;
  FBlocks: TStringBuilder;
  FOut: TStringBuilder;
  FLayers: TDictionary<TResource, String>;
  FLayerNames: TDictionary<String, Byte>;
  FBlockNames: TDictionary<TObject, String>;
  FBlockRecords: TDictionary<String, String>;
  FOwnerHandle: String;
  FNextHandle: Integer;
  FTextStyles: TDictionary<String, String>;
  FPatterns: TDictionary<Integer, TDXFLinePattern>;
  FVertices: TList<TDXFVertex>;
  FEntityCount: Integer;
  FCorrectionOnly: Boolean;
  FEncoding: TEncoding;
  FCodePageCharacters: String;
  function CodePageText(const Value: String): String;
  procedure Pair(Code: Integer; const Value: String); overload;
  procedure Pair(Code, Value: Integer); overload;
  procedure Pair(Code: Integer; Value: Double); overload;
  procedure XY(Code: Integer; X, Y: Double);
  function NewHandle: String;
  procedure BeginSection(const Name: String);
  procedure BeginTable(const Name, Handle: String; Count: Integer);
  procedure BeginTableRecord(const Kind, Handle, Owner, SubclassName: String);
  procedure BeginBlock(const Name: String);
  procedure BeginEntity(const Kind, Layer, SubclassName: String; const LineType: String = ''; LineScale: Double = 1; Color: Integer = -1);
  function AcceptLayer(Layer: TResource): Boolean;
  function LayerName(Layer: TResource): String;
  function LineTypeFor(Line: Lines3.TGeoLine): String;
  function DefineBlock(Key: TObject; const Name: String): String;
  function SignBlockName(Sign: TPoint_Sign): String;
  procedure WriteInsert(const Layer, Name: String; X, Y, Z, ScaleX, ScaleY, Angle: Double; Color: Integer = -1);
  procedure WriteLineSymbols(Map: TForm2; Line: Lines3.TGeoLine; Twig: TTwig; Reverse: Boolean; const Layer: String; Scale: Double);
  function BlockName(Map: TForm2; Point: TPointDot; out ScaleX, ScaleY: Double): String;
  procedure AddVertex(X, Y: Double);
  procedure ReadTwigVertices(Twig: TTwig; Reverse: Boolean; OriginX, OriginY: Double);
  procedure WritePolyline(Vertices: TList<TDXFVertex>; const Layer, LineType: String; Closed: Boolean; LineScale: Double; Color: Integer = -1; Width: Double = 0);
  procedure BeginSolidFill(const Layer: String; Color, PathCount: Integer);
  procedure WriteSolidPolylinePath(const Vertices: TArray<TDXFVertex>; Flags: Integer);
  procedure WriteSignFill(Color: Integer);
  procedure EndSolidFill;
  procedure WriteLotFill(Map: TForm2; Lot: TLot; const Layer: String; OriginX, OriginY: Double);
  procedure WriteLotCircle(Twig: TTwigCircle; Lot: TLot; const Layer, LineType: String; OriginX, OriginY, LineScale: Double);
  procedure WriteLot(Map: TForm2; Lot: TLot; const Layer: String; OriginX, OriginY: Double);
  procedure WritePointLabels(Point: TPointDot; const Layer: String; OriginX, OriginY, Scale: Double);
  procedure WritePoint(Map: TForm2; Obj: TObject; const Layer: String; OriginX, OriginY: Double);
  function TextStyleFor(const FontFamily: String): String;
  procedure WriteText(const Layer, Value: String; X, Y, Z, Height, Angle, Width, AlignX, AlignY: Double; const FontFamily: String; Bold, Italic, Underline: Boolean; Color: Integer = -1);
  procedure WriteMap(Map: TForm2; InBlock: Boolean; OriginX, OriginY: Double);
  procedure WriteTables(Map: TForm2);
  procedure WriteObjects;
 public
  constructor Create(CorrectionOnly: Boolean);
  destructor Destroy; override;
  function Export(Map: TForm2; const FileName: String): Integer;
 end;

threadvar
 SignWriter: TDXFWriter;

function CleanName(const Value: String): String;
var
 C: Char;
begin
 Result := '';
 for C in Trim(Value) do
  if (Ord(C) < 32) or CharInSet(C, ['<', '>', '/', '\', '"', ':', ';', '?', '*', '|', '=', ',']) then
   Result := Result + '_'
  else
   Result := Result + C;
 Result := Copy(Result, 1, 200);
 if (Result = '') or (Result = '0') then Result := 'GMF';
end;

function DXFColor(const Color: TRGBRec): Integer;
begin
 Result := (Integer(Color.ARGB[1]) shl 16) or (Integer(Color.ARGB[2]) shl 8) or Color.ARGB[3];
end;

function TwigWidth(Twig: TTwig): Double;
begin
 Result := Twig.LineWidth;
 if IsNan(Result) or IsInfinite(Result) or (Result <= 0) then Result := 0;
end;

function SameVertex(const A, B: TDXFVertex): Boolean;
begin
 Result := (Abs(A.X - B.X) <= 0.000001) and (Abs(A.Y - B.Y) <= 0.000001);
end;

function SafeZ(Z: Double): Double;
begin
 if (Z = ZNull) or IsNan(Z) or IsInfinite(Z) then Result := 0
 else Result := Z;
end;

function TDXFWriter.AcceptLayer(Layer: TResource): Boolean;
var
 Name: String;
begin
 if not FCorrectionOnly then exit((Layer = nil) or (Layer.Check <> 0));
 if Layer <> nil then
  for Name in CorrectionLayers do
   if SameText(String(Layer.RecString), Name) then exit(True);
 Result := False;
end;

procedure SignPolyline(Obj: Integer; Poly: PGeoPoint; PenColor, BrushColor: Integer; LineWidth: Double; UseColor, IsPolygon: Boolean); stdcall;
var
 I, FillColor: Integer;
 Point: PGeoPoint;
begin
 if (SignWriter = nil) or (Poly = nil) then exit;
 SignWriter.FVertices.Clear;
 Point := Poly;
 for I := 0 to Poly.Count - 1 do begin
  if Point = nil then break;
  SignWriter.AddVertex(Point.X, Point.Y);
  Point := Point.Next;
 end;
 // Obj передаёт BkColor условного знака.
 if IsPolygon and ((Obj = 0) or UseColor) then begin
  if Obj = 0 then FillColor := ColorRefToAlpha(BrushColor) and $FFFFFF
  else FillColor := ColorByBlock;
  SignWriter.WriteSignFill(FillColor);
 end;
 SignWriter.WritePolyline(SignWriter.FVertices, '0', 'BYBLOCK', IsPolygon, 1, ColorByBlock);
end;

procedure SignText(Obj: Integer; X, Y: Double; FontName: PChar; TextHeight, TextAngle, TextScale: Double; TextColor: Integer; Align: Byte; Bl, It, Un: Boolean; Text, AttrName: PChar); stdcall;
begin
 if (SignWriter <> nil) and (Text <> nil) and ((AttrName = nil) or (AttrName^ = #0)) then
  SignWriter.WriteText('0', String(Text), X, Y, 0, TextHeight, -DegToRad(TextAngle), TextScale, (Align div 4) / 2, (Align mod 4 - 1) / 2, String(FontName), Bl, It, Un, ColorByBlock);
end;

constructor TDXFWriter.Create(CorrectionOnly: Boolean);
var
 Bytes: TBytes;
 I: Integer;
begin
 inherited Create;
 FCorrectionOnly := CorrectionOnly;
 FEncoding := TEncoding.GetEncoding(1251);
 SetLength(Bytes, 0);
 for I := $80 to $FF do
  if I <> $98 then Bytes := Bytes + [Byte(I)];
 FCodePageCharacters := FEncoding.GetString(Bytes);
 FEntities := TStringBuilder.Create;
 FBlocks := TStringBuilder.Create;
 FLayers := TDictionary<TResource, String>.Create;
 FLayerNames := TDictionary<String, Byte>.Create;
 FBlockNames := TDictionary<TObject, String>.Create;
 FBlockRecords := TDictionary<String, String>.Create;
 FNextHandle := $100;
 FTextStyles := TDictionary<String, String>.Create;
 FPatterns := TDictionary<Integer, TDXFLinePattern>.Create;
 FVertices := TList<TDXFVertex>.Create;
end;

destructor TDXFWriter.Destroy;
begin
 FVertices.Free;
 FPatterns.Free;
 FTextStyles.Free;
 FBlockRecords.Free;
 FBlockNames.Free;
 FLayerNames.Free;
 FLayers.Free;
 FBlocks.Free;
 FEntities.Free;
 FEncoding.Free;
 inherited;
end;

function TDXFWriter.CodePageText(const Value: String): String;
var
 I, Start: Integer;
 C: Char;
begin
 Result := '';
 Start := 1;
 for I := 1 to Length(Value) do begin
  C := Value[I];
  if (Ord(C) <= $7F) or (Pos(C, FCodePageCharacters) <> 0) then continue;
  Result := Result + Copy(Value, Start, I - Start) + '\U+' + IntToHex(Ord(C), 4);
  Start := I + 1;
 end;
 if Start = 1 then Result := Value else Result := Result + Copy(Value, Start, MaxInt);
end;

procedure TDXFWriter.Pair(Code: Integer; const Value: String);
begin
 FOut.Append(IntToStr(Code)).Append(#13#10).Append(CodePageText(Value)).Append(#13#10);
end;

procedure TDXFWriter.Pair(Code, Value: Integer);
begin
 Pair(Code, IntToStr(Value));
end;

procedure TDXFWriter.Pair(Code: Integer; Value: Double);
begin
 Pair(Code, FloatToStr(Value, TFormatSettings.Invariant));
end;

procedure TDXFWriter.XY(Code: Integer; X, Y: Double);
begin
 Pair(Code, X);
 Pair(Code + 10, -Y);
end;

function TDXFWriter.NewHandle: String;
begin
 Result := IntToHex(FNextHandle, 1);
 Inc(FNextHandle);
end;

procedure TDXFWriter.BeginSection(const Name: String);
begin
 Pair(0, 'SECTION');
 Pair(2, Name);
end;

procedure TDXFWriter.BeginTable(const Name, Handle: String; Count: Integer);
begin
 Pair(0, 'TABLE');
 Pair(2, Name);
 Pair(5, Handle);
 Pair(330, '0');
 Pair(100, 'AcDbSymbolTable');
 Pair(70, Count);
end;

procedure TDXFWriter.BeginTableRecord(const Kind, Handle, Owner, SubclassName: String);
begin
 Pair(0, Kind);
 if Kind = 'DIMSTYLE' then Pair(105, Handle) else Pair(5, Handle);
 Pair(330, Owner);
 Pair(100, 'AcDbSymbolTableRecord');
 Pair(100, SubclassName);
end;

procedure TDXFWriter.BeginBlock(const Name: String);
begin
 BeginEntity('BLOCK', '0', 'AcDbBlockBegin');
 Pair(2, Name);
 Pair(70, 0);
 XY(10, 0, 0);
 Pair(30, 0);
 Pair(3, Name);
 Pair(1, '');
end;

procedure TDXFWriter.BeginEntity(const Kind, Layer, SubclassName: String; const LineType: String; LineScale: Double; Color: Integer);
begin
 Pair(0, Kind);
 Pair(5, NewHandle);
 Pair(330, FOwnerHandle);
 Pair(100, 'AcDbEntity');
 if FOwnerHandle = PaperBlockHandle then Pair(67, 1);
 Pair(8, Layer);
 if LineType <> '' then Pair(6, LineType);
 if LineScale <> 1 then Pair(48, LineScale);
 if FCorrectionOnly and (Kind <> 'BLOCK') and (Kind <> 'ENDBLK') then begin
  Pair(62, 1);
  Color := RedRGB;
 end;
 if Color >= 0 then Pair(420, Color) else if Color = ColorByBlock then Pair(62, 0);
 Pair(100, SubclassName);
 if FOut = FEntities then Inc(FEntityCount);
end;

function TDXFWriter.LayerName(Layer: TResource): String;
var
 Base: String;
 I: Integer;
begin
 if Layer = nil then exit('0');
 if FLayers.TryGetValue(Layer, Result) then exit;
 Base := CleanName(String(Layer.RecString));
 Result := Base;
 I := 1;
 while FLayerNames.ContainsKey(UpperCase(Result)) do begin
  Inc(I);
  Result := Base + '_' + IntToStr(I);
 end;
 FLayerNames.Add(UpperCase(Result), 0);
 FLayers.Add(Layer, Result);
end;

function FindDXFLine(Map: TForm2; Id: Integer): Lines3.TGeoLine;
var
 I: Integer;
 Line: Lines3.TGeoLine;
begin
 Result := nil;
 if (Id < 0) or (Id > High(SmallInt)) or (Map.Selector = nil) or (Map.Selector.GLineCol = nil) then exit;
 if GlobalLine <> nil then begin
  I := SearchLine(Map.Selector.GLineCol, Id);
  if I >= 0 then Result := Map.Selector.GLineCol[I];
  exit;
 end;
 for I := 0 to Map.Selector.GLineCol.Count - 1 do begin
  Line := Map.Selector.GLineCol[I];
  if (Line <> nil) and (Line.IdNum = Id) then exit(Line);
 end;
end;

function TDXFWriter.LineTypeFor(Line: Lines3.TGeoLine): String;
var
 I: Integer;
 Part, Axis: Lines3.TLineStruct;
 Pattern: TDXFLinePattern;
begin
 Result := '';
 if (Line = nil) or (Line.Structura = nil) then exit;
 if FPatterns.TryGetValue(Line.IdNum, Pattern) then exit(Pattern.Name);
 Axis := nil;
 for I := 0 to Line.Structura.Count - 1 do begin
  Part := Line.Structura[I];
  if (Part = nil) or (Part.BitOf <> bt_Line) then continue;
  if (Axis <> nil) or (Part.DrawState and ls_dblLine <> 0) or (Part.lVorign <> 0) then begin
   FPatterns.Add(Line.IdNum, Default(TDXFLinePattern));
   exit;
  end;
  Axis := Part;
 end;
 Pattern := Default(TDXFLinePattern);
 if (Axis <> nil) and (Axis.Param2 >= 0) and (Axis.Param0 > Axis.Param2) then begin
  Pattern.Name := 'GMF_LT_' + IntToStr(Line.IdNum);
  Pattern.Dash := Axis.Param2;
  Pattern.Gap := Axis.Param0 - Axis.Param2;
 end;
 FPatterns.Add(Line.IdNum, Pattern);
 Result := Pattern.Name;
end;

procedure TDXFWriter.AddVertex(X, Y: Double);
var
 Vertex: TDXFVertex;
begin
 if IsNan(X) or IsInfinite(X) or IsNan(Y) or IsInfinite(Y) then exit;
 if (FVertices.Count > 0) and (X = FVertices.Last.X) and (Y = FVertices.Last.Y) then exit;
 Vertex.X := X;
 Vertex.Y := Y;
 FVertices.Add(Vertex);
end;

procedure TDXFWriter.ReadTwigVertices(Twig: TTwig; Reverse: Boolean; OriginX, OriginY: Double);
var
 I, Last, Step, PreviousArcView: Integer;
 Dot: TDot;
begin
 FVertices.Clear;
 PreviousArcView := Twig.ArcView;
 Twig.ArcView := 1;
 try
  if (Twig.Coord = nil) or (Twig.Coord.Count = 0) then exit;
  I := 0;
  Last := Twig.Coord.Count - 1;
  Step := 1;
  if Reverse then begin
   I := Last;
   Last := 0;
   Step := -1;
  end;
  repeat
   Dot := Twig.Coord[I];
   AddVertex(Dot.XDot - OriginX, Dot.YDot - OriginY);
   if I = Last then break;
   Inc(I, Step);
  until False;
 finally
  Twig.ArcView := PreviousArcView;
 end;
end;

procedure TDXFWriter.WritePolyline(Vertices: TList<TDXFVertex>; const Layer, LineType: String; Closed: Boolean; LineScale: Double; Color: Integer; Width: Double);
var
 Vertex: TDXFVertex;
begin
 if Vertices.Count < 2 then exit;
 if (Vertices.Count > 2) and SameVertex(Vertices.First, Vertices.Last) then begin
  Vertices.Delete(Vertices.Count - 1);
  Closed := True;
 end;
 BeginEntity('LWPOLYLINE', Layer, 'AcDbPolyline', LineType, LineScale, Color);
 Pair(90, Vertices.Count);
 Pair(70, Ord(Closed) or 128);
 if Width > 0 then Pair(43, Width);
 for Vertex in Vertices do XY(10, Vertex.X, Vertex.Y);
end;

procedure TDXFWriter.BeginSolidFill(const Layer: String; Color, PathCount: Integer);
begin
 BeginEntity('HATCH', Layer, 'AcDbHatch', '', 1, Color);
 XY(10, 0, 0);
 Pair(30, 0);
 Pair(2, 'SOLID');
 Pair(70, 1);
 Pair(71, 0);
 Pair(91, PathCount);
end;

procedure TDXFWriter.WriteSolidPolylinePath(const Vertices: TArray<TDXFVertex>; Flags: Integer);
var
 Vertex: TDXFVertex;
begin
 Pair(92, Flags);
 Pair(72, 0);
 Pair(73, 1);
 Pair(93, Length(Vertices));
 for Vertex in Vertices do XY(10, Vertex.X, Vertex.Y);
 Pair(97, 0);
end;

procedure TDXFWriter.WriteSignFill(Color: Integer);
var
 Vertices: TArray<TDXFVertex>;
 Count: Integer;
begin
 Count := FVertices.Count;
 if Count < 3 then exit;
 if SameVertex(FVertices.First, FVertices.Last) then Dec(Count);
 if Count < 3 then exit;
 Vertices := FVertices.ToArray;
 SetLength(Vertices, Count);
 BeginSolidFill('0', Color, 1);
 WriteSolidPolylinePath(Vertices, 3);
 EndSolidFill;
end;

procedure TDXFWriter.EndSolidFill;
begin
 Pair(75, 0);
 Pair(76, 1);
 Pair(98, 0);
end;

procedure TDXFWriter.WriteLotFill(Map: TForm2; Lot: TLot; const Layer: String; OriginX, OriginY: Double);
var
 I, First, Flags: Integer;
 Twig: TTwig;
 Contour: TList<TDXFVertex>;
 Paths: TList<TArray<TDXFVertex>>;
 Path: TArray<TDXFVertex>;
 //
 function AddClosedPath: Boolean;
 begin
  Result := (Contour.Count > 3) and SameVertex(Contour.First, Contour.Last);
  if not Result then exit;
  Contour.Delete(Contour.Count - 1);
  Paths.Add(Contour.ToArray);
  Contour.Clear;
 end;
begin
 if (Lot.TypeLot = 1) or (Lot.ClassHandle = nil) then exit;
 Contour := TList<TDXFVertex>.Create;
 Paths := TList<TArray<TDXFVertex>>.Create;
 try
  for I := 0 to Lot.Coord.Count - 1 do begin
   Twig := Lot.GetTwig(Map.Twigs, I);
   if Twig = nil then exit;
   ReadTwigVertices(Twig, TLong(Lot.Coord[I]).Num < 0, OriginX, OriginY);
   if FVertices.Count < 2 then continue;
   First := 0;
   if Contour.Count > 0 then
    if SameVertex(Contour.Last, FVertices.First) then First := 1
    else if not AddClosedPath then exit;
   while First < FVertices.Count do begin
    Contour.Add(FVertices[First]);
    Inc(First);
   end;
  end;
  if Paths.Count = 0 then begin
   if (Contour.Count > 2) and SameVertex(Contour.First, Contour.Last) then Contour.Delete(Contour.Count - 1);
   if Contour.Count < 3 then exit;
   Paths.Add(Contour.ToArray);
  end else if not AddClosedPath then exit;
  BeginSolidFill(Layer, DXFColor(Lot.CsColor), Paths.Count);
  Flags := 3;
  for Path in Paths do begin
   WriteSolidPolylinePath(Path, Flags);
   Flags := 2;
  end;
  EndSolidFill;
 finally
  Paths.Free;
  Contour.Free;
 end;
end;

procedure TDXFWriter.WriteLotCircle(Twig: TTwigCircle; Lot: TLot; const Layer, LineType: String; OriginX, OriginY, LineScale: Double);
var
 X, Y, Width: Double;
 Color: Integer;
begin
 X := Twig.C.XDot - OriginX;
 Y := Twig.C.YDot - OriginY;
 Width := TwigWidth(Twig);
 Color := DXFColor(Twig.Color);
 if (Lot.TypeLot <> 1) and (Lot.ClassHandle <> nil) then begin
  BeginSolidFill(Layer, DXFColor(Lot.CsColor), 1);
  Pair(92, 1);
  Pair(93, 1);
  Pair(72, 2);
  XY(10, X, Y);
  Pair(40, Twig.Radius);
  Pair(50, 0);
  Pair(51, 360);
  Pair(73, 1);
  Pair(97, 0);
  EndSolidFill;
 end;
 if Width = 0 then begin
  BeginEntity('CIRCLE', Layer, 'AcDbCircle', LineType, LineScale, Color);
  XY(10, X, Y);
  Pair(30, SafeZ(Twig.C.Z));
  Pair(40, Twig.Radius);
 end else begin
  // У окружности с шириной две полуокружности в замкнутой полилинии.
  BeginEntity('LWPOLYLINE', Layer, 'AcDbPolyline', LineType, LineScale, Color);
  Pair(90, 2);
  Pair(70, 129);
  Pair(38, SafeZ(Twig.C.Z));
  Pair(43, Width);
  XY(10, X - Twig.Radius, Y);
  Pair(42, 1);
  XY(10, X + Twig.Radius, Y);
  Pair(42, 1);
 end;
end;

procedure TDXFWriter.WriteLineSymbols(Map: TForm2; Line: Lines3.TGeoLine; Twig: TTwig; Reverse: Boolean; const Layer: String; Scale: Double);
var
 PartIndex, Index, Color: Integer;
 Part: Lines3.TLineStruct;
 Sign: Pointer;
 Name: String;
 Lengths: TArray<Double>;
 //
 function VertexAt(Index: Integer): TDXFVertex;
 begin
  if Reverse then Index := FVertices.Count - 1 - Index;
  Result := FVertices[Index];
 end;
 //
 procedure InsertSymbol(X, Y, Direction: Double);
 var Angle: Double;
 begin
  Angle := Part.Param2;
  if Part.DrawState and ls_OrientOn <> 0 then Angle := Angle + Direction;
  WriteInsert(Layer, Name, X, Y, 0, Scale, Scale, Angle, Color);
 end;
 //
 procedure InsertAtSegments;
 var
  I, Last: Integer;
  A, B: TDXFVertex;
  Tangent, Direction: Double;
  ToNext, ToPrev: Boolean;
 begin
  ToNext := Part.DrawState and ls_ToNext <> 0;
  ToPrev := Part.DrawState and ls_ToPred <> 0;
  I := 0;
  Last := FVertices.Count - 2;
  if Part.Param7 <> 1 then
   if Part.Param6 = 1 then Last := 0
   else if Part.Param6 = 2 then I := Last;
  while I <= Last do begin
   A := VertexAt(I);
   B := VertexAt(I + 1);
   Tangent := ArcTan2(B.Y - A.Y, B.X - A.X);
   Direction := 0;
   if ToNext then Direction := Tangent else if ToPrev then Direction := Tangent + Pi;
   if Part.Param7 = 1 then InsertSymbol((A.X + B.X) / 2, (A.Y + B.Y) / 2, Direction)
   else if Part.Param6 = 1 then InsertSymbol(A.X, A.Y, Direction)
   else if Part.Param6 = 2 then InsertSymbol(B.X, B.Y, Direction)
   else begin
    if ToNext then Direction := Tangent else Direction := 0;
    InsertSymbol(A.X, A.Y, Direction);
    if ToNext or ToPrev then begin
     if ToPrev then Direction := Tangent + Pi else Direction := 0;
     InsertSymbol(B.X, B.Y, Direction);
    end;
   end;
   Inc(I);
  end;
 end;
 //
 procedure InsertRepeated;
 var
  I: Integer;
  A, B: TDXFVertex;
  Period, Phase, Position, NextPosition, EndDistance, Limit, Ratio, SegmentLength, Direction: Double;
 begin
  Period := Part.Param0 * Scale;
  if IsNan(Period) or IsInfinite(Period) or (Period <= 0.000001) then exit;
  if Length(Lengths) = 0 then begin
   SetLength(Lengths, FVertices.Count);
   A := VertexAt(0);
   for I := 1 to High(Lengths) do begin
    B := VertexAt(I);
    Lengths[I] := Lengths[I - 1] + Hypot(B.X - A.X, B.Y - A.Y);
    A := B;
   end;
  end;
  Phase := Twig.ZDx / Period;
  if IsNan(Phase) or IsInfinite(Phase) then exit;
  Phase := Frac(Phase) * Period;
  if Phase < 0 then Phase := Phase + Period;
  Position := Part.Param3 * Scale + Phase;
  EndDistance := Lengths[High(Lengths)] - Part.Param8 * Scale;
  if IsNan(Position) or IsInfinite(Position) or IsNan(EndDistance) or IsInfinite(EndDistance) then exit;
  for I := 0 to High(Lengths) - 1 do begin
   if Position > EndDistance then break;
   Limit := EndDistance;
   if I < High(Lengths) - 1 then Limit := Min(Limit, Lengths[I + 1]);
   if Position > Limit then continue;
   A := VertexAt(I);
   B := VertexAt(I + 1);
   SegmentLength := Lengths[I + 1] - Lengths[I];
   if SegmentLength <= 0 then continue;
   Direction := ArcTan2(B.Y - A.Y, B.X - A.X);
   while Position <= Limit do begin
    Ratio := (Position - Lengths[I]) / SegmentLength;
    InsertSymbol(A.X + (B.X - A.X) * Ratio, A.Y + (B.Y - A.Y) * Ratio, Direction);
    NextPosition := Position + Period;
    if NextPosition <= Position then exit;
    Position := NextPosition;
   end;
  end;
 end;
begin
 if (Line = nil) or (Line.Structura = nil) or (FVertices.Count < 2) then exit;
 if IsNan(Scale) or IsInfinite(Scale) or (Scale = 0) then Scale := 1;
 if Scale < 0 then begin
  Scale := Abs(Scale);
  if (Map.Selector <> nil) and (Map.Selector.GetScale > 0) then Scale := Map.Selector.GeoDist(Scale);
 end;
 Color := DXFColor(Twig.Color);
 for PartIndex := 0 to Line.Structura.Count - 1 do begin
  Part := Line.Structura[PartIndex];
  if (Part = nil) or (Part.BitOf <> bt_Custom) or IsNan(Part.Param2) or IsInfinite(Part.Param2) then continue;
  Sign := nil;
  if (Line.Points <> nil) and (PartIndex < Line.Points.Count) then Sign := Line.Points[PartIndex];
  if (Sign = nil) or (Sign = @ZnakNil) then begin
   if (Map.Selector = nil) or (Map.Selector.GPointCol = nil) or IsNan(Part.Param4) or (Abs(Part.Param4) > High(SmallInt)) then continue;
   Index := SearchThis(Map.Selector.GPointCol, Round(Part.Param4));
   if Index < 0 then continue;
   Sign := Map.Selector.GPointCol[Index];
  end;
  Name := SignBlockName(TPoint_Sign(Sign));
  if Name = '' then continue;
  if (Part.Param7 = 1) or (Part.Param6 = 1) or (Part.Param6 = 2) or (Part.DrawState and ls_OnlyInDot <> 0) then InsertAtSegments
  else InsertRepeated;
 end;
end;

procedure TDXFWriter.WriteLot(Map: TForm2; Lot: TLot; const Layer: String; OriginX, OriginY: Double);
var
 I, J, Color, PrevColor: Integer;
 Twig: TTwig;
 LotLine, TwigLine: Lines3.TGeoLine;
 LineType: String;
 Scale, LineScale, Width, PrevWidth: Double;
 Stroke: TList<TDXFVertex>;
 FirstVertex: TDXFVertex;
 Connected, Disconnected, Reverse, Split: Boolean;
begin
 if (Lot.Coord = nil) or (Lot.Coord.Count = 0) then exit;
 LotLine := nil;
 if Lot.ClassHandle <> nil then LotLine := FindDXFLine(Map, Lot.CsLineZnak);
 LineType := LineTypeFor(LotLine);
 Scale := Lot.CsKoef;
 LineScale := Scale;
 if IsNan(LineScale) or IsInfinite(LineScale) or (LineScale <= 0) then LineScale := 1;
 if Lot.Coord.Count = 1 then begin
  Twig := Lot.GetTwig(Map.Twigs, 0);
  if (Twig is TTwigCircle) and (TTwigCircle(Twig).Radius > 0) then begin
   WriteLotCircle(TTwigCircle(Twig), Lot, Layer, LineType, OriginX, OriginY, LineScale);
   TwigLine := FindDXFLine(Map, Twig.UZnak);
   if TwigLine = nil then TwigLine := LotLine;
   if TwigLine <> nil then begin
    ReadTwigVertices(Twig, False, OriginX, OriginY);
    WriteLineSymbols(Map, TwigLine, Twig, False, Layer, Scale);
   end;
   exit;
  end;
 end;
 WriteLotFill(Map, Lot, Layer, OriginX, OriginY);
 Stroke := TList<TDXFVertex>.Create;
 try
  PrevColor := -1;
  PrevWidth := 0;
  Split := False;
  Disconnected := False;
  for I := 0 to Lot.Coord.Count - 1 do begin
   Twig := Lot.GetTwig(Map.Twigs, I);
   if Twig = nil then continue;
   Reverse := TLong(Lot.Coord[I]).Num < 0;
   ReadTwigVertices(Twig, Reverse, OriginX, OriginY);
   if FVertices.Count < 2 then continue;
   TwigLine := FindDXFLine(Map, Twig.UZnak);
   if TwigLine = nil then TwigLine := LotLine;
   WriteLineSymbols(Map, TwigLine, Twig, Reverse, Layer, Scale);
   Color := DXFColor(Twig.Color);
   Width := TwigWidth(Twig);
   J := 0;
   if Stroke.Count = 0 then FirstVertex := FVertices.First
   else begin
    Connected := SameVertex(Stroke.Last, FVertices.First);
    if (Color = PrevColor) and (Width = PrevWidth) and Connected then J := 1
    else begin
     WritePolyline(Stroke, Layer, LineType, False, LineScale, PrevColor, PrevWidth);
     Stroke.Clear;
     Split := True;
     Disconnected := Disconnected or not Connected;
    end;
   end;
   while J < FVertices.Count do begin
    Stroke.Add(FVertices[J]);
    Inc(J);
   end;
   PrevColor := Color;
   PrevWidth := Width;
  end;
  if (Lot.TypeLot <> 1) and Split and not Disconnected and not SameVertex(Stroke.Last, FirstVertex) then Stroke.Add(FirstVertex);
  WritePolyline(Stroke, Layer, LineType, (Lot.TypeLot <> 1) and not Split, LineScale, PrevColor, PrevWidth);
 finally
  Stroke.Free;
 end;
end;

function TDXFWriter.TextStyleFor(const FontFamily: String): String;
begin
 if FTextStyles.TryGetValue(FontFamily, Result) then exit;
 Result := 'GMF_TEXT_' + IntToStr(FTextStyles.Count + 1);
 FTextStyles.Add(FontFamily, Result);
end;

procedure TDXFWriter.WriteText(const Layer, Value: String; X, Y, Z, Height, Angle, Width, AlignX, AlignY: Double; const FontFamily: String; Bold, Italic, Underline: Boolean; Color: Integer);
var
 S, Family, Style: String;
 SinA, CosA: Double;
begin
 if Trim(Value) = '' then exit;
 S := Value.Replace('\', '\\').Replace('{', '\{').Replace('}', '\}');
 S := S.Replace(#13#10, '\P').Replace(#10, '\P').Replace(#13, '\P');
 if Width > 0 then
  if Width <> 1 then S := '\W' + FloatToStr(Width, TFormatSettings.Invariant) + ';' + S;
 Family := NormalizeSkiaFontFamilyName(FontFamily);
 if Family = '' then Family := 'Arial';
 Style := TextStyleFor(Family);
 Family := Family.Replace('\', '').Replace('|', '').Replace(';', '').Replace('{', '').Replace('}', '');
 S := '\f' + Family + '|b' + IntToStr(Ord(Bold)) + '|i' + IntToStr(Ord(Italic)) + ';' + S;
 if Underline then S := '\L' + S + '\l';
 BeginEntity('MTEXT', Layer, 'AcDbMText', '', 1, Color);
 Pair(7, Style);
 Height := Abs(Height);
 if Height = 0 then Height := 1;
 // MTEXT не имеет привязки к базовой линии. Сдвигаем точку к верху текста.
 if AlignY < 0 then begin
  SinCos(Angle, SinA, CosA);
  X := X + Height * SinA;
  Y := Y - Height * CosA;
  AlignY := 0;
 end;
 XY(10, X, Y);
 Pair(30, Z);
 Pair(40, Height);
 Pair(71, 1 + EnsureRange(Round(AlignX * 2), 0, 2) + 3 * EnsureRange(Round(AlignY * 2), 0, 2));
 Pair(50, -RadToDeg(Angle));
 S := CodePageText(S);
 while Length(S) > 200 do begin
  Pair(3, Copy(S, 1, 200));
  Delete(S, 1, 200);
 end;
 Pair(1, S);
end;

function TDXFWriter.BlockName(Map: TForm2; Point: TPointDot; out ScaleX, ScaleY: Double): String;
var
 Block: TGeoBlock;
 Index: Integer;
 Name: String;
begin
 Result := '';
 ScaleX := 1;
 ScaleY := 1;
 if Point.userObj is TGeoBlock then begin
  Block := TGeoBlock(Point.userObj);
  Name := String(Block.Name);
  if (Block.TwgForm = nil) and (Map.Twigs.BlockList <> nil) then Block := Map.Twigs.BlockList.BlockByName(Block.Name, Index);
  if (Block = nil) or (Block.TwgForm = nil) then exit;
  if Point.XKoef > 0 then ScaleX := Point.XKoef;
  if Point.YKoef > 0 then ScaleY := Point.YKoef else ScaleY := ScaleX;
  Result := DefineBlock(Block, Name);
 end else begin
  if (Point.userObj <> nil) or (Map.Selector = nil) or (Map.Selector.GPointCol = nil) or (Point.What = -1) then exit;
  Index := SearchThis(Map.Selector.GPointCol, Abs(Point.What));
  if Index < 0 then exit;
  if Point.Koef > 0 then ScaleX := Point.Koef;
  ScaleY := ScaleX;
  Result := SignBlockName(Map.Selector.GPointCol[Index]);
 end;
end;

function TDXFWriter.SignBlockName(Sign: TPoint_Sign): String;
begin
 if (Sign = nil) or (Sign.MethodCol = nil) or (Sign.MethodCol.Count = 0) then exit('');
 Result := DefineBlock(Sign, String(PAnsiChar(@Sign.MyNameIs[0])));
end;

function TDXFWriter.DefineBlock(Key: TObject; const Name: String): String;
var
 Block: TGeoBlock;
 PreviousOut, Definition: TStringBuilder;
 PreviousOwner: String;
 PreviousSignWriter: TDXFWriter;
 PreviousVertices: TList<TDXFVertex>;
 Geometry: TGeometryEvents;
begin
 if FBlockNames.TryGetValue(Key, Result) then exit;
 Result := 'GMF_' + IntToStr(FBlockNames.Count + 1) + '_' + CleanName(Name);
 FBlockNames.Add(Key, Result);
 Definition := TStringBuilder.Create;
 PreviousOut := FOut;
 PreviousOwner := FOwnerHandle;
 FOut := Definition;
 try
  FOwnerHandle := NewHandle;
  FBlockRecords.Add(Result, FOwnerHandle);
  BeginBlock(Result);
  if Key is TGeoBlock then begin
   Block := TGeoBlock(Key);
   WriteMap(Block.TwgForm, True, Block.X + Block.TwgForm.XXMin, Block.Y + Block.TwgForm.YYMin);
  end else begin
   PreviousVertices := FVertices;
   FVertices := TList<TDXFVertex>.Create;
   PreviousSignWriter := SignWriter;
   SignWriter := Self;
   try
    Geometry := TGeometryEvents.Create(Ord(TPoint_Sign(Key).BkColor), SignPolyline, SignText);
    try
     TPoint_Sign(Key).DrawTo(Geometry);
    finally
     Geometry.Free;
    end;
   finally
    SignWriter := PreviousSignWriter;
    FVertices.Free;
    FVertices := PreviousVertices;
   end;
  end;
  BeginEntity('ENDBLK', '0', 'AcDbBlockEnd');
  FBlocks.Append(Definition.ToString);
 finally
  FOut := PreviousOut;
  FOwnerHandle := PreviousOwner;
  Definition.Free;
 end;
end;

procedure TDXFWriter.WriteInsert(const Layer, Name: String; X, Y, Z, ScaleX, ScaleY, Angle: Double; Color: Integer);
begin
 BeginEntity('INSERT', Layer, 'AcDbBlockReference', '', 1, Color);
 Pair(2, Name);
 XY(10, X, Y);
 Pair(30, Z);
 Pair(41, ScaleX);
 Pair(42, ScaleY);
 Pair(50, -RadToDeg(Angle));
end;

procedure TDXFWriter.WritePointLabels(Point: TPointDot; const Layer: String; OriginX, OriginY, Scale: Double);
var
 Manager: TTextManager;
 Caption: TDWG_Text;
 Params: TTextParams;
 Font: TFontViewEx;
 FontFamily: String;
 FontIndex, I: Integer;
 X, Y, Dx, Dy, SinA, CosA, Height, AlignX, AlignY: Double;
begin
 Manager := Point.TextManager;
 if (Manager = nil) or (Manager.FTexts = nil) or (Manager.FValues = nil) then exit;
 SinCos(Point.Ugol, SinA, CosA);
 for I := 0 to Min(Manager.FTexts.Count, Manager.FValues.Count) - 1 do begin
  Caption := Manager.FTexts[I];
  Params := Manager.FValues[I];
  if (Caption = nil) or (Caption.FName = '') or (Params = nil) or (Params.FValue = '') then continue;
  Height := Params.FH;
  if Height < 0 then Height := Caption.FHeight;
  AlignX := Params.AlignX;
  AlignY := Params.AlignY;
  if AlignX = -1 then begin
   AlignX := Caption.FTextAlignX;
   AlignY := Caption.FTextAlignY;
  end;
  Dx := Params.FDx * Scale;
  Dy := Params.FDy * Scale;
  X := Point.XDot - OriginX + Dx * CosA - Dy * SinA;
  Y := Point.YDot - OriginY + Dx * SinA + Dy * CosA;
  FontFamily := String(Caption.FFntName);
  FontIndex := Params.tmFontIndex;
  if FontIndex < 0 then FontIndex := Caption.OldFontIndex;
  if (DWGText.FontCol <> nil) and (FontIndex >= 0) and (FontIndex < DWGText.FontCol.Count) then begin
   Font := DWGText.FontCol[FontIndex];
   if Font <> nil then FontFamily := String(Font.FontName);
  end;
  WriteText(Layer, String(Params.FValue), X, Y, SafeZ(Point.Z), Height * Scale, Point.Ugol - DegToRad(Params.FUgol), 1, AlignX, AlignY, FontFamily, Params.FAttr and tpBold <> 0, Params.FAttr and tpItalic <> 0, Params.FAttr and tpUnderline <> 0);
 end;
end;

procedure TDXFWriter.WritePoint(Map: TForm2; Obj: TObject; const Layer: String; OriginX, OriginY: Double);
var
 Point: TPointDot;
 Dot: TDot;
 Caption: TDotText;
 Font: TEFont;
 FontView: TFontViewEx;
 Name: String;
 ScaleX, ScaleY, AlignX, AlignY: Double;
begin
 if Obj is TDotText then begin
  Caption := TDotText(Obj);
  if Caption.Text = nil then exit;
  FontView := Caption.Text.FontView;
  if (FontView = nil) and (Map.FontColEx <> nil) and (Caption.Text.FontIndex >= 0) and (Caption.Text.FontIndex < Map.FontColEx.Count) then FontView := Map.FontColEx[Caption.Text.FontIndex];
  Name := '';
  if FontView <> nil then Name := String(FontView.FontName);
  AlignX := 0;
  AlignY := -1;
  Caption.Text.GetXPYP(AlignX, AlignY);
  WriteText(Layer, String(Caption.Text.Text), Caption.XDot - OriginX, Caption.YDot - OriginY, SafeZ(Caption.Z), Caption.Text.Height, Caption.Ugol, Caption.XKoef, AlignX, AlignY, Name, (FontView <> nil) and (FontView.Bl <> 0), (FontView <> nil) and (FontView.It <> 0), (FontView <> nil) and (FontView.Un <> 0));
  exit;
 end;
 if Obj is TEFont then begin
  Font := TEFont(Obj);
  Name := '';
  if Font.FontView <> nil then Name := String(Font.FontView.FontName);
  if Font.Named <> nil then WriteText(Layer, String(Font.Named), Font.XF - OriginX, Font.YF - OriginY, 0, Font.Hf, -Font.UgolRotate * Pi / 1800, Font.Wf, 0, -1, Name, Font.Bl <> 0, Font.It <> 0, Font.Un <> 0);
  exit;
 end;
 if not (Obj is TDot) then exit;
 Dot := TDot(Obj);
 if (IsNan(Dot.XDot) or IsInfinite(Dot.XDot) or IsNan(Dot.YDot) or IsInfinite(Dot.YDot)) then exit;
 if Obj is TPointDot then begin
  Point := TPointDot(Obj);
  Name := BlockName(Map, Point, ScaleX, ScaleY);
  if Name <> '' then begin
   WriteInsert(Layer, Name, Point.XDot - OriginX, Point.YDot - OriginY, SafeZ(Point.Z), ScaleX, ScaleY, Point.Ugol);
   if not (Point.userObj is TGeoBlock) then WritePointLabels(Point, Layer, OriginX, OriginY, ScaleX);
   exit;
  end;
 end;
 BeginEntity('POINT', Layer, 'AcDbPoint');
 XY(10, Dot.XDot - OriginX, Dot.YDot - OriginY);
 Pair(30, SafeZ(Dot.Z));
end;

procedure TDXFWriter.WriteMap(Map: TForm2; InBlock: Boolean; OriginX, OriginY: Double);
var
 I, J: Integer;
 B: Byte;
 Lot: TLot;
 Twig: TTwig;
 Obj: TObject;
 Layer: TResource;
 Name: String;
 UsedTwigs: TDictionary<TTwig, Byte>;
 IncludeLot: Boolean;
begin
 if (Map = nil) or (Map.Twigs = nil) then exit;
 UsedTwigs := TDictionary<TTwig, Byte>.Create;
 try
  for I := 0 to Map.Twigs.LotsLarge.Count - 1 do begin
   Lot := Map.Twigs.LotsLarge[I];
   if (Lot = nil) or (Lot.TypeLot = 254) or (not FCorrectionOnly and (Lot.Closed = 0)) then continue;
   Layer := Lot.ClassHandle;
   if (Layer = nil) and (Map.LayerTable <> nil) then Layer := Map.LayerTable.SearchLayer(Lot.ClassCode);
   IncludeLot := InBlock or AcceptLayer(Layer);
   if (not FCorrectionOnly or IncludeLot) and (Lot.Coord <> nil) then
    for J := 0 to Lot.Coord.Count - 1 do begin
     Twig := Lot.GetTwig(Map.Twigs, J);
     if Twig <> nil then UsedTwigs.AddOrSetValue(Twig, 0);
    end;
   if not IncludeLot then continue;
   if InBlock then Name := '0' else Name := LayerName(Layer);
   WriteLot(Map, Lot, Name, OriginX, OriginY);
  end;
  //
  for I := 1 to Map.Twigs.TwigsLarge.Count - 1 do begin
   Twig := Map.Twigs.TAt(I);
   if (Twig = nil) or UsedTwigs.ContainsKey(Twig) or not (Twig is TClassTwig) then continue;
   if (Twig.Closed <> 1) and (not FCorrectionOnly or (Twig.Closed <> 0)) then continue;
   Layer := nil;
   if Map.LayerTable <> nil then Layer := Map.LayerTable.SearchLayer(TClassTwig(Twig).Code);
   if not InBlock and not AcceptLayer(Layer) then continue;
   if InBlock then Name := '0' else Name := LayerName(Layer);
   ReadTwigVertices(Twig, False, OriginX, OriginY);
   WriteLineSymbols(Map, FindDXFLine(Map, Twig.UZnak), Twig, False, Name, Twig.Koef);
   WritePolyline(FVertices, Name, '', False, 1, DXFColor(Twig.Color), TwigWidth(Twig));
  end;
 finally
  UsedTwigs.Free;
 end;
 //
 for I := 0 to Map.Twigs.AnyLarge.Count - 1 do begin
  Obj := Map.Twigs.AAt(I, B);
  Layer := nil;
  if Obj is TPointDot then begin
   if not FCorrectionOnly and TPointDot(Obj).SqlClosed then continue;
   Layer := TPointDot(Obj).ClassHandle;
   if (Layer = nil) and (Map.LayerTable <> nil) then Layer := Map.LayerTable.SearchLayer(TPointDot(Obj).Code);
  end else if Obj is TEFont then begin
   Layer := TEFont(Obj).ClassHandle;
   if (Layer = nil) and (Map.LayerTable <> nil) then Layer := Map.LayerTable.SearchLayer(TEFont(Obj).ClassCode);
  end;
  if not InBlock and not AcceptLayer(Layer) then continue;
  if InBlock then Name := '0' else Name := LayerName(Layer);
  WritePoint(Map, Obj, Name, OriginX, OriginY);
 end;
end;

procedure TDXFWriter.WriteTables(Map: TForm2);
var
 Layer: TPair<TResource, String>;
 Pattern: TDXFLinePattern;
 LineTypeCount: Integer;
 TextStyle, BlockRecord: TPair<String, String>;
 FontFile, DimStyleHandle: String;
 //
 procedure WriteLineType(const Name: String; Dash, Gap: Double);
 begin
  BeginTableRecord('LTYPE', NewHandle, LineTypeTableHandle, 'AcDbLinetypeTableRecord');
  Pair(2, Name);
  Pair(70, 0);
  Pair(3, Name);
  Pair(72, 65);
  if Gap > 0 then begin
   Pair(73, 2);
   Pair(40, Dash + Gap);
   Pair(49, Dash);
   Pair(74, 0);
   Pair(49, -Gap);
   Pair(74, 0);
  end else begin
   Pair(73, 0);
   Pair(40, 0);
  end;
 end;
 //
 procedure WriteLayer(const Name: String; Resource: TResource);
 begin
  BeginTableRecord('LAYER', NewHandle, LayerTableHandle, 'AcDbLayerTableRecord');
  Pair(2, Name);
  Pair(70, 0);
  if FCorrectionOnly then Pair(62, 1) else Pair(62, 7);
  Pair(6, 'CONTINUOUS');
  if FCorrectionOnly then Pair(420, RedRGB)
  else if Resource <> nil then Pair(420, DXFColor(Resource.RGB));
  Pair(370, -3);
  Pair(390, NormalPlotStyleHandle);
 end;
 //
 procedure WriteStyle(const Name, Handle, FontFile: String);
 begin
  BeginTableRecord('STYLE', Handle, StyleTableHandle, 'AcDbTextStyleTableRecord');
  Pair(2, Name);
  Pair(70, 0);
  Pair(40, 0);
  Pair(41, 1);
  Pair(50, 0);
  Pair(71, 0);
  Pair(42, 1);
  Pair(3, FontFile);
  Pair(4, '');
 end;
 //
 procedure WriteBlockRecord(const Name, Handle, LayoutHandle: String);
 begin
  BeginTableRecord('BLOCK_RECORD', Handle, BlockTableHandle, 'AcDbBlockTableRecord');
  Pair(2, Name);
  Pair(340, LayoutHandle);
 end;
 //
 procedure WriteViewport;
 var CenterX, CenterY, Height, MapWidth, MapHeight: Double;
 begin
  CenterX := 0;
  CenterY := 0;
  Height := 100;
  MapWidth := Map.XXMax - Map.XXMin;
  MapHeight := Map.YYMax - Map.YYMin;
  if not IsNan(MapWidth) and not IsInfinite(MapWidth) and not IsNan(MapHeight) and not IsInfinite(MapHeight) and (MapWidth >= 0) and (MapHeight >= 0) then begin
   CenterX := Map.XXMin + MapWidth / 2;
   CenterY := Map.YYMin + MapHeight / 2;
   Height := Max(1.0, Max(MapHeight, MapWidth * 0.75) * 1.1);
  end;
  BeginTable('VPORT', ViewportTableHandle, 1);
  BeginTableRecord('VPORT', NewHandle, ViewportTableHandle, 'AcDbViewportTableRecord');
  Pair(2, '*ACTIVE');
  Pair(70, 0);
  XY(10, 0, 0);
  XY(11, 1, -1);
  XY(12, CenterX, CenterY);
  XY(16, 0, 0);
  Pair(36, 1);
  Pair(40, Height);
  Pair(41, 4 / 3);
  Pair(42, 50);
  Pair(72, 100);
  Pair(0, 'ENDTAB');
 end;
//
begin
 BeginSection('TABLES');
 WriteViewport;
 LineTypeCount := 3;
 for Pattern in FPatterns.Values do
  if Pattern.Name <> '' then Inc(LineTypeCount);
 BeginTable('LTYPE', LineTypeTableHandle, LineTypeCount);
 WriteLineType('BYBLOCK', 0, 0);
 WriteLineType('BYLAYER', 0, 0);
 WriteLineType('CONTINUOUS', 0, 0);
 for Pattern in FPatterns.Values do
  if Pattern.Name <> '' then WriteLineType(Pattern.Name, Pattern.Dash, Pattern.Gap);
 Pair(0, 'ENDTAB');
 BeginTable('LAYER', LayerTableHandle, FLayers.Count + 1);
 WriteLayer('0', nil);
 for Layer in FLayers do WriteLayer(Layer.Value, Layer.Key);
 Pair(0, 'ENDTAB');
 BeginTable('STYLE', StyleTableHandle, FTextStyles.Count + 1);
 WriteStyle('Standard', StandardTextStyleHandle, 'txt.shx');
 for TextStyle in FTextStyles do begin
  FontFile := ExtractFileName(GetRegisteredSkiaFontFile(TextStyle.Key));
  if FontFile = '' then FontFile := TextStyle.Key;
  if SameText(FontFile, 'Arial') then FontFile := 'arial.ttf';
  WriteStyle(TextStyle.Value, NewHandle, FontFile);
 end;
 Pair(0, 'ENDTAB');
 BeginTable('VIEW', ViewTableHandle, 0);
 Pair(0, 'ENDTAB');
 BeginTable('UCS', UCSTableHandle, 0);
 Pair(0, 'ENDTAB');
 BeginTable('APPID', AppIdTableHandle, 1);
 BeginTableRecord('APPID', NewHandle, AppIdTableHandle, 'AcDbRegAppTableRecord');
 Pair(2, 'ACAD');
 Pair(70, 0);
 Pair(0, 'ENDTAB');
 DimStyleHandle := NewHandle;
 BeginTable('DIMSTYLE', DimStyleTableHandle, 1);
 Pair(100, 'AcDbDimStyleTable');
 Pair(71, 1);
 Pair(340, DimStyleHandle);
 BeginTableRecord('DIMSTYLE', DimStyleHandle, DimStyleTableHandle, 'AcDbDimStyleTableRecord');
 Pair(2, 'Standard');
 Pair(70, 0);
 Pair(340, StandardTextStyleHandle);
 Pair(0, 'ENDTAB');
 BeginTable('BLOCK_RECORD', BlockTableHandle, FBlockRecords.Count + 2);
 WriteBlockRecord(ModelBlockName, ModelBlockHandle, ModelLayoutHandle);
 WriteBlockRecord(PaperBlockName, PaperBlockHandle, PaperLayoutHandle);
 for BlockRecord in FBlockRecords do WriteBlockRecord(BlockRecord.Key, BlockRecord.Value, '0');
 Pair(0, 'ENDTAB');
 Pair(0, 'ENDSEC');
end;

procedure TDXFWriter.WriteObjects;
//
 procedure BeginObject(const Kind, Handle, Owner: String);
 begin
  Pair(0, Kind);
  Pair(5, Handle);
  if Owner <> '0' then begin
   Pair(102, '{ACAD_REACTORS');
   Pair(330, Owner);
   Pair(102, '}');
  end;
  Pair(330, Owner);
 end;
 //
 procedure BeginDictionary(const Kind, Handle, Owner: String);
 begin
  BeginObject(Kind, Handle, Owner);
  Pair(100, 'AcDbDictionary');
  Pair(281, 1);
 end;
 //
 procedure DictionaryEntry(const Name, Handle: String);
 begin
  Pair(3, Name);
  Pair(350, Handle);
 end;
 //
 procedure WriteLayout(const Name, Handle, BlockHandle: String; Flags, Order: Integer);
 begin
  BeginObject('LAYOUT', Handle, LayoutDictionaryHandle);
  Pair(100, 'AcDbPlotSettings');
  Pair(1, '');
  Pair(2, 'none_device');
  Pair(4, '');
  Pair(6, '');
  Pair(142, 1);
  Pair(143, 1);
  Pair(70, 0);
  Pair(72, 1);
  Pair(74, 5);
  Pair(147, 1);
  Pair(100, 'AcDbLayout');
  Pair(1, Name);
  Pair(70, Flags);
  Pair(71, Order);
  Pair(10, 0);
  Pair(20, 0);
  Pair(11, 12);
  Pair(21, 9);
  Pair(16, 1);
  Pair(26, 0);
  Pair(36, 0);
  Pair(17, 0);
  Pair(27, 1);
  Pair(37, 0);
  Pair(76, 0);
  Pair(330, BlockHandle);
 end;
//
begin
 BeginSection('OBJECTS');
 BeginDictionary('DICTIONARY', RootDictionaryHandle, '0');
 DictionaryEntry('ACAD_GROUP', GroupDictionaryHandle);
 DictionaryEntry('ACAD_LAYOUT', LayoutDictionaryHandle);
 DictionaryEntry('ACAD_PLOTSTYLENAME', PlotStyleDictionaryHandle);
 BeginDictionary('DICTIONARY', GroupDictionaryHandle, RootDictionaryHandle);
 BeginDictionary('DICTIONARY', LayoutDictionaryHandle, RootDictionaryHandle);
 DictionaryEntry('Model', ModelLayoutHandle);
 DictionaryEntry('Layout1', PaperLayoutHandle);
 BeginDictionary('ACDBDICTIONARYWDFLT', PlotStyleDictionaryHandle, RootDictionaryHandle);
 DictionaryEntry('Normal', NormalPlotStyleHandle);
 Pair(100, 'AcDbDictionaryWithDefault');
 Pair(340, NormalPlotStyleHandle);
 BeginObject('ACDBPLACEHOLDER', NormalPlotStyleHandle, PlotStyleDictionaryHandle);
 WriteLayout('Model', ModelLayoutHandle, ModelBlockHandle, 1, 0);
 WriteLayout('Layout1', PaperLayoutHandle, PaperBlockHandle, 0, 1);
 Pair(0, 'ENDSEC');
end;

function TDXFWriter.Export(Map: TForm2; const FileName: String): Integer;
var
 Header, Document: TStringBuilder;
 Stream: TFileStream;
 Bytes: TBytes;
 Name: String;
 Layer: TResource;
begin
 if (Map = nil) or (Map.Twigs = nil) then raise EArgumentNilException.Create('Map');
 if FCorrectionOnly and (Map.LayerTable <> nil) then
  for Name in CorrectionLayers do begin
   Layer := Map.LayerTable.LayerName[AnsiString(Name)];
   if Layer <> nil then LayerName(Layer);
  end;
 FOut := FEntities;
 FOwnerHandle := ModelBlockHandle;
 WriteMap(Map, False, 0, 0);
 Document := TStringBuilder.Create;
 try
  FOut := Document;
  WriteTables(Map);
  BeginSection('BLOCKS');
  BeginBlock(ModelBlockName);
  BeginEntity('ENDBLK', '0', 'AcDbBlockEnd');
  FOwnerHandle := PaperBlockHandle;
  BeginBlock(PaperBlockName);
  BeginEntity('ENDBLK', '0', 'AcDbBlockEnd');
  Document.Append(FBlocks.ToString);
  Pair(0, 'ENDSEC');
  BeginSection('ENTITIES');
  Document.Append(FEntities.ToString);
  Pair(0, 'ENDSEC');
  WriteObjects;
  Pair(0, 'EOF');
  Header := TStringBuilder.Create;
  try
   FOut := Header;
   BeginSection('HEADER');
   Pair(9, '$ACADVER');
   Pair(1, 'AC1018');
   Pair(9, '$DWGCODEPAGE');
   Pair(3, 'ANSI_1251');
   Pair(9, '$HANDSEED');
   Pair(5, IntToHex(FNextHandle, 1));
   Pair(9, '$INSUNITS');
   Pair(70, 6);
   Pair(0, 'ENDSEC');
   Stream := TFileStream.Create(FileName, fmCreate);
   try
    Bytes := FEncoding.GetBytes(Header.ToString);
    Stream.WriteBuffer(Bytes[0], Length(Bytes));
    Bytes := FEncoding.GetBytes(Document.ToString);
    Stream.WriteBuffer(Bytes[0], Length(Bytes));
   finally
    Stream.Free;
   end;
  finally
   Header.Free;
  end;
 finally
  Document.Free;
 end;
 Result := FEntityCount;
end;

function ExportVisibleLayersToDXF(Map: TForm2; const FileName: String; CorrectionOnly: Boolean): Integer;
var
 Writer: TDXFWriter;
begin
 Writer := TDXFWriter.Create(CorrectionOnly);
 try
  Result := Writer.Export(Map, FileName);
 finally
  Writer.Free;
 end;
end;

end.
