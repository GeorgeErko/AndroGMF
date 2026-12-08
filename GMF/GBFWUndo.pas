unit GBFWUndo;

interface uses Collect, EcLot, WptForm2, EcDot, SysUtils,
               UndoItem, System.Generics.Collections;

const
 LU_AddPrim = 1;
 LU_ModifiedPrim = 2;
 LU_DeletedPrim = 3;

type
TGUIDLots=class(TSortedCollection)
 Function Compare(Key1,Key2:Pointer):Integer;override;
end;

TGUIDPoints=class(TSortedCollection)
 Function Compare(Key1,Key2:Pointer):Integer;override;
end;

type

 TPrimUndo = class (TUndoItem)
 private
  type
   TSurvivingTwigRef = record
    LotID: TGUID;
    CoordIndex: Integer;
   end;
  var
   FSnapshotTwigIndices: TDictionary<TObject, Integer>;
   FSurvivingTwigRefs: TDictionary<Integer, TSurvivingTwigRef>;
  procedure ResolveSurvivingLinks(var Segments: TArray<Integer>);
  procedure AddPrimSnapshot(Prim: TObject; Source: TForm2; NewGUID: Boolean);
 public
  GUIDLots:TGUIDLots;
  GUIDPoints:TGUIDPOints;
  Constructor Create(Form:Pointer;Opr:Integer;OprStr_:String);
  destructor Destroy; override;
  Procedure AddModifiedPrim(Prim:TObject;NewGuid:Boolean = False);
  procedure CaptureMovedLots(Moved: TDictionary<TObject, Byte>; Lots: PCollection);
  procedure CaptureSurvivingLinks(ExcludedTwigs: TDictionary<TObject, Byte> = nil; ExcludedLots: TDictionary<TObject, Byte> = nil);
  function CanReplay: Boolean;
  function CaptureInverse: TPrimUndo;
  function ApplyReplay: Boolean;
  Function Undo(TWGForm:TForm2 = nil):boolean;override;
  Function FoundPrim(Lot:TLot;Point:TPointDot;GUID:TGUID;var Index:Integer):TObject;
  Function DeletePrim(GUID:TGUID):Boolean;
 //
  Function UndoDelete:Integer;
  Function UndoUnModified:Integer;
  Function UndoUnDeleted:Integer;
 //
  Procedure CreateGUIDs;
  Procedure FreeGUIDs;
 end;

implementation uses EcText, WpTwigs, TwgColle, newClassBuilder, newSelector, RPrims,
                    UpdateMessages, UndoColNew, TextManager;

{ TPrimUndo }

constructor TPrimUndo.Create(Form: Pointer; Opr: Integer; OprStr_:String);
begin
 Inherited Create(Form,Opr);
 Name:=OprStr_;
end;

destructor TPrimUndo.Destroy;
begin
 FSnapshotTwigIndices.Free;
 FSurvivingTwigRefs.Free;
 inherited;
end;

procedure TPrimUndo.AddModifiedPrim(Prim: TObject;NewGUID:Boolean = False);
begin
 AddPrimSnapshot(Prim, Twigs, NewGUID);
end;

procedure TPrimUndo.AddPrimSnapshot(Prim: TObject; Source: TForm2; NewGUID: Boolean);
var Lot,mainLot:TLot;PD:TPointDot;LotTwig,Twig:TTwig;
    I, SourceRef, SnapshotIndex: Integer;
    Bm:TBmpMgr;
    F: TEFont;
{$IFDEF DEBUG}
    Detail: String;
    PropertyCount, AttributeCount: Integer;
{$ENDIF}
begin
{$IFDEF DEBUG}
 Detail := '';
{$ENDIF}
 If Prim is TLot then begin
  Lot:=TLotClass(Prim.ClassType).CreateAsLotWithAll(TLot(Prim));
  If not NewGUID then Lot.GUID:=TLot(Prim).GUID;
  mainLot:=TLot(Prim);
  if FSnapshotTwigIndices = nil then FSnapshotTwigIndices := TDictionary<TObject, Integer>.Create;
  for I := 0 to Lot.Coord.Count - 1 do begin
   SourceRef := TLong(mainLot.Coord[I]).Num;
   LotTwig := mainLot.GetTwig(Source.Twigs, I);
   if not FSnapshotTwigIndices.TryGetValue(LotTwig, SnapshotIndex) then begin
    Twig := TTwigClass(LotTwig.ClassType).CreateAsTwig(LotTwig, True);
    Twig.Calculate;
    Mirror.Twigs.Insert(TWG_Twig, Twig);
    SnapshotIndex := Mirror.Twigs.TwigsCount - 1;
    FSnapshotTwigIndices.Add(LotTwig, SnapshotIndex);
   end;
   if SourceRef < 0 then SnapshotIndex := -SnapshotIndex;
   TLong(Lot.Coord[I]).Num := SnapshotIndex;
  end;
   Mirror.Twigs.Insert(TWG_Lot,Lot);
{$IFDEF DEBUG}
   PropertyCount := 0;
   if Lot.Properties <> nil then PropertyCount := Lot.Properties.Count;
   Detail := Format('guid=%s segments=%d properties=%d', [GUIDToString(Lot.GUID), Lot.Coord.Count, PropertyCount]);
   if Twigs.Undo <> nil then TUndo(Twigs.Undo).TraceLotRefs('lot.refs.before', mainLot, Self);
{$ENDIF}
 end else If Prim is TPointDot then begin
  PD:=TPointDot(Prim);
  PD:=TPointClass(PD.ClassType).CreateAsPointDot_(PD,True);
  If not NewGUID then PD.GUID:=TPointDot(Prim).GUID;
  Mirror.Twigs.Insert(TWG_Point,PD);
{$IFDEF DEBUG}
  PropertyCount := 0;
  AttributeCount := 0;
  if PD.Properties <> nil then PropertyCount := PD.Properties.Count;
  if (PD.TextManager <> nil) and (PD.TextManager.FValues <> nil) then AttributeCount := PD.TextManager.FValues.Count;
  if Twigs.Undo <> nil then TUndo(Twigs.Undo).TracePoint('snapshot', PD, Self, Format('properties=%d textAttributes=%d', [PropertyCount, AttributeCount]));
{$ENDIF}
 end else If Prim is TEFont then begin
  F:=TEFont.CreateAsFont(TEFont(Prim));
    If not NewGUID then F.GUID:=TEFont(Prim).GUID;
  Mirror.Twigs.Insert(TWG_Point,F);
{$IFDEF DEBUG}
  Detail := 'guid=' + GUIDToString(F.GUID);
{$ENDIF}
 end else If Prim is TBmpMgr then begin
  Bm:=TBmpMgr.CreateAsParam(TBmpMgr(Prim).GetParams,TBmpMgr(Prim).BmName);
  If NewGUID then CreateGUID(Bm.GUID);
  Mirror.Twigs.Bitmaps.Bitmaps.Insert(Bm);
{$IFDEF DEBUG}
  Detail := 'guid=' + GUIDToString(Bm.GUID);
{$ENDIF}
 end;
{$IFDEF DEBUG}
 if (Detail <> '') and (Twigs.Undo <> nil) then TUndo(Twigs.Undo).Trace('snapshot', Self, 'type=' + Prim.ClassName + ' ' + Detail);
{$ENDIF}
// Writeln('++++++++++++++++++ModifiedPrim=',Mirror.Twigs.LotsCount);
end;

procedure TPrimUndo.CaptureMovedLots(Moved: TDictionary<TObject, Byte>; Lots: PCollection);
var I, J: Integer;
    Lot: TLot;
begin
 if Moved.Count = 0 then exit;
 for I := 0 to Twigs.Twigs.LotsCount - 1 do begin
  Lot := Twigs.Twigs.LAt(I);
  for J := 0 to Lot.Coord.Count - 1 do
   if Moved.ContainsKey(Lot.GetTwig(Twigs.Twigs, J)) then begin
    AddModifiedPrim(Lot);
    Lots.Insert(Lot);
    break;
   end;
 end;
 CaptureSurvivingLinks(Moved);
end;

procedure TPrimUndo.CaptureSurvivingLinks(ExcludedTwigs: TDictionary<TObject, Byte> = nil; ExcludedLots: TDictionary<TObject, Byte> = nil);
var I, J, SnapshotIndex: Integer;
    Lot: TLot;
    Twig: TTwig;
    Link: TSurvivingTwigRef;
begin
 if FSnapshotTwigIndices = nil then exit;
 if FSurvivingTwigRefs = nil then FSurvivingTwigRefs := TDictionary<Integer, TSurvivingTwigRef>.Create;
 FSurvivingTwigRefs.Clear;
 for I := 0 to Twigs.Twigs.LotsCount - 1 do begin
  Lot := Twigs.Twigs.LAt(I);
  if (ExcludedLots <> nil) and ExcludedLots.ContainsKey(Lot) then continue;
  for J := 0 to Lot.Coord.Count - 1 do begin
   Twig := Lot.GetTwig(Twigs.Twigs, J);
   if not FSnapshotTwigIndices.TryGetValue(Twig, SnapshotIndex) then continue;
   if (ExcludedTwigs <> nil) and ExcludedTwigs.ContainsKey(Twig) then continue;
   if FSurvivingTwigRefs.ContainsKey(SnapshotIndex) then continue;
   Link.LotID := Lot.GUID;
   Link.CoordIndex := J;
   FSurvivingTwigRefs.Add(SnapshotIndex, Link);
  end;
 end;
end;

function TPrimUndo.CanReplay: Boolean;
var I: Integer;
begin
 Result := False;
 if not (Operation in [LU_AddPrim, LU_ModifiedPrim, LU_DeletedPrim]) then exit;
 if (Mirror = nil) or (Mirror.Twigs.Bitmaps.Count <> 0) then exit;
 for I := 0 to Mirror.Twigs.AnyCount - 1 do
  if Mirror.Twigs.PAt(I) <> TWG_Point then exit;
 Result := Mirror.Twigs.LotsCount + Mirror.Twigs.AnyCount > 0;
end;

function TPrimUndo.CaptureInverse: TPrimUndo;
var I, Index, InverseOperation: Integer;
    Kind: Byte;
    Snapshot, Prim: TObject;
    ID: TGUID;
    CapturedLots: TDictionary<TObject, Byte>;
procedure Capture(Snapshot: TObject; const ID: TGUID);
begin
 if Operation = LU_DeletedPrim then begin
  Result.AddPrimSnapshot(Snapshot, Mirror, False);
  exit;
 end;
 Prim := FoundPrim(nil, nil, ID, Index);
 if (Prim = nil) or (Prim.ClassType <> Snapshot.ClassType) then
  raise EInvalidOp.Create('Missing primitive for history replay: ' + GUIDToString(ID));
 Result.AddModifiedPrim(Prim);
 if Prim is TLot then CapturedLots.Add(Prim, 0);
end;
begin
 case Operation of
  LU_AddPrim: InverseOperation := LU_DeletedPrim;
  LU_DeletedPrim: InverseOperation := LU_AddPrim;
 else
  InverseOperation := LU_ModifiedPrim;
 end;
 Result := TPrimUndo.Create(Twigs, InverseOperation, Name);
 CapturedLots := nil;
 try
  try
   CapturedLots := TDictionary<TObject, Byte>.Create;
   for I := 0 to Mirror.Twigs.LotsCount - 1 do begin
    Snapshot := Mirror.Twigs.LAt(I);
    ID := TLot(Snapshot).GUID;
    Capture(Snapshot, ID);
   end;
   for I := 0 to Mirror.Twigs.AnyCount - 1 do begin
    Snapshot := Mirror.Twigs.AAt(I, Kind);
    ID := TPointDot(Snapshot).GUID;
    Capture(Snapshot, ID);
   end;
   if Operation <> LU_DeletedPrim then Result.CaptureSurvivingLinks(nil, CapturedLots);
  finally
   CapturedLots.Free;
  end;
 except
  Result.Free;
  raise;
 end;
end;

function TPrimUndo.ApplyReplay: Boolean;
var Applied, Expected: Integer;
begin
 inherited Undo(Twigs);
 Expected := Mirror.Twigs.LotsCount + Mirror.Twigs.AnyCount;
 case Operation of
  LU_AddPrim: Applied := UndoDelete;
  LU_ModifiedPrim: Applied := UndoUnModified;
  LU_DeletedPrim: Applied := UndoUnDeleted;
 else
  Applied := 0;
 end;
 Result := Applied = Expected;
end;

procedure TPrimUndo.ResolveSurvivingLinks(var Segments: TArray<Integer>);
var Link: TPair<Integer, TSurvivingTwigRef>;
    Lot: TLot;
    Index, SegmentIndex: Integer;
begin
 SetLength(Segments, Mirror.Twigs.TwigsCount);
 if FSurvivingTwigRefs = nil then exit;
 for Link in FSurvivingTwigRefs do begin
  Lot := FoundPrim(nil, nil, Link.Value.LotID, Index) as TLot;
  if (Lot = nil) or (Link.Value.CoordIndex >= Lot.Coord.Count) then
   raise EInvalidOp.Create('Missing contour for a shared segment: ' + GUIDToString(Link.Value.LotID));
  SegmentIndex := Abs(TLong(Lot.Coord[Link.Value.CoordIndex]).Num);
  if (SegmentIndex = 0) or (SegmentIndex >= Twigs.Twigs.TwigsCount) then
   raise EInvalidOp.Create('Invalid reference to a shared segment: ' + GUIDToString(Link.Value.LotID));
  Segments[Link.Key] := SegmentIndex;
 end;
end;

function TPrimUndo.DeletePrim(GUID: TGUID): Boolean;
var I:Integer;B:Byte;PD:TPointDot;
begin
 Result:=False;
 With Twigs do begin
  For I:=0 to Twigs.LotsCount-1 do If isEqualGUID(TLot(Twigs.LAt(I)).GUID,GUID) then begin
   If UpdateMessage.DeletePrim(Twigs.LAt(I)) then begin
    Twigs.AtDelete(TWG_Lot,I);Result:=True;
   end;
   exit;
  end;
  For I:=0 to Twigs.AnyCount-1 do begin
   PD:=Twigs.AAt(I,B);
   If B=TWG_Point then begin
    If isEqualGUID(PD.GUID,GUID) then begin
     If UpdateMessage.DeletePrim(Twigs.AAt(I,B)) then begin Twigs.DelAAt(I);Result:=True;end;
     exit;
    end;
   end else
   If B=TWG_Font then begin
    If isEqualGUID(TEFont(PD).GUID,GUID) then begin
     If UpdateMessage.DeletePrim(Twigs.AAt(I,B)) then begin Twigs.DelAAt(I);Result:=True;end;
     exit;
    end;
   end;
  end;
  For I:=0 to Twigs.Bitmaps.Count-1 do begin
   If isEqualGUID(Twigs.Bitmaps[I].GUID,GUID) then begin
    If UpdateMessage.DeletePrim(Twigs.Bitmaps[I]) then begin Twigs.Bitmaps.Bitmaps.AtFree(I);Result:=True;end;
    exit;
   end;
  end;
 end;
end;

function TPrimUndo.FoundPrim(Lot:TLot;Point:TPointDot;GUID:TGUID;var Index:Integer): TObject;
var I:Integer;B:Byte;PD:TPointDot;
begin
 Result:=nil;Index:=-1;
{ If Lot<>nil then begin
  If GUIDLots.Search(Lot,I) then begin
   Result:=GUIDLots[I];Index:=TLot(Result).ParentIndex;
  end else
   Writeln('NoLot');
 end else
 If Point<>nil then begin
  If GUIDPoints.Search(Point,I) then begin
   Result:=GUIDPoints[I];Index:=TPointDot(Result).ParentIndex;
  end else
   Writeln('NoPoint');
 end else With Twigs do
  For I:=0 to Twigs.Bitmaps.Count-1 do begin
   If isEqualGUID(Twigs.Bitmaps[I].GUID,GUID) then begin Result:=Twigs.Bitmaps[I];Index:=I;exit;end;
  end;
 exit;}
 With Twigs do begin
  For I:=0 to Twigs.LotsCount-1 do If isEqualGUID(TLot(Twigs.LAt(I)).GUID,GUID) then begin Result:=Twigs.LAt(I);Index:=I;exit;end;
  For I:=0 to Twigs.AnyCount-1 do begin
   PD:=Twigs.AAt(I,B);
   If B=TWG_Point then begin
    If isEqualGUID(PD.GUID,GUID) then begin Result:=Twigs.AAt(I,B);Index:=I;exit;end;
   end else
   If B=TWG_Font then begin
    If isEqualGuid(TEFont(Twigs.AAt(I,B)).GUID,GUID) then begin Result:=Twigs.AAt(I,B);Index:=I;exit;end;
   end;
  end;
  For I:=0 to Twigs.Bitmaps.Count-1 do begin
   If isEqualGUID(Twigs.Bitmaps[I].GUID,GUID) then begin Result:=Twigs.Bitmaps[I];Index:=I;exit;end;
  end;
 end;
end;

function TPrimUndo.Undo(TWGForm:TForm2 = nil): boolean;
var Lot:TLot;PD:TPointDot;Font:TEFont;Count:Integer;
begin
 Result:=Inherited Undo;
 Case Operation of
  LU_AddPrim:begin
              // удаление объекта, добавленного ранее
              Writeln('DelphiTest.dll -> UndoCol.DeleteObjects...');
              Count:=UndoDelete;
              if Count>0 then Writeln('DelphiTest.dll -> UndoCol.Deleted ',IntToStr(Count),' objects...') else
                              Writeln('DelphiTest.dll -> UndoCol.DeleteTransactionFailed.')
             end;
  LU_ModifiedPrim:begin
              Writeln('DelphiTest.dll -> UndoCol.UnModifiedObjects...');
                   Count:=UndoUnModified;
                   if Count>0 then Writeln('DelphiTest.dll -> UndoCol.Modified ',IntToStr(Count),' objects...') else
                              Writeln('DelphiTest.dll -> UndoCol.ModifyTransactionFailed.')
                  end;
  LU_DeletedPrim:begin
                  Writeln('DelphiTest.dll -> UndoCol.UnDeletedObjects...');
                  Count:=UndoUnDeleted;
                 end;
 end;
end;

function TPrimUndo.UndoDelete: Integer;
var I:Integer;B:Byte;PD:TPointDot;F:TEFont;
    Lot:tLot;
    ThisPack:Boolean;
begin
 Result:=0;
 ThisPack:=False;
// If Assigned(On
 For I:=Mirror.Twigs.LotsCount-1 downTo 0 do begin
  Lot:=Mirror.Twigs.LAt(I);
//  Writeln(1);
  If DeletePrim(Lot.GUID) then begin
   Inc(Result);
   ThisPack:=True;
  end;
 end;
//  Mirror.ClassBuildII;
//  Mirror.Pack(nil);
 For I:=Mirror.Twigs.AnyCount-1 downTo 0 do begin
  PD:=Mirror.Twigs.AAt(I,B);
  If B=TWG_Point then begin
   If DeletePrim(PD.GUID) then Inc(Result);
  end else If B=TWG_Font then begin
   If DeletePrim(TEFont(PD).GUID) then Inc(Result);
  end;
 end;
 For I:=Mirror.Twigs.Bitmaps.Count-1 downTo 0 do begin
   If DeletePrim(Mirror.Twigs.Bitmaps[I].GUID) then Inc(Result);
 end;
 If ThisPack then begin
   Twigs.ClassBuildII;
   Twigs.Pack(nil);
 end;
end;

function TPrimUndo.UndoUnModified: Integer;
var I,J,K:Integer;B:Byte;PD,PD1:TPointDot;F:TEFont;
    MirrorLot,Lot,FreeLot:TLot;
    Index:Integer;
    LotTwig,Twig:TTwig;
    FreeTwigCount:Integer;
    FreePoint:Pointer;
    LayerChange:Boolean;
    BM, BM1:TBmpMgr;
    MI:Integer;
    SnapshotRef, SnapshotIndex, SegmentIndex: Integer;
    RestoredSegments: TArray<Integer>;
//
Procedure UpdateFreeLot(ModifyFreeLot:boolean);
var K, SnapshotIndex: Integer;
begin
 for K := 0 to MirrorLot.Coord.Count - 1 do begin
  SnapshotIndex := Abs(TLong(MirrorLot.Coord[K]).Num);
  if RestoredSegments[SnapshotIndex] >= FreeTwigCount then RestoredSegments[SnapshotIndex] := 0;
 end;
 For K:=Twigs.Twigs.TwigsCount-1 downTo FreeTwigCount do Twigs.Twigs.AtDelete(Twg_Twig,K);
 Lot.Free;
 Twigs.Twigs.LotsLarge[Index]:=FreeLot;
 If FreeLot.Coord.Count=0 then Twigs.Twigs.AtDelete(TWG_Lot,Index) else
  If ModifyFreeLot then NotifyModifiedPrim(FreeLot);
end;
Procedure UpdateLot;
begin
 Lot.SetMinMax(Twigs.Twigs);
 FreeLot.Free;
end;
begin
 Result:=0;
 ResolveSurvivingLinks(RestoredSegments);
 try
//  CreateGUIDS;
// Writeln('+++++++++++++++++++++++++++Deleted=',Mirror.Twigs.LotsCount);
 For I:=Mirror.Twigs.LotsCount-1 downTo 0 do begin
  MirrorLot:=TLot(Mirror.Twigs.LAt(I));
//  WRiteln('MirrorLot = ',MirrorLot.GuidStr,' ',MirrorLot.Coord.Count);
  Lot:=TLot(FoundPrim(MirrorLot,nil,MirrorLot.GUID,Index));
  LayerChange:=True;
//  Writeln('I=',I,' ',Lot=nil);
  If Lot=nil then begin
   // добавляем псевдо-контур
   FreeLot:=TLot.Create(MirrorLot.ClassHandle.ID,MirrorLot.ClassHandle,MirrorLot.TypeLot);
   FreeLot.GUID:=MirrorLot.GUID;
//   Writeln('NirrorLotCoordCount=',MirrorLot.Coord.Count);
   try
    Twigs.Twigs.Insert(TWG_Lot,FreeLot,False);
   except
   //Writeln('Error GBFWUNDO =',FreeLot.ClassName);
   { For K:=0 to Twigs.Twigs.IndexLarge.Count-1 do begin
     Writeln('Klas=',TLot(Twigs.Twigs.IndexLarge[K]).ClassName);
    end;}
   end;              
   Index:=Twigs.Twigs.LotsCount-1;
   LayerChange:=False;
  end;                              
  If Index<>-1 then begin
   If LayerChange then LayerChange:=Round(MirrorLot.ClassCode*100)<>Round(Lot.ClassCode*100);
   //TLot(Twigs.Twigs.LotsLarge[Index]).Free;
   FreeLot:=Twigs.Twigs.LotsLarge[Index];// запоминаем контур к-й был перед заменой
                                         // если не удасться модифицировать контур -> вернем его по индексу Index
   FreeTwigCount:=Twigs.Twigs.TwigsCount;
   Lot:=TLotClass(MirrorLot.ClassType).CreateAsLotWithAll(MirrorLot);
   Lot.GUID:=FreeLot.GUID;
//   Writeln('UnModifiedUndo=====',Lot.GUIDStr,' ',Lot.Coord.Count);
   Twigs.Twigs.LotsLarge[Index]:=Lot;
 {перекладываем ветки в новом контуре}
//  Writeln('Pered_Twig= LotrCount=',Lot.Coord.Count,' MirrorCount=',MirrorLot.Coord.Count);
   for J := 0 to MirrorLot.Coord.Count - 1 do begin
    SnapshotRef := TLong(MirrorLot.Coord[J]).Num;
    SnapshotIndex := Abs(SnapshotRef);
    SegmentIndex := RestoredSegments[SnapshotIndex];
    if SegmentIndex = 0 then begin
     LotTwig := MirrorLot.GetTwig(Mirror.Twigs, J);
     Twig := TTwigClass(LotTwig.ClassType).CreateAsTwig(LotTwig, True);
     Twig.Calculate;
     Twigs.Twigs.Insert(TWG_Twig, Twig);
     SegmentIndex := Twigs.Twigs.TwigsCount - 1;
     RestoredSegments[SnapshotIndex] := SegmentIndex;
    end;
    if SnapshotRef < 0 then SegmentIndex := -SegmentIndex;
    TLong(Lot.Coord[J]).Num := SegmentIndex;
   end;
   If not LayerChange then begin
    if not NotifyModifiedPrim(Lot,True) then begin
     // возвращаем исходное состояние
     UpdateFreeLot(False);
    end else begin
     // принимаем контур
     Inc(Result);
     UpdateLot;
    end;
   end else begin // было изменение слоя
    NotifyDeletePrim(Lot);
    If not NotifyAddPrim(Lot) then begin
     UpdateFreeLot(True);
    end else begin
     Inc(Result);
     UpdateLot;
    end;
   end;
  end else raise Exception.Create('Undo.NotUnModified.NotFoundLotGUID = '+GUIDToString(MirrorLot.GUID));
 end;
 For I:=Mirror.Twigs.AnyCount-1 downTo 0 do begin
 end;
 For I:=Mirror.Twigs.AnyCount-1 downTo 0 do begin
  PD1:=Mirror.Twigs.AAt(I,B);
  If B=TWG_Point then begin
   PD:=FoundPrim(nil,PD1,PD1.GUID,Index) as TPointDot;
   LayerChange:=True;
   If PD=nil then begin
    FreePoint:=TPointDot.Create(ZNULL,0,0);
    Twigs.Twigs.Insert(TWG_Point,FreePoint);
    Index:=Twigs.Twigs.AnyCount-1;
    LayerChange:=False;                             
   end;
   If Index<>-1 then begin
    FreePoint:=Twigs.Twigs.AnyLarge[Index];
    if LayerChange then LayerChange:=Round(PD1.Code*100)<>Round(PD.Code*100);
    PD:=TPointClass(PD1.ClassType).CreateAsPointDot_(PD1,True);
    PD.GUID:=PD1.GUID;
    Twigs.Twigs.AnyLarge[Index]:=PD;
    If PD.Z<>ZNull then begin
     //проходим по контурам - меняем в треугольниках Z
     For MI:=0 to Twigs.Twigs.LotsCount-1 do TLot(Twigs.Twigs.LAt(MI)).Make3dPoint(Twigs.Twigs,PD);
    end;
    If not LayerChange then begin
     if not NotifyModifiedPrim(PD) then begin
      // возвращаем исходное состояние
      PD.Free;
      Twigs.Twigs.AnyLarge[Index]:=FreePoint;
      If TPointDot(FreePoint).XDot=ZNull then Twigs.Twigs.DelAAt(Index);
     end else begin
      Inc(Result);
{$IFDEF DEBUG}
      if Twigs.Undo <> nil then TUndo(Twigs.Undo).TracePoint('point.undo.restored', PD, Self);
{$ENDIF}
      TObject(FreePoint).Free;
     end;
    end else begin
     //OnDeletePrim(FreePoint);
     If not NotifyAddPrim(PD) then begin
      PD.Free;
      Twigs.Twigs.AnyLarge[Index]:=FreePoint;
      If TPointDot(FreePoint).XDot=ZNull then Twigs.Twigs.DelAAt(Index);// else OnModifiedPrim(FreePoint);
     end else begin
      Inc(Result);
      TObject(FreePoint).Free;
     end;
    end;
   end else raise Exception.Create('Undo.NotUnModified.NotFoundPointGUID = '+GUIDToString(PD.GUID));
  end else If B=TWG_Font then begin
   F:=FoundPrim(nil,nil,TEFont(PD).GUID,Index) as TEFont;
   If F<>nil then begin
    FreePoint:=Twigs.Twigs.AnyLarge[Index];
    F:=TEFont.CreateAsFont(F);
    F.GUID:=TEFont(FreePoint).GUID;
    Twigs.Twigs.AnyLarge[Index]:=F;
    if not NotifyModifiedPrim(F) then begin
     // возвращаем исходное состояние
     F.Free;
     Twigs.Twigs.AnyLarge[Index]:=FreePoint;
    end else begin
     Inc(Result);
     TObject(FreePoint).Free;
    end;
   end else raise Exception.Create('Undo.NotUnModified.NotFoundFontGUID = '+GUIDToString(TEFont(PD).GUID));
  end;
 end;
  For I:=Mirror.Twigs.Bitmaps.Count-1 downTo 0 do begin
   BM1:=Mirror.Twigs.Bitmaps[I];
   BM:=FoundPrim(nil,nil,BM1.GUID,Index) as TBmpMgr;
   LayerChange:=True;
   If BM=nil then begin
    // добавляем псевдо-контур
    FreePoint:=TBmpMgr.CreateAsParam(TBmpMgr(BM1).GetParams,TBmpMgr(BM1).BmName);;
    Twigs.Twigs.Bitmaps.Bitmaps.Insert(FreePoint);
    Index:=Twigs.Twigs.Bitmaps.Count-1;
    LayerChange:=False;
   end;
   If Index<>-1 then begin
    FreePoint:=Twigs.Twigs.Bitmaps[Index];
    BM:=TBmpMgr.CreateAsParam(TBmpMgr(BM1).GetParams,TBmpMgr(BM1).BmName);
    Twigs.Twigs.Bitmaps.Bitmaps[Index]:=BM;
    if not NotifyModifiedPrim(BM) then begin
     // возвращаем исходное состояние
     BM.Free;
     Twigs.Twigs.Bitmaps.Bitmaps[Index]:=FreePoint;
    end else begin
     Inc(Result);
     TObject(FreePoint).Free;
    end;
   end else
   {If Index<>-1 then begin // добавляем Bitmap

   end else }raise Exception.Create('Undo.NotUnModified.NotFoundBitmapGUID = '+GUIDToString(Bm.GUID));
  end;
 finally
//  FreeGUIDS;
  If Result<>0 then begin ClassRebuildIndex:=True;
  Twigs.ClassBuildII;
  If Mirror.Twigs.LotsCount>0 then begin
   Twigs.Pack(nil);
{$IFDEF DEBUG}
   if Twigs.Undo <> nil then
    for I := 0 to Mirror.Twigs.LotsCount - 1 do begin
     MirrorLot := Mirror.Twigs.LAt(I);
     Lot := TLot(FoundPrim(MirrorLot, nil, MirrorLot.GUID, Index));
     if Lot <> nil then TUndo(Twigs.Undo).TraceLotRefs('lot.refs.after_undo', Lot, Self);
    end;
{$ENDIF}
  end;
  end;
 // Writeln('CountLotsAfterUndo=',Twigs.Twigs.LotsCount,' ',Twigs.Twigs.AnyCount);
 { For I:=0 to Twigs.Twigs.LotsCount-1 do begin
   Writeln('Lot=',I,' Count=',TLot(Twigs.Twigs.LAt(I)).Coord.Count);
  end;}
 end;
end;


function TPrimUndo.UndoUnDeleted: Integer;
var I, J, FirstPoint, FirstLot, FirstTwig, ExistingIndex: Integer;
    SnapshotRef, SnapshotIndex, SegmentIndex: Integer;
    Kind: Byte;
    Snapshot, Point: TPointDot;
    SnapshotLot, Lot: TLot;
    SnapshotTwig, Twig: TTwig;
    RestoredSegments: TArray<Integer>;
begin
 Result := 0;
 if Mirror.Twigs.Bitmaps.Count > 0 then raise EInvalidOp.Create('Unsupported bitmap deletion undo');
 if (Mirror.Twigs.LotsCount = 0) and (Mirror.Twigs.AnyCount = 0) then exit;
 ResolveSurvivingLinks(RestoredSegments);
//
 FirstPoint := Twigs.Twigs.AnyCount;
 FirstLot := Twigs.Twigs.LotsCount;
 FirstTwig := Twigs.Twigs.TwigsCount;
 try
  for I := 0 to Mirror.Twigs.LotsCount - 1 do begin
   SnapshotLot := Mirror.Twigs.LAt(I);
   if FoundPrim(SnapshotLot, nil, SnapshotLot.GUID, ExistingIndex) <> nil then
    raise EInvalidOp.Create('Contour GUID already exists: ' + GUIDToString(SnapshotLot.GUID));
   Lot := TLotClass(SnapshotLot.ClassType).CreateAsLotWithAll(SnapshotLot);
   try
    Lot.GUID := SnapshotLot.GUID;
    for J := 0 to Lot.Coord.Count - 1 do begin
     SnapshotRef := TLong(Lot.Coord[J]).Num;
     SnapshotIndex := Abs(SnapshotRef);
     SegmentIndex := RestoredSegments[SnapshotIndex];
     if SegmentIndex = 0 then begin
      SnapshotTwig := SnapshotLot.GetTwig(Mirror.Twigs, J);
      Twig := TTwigClass(SnapshotTwig.ClassType).CreateAsTwig(SnapshotTwig, True);
      try
       Twig.Calculate;
       Twigs.Twigs.Insert(TWG_Twig, Twig);
      except
       Twig.Free;
       raise;
      end;
      SegmentIndex := Twigs.Twigs.TwigsCount - 1;
      RestoredSegments[SnapshotIndex] := SegmentIndex;
     end;
     if SnapshotRef < 0 then SegmentIndex := -SegmentIndex;
     TLong(Lot.Coord[J]).Num := SegmentIndex;
    end;
    Lot.SetMinMax(Twigs.Twigs);
    if not NotifyAddPrim(Lot) then raise EInvalidOp.Create('Contour restoration rejected: ' + GUIDToString(Lot.GUID));
    Twigs.Twigs.Insert(TWG_Lot, Lot);
   except
    Lot.Free;
    raise;
   end;
  end;
  for I := 0 to Mirror.Twigs.AnyCount - 1 do begin
   Snapshot := Mirror.Twigs.AAt(I, Kind);
   if Kind <> TWG_Point then raise EInvalidOp.Create('Unsupported primitive in deletion undo');
   if FoundPrim(nil, Snapshot, Snapshot.GUID, ExistingIndex) <> nil then
    raise EInvalidOp.Create('Point GUID already exists: ' + GUIDToString(Snapshot.GUID));
   Point := TPointClass(Snapshot.ClassType).CreateAsPointDot_(Snapshot, True);
   try
    Point.GUID := Snapshot.GUID;
    if not NotifyAddPrim(Point) then raise EInvalidOp.Create('Point restoration rejected: ' + GUIDToString(Point.GUID));
    Twigs.Twigs.Insert(TWG_Point, Point);
   except
    Point.Free;
    raise;
   end;
  end;
  ClassRebuildIndex := True;
  ClassRebuildSbor := True;
  Twigs.ClassBuildII;
 except
  for I := Twigs.Twigs.AnyCount - 1 downto FirstPoint do Twigs.Twigs.DelAAt(I);
  for I := Twigs.Twigs.LotsCount - 1 downto FirstLot do Twigs.Twigs.AtDelete(TWG_Lot, I);
  for I := Twigs.Twigs.TwigsCount - 1 downto FirstTwig do Twigs.Twigs.AtDelete(TWG_Twig, I);
  raise;
 end;
 Result := Twigs.Twigs.AnyCount - FirstPoint + Twigs.Twigs.LotsCount - FirstLot;
{$IFDEF DEBUG}
 if Twigs.Undo <> nil then begin
  for I := FirstLot to Twigs.Twigs.LotsCount - 1 do TUndo(Twigs.Undo).TraceLotRefs('lot.undo.undeleted', Twigs.Twigs.LAt(I), Self);
  for I := FirstPoint to Twigs.Twigs.AnyCount - 1 do TUndo(Twigs.Undo).TracePoint('point.undo.undeleted', Twigs.Twigs.AnyLarge[I], Self);
 end;
{$ENDIF}
end;


procedure TPrimUndo.CreateGUIDs;
var I:Integer;PD:TPointDot;W:Byte;
begin
 GUIDLots:=TGUIDLOts.Create(Twigs.Twigs.LotsCount);
 GUIDPoints:=TGUIDPoints.Create(Twigs.Twigs.AnyCount);
 For I:=0 to Twigs.Twigs.LotsCount-1 do begin GUIDLots.Insert(Twigs.Twigs.LAt(I));TLot(Twigs.Twigs.LAt(I)).ParentIndex:=I;end;
 For I:=0 to Twigs.Twigs.AnyCount-1 do begin
  PD:=Twigs.Twigs.AAt(I,W);
  If W = TWG_Point then begin GUIDPoints.Insert(PD);PD.ParentIndex:=I;end;
 end;
end;

procedure TPrimUndo.FreeGUIDs;
begin
 GUIDLots.DeleteAll;GUIDLots.Free;
 GUIDPOints.DeleteAll;GUIDPoints.Free;
end;

{ TGUIDLots }

function TGUIDLots.Compare(Key1, Key2: Pointer): Integer;
begin
 if TLot(Key1).GUIDStr<TLot(Key2).GUIDStr then compare:=1 else
 if TLot(Key1).Guidstr=TLot(Key2).Guidstr then
  compare:=0
  else compare:=-1;
end;

{ TGUIDPoints }

function TGUIDPoints.Compare(Key1, Key2: Pointer): Integer;
begin
 if TPointDot(Key1).Guidstr<TPointDot(Key2).Guidstr then compare:=1 else
 if TPointDot(Key1).Guidstr=TPointDot(Key2).Guidstr then
  compare:=0
  else compare:=-1;
end;

initialization
end.


function TPrimUndo.UndoUnModified: Integer;
var I,J,K:Integer;B:Byte;PD,PD1:TPointDot;F:TEFont;
    MirrorLot,Lot,FreeLot:TLot;
    Index:Integer;
    LotTwig,Twig:TTwig;
    FreeTwigCount:Integer;
    FreePoint:Pointer;
    LayerChange:Boolean;
    BM, BM1:TBmpMgr;
    MI:Integer;
    FreeCol:PCollection; // коллекция удаляемых контуров и точек
Procedure UpdateFreeLot(ModifyFreeLot:boolean);
var K:Integer;
begin
 For K:=Twigs.Twigs.TwigsCount-1 downTo FreeTwigCount do Twigs.Twigs.AtDelete(Twg_Twig,K);
 Lot.Free;
 Twigs.Twigs.LotsLarge[Index]:=FreeLot;
 If FreeLot.Coord.Count=0 then Twigs.Twigs.AtDelete(TWG_Lot,Index) else
  If ModifyFreeLot then OnModifiedPrim(FreeLot);
end;
Procedure UpdateLot;
begin
 Lot.SetMinMax(Twigs.Twigs);
 {If Lot.TypeLot=2 then} Lot.SetFromTwig(Twigs.Twigs);
// Inc(Result);
end;
begin
 Result:=0;
 Write('CGUIDs=',TimeToStr(Now));CreateGUIDS;Writeln('  ECGUIDs=',TimeToStr(Now));
 try
// Writeln('+++++++++++++++++++++++++++Deleted=',Mirror.Twigs.LotsCount);
 FreeCol:=PCollection.Create(1);
 For I:=Mirror.Twigs.LotsCount-1 downTo 0 do begin
  MirrorLot:=TLot(Mirror.Twigs.LAt(I));
  Lot:=TLot(FoundPrim(MirrorLot,nil,MirrorLot.GUID,Index));
  LayerChange:=True;
  If Index<>-1 then begin
//   If LayerChange then LayerChange:=Round(MirrorLot.ClassCode*100)<>Round(Lot.ClassCode*100);
   FreeLot:=Twigs.Twigs.LotsLarge[Index];// запоминаем контур к-й был перед заменой
                                         // если не удасться модифицировать контур -> вернем его по индексу Index
   FreeCol.Insert(FreeLot);
   FreeTwigCount:=Twigs.Twigs.TwigsCount;
  // Lot:=TLotClass(MirrorLot.ClassType).CreateAsLotWithAll(MirrorLot);
  // Lot.GUID:=MirrorLot.GUID;
//   Writeln('UnModifiedUndo=====',Lot.GUIDStr,' ',Lot.Coord.Count);
   Twigs.Twigs.LotsLarge[Index]:=MirrorLot;
 {перекладываем ветки в новом контуре}
//  Writeln('Pered_Twig= LotrCount=',Lot.Coord.Count,' MirrorCount=',MirrorLot.Coord.Count);
   For J:=0 to MirrorLot.Coord.Count-1 do begin
    // вставляем ветки в зеркало
    LotTwig:=MirrorLot.GetTwig(Mirror.Twigs,J);
   // Twig:=TTwigClass(LotTwig.ClassType).CreateAsTwig(LotTwig,True);
   // Twig.Calculate;
    {If Twig is tTwigArc then With TTwigArc(Twig) do begin
     Writeln('mirror...Radius =',Radius,' ',C.XDot,' ',C.YDot);
    end;}
    Twigs.Twigs.Insert(TWG_Twig,LotTwig);
    TLong(Lot.Coord[J]).Num:=(Twigs.Twigs.TwigsCount-1){*Trunc(TLong(mirrorLot.Coord[I]).Num/abs(TLong(mirrorLot.Coord[I]).Num))};
   end;
   UpdateLot;
   Inc(Result);
  end else raise Exception.Create('Undo.NotUnModified.NotFoundLotGUID = '+GUIDToString(MirrorLot.GUID));
 end;
 For I:=Mirror.Twigs.AnyCount-1 downTo 0 do begin
  PD1:=Mirror.Twigs.AAt(I,B);
  If B=TWG_Point then begin
   PD:=FoundPrim(nil,PD1,PD1.GUID,Index) as TPointDot;
   LayerChange:=True;
   If Index<>-1 then begin
    FreePoint:=Twigs.Twigs.AnyLarge[Index];
    FreeCol.Insert(FreePoint);
   // PD:=TPointDot.CreateAsPointDot(PD1,True);
    PD.GUID:=PD1.GUID;
    Twigs.Twigs.AnyLarge[Index]:=PD1;
    If PD.Z<>ZNull then begin
     //проходим по контурам - меняем в треугольниках Z
     For MI:=0 to Twigs.Twigs.LotsCount-1 do TLot(Twigs.Twigs.LAt(MI)).Make3dPoint(Twigs.Twigs,PD);
    end;
    Inc(Result);
   end else raise Exception.Create('Undo.NotUnModified.NotFoundPointGUID = '+GUIDToString(PD.GUID));
  end;
 end;
  For I:=Mirror.Twigs.Bitmaps.Count-1 downTo 0 do begin
   BM1:=Mirror.Twigs.Bitmaps[I];
   BM:=FoundPrim(nil,nil,BM1.GUID,Index) as TBmpMgr;
   LayerChange:=True;
   If Index<>-1 then begin
    FreePoint:=Twigs.Twigs.Bitmaps[Index];
    FreeCol.Insert(FreePoint);
//    BM:=TBmpMgr.CreateAsParam(TBmpMgr(BM1).GetParams,TBmpMgr(BM1).BmName);
    Twigs.Twigs.Bitmaps.Bitmaps[Index]:=BM1;
    Inc(Result);
   end else raise Exception.Create('Undo.NotUnModified.NotFoundBitmapGUID = '+GUIDToString(Bm.GUID));
  end;
 finally
  FreeCol.Free;
  FreeGUIDS;
  If Result<>0 then begin ClassRebuildIndex:=True;
  Twigs.ClassBuildII;
   With Mirror do begin
    Twigs.TwigsLarge.DeleteAll;
    Twigs.LotsLarge.DeleteAll;
    Twigs.AnyLarge.DeleteAll;
    Twigs.Bitmaps.Bitmaps.DeleteAll;
   end;
   Mirror.Free;Mirror:=nil;
  end;
 end;
end;

