unit UndoColNew;

{$IF Defined(WIN64) or Defined(ANDROID)}
 {$DEFINE GMF_REDO}
{$ENDIF}

interface uses Collect, WptForm2, EcLot, UndoItem, SelectorObj, newSelector, UpdateMessages,
               SysUtils, Classes, FMX.Controls;

Const MaxRedoCollCount:Integer = 10;

// операции связанные с созданием/удалением примитивов
type
 TUndoTrans = class(TUndoItem)
  GUID:TGUID;
  Constructor Create(GUID_:TGUID);
  Function Undo(TWGForm:TForm2 = nil):boolean;override;
 end;

Const UndoGUID:TGUID = '{7A4CF24D-A681-4099-9163-145C8DD38C6B}';

type
// коллекция объектов TUndoItem
 TUndo = class (TTwgObject)
  private
    FOnAddPrim: procAddPrim;
    FOnDeletePrim: procDeletePrim;
    FOnModifiedPrim: procModifiedPrim;
    FOnHistoryChanged: TNotifyEvent;
    fLocked:Boolean;
   function GetItem(Index: Integer): TUndoItem;
   function ApplyUndo(Entry: TUndoItem): Boolean;
   function TransactionFree:Integer;
   function TransactionUndo:Integer;
{$IFDEF GMF_REDO}
   procedure ClearRedo;
   function Replay(Source, Destination: PCollection; const Direction: String): Boolean;
{$ENDIF}
    function GetLocked: boolean;
    procedure SetLocked(const Value: boolean);
  public const
   RedoSupported = {$IFDEF GMF_REDO}True{$ELSE}False{$ENDIF};
  public
  Twigs:TForm2;
  UndoColl:PCollection;
  TransGUID:TGUID;
  List:TStrings;
  RedoColl:PCollection;
   Constructor Create(Form:TForm2);
    Function AddUndoItem(const Item:TUndoItem):TUndoItem;
    Procedure Undo;
    Procedure Redo;
    Procedure Clear;
    procedure Trace(const EventName: String; Entry: TUndoItem = nil; const Detail: String = '');
{$IFDEF DEBUG}
    procedure TracePoint(const EventName: String; Obj: TObject; Entry: TUndoItem; const Detail: String = '');
    procedure TraceLotRefs(const EventName: String; Lot: TLot; Entry: TUndoItem);
{$ENDIF}
   Destructor Destroy;override;
  //
   Property Item[Index:Integer]:TUndoItem read GetItem;default;
   Function Last:TUndoItem;
   Function LastFree(Notify: Boolean = True):boolean;
   Procedure UpdateUndoList;
   Procedure Lock;
   Procedure UnLock;
   Procedure StartTransAction;
   Function Commit:Integer;
   Function RollBack:Integer;
   Function TransActionStarted:boolean;
   Function Count:Integer;
   function UndoStepCount: Integer;
 {события об изменении метрик объектов}
   Property OnModifiedPrim:procModifiedPrim read FOnModifiedPrim write FOnModifiedPrim;
   Property OnAddPrim:procAddPrim read FOnAddPrim write FOnAddPrim;
   Property OnDeletePrim:procDeletePrim read FOnDeletePrim write FOnDeletePrim;
   property OnHistoryChanged: TNotifyEvent read FOnHistoryChanged write FOnHistoryChanged;
   Property Locked:boolean read GetLocked write SetLocked; 
 end;


implementation uses WpTwigs, newProcs, FMX.Forms, userObject, Writer{$IFDEF GMF_REDO}, GBFWUndo{$ENDIF}{$IFDEF DEBUG}, EcDot, TwgColle{$ENDIF};

{$IFDEF GMF_REDO}
type
 TUndoBatch = class(TUndoItem)
  Entries: PCollection;
  constructor Create(const EntryName: String);
  destructor Destroy; override;
 end;

constructor TUndoBatch.Create(const EntryName: String);
begin
 inherited Create(nil);
 Name := EntryName;
 Entries := PCollection.Create(1);
end;

destructor TUndoBatch.Destroy;
begin
 Entries.Free;
 inherited;
end;
{$ENDIF}

{ TUndoTrans }

constructor TUndoTrans.Create(GUID_: TGUID);
begin
 Inherited Create(nil);
 Name:=GUIDToString(GUID_);
// Writeln('Name=',Name);
 GUID:=GUID_;
end;

function TUndoTrans.Undo(TWGForm:TForm2 = nil): boolean;
begin
 Result:=True;
end;

{ TUndo }

procedure TUndo.Trace(const EventName: String; Entry: TUndoItem; const Detail: String);
{$IFDEF DEBUG}
var EntryName, MapName: String;
    Operation: Integer;
{$ENDIF}
begin
{$IFDEF DEBUG}
 try
  EntryName := '';
  Operation := 0;
  if Entry <> nil then begin
   EntryName := Entry.Name;
   Operation := Entry.Operation;
  end;
  MapName := '';
  if Twigs <> nil then MapName := String(Twigs.About.MyName);
  WriteUndoLog(Format('[UNDO] %s event=%s map=%s undo=%d redo=%d trans=%s operation=%d entry=%s %s', [FormatDateTime('hh:nn:ss.zzz', Now), EventName, MapName, UndoColl.Count, RedoColl.Count, GUIDToString(TransGUID), Operation, EntryName, Detail]));
 except
  // Ошибка журнала не должна менять поведение редактирования.
 end;
{$ENDIF}
end;

{$IFDEF DEBUG}
procedure TUndo.TracePoint(const EventName: String; Obj: TObject; Entry: TUndoItem; const Detail: String);
var Point: TPointDot;
begin
 if not (Obj is TPointDot) then exit;
 Point := TPointDot(Obj);
 Trace(EventName, Entry, Format('type=%s guid=%s x=%.17g y=%.17g z=%.17g angle=%.17g %s', [Point.ClassName, GUIDToString(Point.GUID), Point.XDot, Point.YDot, Point.Z, Point.Ugol, Detail], TFormatSettings.Invariant));
end;

procedure TUndo.TraceLotRefs(const EventName: String; Lot: TLot; Entry: TUndoItem);
var Refs: TStringBuilder;
    I, SegmentIndex: Integer;
begin
 try
  Refs := TStringBuilder.Create;
  try
   for I := 0 to Lot.Coord.Count - 1 do begin
    if I > 0 then Refs.Append(',');
    SegmentIndex := TLong(Lot.Coord[I]).Num;
    if SegmentIndex > 0 then Refs.Append('+');
    Refs.Append(SegmentIndex);
   end;
   Trace(EventName, Entry, Format('guid=%s refs=[%s]', [GUIDToString(Lot.GUID), Refs.ToString]));
  finally
   Refs.Free;
  end;
 except
 end;
end;
{$ENDIF}

function TUndo.ApplyUndo(Entry: TUndoItem): Boolean;
begin
 Trace('undo.item.begin', Entry);
 try
  Result := Entry.Undo(Twigs);
  if Result then Trace('undo.item.accepted', Entry)
  else Trace('undo.item.rejected', Entry);
 except
  on E: Exception do begin
   Trace('undo.item.error', Entry, E.ClassName + ': ' + E.Message);
   raise;
  end;
 end;
end;

Function TUndo.AddUndoItem(const Item: TUndoItem):TUndoItem;
begin
 If Locked then begin
  Trace('entry.locked', Item);
  Item.Free;Exit;
 end;
// Writeln('Add Add');
 UndoColl.Insert(Item);
 Item.OnModifiedPrim:=OnModifiedPrim;
 Item.OnAddPrim:=OnAddPrim;;
 Item.OnDeletePrim:=OnDeletePrim;;
{$IFDEF GMF_REDO}
 if not TransActionStarted then ClearRedo;
{$ENDIF}
 Trace('entry.added', Item);
 Result:=Item;
 UpdateUndoList;
end;

constructor TUndo.Create(Form: TForm2);
begin
 Twigs:=Form;
 UndoColl:=PCollection.Create(1);
 RedoColl:=PCollection.Create(1);
 Locked:=False;
 TransGUID:=UndoGUID;
end;

destructor TUndo.Destroy;
begin
 UndoColl.Free;
 RedoColl.Free;
end;

function TUndo.GetItem(Index: Integer): TUndoItem;
begin
 Result:=UndoColl[Index];
end;

function TUndo.Last: TUndoItem;
begin
 Result:=nil;
 If UndoColl.Count=0 then Exit;
 Result:=Item[UndoColl.Count-1]
end;

procedure TUndo.StartTransAction;
begin
 If Locked then Exit;
 CreateGUID(TransGUID);
 AddUndoItem(TUndoTrans.Create(TransGUID));
 Last.Name:='StartTansaction '+Last.Name;
 Trace('transaction.begin', Last);
end;

function TUndo.Commit: Integer;
begin
 If Locked then Exit;
 try
 if TransActionStarted then begin
{$IFDEF GMF_REDO}
  if Last is TUndoTrans then begin
   LastFree(False);
   TransGUID := UndoGUID;
   Trace('transaction.empty');
   exit(0);
  end;
  ClearRedo;
{$ENDIF}
  UndoColl.Insert(TUndoTrans.Create(TransGUID));
  Last.Name:='Commit '+Last.Name;
  Trace('transaction.commit', Last);
  TransGUID:=UndoGUID;
 end else raise Exception.Create('Undo.Commit.noTransactionStarted...');
 finally
  UpdateUndoList;
 end;
end;

function TUndo.RollBack: Integer;
begin
 If Locked then Exit;
 Trace('transaction.discard.begin', Last);
 try
 if TransActionStarted then begin
  If TransActionFree>0 then begin
   If isEqualGUID(TUndoTrans(Last).GUID,TransGUID) then begin
    UndoColl.AtFree(UndoColl.Count-1);
   end else Exception.Create('Undo.RollBack.noTransactionRollBack...');
  end;
 end else raise Exception.Create('Undo.RollBack.noTransactionStarted...');
 finally
  Trace('transaction.discard.end', Last);
  TransGUID:=UndoGUID;
  UpdateUndoList;
 end;
end;

function TUndo.TransactionFree: Integer;
begin
 Result:=0;
 While True do begin                    
  If UndoColl.Count=0 then exit;
  If Last is TUndoTrans then begin exit;end;
  Trace('entry.discarded', Last);
  try UndoColl.AtFree(UndoColl.Count-1);Inc(Result);except raise Exception.Create('Undo.TransActionAtFreeException...');end;
 end;
end;

function TUndo.TransActionStarted: boolean;
begin
 If Locked then Exit;
 Result:=not isEqualGUID(TransGUID,UndoGUID);
end;

procedure TUndo.Undo;
begin
 Trace('undo.request', Last);
 if Locked or TransActionStarted then exit;
 If UndoColl.Count=0 then Exit;
 Twigs.Selector.execEscape;
 GlobalPropertyUnlocked:=True;
 try
{$IFDEF GMF_REDO}
  if Replay(UndoColl, RedoColl, 'undo') then exit;
  ClearRedo;
{$ENDIF}
  if Last is TUndoTrans then TransactionUndo
  else if ApplyUndo(Last) then begin
   Twigs.Modified := True;
   LastFree(False);
  end;
  UpdateUndoList;
 finally
  Trace('undo.end', Last);
  GlobalPropertyUnlocked:=False;
 end;
end;

procedure TUndo.UnLock;
begin
 Locked:=False;
end;

procedure TUndo.Lock;
begin
 Locked:=True;
end;

procedure TUndo.UpdateUndoList;
var I:Integer;
begin
// writeln('Update=',List=nil);
 If ParamStr(1)='CON' then
 If Assigned(List) then begin
  List.Clear;
  For I:=0 to UndoColl.Count-1 do begin
   List.Add(Item[I].Name);
//   Writeln(Item[I].Name);
  end;
 end;
 if Assigned(FOnHistoryChanged) then FOnHistoryChanged(Self);
end;

function TUndo.Count: Integer;
begin
 Result:=UndoColl.Count;
end;

function TUndo.UndoStepCount: Integer;
var I, StartIndex: Integer;
begin
 Result := 0;
 I := 0;
 while I < UndoColl.Count do begin
  if Item[I] is TUndoTrans then begin
   StartIndex := I;
   Inc(I);
   while (I < UndoColl.Count) and not (Item[I] is TUndoTrans) do Inc(I);
   if I = UndoColl.Count then break;
   if IsEqualGUID(TUndoTrans(Item[StartIndex]).GUID, TUndoTrans(Item[I]).GUID) then begin
    if I > StartIndex + 1 then Inc(Result);
    Inc(I);
   end;
  end else begin
   Inc(Result);
   Inc(I);
  end;
 end;
end;

function TUndo.TransactionUndo: Integer;
begin
 Result:=0;
 LastFree(False);
 try
  While True do begin
   If UndoColl.Count=0 then exit;
   If Last is TUndoTrans then begin LastFree(False);exit;end;
   try
    ApplyUndo(Last);
    LastFree(False);
    Inc(Result);
    Twigs.Modified:=True;
   except on E:Exception do begin
    raise Exception.Create('Undo.TransActionUndoFree...'+E.Message);end;
   end;
  end;
 finally
  TransGUID:=UndoGUID;
  UpdateUndoList;
 end;
end;

function TUndo.LastFree(Notify: Boolean = True):boolean;
begin
 Result:=False;
 If UndoColl.Count>0 then begin
  Trace('entry.remove', Last);
  UndoColl.AtFree(UndoColl.Count-1);
  Result:=True;
  if Notify then UpdateUndoList;
 end;
end;

procedure TUndo.Clear;
begin
 Trace('history.clear', Last);
 UndoColl.FreeAll;
 RedoColl.FreeAll;
 TransGUID := UndoGUID;
 UpdateUndoList;
end;

{$IFDEF GMF_REDO}
procedure TUndo.ClearRedo;
begin
 if RedoColl.Count = 0 then exit;
 Trace('redo.clear');
 RedoColl.FreeAll;
end;

function TUndo.Replay(Source, Destination: PCollection; const Direction: String): Boolean;
var Entries: PCollection;
    Entry, LastEntry: TUndoItem;
    Batch: TUndoBatch;
    Inverse: TPrimUndo;
    I, FirstIndex, LastIndex, RemoveFrom: Integer;
begin
 Result := False;
 LastIndex := Source.Count - 1;
 LastEntry := TUndoItem(Source[LastIndex]);
 Entries := Source;
 FirstIndex := LastIndex;
 RemoveFrom := LastIndex;
 if LastEntry is TUndoBatch then begin
  Entries := TUndoBatch(LastEntry).Entries;
  FirstIndex := 0;
  LastIndex := Entries.Count - 1;
 end else if LastEntry is TUndoTrans then begin
  Dec(LastIndex);
  I := LastIndex;
  while (I >= 0) and not (TObject(Source[I]) is TUndoTrans) do Dec(I);
  if (I < 0) or not IsEqualGUID(TUndoTrans(Source[I]).GUID, TUndoTrans(LastEntry).GUID) then
   raise EInvalidOp.Create('Missing history transaction start');
  RemoveFrom := I;
  FirstIndex := I + 1;
 end;
 for I := FirstIndex to LastIndex do begin
  Entry := TUndoItem(Entries[I]);
  if not (Entry is TPrimUndo) or not TPrimUndo(Entry).CanReplay then begin
   Trace(Direction + '.replay.unsupported', Entry);
   exit;
  end;
 end;
 Result := True;
 if FirstIndex > LastIndex then begin
  while Source.Count > RemoveFrom do Source.AtFree(Source.Count - 1);
  UpdateUndoList;
  exit;
 end;
 Batch := TUndoBatch.Create(LastEntry.Name);
 try
  try
   for I := LastIndex downto FirstIndex do begin
    Entry := TUndoItem(Entries[I]);
    Trace(Direction + '.item.begin', Entry);
    Inverse := TPrimUndo(Entry).CaptureInverse;
    try
     if not TPrimUndo(Entry).ApplyReplay then begin
      Trace(Direction + '.item.rejected', Entry);
      raise EInvalidOp.Create('Primitive change was not fully applied: ' + Entry.Name);
     end;
     Batch.Entries.Insert(Inverse);
     Inverse := nil;
     Trace(Direction + '.item.accepted', Entry);
    finally
     Inverse.Free;
    end;
   end;
  except
   on E: Exception do begin
    Trace(Direction + '.item.error', Entry, E.ClassName + ': ' + E.Message);
    for I := Batch.Entries.Count - 1 downto 0 do begin
     Entry := TUndoItem(Batch.Entries[I]);
     if not TPrimUndo(Entry).ApplyReplay then
      raise EInvalidOp.Create('Cannot roll back history replay: ' + Entry.Name);
    end;
    raise;
   end;
  end;
  Destination.Insert(Batch);
  Batch := nil;
  while Source.Count > RemoveFrom do begin
   Trace('entry.remove', TUndoItem(Source[Source.Count - 1]));
   Source.AtFree(Source.Count - 1);
  end;
  if (Destination = RedoColl) and (RedoColl.Count > MaxRedoCollCount) then RedoColl.AtFree(0);
  UpdateUndoList;
 finally
  Batch.Free;
 end;
end;
{$ENDIF}

procedure TUndo.Redo;
begin
{$IFDEF GMF_REDO}
 Trace('redo.request');
 if Locked or TransActionStarted or (RedoColl.Count = 0) then exit;
 Twigs.Selector.execEscape;
 GlobalPropertyUnlocked := True;
 try
  Replay(RedoColl, UndoColl, 'redo');
 finally
  GlobalPropertyUnlocked := False;
  Trace('redo.end');
 end;
{$ELSE}
 Trace('redo.disabled');
{$ENDIF}
end;

function TUndo.GetLocked: boolean;
begin
// fLocked:=True;
 Result:=fLocked;
end;

procedure TUndo.SetLocked(const Value: boolean);
begin
 fLocked:=Value;
end;

initialization
finalization
end.

