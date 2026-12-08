unit UndoItem;

interface uses Collect, SelectorObj, UpdateMessages, WptForm2;
                                                             
type
// базовый объект обеспечивающий откат операции с восстановлением исходного состояния
 TUndoItem = class (TTwgObject)
  private
    FOnAddPrim: procAddPrim;
    FOnDeletePrim: procDeletePrim;    
    FOnModifiedPrim: procModifiedPrim;
  protected
   function NotifyModifiedPrim(Prim: TObject; UpdateSymbology: Boolean = False): Boolean;
   function NotifyAddPrim(Prim: TObject): Boolean;
   function NotifyDeletePrim(Prim: TObject): Boolean;
  public
  Twigs:TForm2;
  Mirror:TForm2;
  Prims:PCollection;
  SelectorState:TSelectorObj;
  Operation:Integer;
  Name:String;
  Constructor Create(Form:Pointer; Opr :Integer = 0);
  Destructor Destroy;override;
 {}
  Function Undo(TwgForm:TForm2 = nil):boolean;virtual;
 {события об изменении метрик объектов}
  Property OnModifiedPrim:procModifiedPrim read FOnModifiedPrim write FOnModifiedPrim;
  Property OnAddPrim:procAddPrim read FOnAddPrim write FOnAddPrim;
  Property OnDeletePrim:procDeletePrim read FOnDeletePrim write FOnDeletePrim;
 end;

implementation uses UndoColNew;

{ TUndoItem }

constructor TUndoItem.Create(Form: Pointer; Opr:Integer = 0);
begin
 If (Form<>nil){and not(TForm2(Form).MirrorObject)} then begin
  Twigs:=Form;
  Prims:=PCollection.Create(1);
  SelectorState:=TSelectorObj.Create(Twigs.V25); // запоминаем состояние селектора
  Operation:=Opr;
  Name:='SelectorState';
  Twigs.CreateObjectView(False);
  Mirror:=TForm2(Twigs.ObjView);
  if Twigs.Undo <> nil then begin
   OnModifiedPrim := TUndo(Twigs.Undo).OnModifiedPrim;
   OnDeletePrim := TUndo(Twigs.Undo).OnDeletePrim;
   OnAddPrim := TUndo(Twigs.Undo).OnAddPrim;
  end;
 end else Mirror:=nil;
end;

function TUndoItem.NotifyModifiedPrim(Prim: TObject; UpdateSymbology: Boolean): Boolean;
begin
 if Assigned(OnModifiedPrim) then exit(OnModifiedPrim(Prim, UpdateSymbology));
 if UpdateMessage <> nil then exit(UpdateMessage.ModifiedPrim(Prim, UpdateSymbology));
 Result := True;
end;

function TUndoItem.NotifyAddPrim(Prim: TObject): Boolean;
begin
 if Assigned(OnAddPrim) then exit(OnAddPrim(Prim));
 if UpdateMessage <> nil then exit(UpdateMessage.AddPrim(Prim));
 Result := True;
end;

function TUndoItem.NotifyDeletePrim(Prim: TObject): Boolean;
begin
 if Assigned(OnDeletePrim) then exit(OnDeletePrim(Prim));
 if UpdateMessage <> nil then exit(UpdateMessage.DeletePrim(Prim));
 Result := True;
end;

Function TUndoItem.Undo(TWGForm:TForm2 = nil):boolean;
begin
 Result:=True;
 SelectorState.Update; // возвращаем на предыдущий фрагмент
 Twigs.Modified:=True;
end;

destructor TUndoItem.Destroy;
begin
 If Twigs<>nil then begin
  Prims.Free;
  SelectorState.Free;
  If Mirror<>nil then Mirror.Free;
 end;
end;

end.
