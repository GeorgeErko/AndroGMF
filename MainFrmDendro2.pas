unit MainFrmDendro2;

interface

{$DEFINE MOUSE32}

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Graphics, FMX.Controls, FMX.Forms, FMX.Dialogs, FMX.StdCtrls,
  MainFrmDendro, System.Skia, System.ImageList, FMX.ImgList, InstLayerFrame,
  FMX.Ani, FMX.Layouts, FMX.Skia, FMX.Objects, FMX.Controls.Presentation, FrmPerechetka
  {$IFDEF MOUSE32}, EcDot, objMouseDendro{$ENDIF};

type
  TMainFormDendro2 = class(TMainFormDendro)
  private
    {$IFDEF MOUSE32}
    procedure ShowPerechetka(Sender: TObject);
    function SavePerechetkaChanges(const Changes: TArray<TPerechetkaChange>): Boolean;
    procedure PlacePlantClick(Sender: TObject);
    function NextPlantNumber: String;
    procedure NumberNewPlant(Sender: TObject; Draft: TPointDot; const Done: TDendroPointDone);
    {$ENDIF}
  protected
    procedure Loaded; override;
  public
    function CalcPerechetka(out MaxPlantNumber: Integer; CollectRows: Boolean = True): TArray<TPerechetkaRow>;
  end;

var
  MainFormDendro2: TMainFormDendro2;

implementation

uses System.Generics.Collections, WpTwigs, TwgDraw,
     WpTForm2, newConsts, newProperties, TextManager, FrameDendro, AppForms
     {$IFDEF MOUSE32}, objMouse32, objMouseDraw32, objTopo32, UndoColNew, GBFWUndo,
     newSelector{$ELSE}, EcDot{$ENDIF};

{$R *.fmx}

const InventoryNumberProperty: AnsiString = '*№Растения';
      ConditionDetailProperty: AnsiString = '*Уточнения состояния';
      PerechetkaProperties: array[TPerechetkaField] of AnsiString = ('*Порода', '*Количество, шт.',
  '*Диаметр на высоте 1.3м., см.', '*Высота, м.', '*Состояние',
  '*Характеристика состояния', '*Рекомендации по уходу', '*Тип насаждения', '*Жизненная форма ДИТ', '*Возраст, лет',
  '*Акция Миллион деревьев', '*Порода тип');

function CleanPlantValue(const Value: AnsiString): String;
begin
 Result := Trim(String(Value));
 if (Result = String(byLayer)) or (Result = String(byNone)) or (Result = '-') or (Result = '—') then Result := '';
end;

function PlantProperty(Plant: TTD; const Name: AnsiString): String;
begin
 Result := CleanPlantValue(Plant.GetProperty(Name));
end;

function InventoryNumber(Plant: TTD; Kind: Byte): String;
begin
 Result := '';
 case Kind of
  TWG_Point: if not (TPointDot(Plant).GetZnak in [34, 40, 97, 98, 99]) then exit;
  TWG_Lot: if Plant.GetPropValue(PerechetkaPropertyName(InventoryNumberProperty)) = nil then exit;
 else
  exit;
 end;
 Result := PlantProperty(Plant, PerechetkaPropertyName(InventoryNumberProperty));
 if (Result = '') and (Kind = TWG_Point) and (TPointDot(Plant).TextManager <> nil) then
  Result := Trim(String(TPointDot(Plant).TextManager.AttrValue('№ растения')));
 if (Result = '-') or (Result = '—') then Result := '';
end;

procedure TMainFormDendro2.Loaded;
{$IFDEF MOUSE32}
var Y: Single;
procedure AddButton(PlantTag: Integer; const Caption, Hint: String; Action: TNotifyEvent);
var Button: TSpeedButton;
begin
 Button := TSpeedButton.Create(Self);
 Button.Parent := pnlLeft;
 Button.Position.Y := Y;
 Button.Height := 36;
 Button.Align := TAlignLayout.Top;
 Button.Text := Caption;
 Button.Hint := Hint;
 Button.ShowHint := True;
 Button.Tag := PlantTag;
 if PlantTag >= 0 then Button.GroupName := 'PaintTools';
 Button.OnClick := Action;
 Y := Button.Position.Y + Button.Height;
end;
{$ENDIF}
begin
 inherited;
{$IFDEF MOUSE32}
 Y := pnlLeft.Height;
 AddButton(10, 'ЛД', 'Лиственное дерево', PlacePlantClick);
 AddButton(11, 'ХД', 'Хвойное дерево', PlacePlantClick);
 AddButton(12, 'К', 'Кустарник', PlacePlantClick);
 AddButton(1, 'ГД', 'Группа деревьев', PlacePlantClick);
 AddButton(0, 'ГК', 'Группа кустарников', PlacePlantClick);
 AddButton(-1, 'ПВ', 'Перечётка', ShowPerechetka);
{$ENDIF}
end;

{$IFDEF MOUSE32}
procedure TMainFormDendro2.ShowPerechetka(Sender: TObject);
var Table: TFrmPerechetka;
    Rows: TArray<TPerechetkaRow>;
    MaxNumber, I: Integer;
    Kind: Byte;
    Number: String;
    Point, Existing: TPointDot;
    Points: TDictionary<String, TPointDot>;
begin
 if TwgForm = nil then exit;
 Rows := CalcPerechetka(MaxNumber);
 Points := TDictionary<String, TPointDot>.Create;
 Table := nil;
 try
  for I := 0 to TwgForm.Twigs.AnyCount - 1 do begin
   Point := TwgForm.Twigs.AAt(I, Kind);
   if (Kind <> TWG_Point) or (PlantProperty(Point, '#Статус') = 'Удаление') then continue;
   Number := InventoryNumber(Point, Kind);
   if Number = '' then continue;
   if not Points.TryGetValue(Number, Existing) then Points.Add(Number, Point) else
   if (Point.GetZnak in [98, 99]) and not (Existing.GetZnak in [98, 99]) then Points[Number] := Point;
  end;
  Table := TFrmPerechetka.CreateNew(Self);
  Table.OnSaveChanges := SavePerechetkaChanges;
  Table.LoadRows(Rows, IntToStr(MaxNumber));
  Table.OnRowChanged :=
   procedure(const PlantNumber: String)
   var LinkedPoint: TPointDot;
   begin
    if Points.TryGetValue(PlantNumber, LinkedPoint) then CenterMapOn(LinkedPoint.XDot, LinkedPoint.YDot);
   end;
{$IFDEF ANDROID}
  AppForms.ShowDialog(Table,
   procedure(ModalResult: TModalResult)
   begin
    Table.OnRowChanged := nil;
    Points.Free;
   end);
 except
{$ELSE}
  Table.ShowModal;
 finally
{$ENDIF}
  Table.Free;
  Points.Free;
{$IFDEF ANDROID}
  raise;
{$ENDIF}
 end;
end;

function TMainFormDendro2.SavePerechetkaChanges(const Changes: TArray<TPerechetkaChange>): Boolean;
var I, ChangeIndex: Integer;
    Kind: Byte;
    Plant: TTD;
    Field: TPerechetkaField;
    Number: String;
    UndoItem: TPrimUndo;
    Pending: TPerechetkaChange;
    Snapshotted: Boolean;
    Indices: TDictionary<String, Integer>;
procedure ApplyProperty(const PropName: AnsiString; const Value: String);
var Stored: TPropValue;
    EncodedValue: AnsiString;
begin
 Stored := TPropValue(Plant.GetPropValue(PropName));
 EncodedValue := AnsiString(Value);
 if (Stored <> nil) and (Stored.Value = EncodedValue) then exit;
 if UndoItem = nil then begin
  UndoItem := TPrimUndo.Create(TwgForm, LU_ModifiedPrim, 'Перечётка');
  TUndo(TwgForm.Undo).AddUndoItem(UndoItem);
 end;
 if not Snapshotted then begin
  UndoItem.AddModifiedPrim(Plant);
  Snapshotted := True;
 end;
 Plant.SetProperty(PropName, EncodedValue);
end;
begin
 Result := False;
 if TwgForm = nil then exit;
 UndoItem := nil;
 Indices := TDictionary<String, Integer>.Create;
 try
  for I := 0 to High(Changes) do Indices.Add(Changes[I].Row.Number, I);
  for I := 0 to TwgForm.Twigs.AnyCount - 1 do begin
   Plant := TwgForm.Twigs.AAt(I, Kind);
   Number := InventoryNumber(Plant, Kind);
   if (Number = '') or (PlantProperty(Plant, '#Статус') = 'Удаление') then continue;
   Pending := Default(TPerechetkaChange);
   if Indices.TryGetValue(Number, ChangeIndex) then Pending := Changes[ChangeIndex];
   Snapshotted := False;
   ApplyProperty(PerechetkaPropertyName(InventoryNumberProperty), Number);
   for Field in Pending.Fields do
    ApplyProperty(PerechetkaPropertyName(PerechetkaProperties[Field]), Pending.Row.Values[Field]);
   if pfCondition in Pending.Fields then
    ApplyProperty(PerechetkaPropertyName(ConditionDetailProperty), Pending.Row.ConditionDetail);
  end;
 finally
  Indices.Free;
 end;
 if UndoItem <> nil then begin
  TwgForm.Modified := True;
  SceneDirty := True;
  if SkPainter <> nil then SkPainter.Redraw;
 end;
 Result := True;
end;

procedure TMainFormDendro2.PlacePlantClick(Sender: TObject);
var PlantTag, Operation, MaxNumber: Integer;
begin
 PlantTag := TComponent(Sender).Tag;
 if not SelectDendroZnak(PlantTag) then exit;
 Operation := mp_SetP;
 if (PlantTag in [0, 1]) and not cbOnlyAttr.IsChecked then begin
  CalcPerechetka(MaxNumber, False);
  if MaxNumber = MaxInt then begin
   FMX.Dialogs.ShowMessage('Достигнут максимальный номер насаждения.');
   exit;
  end;
  Operation := sysDrawLine;
 end;
 StartPointsTool(Operation,
  function: TKeyMouseHook
  var Tool: TMouseDendro;
  begin
   Tool := TMouseDendro.Create(TwgForm, nil);
   Tool.OnEditPoint := NumberNewPlant;
   if Operation = sysDrawLine then begin
    Tool.GroupSign := TopoZnakNum;
    Tool.OnNextGroupNumber := NextPlantNumber;
   end;
   Result := Tool;
  end);
 TSpeedButton(Sender).IsPressed := True;
end;

function TMainFormDendro2.NextPlantNumber: String;
var MaxNumber: Integer;
begin
 CalcPerechetka(MaxNumber, False);
 if MaxNumber = MaxInt then exit('');
 Result := IntToStr(MaxNumber + 1);
end;

procedure TMainFormDendro2.NumberNewPlant(Sender: TObject; Draft: TPointDot; const Done: TDendroPointDone);
var Number: String;
begin
 Number := NextPlantNumber;
 if Number = '' then FMX.Dialogs.ShowMessage('Достигнут максимальный номер насаждения.');
 Done(Number, nil);
end;
{$ENDIF}

function TMainFormDendro2.CalcPerechetka(out MaxPlantNumber: Integer; CollectRows: Boolean): TArray<TPerechetkaRow>;
var I, Index, Number: Integer;
    Kind: Byte;
    Plant: TTD;
    Key, Value: String;
    Field: TPerechetkaField;
    Row: TPerechetkaRow;
    Rows: TList<TPerechetkaRow>;
    Indices: TDictionary<String, Integer>;
procedure MergeField(const FieldName: AnsiString; FieldKind: TPerechetkaField; var CurrentValue: String);
begin
 Value := PlantProperty(Plant, PerechetkaPropertyName(FieldName));
 if Value = '' then exit;
 if CurrentValue = '' then CurrentValue := Value else
 if not SameText(CurrentValue, Value) then Include(Row.Conflicts, FieldKind);
end;
begin
 Result := nil;
 MaxPlantNumber := 0;
 if TwgForm = nil then exit;
 Rows := nil;
 Indices := nil;
 try
  if CollectRows then begin
   Rows := TList<TPerechetkaRow>.Create;
   Indices := TDictionary<String, Integer>.Create;
  end;
  for I := 0 to TwgForm.Twigs.AnyCount - 1 do begin
   Plant := TwgForm.Twigs.AAt(I, Kind);
   Key := InventoryNumber(Plant, Kind);
   if Key = '' then continue;
   if TryStrToInt(Key, Number) and (Number > MaxPlantNumber) then MaxPlantNumber := Number;
   if not CollectRows or (PlantProperty(Plant, '#Статус') = 'Удаление') then continue;
   if not Indices.TryGetValue(Key, Index) then begin
    Row := Default(TPerechetkaRow);
    Row.Number := Key;
    Index := Rows.Add(Row);
    Indices.Add(Key, Index);
   end;
   Row := Rows[Index];
   for Field := Low(TPerechetkaField) to High(TPerechetkaField) do
    MergeField(PerechetkaProperties[Field], Field, Row.Values[Field]);
   MergeField(ConditionDetailProperty, pfCondition, Row.ConditionDetail);
   Rows[Index] := Row;
  end;
  if CollectRows then Result := Rows.ToArray;
 finally
  Indices.Free;
  Rows.Free;
 end;
end;

end.
