unit FrmPerechetka;

interface

uses System.Classes, System.Types, System.UITypes, System.Rtti, System.Generics.Collections, FMX.Forms, FMX.Controls, FMX.Layouts, FMX.Graphics, FMX.Grid, FMX.StdCtrls, FMX.TextLayout, FrmSpeciesEditor, FrameDendroMultiChoice, PerechetkaUsage, AppForms{$IFDEF ANDROID}, System.Messaging{$ENDIF};

type
 TPerechetkaField = (pfSpecies, pfQuantity, pfDiameter, pfHeight, pfCondition, pfCharacteristics, pfConclusion, pfPlantationType, pfLifeForm, pfAge, pfAmd, pfSpeciesType);

 TPerechetkaFields = set of TPerechetkaField;

 TPerechetkaRow = record
  Number: String;
  ConditionDetail: String;
  Values: array[TPerechetkaField] of String;
  Conflicts: TPerechetkaFields;
 end;

 TPerechetkaChange = record
  Row: TPerechetkaRow;
  Fields: TPerechetkaFields;
 end;

 TPerechetkaSave = function(const Changes: TArray<TPerechetkaChange>): Boolean of object;
 TPerechetkaRowChange = reference to procedure(const Number: String);

 TSpeciesEntry = record
  Code: String;
  Name: String;
 end;

 TConditionCharacteristic = record
  Choice: TDendroChoice;
  Recommendations: TArray<TDendroChoice>;
 end;

 TConditionEntry = record
  Code: String;
  State: String;
  Detail: String;
  Characteristics: TArray<TConditionCharacteristic>;
 end;

 TSpeciesAction = (saSelect, saEdit, saAdd, saDelete);

 TFrmPerechetka = class(AppForms.TForm)
 private
  FGrid: TGrid;
  FDialogContent, FInventoryFooter: TLayout;
  {$IFDEF ANDROID}
  FUIMetricsSubscription: Integer;
  {$ENDIF}
  FRows: TArray<TPerechetkaRow>;
  FLastRowNumber: String;
  FPendingFields: TArray<TPerechetkaFields>;
  FFullNames, FExpandRows: TCheckBox;
  FSaveButton, FCancelButton: TButton;
  {$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
  FSeeMap: TCheckBox;
  {$ENDIF}
  FInventoryText: TTextLayout;
  FInventoryBoldFont: TFont;
  FNumericPanel: TPanel;
  FNumericLabel: TLabel;
  FNumericDecimal: TSpeedButton;
  FNumericRow: Integer;
  FNumericField: TPerechetkaField;
  FNumericFresh: Boolean;
  FNumericOriginal: String;
  FSpeciesPopup: TPopup;
  FSpeciesGrid: TGrid;
  FSpeciesRow: Integer;
  FDictionaryField: TPerechetkaField;
  FDictionaryOrder: TArray<Integer>;
  FUsage: TPerechetkaUsage;
  FConditions: TArray<TConditionEntry>;
  FConditionError: String;
  FPlantationTypes: TArray<TDendroChoice>;
  FPlantationTypeError: String;
  FConiferSpecies: TStringList;
  FAgesByDiameter: TDictionary<String, Integer>;
  FDictionaryCloseButton: TSpeedButton;
  FConditionIndex: Integer;
  FCharacteristicsFrame, FRecommendationsFrame: TDendroMultiChoiceFrame;
  FSpecies: TList<TSpeciesEntry>;
  FSpeciesPressIndex: Integer;
  FSpeciesAction: TSpeciesAction;
  FSpeciesEditor: TSpeciesEditorFrame;
  FSpeciesEditIndex: Integer;
  FSpeciesEditAction: TSpeciesAction;
  procedure StartCondition(Index: Integer);
  procedure ShowConditionFrame(Frame: TDendroMultiChoiceFrame);
  procedure ShowRecommendations(Sender: TObject);
  procedure BackToConditions(Sender: TObject);
  procedure BackToCharacteristics(Sender: TObject);
  procedure FinishCondition(Sender: TObject);
  procedure DictionaryOpened(Sender: TObject);
  procedure DictionaryClosed(Sender: TObject);
  procedure StageInventoryRow(Index: Integer; const Row: TPerechetkaRow; Fields: TPerechetkaFields);
  procedure CreateNumericPanel;
  procedure PositionNumericPanel(Column, Row: Integer);
  procedure OpenNumericPanel(Column, Row: Integer);
  procedure NumericButtonClick(Sender: TObject);
  procedure EditNumericValue(KeyCode: Integer);
  procedure CloseNumericPanel(Sender: TObject);
  procedure NextNumericCell(Sender: TObject);
  procedure CancelNumericValue(Sender: TObject);
  procedure SaveClick(Sender: TObject);
  procedure InventorySelectionChanged(Sender: TObject);
  procedure TrackUsage(const Row: TPerechetkaRow; Fields: TPerechetkaFields);
  function RankedChoices(Kind: TPerechetkaUsageKind; Choices: TArray<TDendroChoice>): TArray<TDendroChoice>;
  procedure FullNamesChanged(Sender: TObject);
  procedure InventoryShown(Sender: TObject);
  procedure InventoryGridResized(Sender: TObject);
  procedure ExpandRowsChanged(Sender: TObject);
  {$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
  procedure SeeMapChanged(Sender: TObject);
  {$ENDIF}
  procedure UpdateInventoryRowHeight;
  {$IFDEF ANDROID}
  procedure UIMetricsChanged(const Sender: TObject; const M: TMessage);
  {$ENDIF}
  function PrepareInventoryText(const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; Row: Integer; const Value: TValue; Measuring: Boolean): Boolean;
  function FindCondition(const Row: TPerechetkaRow): Integer;
  function SpeciesCode(const Name: String): String;
  procedure DrawInventoryCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
  procedure LoadSpecies;
  procedure LoadConditions;
  procedure LoadConiferSpecies(const Lines: TStrings);
  procedure LoadAges(const Lines: TStrings);
  procedure FillMissingAge(var Row: TPerechetkaRow; var Fields: TPerechetkaFields);
  procedure UpdateSpeciesType(var Row: TPerechetkaRow; var Fields: TPerechetkaFields);
  procedure LoadPlantationTypes;
  function PlantationTypeCode(const Name: String): String;
  function ApplySpeciesChange(Index: Integer; Action: TSpeciesAction; const Entry: TSpeciesEntry): Boolean;
  procedure SaveSpeciesEntry(Sender: TObject; const Code, FullName: String);
  procedure CloseSpeciesEditor(Sender: TObject);
  procedure RefreshSpeciesGrid;
  procedure SaveSpecies(const Entries: TList<TSpeciesEntry>);
  procedure EditSpecies(Index: Integer; Action: TSpeciesAction);
  procedure SpeciesMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
  procedure GetCell(Sender: TObject; const ACol, ARow: Integer; var Value: TValue);
  procedure GridCellClick(const Column: TColumn; const Row: Integer);
  procedure CloseSpeciesPopup(Sender: TObject);
  procedure ResizeSpeciesPopup(Sender: TObject);
  procedure FitGridColumns(Sender: TObject);
  procedure DrawSpeciesCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
  procedure SpeciesCellClick(const Column: TColumn; const Row: Integer);
 protected
  {$IF DEFINED(ANDROID) or DEFINED(WIN64)}
  procedure DoClose(var CloseAction: TCloseAction); override;
  {$ENDIF}
  procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
 public
  OnSaveChanges: TPerechetkaSave;
  OnRowChanged: TPerechetkaRowChange;
  constructor CreateNew(AOwner: TComponent; Dummy: NativeInt = 0); override;
  destructor Destroy; override;
  procedure LoadRows(const Rows: TArray<TPerechetkaRow>; const ActiveNumber: String);
 end;

implementation

uses System.SysUtils, System.IOUtils, System.Math, System.Generics.Defaults, FMX.Types, FMX.Grid.Style, FMX.ScrollBox, FMX.Dialogs, LBN, FrameDendro
 {$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win{$ENDIF}
 {$IFDEF WIN64}, newProcs, Writer{$ENDIF}
 {$IFDEF ANDROID}, FMX.DialogService.Async, AppUI{$ENDIF};

type
 TSpeciesGridPresentation = class(TStyledGrid)
  public
   property Content;
   property ContentLayout;
   property VScrollBar;
 end;

const
 {$IFDEF WIN64}
 InventoryWidthKey = 'Perechetka_Width';
 InventoryHeightKey = 'Perechetka_Height';
 {$ENDIF}
 {$IFDEF ANDROID}
 InventoryGridRule = 'ui:font-4 ui:header-2';
 InventoryCheckRule = 'ui:font-2 ui:check-2';
 {$ENDIF}
 InventoryColumnCount = 13;
 InventoryHeaders: array[0..InventoryColumnCount - 1] of String = ('№', 'Тип', 'ЖФ', 'Порода', 'Кол-во', 'Диаметр', 'Высота', 'Возраст', 'Состояние', 'Характеристики', 'Рекомендации', 'АМД', 'ПТ');
 PerechetkaColumnWidths: array[0..InventoryColumnCount - 1] of Integer = (44, 48, 46, 158, 62, 75, 63, 68, 89, 154, 148, 52, 46);
 FullNameColumnWidths: array[0..InventoryColumnCount - 1] of Integer = (44, 48, 46, 166, 62, 75, 63, 68, 146, 166, 160, 52, 46);
 PlantationTypeColumn = 1;
 LifeFormColumn = 2;
 TreeLifeForm = 'Дерево';
 ShrubLifeForm = 'Кустарник';
 SpeciesColumn = 3;
 QuantityColumn = 4;
 DiameterColumn = 5;
 HeightColumn = 6;
 AgeColumn = 7;
 ConditionColumn = 8;
 CharacteristicsColumn = 9;
 RecommendationsColumn = 10;
 AmdColumn = 11;
 SpeciesTypeColumn = 12;
 ConiferSpeciesType = 'Хвойное';
 DeciduousSpeciesType = 'Лиственное';
 InventoryFieldColumns: array[TPerechetkaField] of Integer = (SpeciesColumn, QuantityColumn, DiameterColumn, HeightColumn, ConditionColumn, CharacteristicsColumn, RecommendationsColumn, PlantationTypeColumn, LifeFormColumn, AgeColumn, AmdColumn, SpeciesTypeColumn);
 NumericColumns = [QuantityColumn, DiameterColumn, HeightColumn, AgeColumn];
 IntegerFields = [pfQuantity, pfAge];
 NumericBackspace = -1;
 NumericSeparator = -2;
 SpeciesColumnCount = DendroChoiceColumns;
 SpeciesButtonSize = 20;
 SpeciesButtonGap = 4;
 DefaultSpecies: array[0..20] of TSpeciesEntry = (
  (Code: 'ББ'; Name: 'Береза бородавчатая'),
  (Code: 'ТД'; Name: 'Тополь дрожащий'),
  (Code: 'КО'; Name: 'Клен остролистный'),
  (Code: 'Л'; Name: 'Липа'),
  (Code: 'И'; Name: 'Ива ломкая'),
  (Code: 'БС'; Name: 'Барбарис (кустарник)'),
  (Code: 'ЯД'; Name: 'Яблоня домашняя'),
  (Code: 'Р'; Name: 'Рябина'),
  (Code: 'О'; Name: 'Осина'),
  (Code: 'ВФ'; Name: 'Вишня фруктовая'),
  (Code: 'СЛИВА'; Name: 'Слива'),
  (Code: 'С'; Name: 'Сосна'),
  (Code: 'Е'; Name: 'Ель обыкновенная'),
  (Code: 'КЯ'; Name: 'Клен ясенелистный'),
  (Code: 'СУХОСТОЙ'; Name: 'Сухостой'),
  (Code: 'ЛИПА МЕЛ.'; Name: 'Липа мелколистная'),
  (Code: 'ЛИСТВЕННИЦА'; Name: 'Лиственница'),
  (Code: 'ЛЕЩИНА'; Name: 'Лещина'),
  (Code: 'ИВА ШЕРСТ'; Name: 'Ива шерстипобеговая'),
  (Code: 'БИОГР.'; Name: 'Биогруппа'),
  (Code: 'КЕДР'; Name: 'Кедр'));

constructor TFrmPerechetka.CreateNew(AOwner: TComponent; Dummy: NativeInt);
var I: Integer;
    Field: TPerechetkaField;
    WorkArea: TRectF;
    {$IFDEF WIN64}
    SavedSize: Integer;
    {$ENDIF}
    Column: TStringColumn;
    Options: TLayout;
    {$IFDEF ANDROID}
    OptionsScroll: THorzScrollBox;
    {$ENDIF}
begin
 {$IFDEF ANDROID}
 FUIMetricsSubscription := -1;
 {$ENDIF}
 inherited;
 Caption := 'Перечётка';
 Position := TFormPosition.MainFormCenter;
 Width := 1240;
 Height := 500;
 if AOwner is TCommonCustomForm then WorkArea := Screen.DisplayFromForm(TCommonCustomForm(AOwner)).Workarea
 else WorkArea := Screen.WorkAreaRect;
 {$IFDEF WIN64}
 SavedSize := GReadInteger(InventoryWidthKey, Width);
 if SavedSize > 0 then Width := SavedSize;
 SavedSize := GReadInteger(InventoryHeightKey, Height);
 if SavedSize > 0 then Height := SavedSize;
 if WorkArea.Height > 0 then Height := Min(Height, Trunc(WorkArea.Height));
 {$ENDIF}
 if WorkArea.Width > 0 then Width := Min(Width, Trunc(WorkArea.Width));
 {$IFDEF ANDROID}
 DialogClientWidth := 1240;
 DialogClientHeight := 500;
 if AOwner is TCommonCustomForm then
  DialogClientHeight := Min(DialogClientHeight, Max(260, TCommonCustomForm(AOwner).ClientHeight * 0.76));
 {$ENDIF}
 FDialogContent := TLayout.Create(Self);
 FDialogContent.Parent := Self;
 FDialogContent.Align := TAlignLayout.Client;
 FInventoryFooter := TLayout.Create(Self);
 FInventoryFooter.Parent := FDialogContent;
 FInventoryFooter.Align := TAlignLayout.Bottom;
 FInventoryFooter.Height := 34;
 FInventoryFooter.Padding.Rect := TRectF.Create(8, 4, 8, 4);
 FCancelButton := TButton.Create(Self);
 FCancelButton.Parent := FInventoryFooter;
 FCancelButton.Align := TAlignLayout.Right;
 FCancelButton.Width := 100;
 FCancelButton.Text := 'Отменить';
 FCancelButton.Cancel := True;
 FCancelButton.ModalResult := mrCancel;
 FSaveButton := TButton.Create(Self);
 FSaveButton.Parent := FInventoryFooter;
 FSaveButton.Position.X := -1;
 FSaveButton.Align := TAlignLayout.Right;
 FSaveButton.Width := 100;
 FSaveButton.Margins.Right := 8;
 FSaveButton.Text := 'Сохранить';
 FSaveButton.OnClick := SaveClick;
 {$IFDEF ANDROID}
 FCancelButton.Width := 84;
 FSaveButton.Width := 84;
 OptionsScroll := THorzScrollBox.Create(Self);
 OptionsScroll.Parent := FInventoryFooter;
 OptionsScroll.Align := TAlignLayout.Client;
 OptionsScroll.AutoHide := True;
 Options := TLayout.Create(Self);
 Options.Parent := OptionsScroll;
 Options.Height := FInventoryFooter.Height - FInventoryFooter.Padding.Top - FInventoryFooter.Padding.Bottom;
 {$ELSE}
 Options := FInventoryFooter;
 {$ENDIF}
 FFullNames := TCheckBox.Create(Self);
 FFullNames.Parent := Options;
 FFullNames.Align := TAlignLayout.Left;
 {$IFDEF ANDROID}
 FFullNames.Width := 154;
 {$ELSE}
 FFullNames.Width := 220;
 {$ENDIF}
 FFullNames.Text := 'Полные наименования';
 FFullNames.OnChange := FullNamesChanged;
 FExpandRows := TCheckBox.Create(Self);
 FExpandRows.Parent := Options;
 FExpandRows.Position.X := FFullNames.Width;
 FExpandRows.Align := TAlignLayout.Left;
 {$IFDEF ANDROID}
 FExpandRows.Width := 126;
 {$ELSE}
 FExpandRows.Width := 170;
 {$ENDIF}
 FExpandRows.Text := 'Раздвигать строки';
 FExpandRows.OnChange := ExpandRowsChanged;
 {$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
 FSeeMap := TCheckBox.Create(Self);
 FSeeMap.Parent := Options;
 FSeeMap.Position.X := FFullNames.Width + FExpandRows.Width;
 {$IFDEF ANDROID}
 FSeeMap.Width := 104;
 Options.Width := FFullNames.Width + FExpandRows.Width + FSeeMap.Width;
 {$ELSE}
 FSeeMap.Width := 130;
 {$ENDIF}
 FSeeMap.Align := TAlignLayout.Left;
 FSeeMap.Text := 'Вижу карту';
 FSeeMap.OnChange := SeeMapChanged;
 {$ENDIF}

 FGrid := TGrid.Create(Self);
 FGrid.Parent := FDialogContent;
 FGrid.Align := TAlignLayout.Client;
 FGrid.Options := FGrid.Options - [TGridOption.Editing, TGridOption.ColumnMove, TGridOption.ColumnResize, TGridOption.HeaderClick];
 FGrid.Model.ScrollDirections := TScrollDirections.Both;
 FGrid.RowCount := 0;
 FGrid.DefaultDrawing := False;
 for I := Low(InventoryHeaders) to High(InventoryHeaders) do begin
  Column := TStringColumn.Create(FGrid);
  Column.Parent := FGrid;
  Column.Header := InventoryHeaders[I];
  Column.HeaderSettings.StyledSettings := Column.HeaderSettings.StyledSettings - [TStyledSetting.Other];
  Column.HeaderSettings.TextSettings.HorzAlign := TTextAlign.Center;
  if I in NumericColumns + [0] then Column.HorzAlign := TTextAlign.Trailing;
  if I in [AmdColumn, SpeciesTypeColumn] then Column.HorzAlign := TTextAlign.Center;
  Column.Width := PerechetkaColumnWidths[I];
  Column.ReadOnly := True;
 end;
 for Field := Low(TPerechetkaField) to High(TPerechetkaField) do FGrid.Columns[InventoryFieldColumns[Field]].Tag := Ord(Field) + 1;
 FGrid.OnGetValue := GetCell;
 FGrid.OnCellClick := GridCellClick;
 FGrid.OnSelChanged := InventorySelectionChanged;
 CreateNumericPanel;
 FGrid.OnDrawColumnCell := DrawInventoryCell;
 FInventoryBoldFont := TFont.Create;

 FSpecies := TList<TSpeciesEntry>.Create;
 FConiferSpecies := TStringList.Create;
 FConiferSpecies.CaseSensitive := False;
 FConiferSpecies.Sorted := True;
 FConiferSpecies.Duplicates := dupIgnore;
 FAgesByDiameter := TDictionary<String, Integer>.Create;
 FUsage := TPerechetkaUsage.Create;
 LoadSpecies;
 LoadConditions;
 LoadPlantationTypes;
 FSpeciesRow := -1;
 FConditionIndex := -1;
 FSpeciesPressIndex := -1;
 FSpeciesPopup := TPopup.Create(Self);
 FSpeciesPopup.Parent := FDialogContent;
 FSpeciesPopup.PlacementTarget := FDialogContent;
 FSpeciesPopup.Placement := TPlacement.Center;
 FSpeciesPopup.BorderWidth := 0;
 FSpeciesPopup.DragWithParent := True;
 FSpeciesPopup.AniDuration := 0;

 FSpeciesGrid := TGrid.Create(Self);
 FSpeciesGrid.Parent := FSpeciesPopup;
 FSpeciesGrid.Align := TAlignLayout.Client;
 FSpeciesGrid.Options := [TGridOption.ColLines, TGridOption.RowLines];
 FSpeciesGrid.Model.ScrollDirections := TScrollDirections.Vertical;
 FSpeciesGrid.RowHeight := 54;
 RefreshSpeciesGrid;
 FSpeciesGrid.DefaultDrawing := False;
 for I := 0 to SpeciesColumnCount - 1 do begin
  Column := TStringColumn.Create(FSpeciesGrid);
  Column.Parent := FSpeciesGrid;
  Column.ReadOnly := True;
 end;
 FSpeciesGrid.OnDrawColumnCell := DrawSpeciesCell;
 FSpeciesGrid.OnCellClick := SpeciesCellClick;
 FSpeciesGrid.OnMouseDown := SpeciesMouseDown;

 FDictionaryCloseButton := TSpeedButton.Create(Self);
 FDictionaryCloseButton.Parent := FSpeciesPopup;
 FDictionaryCloseButton.SetBounds(0, 0, SpeciesButtonSize, SpeciesButtonSize);
 FDictionaryCloseButton.Text := '×';
 FDictionaryCloseButton.Hint := 'Закрыть справочник пород';
 FDictionaryCloseButton.ShowHint := True;
 FDictionaryCloseButton.OnClick := CloseSpeciesPopup;
 FDictionaryCloseButton.BringToFront;

 FSpeciesPopup.OnPopup := DictionaryOpened;
 FSpeciesPopup.OnClosePopup := DictionaryClosed;
 FSpeciesGrid.OnResize := FitGridColumns;
 FGrid.OnResize := InventoryGridResized;
 OnShow := InventoryShown;
 ResizeSpeciesPopup(nil);
 {$IFDEF ANDROID}
 UIMetricsChanged(nil, nil);
 FUIMetricsSubscription := TMessageManager.DefaultManager.SubscribeToMessage(TUIMetricsChangedMessage, UIMetricsChanged);
 {$ENDIF}
end;

{$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
procedure TFrmPerechetka.SeeMapChanged(Sender: TObject);
const MapViewAlpha = 185;
var ShowMap: Boolean;
{$IFDEF MSWINDOWS}
    Wnd: HWND;
    WindowStyle: NativeInt;
{$ENDIF}
begin
 ShowMap := FSeeMap.IsChecked;
 if FSpeciesEditor <> nil then ShowMap := ShowMap and not FSpeciesEditor.Visible;
{$IFDEF MSWINDOWS}
 Wnd := FmxHandleToHWND(Handle);
 if Wnd = 0 then exit;
 WindowStyle := GetWindowLongPtr(Wnd, GWL_EXSTYLE);
 if ShowMap then begin
  if (WindowStyle and WS_EX_LAYERED) = 0 then SetWindowLongPtr(Wnd, GWL_EXSTYLE, WindowStyle or WS_EX_LAYERED);
  SetLayeredWindowAttributes(Wnd, 0, MapViewAlpha, LWA_ALPHA);
 end else if (WindowStyle and WS_EX_LAYERED) <> 0 then begin
  SetWindowLongPtr(Wnd, GWL_EXSTYLE, WindowStyle and not NativeInt(WS_EX_LAYERED));
  RedrawWindow(Wnd, nil, 0, RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN);
 end;
{$ELSE}
 if ShowMap then begin
  SetDialogBackgroundOpacity(0.18);
  FGrid.Opacity := MapViewAlpha / 255;
 end else begin
  SetDialogBackgroundOpacity(1);
  FGrid.Opacity := 1;
 end;
{$ENDIF}
end;
{$ENDIF}

procedure TFrmPerechetka.InventoryShown(Sender: TObject);
begin
 {$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
 SeeMapChanged(nil);
 {$ENDIF}
 FGrid.ApplyStyleLookup;
 InventoryGridResized(nil);
 InventorySelectionChanged(nil);
end;

{$IF DEFINED(ANDROID) or DEFINED(WIN64)}
procedure TFrmPerechetka.DoClose(var CloseAction: TCloseAction);
begin
 {$IFDEF ANDROID}
 FSpeciesPopup.IsOpen := False;
 CloseAction := TCloseAction.caFree;
 {$ENDIF}
 inherited;
 {$IFDEF WIN64}
 if CloseAction = TCloseAction.caNone then exit;
 try
  GWriteInteger(InventoryWidthKey, Width);
  GWriteInteger(InventoryHeightKey, Height);
 except
  on E: Exception do WriteIn(['Не удалось сохранить размер окна перечётки: ', E.Message]);
 end;
 {$ENDIF}
end;
{$ENDIF}

destructor TFrmPerechetka.Destroy;
begin
 {$IFDEF ANDROID}
 if FUIMetricsSubscription >= 0 then
  TMessageManager.DefaultManager.Unsubscribe(TUIMetricsChangedMessage, FUIMetricsSubscription);
 {$ENDIF}
 if FGrid <> nil then begin
  FGrid.OnResize := nil;
  FGrid.OnSelChanged := nil;
  FGrid.OnDrawColumnCell := nil;
 end;
 FInventoryText.Free;
 FInventoryBoldFont.Free;
 if FSpeciesPopup <> nil then begin
  FSpeciesPopup.OnPopup := nil;
  FSpeciesPopup.OnClosePopup := nil;
 end;
 if FCharacteristicsFrame <> nil then FCharacteristicsFrame.Grid.OnResize := nil;
 if FRecommendationsFrame <> nil then FRecommendationsFrame.Grid.OnResize := nil;
 if FSpeciesGrid <> nil then begin
  FSpeciesGrid.OnResize := nil;
  FSpeciesGrid.OnDrawColumnCell := nil;
  FSpeciesGrid.OnCellClick := nil;
  FSpeciesGrid.OnMouseDown := nil;
 end;
 FSpecies.Free;
 FConiferSpecies.Free;
 FAgesByDiameter.Free;
 FUsage.Free;
 inherited;
end;

function SpeciesFileName: String;
begin
 Result := TPath.Combine(TPath.Combine(TPath.GetHomePath, 'GMF'), 'PerechetkaSpecies.tsv');
end;

procedure TFrmPerechetka.LoadSpecies;
var Lines: TStringList;
    Entry: TSpeciesEntry;
    I: Integer;
begin
 if not TFile.Exists(SpeciesFileName) then begin
  FSpecies.AddRange(DefaultSpecies);
  exit;
 end;
 Lines := TStringList.Create;
 try
  Lines.NameValueSeparator := #9;
  Lines.LoadFromFile(SpeciesFileName, TEncoding.UTF8);
  for I := 0 to Lines.Count - 1 do begin
   Entry.Code := Lines.Names[I];
   Entry.Name := Lines.ValueFromIndex[I];
   if (Entry.Code <> '') and (Entry.Name <> '') then FSpecies.Add(Entry);
  end;
 finally
  Lines.Free;
 end;
end;

procedure TFrmPerechetka.SaveSpecies(const Entries: TList<TSpeciesEntry>);
var Lines: TStringList;
    Entry: TSpeciesEntry;
begin
 Lines := TStringList.Create;
 try
  for Entry in Entries do Lines.Add(Entry.Code + #9 + Entry.Name);
  SaveInventoryTsv(Lines, SpeciesFileName);
 finally
  Lines.Free;
 end;
end;

procedure TFrmPerechetka.LoadConiferSpecies(const Lines: TStrings);
var Line, Name: String;
    InSection: Boolean;
begin
 InSection := False;
 for Line in Lines do begin
  Name := Trim(Line);
  if Name = '' then continue;
  if CharInSet(Name[1], [';', '#']) then continue;
  if Name[1] = '[' then begin
   if InSection then break;
   InSection := SameText(Name, '[Хвойные]');
   continue;
  end;
  if not InSection then continue;
  Name := GetProp0(Name);
  if Name <> '' then FConiferSpecies.Add(Name);
 end;
end;

function AgeLookupKey(const Category, Diameter: String): String;
var Value: Double;
    NumberFormat: TFormatSettings;
begin
 Result := '';
 NumberFormat := TFormatSettings.Invariant;
 if not TryStrToFloat(Trim(Diameter).Replace(',', '.'), Value, NumberFormat) then exit;
 if IsNan(Value) or IsInfinite(Value) or (Value <= 0) then exit;
 Result := Category.ToUpper + #9 + FloatToStr(Value, NumberFormat);
end;

procedure TFrmPerechetka.LoadAges(const Lines: TStrings);
var Line, Text, Category, Key: String;
    Parts: TArray<String>;
    InSection: Boolean;
    Age: Integer;
begin
 InSection := False;
 for Line in Lines do begin
  Text := Trim(Line);
  if Text = '' then continue;
  if CharInSet(Text[1], [';', '#']) then continue;
  if Text[1] = '[' then begin
   if InSection then break;
   InSection := SameText(Text, '[Возраст]', loUserLocale);
   continue;
  end;
  if not InSection then continue;
  Parts := Text.Split([#9]);
  if Length(Parts) <> 3 then continue;
  Category := Trim(Parts[0]);
  if not (SameText(Category, ConiferSpeciesType, loUserLocale) or SameText(Category, DeciduousSpeciesType, loUserLocale) or SameText(Category, ShrubLifeForm, loUserLocale)) then continue;
  if not TryStrToInt(Trim(Parts[2]), Age) then continue;
  if Age <= 0 then continue;
  Key := AgeLookupKey(Category, Parts[1]);
  if Key <> '' then FAgesByDiameter.AddOrSetValue(Key, Age);
 end;
end;

function ConditionUsageName(const State, Detail: String): String;
begin
 Result := '';
 if State <> '' then begin
  Result := State;
  if Detail <> '' then Result := Result + ' → ' + Detail;
 end;
end;

procedure TFrmPerechetka.LoadConditions;
const SectionName = '[Состояние+Уточнения состояния+Характеристика состояния+Рекомендации по уходу]';
var Lines: TStringList;
    FileName, Line, S, State: String;
    InSection: Boolean;
    Depth, C, H, R: Integer;
begin
 {$IFDEF ANDROID}
 FileName := DendroDictPath('Dendro.ini');
 {$ELSE}
 FileName := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Dendro.ini');
 {$ENDIF}
 Lines := TStringList.Create;
 try
  try
   LoadDictLines(FileName, Lines);
  except
   on E: Exception do begin
    FConditionError := 'Не удалось прочитать ' + FileName + sLineBreak + E.Message;
    exit;
   end;
  end;
  LoadConiferSpecies(Lines);
  LoadAges(Lines);
  InSection := False;
  State := '';
  C := -1;
  H := -1;
  for Line in Lines do begin
   S := Trim(Line);
   if (S = '') or CharInSet(S[1], [';', '#']) then continue;
   if S[1] = '[' then begin
    if InSection then break;
    InSection := SameText(S, SectionName);
    continue;
   end;
   if not InSection then continue;
   Depth := 0;
   while (Depth < Length(Line)) and (Line[Depth + 1] = #9) do Inc(Depth);
   case Depth of
    0: begin
     State := S;
     C := -1;
     H := -1;
    end;
    1: if State <> '' then begin
     C := Length(FConditions);
     SetLength(FConditions, C + 1);
     FConditions[C].Code := DendroInitials(State + ' ' + S);
     FConditions[C].State := State;
     FConditions[C].Detail := S;
     H := -1;
    end;
    2: if C >= 0 then begin
     H := Length(FConditions[C].Characteristics);
     SetLength(FConditions[C].Characteristics, H + 1);
     FConditions[C].Characteristics[H].Choice := MakeDendroChoice(S);
    end;
    3: if H >= 0 then begin
     R := Length(FConditions[C].Characteristics[H].Recommendations);
     SetLength(FConditions[C].Characteristics[H].Recommendations, R + 1);
     FConditions[C].Characteristics[H].Recommendations[R] := MakeDendroChoice(S);
    end;
   end;
  end;
  if Length(FConditions) = 0 then FConditionError := 'В Dendro.ini нет пар «Состояние → Уточнение состояния».';
 finally
  Lines.Free;
 end;
end;

function MakePlantationTypeChoice(const Name: String): TDendroChoice;
begin
 Result := MakeDendroChoice(Name.Replace('(', '').Replace(')', ''));
 Result.Name := Name;
end;

procedure TFrmPerechetka.LoadPlantationTypes;
const SectionName = '[*Тип насаждения=plantation_type]';
var Lines: TStringList;
    FileName, Line, Name: String;
    InSection: Boolean;
    I: Integer;
begin
 FileName := DendroDictPath('Dictionary_digits.txt');
 Lines := TStringList.Create;
 try
  try
   LoadDictLines(FileName, Lines);
  except
   on E: Exception do begin
    FPlantationTypeError := 'Не удалось прочитать ' + FileName + sLineBreak + E.Message;
    exit;
   end;
  end;
  InSection := False;
  for Line in Lines do begin
   Name := Trim(Line);
   if Name = '' then continue;
   if CharInSet(Name[1], [';', '#']) then continue;
   if Name[1] = '[' then begin
    if InSection then break;
    InSection := SameText(Name, SectionName);
    continue;
   end;
   if not InSection then continue;
   Name := GetProp0(Name);
   if Name = '' then continue;
   I := Length(FPlantationTypes);
   SetLength(FPlantationTypes, I + 1);
   FPlantationTypes[I] := MakePlantationTypeChoice(Name);
  end;
  AssignUniqueDendroCodes(FPlantationTypes);
  if Length(FPlantationTypes) = 0 then FPlantationTypeError := 'Нет значений в секции ' + SectionName + ' файла ' + FileName;
 finally
  Lines.Free;
 end;
end;

function TFrmPerechetka.PlantationTypeCode(const Name: String): String;
var Choice: TDendroChoice;
    FullName: String;
begin
 FullName := GetProp0(Trim(Name));
 if FullName = '' then exit('');
 for Choice in FPlantationTypes do
  if SameText(Choice.Name, FullName) then exit(Choice.Code);
 Choice := MakePlantationTypeChoice(FullName);
 Result := Choice.Code;
end;

procedure TFrmPerechetka.RefreshSpeciesGrid;
var Names: TArray<String>;
    I: Integer;
begin
 if FDictionaryField = pfCondition then begin
  SetLength(Names, Length(FConditions));
  for I := 0 to High(FConditions) do Names[I] := ConditionUsageName(FConditions[I].State, FConditions[I].Detail);
  FDictionaryOrder := FUsage.Rank(puCondition, Names);
  FSpeciesGrid.RowCount := (Length(Names) + SpeciesColumnCount - 1) div SpeciesColumnCount;
 end else if FDictionaryField = pfPlantationType then begin
  SetLength(Names, Length(FPlantationTypes));
  for I := 0 to High(FPlantationTypes) do Names[I] := FPlantationTypes[I].Name;
  FDictionaryOrder := FUsage.Rank(puPlantationType, Names);
  FSpeciesGrid.RowCount := (Length(Names) + SpeciesColumnCount - 1) div SpeciesColumnCount;
 end else begin
  SetLength(Names, FSpecies.Count);
  for I := 0 to FSpecies.Count - 1 do Names[I] := FSpecies[I].Name;
  FDictionaryOrder := FUsage.Rank(puSpecies, Names);
  FSpeciesGrid.RowCount := Length(Names) div SpeciesColumnCount + 1;
 end;
 FSpeciesGrid.Repaint;
end;

function TFrmPerechetka.RankedChoices(Kind: TPerechetkaUsageKind; Choices: TArray<TDendroChoice>): TArray<TDendroChoice>;
var Names: TArray<String>;
    Order: TArray<Integer>;
    I: Integer;
begin
 // Разрешаем одинаковые сокращения в исходном порядке до ранжирования.
 AssignUniqueDendroCodes(Choices);
 SetLength(Names, Length(Choices));
 for I := 0 to High(Choices) do Names[I] := Choices[I].Name;
 Order := FUsage.Rank(Kind, Names);
 SetLength(Result, Length(Order));
 for I := 0 to High(Order) do Result[I] := Choices[Order[I]];
end;

procedure TFrmPerechetka.LoadRows(const Rows: TArray<TPerechetkaRow>; const ActiveNumber: String);
var I: Integer;
begin
 FRows := Copy(Rows);
 FLastRowNumber := '';
 TArray.Sort<TPerechetkaRow>(FRows, TComparer<TPerechetkaRow>.Construct(
  function(const Left, Right: TPerechetkaRow): Integer
  var L, R: Integer;
  begin
   if TryStrToInt(Left.Number, L) then begin
    if not TryStrToInt(Right.Number, R) then exit(-1);
    if L < R then exit(-1);
    if L > R then exit(1);
   end else if TryStrToInt(Right.Number, R) then exit(1);
   Result := CompareText(Left.Number, Right.Number);
  end));
 FPendingFields := nil;
 SetLength(FPendingFields, Length(FRows));
 for I := 0 to High(FRows) do begin
  UpdateSpeciesType(FRows[I], FPendingFields[I]);
  FillMissingAge(FRows[I], FPendingFields[I]);
 end;
 FGrid.RowCount := Length(FRows);
 FGrid.Model.ClearCache;
 for I := 0 to High(FRows) do
  if FRows[I].Number = ActiveNumber then begin
   FGrid.Row := I;
   FGrid.Col := 1;
   break;
  end;
 UpdateInventoryRowHeight;
end;

function CharacteristicChoices(const Condition: TConditionEntry): TArray<TDendroChoice>;
var I: Integer;
begin
 SetLength(Result, Length(Condition.Characteristics));
 for I := 0 to High(Result) do Result[I] := Condition.Characteristics[I].Choice;
end;

function RecommendationChoices(const Condition: TConditionEntry; const SelectedCharacteristics: String): TArray<TDendroChoice>;
var Characteristic: TConditionCharacteristic;
    Choice: TDendroChoice;
    Choices: TList<TDendroChoice>;
    Seen, Names: TStringList;
    I: Integer;
begin
 Choices := TList<TDendroChoice>.Create;
 Seen := TStringList.Create;
 Names := TStringList.Create;
 try
  Names.Text := SelectedCharacteristics.Replace(',', sLineBreak);
  for I := 0 to Names.Count - 1 do Names[I] := Trim(Names[I]);
  if Trim(SelectedCharacteristics) = '' then Names.Add('*');
  for Characteristic in Condition.Characteristics do
   if Names.IndexOf(Characteristic.Choice.Name) >= 0 then
    for Choice in Characteristic.Recommendations do
     if Seen.IndexOf(Choice.Name) < 0 then begin
      Seen.Add(Choice.Name);
      Choices.Add(Choice);
     end;
  Result := Choices.ToArray;
 finally
  Names.Free;
  Seen.Free;
  Choices.Free;
 end;
end;

function ShortChoiceNames(const FullNames: String; Choices: TArray<TDendroChoice>): String;
var Choice: TDendroChoice;
    Name, Code: String;
begin
 Result := '';
 if FullNames = '' then exit;
 AssignUniqueDendroCodes(Choices);
 for Name in FullNames.Split([','], TStringSplitOptions.ExcludeEmpty) do begin
  Code := MakeDendroChoice(Trim(Name)).Code;
  for Choice in Choices do
   if SameText(Choice.Name, Trim(Name)) then begin
    Code := Choice.Code;
    break;
   end;
  if Result <> '' then Result := Result + ', ';
  Result := Result + Code;
 end;
end;

function TFrmPerechetka.FindCondition(const Row: TPerechetkaRow): Integer;
var I: Integer;
begin
 for I := 0 to High(FConditions) do
  if SameText(Row.Values[pfCondition], FConditions[I].State) and SameText(Row.ConditionDetail, FConditions[I].Detail) then exit(I);
 Result := -1;
end;

function TFrmPerechetka.SpeciesCode(const Name: String): String;
var Entry: TSpeciesEntry;
begin
 for Entry in FSpecies do
  if SameText(Entry.Name, Name) then exit(Entry.Code);
 Result := '';
end;

function LifeFormCode(const Name: String): String;
var FullName: String;
begin
 FullName := GetProp0(Trim(Name));
 if SameText(FullName, TreeLifeForm) or SameText(FullName, 'Д') then exit('Д');
 if SameText(FullName, ShrubLifeForm) or SameText(FullName, 'Куст') or SameText(FullName, 'К') then exit('К');
 Result := '';
end;

procedure TFrmPerechetka.UpdateSpeciesType(var Row: TPerechetkaRow; var Fields: TPerechetkaFields);
var Species, SpeciesType: String;
begin
 Species := GetProp0(Trim(Row.Values[pfSpecies]));
 SpeciesType := '';
 if (Species <> '') and (LifeFormCode(Row.Values[pfLifeForm]) <> 'К') then begin
  if FConiferSpecies.Count = 0 then exit;
  if FConiferSpecies.IndexOf(Species) >= 0 then SpeciesType := ConiferSpeciesType
  else SpeciesType := DeciduousSpeciesType;
 end;
 if (Row.Values[pfSpeciesType] = SpeciesType) and not (pfSpeciesType in Row.Conflicts) then exit;
 Row.Values[pfSpeciesType] := SpeciesType;
 Exclude(Row.Conflicts, pfSpeciesType);
 Include(Fields, pfSpeciesType);
end;

procedure TFrmPerechetka.FillMissingAge(var Row: TPerechetkaRow; var Fields: TPerechetkaFields);
var Category, Key: String;
    Age: Integer;
begin
 if (Row.Values[pfAge] <> '') or (Row.Values[pfDiameter] = '') then exit;
 if LifeFormCode(Row.Values[pfLifeForm]) = 'К' then Category := ShrubLifeForm
 else Category := Row.Values[pfSpeciesType];
 if Category = '' then exit;
 Key := AgeLookupKey(Category, Row.Values[pfDiameter]);
 if (Key = '') or not FAgesByDiameter.TryGetValue(Key, Age) then exit;
 Row.Values[pfAge] := IntToStr(Age);
 Include(Fields, pfAge);
end;

procedure TFrmPerechetka.GetCell(Sender: TObject; const ACol, ARow: Integer; var Value: TValue);
var Row: TPerechetkaRow;
    Field: TPerechetkaField;
    Index: Integer;
    Name: String;
    Choices: TArray<TDendroChoice>;
begin
 if (ARow < 0) or (ARow >= Length(FRows)) then exit;
 if ACol = 0 then begin
  Value := FRows[ARow].Number;
  exit;
 end;
 if (ACol < 0) or (ACol >= FGrid.ColumnCount) then exit;
 Index := FGrid.Columns[ACol].Tag;
 if Index = 0 then begin
  Value := '';
  exit;
 end;
 Row := FRows[ARow];
 Field := TPerechetkaField(Index - 1);
 Name := Row.Values[Field];
 if Field = pfAmd then begin
  if SameText(Name, 'Да') then Name := 'Да' else Name := 'Нет';
 end else if Field = pfSpeciesType then begin
  if SameText(Name, ConiferSpeciesType) then Name := 'Х' else
  if SameText(Name, DeciduousSpeciesType) then Name := 'Л' else Name := '';
 end else if Field = pfLifeForm then Name := LifeFormCode(Name) else
 if Field = pfPlantationType then Name := PlantationTypeCode(Name) else
 if Field = pfCondition then begin
  if FFullNames.IsChecked then begin
   if Row.ConditionDetail <> '' then
    if Name = '' then Name := Row.ConditionDetail else Name := Name + ' — ' + Row.ConditionDetail;
  end else begin
   Index := FindCondition(Row);
   if Index >= 0 then Name := FConditions[Index].Code;
  end;
 end else if (Field in [pfCharacteristics, pfConclusion]) and not FFullNames.IsChecked and (Name <> '') then begin
  Index := FindCondition(Row);
  if Index >= 0 then
   if Field = pfCharacteristics then Choices := CharacteristicChoices(FConditions[Index])
   else Choices := RecommendationChoices(FConditions[Index], Row.Values[pfCharacteristics]);
  Name := ShortChoiceNames(Name, Choices);
 end;
 Value := Name;
end;

function TFrmPerechetka.PrepareInventoryText(const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; Row: Integer; const Value: TValue; Measuring: Boolean): Boolean;
var Text, Code: String;
    BoldLength: Integer;
begin
 Text := Value.ToString;
 Result := (Text <> '') and (Bounds.Width > 6);
 if not Result then exit;
 BoldLength := 0;
 if Column.Index = SpeciesColumn then begin
  Code := SpeciesCode(Text);
  if Code <> '' then begin
   Text := Code + ': ' + Text;
   BoldLength := Length(Code);
  end;
 end else if (Column.Index in [PlantationTypeColumn, LifeFormColumn]) or not FFullNames.IsChecked then begin
  if (Column.Index <> ConditionColumn) or ((Row >= 0) and (Row < Length(FRows)) and (FindCondition(FRows[Row]) >= 0)) then
   BoldLength := Length(Text);
 end;
 if FInventoryText = nil then FInventoryText := TTextLayoutManager.DefaultTextLayout.Create(Canvas);
 FInventoryText.BeginUpdate;
 try
  FInventoryText.LayoutCanvas := Canvas;
  FInventoryText.ClearAttributes;
  FInventoryText.Font.Assign(Column.DefaultTextSettings.Font);
  FInventoryText.Color := Column.DefaultTextSettings.FontColor;
  FInventoryText.TopLeft := PointF(Bounds.Left + 3, Bounds.Top);
  FInventoryText.MaxSize := PointF(Max(0, Bounds.Width - 6), Bounds.Height);
  FInventoryText.VerticalAlign := TTextAlign.Center;
  FInventoryText.HorizontalAlign := TTextAlign.Leading;
  FInventoryText.WordWrap := FExpandRows.IsChecked;
  if Measuring then FInventoryText.Trimming := TTextTrimming.None
  else FInventoryText.Trimming := TTextTrimming.Character;
  FInventoryText.Text := Text;
  if BoldLength > 0 then begin
   FInventoryBoldFont.Assign(FInventoryText.Font);
   FInventoryBoldFont.Style := FInventoryBoldFont.Style + [TFontStyle.fsBold];
   FInventoryText.AddAttribute(TTextRange.Create(0, BoldLength), TTextAttribute.Create(FInventoryBoldFont, FInventoryText.Color));
  end;
 finally
  FInventoryText.EndUpdate;
 end;
end;

procedure TFrmPerechetka.DrawInventoryCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
begin
 if not (Column.Index in [PlantationTypeColumn, LifeFormColumn, SpeciesColumn, ConditionColumn, CharacteristicsColumn, RecommendationsColumn]) then begin
  Column.DefaultDrawCell(Canvas, Bounds, Row, Value, State);
  exit;
 end;
 if PrepareInventoryText(Canvas, Column, Bounds, Row, Value, False) then FInventoryText.RenderLayout(Canvas);
end;

procedure TFrmPerechetka.UpdateInventoryRowHeight;
var R, C, Height: Integer;
    CellWidth: Single;
    Canvas: TCanvas;
    Column: TColumn;
    Value: TValue;
begin
 if FGrid = nil then exit;
 // RowHeight = 0 использует штатную высоту строки из стиля FMX.
 Height := 0;
 if FExpandRows.IsChecked and (Length(FRows) > 0) then begin
  Canvas := FGrid.Canvas;
  if Canvas <> nil then
   for C in [SpeciesColumn, ConditionColumn, CharacteristicsColumn, RecommendationsColumn] do begin
    Column := FGrid.Columns[C];
    CellWidth := Column.Width - Column.Padding.Left - Column.Padding.Right;
    for R := 0 to High(FRows) do begin
     Value := TValue.Empty;
     GetCell(FGrid, C, R, Value);
     if PrepareInventoryText(Canvas, Column, TRectF.Create(0, 0, CellWidth, TTextLayout.MaxLayoutSize.Y),
      R, Value, True) then Height := Max(Height, Ceil(FInventoryText.TextHeight) + 8);
    end;
   end;
 end;
 if FGrid.RowHeight <> Height then FGrid.RowHeight := Height;
end;

procedure TFrmPerechetka.InventoryGridResized(Sender: TObject);
begin
 ResizeSpeciesPopup(Sender);
 UpdateInventoryRowHeight;
 if FNumericPanel.Visible then PositionNumericPanel(InventoryFieldColumns[FNumericField], FNumericRow);
end;

{$IFDEF ANDROID}
procedure TFrmPerechetka.UIMetricsChanged(const Sender: TObject; const M: TMessage);
begin
 UISetRule(FGrid, InventoryGridRule);
 UISetRule(FFullNames, InventoryCheckRule);
 UISetRule(FExpandRows, InventoryCheckRule);
 UISetRule(FSaveButton, 'ui:font-2');
 UISetRule(FCancelButton, 'ui:font-2');
 UISetRule(FSeeMap, InventoryCheckRule);
 UpdateInventoryRowHeight;
 FGrid.Repaint;
end;
{$ENDIF}

procedure TFrmPerechetka.ExpandRowsChanged(Sender: TObject);
var Col, Row: Integer;
begin
 Col := FGrid.Col;
 Row := FGrid.Row;
 UpdateInventoryRowHeight;
 if (Row >= 0) and (Row < FGrid.RowCount) then begin
  FGrid.SelectCell(Col, Row);
  if FGrid.CanFocus then FGrid.SetFocus;
  FGrid.ScrollToSelectedCell;
 end;
 FGrid.Repaint;
end;

procedure TFrmPerechetka.FullNamesChanged(Sender: TObject);
begin
 if FGrid = nil then exit;
 FGrid.Model.ClearCache;
 InventoryGridResized(FGrid);
 FGrid.Repaint;
end;

procedure TFrmPerechetka.InventorySelectionChanged(Sender: TObject);
var Number: String;
    Row: Integer;
begin
 if not Assigned(OnRowChanged) then exit;
 Row := FGrid.Row;
 if (Row < 0) or (Row >= Length(FRows)) then exit;
 Number := FRows[Row].Number;
 if Number = FLastRowNumber then exit;
 FLastRowNumber := Number;
 OnRowChanged(Number);
end;

procedure TFrmPerechetka.SaveClick(Sender: TObject);
var Changes: TArray<TPerechetkaChange>;
    I, Count: Integer;
begin
 if FNumericPanel.Visible then CloseNumericPanel(nil);
 Count := 0;
 for I := 0 to High(FPendingFields) do
  if FPendingFields[I] <> [] then Inc(Count);
 SetLength(Changes, Count);
 Count := 0;
 for I := 0 to High(FPendingFields) do
  if FPendingFields[I] <> [] then begin
   Changes[Count].Row := FRows[I];
   Changes[Count].Fields := FPendingFields[I];
   Inc(Count);
  end;
 if not Assigned(OnSaveChanges) or not OnSaveChanges(Changes) then begin
  FMX.Dialogs.ShowMessage('Не удалось сохранить перечётку.');
  exit;
 end;
 try
  FUsage.Save;
 except
  on E: Exception do FMX.Dialogs.ShowMessage('Перечётка сохранена. Не удалось обновить частоты выбора.' + sLineBreak + E.Message);
 end;
 EndDialog(mrOk);
end;

procedure TFrmPerechetka.TrackUsage(const Row: TPerechetkaRow; Fields: TPerechetkaFields);
var Name: String;
begin
 if pfPlantationType in Fields then FUsage.Add(puPlantationType, Row.Values[pfPlantationType]);
 if pfSpecies in Fields then FUsage.Add(puSpecies, Row.Values[pfSpecies]);
 if pfCondition in Fields then
  FUsage.Add(puCondition, ConditionUsageName(Row.Values[pfCondition], Row.ConditionDetail));
 if pfCharacteristics in Fields then
  for Name in Row.Values[pfCharacteristics].Split([','], TStringSplitOptions.ExcludeEmpty) do
   FUsage.Add(puCharacteristic, Name);
 if pfConclusion in Fields then
  for Name in Row.Values[pfConclusion].Split([','], TStringSplitOptions.ExcludeEmpty) do
   FUsage.Add(puRecommendation, Name);
end;

procedure TFrmPerechetka.CreateNumericPanel;
const KeyCodes: array[0..11] of Integer = (1, 2, 3, 4, 5, 6, 7, 8, 9, NumericSeparator, 0, NumericBackspace);
var I: Integer;
    Button: TSpeedButton;
function AddButton(const Caption: String; X, Y, W, H: Single; Click: TNotifyEvent): TSpeedButton;
begin
 Result := TSpeedButton.Create(Self);
 Result.Parent := FNumericPanel;
 Result.SetBounds(X, Y, W, H);
 Result.Text := Caption;
 Result.OnClick := Click;
end;
begin
 FNumericPanel := TPanel.Create(Self);
 FNumericPanel.Visible := False;
 FNumericPanel.Parent := FDialogContent;
 FNumericPanel.Width := 148;
 FNumericPanel.Height := 228;
 FNumericLabel := TLabel.Create(Self);
 FNumericLabel.Parent := FNumericPanel;
 FNumericLabel.SetBounds(6, 3, 136, 24);
 FNumericLabel.StyledSettings := FNumericLabel.StyledSettings - [TStyledSetting.Other];
 FNumericLabel.TextSettings.HorzAlign := TTextAlign.Trailing;
 for I := Low(KeyCodes) to High(KeyCodes) do begin
  Button := AddButton('', 4 + (I mod 3) * 47, 30 + (I div 3) * 34, 45, 32, NumericButtonClick);
  Button.Tag := KeyCodes[I];
  case KeyCodes[I] of
   NumericSeparator: begin
    FNumericDecimal := Button;
    Button.Text := FormatSettings.DecimalSeparator;
   end;
   NumericBackspace: Button.Text := '←';
  else
   Button.Text := IntToStr(KeyCodes[I]);
  end;
 end;
 AddButton('Отмена', 4, 168, 68, 26, CancelNumericValue);
 AddButton('>>', 76, 168, 68, 26, NextNumericCell);
 AddButton('Закрыть', 4, 198, 140, 26, CloseNumericPanel);
end;

procedure TFrmPerechetka.PositionNumericPanel(Column, Row: Integer);
const Gap = 4;
var Bounds: TRect;
    RightAnchor, LeftAnchor: TPointF;
    Presentation: TSpeciesGridPresentation;
    CoordinateSpace: TControl;
    X: Single;
begin
 Bounds := FGrid.CellRect(Column, Row);
 CoordinateSpace := FGrid;
 if FGrid.HasPresentationProxy and (FGrid.PresentationProxy.Receiver is TStyledGrid) then begin
  Presentation := TSpeciesGridPresentation(FGrid.PresentationProxy.Receiver);
  if Presentation.Content <> nil then CoordinateSpace := Presentation.Content;
 end;
 RightAnchor := FDialogContent.AbsoluteToLocal(CoordinateSpace.LocalToAbsolute(PointF(Bounds.Right, Bounds.Top)));
 LeftAnchor := FDialogContent.AbsoluteToLocal(CoordinateSpace.LocalToAbsolute(PointF(Bounds.Left, Bounds.Top)));
 X := RightAnchor.X + Gap;
 if (X + FNumericPanel.Width > FDialogContent.Width) and (LeftAnchor.X >= FNumericPanel.Width + Gap) then
  X := LeftAnchor.X - FNumericPanel.Width - Gap;
 FNumericPanel.Position.X := EnsureRange(X, 0, Max(0, FDialogContent.Width - FNumericPanel.Width));
 FNumericPanel.Position.Y := EnsureRange(RightAnchor.Y, 0, Max(0, FDialogContent.Height - FNumericPanel.Height));
end;

procedure TFrmPerechetka.OpenNumericPanel(Column, Row: Integer);
begin
 FNumericRow := Row;
 FNumericField := TPerechetkaField(FGrid.Columns[Column].Tag - 1);
 FNumericOriginal := FRows[Row].Values[FNumericField];
 FNumericLabel.Text := FNumericOriginal;
 FNumericFresh := True;
 FNumericDecimal.Enabled := not (FNumericField in IntegerFields);
 PositionNumericPanel(Column, Row);
 FNumericPanel.Visible := True;
 FNumericPanel.BringToFront;
 FGrid.SetFocus;
end;

procedure TFrmPerechetka.NumericButtonClick(Sender: TObject);
begin
 EditNumericValue(TComponent(Sender).Tag);
end;

procedure TFrmPerechetka.EditNumericValue(KeyCode: Integer);
var Text: String;
begin
 Text := FRows[FNumericRow].Values[FNumericField];
 case KeyCode of
  NumericBackspace:
   if Text <> '' then Delete(Text, Length(Text), 1);
  NumericSeparator: begin
   if FNumericField in IntegerFields then exit;
   if FNumericFresh then Text := '';
   if (Pos(',', Text) > 0) or (Pos('.', Text) > 0) then exit;
   if Text = '' then Text := '0';
   Text := Text + FormatSettings.DecimalSeparator;
  end;
  0..9: begin
   if FNumericFresh then Text := '';
   Text := Text + IntToStr(KeyCode);
  end;
 else
  exit;
 end;
 FNumericFresh := False;
 FRows[FNumericRow].Values[FNumericField] := Text;
 FNumericLabel.Text := Text;
 FGrid.Model.GetValue(InventoryFieldColumns[FNumericField], FNumericRow, True);
 FGrid.Repaint;
end;

procedure TFrmPerechetka.CloseNumericPanel(Sender: TObject);
var Updated: TPerechetkaRow;
    Text: String;
begin
 if not FNumericPanel.Visible then exit;
 FNumericPanel.Visible := False;
 if FNumericFresh then exit;
 Updated := FRows[FNumericRow];
 Text := Updated.Values[FNumericField];
 if (Text <> '') and (Text[Length(Text)] = FormatSettings.DecimalSeparator) then SetLength(Text, Length(Text) - 1);
 if Text = FNumericOriginal then begin
  FRows[FNumericRow].Values[FNumericField] := FNumericOriginal;
  FGrid.Model.GetValue(InventoryFieldColumns[FNumericField], FNumericRow, True);
  FGrid.Repaint;
  exit;
 end;
 Updated.Values[FNumericField] := Text;
 StageInventoryRow(FNumericRow, Updated, [FNumericField]);
end;

procedure TFrmPerechetka.NextNumericCell(Sender: TObject);
var Row, NextColumn: Integer;
begin
 if not FNumericPanel.Visible then exit;
 Row := FNumericRow;
 NextColumn := InventoryFieldColumns[FNumericField] + 1;
 CloseNumericPanel(nil);
 if NextColumn >= FGrid.ColumnCount then exit;
 FGrid.SelectCell(NextColumn, Row);
 FGrid.ScrollToSelectedCell;
 GridCellClick(FGrid.Columns[NextColumn], Row);
end;

procedure TFrmPerechetka.CancelNumericValue(Sender: TObject);
begin
 if not FNumericPanel.Visible then exit;
 FNumericPanel.Visible := False;
 FRows[FNumericRow].Values[FNumericField] := FNumericOriginal;
 FGrid.Model.GetValue(InventoryFieldColumns[FNumericField], FNumericRow, True);
 FGrid.Repaint;
end;

procedure TFrmPerechetka.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
{$IFDEF WIN64}
var KeyCode: Integer;
{$ENDIF}
begin
 if (FNumericPanel <> nil) and FNumericPanel.Visible then begin
  if Key = 0 then begin
   if KeyChar = #13 then Key := vkReturn;
   if KeyChar = #27 then Key := vkEscape;
  end;
  case Key of
   vkEscape: CancelNumericValue(nil);
   vkReturn: NextNumericCell(nil);
  else
{$IFDEF WIN64}
   if Shift * [ssCtrl, ssAlt, ssCommand] = [] then begin
    if (Key = vkBack) or (KeyChar = #8) then KeyCode := NumericBackspace else
    if (Key = vkDecimal) or CharInSet(KeyChar, ['.', ',']) then KeyCode := NumericSeparator else
    if CharInSet(KeyChar, ['0'..'9']) then KeyCode := Ord(KeyChar) - Ord('0') else
    if (KeyChar = #0) and (Key >= vk0) and (Key <= vk9) then KeyCode := Key - vk0 else
    if (KeyChar = #0) and (Key >= vkNumpad0) and (Key <= vkNumpad9) then KeyCode := Key - vkNumpad0 else
     KeyCode := Low(Integer);
    if KeyCode <> Low(Integer) then begin
     EditNumericValue(KeyCode);
     Key := 0;
     KeyChar := #0;
     exit;
    end;
   end;
{$ENDIF}
   inherited;
   exit;
  end;
  Key := 0;
  KeyChar := #0;
  exit;
 end;
 inherited;
end;

procedure TFrmPerechetka.GridCellClick(const Column: TColumn; const Row: Integer);
var Updated: TPerechetkaRow;
begin
 if (Row < 0) or (Row >= Length(FRows)) then exit;
 if FNumericPanel.Visible then begin
  if (Row = FNumericRow) and (Column.Index = InventoryFieldColumns[FNumericField]) then exit;
  CloseNumericPanel(nil);
 end;
 if Column.Index in NumericColumns then begin
  OpenNumericPanel(Column.Index, Row);
  exit;
 end;
 if Column.Index = AmdColumn then begin
  Updated := FRows[Row];
  if SameText(Updated.Values[pfAmd], 'Да') then Updated.Values[pfAmd] := 'Нет'
  else Updated.Values[pfAmd] := 'Да';
  StageInventoryRow(Row, Updated, [pfAmd]);
  exit;
 end;
 if Column.Index = LifeFormColumn then begin
  Updated := FRows[Row];
  if LifeFormCode(Updated.Values[pfLifeForm]) = 'Д' then Updated.Values[pfLifeForm] := ShrubLifeForm
  else Updated.Values[pfLifeForm] := TreeLifeForm;
  StageInventoryRow(Row, Updated, [pfLifeForm]);
  exit;
 end;
 if not (Column.Index in [PlantationTypeColumn, SpeciesColumn, ConditionColumn]) then exit;
 if (Column.Index = PlantationTypeColumn) and (Length(FPlantationTypes) = 0) then begin
  FMX.Dialogs.ShowMessage(FPlantationTypeError);
  exit;
 end;
 if (Column.Index = ConditionColumn) and (Length(FConditions) = 0) then begin
  FMX.Dialogs.ShowMessage(FConditionError);
  exit;
 end;
 FDictionaryField := TPerechetkaField(Column.Tag - 1);
 RefreshSpeciesGrid;
 FSpeciesRow := Row;
 FSpeciesPressIndex := -1;
 ResizeSpeciesPopup(FGrid);
 FSpeciesPopup.IsOpen := True;
 FSpeciesGrid.SetTopLeft(0, 0);
end;

procedure TFrmPerechetka.CloseSpeciesPopup(Sender: TObject);
begin
 FSpeciesPopup.IsOpen := False;
 FSpeciesRow := -1;
 FSpeciesPressIndex := -1;
end;

procedure TFrmPerechetka.ResizeSpeciesPopup(Sender: TObject);
begin
 FitGridColumns(FGrid);
 FSpeciesPopup.PopupFormSize := TSizeF.Create(FDialogContent.Width, FDialogContent.Height);
end;

function GridColumnBudget(Grid: TGrid): Integer;
const DefaultScrollbarSpace = 16;
var Presentation: TSpeciesGridPresentation;
    Width, ScrollbarSpace: Single;
    Separators: Integer;
begin
 Width := Grid.Width;
 ScrollbarSpace := DefaultScrollbarSpace;
 Separators := Grid.ColumnCount;
 if Grid.HasPresentationProxy and (Grid.PresentationProxy.Receiver is TStyledGrid) then begin
  Presentation := TSpeciesGridPresentation(Grid.PresentationProxy.Receiver);
  Separators := Grid.ColumnCount * Presentation.ColumnThickness;
  if (Presentation.VScrollBar <> nil) and (Presentation.VScrollBar.Width > 0) then
   ScrollbarSpace := Presentation.VScrollBar.Width + Presentation.VScrollBar.Margins.Left + Presentation.VScrollBar.Margins.Right;
  if (Presentation.ContentLayout <> nil) and (Presentation.ContentLayout.Width > 0) then begin
   Width := Presentation.ContentLayout.Width;
   // Когда полоса уже видна, рабочая область может уже быть сужена стилем.
   if (Presentation.VScrollBar <> nil) and Presentation.VScrollBar.Visible then
    Width := Min(Width, Grid.Width - ScrollbarSpace)
   else Width := Min(Width, Grid.Width) - ScrollbarSpace;
  end else Width := Width - ScrollbarSpace;
 end else Width := Width - ScrollbarSpace;
 Result := Max(0, Floor(Width) - Separators - 1);
end;

procedure TFrmPerechetka.FitGridColumns(Sender: TObject);
var Grid: TGrid;
    I, Budget, Total, Used, Edge, PreviousEdge: Integer;
    Widths: array[0..InventoryColumnCount - 1] of Integer;
begin
 Grid := TGrid(Sender);
 Budget := GridColumnBudget(Grid);
 if Grid <> FGrid then begin
  for I := 0 to Grid.ColumnCount - 1 do Grid.Columns[I].Width := Budget div SpeciesColumnCount;
  exit;
 end;
 for I := Low(Widths) to High(Widths) do
  if FFullNames.IsChecked then Widths[I] := FullNameColumnWidths[I] else Widths[I] := PerechetkaColumnWidths[I];
 Total := 0;
 for I := Low(Widths) to High(Widths) do Inc(Total, Widths[I]);
 Budget := Max(Budget, Total);
 Used := 0;
 PreviousEdge := 0;
 for I := 0 to Grid.ColumnCount - 1 do begin
  Inc(Used, Widths[I]);
  Edge := Budget * Used div Total;
  Grid.Columns[I].Width := Edge - PreviousEdge;
  PreviousEdge := Edge;
 end;
end;

function SpeciesButtonRect(const Bounds: TRectF; Action: TSpeciesAction): TRectF;
var X, Y: Single;
begin
 X := Bounds.Right - SpeciesButtonSize - 3;
 Y := (Bounds.Top + Bounds.Bottom - 2 * SpeciesButtonSize - SpeciesButtonGap) / 2;
 if Action = saDelete then Y := Y + SpeciesButtonSize + SpeciesButtonGap;
 Result := TRectF.Create(X, Y, X + SpeciesButtonSize, Y + SpeciesButtonSize);
end;

procedure TFrmPerechetka.DrawSpeciesCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
const ButtonText: array[saEdit..saDelete] of String = ('E', 'A', 'D');
var Index: Integer;
    R: TRectF;
    TextCenter, TextHalfWidth, LineHeight: Single;
    Saved: TCanvasSaveState;
    HasEntry: Boolean;
procedure DrawLine(const Text: String; Bold: Boolean);
var TextWidth: Single;
begin
 Canvas.Font.Assign(Column.DefaultTextSettings.Font);
 if Bold then Canvas.Font.Style := [TFontStyle.fsBold] else Canvas.Font.Style := [];
 TextWidth := Canvas.TextWidth(Text);
 if (TextWidth > R.Width) and (R.Width > 0) then Canvas.Font.Size := Canvas.Font.Size * R.Width / TextWidth;
 Canvas.FillText(R, Text, False, 1, [], TTextAlign.Center, TTextAlign.Center);
end;
procedure DrawButton(Action: TSpeciesAction; Enabled: Boolean);
begin
 R := SpeciesButtonRect(Bounds, Action);
 Canvas.Fill.Color := TAlphaColorRec.Gainsboro;
 Canvas.FillRect(R, 2, 2, AllCorners, 1);
 if Enabled then Canvas.Fill.Color := TAlphaColorRec.Black else Canvas.Fill.Color := TAlphaColorRec.Gray;
 DrawLine(ButtonText[Action], True);
end;
begin
 Index := Row * SpeciesColumnCount + Column.Index;
 HasEntry := (Index >= 0) and (Index < Length(FDictionaryOrder));
 if HasEntry then Index := FDictionaryOrder[Index];
 Saved := Canvas.SaveState;
 try
  Canvas.Fill.Kind := TBrushKind.Solid;
  if FDictionaryField in [pfCondition, pfPlantationType] then begin
   if not HasEntry then exit;
   Canvas.Fill.Color := Column.DefaultTextSettings.FontColor;
   R := Bounds;
   R.Inflate(-4, -2);
   if Column.Index = 0 then R.Left := R.Left + SpeciesButtonSize;
   if FDictionaryField = pfPlantationType then begin
    LineHeight := R.Height / 2;
    R.Bottom := R.Top + LineHeight;
    DrawLine(FPlantationTypes[Index].Code, True);
    R.Offset(0, LineHeight);
    DrawLine(FPlantationTypes[Index].Name, False);
   end else begin
    LineHeight := R.Height / 3;
    R.Bottom := R.Top + LineHeight;
    DrawLine(FConditions[Index].Code, True);
    R.Offset(0, LineHeight);
    DrawLine(FConditions[Index].State, False);
    R.Offset(0, LineHeight);
    DrawLine(FConditions[Index].Detail, False);
   end;
   exit;
  end;
  if HasEntry then begin
   Canvas.Fill.Color := Column.DefaultTextSettings.FontColor;
   R := Bounds;
   R.Inflate(-4, -4);
   if Column.Index = 0 then R.Left := R.Left + SpeciesButtonSize;
   R.Right := SpeciesButtonRect(Bounds, saEdit).Left - 4;
   if R.Right > R.Left then begin
    TextCenter := (Bounds.Left + Bounds.Right) / 2 - SpeciesButtonSize;
    TextHalfWidth := Min(TextCenter - R.Left, R.Right - TextCenter);
    if TextHalfWidth > 0 then begin
     R.Left := TextCenter - TextHalfWidth;
     R.Right := TextCenter + TextHalfWidth;
    end;
    R.Bottom := (Bounds.Top + Bounds.Bottom) / 2;
    DrawLine(FSpecies[Index].Code, True);
    R.Top := R.Bottom;
    R.Bottom := Bounds.Bottom - 4;
    DrawLine(FSpecies[Index].Name, False);
   end;
   DrawButton(saEdit, True);
  end else DrawButton(saAdd, True);
  DrawButton(saDelete, HasEntry);
 finally
  Canvas.RestoreState(Saved);
 end;
end;

procedure TFrmPerechetka.SpeciesMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var Col, Row: Integer;
    Presentation: TSpeciesGridPresentation;
    P: TPointF;
    Bounds: TRectF;
begin
 FSpeciesPressIndex := -1;
 FSpeciesAction := saSelect;
 if FDictionaryField <> pfSpecies then exit;
 if (Button <> TMouseButton.mbLeft) or not FSpeciesGrid.CellByPoint(X, Y, Col, Row) then exit;
 if not (FSpeciesGrid.PresentationProxy.Receiver is TStyledGrid) then exit;
 Presentation := TSpeciesGridPresentation(FSpeciesGrid.PresentationProxy.Receiver);
 if Presentation.Content = nil then exit;
 P := Presentation.Content.AbsoluteToLocal(FSpeciesGrid.LocalToAbsolute(TPointF.Create(X, Y)));
 Bounds := FSpeciesGrid.Columns[Col].Padding.PaddingRect(TRectF.Create(FSpeciesGrid.CellRect(Col, Row)));
 FSpeciesPressIndex := Row * SpeciesColumnCount + Col;
 if FSpeciesPressIndex < FSpecies.Count then begin
  if SpeciesButtonRect(Bounds, saEdit).Contains(P) then FSpeciesAction := saEdit else
  if SpeciesButtonRect(Bounds, saDelete).Contains(P) then FSpeciesAction := saDelete;
 end else
 if SpeciesButtonRect(Bounds, saAdd).Contains(P) then FSpeciesAction := saAdd;
end;

procedure TFrmPerechetka.EditSpecies(Index: Integer; Action: TSpeciesAction);
var Entry: TSpeciesEntry;
begin
 if (Action <> saAdd) and ((Index < 0) or (Index >= FSpecies.Count)) then exit;
 FSpeciesPopup.IsOpen := False;
 if Action = saDelete then begin
  Entry := FSpecies[Index];
  {$IFDEF ANDROID}
  TDialogServiceAsync.MessageDialog('Удалить сокращение «' + Entry.Code + '» из справочника?', TMsgDlgType.mtConfirmation, [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo], TMsgDlgBtn.mbNo, 0,
   procedure(const Result: TModalResult)
   begin
    try
     if Result = mrYes then ApplySpeciesChange(Index, Action, Entry);
    finally
     FSpeciesPressIndex := -1;
     FSpeciesPopup.IsOpen := True;
    end;
   end);
  {$ELSE}
  try
   if FMX.Dialogs.MessageDlg('Удалить сокращение «' + Entry.Code + '» из справочника?', TMsgDlgType.mtConfirmation,
      [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo], 0, TMsgDlgBtn.mbNo) = mrYes then
    ApplySpeciesChange(Index, Action, Entry);
  finally
   FSpeciesPressIndex := -1;
   FSpeciesPopup.IsOpen := True;
  end;
  {$ENDIF}
  exit;
 end;
 if Action = saEdit then Entry := FSpecies[Index];
 if FSpeciesEditor = nil then begin
  FSpeciesEditor := TSpeciesEditorFrame.Create(Self);
  FSpeciesEditor.Visible := False;
  FSpeciesEditor.Parent := FDialogContent;
  FSpeciesEditor.Align := TAlignLayout.Contents;
  FSpeciesEditor.OnSave := SaveSpeciesEntry;
  FSpeciesEditor.OnCancel := CloseSpeciesEditor;
 end;
 if not FSpeciesEditor.LoadEntry(Entry.Code, Entry.Name) then begin
  FSpeciesPopup.IsOpen := True;
  exit;
 end;
 FSpeciesEditIndex := Index;
 FSpeciesEditAction := Action;
 FGrid.Visible := False;
 FInventoryFooter.Enabled := False;
 FSpeciesEditor.Visible := True;
 {$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
 SeeMapChanged(nil);
 {$ENDIF}
 FSpeciesEditor.BringToFront;
end;

procedure TFrmPerechetka.CloseSpeciesEditor(Sender: TObject);
begin
 FSpeciesEditor.Visible := False;
 FInventoryFooter.Enabled := True;
 FGrid.Visible := True;
 {$IF DEFINED(MSWINDOWS) or DEFINED(ANDROID)}
 SeeMapChanged(nil);
 {$ENDIF}
 FSpeciesPressIndex := -1;
 ResizeSpeciesPopup(FGrid);
 FSpeciesPopup.IsOpen := True;
end;

procedure TFrmPerechetka.SaveSpeciesEntry(Sender: TObject; const Code, FullName: String);
var I: Integer;
    Entry: TSpeciesEntry;
begin
 for I := 0 to FSpecies.Count - 1 do begin
  if (FSpeciesEditAction = saEdit) and (I = FSpeciesEditIndex) then continue;
  if SameText(FSpecies[I].Code, Code) then begin
   FMX.Dialogs.ShowMessage('Такое сокращение уже используется.');
   exit;
  end;
 end;
 Entry.Code := Code;
 Entry.Name := FullName;
 if ApplySpeciesChange(FSpeciesEditIndex, FSpeciesEditAction, Entry) then CloseSpeciesEditor(Sender);
end;

function TFrmPerechetka.ApplySpeciesChange(Index: Integer; Action: TSpeciesAction; const Entry: TSpeciesEntry): Boolean;
var Entries: TList<TSpeciesEntry>;
begin
 Result := False;
 Entries := TList<TSpeciesEntry>.Create;
 try
  Entries.AddRange(FSpecies.ToArray);
  case Action of
   saEdit: Entries[Index] := Entry;
   saAdd: Entries.Add(Entry);
   saDelete: Entries.Delete(Index);
  end;
  try
   SaveSpecies(Entries);
  except
   on E: Exception do begin
    FMX.Dialogs.ShowMessage('Не удалось сохранить справочник пород.' + sLineBreak + E.Message);
    exit;
   end;
  end;
  FSpecies.Clear;
  FSpecies.AddRange(Entries.ToArray);
  UpdateInventoryRowHeight;
  FGrid.Repaint;
  RefreshSpeciesGrid;
  Result := True;
 finally
  Entries.Free;
 end;
end;

procedure TFrmPerechetka.DictionaryOpened(Sender: TObject);
begin
 FInventoryFooter.Enabled := False;
 FSpeciesGrid.ApplyStyleLookup;
 FitGridColumns(FSpeciesGrid);
end;

procedure TFrmPerechetka.DictionaryClosed(Sender: TObject);
begin
 FInventoryFooter.Enabled := True;
 if FSpeciesEditor <> nil then FInventoryFooter.Enabled := not FSpeciesEditor.Visible;
 FConditionIndex := -1;
 ShowConditionFrame(nil);
end;

procedure TFrmPerechetka.ShowConditionFrame(Frame: TDendroMultiChoiceFrame);
begin
 FSpeciesGrid.Visible := Frame = nil;
 if FCharacteristicsFrame <> nil then FCharacteristicsFrame.Visible := Frame = FCharacteristicsFrame;
 if FRecommendationsFrame <> nil then FRecommendationsFrame.Visible := Frame = FRecommendationsFrame;
 if Frame <> nil then begin
  Frame.BringToFront;
  Frame.Grid.ApplyStyleLookup;
  FitGridColumns(Frame.Grid);
 end;
 FDictionaryCloseButton.BringToFront;
end;

procedure TFrmPerechetka.BackToConditions(Sender: TObject);
begin
 FConditionIndex := -1;
 ShowConditionFrame(nil);
end;

procedure TFrmPerechetka.BackToCharacteristics(Sender: TObject);
begin
 ShowConditionFrame(FCharacteristicsFrame);
end;

procedure TFrmPerechetka.StartCondition(Index: Integer);
var Choice: TConditionEntry;
    Prior: String;
begin
 Choice := FConditions[Index];
 if Length(Choice.Characteristics) = 0 then begin
  FMX.Dialogs.ShowMessage('Для выбранного состояния в Dendro.ini нет характеристик.');
  exit;
 end;
 if FCharacteristicsFrame = nil then begin
  FCharacteristicsFrame := TDendroMultiChoiceFrame.Create(Self);
  FCharacteristicsFrame.Name := 'ConditionCharacteristicsFrame';
  FCharacteristicsFrame.Visible := False;
  FCharacteristicsFrame.Parent := FSpeciesPopup;
  FCharacteristicsFrame.Align := TAlignLayout.Client;
  FCharacteristicsFrame.Grid.OnResize := FitGridColumns;
  FCharacteristicsFrame.OnBack := BackToConditions;
  FCharacteristicsFrame.OnNext := ShowRecommendations;
 end;
 FConditionIndex := Index;
 Prior := '';
 if SameText(Choice.State, FRows[FSpeciesRow].Values[pfCondition]) and
    SameText(Choice.Detail, FRows[FSpeciesRow].ConditionDetail) then
  Prior := FRows[FSpeciesRow].Values[pfCharacteristics];
 FCharacteristicsFrame.LoadChoices('Характеристики состояния', 'Далее', 'Без характеристики',
  RankedChoices(puCharacteristic, CharacteristicChoices(Choice)), Prior, False);
 ShowConditionFrame(FCharacteristicsFrame);
end;

procedure TFrmPerechetka.ShowRecommendations(Sender: TObject);
var Choice: TConditionEntry;
    Prior: String;
begin
 if FConditionIndex < 0 then exit;
 Choice := FConditions[FConditionIndex];
 if FRecommendationsFrame = nil then begin
  FRecommendationsFrame := TDendroMultiChoiceFrame.Create(Self);
  FRecommendationsFrame.Name := 'ConditionRecommendationsFrame';
  FRecommendationsFrame.Visible := False;
  FRecommendationsFrame.Parent := FSpeciesPopup;
  FRecommendationsFrame.Align := TAlignLayout.Client;
  FRecommendationsFrame.Grid.OnResize := FitGridColumns;
  FRecommendationsFrame.OnBack := BackToCharacteristics;
  FRecommendationsFrame.OnNext := FinishCondition;
 end;
 Prior := '';
 if SameText(Choice.State, FRows[FSpeciesRow].Values[pfCondition]) and
    SameText(Choice.Detail, FRows[FSpeciesRow].ConditionDetail) then
  Prior := FRows[FSpeciesRow].Values[pfConclusion];
 FRecommendationsFrame.LoadChoices('Рекомендации по уходу', 'Готово', 'Без рекомендации',
  RankedChoices(puRecommendation, RecommendationChoices(Choice, FCharacteristicsFrame.SelectedNames)), Prior, True);
 ShowConditionFrame(FRecommendationsFrame);
end;

procedure TFrmPerechetka.FinishCondition(Sender: TObject);
var Row: TPerechetkaRow;
begin
 if (FConditionIndex < 0) or (FSpeciesRow < 0) then exit;
 Row := FRows[FSpeciesRow];
 Row.Values[pfCondition] := FConditions[FConditionIndex].State;
 Row.ConditionDetail := FConditions[FConditionIndex].Detail;
 Row.Values[pfCharacteristics] := FCharacteristicsFrame.SelectedNames;
 Row.Values[pfConclusion] := FRecommendationsFrame.SelectedNames;
 StageInventoryRow(FSpeciesRow, Row, [pfCondition, pfCharacteristics, pfConclusion]);
 CloseSpeciesPopup(nil);
end;

procedure TFrmPerechetka.StageInventoryRow(Index: Integer; const Row: TPerechetkaRow; Fields: TPerechetkaFields);
var Field: TPerechetkaField;
begin
 FRows[Index] := Row;
 if Fields * [pfSpecies, pfLifeForm] <> [] then UpdateSpeciesType(FRows[Index], Fields);
 if Fields * [pfSpecies, pfLifeForm, pfSpeciesType, pfDiameter] <> [] then FillMissingAge(FRows[Index], Fields);
 FPendingFields[Index] := FPendingFields[Index] + Fields;
 FRows[Index].Conflicts := FRows[Index].Conflicts - Fields;
 TrackUsage(FRows[Index], Fields);
 for Field := Low(TPerechetkaField) to High(TPerechetkaField) do
  if Field in Fields then FGrid.Model.GetValue(InventoryFieldColumns[Field], Index, True);
 UpdateInventoryRowHeight;
 FGrid.Repaint;
end;

procedure TFrmPerechetka.SpeciesCellClick(const Column: TColumn; const Row: Integer);
var Index: Integer;
    Updated: TPerechetkaRow;
begin
 Index := Row * SpeciesColumnCount + Column.Index;
 if (Index = FSpeciesPressIndex) and (FSpeciesAction <> saSelect) then begin
  if Index < Length(FDictionaryOrder) then Index := FDictionaryOrder[Index];
  EditSpecies(Index, FSpeciesAction);
  exit;
 end;
 if (Index < 0) or (Index >= Length(FDictionaryOrder)) or (FSpeciesRow < 0) or (FSpeciesRow >= Length(FRows)) then exit;
 Index := FDictionaryOrder[Index];
 if FDictionaryField = pfCondition then begin
  StartCondition(Index);
  exit;
 end;
 Updated := FRows[FSpeciesRow];
 if FDictionaryField = pfPlantationType then Updated.Values[pfPlantationType] := FPlantationTypes[Index].Name
 else Updated.Values[pfSpecies] := FSpecies[Index].Name;
 StageInventoryRow(FSpeciesRow, Updated, [FDictionaryField]);
 CloseSpeciesPopup(nil);
end;

end.
