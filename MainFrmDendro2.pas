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
  published
    ImageListDendro2: TImageList;
    btnPlantDeciduous: TSpeedButton;
    btnPlantConifer: TSpeedButton;
    btnPlantShrub: TSpeedButton;
    btnPlantTreeGroup: TSpeedButton;
    btnPlantShrubGroup: TSpeedButton;
    btnPerechetka: TSpeedButton;
    btnEditPlant: TSpeedButton;
    btnPlantOptions: TSpeedButton;
    procedure PlacePlantClick(Sender: TObject);
    procedure ShowPerechetka(Sender: TObject);
    procedure EditPlantClick(Sender: TObject);
    procedure PlantOptionsClick(Sender: TObject);
  private
    FShowPerechetkaAfterPlacement: Boolean;
    {$IFDEF ANDROID}
    procedure HistoryButtonApplyStyle(Sender: TObject);
    {$ENDIF}
    {$IFDEF MOUSE32}
    procedure ShowPerechetkaFor(const ActiveNumber: String);
    procedure PlantInserted(Sender: TObject; const Number: String);
    function SavePerechetkaChanges(const Changes: TArray<TPerechetkaChange>): Boolean;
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
     {$IFDEF ANDROID}, AppUI{$ENDIF}
     {$IFDEF MOUSE32}, objMouse32, objMouseDraw32, objTopo32, UndoColNew, GBFWUndo,
     newSelector, SelectedObjects, EcLot, objEditMap32{$ELSE}, EcDot{$ENDIF};

{$R *.fmx}

const InventoryNumberProperty: AnsiString = '*№Растения';
      ConditionDetailProperty: AnsiString = '*Уточнения состояния';
      PerechetkaProperties: array[TPerechetkaField] of AnsiString = ('*Порода', '*Количество, шт.',
  '*Диаметр на высоте 1.3м., см.', '*Высота, м.', '*Состояние',
  '*Характеристика состояния', '*Рекомендации по уходу', '*Тип насаждения', '*Жизненная форма ДИТ', '*Возраст, лет',
  '*Акция Миллион деревьев', '*Порода тип');

{$IFDEF ANDROID}
type
 TControlScaleAccess = class(TControl);

procedure TMainFormDendro2.HistoryButtonApplyStyle(Sender: TObject);
const GlyphDelta = 3;
var Glyph: TGlyph;
begin
 UIApplyButtonStyle(Sender);
 if not TButton(Sender).FindStyleResource<TGlyph>('glyphstyle', Glyph) then exit;
 if (Glyph.Width <= GlyphDelta) or (Glyph.Height <= GlyphDelta) then exit;
 Glyph.Stretch := True;
 TControlScaleAccess(Glyph).Scale.Point := TPointF.Create((Glyph.Width - GlyphDelta) / Glyph.Width, (Glyph.Height - GlyphDelta) / Glyph.Height);
end;
{$ENDIF}

procedure TMainFormDendro2.Loaded;
const SborGlyphSize = 20;
var Button: TSpeedButton;
    Glyph: TGlyph;
begin
{$IFDEF ANDROID}
 btnUndo.OnApplyStyleLookup := HistoryButtonApplyStyle;
 btnRedo.OnApplyStyleLookup := HistoryButtonApplyStyle;
{$ENDIF}
 inherited;
{$IFDEF ANDROID}
 if btnUndo.FindStyleResource('glyphstyle') <> nil then HistoryButtonApplyStyle(btnUndo);
 if btnRedo.FindStyleResource('glyphstyle') <> nil then HistoryButtonApplyStyle(btnRedo);
{$ENDIF}
 for Button in TArray<TSpeedButton>.Create(sbSborPoly, sbSborAuto, sbSborDosbor) do begin
  // Геометрия значка не зависит от размера кнопки и стиля платформы.
  Glyph := TGlyph.Create(Button);
  Glyph.Images := ImageListSbor;
  Glyph.ImageIndex := Button.ImageIndex;
  Glyph.SetBounds(0, 0, SborGlyphSize, SborGlyphSize);
  Glyph.Align := TAlignLayout.Center;
  Glyph.Parent := Button;
  Button.ImageIndex := -1;
 end;
end;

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

{$IFDEF MOUSE32}
procedure TMainFormDendro2.ShowPerechetka(Sender: TObject);
begin
 ShowPerechetkaFor('');
end;

procedure TMainFormDendro2.EditPlantClick(Sender: TObject);
var Sel: TSelectedObjects;
    Plant: TTD;
    I: Integer;
    Kind: Byte;
    Number, SelectedNumber: String;
begin
 Sel := nil;
 if MouseObject is TEditMap then Sel := TEditMap(MouseObject).Objects;
 SelectedNumber := '';
 if Sel <> nil then
  for I := 0 to Sel.Count - 1 do begin
   Plant := TTD(Sel[I]);
   if Plant is TPointDot then Kind := TWG_Point else
   if Plant is TLot then Kind := TWG_Lot else continue;
   Number := InventoryNumber(Plant, Kind);
   if (Number = '') or (PlantProperty(Plant, '#Статус') = 'Удаление') then continue;
   if (SelectedNumber <> '') and (SelectedNumber <> Number) then begin
    FMX.Dialogs.ShowMessage('Для редактирования выберите одно насаждение или группу.');
    exit;
   end;
   SelectedNumber := Number;
  end;
 if SelectedNumber = '' then begin
  FMX.Dialogs.ShowMessage('Выберите на карте насаждение с номером в перечётке.');
  exit;
 end;
 ShowPerechetkaFor(SelectedNumber);
end;

procedure TMainFormDendro2.PlantOptionsClick(Sender: TObject);
var Dialog: AppForms.TForm;
    Group: TGroupBox;
    ShowInventory: TRadioButton;

function AddChoice(const Text: String; Checked: Boolean; Y: Single): TRadioButton;
begin
 Result := TRadioButton.Create(Dialog);
 Result.Text := Text;
 Result.GroupName := 'DendroPlantPlacement';
 Result.Height := 34;
 Result.Position.Y := Y;
 Result.Align := TAlignLayout.Top;
 Result.Parent := Group;
 Result.IsChecked := Checked;
end;

begin
 Dialog := AppForms.TForm.CreateNew(Self);
 try
  Dialog.Caption := 'Параметры насаждений';
  Dialog.Position := TFormPosition.MainFormCenter;
  Dialog.BorderStyle := TFmxFormBorderStyle.Single;
  Dialog.DialogClientWidth := 300;
  Dialog.DialogClientHeight := 110;
  Group := TGroupBox.Create(Dialog);
  Group.Text := 'Установка ЗН';
  Group.Align := TAlignLayout.Client;
  Group.Margins.Rect := TRectF.Create(10, 8, 10, 10);
  Group.Padding.Rect := TRectF.Create(10, 20, 8, 0);
  Group.Parent := Dialog;
  ShowInventory := AddChoice('Выводить перечётку', FShowPerechetkaAfterPlacement, 0);
  AddChoice('Продолжать установку', not FShowPerechetkaAfterPlacement, 34);
  AppForms.ShowDialog(Dialog,
   procedure(Choice: TModalResult)
   begin
    FShowPerechetkaAfterPlacement := ShowInventory.IsChecked;
    TThread.ForceQueue(nil, Dialog.Free);
   end);
 except
  Dialog.Free;
  raise;
 end;
end;

procedure TMainFormDendro2.PlantInserted(Sender: TObject; const Number: String);
begin
 if (MouseObject = Sender) and FShowPerechetkaAfterPlacement then ShowPerechetkaFor(Number);
end;

procedure TMainFormDendro2.ShowPerechetkaFor(const ActiveNumber: String);
var Table: TFrmPerechetka;
    Rows: TArray<TPerechetkaRow>;
    MaxNumber, I: Integer;
    Kind: Byte;
    Number, SelectedNumber: String;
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
  SelectedNumber := ActiveNumber;
  if SelectedNumber = '' then SelectedNumber := IntToStr(MaxNumber);
  Table.LoadRows(Rows, SelectedNumber);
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
 if not SelectDendroZnak(PlantTag) then begin
  TSpeedButton(Sender).IsPressed := False;
  exit;
 end;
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
   Tool.OnPlantInserted := PlantInserted;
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
