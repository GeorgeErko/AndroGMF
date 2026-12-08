unit ogcRegistry;

interface

uses
 System.Classes, System.SysUtils, System.UITypes;

type
 TogsRegValueType = (rvtNone, rvtInt, rvtFloat, rvtBool, rvtString, rvtColor, rvtBinary);

 TogsRegItem = class
 private
  fKey: AnsiString;
  fValueType: TogsRegValueType;
  fIntValue: Integer;
  fFloatValue: Double;
  fBoolValue: Boolean;
  fStrValue: RawByteString;
  fColorValue: TColor;
  fBytes: TBytes;
 public
  constructor Create(const Key_: AnsiString);

  procedure SetInt(Value: Integer);
  procedure SetFloat(Value: Double);
  procedure SetBool(Value: Boolean);
  procedure SetStr(const Value: RawByteString);
  procedure SetColor(Value: TColor);
  procedure SetBytes(const Value: TBytes);

  function GetInt(Default: Integer = 0): Integer;
  function GetFloat(Default: Double = 0): Double;
  function GetBool(Default: Boolean = False): Boolean;
  function GetStr(const Default: RawByteString = ''): RawByteString;
  function GetColor(Default: TColor = 0): TColor;
  function GetBytes: TBytes;

  procedure SaveToStream(Stream: TStream);
  class function LoadFromStream(Stream: TStream): TogsRegItem;

  property Key: AnsiString read fKey;
  property ValueType: TogsRegValueType read fValueType;
 end;

 TogsVarRegistry = class
 private
  fItems: TStringList;
  function GetCount: Integer;
  function GetItemByIndex(Index: Integer): TogsRegItem;
  function FindIndex(const Key: AnsiString): Integer;
  function RequireItem(const Key: AnsiString): TogsRegItem;
 public
  constructor Create;
  destructor Destroy; override;

  procedure Clear;
  function Exists(const Key: AnsiString): Boolean;
  procedure Delete(const Key: AnsiString);

  function GetItem(const Key: AnsiString): TogsRegItem;
  procedure DeleteByPrefix(const Prefix: AnsiString);

  procedure SetInt(const Key: AnsiString; Value: Integer);
  procedure SetFloat(const Key: AnsiString; Value: Double);
  procedure SetBool(const Key: AnsiString; Value: Boolean);
  procedure SetStr(const Key: AnsiString; const Value: RawByteString);
  procedure SetColor(const Key: AnsiString; Value: TColor);
  procedure SetBytes(const Key: AnsiString; const Value: TBytes);

  function GetInt(const Key: AnsiString; Default: Integer = 0): Integer;
  function GetFloat(const Key: AnsiString; Default: Double = 0): Double;
  function GetBool(const Key: AnsiString; Default: Boolean = False): Boolean;
  function GetStr(const Key: AnsiString; const Default: RawByteString = ''): RawByteString;
  function GetColor(const Key: AnsiString; Default: TColor = 0): TColor;
  function GetBytes(const Key: AnsiString): TBytes;

  procedure EnumSubKeys(const Prefix: AnsiString; List: TStrings);

  procedure SaveToStream(Stream: TStream);
  procedure LoadFromStream(Stream: TStream);

  procedure SaveToFile(const FileName: String);
  procedure LoadFromFile(const FileName: String);

  property Count: Integer read GetCount;
  property Items[Index: Integer]: TogsRegItem read GetItemByIndex;
 end;

implementation

const
 OGS_REGISTRY_LEGACY_VERSION: Byte = 1;
 OGS_REGISTRY_VERSION: Byte = 2;

function ReadByte(Stream: TStream): Byte;
begin
 Stream.ReadBuffer(Result, SizeOf(Result));
end;

function ReadInt(Stream: TStream): Integer;
begin
 Stream.ReadBuffer(Result, SizeOf(Result));
end;

procedure WriteByte(Stream: TStream; Value: Byte);
begin
 Stream.WriteBuffer(Value, SizeOf(Value));
end;

procedure WriteInt(Stream: TStream; Value: Integer);
begin
 Stream.WriteBuffer(Value, SizeOf(Value));
end;

procedure ReadString(Stream: TStream; var Value: RawByteString);
var Size: Integer;
begin
 Size := ReadInt(Stream);
 if (Size < 0) or (Size > Stream.Size - Stream.Position) then raise EReadError.Create('Invalid registry string length');
 SetLength(Value, Size);
 if Size > 0 then Stream.ReadBuffer(Value[1], Size);
end;

procedure WriteString(Stream: TStream; const Value: RawByteString);
begin
 WriteInt(Stream, Length(Value));
 if Value <> '' then Stream.WriteBuffer(Value[1], Length(Value));
end;

{ TogsRegItem }

constructor TogsRegItem.Create(const Key_: AnsiString);
begin
 inherited Create;
 fKey := Key_;
 fValueType := rvtNone;
 fIntValue := 0;
 fFloatValue := 0;
 fBoolValue := False;
 fStrValue := '';
 fColorValue := 0;
end;

procedure TogsRegItem.SetInt(Value: Integer);
begin
 fBytes := nil;
 fValueType := rvtInt;
 fIntValue := Value;
end;

procedure TogsRegItem.SetFloat(Value: Double);
begin
 fBytes := nil;
 fValueType := rvtFloat;
 fFloatValue := Value;
end;

procedure TogsRegItem.SetBool(Value: Boolean);
begin
 fBytes := nil;
 fValueType := rvtBool;
 fBoolValue := Value;
end;

procedure TogsRegItem.SetStr(const Value: RawByteString);
begin
 fBytes := nil;
 fValueType := rvtString;
 fStrValue := Value;
end;

procedure TogsRegItem.SetColor(Value: TColor);
begin
 fBytes := nil;
 fValueType := rvtColor;
 fColorValue := Value;
end;

procedure TogsRegItem.SetBytes(const Value: TBytes);
begin
 fBytes := Copy(Value);
 fValueType := rvtBinary;
end;

function TogsRegItem.GetInt(Default: Integer): Integer;
begin
 if fValueType = rvtInt then Result := fIntValue else Result := Default;
end;

function TogsRegItem.GetFloat(Default: Double): Double;
begin
 if fValueType = rvtFloat then Result := fFloatValue else Result := Default;
end;

function TogsRegItem.GetBool(Default: Boolean): Boolean;
begin
 if fValueType = rvtBool then Result := fBoolValue else Result := Default;
end;

function TogsRegItem.GetStr(const Default: RawByteString): RawByteString;
begin
 if fValueType = rvtString then Result := fStrValue else Result := Default;
end;

function TogsRegItem.GetColor(Default: TColor): TColor;
begin
 if fValueType = rvtColor then Result := fColorValue else Result := Default;
end;

function TogsRegItem.GetBytes: TBytes;
begin
 if fValueType = rvtBinary then Result := Copy(fBytes) else Result := nil;
end;

procedure TogsRegItem.SaveToStream(Stream: TStream);
var
 v: Byte;
 s: RawByteString;
 c: Integer;
begin
 if Stream = nil then Exit;

 s := fKey;
 WriteString(Stream, s);

 v := Ord(fValueType);
 WriteByte(Stream, v);

 case fValueType of
  rvtNone: ;
  rvtInt: WriteInt(Stream, fIntValue);
  rvtFloat: Stream.WriteBuffer(fFloatValue, SizeOf(fFloatValue));
  rvtBool: begin
   if fBoolValue then WriteByte(Stream, 1) else WriteByte(Stream, 0);
  end;
  rvtString: begin
   s := fStrValue;
   WriteString(Stream, s);
  end;
  rvtColor: begin
   c := Integer(fColorValue);
   WriteInt(Stream, c);
  end;
  rvtBinary: begin
   if Length(fBytes) > MaxInt then raise EWriteError.Create('Registry binary value exceeds the format limit');
   WriteInt(Stream, Length(fBytes));
   if Length(fBytes) > 0 then Stream.WriteBuffer(fBytes[0], Length(fBytes));
  end;
 end;
end;

class function TogsRegItem.LoadFromStream(Stream: TStream): TogsRegItem;
var
 s: RawByteString;
 vt: Byte;
 b: Byte;
 c: Integer;
 f: Double;
 i: Integer;
begin
 Result := nil;
 if Stream = nil then Exit;

 ReadString(Stream, s);
 Result := TogsRegItem.Create(AnsiString(s));
 try
  vt := ReadByte(Stream);
  if vt > Ord(High(TogsRegValueType)) then raise EReadError.Create('Invalid registry value type');
  Result.fValueType := TogsRegValueType(vt);
  case Result.fValueType of
   rvtNone: ;
   rvtInt: begin
    i := ReadInt(Stream);
    Result.fIntValue := i;
   end;
   rvtFloat: begin
    Stream.ReadBuffer(f, SizeOf(f));
    Result.fFloatValue := f;
   end;
   rvtBool: begin
    b := ReadByte(Stream);
    Result.fBoolValue := b <> 0;
   end;
   rvtString: begin
    ReadString(Stream, s);
    Result.fStrValue := s;
   end;
   rvtColor: begin
    c := ReadInt(Stream);
    Result.fColorValue := TColor(c);
   end;
   rvtBinary: begin
    i := ReadInt(Stream);
    if (i < 0) or (i > Stream.Size - Stream.Position) then raise EReadError.Create('Invalid registry binary length');
    SetLength(Result.fBytes, i);
    if i > 0 then Stream.ReadBuffer(Result.fBytes[0], i);
   end;
  end;
 except
  Result.Free;
  raise;
 end;
end;

{ TogsVarRegistry }

constructor TogsVarRegistry.Create;
begin
 inherited Create;
 fItems := TStringList.Create;
 fItems.Sorted := True;
 fItems.Duplicates := dupIgnore;
end;

destructor TogsVarRegistry.Destroy;
var
 i: Integer;
begin
 if fItems <> nil then
 begin
  for i := 0 to fItems.Count - 1 do
   TObject(fItems.Objects[i]).Free;
  FreeAndNil(fItems);
 end;
 inherited Destroy;
end;

function TogsVarRegistry.GetCount: Integer;
begin
 if fItems <> nil then Result := fItems.Count else Result := 0;
end;

function TogsVarRegistry.GetItemByIndex(Index: Integer): TogsRegItem;
begin
 Result := nil;
 if (fItems = nil) or (Index < 0) or (Index >= fItems.Count) then Exit;
 Result := TogsRegItem(fItems.Objects[Index]);
end;

function TogsVarRegistry.FindIndex(const Key: AnsiString): Integer;
begin
 if fItems = nil then Exit(-1);
 if not fItems.Find(Key, Result) then Result := -1;
end;

function TogsVarRegistry.RequireItem(const Key: AnsiString): TogsRegItem;
var
 idx: Integer;
begin
 idx := FindIndex(Key);
 if idx >= 0 then Exit(TogsRegItem(fItems.Objects[idx]));

 Result := TogsRegItem.Create(Key);
 fItems.AddObject(Key, Result);
end;

procedure TogsVarRegistry.Clear;
var
 i: Integer;
begin
 if fItems = nil then Exit;
 for i := 0 to fItems.Count - 1 do
  TObject(fItems.Objects[i]).Free;
 fItems.Clear;
end;

function TogsVarRegistry.Exists(const Key: AnsiString): Boolean;
begin
 Result := FindIndex(Key) >= 0;
end;

procedure TogsVarRegistry.Delete(const Key: AnsiString);
var
 idx: Integer;
 obj: TObject;
begin
 if fItems = nil then Exit;
 idx := FindIndex(Key);
 if idx < 0 then Exit;
 obj := fItems.Objects[idx];
 fItems.Delete(idx);
 obj.Free;
end;

function TogsVarRegistry.GetItem(const Key: AnsiString): TogsRegItem;
var
 idx: Integer;
begin
 Result := nil;
 idx := FindIndex(Key);
 if idx < 0 then Exit;
 Result := TogsRegItem(fItems.Objects[idx]);
end;

procedure TogsVarRegistry.DeleteByPrefix(const Prefix: AnsiString);
var
 p: String;
 i: Integer;
 key: String;
 obj: TObject;
begin
 if fItems = nil then Exit;
 p := String(Prefix);
 if p = '' then Exit;

 i := fItems.Count - 1;
 while i >= 0 do
 begin
  key := fItems[i];
  if (Length(key) >= Length(p)) and (AnsiCompareText(Copy(key, 1, Length(p)), p) = 0) then
  begin
   obj := fItems.Objects[i];
   fItems.Delete(i);
   obj.Free;
  end;
  Dec(i);
 end;
end;

procedure TogsVarRegistry.SetInt(const Key: AnsiString; Value: Integer);
begin
 RequireItem(Key).SetInt(Value);
end;

procedure TogsVarRegistry.SetFloat(const Key: AnsiString; Value: Double);
begin
 RequireItem(Key).SetFloat(Value);
end;

procedure TogsVarRegistry.SetBool(const Key: AnsiString; Value: Boolean);
begin
 RequireItem(Key).SetBool(Value);
end;

procedure TogsVarRegistry.SetStr(const Key: AnsiString; const Value: RawByteString);
begin
 RequireItem(Key).SetStr(Value);
end;

procedure TogsVarRegistry.SetColor(const Key: AnsiString; Value: TColor);
begin
 RequireItem(Key).SetColor(Value);
end;

procedure TogsVarRegistry.SetBytes(const Key: AnsiString; const Value: TBytes);
begin
 RequireItem(Key).SetBytes(Value);
end;

function TogsVarRegistry.GetInt(const Key: AnsiString; Default: Integer): Integer;
var
 idx: Integer;
begin
 idx := FindIndex(Key);
 if idx < 0 then Exit(Default);
 Result := TogsRegItem(fItems.Objects[idx]).GetInt(Default);
end;

function TogsVarRegistry.GetFloat(const Key: AnsiString; Default: Double): Double;
var
 idx: Integer;
begin
 idx := FindIndex(Key);
 if idx < 0 then Exit(Default);
 Result := TogsRegItem(fItems.Objects[idx]).GetFloat(Default);
end;

function TogsVarRegistry.GetBool(const Key: AnsiString; Default: Boolean): Boolean;
var
 idx: Integer;
begin
 idx := FindIndex(Key);
 if idx < 0 then Exit(Default);
 Result := TogsRegItem(fItems.Objects[idx]).GetBool(Default);
end;

function TogsVarRegistry.GetStr(const Key: AnsiString; const Default: RawByteString): RawByteString;
var
 idx: Integer;
begin
 idx := FindIndex(Key);
 if idx < 0 then Exit(Default);
 Result := TogsRegItem(fItems.Objects[idx]).GetStr(Default);
end;

procedure TogsVarRegistry.EnumSubKeys(const Prefix: AnsiString; List: TStrings);
var
 I: Integer;
 Key: AnsiString;
 Pfx: AnsiString;
 S: AnsiString;
 J: Integer;
begin
 if (List = nil) or (fItems = nil) then Exit;
 List.Clear;
 Pfx := Prefix;
 if Pfx = '' then Exit;
 for I := 0 to fItems.Count - 1 do begin
  Key := AnsiString(fItems[I]);
  if (Length(Key) < Length(Pfx)) or (AnsiCompareText(Copy(Key, 1, Length(Pfx)), Pfx) <> 0) then Continue;
  S := Copy(Key, Length(Pfx) + 1, Length(Key) - Length(Pfx));
  if S = '' then Continue;
  J := Pos('\', String(S));
  if J <= 0 then Continue;
  S := Copy(S, 1, J - 1);
  if S = '' then Continue;
  if List.IndexOf(String(S)) < 0 then
   List.Add(String(S));
 end;
end;

function TogsVarRegistry.GetColor(const Key: AnsiString; Default: TColor): TColor;
var
 idx: Integer;
begin
 idx := FindIndex(Key);
 if idx < 0 then Exit(Default);
 Result := TogsRegItem(fItems.Objects[idx]).GetColor(Default);
end;

function TogsVarRegistry.GetBytes(const Key: AnsiString): TBytes;
var Item: TogsRegItem;
begin
 Item := GetItem(Key);
 if Item = nil then Exit(nil);
 Result := Item.GetBytes;
end;

procedure TogsVarRegistry.SaveToStream(Stream: TStream);
var
 i: Integer;
 v: Byte;
 cnt: Integer;
begin
 if (Stream = nil) or (fItems = nil) then Exit;

 v := OGS_REGISTRY_VERSION;
 WriteByte(Stream, v);

 cnt := fItems.Count;
 WriteInt(Stream, cnt);

 for i := 0 to fItems.Count - 1 do
  TogsRegItem(fItems.Objects[i]).SaveToStream(Stream);
end;

procedure TogsVarRegistry.LoadFromStream(Stream: TStream);
var
 i: Integer;
 cnt: Integer;
 v: Byte;
 item: TogsRegItem;
begin
 if Stream = nil then Exit;

 Clear;

 v := ReadByte(Stream);
 if (v <> OGS_REGISTRY_LEGACY_VERSION) and (v <> OGS_REGISTRY_VERSION) then raise EReadError.Create('Unsupported registry version');
 cnt := ReadInt(Stream);
 if (cnt < 0) or (cnt > Stream.Size div 5) then raise EReadError.Create('Invalid registry item count');
 for i := 0 to cnt - 1 do
 begin
  item := TogsRegItem.LoadFromStream(Stream);
  if (item <> nil) and not Exists(item.Key) then
   fItems.AddObject(item.Key, item)
  else
   item.Free;
 end;
end;

procedure TogsVarRegistry.SaveToFile(const FileName: String);
var
 st: TStream;
begin
 if FileName = '' then Exit;
 st := TFileStream.Create(FileName, fmCreate or fmShareDenyWrite);
 try
  SaveToStream(st);
 finally
  st.Free;
 end;
end;

procedure TogsVarRegistry.LoadFromFile(const FileName: String);
var
 st: TStream;
begin
 if FileName = '' then Exit;
 if not FileExists(FileName) then
 begin
  Clear;
  Exit;
 end;

 st := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
 try
  if st.Size > 0 then
   LoadFromStream(st)
  else
   Clear;
 finally
  st.Free;
 end;
end;

end.
