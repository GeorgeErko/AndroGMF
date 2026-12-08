unit Writer;

interface uses Classes, SysUtils, FMX.Dialogs;

var GLines:TStrings = nil;
    GFileS:String = '';

Function  AsParam(Const V:TVarRec;C:Integer=3):AnsiString;
Function  Fmt(Params:Array of Const;C:Integer=3):AnsiString;
Procedure WriteS(Params:Array of Const;C:Integer=3);
Procedure WriteIn(Params:Array of Const;C:Integer=3);
// Пустое имя отключает файл. Существующий журнал дополняется.
Procedure SetWriterLogFile(const FileName: String);
{$IFDEF DEBUG}
procedure StartUndoLog;
procedure WriteUndoLog(const Message: String);
{$ENDIF}
Procedure WriteOn(Lines:TStrings;Params:Array of Const;C:Integer=3);
Procedure Write_(Params:Array of Const;C:Integer=3);
Procedure WriteMsg(Params:Array of Const;C:Integer=3);
Procedure Delay(Sleep: Integer = 1000);

implementation Uses FMX.Types, System.Threading, System.IOUtils,
 System.SyncObjs{$IFDEF ANDROID}, Androidapi.Log {$ENDIF};

var
 WriterLogFile: String;
 WriterLock: TCriticalSection;
{$IFDEF DEBUG}
 UndoLogFile: String;
{$ENDIF}

procedure SetWriterLogFile(const FileName: String);
var FullName, Dir: String;
begin
 FullName := '';
 if FileName <> '' then begin
  FullName := ExpandFileName(FileName);
  Dir := ExtractFilePath(FullName);
  if not ForceDirectories(Dir) then
   raise EInOutError.Create('Cannot create log directory: ' + Dir);
 end;
 WriterLock.Acquire;
 try
  WriterLogFile := FullName;
 finally
  WriterLock.Release;
 end;
end;

Function AsParam(Const V:TVarRec;C:Integer=3):AnsiString;
var S:AnsiString;
begin
 with V do
  case VType of
   vtWideChar:Result:=V.VWideChar;
   vtUnicodeString:Result:=WideCharToString(V.VUnicodeString);
   vtInt64:begin
               Str(V.VInt64^:-1,S);
               Result:=S;
             end;
   vtInteger:begin
               Str(V.VInteger:-1,S);
               Result:=S;
             end;
   vtBoolean:if V.VBoolean then AsParam:='True' else AsParam:='False' ;
   vtExtended:begin
               Str(V.VExtended^:-1:C,S);
               AsParam:=S;
              end;
   vtString:AsParam:=V.VString^;
   vtAnsiString:begin
                 S:=AnsiString(V.VAnsiString);
                 AsPAram:=S;
                end;
   vtChar:begin
           S:=V.VChar;
           AsPAram:=S;
          end;
   vtPChar:AsPAram:=V.VPChar;
   vtPointer:AsParam:=IntToStr(Integer(V.VPointer));
  end;
end;

Function Fmt(Params:Array of Const;C:Integer=3):AnsiString;
var S1,S2,Fmt1:AnsiString;I:Integer;J:TVarRec;V:Variant;
Function AsParam(Const V:TVarRec):AnsiString;
var S:AnsiString;
begin
 with V do
  case VType of
   vtWideChar:Result:=V.VWideChar;
   vtUnicodeString:Result:=WideCharToString(V.VUnicodeString);
//   vtPWideChar:Result:=V.VWideChar;
   vtInt64:begin
            Str(V.VInt64^:-1,S);
            Result:=S;
           end;
   vtInteger:begin
               Str(V.VInteger:-1,S);
               Result:=S;
             end;
   vtBoolean:if V.VBoolean then AsParam:='True' else AsParam:='False' ;
   vtExtended:begin
               Str(V.VExtended^:-1:C,S);
               AsParam:=S;
              end;
   vtString:AsParam:=V.VString^;
   vtAnsiString:begin
                 S:=AnsiString(V.VAnsiString);
                 AsPAram:=S;
                end;
   vtChar:begin
           S:=V.VChar;
           AsPAram:=S;
          end;
   vtPChar:AsPAram:=V.VPChar;
   vtPointer:AsParam:=IntToStr(Integer(V.VPointer));
  end;
end;
begin
 Fmt1:='';
 For I:=Low(Params) to High(Params) do
  begin
    S1:=AsParam(Params[I]);
    Fmt1:=Fmt1+S1+' ';
  end;
 Result:=Fmt1;
end;

Procedure WriteS(Params:Array of Const;C:Integer=3);
begin
 if Glines<>nil then begin
 // GLines.Add(Fmt(Params,C));
 // If GFileS <> '' then GLines.SaveToFile(GFileS);
 end;
// If Assigned(OnUpdateWriter) then OnUpdateWriter(Fmt);
end;

procedure WriteOn(Lines:TStrings;Params:Array of Const;C:Integer=3);
begin
 if Lines<>nil then Lines.Add(Fmt(Params,C)) else
 if GLines<>nil then GLines.Add(Fmt(Params,C));
// If Assigned(OnUpdateWriter) then OnUpdateWriter(Fmt);
end;

procedure Write_(Params: array of const; C: Integer);
begin
 if GLines<>nil then
 if GlInes.Count = 0 then GLines.Add(Fmt(Params,C)) else GLines[GLines.Count-1]:=GLines[GLines.Count-1]+(Fmt(Params,C));
end;

procedure WriteMsg(Params: array of const; C: Integer);
begin
 ShowMessage(Fmt(Params,C));
end;

procedure WriteLog(const Message: string);
begin
 Log.d(Message);
end;

procedure AppendLogLine(const FileName, Message: String);
var Stream: TFileStream;
    Bytes: TBytes;
begin
 Bytes := TEncoding.UTF8.GetBytes(Message + sLineBreak);
 if TFile.Exists(FileName) then
  Stream := TFileStream.Create(FileName, fmOpenReadWrite or fmShareDenyWrite)
 else
  Stream := TFileStream.Create(FileName, fmCreate or fmShareDenyWrite);
 try
  Stream.Seek(0, soEnd);
  Stream.WriteBuffer(Bytes[0], Length(Bytes));
 finally
  Stream.Free;
 end;
end;

{$IFDEF DEBUG}
procedure StartUndoLog;
var RunId: TGUID;
    FileName, LogPath: String;
//
procedure OpenLog(const Root: String);
begin
 LogPath := TPath.Combine(Root, 'WinGMF-Undo');
 if not ForceDirectories(LogPath) then raise EInOutError.Create('Cannot create log directory: ' + LogPath);
 LogPath := TPath.Combine(LogPath, FileName);
 TFile.WriteAllText(LogPath, '[UNDO] event=session.start path=' + LogPath + sLineBreak, TEncoding.UTF8);
 UndoLogFile := LogPath;
end;
//
begin
 if CreateGUID(RunId) <> 0 then raise EInOutError.Create('Cannot create Undo log session ID');
 FileName := 'undo-' + FormatDateTime('yyyymmdd-hhnnss-zzz', Now) + '-' + Copy(GUIDToString(RunId), 2, 36) + '.log';
{$IFDEF ANDROID}
 try
  OpenLog(TPath.GetSharedDocumentsPath);
 except
  OpenLog(TPath.GetDocumentsPath);
 end;
{$ELSE}
 OpenLog(TPath.GetDocumentsPath);
{$ENDIF}
 WriteIn(['Undo log:', UndoLogFile]);
end;

procedure WriteUndoLog(const Message: String);
var Line: String;
begin
 Line := StringReplace(StringReplace(Message, #13, '\r', [rfReplaceAll]), #10, '\n', [rfReplaceAll]);
 WriterLock.Acquire;
 try
  if UndoLogFile <> '' then AppendLogLine(UndoLogFile, Line);
 finally
  WriterLock.Release;
 end;
 WriteIn([Line]);
end;
{$ENDIF}

Procedure WriteIn(Params:Array of Const;C:Integer=3);
var Message: String;
begin
 Message := String(Fmt(Params,C));
 WriterLock.Acquire;
 try
  if WriterLogFile <> '' then AppendLogLine(WriterLogFile, Message);
{$IFDEF ANDROID}
  __android_log_write(ANDROID_LOG_INFO, PAnsiChar(AnsiString('DELPHI')),
   PAnsiChar(UTF8Encode(Message))); // logcat - в UTF-8
{$ELSE}
  if IsConsole then begin
   Writeln(Message);
   Flush(Output);
  end;
{$ENDIF}
 finally
  WriterLock.Release;
 end;
end;

Procedure Delay(Sleep: Integer = 1000);
begin
 TThread.Sleep(Sleep);
end;

initialization
 WriterLock := TCriticalSection.Create;

finalization
 WriterLock.Free;

end.
