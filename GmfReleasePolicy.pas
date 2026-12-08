unit GmfReleasePolicy;

interface

procedure GmfReleaseInitialize(const Version: String; const CurrentUtc: TDateTime);
function GmfReleaseExpired(const CurrentUtc: TDateTime): Boolean;
function GmfReleaseExpiredMessage: String;
function GmfReleaseMapKey: AnsiString;
function GmfReleaseMapRecord: AnsiString;
procedure GmfReleaseReadMapRecord(const Value: AnsiString; const CurrentUtc: TDateTime);

implementation

uses System.SysUtils, System.DateUtils, System.IOUtils, System.Classes, System.Hash, System.Generics.Collections
 {$IFDEF MSWINDOWS}, Winapi.Windows, System.Win.Registry{$ENDIF}
 {$IFDEF ANDROID}, Androidapi.Helpers, Androidapi.JNI.GraphicsContentViewText, Androidapi.JNI.Provider{$ENDIF};

const
 ReleaseValidityDays = 14;
 CopyCount = 3;
 FileSeed = 'Geomaster/ReleaseState/1';
 StateFolder = 'Geomaster';

var
 ReleaseExpiresUtc: TDateTime;
 ReleaseFirstUtc: TDateTime;
 ReleaseBuild: String;
 ReleaseMapKey: AnsiString;
 ReleaseError: String;

function BuildIdentifier(const Version: String): String;
var FileName: String;
begin
{$IFDEF ANDROID}
 FileName := JStringToString(TAndroidHelper.Context.getApplicationInfo.sourceDir);
{$ELSE}
 FileName := ParamStr(0);
{$ENDIF}
 Result := Version + ' / ' + THashSHA2.GetHashStringFromFile(FileName);
end;

function CurrentDeviceId: String;
{$IFDEF MSWINDOWS}
var Registry: TRegistry;
{$ENDIF}
begin
 Result := '';
{$IFDEF MSWINDOWS}
 Registry := TRegistry.Create(KEY_READ or KEY_WOW64_64KEY);
 try
  Registry.RootKey := HKEY_LOCAL_MACHINE;
  if Registry.OpenKeyReadOnly('SOFTWARE\Microsoft\Cryptography') then Result := Registry.ReadString('MachineGuid');
 finally
  Registry.Free;
 end;
{$ENDIF}
{$IFDEF ANDROID}
 Result := JStringToString(TJSettings_Secure.JavaClass.getString(TAndroidHelper.Context.getContentResolver, TJSettings_Secure.JavaClass.ANDROID_ID));
{$ENDIF}
end;

function CopyDirectory(Index: Integer): String;
begin
 Result := '';
 try
  case Index of
   0: Result := TPath.GetSharedDocumentsPath;
   1: Result := TPath.GetSharedDownloadsPath;
   2: Result := TPath.GetSharedPicturesPath;
  end;
 except
  Result := '';
 end;
 if Result <> '' then Result := TPath.Combine(Result, StateFolder);
end;

function CopyFileName(const Token: String): String;
var I: Integer;
begin
 SetLength(Result, 20);
 for I := 1 to Length(Result) do Result[I] := Char(Ord('a') + StrToInt('$' + Token[I]));
 Result := Result + '.dat';
end;

function ReadCopy(const Path, Header: String; History: TDictionary<String, TDateTime>; out Present: Boolean): Boolean;
var Lines: TArray<String>;
    Parts: TArray<String>;
    Recovered: TDictionary<String, TDateTime>;
    Entry: TPair<String, TDateTime>;
    I: Integer;
    Stamp, PreviousStamp: TDateTime;
begin
 Result := False;
 Present := (Path <> '') and TFile.Exists(Path);
 if not Present then exit;
 try
  Lines := TFile.ReadAllLines(Path, TEncoding.UTF8);
  if (Length(Lines) < 2) or (Lines[0] <> Header) then exit;
  Recovered := TDictionary<String, TDateTime>.Create;
  try
   for I := 1 to High(Lines) do begin
    if Lines[I] = '' then continue;
    Parts := Lines[I].Split(['|']);
    if (Length(Parts) <> 3) or (Parts[0] = '') or (Parts[2] <> THashSHA2.GetHashString(Parts[0] + '|' + Parts[1])) or
       not TryISO8601ToDate(Parts[1], Stamp) or (Stamp <= 0) then exit;
    if not Recovered.TryGetValue(Parts[0], PreviousStamp) or (Stamp < PreviousStamp) then Recovered.AddOrSetValue(Parts[0], Stamp);
   end;
   for Entry in Recovered do
    if not History.TryGetValue(Entry.Key, PreviousStamp) or (Entry.Value < PreviousStamp) then History.AddOrSetValue(Entry.Key, Entry.Value);
   Result := Recovered.Count > 0;
  finally
   Recovered.Free;
  end;
 except
  Result := False;
 end;
end;

function WriteCopy(const Path, Content: String): Boolean;
var TempPath: String;
    Id: TGUID;
begin
 Result := False;
 if Path = '' then exit;
 try
  if TFile.Exists(Path) and (TFile.ReadAllText(Path, TEncoding.UTF8) = Content) then exit(True);
  TDirectory.CreateDirectory(ExtractFileDir(Path));
  CreateGUID(Id);
  TempPath := Path + GUIDToString(Id) + '.tmp';
  try
   TFile.WriteAllText(TempPath, Content, TEncoding.UTF8);
{$IFDEF MSWINDOWS}
   Result := MoveFileEx(PChar(TempPath), PChar(Path), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH);
{$ELSE}
   Result := RenameFile(TempPath, Path);
{$ENDIF}
  finally
   if TFile.Exists(TempPath) then TFile.Delete(TempPath);
  end;
 except
  Result := False;
 end;
end;

procedure SyncReleaseState(const CurrentUtc, MapFirstUtc: TDateTime);
var History: TDictionary<String, TDateTime>;
    Entry: TPair<String, TDateTime>;
    Records: TStringList;
    Names, Paths: array[0..CopyCount - 1] of String;
    Token, Dir, Header, Line: String;
    FirstUtc: TDateTime;
    I: Integer;
    Present, AnyPresent, AnyValid, AnyWritten, KnownBuild: Boolean;
{$IFDEF MSWINDOWS}
    Mutex: THandle;
    WaitResult: Cardinal;
    MutexLocked: Boolean;
{$ENDIF}
 //
 function CopyHeader(Index: Integer): String;
 begin
  Result := FileSeed + '|' + Names[(Index + 1) mod CopyCount];
 end;
 //
begin
 ReleaseError := '';
 ReleaseExpiresUtc := 0;
 ReleaseFirstUtc := 0;
{$IFDEF MSWINDOWS}
 Mutex := 0;
 MutexLocked := False;
{$ENDIF}
 History := TDictionary<String, TDateTime>.Create;
 Records := TStringList.Create;
 try
  try
{$IFDEF MSWINDOWS}
   // При одновременном запуске два процесса не должны записать разные даты.
   Mutex := CreateMutex(nil, False, 'Local\Geomaster.ReleaseState.1');
   if Mutex <> 0 then begin
    WaitResult := WaitForSingleObject(Mutex, 10000);
    MutexLocked := (WaitResult = WAIT_OBJECT_0) or (WaitResult = WAIT_ABANDONED);
   end;
   if not MutexLocked then begin
    ReleaseError := 'Не удалось получить доступ к файлам срока действия. Повторите запуск.';
    exit;
   end;
{$ENDIF}
   Token := THashSHA2.GetHashString(FileSeed);
   for I := 0 to CopyCount - 1 do begin
    Names[I] := CopyFileName(Token);
    Token := THashSHA2.GetHashString(Token);
    Dir := CopyDirectory(I);
    if Dir <> '' then Paths[I] := TPath.Combine(Dir, Names[I]);
   end;
   AnyPresent := False;
   AnyValid := False;
   for I := 0 to CopyCount - 1 do begin
    Header := CopyHeader(I);
    if ReadCopy(Paths[I], Header, History, Present) then AnyValid := True;
    AnyPresent := AnyPresent or Present;
   end;
   if AnyPresent and not AnyValid and (MapFirstUtc = 0) then begin
    ReleaseError := 'Файлы срока действия повреждены или недоступны для чтения.';
    exit;
   end;
   KnownBuild := History.TryGetValue(ReleaseBuild, FirstUtc);
   if (MapFirstUtc > 0) and (not KnownBuild or (MapFirstUtc < FirstUtc)) then begin
    FirstUtc := MapFirstUtc;
    KnownBuild := True;
   end;
   if not KnownBuild then FirstUtc := CurrentUtc;
   History.AddOrSetValue(ReleaseBuild, FirstUtc);
   Records.Sorted := True;
   for Entry in History do begin
    Line := Entry.Key + '|' + DateToISO8601(Entry.Value);
    Records.Add(Line + '|' + THashSHA2.GetHashString(Line));
   end;
   AnyWritten := False;
   for I := 0 to CopyCount - 1 do
    if WriteCopy(Paths[I], CopyHeader(I) + sLineBreak + Records.Text) then AnyWritten := True;
   if not KnownBuild and not AnyWritten then begin
    ReleaseError := 'Не удалось записать дату первого запуска в общие папки «Документы», «Загрузки» и «Изображения».';
    exit;
   end;
   ReleaseFirstUtc := FirstUtc;
   ReleaseExpiresUtc := IncDay(FirstUtc, ReleaseValidityDays);
  except
   on E: Exception do ReleaseError := 'Не удалось проверить срок действия программы: ' + E.Message;
  end;
 finally
{$IFDEF MSWINDOWS}
  if MutexLocked then ReleaseMutex(Mutex);
  if Mutex <> 0 then CloseHandle(Mutex);
{$ENDIF}
  Records.Free;
  History.Free;
 end;
end;

procedure GmfReleaseInitialize(const Version: String; const CurrentUtc: TDateTime);
var DeviceId: String;
begin
 ReleaseMapKey := '';
 ReleaseFirstUtc := 0;
 ReleaseExpiresUtc := 0;
 try
  ReleaseBuild := BuildIdentifier(Version);
 except
  on E: Exception do begin
   ReleaseError := 'Не удалось определить сборку программы: ' + E.Message;
   exit;
  end;
 end;
 try
  DeviceId := CurrentDeviceId;
  if DeviceId <> '' then ReleaseMapKey := AnsiString('#GMFRelease_' + Copy(THashSHA2.GetHashString(DeviceId + '|' + ReleaseBuild), 1, 24));
 except
  ReleaseMapKey := '';
 end;
 SyncReleaseState(CurrentUtc, 0);
end;

function GmfReleaseMapKey: AnsiString;
begin
 Result := ReleaseMapKey;
end;

function GmfReleaseMapRecord: AnsiString;
var Stamp: String;
begin
 Result := '';
 if (ReleaseMapKey = '') or (ReleaseFirstUtc = 0) then exit;
 Stamp := DateToISO8601(ReleaseFirstUtc);
 Result := AnsiString(Stamp + '|' + THashSHA2.GetHashString(String(ReleaseMapKey) + '|' + Stamp));
end;

procedure GmfReleaseReadMapRecord(const Value: AnsiString; const CurrentUtc: TDateTime);
var Parts: TArray<String>;
    Stamp: TDateTime;
begin
 if (ReleaseMapKey = '') or (Value = '') then exit;
 Parts := String(Value).Split(['|']);
 if (Length(Parts) <> 2) or (Parts[1] <> THashSHA2.GetHashString(String(ReleaseMapKey) + '|' + Parts[0])) then exit;
 if not TryISO8601ToDate(Parts[0], Stamp) or (Stamp <= 0) then exit;
 if (ReleaseFirstUtc = 0) or (Stamp < ReleaseFirstUtc) then SyncReleaseState(CurrentUtc, Stamp);
end;

function GmfReleaseExpired(const CurrentUtc: TDateTime): Boolean;
begin
 Result := (ReleaseError <> '') or ((ReleaseExpiresUtc <> 0) and (CurrentUtc >= ReleaseExpiresUtc));
end;

function GmfReleaseExpiredMessage: String;
begin
 if ReleaseError <> '' then exit(ReleaseError);
 Result := 'Срок действия этой сборки истёк ' + FormatDateTime('dd.mm.yyyy hh:nn', TTimeZone.Local.ToLocalTime(ReleaseExpiresUtc)) + '.' +
  sLineBreak + 'Установите актуальную версию программы.';
end;

end.
