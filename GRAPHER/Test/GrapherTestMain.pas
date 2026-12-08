unit GrapherTestMain;

interface

uses System.SysUtils, System.Types, System.UITypes, System.Classes,
     System.IOUtils, System.Math, FMX.Types, FMX.Controls, FMX.Forms,
     FMX.Graphics, FMX.Dialogs, FMX.StdCtrls, FMX.Layouts, FMX.ListBox, FMX.Skia,
     System.Skia, ogcRegistry, ogcBasic, ogcGeometry, ttfGeometry, ogcMapSpace,
     ogcSkiaDrawer, ogcMouseController, ogcMouseSelector, ogcMouseOperations{$IFDEF MSWINDOWS}, ogcPythonMouseHook,
  FMX.Controls.Presentation{$ENDIF};

// Тест иерархии GRAPHER: загрузка GeoJSON в TogsMapSpace, отрисовка
// ogcSkiaDrawer в TSkPaintBox, текст шрифтом из папки Fonts,
// сохранение в GeoJSON и двоичный файл.
// Win64: колесо мыши - масштаб, средняя кнопка - сдвиг карты.
// "Открыть GMF" - временно: чтение GMF исходными модулями GMF (rewriteGMF),
// только с define GMF (иначе модули GMF не подключаются, вызов - ошибка).
// Отладочный вывод - WriteIn: консоль (Windows), logcat (Android).

type
  TFormGrapherTest = class(TForm)
   fToolBar: TToolBar;
   fPaintBox: TSkPaintBox;
   fOpenDialog: TOpenDialog;
   fSaveDialog: TSaveDialog;
   ToolPanelHost: TLayout;
   StatusBar: TStatusBar;
   StatusText: TLabel;
   MenuButton: TButton;
   WorkspacePopup: TPopup;
   PopupPanel: TPanel;
   AddPanelButton: TButton;
   AddToolButton: TButton;
   PanelList: TListBox;
   procedure MenuButtonClick(Sender: TObject);
   procedure AddPanelClick(Sender: TObject);
   procedure AddToolClick(Sender: TObject);
   procedure PanelItemClick(const Sender: TCustomListBox; const Item: TListBoxItem);
   procedure FormCreate(Sender: TObject);
   procedure FormDestroy(Sender: TObject);
   procedure FormShow(Sender: TObject);
   procedure FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
   procedure FormKeyUp(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
   procedure PaintBoxDraw(ASender: TObject; const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single);
   procedure PaintBoxResize(Sender: TObject);
   procedure PaintBoxMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
   procedure PaintBoxMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
   procedure PaintBoxMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
   procedure PaintBoxMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
  private
   fDrawer: TogsSkiaDrawer;
   fMap: TogsMapSpace;
    fMouseController: TogsMouseController;
   fMouseOperations: TogsMouseOperations;
   fMousePos: TPointF;
   fDragging: Boolean;
   fWorkspaceRegistry: TogsVarRegistry;
   fWorkspaceFile: String;
   fToolPanels: TArray<TToolBar>;
{$IFDEF MSWINDOWS}
   fPythonRuntime: IogsPythonRuntime;
{$ENDIF}
  // пользователь изменил вид (масштаб/сдвиг): при изменении размера не вписывать
   fUserView: Boolean;
{$IFDEF MSWINDOWS}
   procedure PythonHookClick(Sender: TObject);
   procedure PythonTestsClick(Sender: TObject);
   function CreatePythonMouseHook: TKeyMouseHook;
{$ENDIF}
   procedure LoadWorkspace;
   procedure SaveWorkspace;
   procedure CreateToolPanel(const Caption: String);
   procedure CreateToolButton(PanelIndex: Integer; const Caption, OperationID: String);
   procedure ToolButtonClick(Sender: TObject);
   procedure SyncDrawerSize;
  // команды
   procedure OpenGeoJSONClick(Sender: TObject);
   procedure SaveGeoJSONClick(Sender: TObject);
   procedure OpenBinaryClick(Sender: TObject);
   procedure SaveBinaryClick(Sender: TObject);
   procedure LoadFontClick(Sender: TObject);
   procedure AddTextClick(Sender: TObject);
   procedure FitClick(Sender: TObject);
   procedure OpenGMFClick(Sender: TObject);
    procedure DiagnosticsClick(Sender: TObject);
   procedure HookTestsClick(Sender: TObject);
   procedure MarkerClick(Sender: TObject);
   procedure SelectorClick(Sender: TObject);
    procedure ControllerRedraw(Sender: TObject);
    procedure ControllerHookError(Sender: TObject; E: Exception);
  public
   function FontsPath: String;
  end;

var
  FormGrapherTest: TFormGrapherTest;

implementation

// Writer.WriteIn - отладочный вывод: консоль (Windows), logcat (Android);
// rewriteGMF (и через него модули GMF) - только с define GMF
uses FMX.DialogService.Sync, Writer, GrapherHookTests, GrapherMarkerProbe, ogcMouseMarker{$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win, GrapherPythonTests{$ENDIF}
     {$IFDEF GMF}, rewriteGMF{$ENDIF};

{$R *.fmx}

const
  cGeoJSONFilter = 'GeoJSON (*.geojson;*.json)|*.geojson;*.json';
  cBinaryFilter = 'Карта GRAPHER (*.ogs)|*.ogs';

// файл/папка рядом с exe, иначе в папке проекта (exe в Win64\Debug)
function FindNearExe(const Name: String): String;
begin
 Result := TPath.Combine(ExtractFilePath(ParamStr(0)), Name);
 if FileExists(Result) or TDirectory.Exists(Result) then exit;
 Result := ExpandFileName(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\' + Name));
end;

function TFormGrapherTest.FontsPath: String;
begin
// Windows: Fonts рядом с exe или в папке проекта, Android: Documents/Fonts
{$IFDEF ANDROID}
 Result := TPath.Combine(TPath.GetDocumentsPath, 'Fonts');
{$ELSE}
 Result := FindNearExe('Fonts');
 if not TDirectory.Exists(Result) then Result := ExpandFileName(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\GRAPHER\Test\Fonts'));
{$ENDIF}
end;

procedure TFormGrapherTest.FormCreate(Sender: TObject);
begin
// рисователь без Selector: карта создает свой Selector и связывает его с рисователем
 fDrawer := TogsSkiaDrawer.CreatePaintBox(nil, fPaintBox);
 fMap := TogsMapSpace.Create(fDrawer, FontsPath);
 fMap.ogsSelector.DevicePPI := 96;
 fMouseController := TogsMouseController.Create(fMap.ogsSelector);
 fMouseController.OnRedraw := ControllerRedraw;
 fMouseController.OnHookError := ControllerHookError;
 fMouseOperations := TogsMouseOperations.Create(fMouseController);
 fMouseOperations.RegisterClass('select', 'Выбор', TogsMouseSelector);
 fMouseOperations.RegisterClass('marker', 'Маркер', TMarkerProbeHook);
{$IFDEF MSWINDOWS}
 fMouseOperations.RegisterFactory('python', 'Python', CreatePythonMouseHook);
{$ENDIF}
 SyncDrawerSize;
 LoadWorkspace;
 WriteIn(['Шрифтов:', ogsFontManager.Count, FontsPath]);
end;

procedure TFormGrapherTest.FormShow(Sender: TObject);
{$IFDEF MSWINDOWS}
var Window: HWND;
    PreviousOwner: HWND;
    OwnerResult: NativeInt;
    OwnerError: DWORD;
    WindowClass: array[0..255] of Char;
    ClassLength: Integer;
{$ENDIF}
begin
{$IFDEF MSWINDOWS}
 if Handle = nil then begin
  WriteIn(['Form window: native handle is not available']);
  exit;
 end;
 Window := WindowHandleToPlatform(Handle).Wnd;
// Диагностический режим: проверить отбор owned-окон внешним UI-инструментом.
 if FindCmdLineSwitch('standalone-window', ['-'], True) or
    FindCmdLineSwitch('-standalone-window', ['-'], True) then begin
  PreviousOwner := GetWindow(Window, GW_OWNER);
  SetLastError(0);
  OwnerResult := SetWindowLongPtr(Window, GWLP_HWNDPARENT, 0);
  OwnerError := 0;
  if OwnerResult = 0 then
   OwnerError := GetLastError;
  WriteIn([Format('Standalone window: owner before=%d after=%d error=%d',
   [Int64(NativeUInt(PreviousOwner)),
    Int64(NativeUInt(GetWindow(Window, GW_OWNER))), Int64(OwnerError)])]);
 end;
 WindowClass[0] := #0;
 ClassLength := GetClassName(Window, WindowClass, Length(WindowClass));
 WriteIn([Format('Form window: PID=%d HWND=%d HWND_HEX=0x%s Class=%s',
  [Int64(GetCurrentProcessId), Int64(NativeUInt(Window)),
   IntToHex(NativeUInt(Window), SizeOf(Pointer) * 2),
   Copy(String(WindowClass), 1, ClassLength)])]);
{$ENDIF}
end;

procedure TFormGrapherTest.FormDestroy(Sender: TObject);
var Snapshot: TogsMouseDiagnosticSnapshot;
    MarkerSnapshot: TogsMarkerDiagnostics;
begin
 FreeAndNil(fWorkspaceRegistry);
 FreeAndNil(fMouseOperations);
 FreeAndNil(fMouseController);
{$IFDEF MSWINDOWS}
 fPythonRuntime := nil;
{$ENDIF}
 Snapshot := TogsMouseDiagnostics.Snapshot;
 WriteIn(['Mouse diagnostics after controller destroy: ' + Snapshot.AsText]);
 MarkerSnapshot := TogsMouseMarkers.Diagnostics;
 WriteIn([Format('Marker diagnostics after controller destroy: created/destroyed/alive: %d/%d/%d', [MarkerSnapshot.Created, MarkerSnapshot.Destroyed, MarkerSnapshot.Alive])]);
 FreeAndNil(fMap);
 FreeAndNil(fDrawer);
end;

const
 cPanelCount = 'workspace\panelCount';
 cPanelHeight = 38;

function PanelKey(Index: Integer): AnsiString;
begin
 Result := AnsiString('workspace\panel\' + IntToStr(Index) + '\');
end;

function ButtonKey(const PanelPrefix: AnsiString; Index: Integer): AnsiString;
begin
 Result := PanelPrefix + AnsiString('button\' + IntToStr(Index) + '\');
end;

procedure TFormGrapherTest.LoadWorkspace;
var BaseDir, Caption, OperationID: String;
    I, J, PanelCount, ButtonCount: Integer;
    Prefix, Key: AnsiString;
begin
 fWorkspaceRegistry := TogsVarRegistry.Create;
 BaseDir := '';
{$IFDEF MSWINDOWS}
 BaseDir := GetEnvironmentVariable('LOCALAPPDATA');
{$ENDIF}
 if BaseDir = '' then BaseDir := TPath.GetHomePath;
 fWorkspaceFile := TPath.Combine(TPath.Combine(BaseDir, 'GrapherTest'), 'workspace.ogr');
 try
  fWorkspaceRegistry.LoadFromFile(fWorkspaceFile);
  PanelCount := fWorkspaceRegistry.GetInt(cPanelCount);
  if (PanelCount < 0) or (PanelCount > fWorkspaceRegistry.Count) then raise EReadError.Create('Invalid panel count');
  for I := 0 to PanelCount - 1 do begin
   Prefix := PanelKey(I);
   Caption := UTF8ToString(fWorkspaceRegistry.GetStr(Prefix + 'caption'));
   ButtonCount := fWorkspaceRegistry.GetInt(Prefix + 'buttonCount');
   if (Caption = '') or (ButtonCount < 0) or (ButtonCount > fWorkspaceRegistry.Count) then raise EReadError.Create('Invalid panel record');
   for J := 0 to ButtonCount - 1 do
    if fWorkspaceRegistry.GetStr(ButtonKey(Prefix, J) + 'caption') = '' then raise EReadError.Create('Invalid button record');
  end;
 except
  on E: Exception do begin
   fWorkspaceRegistry.Clear;
   StatusText.Text := 'Ошибка чтения настроек: ' + E.Message;
   WriteIn([StatusText.Text]);
   Exit;
  end;
 end;
 for I := 0 to PanelCount - 1 do begin
  Prefix := PanelKey(I);
  CreateToolPanel(UTF8ToString(fWorkspaceRegistry.GetStr(Prefix + 'caption')));
  for J := 0 to fWorkspaceRegistry.GetInt(Prefix + 'buttonCount') - 1 do begin
   Key := ButtonKey(Prefix, J);
   OperationID := UTF8ToString(fWorkspaceRegistry.GetStr(Key + 'operation'));
   CreateToolButton(I, UTF8ToString(fWorkspaceRegistry.GetStr(Key + 'caption')), OperationID);
  end;
 end;
end;

procedure TFormGrapherTest.SaveWorkspace;
var TempFile: String;
begin
 ForceDirectories(ExtractFileDir(fWorkspaceFile));
 TempFile := TPath.Combine(ExtractFileDir(fWorkspaceFile), TPath.GetRandomFileName);
 try
  fWorkspaceRegistry.SaveToFile(TempFile);
{$IFDEF MSWINDOWS}
  if not MoveFileEx(PChar(TempFile), PChar(fWorkspaceFile), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then RaiseLastOSError;
{$ELSE}
  if TFile.Exists(fWorkspaceFile) then
   TFile.Copy(TempFile, fWorkspaceFile, True)
  else
   TFile.Move(TempFile, fWorkspaceFile);
{$ENDIF}
 finally
  if TFile.Exists(TempFile) then TFile.Delete(TempFile);
 end;
end;

procedure TFormGrapherTest.CreateToolPanel(const Caption: String);
var Bar: TToolBar;
    Title: TLabel;
    Index: Integer;
begin
 Index := Length(fToolPanels);
 Bar := TToolBar.Create(ToolPanelHost);
 Bar.TagString := Caption;
 Bar.Height := cPanelHeight;
 Bar.Position.Y := Index * cPanelHeight;
 Bar.Parent := ToolPanelHost;
 Bar.Align := TAlignLayout.Top;
 Title := TLabel.Create(Bar);
 Title.Text := Caption;
 Title.Width := EnsureRange(Length(Caption) * 8 + 16, 64, 240);
 Title.Margins.Left := 8;
 Title.Parent := Bar;
 Title.Align := TAlignLayout.Left;
 SetLength(fToolPanels, Index + 1);
 fToolPanels[Index] := Bar;
 ToolPanelHost.Height := (Index + 1) * cPanelHeight;
 ToolPanelHost.Visible := True;
end;

procedure TFormGrapherTest.CreateToolButton(PanelIndex: Integer; const Caption, OperationID: String);
var Button: TButton;
    Bar: TToolBar;
begin
 Bar := fToolPanels[PanelIndex];
 Button := TButton.Create(Bar);
 Button.Text := Caption;
 Button.TagString := OperationID;
 Button.Width := EnsureRange(Length(Caption) * 8 + 24, 64, 240);
 Button.Margins.Left := 4;
 Button.Margins.Top := 3;
 Button.Margins.Bottom := 3;
 Button.Position.X := Bar.ControlsCount * 256;
 Button.Parent := Bar;
 Button.Align := TAlignLayout.Left;
 Button.OnClick := ToolButtonClick;
end;

procedure TFormGrapherTest.ToolButtonClick(Sender: TObject);
var Button: TButton;
begin
 Button := TButton(Sender);
 if Button.TagString = '' then begin
  StatusText.Text := 'Кнопке не назначена операция';
  Exit;
 end;
 try
  fMouseOperations.Execute(Button.TagString, mosButton);
  StatusText.Text := Button.Text;
 except
  on E: Exception do begin
   StatusText.Text := E.Message;
   ControllerHookError(Self, E);
  end;
 end;
end;

procedure TFormGrapherTest.MenuButtonClick(Sender: TObject);
begin
 if WorkspacePopup.IsOpen then begin
  WorkspacePopup.IsOpen := False;
  Exit;
 end;
 PanelList.Visible := False;
 WorkspacePopup.PopupFormSize := TSizeF.Create(WorkspacePopup.Width, 72);
 AddToolButton.Enabled := Length(fToolPanels) > 0;
 WorkspacePopup.IsOpen := True;
end;

procedure TFormGrapherTest.AddPanelClick(Sender: TObject);
var Values: array[0..0] of String;
    Bar: TToolBar;
    Index: Integer;
    Key: AnsiString;
begin
 WorkspacePopup.IsOpen := False;
 if not TDialogServiceSync.InputQuery('Добавить панель', ['Имя панели'], Values) then Exit;
 Values[0] := Trim(Values[0]);
 if Values[0] = '' then Exit;
 for Bar in fToolPanels do
  if SameText(Bar.TagString, Values[0]) then begin
   StatusText.Text := 'Панель с таким именем уже существует';
   Exit;
  end;
 Index := Length(fToolPanels);
 Key := PanelKey(Index) + 'caption';
 fWorkspaceRegistry.SetStr(Key, UTF8Encode(Values[0]));
 fWorkspaceRegistry.SetInt(cPanelCount, Index + 1);
 try
  SaveWorkspace;
 except
  on E: Exception do begin
   fWorkspaceRegistry.Delete(Key);
   fWorkspaceRegistry.SetInt(cPanelCount, Index);
   StatusText.Text := 'Ошибка сохранения: ' + E.Message;
   Exit;
  end;
 end;
 CreateToolPanel(Values[0]);
 StatusText.Text := 'Добавлена панель ' + Values[0];
end;

procedure TFormGrapherTest.AddToolClick(Sender: TObject);
var I: Integer;
    Item: TListBoxItem;
begin
 PanelList.Clear;
 for I := 0 to High(fToolPanels) do begin
  Item := TListBoxItem.Create(PanelList);
  Item.Text := fToolPanels[I].TagString;
  Item.Tag := I;
  PanelList.AddObject(Item);
 end;
 WorkspacePopup.PopupFormSize := TSizeF.Create(WorkspacePopup.Width, 72 + Min(PanelList.Count, 6) * 24);
 PanelList.Visible := True;
end;

procedure TFormGrapherTest.PanelItemClick(const Sender: TCustomListBox; const Item: TListBoxItem);
var Values: array[0..1] of String;
    IDs: String;
    PanelIndex, Index, I: Integer;
    Prefix, Key: AnsiString;
begin
 PanelIndex := Item.Tag;
 WorkspacePopup.IsOpen := False;
 IDs := '';
 for I := 0 to fMouseOperations.Count - 1 do begin
  if IDs <> '' then IDs := IDs + ', ';
  IDs := IDs + fMouseOperations[I].ID;
 end;
 if not TDialogServiceSync.InputQuery('Добавить кнопку', ['Название кнопки', 'Операция (можно оставить пустой): ' + IDs], Values) then Exit;
 Values[0] := Trim(Values[0]);
 Values[1] := Trim(Values[1]);
 if Values[0] = '' then Exit;
 if (Values[1] <> '') and (fMouseOperations.Find(Values[1]) = nil) then begin
  StatusText.Text := 'Неизвестная операция: ' + Values[1];
  Exit;
 end;
 Prefix := PanelKey(PanelIndex);
 Index := fWorkspaceRegistry.GetInt(Prefix + 'buttonCount');
 Key := ButtonKey(Prefix, Index);
 fWorkspaceRegistry.SetStr(Key + 'caption', UTF8Encode(Values[0]));
 fWorkspaceRegistry.SetStr(Key + 'operation', UTF8Encode(Values[1]));
 fWorkspaceRegistry.SetInt(Prefix + 'buttonCount', Index + 1);
 try
  SaveWorkspace;
 except
  on E: Exception do begin
   fWorkspaceRegistry.DeleteByPrefix(Key);
   fWorkspaceRegistry.SetInt(Prefix + 'buttonCount', Index);
   StatusText.Text := 'Ошибка сохранения: ' + E.Message;
   Exit;
  end;
 end;
 CreateToolButton(PanelIndex, Values[0], Values[1]);
 StatusText.Text := 'Добавлена кнопка ' + Values[0];
end;

procedure TFormGrapherTest.SyncDrawerSize;
begin
 if fDrawer = nil then exit;
 fDrawer.Width := Max(1, Round(fPaintBox.Width));
 fDrawer.Height := Max(1, Round(fPaintBox.Height));
end;

procedure TFormGrapherTest.PaintBoxDraw(ASender: TObject; const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single);
begin
 if (fMap = nil) or (fDrawer = nil) then exit;
 fDrawer.BeginFrame(ACanvas, ADest);
 try
  fDrawer.Clear(TColorRec.White);
  fMap.Draw(fDrawer);
 finally
  fDrawer.EndFrame;
 end;
 if fMouseController <> nil then
  fMouseController.DrawTemp(ACanvas, ADest);
end;

procedure TFormGrapherTest.PaintBoxResize(Sender: TObject);
begin
 if fMap = nil then exit;
// масштаб сохраняется, видимая область пересчитывается под новый размер
 SyncDrawerSize;
 if fUserView then fMap.ogsSelector.UpdateRects(False) else fMap.UpdateObject(True);
 fPaintBox.Redraw;
end;

procedure TFormGrapherTest.PaintBoxMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
{$IFDEF MSWINDOWS}
 if Button = TMouseButton.mbMiddle then begin
  fMousePos := PointF(X, Y);
  fDragging := True;
  exit;
 end;
{$ENDIF}
 if (fMouseController <> nil) and fMouseController.MouseDown(Button, Shift, X, Y) then
  exit;
 fMousePos := PointF(X, Y);
{$IFDEF MSWINDOWS}
 fDragging := False;
{$ELSE}
 fDragging := Button = TMouseButton.mbLeft;
{$ENDIF}
end;

procedure TFormGrapherTest.PaintBoxMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
var Selector: TogsSelector;
begin
{$IFDEF MSWINDOWS}
 if fDragging then begin
  if fMap <> nil then begin
   Selector := fMap.ogsSelector;
   Selector.Move(-Selector.geoDist(X - fMousePos.X), -Selector.geoDist(Y - fMousePos.Y));
   fUserView := True;
   fPaintBox.Redraw;
  end;
  fMousePos := PointF(X, Y);
  exit;
 end;
{$ENDIF}
 if (fMouseController <> nil) and fMouseController.MouseMove(Shift, X, Y) then
  exit;
 if fDragging and (fMap <> nil) then begin
  Selector := fMap.ogsSelector;
 // сдвиг карты вслед за мышью (ось Y модели направлена вниз, как у экрана)
  Selector.Move(-Selector.geoDist(X - fMousePos.X), -Selector.geoDist(Y - fMousePos.Y));
  fUserView := True;
  fPaintBox.Redraw;
 end;
 fMousePos := PointF(X, Y);
end;

procedure TFormGrapherTest.PaintBoxMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
{$IFDEF MSWINDOWS}
 if Button = TMouseButton.mbMiddle then begin
  fDragging := False;
  fMousePos := PointF(X, Y);
  exit;
 end;
{$ENDIF}
 if (fMouseController <> nil) and fMouseController.MouseUp(Button, Shift, X, Y) then
  exit;
{$IFNDEF MSWINDOWS}
 fDragging := False;
{$ENDIF}
end;

procedure TFormGrapherTest.PaintBoxMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
begin
 if fMap = nil then exit;
 if (fMouseController <> nil) and
    fMouseController.MouseWheel(Shift, WheelDelta, fMousePos.X, fMousePos.Y) then begin
  Handled := True;
  exit;
 end;
// масштаб относительно точки под курсором (TogsDrawer.MouseWheel)
 fDrawer.MouseWheel(Sender, Shift, WheelDelta, Point(Round(fMousePos.X), Round(fMousePos.Y)), Handled);
 Handled := True;
 fUserView := True;
 fPaintBox.Redraw;
end;

procedure TFormGrapherTest.FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
 if (fMouseOperations <> nil) and fMouseOperations.ExecuteShortcut(Key, Shift) then begin
  Key := 0;
  KeyChar := #0;
  exit;
 end;
 if (fMouseController <> nil) and
    fMouseController.KeyDown(Key, KeyChar, Shift) then begin
  Key := 0;
  KeyChar := #0;
 end;
end;

procedure TFormGrapherTest.FormKeyUp(Sender: TObject; var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
 if (fMouseController <> nil) and
    fMouseController.KeyUp(Key, KeyChar, Shift) then begin
  Key := 0;
  KeyChar := #0;
 end;
end;

procedure TFormGrapherTest.DiagnosticsClick(Sender: TObject);
var Snapshot: TogsMouseDiagnosticSnapshot;
    MarkerSnapshot: TogsMarkerDiagnostics;
begin
 Snapshot := TogsMouseDiagnostics.Snapshot;
 WriteIn(['Mouse diagnostics: ' + Snapshot.AsText]);
 MarkerSnapshot := TogsMouseMarkers.Diagnostics;
 WriteIn([Format('Marker diagnostics: created/destroyed/alive: %d/%d/%d', [MarkerSnapshot.Created, MarkerSnapshot.Destroyed, MarkerSnapshot.Alive])]);
end;

procedure TFormGrapherTest.HookTestsClick(Sender: TObject);
begin
 RunGrapherHookTests;
end;

procedure TFormGrapherTest.MarkerClick(Sender: TObject);
begin
 RunGrapherMarkerTests;
 fMouseOperations.Execute('marker', mosButton);
 WriteIn([fMouseController.Session.Context.Status]);
end;

procedure TFormGrapherTest.SelectorClick(Sender: TObject);
begin
 fMouseOperations.Execute('select', mosButton);
 WriteIn(['Mouse selector installed']);
end;

{$IFDEF MSWINDOWS}
function TFormGrapherTest.CreatePythonMouseHook: TKeyMouseHook;
var PythonHome, AppDir: String;
begin
 if fPythonRuntime = nil then begin
  PythonHome := GetEnvironmentVariable('GRAPHER_PYTHON_HOME');
  if PythonHome = '' then PythonHome := TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'Programs\Python\Python311');
  fPythonRuntime := CreatePythonHookRuntime(PythonHome);
 end;
 AppDir := ExtractFilePath(ParamStr(0));
 Result := TPythonMouseHook.Create(fPythonRuntime, TPath.Combine(AppDir, 'python_context.py'), TPath.Combine(AppDir, 'python_probe.py'));
end;

procedure TFormGrapherTest.PythonHookClick(Sender: TObject);
begin
 try
  fMouseOperations.Execute('python', mosButton);
  WriteIn(['Python hook installed:', fMouseController.Session.Context.Status]);
 except
  on E: Exception do
   ControllerHookError(Self, E);
 end;
end;

procedure TFormGrapherTest.PythonTestsClick(Sender: TObject);
begin
 if fPythonRuntime = nil then
  PythonHookClick(Sender);
 if fPythonRuntime = nil then
  exit;
 try
  RunGrapherPythonTests(fPythonRuntime, ExtractFilePath(ParamStr(0)));
 except
  on E: Exception do
   ControllerHookError(Self, E);
 end;
end;
{$ENDIF}

procedure TFormGrapherTest.ControllerRedraw(Sender: TObject);
begin
 if fPaintBox <> nil then
  fPaintBox.Redraw;
end;

procedure TFormGrapherTest.ControllerHookError(Sender: TObject; E: Exception);
begin
 WriteIn(['Mouse hook: ' + E.ClassName + ': ' + E.Message]);
end;

procedure TFormGrapherTest.OpenGeoJSONClick(Sender: TObject);
var N: Integer;
begin
 fOpenDialog.Filter := cGeoJSONFilter;
 if not fOpenDialog.Execute then exit;
 fUserView := False;
 fMouseOperations.Cancel;
 N := fMap.LoadGeoJSON(fOpenDialog.FileName);
 WriteIn([Format('%s: загружено объектов %d, блоков %d, типов линий %d', [ExtractFileName(fOpenDialog.FileName), N, fMap.PLib.Count, fMap.LLib.Count])]);
end;

procedure TFormGrapherTest.SaveGeoJSONClick(Sender: TObject);
var N: Integer;
begin
 fSaveDialog.Filter := cGeoJSONFilter;
 fSaveDialog.DefaultExt := 'geojson';
 if not fSaveDialog.Execute then exit;
 N := fMap.SaveGeoJSON(fSaveDialog.FileName);
 WriteIn([Format('%s: записано Feature %d', [ExtractFileName(fSaveDialog.FileName), N])]);
end;

procedure TFormGrapherTest.OpenBinaryClick(Sender: TObject);
var NewMap: TogsMapSpace;
begin
 fOpenDialog.Filter := cBinaryFilter;
 if not fOpenDialog.Execute then exit;
 if fMouseOperations <> nil then fMouseOperations.Cancel;
// новая карта создает свой Selector и связывает его с рисователем
 NewMap := TogsMapSpace.LoadFromFile(fOpenDialog.FileName, fDrawer);
 fMap.Free;
 fMap := NewMap;
 if fMouseController <> nil then
  fMouseController.Selector := fMap.ogsSelector;
 fUserView := False;
 WriteIn([Format('%s: объектов %d', [ExtractFileName(fOpenDialog.FileName), fMap.Geometry.Count])]);
end;

procedure TFormGrapherTest.SaveBinaryClick(Sender: TObject);
begin
 fSaveDialog.Filter := cBinaryFilter;
 fSaveDialog.DefaultExt := 'ogs';
 if not fSaveDialog.Execute then exit;
 fMap.SaveToFile(fSaveDialog.FileName);
 WriteIn([ExtractFileName(fSaveDialog.FileName) + ': сохранено']);
end;

procedure TFormGrapherTest.LoadFontClick(Sender: TObject);
var Index: Integer;
begin
 fOpenDialog.Filter := 'Шрифты (*.ttf;*.otf)|*.ttf;*.otf';
 if not fOpenDialog.Execute then exit;
 Index := ogsFontManager.LoadFontFile(nil, fOpenDialog.FileName);
 if Index < 0 then WriteIn(['Ошибка загрузки шрифта: ' + ogsFontManager.Errors.Text]) else
  WriteIn([Format('Шрифт "%s" загружен, всего шрифтов: %d', [ogsFontManager.Item[Index].fontName, ogsFontManager.Count])]);
end;

procedure TFormGrapherTest.AddTextClick(Sender: TObject);
var FC: TFontCollect;
    R: TogsRect;
    TextPrim: TogsTextString;
begin
 if ogsFontManager.Count = 0 then begin
  WriteIn(['Нет шрифтов: положите *.ttf в ' + FontsPath + ' или загрузите кнопкой "Шрифт..."']);
  exit;
 end;
// шрифт FreeSans, иначе первый загруженный
 ogsFontManager.FindBy('FreeSans', [], FC);
 R := fMap.ogsSelector.ActiveRect;
 TextPrim := TogsTextString.Create(fMap.ogsSelector, FC, (R.XMin + R.XMax) / 2, (R.YMin + R.YMax) / 2, 0,
                               R.Height / 15, 0, 1, [ftaCenter, ftaVerticalCenter],
                               FC.FontName + ': Привет, GRAPHER!', '', TColorRec.Navy);
 fMap.AddPrim(TextPrim);
 fMap.UpdateObject(False);
 WriteIn([Format('Добавлен текст шрифтом "%s", объектов: %d', [FC.FontName, fMap.Geometry.Count])]);
end;

procedure TFormGrapherTest.FitClick(Sender: TObject);
begin
 fUserView := False;
 fMap.UpdateObject(True);
end;

// временно: карта GMF читается исходными модулями GMF (rewriteGMF) и переводится
// в fMap; без define GMF модули GMF не подключаются - ошибка при вызове
procedure TFormGrapherTest.OpenGMFClick(Sender: TObject);
{$IFDEF GMF}
var FileName, AppPath: String;
    Files: TStringDynArray;
    N: Integer;
begin
{$IFDEF ANDROID}
// классификатор и карта: каталог данных приложения, первый .gmf из него
 AppPath := TPath.GetDocumentsPath;
 Files := TDirectory.GetFiles(AppPath, '*.gmf');
 if Length(Files) = 0 then begin
  WriteIn(['Нет файлов *.gmf в ' + AppPath]);
  exit;
 end;
 FileName := Files[0];
{$ELSE}
// классификатор: каталог exe
 AppPath := ExtractFilePath(ParamStr(0));
 fOpenDialog.Filter := 'Карта GMF (*.gmf)|*.gmf';
 if not fOpenDialog.Execute then exit;
 FileName := fOpenDialog.FileName;
{$ENDIF}
 fUserView := False;
 fMouseOperations.Cancel;
 try
  N := LoadGMF(fMap, FileName, AppPath);
  WriteIn([Format('%s: загружено объектов %d, блоков %d, типов линий %d', [ExtractFileName(FileName), N, fMap.PLib.Count, fMap.LLib.Count])]);
 except
  on E: Exception do WriteIn(['rewriteGMF: ', E.ClassName, ': ', E.Message]);
 end;
end;
{$ELSE}
begin
 raise Exception.Create('Чтение GMF не подключено: нужен define GMF (модуль rewriteGMF)');
end;
{$ENDIF}

end.
