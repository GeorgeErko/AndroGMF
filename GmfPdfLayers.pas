unit GmfPdfLayers;

interface

uses System.Classes, System.Skia, System.Generics.Collections;

type
 TGmfPdfLayers = class
 private
  FLayerIds: TDictionary<TObject, Integer>;
  FNames: TList<String>;
  FRuns: TList<Integer>;
  FPaint: ISkPaint;
 public
  constructor Create;
  destructor Destroy; override;
  procedure Mark(const Canvas: ISkCanvas; Layer: TObject; const Name: String);
  procedure WritePdf(Source, Dest: TStream);
 end;

implementation

uses System.SysUtils, System.Types, System.RegularExpressions, System.ZLib;

const
 Eol = #10;
 // Прямоугольник в координатах страницы. После Skia заменяется на BDC/EMC.
 RunMarker = '.125 .25 .5 .625 re' + Eol + 'f' + Eol;

function PdfBytes(const S: String): TBytes;
var
 I: Integer;
begin
 SetLength(Result, Length(S));
 for I := 1 to Length(S) do Result[I - 1] := Byte(Ord(S[I]));
end;

function PdfString(const Bytes: TBytes): String;
var
 I: Integer;
begin
 SetLength(Result, Length(Bytes));
 for I := 0 to High(Bytes) do Result[I + 1] := Char(Bytes[I]);
end;

function ReadPdfString(S: TStream; Offset: Int64; Count: Integer): String;
var
 Bytes: TBytes;
begin
 if (Count < 0) or (Offset < 0) or (Count > S.Size - Offset) then
  raise EStreamError.Create('Invalid Skia PDF offset');
 SetLength(Bytes, Count);
 S.Position := Offset;
 if Count > 0 then S.ReadBuffer(Bytes[0], Count);
 Result := PdfString(Bytes);
end;

procedure WritePdfString(S: TStream; const Value: String);
var
 Bytes: TBytes;
begin
 Bytes := PdfBytes(Value);
 if Length(Bytes) > 0 then S.WriteBuffer(Bytes[0], Length(Bytes));
end;

function PdfNameString(const Value: String): String;
var
 C: Char;
begin
 Result := '<FEFF';
 for C in Value do Result := Result + IntToHex(Ord(C), 4);
 Result := Result + '>';
end;

constructor TGmfPdfLayers.Create;
begin
 inherited;
 FLayerIds := TDictionary<TObject, Integer>.Create;
 FNames := TList<String>.Create;
 FRuns := TList<Integer>.Create;
 FPaint := TSkPaint.Create;
end;

destructor TGmfPdfLayers.Destroy;
begin
 FRuns.Free;
 FNames.Free;
 FLayerIds.Free;
 inherited;
end;

procedure TGmfPdfLayers.Mark(const Canvas: ISkCanvas; Layer: TObject; const Name: String);
var
 LayerId: Integer;
begin
 LayerId := -1;
 if Layer <> nil then
  if not FLayerIds.TryGetValue(Layer, LayerId) then begin
   LayerId := FNames.Add(Name);
   FLayerIds.Add(Layer, LayerId);
  end;
 if FRuns.Count = 0 then begin
  if LayerId < 0 then exit;
 end else if FRuns.Last = LayerId then exit;
 //
 FRuns.Add(LayerId);
 Canvas.Save;
 try
  Canvas.ResetMatrix;
  Canvas.DrawRect(TRectF.Create(0.125, 0.25, 0.625, 0.875), FPaint);
 finally
  Canvas.Restore;
 end;
end;

procedure TGmfPdfLayers.WritePdf(Source, Dest: TStream);
var
 Tail: String;
 Trailer: String;
 Catalog: String;
 Page: String;
 Content: String;
 ContentDict: String;
 Properties: String;
 Groups: String;
 XRef: Int64;
 NewXRef: Int64;
 Offsets: TMatchCollection;
 NewOffsets: TDictionary<Integer, Int64>;
 NewOffset: Int64;
 TailSize: Integer;
 Match: TMatch;
 RootId: Integer;
 PageId: Integer;
 ContentId: Integer;
 FirstGroup: Integer;
 I: Integer;
 MarkerPos: Integer;
 PrevPos: Integer;
 StreamPos: Integer;
 LayerId: Integer;
 LastLayer: Integer;
 ContentBuilder: TStringBuilder;
 Raw: TBytesStream;
 Decoded: TMemoryStream;
 Zip: TZDecompressionStream;
 Compressed: TMemoryStream;
 Encoder: TZCompressionStream;
 //
 function Number(const S, Pattern: String): Integer;
 var
  M: TMatch;
 begin
  M := TRegEx.Match(S, Pattern);
  if not M.Success then raise EStreamError.Create('Unexpected Skia PDF structure');
  Result := StrToInt(M.Groups[1].Value);
 end;
 //
 function ReadObject(Id: Integer): String;
 var
  Offset: Int64;
  Limit: Int64;
  J: Integer;
 begin
  if (Id <= 0) or (Id >= Offsets.Count) then
   raise EStreamError.Create('Invalid Skia PDF object number');
  Offset := StrToInt64(Offsets[Id].Groups[1].Value);
  Limit := XRef;
  for J := 1 to Offsets.Count - 1 do begin
   if J = Id then continue;
   if (StrToInt64(Offsets[J].Groups[1].Value) > Offset) and
      (StrToInt64(Offsets[J].Groups[1].Value) < Limit) then
    Limit := StrToInt64(Offsets[J].Groups[1].Value);
  end;
  Result := ReadPdfString(Source, Offset, Limit - Offset);
  if not Result.StartsWith(IntToStr(Id) + ' 0 obj' + Eol) or
     not Result.TrimRight.EndsWith('endobj') then
   raise EStreamError.Create('Invalid Skia PDF object');
  Result := Result.TrimRight;
  Result := Copy(Result, Pos(Eol, Result) + 1, Length(Result));
  SetLength(Result, Length(Result) - Length('endobj'));
 end;
 //
 procedure WriteObject(Id: Integer; const Body: String);
 begin
  NewOffsets.Add(Id, Dest.Position);
  WritePdfString(Dest, IntToStr(Id) + ' 0 obj' + Eol + Body + Eol + 'endobj' + Eol);
 end;
begin
 Source.Position := 0;
 if FRuns.Count = 0 then begin
  Dest.CopyFrom(Source, Source.Size);
  exit;
 end;
 //
 TailSize := 1024;
 if Source.Size < TailSize then TailSize := Source.Size;
 Tail := ReadPdfString(Source, Source.Size - TailSize, TailSize);
 XRef := Number(Tail, 'startxref\s+(\d+)\s+%%EOF\s*$');
 Tail := ReadPdfString(Source, XRef, Source.Size - XRef);
 Offsets := TRegEx.Matches(Tail, '(?m)^(\d{10}) \d{5} [nf] ');
 Match := TRegEx.Match(Tail, '(?s)^xref\s+0\s+(\d+)\s.*?trailer\s*<<(.*?)>>\s*startxref');
 if not Match.Success then raise EStreamError.Create('Unsupported Skia PDF xref');
 Trailer := Match.Groups[2].Value;
 FirstGroup := StrToInt(Match.Groups[1].Value);
 if FirstGroup <> Offsets.Count then raise EStreamError.Create('Incomplete Skia PDF xref');
 RootId := Number(Trailer, '/Root\s+(\d+)\s+0\s+R');
 Catalog := ReadObject(RootId);
 PageId := Number(ReadObject(Number(Catalog, '/Pages\s+(\d+)\s+0\s+R')),
  '/Kids\s*\[\s*(\d+)\s+0\s+R\s*\]');
 Page := ReadObject(PageId);
 ContentId := Number(Page, '/Contents\s+(\d+)\s+0\s+R');
 Content := ReadObject(ContentId);
 StreamPos := Pos('stream' + Eol, Content);
 if StreamPos = 0 then raise EStreamError.Create('Missing Skia PDF content stream');
 ContentDict := Copy(Content, 1, StreamPos - 1);
 Content := Copy(Content, StreamPos + Length('stream' + Eol), Number(ContentDict, '/Length\s+(\d+)'));
 if Pos('/FlateDecode', ContentDict) > 0 then begin
  Raw := TBytesStream.Create(PdfBytes(Content));
  try
   Decoded := TMemoryStream.Create;
   try
    Zip := TZDecompressionStream.Create(Raw);
    try
     Decoded.CopyFrom(Zip, 0);
    finally
     Zip.Free;
    end;
    Content := ReadPdfString(Decoded, 0, Decoded.Size);
   finally
    Decoded.Free;
   end;
  finally
   Raw.Free;
  end;
 end else if Pos('/Filter', ContentDict) > 0 then
  raise EStreamError.Create('Unsupported Skia PDF content encoding');
 //
 ContentBuilder := TStringBuilder.Create;
 try
  PrevPos := 1;
  LastLayer := -1;
  for LayerId in FRuns do begin
   MarkerPos := Pos(RunMarker, Content, PrevPos);
   if MarkerPos = 0 then raise EStreamError.Create('Missing PDF layer marker');
   ContentBuilder.Append(Copy(Content, PrevPos, MarkerPos - PrevPos));
   if LastLayer >= 0 then ContentBuilder.Append('EMC' + Eol);
   if LayerId >= 0 then
    ContentBuilder.Append('/OC /GMFL' + IntToStr(LayerId) + ' BDC' + Eol);
   LastLayer := LayerId;
   PrevPos := MarkerPos + Length(RunMarker);
  end;
  if Pos(RunMarker, Content, PrevPos) > 0 then
   raise EStreamError.Create('Unexpected PDF layer marker');
  ContentBuilder.Append(Copy(Content, PrevPos, MaxInt));
  if LastLayer >= 0 then ContentBuilder.Append(Eol + 'EMC' + Eol);
  Content := ContentBuilder.ToString;
 finally
  ContentBuilder.Free;
 end;
 //
 Properties := '';
 Groups := '';
 for I := 0 to FNames.Count - 1 do begin
  Properties := Properties + '/GMFL' + IntToStr(I) + ' ' + IntToStr(FirstGroup + I) + ' 0 R ';
  Groups := Groups + IntToStr(FirstGroup + I) + ' 0 R ';
 end;
 Match := TRegEx.Match(Page, '/Resources\s*<<');
 if not Match.Success then raise EStreamError.Create('Missing Skia PDF page resources');
 Insert('/Properties <<' + Properties + '>>' + Eol, Page, Match.Index + Match.Length);
 Insert('/OCProperties <</OCGs [' + Groups + ']/D <</Order [' + Groups + ']>>>>' + Eol,
  Catalog, Pos('<<', Catalog) + 2);
 //
 NewOffsets := TDictionary<Integer, Int64>.Create;
 try
  Source.Position := 8;
  WritePdfString(Dest, '%PDF-1.5');
  Dest.CopyFrom(Source, Source.Size - Source.Position);
  WritePdfString(Dest, Eol);
  WriteObject(RootId, Catalog);
  WriteObject(PageId, Page);
  Compressed := TMemoryStream.Create;
  try
   Encoder := TZCompressionStream.Create(Compressed);
   try
    WritePdfString(Encoder, Content);
   finally
    Encoder.Free;
   end;
   WriteObject(ContentId, '<</Filter /FlateDecode /Length ' + IntToStr(Compressed.Size) +
    '>> stream' + Eol + ReadPdfString(Compressed, 0, Compressed.Size) + Eol + 'endstream');
  finally
   Compressed.Free;
  end;
  for I := 0 to FNames.Count - 1 do
   WriteObject(FirstGroup + I, '<</Type /OCG /Name ' + PdfNameString(FNames[I]) + '>>');
  NewXRef := Dest.Position;
  WritePdfString(Dest, 'xref' + Eol);
  for I := 1 to FirstGroup + FNames.Count - 1 do
   if NewOffsets.TryGetValue(I, NewOffset) then
    WritePdfString(Dest, IntToStr(I) + ' 1' + Eol + Format('%.10d 00000 n ', [NewOffset]) + Eol);
  Trailer := TRegEx.Replace(Trailer, '/Size\s+\d+', '/Size ' + IntToStr(FirstGroup + FNames.Count));
  WritePdfString(Dest, 'trailer' + Eol + '<<' + Trailer + '/Prev ' + IntToStr(XRef) + '>>' + Eol +
   'startxref' + Eol + IntToStr(NewXRef) + Eol + '%%EOF' + Eol);
 finally
  NewOffsets.Free;
 end;
end;

end.
