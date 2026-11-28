unit PerechetkaUsage;

interface

uses System.Classes, System.Generics.Collections;

type
 TPerechetkaUsageKind = (puSpecies, puCondition, puCharacteristic, puRecommendation, puPlantationType);

 TPerechetkaUsage = class
 private
  FCounts: TDictionary<String, Int64>;
  FLoadError: String;
  FDirty: Boolean;
  function UsageKey(Kind: TPerechetkaUsageKind; const Name: String): String;
 public
  constructor Create;
  destructor Destroy; override;
  procedure Add(Kind: TPerechetkaUsageKind; const Name: String);
  function Rank(Kind: TPerechetkaUsageKind; const Names: TArray<String>): TArray<Integer>;
  procedure Save;
 end;

procedure SaveInventoryTsv(Lines: TStrings; const Target: String);

implementation

uses System.SysUtils, System.IOUtils, System.Generics.Defaults
     {$IFDEF MSWINDOWS}, Winapi.Windows{$ENDIF};

const
 KindNames: array[TPerechetkaUsageKind] of String = ('species', 'condition', 'characteristic', 'recommendation', 'plantation_type');

function UsageFileName: String;
begin
 Result := TPath.Combine(TPath.Combine(TPath.GetHomePath, 'GMF'), 'PerechetkaUsage.tsv');
end;

procedure SaveInventoryTsv(Lines: TStrings; const Target: String);
{$IFDEF MSWINDOWS}
var Temporary: String;
{$ENDIF}
begin
 TDirectory.CreateDirectory(ExtractFilePath(Target));
{$IFDEF MSWINDOWS}
 Temporary := TPath.Combine(ExtractFilePath(Target), TPath.GetRandomFileName);
 try
  Lines.SaveToFile(Temporary, TEncoding.UTF8);
  if not MoveFileEx(PChar(Temporary), PChar(Target), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then RaiseLastOSError;
 finally
  if TFile.Exists(Temporary) then TFile.Delete(Temporary);
 end;
{$ELSE}
 Lines.SaveToFile(Target, TEncoding.UTF8);
{$ENDIF}
end;

constructor TPerechetkaUsage.Create;
var Lines: TStringList;
    Line: String;
    Fields: TArray<String>;
    Count: Int64;
    Kind: TPerechetkaUsageKind;
begin
 inherited Create;
 FCounts := TDictionary<String, Int64>.Create;
 if not TFile.Exists(UsageFileName) then exit;
 Lines := TStringList.Create;
 try
  try
   Lines.LoadFromFile(UsageFileName, TEncoding.UTF8);
  except
   on E: Exception do begin
    FLoadError := E.Message;
    exit;
   end;
  end;
  for Line in Lines do begin
   Fields := Line.Split([#9]);
   if Length(Fields) <> 3 then continue;
   if not TryStrToInt64(Fields[2], Count) or (Count <= 0) or (Trim(Fields[1]) = '') then continue;
   for Kind := Low(TPerechetkaUsageKind) to High(TPerechetkaUsageKind) do
    if Fields[0] = KindNames[Kind] then begin
     FCounts.AddOrSetValue(UsageKey(Kind, Fields[1]), Count);
     break;
    end;
  end;
 finally
  Lines.Free;
 end;
end;

destructor TPerechetkaUsage.Destroy;
begin
 FCounts.Free;
 inherited;
end;

function TPerechetkaUsage.UsageKey(Kind: TPerechetkaUsageKind; const Name: String): String;
begin
 Result := KindNames[Kind] + #9 + Trim(Name).ToUpper;
end;

procedure TPerechetkaUsage.Add(Kind: TPerechetkaUsageKind; const Name: String);
var Key, S: String;
    Count: Int64;
begin
 S := Trim(Name);
 if (S = '') or (S = '*') or (Pos(#9, S) > 0) or (Pos(#10, S) > 0) or (Pos(#13, S) > 0) then exit;
 Key := UsageKey(Kind, S);
 if not FCounts.TryGetValue(Key, Count) then Count := 0;
 if Count = High(Int64) then exit;
 FCounts.AddOrSetValue(Key, Count + 1);
 FDirty := True;
end;

function TPerechetkaUsage.Rank(Kind: TPerechetkaUsageKind; const Names: TArray<String>): TArray<Integer>;
var I: Integer;
    Counts: TArray<Int64>;
begin
 SetLength(Result, Length(Names));
 SetLength(Counts, Length(Names));
 for I := 0 to High(Names) do begin
  Result[I] := I;
  if not FCounts.TryGetValue(UsageKey(Kind, Names[I]), Counts[I]) then Counts[I] := 0;
 end;
 TArray.Sort<Integer>(Result, TComparer<Integer>.Construct(
  function(const Left, Right: Integer): Integer
  begin
   if Counts[Left] > Counts[Right] then exit(-1);
   if Counts[Left] < Counts[Right] then exit(1);
   Result := Left - Right;
  end));
end;

procedure TPerechetkaUsage.Save;
var Lines: TStringList;
    Pair: TPair<String, Int64>;
begin
 if not FDirty then exit;
 if FLoadError <> '' then raise EInOutError.Create(FLoadError);
 Lines := TStringList.Create;
 try
  for Pair in FCounts do Lines.Add(Pair.Key + #9 + IntToStr(Pair.Value));
  Lines.Sort;
  SaveInventoryTsv(Lines, UsageFileName);
  FDirty := False;
 finally
  Lines.Free;
 end;
end;

end.
