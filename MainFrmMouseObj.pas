unit MainFrmMouseObj;

interface

{$DEFINE MOUSE32}

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Graphics, FMX.Controls, FMX.Forms, FMX.Dialogs, FMX.StdCtrls,
  MainFrmSkia, FMX.Memo.Types, System.Skia, System.ImageList, FMX.ImgList,
  FMX.Layouts, FMX.Skia, FMX.Objects, FMX.Controls.Presentation, FMX.ScrollBox,
  FMX.Memo, {$IFDEF MOUSE32}objMouse32{$ELSE}objMouse{$ENDIF}, System.IOUtils, WPTForm2,
  instPointSign, FMX.Ani, InstLineSign, InstBlockSign, InstLayerFrame,
  FramePropEditor, DlgRootPropEditor, StylusInput, instQuickLayers, instAccuDraw, newResource;

type
  TMainFormMouseObj = class(TMainFormSkia)
    ToolImageList: TImageList;
    ToolBarPaint: TToolBar;
   // встроенный фрейм таблицы слоев: по типу поля класс находится при чтении
   // fmx без RegisterClass(TLayerFrame) - он регистрировал и предков, а предок
   // AppForms.TFrame одноименен с FMX.Forms.TFrame ('A class named TFrame
   // already exists')
    LayerFrame1: TLayerFrame;
    btnToolLine: TSpeedButton;
    btnToolPoint: TSpeedButton;
    btnToolPolyline: TSpeedButton;
    btnToolPolygon: TSpeedButton;
    btnToolSpline: TSpeedButton;
    btnToolArc: TSpeedButton;
    btnToolCircle: TSpeedButton;
    btnToolRect: TSpeedButton;
    btnToolParaline: TSpeedButton;
    btnToolMultiline: TSpeedButton;
    btnToolMultiAngle: TSpeedButton;
    btnToolText: TSpeedButton;
    Load: TButton;
    imgEsc: TImageList;
    instPanel: TPanel;
    SplitterHost: TSplitter;
    FloatAnimation1: TFloatAnimation;
    btnInstLine: TSpeedButton;
    FloatAnimation3: TFloatAnimation;
    btnInstPoint: TSpeedButton;
    FloatAnimation4: TFloatAnimation;
    btnInstBlock: TSpeedButton;
    FloatAnimation2: TFloatAnimation;
    btnSelect: TSpeedButton;
    FloatAnimation5: TFloatAnimation;
    SplitterProps: TSplitter;
    instProperties: TLayout;
    btnProperties: TSpeedButton;
    FloatAnimation6: TFloatAnimation;
    instHost: TLayout;
    btnDoc: TButton;
    Panel2: TPanel;
    btnEsc: TButton;
    Panel3: TPanel;
    cbOSM: TCheckBox;
    btnGPKGB: TButton;
    pnlView: TPanel;
    btnPlus1: TCornerButton;
    btnMinus1: TCornerButton;
    btnFrag: TCornerButton;
    btnPan: TCornerButton;
    ToolBarOZN: TToolBar;
  // панель ОЗН (бывшая pDendro старой программы MainSkinFormDendro): Tag - код
  // операции, как в старой программе. Бывший HelpContext: sbSetD 1, sbSetE 2,
  // sbSetK 3, cbOnlyAttr 4, sbGD 5, sbSetG 6, sbGI 7, sbGC 8, sbGR 9, sbNum 10,
  // sbNumUCH 11, sbNumUchDropDown 12, sbP2P 21, sSpeedButton40 22,
  // sSpeedButton39 23, UpDown1 24, sSpeedButton42 25, UpDown2 26
    ImageListOZN: TImageList;
    sbSetD: TSpeedButton;
    sbSetE: TSpeedButton;
    sbSetK: TSpeedButton;
    cbOnlyAttr: TCheckBox;
    sbGD: TSpeedButton;
    sbSetG: TSpeedButton;
    sbGI: TSpeedButton;
    sbGC: TSpeedButton;
    sbGR: TSpeedButton;
    sbNum: TSpeedButton;
    sbNumUCH: TSpeedButton;
    sbNumUchDropDown: TSpeedButton;
    dnrPerp: TSpeedButton;
    dnrZas: TSpeedButton;
   // панель сборки (FlySbor) в pnlLeft: objSbor32
    sbSborPoly: TSpeedButton;
    sbSborAuto: TSpeedButton;
    sbSborDosbor: TSpeedButton;
   // pnlLeft: перемещение/масштаб/поворот надписи (objDataZnk32), перехлесты (objTopology32)
    sbMoveText: TSpeedButton;
    sbPere: TSpeedButton;
   // удаление выбранных: видна при TEditMap и непустом выделении
    sbDel: TSpeedButton;
    ImageListDel: TImageList;
    ImageListSbor: TImageList;
    sbP2P: TSpeedButton;
    sSpeedButton40: TSpeedButton;
    sSpeedButton39: TSpeedButton;
  // бывшие TUpDown: пара кнопок-стрелок, Tag = 1 (вверх) / -1 (вниз)
    UpDown1: TLayout;
    UpDown1Up: TButton;
    UpDown1Down: TButton;
    sSpeedButton42: TSpeedButton;
    UpDown2: TLayout;
    UpDown2Up: TButton;
    UpDown2Down: TButton;
    SpeedButton6: TSpeedButton;
    sbCancel: TSpeedButton;
    LabelVer: TLabel;
    btnBlock: TSpeedButton;
    FloatAnimation7: TFloatAnimation;
    btnQuickLayers: TSpeedButton;
    FloatAnimation8: TFloatAnimation;
    SplitterHost2: TSplitter;
    InstHost2: TLayout;
    Layout1: TLayout;
    Layout2: TLayout;
    sbOrderProperties: TSpeedButton;
    sbFLKZN: TSpeedButton;
    sbFindZN: TSpeedButton;
    sbExportCSV: TSpeedButton;
    sSpeedButton36: TSpeedButton;
    Layout3: TLayout;
    sbAutoDT: TSpeedButton;
    sbAutoZN: TSpeedButton;
    sbAttrZN: TSpeedButton;
    sbStatDelete: TSpeedButton;
    sbStatRestore: TSpeedButton;
    btnCloud: TCornerButton;
    procedure FlatButtonPainting(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
    procedure ToolButtonClick(Sender: TObject);
    procedure sbDelClick(Sender: TObject);
    procedure LoadClick(Sender: TObject);
    procedure btnEscClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure ToolInstClick(Sender: TObject);
    procedure instPanelResize(Sender: TObject);
    procedure btnPropertiesClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnGPKGBClick(Sender: TObject);
    procedure btnDocClick(Sender: TObject);
    procedure cbOSMChange(Sender: TObject);
    procedure btnPanClick(Sender: TObject);
    procedure btnPlusClick(Sender: TObject);
    procedure btnQuickLayersClick(Sender: TObject);
    procedure btnCloudClick(Sender: TObject);
  private
   FMouseObject: TKeyMouseHook;
   FSuspendedMouseObject: TKeyMouseHook;
   FSystemMouseObjectActive: Boolean;
   FSuspendedMouseOperation: Integer;
   FSuspendedEscImageIndex: Integer;
   FNoDefaultMouse: Integer;
   FPropEditor: TPropEditorFrame;
   FOverlayPainter: TSkPaintBox;
   FOverlayInteractionImage: ISkImage;
   FOverlayInteractionValid: Boolean;
   FOverlayPendingRedraw: Boolean;
   FInteractionPrevActive: Boolean;
   FInteractionWatchTimer: TTimer;
   FDelBackground: TBrush;
   FTreeHintBox: TRectangle;
   FTreeHintLabel: TLabel;
   FMaximizeChecked: Boolean;
   FQuickHeight: Single; // высота быстрых слоев под панелью знаков
  // долгое нажатие пальцем или пером (не мышью) - правая кнопка, как в системе
  // (на Windows системное «нажать и удерживать» отключено в StylusInput):
  // нажатие придерживается до отпускания (щелчок), сдвига (обычное нажатие) или
  // срабатывания таймера (правая кнопка, отпускание - тоже правой)
   FLongTimer: TTimer;
   FLongPending: Boolean;
   FLongFired: Boolean;
   FLongSender: TObject;
   FLongShift: TShiftState;
   FLongPos: TPointF;
   FLongSlop: Single;
  // касание двумя пальцами (Windows, StylusInput.StylusMultiTouch) - перемещение и
  // масштаб карты: касание первым пальцем отменяется (FTouchCancelled - до
  // отпускания); FTouchDown - касание передано обработчику мыши
   FTouchCancelled: Boolean;
   FTouchDown: Boolean;
  // Windows: режим касания (StylusInput.StylusTouchMode) - кнопка справа на ToolBarPaint
   btnStylus: TSpeedButton;
   procedure btnStylusClick(Sender: TObject);
    procedure UpdateVirtualKeyboardMode;
   procedure TouchCancel(X, Y: Single);
   procedure PainterUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
   procedure CaptureOverlayInteractionImage;
   procedure UpdateTreeHintBox(X, Y: Single);
   procedure HideTreeHintBox;
   procedure ShowOpenObjectName(Sender: TObject);
   procedure SetMouseObject(const Value: TKeyMouseHook);
  // btnPan и btnFrag временно подменяют обработчик, не уничтожая текущий
   procedure SetSystemMouseObject(const Value: TKeyMouseHook; PreviousOperation: Integer);
   function RestoreSuspendedMouseObject: Boolean;
  // обработчик мыши по умолчанию (MouseObject := nil): выделение и
  // редактирование TEditMap, кнопка btnSelect нажата. Нет карты, закрытие
  // формы или FNoDefaultMouse > 0 (смена карты) - остается nil
   procedure SetDefaultMouseObject;
   procedure UpdateDelButton(Sender: TObject);
   procedure ConfirmDelete(Sender: TObject);
   procedure EnsureOverlayPainter;
   procedure OverlayDraw(ASender: TObject; const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single);
   procedure DrawOverlay(const ACanvas: ISkCanvas; const ADest: TRectF);
   procedure InteractionWatchTimer(Sender: TObject);
  // перо (StylusInput): наведение - движение мыши без нажатия, щелчок кнопкой
  // пера над экраном - правая кнопка
   procedure StylusHover(Action: TStylusHoverAction; const P: TPointF);
   procedure StylusButtonClick(const P: TPointF);
   procedure LongPressTimer(Sender: TObject);
   procedure LongPressFlush;
   procedure PainterDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
  // быстрые слои: щелчок по слою, «Применить», смена активного слоя
   procedure QuickLayerClick(Sender: TObject);
   procedure QuickLayersApply(Sender: TObject);
   procedure LayerActiveChanged(Sender: TObject);
  // панель знаков (InstHost) и быстрых слоев (InstHost2) по кнопкам
   procedure UpdateInstPanel;
  protected
   InstPoints: TInstPointsFrame;
   InstLines : TInstLinesFrame;
   InstBlocks: TInstBlocksFrame;
   QuickLayers: TQuickLayersFrame;
  // параметры операций (числа, флажки, переключатели): внизу формы над строкой
  // состояния, AccuDraw.Show(Имена, Классы) / AccuDraw.Hide
   AccuDraw: TInstAccuDrawFrame;
   destructor Destroy; override;
   procedure Loaded; override;
   procedure DoShow; override;
   procedure SetTwgForm(const Value: TForm2); override;
   procedure UpdateMapCaption;
   procedure SetSelectorParams; override;
  //
   procedure SkPainterMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
   procedure SkPainterMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single); override;
   procedure SkPainterMouseLeave(Sender: TObject); override;
   procedure SkPainterMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
   procedure SkPainterMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
   procedure PaintAfter(const ACanvas: ISkCanvas; const Rect: TRectF); override;
   procedure PaintOverlayStatic(const ACanvas: ISkCanvas; const Rect: TRectF); override;
   procedure PaintOverlayLive(const ACanvas: ISkCanvas; const Rect: TRectF); override;
   procedure DrawInteractionOverlay(const ACanvas: ISkCanvas; const ADest, ASceneDst: TRectF); override;
   procedure UpdateEscButton(Index: Integer);
  // кнопки дендро (панель ОЗН) - в ToolButtonClick: True - кнопка обработана
  // (обрабатывает TMainFormDendro)
   function DendroButtonClick(Sender: TObject): Boolean; virtual;
   procedure ActivateToolsEvent(Sender: TObject);
  // кнопки установки знаков панели точечных знаков (objTopo32)
   procedure InstPointsTool(Sender: TObject; Opr: Integer);
   procedure StartPointsTool(Opr: Integer; const CreateTool: TFunc<TKeyMouseHook> = nil);
   procedure InstPointsZnakSelected(Sender: TObject);
  // кнопки панели линейных знаков (objTopology32)
   procedure InstLinesTool(Sender: TObject; Opr: Integer);
  // кнопки панели блоков (objHotSpot32)
   procedure InstBlocksTool(Sender: TObject; Opr: Integer);
   procedure InstBlocksZnakSelected(Sender: TObject);
  // выбран слой в списке слоев - выделенные объекты переносятся в него
   procedure LayerSelected(Sender: TObject);
   procedure SelectLayerObjects(Sender: TObject; Layer: TResource; IncludeChildren: Boolean; Kind: TLayerSelectKind);
   // перед пересборкой классов после изменения видимости слоев
   procedure LayerVisibilityClassBuild(Sender: TObject);
  //
   procedure OpenGmfFileSkia(const LocalPath: string; SaveInPlace: Boolean = False); override;
   procedure MapOpened(const LocalPath: string; NewMap: Boolean); override;
  public
   procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
   procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
   procedure RequestOverlayRedraw;
   property OverlayPainter: TSkPaintBox read FOverlayPainter;
   property MouseObject: TKeyMouseHook read FMouseObject write SetMouseObject;
  end;

var
  MainFormMouseObj: TMainFormMouseObj;

function AppVersion: String;

// MOUSE32 (параметры проекта): обработчики мыши, перенесенные из Geomaster (Geomaster\*32)
implementation uses FMX.DialogService, FMX.Platform, FMX.VirtualKeyboard,
                     {$IFDEF MOUSE32} objMouseView32, objMouseSelect32, objMouseDraw32, objEditMap32, FrameObjects, objTopo32, objTopology32, objHotSpot32, objMouseText32, objSbor32, objDataZnk32, newBlock,
                    {$ELSE}objMouseSelect, objMouseDraw, objEditMapCaptureDbg, {$ENDIF}
                    objMouseView, UpdateMessages,
                    Writer, newSelector, LBN, newProcs, tstForm, OpenForm,
                    GPKGReader, DlgLocalOpen, FMX.Edit, TwgDraw, EcDot, EcLot, AppUI, AppForms, DlgGlobalOpen
                    {$IFDEF ANDROID}, Androidapi.Helpers, Androidapi.JNI.GraphicsContentViewText{$ENDIF};

{$R *.fmx}
{$R *.XLgXhdpiTb.fmx ANDROID}
{$R *.Surface.fmx MSWINDOWS}

// версия сборки: Android - versionName (VerInfo_Keys) и versionCode (номер
// сборки VerInfo_Build) из манифеста APK; Windows - версия из ресурса exe
function AppVersion: String;
{$IFDEF ANDROID}
var Info: JPackageInfo;
{$ENDIF}
{$IFDEF MSWINDOWS}
var Major, Minor, Build: Cardinal;
{$ENDIF}
begin
 Result := '?';
 try
{$IFDEF ANDROID}
  Info := TAndroidHelper.Context.getPackageManager.getPackageInfo(TAndroidHelper.Context.getPackageName, 0);
  if Info <> nil then Result := JStringToString(Info.versionName) + ' (' + IntToStr(Info.versionCode) + ')';
{$ENDIF}
{$IFDEF MSWINDOWS}
  if GetProductVersion(ParamStr(0), Major, Minor, Build) then Result := Format('%d.%d.%d', [Major, Minor, Build]);
{$ENDIF}
 except
 end;
end;

var
  OverlayStatLastTick: UInt64;
  OverlayStatCount: Integer;
  OverlayStatMaxDt: UInt64;
  OverlayDrawLastTick: UInt64;
  OverlayDrawCount: Integer;

procedure PrintGPKGLayers(const Reader: TGPKGReader);
var I: Integer;
    Layer: TGPKGLayer;
    Sample: TStringList;
begin
 if Reader = nil then exit;
 WriteIn(['layers: ', Reader.GetLayerCount]);
 for I := 0 to Reader.GetLayerCount - 1 do
 begin
  Layer := Reader.GetLayer(I);
  WriteIn([' layer ', I, ': ', Layer.TableName, ' | ', Layer.Identifier, ' | ', Layer.DataType]);
  if Layer.GeometryColumn <> '' then
   WriteIn(['  geom: ', Layer.GeometryColumn, ' | ', Layer.GeometryType, ' | srid=', Layer.SrsId, ' z=', Layer.HasZ, ' m=', Layer.HasM]);
  if Layer.SrsOrganization <> '' then
   WriteIn(['  srs: ', Layer.SrsOrganization, ':', Layer.SrsOrganizationCoordSysId]);
  WriteIn(['  bbox: ', Format('%.6f, %.6f, %.6f, %.6f', [Layer.MinX, Layer.MinY, Layer.MaxX, Layer.MaxY])]);
  if Layer.LastChange <> '' then
   WriteIn(['  last_change: ', Layer.LastChange]);
  if (Layer.GeometryColumn <> '') and SameText(Layer.DataType, 'features') then
  begin
   Sample := Reader.GetFeatureSample(Layer.TableName, 2);
   try
    if (Sample <> nil) and (Sample.Count > 0) then
     WriteIn(['  sample: ', Sample[0]]);
   finally
    Sample.Free;
   end;
  end;
 end;
end;

{ TMainFormMouseObj }

procedure TMainFormMouseObj.ShowOpenObjectName(Sender: TObject);
begin
 if (TwgForm = nil) or (PanelHint = nil) then exit;
 PanelHint.Text := ChangeFileExt(ExtractFileName(String(TwgForm.About.MyName)), '');
end;

procedure TMainFormMouseObj.FormCreate(Sender: TObject);
begin
 LabelVer.Text := 'gmfv:' + AppVersion;
{$IFDEF ANDROID}
 LabelVer.HitTest := True;
 LabelVer.OnMouseEnter := ShowOpenObjectName;
 LabelVer.OnClick := ShowOpenObjectName;
{$ENDIF}
// загружаем uf,fhbns панелей
 instProperties.Width := GReadFloat(Name + '_instPropertiesW',  instProperties.Width);
 skPainter.Width := GReadFloat(Name + '_skPainterW',  skPainter.Width);
 instProperties.Visible := GReadInteger(Name + '_instPropertiesVis',  0) = 1;
 instPanel.Width:= GReadFloat(Name + '_instPanelW', instPanel.Width);
//
 LayerFrame := FindComponent('LayerFrame1') as TLayerFrame;
 if LayerFrame <> nil then begin
  LayerFrame.OnLayerSelected := LayerSelected;
  LayerFrame.OnSelectObjects := SelectLayerObjects;
  LayerFrame.OnActiveLayerChanged := LayerActiveChanged;
  LayerFrame.OnBeforeVisibilityClassBuild := LayerVisibilityClassBuild;
 end;
// быстрые слои (FlyQuickLayers): под панелью знаков, кнопка btnQuickLayers
 AccuDraw := TInstAccuDrawFrame.Create(Self);
 AccuDraw.Parent := Self;
 AccuDraw.Align := TAlignLayout.Bottom;
 AccuDraw.Visible := False;
 QuickLayers := TQuickLayersFrame.Create(InstHost2);
 QuickLayers.Parent := InstHost2;
 QuickLayers.Align := TAlignLayout.Client;
 QuickLayers.OnLayerClick := QuickLayerClick;
 QuickLayers.OnApply := QuickLayersApply;
 QuickLayers.sbPrim.OnMouseEnter := StatusButtonEnter;
 QuickLayers.sbPrim.OnMouseLeave := StatusButtonLeave;
 QuickLayers.sbAdd.OnMouseEnter := StatusButtonEnter;
 QuickLayers.sbAdd.OnMouseLeave := StatusButtonLeave;
 QuickLayers.sbDel.OnMouseEnter := StatusButtonEnter;
 QuickLayers.sbDel.OnMouseLeave := StatusButtonLeave;
 FQuickHeight := GReadFloat(Name + '_InstHost2H', InstHost2.Height);
 btnQuickLayers.IsPressed := GReadInteger(Name + '_QuickLayersVis', 0) = 1;
{$IFDEF WIN64}
// режим касания (ёмкостный стилус Windows не отличает от пальца) - кнопка
// слева на панели, только при сенсорном экране; по умолчанию нажата
 StylusTouchMode := GReadInteger(Name + '_StylusTouch', 1) = 1;
 if StylusTouchScreen then begin
  btnStylus := TSpeedButton.Create(Self);
  btnStylus.Parent := ToolBarPaint;
  btnStylus.Align := TAlignLayout.Left;
  btnStylus.Position.X := -1;
  btnStylus.Width := 20;
  btnStylus.Margins.Top := 2;
  btnStylus.StaysPressed := True;
  btnStylus.Hint := 'Стилус: касание - команды, карта - двумя пальцами; отжата - касание перемещает карту';
  btnStylus.OnMouseEnter := StatusButtonEnter;
  btnStylus.OnMouseLeave := StatusButtonLeave;
  btnStylus.OnPainting := FlatButtonPainting;
  with FMX.Objects.TPath.Create(btnStylus) do begin
   Parent := btnStylus;
   Align := TAlignLayout.Client;
   Margins.Rect := TRectF.Create(2, 12, 2, 12);
   HitTest := False;
   WrapMode := TPathWrapMode.Fit;
   Data.Data := 'M17.5,2.5 L21.5,6.5 L8,20 L3,21 L4,16 Z M15,5 L19,9 M4,16 L8,20';
   Fill.Kind := TBrushKind.None;
   Stroke.Color := $FF404040;
   Stroke.Thickness := 1.5;
  end;
  btnStylus.IsPressed := StylusTouchMode;
  btnStylus.OnClick := btnStylusClick;
 end;
  UpdateVirtualKeyboardMode;
{$ENDIF}
//
 InstPoints := TInstPointsFrame.Create(instHost);
 InstLines := TInstLinesFrame.Create(nil);
 InstBlocks := TInstBlocksFrame.Create(nil);
//
 InstPoints.Parent := InstHost;
 InstLines.Parent := InstHost;
 InstBlocks.Parent := InstHost;
//
 InstPoints.Align := TAlignLayout.Client;
 InstLines.Align := TAlignLayout.Client;
 InstBlocks.Align := TAlignLayout.Client;
//
 InstPoints.Visible := False;
 InstLines.Visible := False;
 InstBlocks.Visible := False;
//
 ToolInstClick(btnInstPoint);
 btnPropertiesClick(btnProperties);
//
 FPropEditor := TPropEditorFrame.Create(instProperties);
 FPropEditor.Parent := instProperties;
{$IFDEF MOUSE32}
// меню выделенных объектов (FlyObjects.PMEditMap) - TEditMap берет его при
// создании; сам фрейм невидим, на экран выходит только его TPopup
 ObjectsFrame := TObjectsFrame.Create(Self);
 ObjectsFrame.Parent := Self;
 ObjectsFrame.HitTest := False;
 ObjectsFrame.SetBounds(0, 0, 0, 0);
{$ENDIF}
 FPropEditor.Align := TAlignLayout.Client;
 FPropEditor.Visible := True;
 FPropEditor.OnActivateSignInstrument := ActivateToolsEvent;
 PropEditorForm := FPropEditor;
// кнопки установки знаков в панели точечных знаков
 InstPoints.OnTool := InstPointsTool;
 InstPoints.OnZnakSelected := InstPointsZnakSelected;
 InstLines.OnTool := InstLinesTool;
 InstBlocks.OnTool := InstBlocksTool;
 InstBlocks.OnZnakSelected := InstBlocksZnakSelected;
//
 instPanel.OnResize := instPanelResize;
// перо: слушатели ставятся на вид уже созданной формы
 TThread.ForceQueue(nil, procedure begin InstallStylus(Self, StylusHover, StylusButtonClick); InstallStylusPinch(TouchPinch); end);
// Android 11+: доступ ко всем файлам для списка gmf в общих папках - после показа формы
 TThread.ForceQueue(nil, procedure begin RequestAllFilesAccess; end);
end;

// перо над экраном - движение мыши без нажатия (резиновые линии, маркер,
// координаты), как мышь на Windows
procedure TMainFormMouseObj.StylusHover(Action: TStylusHoverAction; const P: TPointF);
var L: TPointF;
begin
 if (SkPainter = nil) or (Action = shExit) then exit;
 L := SkPainter.AbsoluteToLocal(P);
 SkPainterMouseMove(SkPainter, [], L.X, L.Y);
end;

// щелчок кнопкой пера над экраном - щелчок правой кнопкой мыши
procedure TMainFormMouseObj.StylusButtonClick(const P: TPointF);
var L: TPointF;
begin
 if SkPainter = nil then exit;
 L := SkPainter.AbsoluteToLocal(P);
 SkPainterMouseDown(SkPainter, TMouseButton.mbRight, [ssRight], L.X, L.Y);
 SkPainterMouseUp(SkPainter, TMouseButton.mbRight, [ssRight], L.X, L.Y);
end;

procedure TMainFormMouseObj.FormDestroy(Sender: TObject);
begin
  inherited;
// сохраняем  панели
 GWriteFloat(Name + '_instPropertiesW',  instProperties.Width);
 GWriteInteger(Name + '_instPropertiesVis',  ord(instProperties.Visible));
 GWriteFloat(Name + '_skPainterW',  skPainter.Width);
 GWriteInteger(Name + '_instPanelVis', ord(instPanel.Visible));
 GWriteFloat(Name + '_instPanelW', instPanel.Width);
 if InstHost2.Align = TAlignLayout.Bottom then FQuickHeight := InstHost2.Height;
 GWriteFloat(Name + '_InstHost2H', FQuickHeight);
 GWriteInteger(Name + '_QuickLayersVis', Ord(btnQuickLayers.IsPressed));
end;

procedure TMainFormMouseObj.PaintOverlayStatic(const ACanvas: ISkCanvas; const Rect: TRectF);
begin
  if (ACanvas = nil) or (MouseObject = nil) then
    Exit;
  MouseObject.DrawTempStatic(ACanvas, True);
end;

procedure TMainFormMouseObj.PaintOverlayLive(const ACanvas: ISkCanvas; const Rect: TRectF);
begin
  if (ACanvas = nil) or (MouseObject = nil) then
    Exit;
  MouseObject.DrawTemp(ACanvas, True);
end;

procedure TMainFormMouseObj.instPanelResize(Sender: TObject);
begin
 if (InstPoints <> nil) and InstPoints.Visible and (InstPoints.Parent = InstHost) then
  InstPoints.RebuildTiles;
 if (InstLines <> nil) and InstLines.Visible and (InstLines.Parent = InstHost) then
  InstLines.RebuildTiles;
 if (InstBlocks <> nil) and InstBlocks.Visible and (InstBlocks.Parent = InstHost) then
  InstBlocks.RebuildTiles;
end;

procedure TMainFormMouseObj.LoadClick(Sender: TObject);
begin
{$IFDEF Android}
  OpenGmfFile(TPath.GetDocumentsPath+'/18.gmf')
{$ELSE}
  OpenGmfFile('C:\!!!ГЗ\Борт\29.gmf')
 //  OpenGmfFile('C:\!!!ГЗ\Борт\29488_ul._Generala_Belova,_vl._19,_korp._3Kam.gmf');
{$ENDIF}
end;

// защита развертывания на Windows: размер формы, записанный в .fmx наследника
// (ClientHeight/ClientWidth в MainFrmDendro.fmx - IDE пишет его после изменения
// размера формы в дизайнере), читается после WindowState = wsMaximized и задает
// окну высоту - окно остается "развернутым", но не на весь экран. После первого
// показа (очередью) окно разворачивается заново, только если оно меньше рабочей
// области экрана - в обычном случае ничего не делается и окно не моргает
procedure TMainFormMouseObj.DoShow;
begin
 inherited;
{$IFDEF MSWINDOWS}
 if FMaximizeChecked then exit;
 FMaximizeChecked := True;
 if WindowState <> TWindowState.wsMaximized then exit;
 TThread.ForceQueue(nil,
  procedure
  begin
   if (WindowState <> TWindowState.wsMaximized) or ((Height >= Screen.WorkAreaHeight - 40) and (Width >= Screen.WorkAreaWidth - 40)) then exit;
   WindowState := TWindowState.wsNormal;
   WindowState := TWindowState.wsMaximized;
  end);
{$ENDIF}
end;

// развертывание задается здесь, а не в .fmx: WindowState из MainFrmMouseObj.fmx
// читался раньше размера формы из .fmx наследника (ClientWidth/ClientHeight -
// IDE пишет их после правки формы в дизайнере), и этот размер портил
// развертывание. До inherited все .fmx цепочки уже прочитаны, а форма еще не
// показана - окно сразу открывается развернутым, без переключения и моргания
procedure TMainFormMouseObj.Loaded;
begin
  WindowState := TWindowState.wsMaximized;
// высоты кнопок, тулбаров и строки состояния (AppUI) - в AppForms.TForm.Loaded
  inherited;
  UpdateMapCaption;
  if FInteractionWatchTimer = nil then
  begin
    FInteractionPrevActive := InteractionBitmapActive;
    FOverlayPendingRedraw := False;
    FInteractionWatchTimer := TTimer.Create(Self);
    FInteractionWatchTimer.Interval := 30;
    FInteractionWatchTimer.Enabled := True;
    FInteractionWatchTimer.OnTimer := InteractionWatchTimer;
  end;
end;

// обработчик прежней карты освобождается без обработчика по умолчанию: тот
// ссылался бы на карту, которую заменяет загрузка
procedure TMainFormMouseObj.OpenGmfFileSkia(const LocalPath: string; SaveInPlace: Boolean);
begin
  Inc(FNoDefaultMouse);
  try
    MouseObject := nil;
    inherited;
  finally
    Dec(FNoDefaultMouse);
  end;
end;

// карта прочитана (фоновое чтение): обработчик по умолчанию - для карты на экране
procedure TMainFormMouseObj.MapOpened(const LocalPath: string; NewMap: Boolean);
begin
 inherited;
 UpdateMapCaption;
 MouseObject := nil;
end;

procedure TMainFormMouseObj.UpdateMapCaption;
begin
{$IFDEF MSWINDOWS}
 if (TwgForm <> nil) and (TwgForm.About.MyName <> '') then
  Caption := 'WinGMF: ' + TPath.Combine(String(TwgForm.About.Path), String(TwgForm.About.MyName))
 else Caption := 'WinGMF';
{$ENDIF}
end;

procedure TMainFormMouseObj.SetTwgForm(const Value: TForm2);
var LF: TLayerFrame; ilVisible: Boolean;
begin
// WriteIn(['================1']);
WriteIn(['StatusBar H=', StatusBar.Height, ' btn H=', SbShowPoints.Height, ' fixed=', StatusBar.FixedSize.Height]);
 inherited;
 if InstPoints <> nil then InstPoints.ClearTilesAndResources;
 if InstLines <> nil then begin
  InstLines.ClearTilesAndResources;
  ilVisible := InstLines.Visible;
  InstLines.Free;
 end;
 if InstBlocks <> nil then InstBlocks.ClearTilesAndResources;
//
 InstLines := TInstLinesFrame.Create(nil);
 InstLines.Parent := InstHost;
 InstLines.Align := TAlignLayout.Client;
 InstLines.Visible := ilVisible;
 InstLines.OnTool := InstLinesTool;
//
 LF := FindComponent('LayerFrame1') as TLayerFrame;
 if LF <> nil then begin
  LF.TwgForm := Value;
  if Value <> nil then
   LF.LayerTable := Value.LayerTable
  else
   LF.LayerTable := nil;
 end;
 if QuickLayers <> nil then
  if Value <> nil then QuickLayers.LayerTable := Value.LayerTable else QuickLayers.LayerTable := nil;
//
 InstPoints.TwgForm := Value;
 InstLines.TwgForm  := Value;
 InstBlocks.TwgForm := Value;
// свойства по умолчанию новых примитивов - заново для новой карты ('по слою')
 if FPropEditor <> nil then FPropEditor.SetDefaultsForm(Value);
//  WriteIn(['================2']);
 FreeAndNil(ListByName);
 ListByName:=TListByName.Create;
 ListByName.LoadFromFile(MainPath + 'attribs.ini'{'Names.txt'}, ''{oghObjectType(TwgForm)});
// FreeAndNil(ListByName);
 ListByDicts:=TListByName.Create;
 ListByDicts.LoadFromFile(MainPath + 'Dictionary_digits.txt', oghObjectType(TwgForm));
end;

function TMainFormMouseObj.DendroButtonClick(Sender: TObject): Boolean;
begin
 Result := False;
end;

procedure TMainFormMouseObj.ToolButtonClick(Sender: TObject);
var
 Op: Integer;
 PreviousOperation: Integer;
begin
// фокус - главному окну: клавиши (ввод значений панели параметров) идут
// операции, а не элементу, который был в фокусе
 FocusMainForm;
 if Selector = nil then exit;
// отладка кнопок панели сборки (pnlLeft)
 if (Sender = sbSborPoly) or (Sender = sbSborAuto) or (Sender = sbSborDosbor) then
  WriteIn(['SborClick ', TComponent(Sender).Name, ' Tag=', TComponent(Sender).Tag, ' Pressed=', TSpeedButton(Sender).IsPressed, ' Mouse=', MouseObject <> nil]);
 if DendroButtonClick(Sender) then exit;
// перемещение и фрагмент - временные системные операции; текущий обработчик
// сохраняется вместе с выделением и восстанавливается по btnEsc
 if (Sender = btnPan) or (Sender = btnFrag) then begin
  PreviousOperation := Selector.LOperation;
  Selector.LOperation := TSpeedButton(Sender).Tag;
{$IFDEF MOUSE32}
  SetSystemMouseObject(TMouseView32.Create(TwgForm, nil), PreviousOperation);
{$ELSE}
  SetSystemMouseObject(TMouseView.Create(TwgForm, nil), PreviousOperation);
{$ENDIF}
  MouseObject.OnAddPrim := UpdateMessage.AddPrim;
  MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
  if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
  MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
  MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
  UpdateEscButton(1);
  if PanelHint <> nil then PanelHint.Text := MouseObject.Hint;
  exit;
 end;
 if MouseObject <> nil then
  if MouseObject.LOperation = TSpeedButton(Sender).Tag then
   TSpeedButton(Sender).IsPressed := False;
//
 if not TSpeedButton(Sender).IsPressed then
   MouseObject := nil
 else begin
  Selector.LOperation := TSpeedButton(Sender).Tag;
 // прежний обработчик освобождается при присваивании нового (nil дал бы
 // обработчик по умолчанию и нажал бы btnSelect)
  Op := TSpeedButton(Sender).Tag;
  if Op = em_GetObject then
{$IFDEF MOUSE32}
  // выделение и редактирование (перенос objEditMap)
   MouseObject := TEditMap.Create(TwgForm, nil)
{$ELSE}
  // MouseObject := TMouseEditMap2.Create(TwgForm, nil)
   MouseObject := TMouseSelector.Create(TwgForm, nil)
{$ENDIF}
  else
{$IFDEF MOUSE32}
  // надпись (btnToolText): параметры и ввод текста - на панели AccuDraw
  if Op = txt_SingleText then MouseObject := TMouseText.Create(TwgForm, nil) else
 // панель сборки: площадной по сегментам, автосборка, изменение контура
  if (Op = em_NewPoly) or (Op = em_NewPolyA) or (Op = Lo_AddSegment) then MouseObject := TMouseSbor32.Create(TwgForm, nil) else
 // pnlLeft: перемещение надписи, перехлесты сегментов
  if (Op = Lo_MoveText) or (Op = Lo_TreeHint) then MouseObject := TDataZnkSet.Create(TwgForm, nil) else
  if Op = topo_Perehlest then MouseObject := TMouseTopology.Create(TwgForm, nil) else
{$ENDIF}
  MouseObject := TMousePainter.Create(TwgForm, nil);
 //
  MouseObject.OnAddPrim := UpdateMessage.AddPrim;
  MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 // выбранный объект делает свой слой активным в панели слоев
  if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
  MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
  MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
  UpdateEscButton(1);
 // подсказка операции - сразу, не дожидаясь движения мыши по карте
  if PanelHint <> nil then PanelHint.Text := MouseObject.Hint;
 end
end;

// панель instPanel видна, если нажата кнопка панели знаков (btnInstPoint,
// btnInstLine, btnInstBlock) или быстрых слоев (btnQuickLayers). Быстрые слои
// со знаками - внизу панели (SplitterHost2), без знаков - на всю панель
procedure TMainFormMouseObj.UpdateInstPanel;
var Inst, Quick: Boolean;
begin
 Inst := btnInstPoint.IsPressed or btnInstLine.IsPressed or btnInstBlock.IsPressed;
 Quick := btnQuickLayers.IsPressed;
 InstPanel.Visible := Inst or Quick;
 SplitterHost.Visible := InstPanel.Visible;
 if InstPanel.Visible then SplitterHost.Position.X := InstPanel.Position.X;
 skPainter.Align := TAlignLayout.Client;
 InstHost.Visible := Inst;
 InstHost2.Visible := Quick;
 SplitterHost2.Visible := Inst and Quick;
 if not Quick then exit;
 if not Inst then begin
  if InstHost2.Align = TAlignLayout.Bottom then FQuickHeight := InstHost2.Height;
  InstHost2.Align := TAlignLayout.Client;
 end else
 if InstHost2.Align <> TAlignLayout.Bottom then begin
 // нижние по Position.Y: сначала сплиттер, затем слои - под ним
  InstHost2.Align := TAlignLayout.Bottom;
  InstHost2.Height := FQuickHeight;
  SplitterHost2.Position.Y := 100000;
  InstHost2.Position.Y := 100001;
 end;
end;

procedure TMainFormMouseObj.btnQuickLayersClick(Sender: TObject);
begin
 UpdateInstPanel;
 if btnQuickLayers.IsPressed and (QuickLayers <> nil) then QuickLayers.UpdateItems;
end;

// режим касания: нажата - касание выполняет команды (стилус), карта - двумя
// пальцами; отжата - касание перемещает карту
procedure TMainFormMouseObj.btnStylusClick(Sender: TObject);
begin
 StylusTouchMode := btnStylus.IsPressed;
 GWriteInteger(Name + '_StylusTouch', Ord(StylusTouchMode));
 UpdateVirtualKeyboardMode;
end;

procedure TMainFormMouseObj.UpdateVirtualKeyboardMode;
var KeyboardService: IFMXVirtualKeyboardService;
begin
 if StylusTouchScreen and StylusTouchMode then
  VKAutoShowMode := TVKAutoShowMode.Always
 else begin
  VKAutoShowMode := TVKAutoShowMode.DefinedBySystem;
  if TPlatformServices.Current.SupportsPlatformService(
   IFMXVirtualKeyboardService, KeyboardService) then
   KeyboardService.HideVirtualKeyboard;
 end;
end;

// щелчок по быстрому слою: слой - активный в списке слоев
procedure TMainFormMouseObj.QuickLayerClick(Sender: TObject);
var L: TResource;
begin
 L := QuickLayers.SelectedLayer;
 if L = nil then exit;
 if LayerFrame <> nil then LayerFrame.ActivateLayer(L, 0) else
 if TwgForm <> nil then TwgForm.LayerTable.ActiveLayer := L;
end;

// «Применить»: активный слой - выделенным объектам (как выбор слоя в списке)
procedure TMainFormMouseObj.QuickLayersApply(Sender: TObject);
begin
 LayerSelected(Sender);
end;

procedure TMainFormMouseObj.LayerActiveChanged(Sender: TObject);
begin
 if (QuickLayers <> nil) and (LayerFrame <> nil) then QuickLayers.ChangeQuickLayer(LayerFrame.ActiveLayer);
end;

procedure TMainFormMouseObj.ToolInstClick(Sender: TObject);
var TagV: Integer;
procedure UpdateSkPainter;
begin
 UpdateInstPanel;
end;
begin
// показываем панель знаков (точечные, линейные, блоки)
 TagV := TControl(Sender).Tag;
 If Sender <> btnInstPoint then btnInstPoint.IsPressed := False;
 If Sender <> btnInstLine then btnInstLine.IsPressed := False;
 If Sender <> btnInstBlock then btnInstBlock.IsPressed := False;
// if TwgForm = nil then exit;
//
 if InstPoints <> nil then
 begin
  InstPoints.Parent := nil;
  InstPoints.Visible := False;
 end;
 if InstLines <> nil then
 begin
  InstLines.Parent := nil;
  InstLines.Visible := False;
 end;
 if InstBlocks <> nil then
 begin
  InstBlocks.Parent := nil;
  InstBlocks.Visible := False;
 end;
//
 UpdateSkPainter;
case TagV of
  0:
   if btnInstPoint.IsPressed then
   begin
    InstPoints.Parent := InstHost;
    InstPoints.Align := TAlignLayout.Client;
    InstPoints.Visible := True;
    InstPoints.BringToFront;
   end;
  1:
   if btnInstLine.IsPressed then
   begin
    InstLines.Parent := InstHost;
    InstLines.Align := TAlignLayout.Client;
    InstLines.Visible := True;
    InstLines.BringToFront;
   end;
  2:
   if btnInstBlock.IsPressed then
   begin
    InstBlocks.Parent := InstHost;
    InstBlocks.Align := TAlignLayout.Client;
    InstBlocks.Visible := True;
    InstBlocks.BringToFront;
   end;
 end;
end;

procedure TMainFormMouseObj.UpdateEscButton(Index: Integer);
begin
 btnEsc.ImageIndex := Index;
end;

// многострочная подсказка Lo_TreeHint поверх карты, рядом с указателем
procedure TMainFormMouseObj.UpdateTreeHintBox(X, Y: Single);
{$IFDEF MOUSE32}
var
 ParentControl: TControl;
 HintText: String;
 BoxWidth: Single;
 BoxHeight: Single;
 BoxX: Single;
 BoxY: Single;
 LineCount: Integer;
 I: Integer;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if not (FMouseObject is TDataZnkSet) or (FMouseObject.LOperation <> Lo_TreeHint) then begin
  HideTreeHintBox;
  exit;
 end;
 HintText := TDataZnkSet(FMouseObject).TreeHintText;
 if (HintText = '') or (SkPainter = nil) or not (SkPainter.Parent is TControl) then begin
  HideTreeHintBox;
  exit;
 end;
 ParentControl := TControl(SkPainter.Parent);
 if FTreeHintBox = nil then begin
  FTreeHintBox := TRectangle.Create(Self);
  FTreeHintBox.Parent := ParentControl;
  FTreeHintBox.HitTest := False;
  FTreeHintBox.Fill.Color := $F2FFFBD8;
  FTreeHintBox.Stroke.Color := $FF808080;
  FTreeHintBox.XRadius := 4;
  FTreeHintBox.YRadius := 4;
  FTreeHintLabel := TLabel.Create(Self);
  FTreeHintLabel.Parent := FTreeHintBox;
  FTreeHintLabel.Align := TAlignLayout.Client;
  FTreeHintLabel.HitTest := False;
  FTreeHintLabel.Margins.Left := 8;
  FTreeHintLabel.Margins.Top := 6;
  FTreeHintLabel.Margins.Right := 8;
  FTreeHintLabel.Margins.Bottom := 6;
  FTreeHintLabel.TextSettings.Font.Size := 13;
  FTreeHintLabel.TextSettings.FontColor := TAlphaColorRec.Black;
  FTreeHintLabel.TextSettings.VertAlign := TTextAlign.Leading;
  FTreeHintLabel.TextSettings.WordWrap := True;
 end;
 LineCount := 1;
 for I := 1 to Length(HintText) do
  if HintText[I] = #10 then Inc(LineCount);
 LineCount := LineCount + Length(HintText) div 55;
 BoxWidth := 420;
 if BoxWidth > ParentControl.Width - 8 then BoxWidth := ParentControl.Width - 8;
 BoxHeight := 12 + LineCount * 19;
 if BoxHeight > ParentControl.Height - 8 then BoxHeight := ParentControl.Height - 8;
 BoxX := SkPainter.Position.X + X + 14;
 BoxY := SkPainter.Position.Y + Y + 14;
 if BoxX + BoxWidth > ParentControl.Width - 4 then BoxX := SkPainter.Position.X + X - BoxWidth - 14;
 if BoxY + BoxHeight > ParentControl.Height - 4 then BoxY := SkPainter.Position.Y + Y - BoxHeight - 14;
 if BoxX < 4 then BoxX := 4;
 if BoxY < 4 then BoxY := 4;
 FTreeHintBox.Position.Point := PointF(BoxX, BoxY);
 FTreeHintBox.Size.Size := TSizeF.Create(BoxWidth, BoxHeight);
 FTreeHintLabel.Text := HintText;
 FTreeHintBox.Visible := True;
 FTreeHintBox.BringToFront;
{$ENDIF}
end;

procedure TMainFormMouseObj.HideTreeHintBox;
begin
 if FTreeHintBox <> nil then FTreeHintBox.Visible := False;
end;

procedure TMainFormMouseObj.EnsureOverlayPainter;
begin
  Exit;
end;

procedure TMainFormMouseObj.InteractionWatchTimer(Sender: TObject);
var
  CurActive: Boolean;
begin
  CurActive := InteractionBitmapActive;

  if FInteractionPrevActive and (not CurActive) then
  begin
    if FOverlayPendingRedraw then
      RequestOverlayRedraw;
  end;

  FInteractionPrevActive := CurActive;
end;

procedure TMainFormMouseObj.RequestOverlayRedraw;
begin
  FOverlayPendingRedraw := True;
  InvalidateOverlayAll;
 if SkPainter <> nil then
    SkPainter.Redraw;
end;

procedure TMainFormMouseObj.btnPanClick(Sender: TObject);
begin
  inherited;
 //
end;

procedure TMainFormMouseObj.btnPlusClick(Sender: TObject);
begin
  inherited btnPlusClickSkia(Sender);
end;

procedure TMainFormMouseObj.btnPropertiesClick(Sender: TObject);
begin
// показываем/прячем TPropEditor
// btnProperties.IsPressed := not btnProperties.Visible;
 If btnProperties.IsPressed then begin
  instProperties.Position.X:= -100;
  instProperties.Visible := True;
  SplitterProps.Visible := True;
  SplitterProps.Position.X := instProperties.Width;
 end else begin
  instProperties.Visible := False;
  SplitterProps.Visible := False;
 end;
 btnProperties.IsPressed := instProperties.Visible;
end;

procedure TMainFormMouseObj.Button1Click(Sender: TObject);
begin
// instHost.Width := instHost.Width +30;
 tsts2DF.Show;
end;

// карта из облака: общая папка Nextcloud по ссылке (DlgGlobalOpen) - выбор файла
// в папке, скачивание, копия в папку исполнителя и открытие, как файла с
// устройства (OpenPickedMap)
procedure TMainFormMouseObj.btnCloudClick(Sender: TObject);
begin
 OpenUrlPicker(OpenPickedMap);
end;

procedure TMainFormMouseObj.btnDocClick(Sender: TObject);
begin
 WriteIn(['log ', 100, ' ====================================================================']);
 inherited;
 localOpenForm := TlocalOpenForm.Create(Self);
{$IFDEF ANDROID}
 localOpenForm.BaseDir := GetAppExternalFilesDir;
{$ENDIF}
 localOpenForm.FCallback :=
  procedure(const LocalPath: string)
  begin
   if LocalPath <> '' then
    ShowMessage(LocalPath);
  end;
 ShowDialog(localOpenForm); // модально: Windows - окно, Android - панель поверх формы
end;

procedure TMainFormMouseObj.CaptureOverlayInteractionImage;
var
  ImgInfo: TSkImageInfo;
  Surface: ISkSurface;
  C: ISkCanvas;
  ViewScale: Single;
  Tx, Ty: Single;
  W, H: Integer;
  Sel: TSelector;
begin
  if (SkPainter = nil) or (Selector = nil) or (MouseObject = nil) then
  begin
    FOverlayInteractionImage := nil;
    FOverlayInteractionValid := True;
    Exit;
  end;

  W := Round(SkPainter.Width * LastCanvasScale);
  H := Round(SkPainter.Height * LastCanvasScale);
  if W < 1 then W := 1;
  if H < 1 then H := 1;

  ImgInfo := TSkImageInfo.Create(W, H, TSkColorType.BGRA8888, TSkAlphaType.Premul);
  Surface := TSkSurface.MakeRaster(ImgInfo);
  if Surface = nil then
    Exit;
  C := Surface.Canvas;
  if C = nil then
    Exit;

  C.Clear(TAlphaColors.Null);

  ViewScale := Single(Selector.GetScale);
  if ViewScale <= 0 then
    Exit;

  Tx := -Single(Selector.GlobalRect.XMin + Selector.GetDx) * ViewScale;
  Ty := -Single(Selector.GlobalRect.YMin + Selector.GetDy) * ViewScale;
  C.Save;
  try
    C.Translate(Tx, Ty);
    C.Scale(ViewScale, ViewScale);
    Sel := TSelector(Selector);
    if Sel <> nil then
    begin
      Inc(Sel.OverlayDrawOnlyDepth);
      try
        MouseObject.DrawTemp(C, False);
      finally
        Dec(Sel.OverlayDrawOnlyDepth);
      end;
    end
    else
      MouseObject.DrawTemp(C, False);
  finally
    C.Restore;
  end;

  Surface.Flush;
  FOverlayInteractionImage := Surface.MakeImageSnapshot;
  FOverlayInteractionValid := True;
end;

procedure TMainFormMouseObj.cbOSMChange(Sender: TObject);
begin
  inherited;
//
end;

procedure TMainFormMouseObj.DrawOverlay(const ACanvas: ISkCanvas; const ADest: TRectF);
var
  ViewScale: Single;
  Tx, Ty: Single;
begin
  if (ACanvas = nil) or (Selector = nil) then
    Exit;
  ViewScale := Single(Selector.GetScale);
  if ViewScale <= 0 then
    Exit;
  Tx := -Single(Selector.GlobalRect.XMin + Selector.GetDx) * ViewScale;
  Ty := -Single(Selector.GlobalRect.YMin + Selector.GetDy) * ViewScale;
  ACanvas.Save;
  try
    ACanvas.Translate(Tx, Ty);
    ACanvas.Scale(ViewScale, ViewScale);
    PaintAfter(ACanvas, ADest);
  finally
    ACanvas.Restore;
  end;
end;

procedure TMainFormMouseObj.OverlayDraw(ASender: TObject; const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single);
var NowT: UInt64;
    Paint: ISkPaint;
begin
  if ACanvas = nil then
    Exit;
  ACanvas.Clear(TAlphaColors.Null);

  if InteractionBitmapActive then
    Exit;

  CaptureOverlayInteractionImage;

  if FOverlayInteractionImage <> nil then
  begin
    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    ACanvas.DrawImageRect(FOverlayInteractionImage, ADest, Paint);
  end;

  Inc(OverlayDrawCount);
  NowT := TThread.GetTickCount64;
  if (OverlayDrawLastTick = 0) then OverlayDrawLastTick := NowT;
  if (NowT - OverlayDrawLastTick) >= 1000 then
  begin
    WriteIn(['OverlayDraw fps=', OverlayDrawCount]);
    OverlayDrawLastTick := NowT;
    OverlayDrawCount := 0;
  end;
end;

procedure TMainFormMouseObj.DrawInteractionOverlay(const ACanvas: ISkCanvas; const ADest, ASceneDst: TRectF);
begin
  // legacy interaction overlay image is not used anymore;
  // overlay surfaces are composed in the base SkPainterDraw.
end;

procedure TMainFormMouseObj.SetMouseObject(const Value: TKeyMouseHook);
var
 Old: TKeyMouseHook;
 Suspended: TKeyMouseHook;
begin
 HideTreeHintBox;
// пока прежний обработчик освобождается, отрисовка его не видит
 Old := FMouseObject;
 Suspended := FSuspendedMouseObject;
 FMouseObject := nil;
 FSuspendedMouseObject := nil;
 FSystemMouseObjectActive := False;
 try
  if Old <> Value then Old.Free;
  if (Suspended <> Old) and (Suspended <> Value) then Suspended.Free;
 finally
  FMouseObject := Value;
 end;
 if Value = nil then SetDefaultMouseObject;
{$IFDEF MOUSE32}
 if FMouseObject is TEditMap then begin
  TEditMap(FMouseObject).OnSelectionChange := UpdateDelButton;
  TEditMap(FMouseObject).OnDelete := ConfirmDelete;
 end;
{$ENDIF}
 UpdateDelButton(nil);
 InvalidateOverlayAll;
 if SkPainter <> nil then
   SkPainter.Redraw;
end;

// включает временный системный обработчик; повторный выбор Pan/Frag меняет
// только системный обработчик, исходный остается приостановленным
procedure TMainFormMouseObj.SetSystemMouseObject(const Value: TKeyMouseHook; PreviousOperation: Integer);
var
 Old: TKeyMouseHook;
begin
 HideTreeHintBox;
 Old := FMouseObject;
 FMouseObject := nil;
 if not FSystemMouseObjectActive then begin
  FSuspendedMouseObject := Old;
  FSuspendedMouseOperation := PreviousOperation;
  if btnEsc <> nil then FSuspendedEscImageIndex := btnEsc.ImageIndex else FSuspendedEscImageIndex := 0;
  FSystemMouseObjectActive := True;
 end
 else
 if Old <> Value then Old.Free;
 FMouseObject := Value;
 UpdateDelButton(nil);
 InvalidateOverlayAll;
 if SkPainter <> nil then SkPainter.Redraw;
end;

// btnEsc завершает только системную операцию и возвращает прежний обработчик
// с его коллекцией выделенных объектов
function TMainFormMouseObj.RestoreSuspendedMouseObject: Boolean;
var
 Old: TKeyMouseHook;
begin
 Result := FSystemMouseObjectActive;
 if not Result then exit;
 Old := FMouseObject;
 FMouseObject := FSuspendedMouseObject;
 FSuspendedMouseObject := nil;
 FSystemMouseObjectActive := False;
 if Old <> FMouseObject then Old.Free;
 if Selector <> nil then Selector.LOperation := FSuspendedMouseOperation;
 UpdateEscButton(FSuspendedEscImageIndex);
 UpdateDelButton(nil);
 if PanelHint <> nil then begin
  if FMouseObject <> nil then PanelHint.Text := FMouseObject.Hint
  else PanelHint.Text := '';
 end;
 InvalidateOverlayAll;
 if SkPainter <> nil then SkPainter.Redraw;
end;

// кнопка удаления видна только при TEditMap с выбранными примитивами
procedure TMainFormMouseObj.UpdateDelButton(Sender: TObject);
begin
 if sbDel = nil then exit;
{$IFDEF MOUSE32}
 sbDel.Visible := (FMouseObject is TEditMap) and (TEditMap(FMouseObject).Objects.Count > 0);
 if sbDel.Visible then sbDel.BringToFront;
{$ELSE}
 sbDel.Visible := False;
{$ENDIF}
end;

// удаление выделенного (кнопка sbDel, клавиша Del, меню) - с подтверждением;
// пока открыт диалог, обработчик мог смениться
procedure TMainFormMouseObj.ConfirmDelete(Sender: TObject);
{$IFDEF MOUSE32}
var M: TKeyMouseHook;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if not (FMouseObject is TEditMap) or (TEditMap(FMouseObject).Objects.Count = 0) then exit;
 M := FMouseObject;
 TDialogService.MessageDialog('Удалить выбранные объекты (' + IntToStr(TEditMap(M).Objects.Count) + ')?',
  TMsgDlgType.mtConfirmation, [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo], TMsgDlgBtn.mbNo, 0,
  procedure(const AResult: TModalResult)
  begin
   if (AResult <> mrYes) or (FMouseObject <> M) then exit;
   TEditMap(M).emDeleteObjects;
   UpdateDelButton(nil);
  end);
{$ENDIF}
end;

procedure TMainFormMouseObj.sbDelClick(Sender: TObject);
begin
 FocusMainForm;
{$IFDEF MOUSE32}
 if (FMouseObject is TEditMap) and TEditMap(FMouseObject).CommandEnabled(em_DeleteObjects) then
  TEditMap(FMouseObject).DoCommand(em_DeleteObjects);
{$ENDIF}
 UpdateDelButton(nil);
end;

procedure TMainFormMouseObj.SetDefaultMouseObject;
begin
{$IFDEF MOUSE32}
 if (FNoDefaultMouse > 0) or (csDestroying in ComponentState) or (Selector = nil) or (TwgForm = nil) then exit;
 Selector.LOperation := em_GetObject;
 FMouseObject := TEditMap.Create(TwgForm, nil);
 FMouseObject.OnAddPrim := UpdateMessage.AddPrim;
 FMouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 FMouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 FMouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 if btnSelect <> nil then btnSelect.IsPressed := True;
{$ENDIF}
end;

procedure TMainFormMouseObj.SetSelectorParams;
begin
 inherited;
 MouseObject := nil;
end;

procedure TMainFormMouseObj.ActivateToolsEvent(Sender: TObject);
var Btn: TSpeedButton;
begin
 If Sender = nil then exit;
 Btn := nil;
 If TPropRow(Sender).TypeName = 'PointType' then Btn := btnInstPoint else
 If TPropRow(Sender).TypeName = 'LineType' then Btn := btnInstLine else
 If TPropRow(Sender).TypeName = 'Block' then Btn := btnInstBlock;
//
 If Btn <> nil then begin
  Btn.IsPressed := True;
  ToolInstClick(Btn);
 end;
end;

procedure TMainFormMouseObj.btnEscClick(Sender: TObject);
var I: Integer;
begin
 if RestoreSuspendedMouseObject then begin
  if Selector <> nil then Selector.UpdateOverlay;
  exit;
 end;
 For I := 0 to ComponentCount - 1 do
 If (Components[I] <> btnInstPoint) and (Components[I] <> btnInstLine) and (Components[I] <> btnInstBlock) and
    (Components[I] <> btnQuickLayers) and (Components[I] <> btnProperties) then
  If Components[I] is TSpeedButton then
   If (TSpeedButton(Components[I]).Tag > 0) and (TSpeedButton(Components[I]).isPressed) then
    begin
     TSpeedButton(Components[I]).isPressed := False;
     MouseObject := nil;
     Selector.UpdateOverlay;
     UpdateEscButton(0);
    end;
// операция, запущенная не кнопкой панели инструментов (установка знаков)
 if MouseObject <> nil then begin
  MouseObject := nil;
  Selector.UpdateOverlay;
  UpdateEscButton(0);
 end;
end;

// кнопка установки знаков (Opr - код операции objTopo32): обработчик мыши
// TMouseTopo, как TinstPoints.sbSetPointClick старой программы
procedure TMainFormMouseObj.InstPointsTool(Sender: TObject; Opr: Integer);
begin
 StartPointsTool(Opr);
end;

procedure TMainFormMouseObj.StartPointsTool(Opr: Integer; const CreateTool: TFunc<TKeyMouseHook>);
{$IFDEF MOUSE32}
var I: Integer;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if (Selector = nil) or (TwgForm = nil) then exit;
// кнопки инструментов рисования отжимаются
 for I := 0 to ComponentCount - 1 do
  if (Components[I] is TSpeedButton) and (TSpeedButton(Components[I]).GroupName = 'PaintTools') then TSpeedButton(Components[I]).IsPressed := False;
 TopoZnakNum := InstPoints.SelectedZnakNum;
 Selector.LOperation := Opr;
 if Assigned(CreateTool) then MouseObject := CreateTool() else MouseObject := TMouseTopo.Create(TwgForm, nil);
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 UpdateEscButton(1);
{$ENDIF}
end;

// плоские кнопки на Windows: стиль Windows 10 Desktop рисует фон кнопки
// (background) и в обычном состоянии, стиль Android - только у нажатой.
// Перед отрисовкой фон показывается только у нажатой кнопки или под мышью;
// проверка при каждой отрисовке, т.к. IsPressed меняется и кодом (GroupName,
// сброс инструментов)
procedure TMainFormMouseObj.FlatButtonPainting(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
{$IFDEF MSWINDOWS}
var Bg: TFmxObject;
    B: TSpeedButton;
    Op: Single;
{$ENDIF}
begin
 if Sender = sbDel then begin
  if FDelBackground = nil then FDelBackground := TBrush.Create(TBrushKind.Solid, TAlphaColors.WhiteSmoke);
  Canvas.FillRect(ARect, 1, FDelBackground);
 end;
{$IFDEF MSWINDOWS}
 if not (Sender is TSpeedButton) then exit;
 B := TSpeedButton(Sender);
 Bg := B.FindStyleResource('background');
 if not (Bg is TControl) then exit;
 if B.IsPressed or B.IsMouseOver then Op := 1 else Op := 0;
 if TControl(Bg).Opacity <> Op then TControl(Bg).Opacity := Op;
{$ENDIF}
end;

// кнопка панели линейных знаков (Opr - код операции objTopology32): обработчик
// мыши TMouseTopology, как TinstLines.sbLineRotateClick старой программы
procedure TMainFormMouseObj.InstLinesTool(Sender: TObject; Opr: Integer);
{$IFDEF MOUSE32}
var I: Integer;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if (Selector = nil) or (TwgForm = nil) then exit;
// кнопки инструментов рисования отжимаются
 for I := 0 to ComponentCount - 1 do
  if (Components[I] is TSpeedButton) and (TSpeedButton(Components[I]).GroupName = 'PaintTools') then TSpeedButton(Components[I]).IsPressed := False;
 Selector.LOperation := Opr;
 MouseObject := TMouseTopology.Create(TwgForm, nil);
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 UpdateEscButton(1);
{$ENDIF}
end;

// кнопка панели блоков (Opr - код операции objHotSpot32): обработчик мыши
// TMouseHotSpot с выбранным блоком, как TinstBlocks.sbSetPointClick старой программы
procedure TMainFormMouseObj.InstBlocksTool(Sender: TObject; Opr: Integer);
{$IFDEF MOUSE32}
var I: Integer;
    B: TObject;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if (Selector = nil) or (TwgForm = nil) then exit;
 B := InstBlocks.SelectedBlock;
 if not (B is TGeoBlock) then exit;
// кнопки инструментов рисования отжимаются
 for I := 0 to ComponentCount - 1 do
  if (Components[I] is TSpeedButton) and (TSpeedButton(Components[I]).GroupName = 'PaintTools') then TSpeedButton(Components[I]).IsPressed := False;
 Selector.LOperation := Opr;
 MouseObject := TMouseHotSpot.Create(TwgForm, nil);
 TMouseHotSpot(MouseObject).Block := TGeoBlock(B);
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 UpdateEscButton(1);
{$ENDIF}
end;

// выбран другой блок: он становится устанавливаемым блоком
// (TinstBlocks.CBPointZnakClick старой программы)
procedure TMainFormMouseObj.InstBlocksZnakSelected(Sender: TObject);
{$IFDEF MOUSE32}
var B: TObject;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if not (MouseObject is TMouseHotSpot) then exit;
 B := InstBlocks.SelectedBlock;
 if not (B is TGeoBlock) then exit;
 TMouseHotSpot(MouseObject).Block := TGeoBlock(B);
 MouseObject.Return(InstBlocks);
{$ENDIF}
end;

// слой, выбранный в списке слоев, - выделенным объектам (контурам и точечным),
// которые еще не в нем; изменение с отменой (PropEditorForm.ApplyToObjects)
procedure TMainFormMouseObj.LayerSelected(Sender: TObject);
var L: TResource;
begin
 if (LayerFrame = nil) or (PropEditorForm = nil) then exit;
 L := LayerFrame.ActiveLayer;
 if L = nil then exit;
 if MouseObject = nil then exit;
 PropEditorForm.ApplyToObjects('SetLayer...', L,
  function(Obj: TObject): Boolean
  begin
   Result := ((Obj is TLot) or (Obj is TPointDot)) and (TTD(Obj).GetLayer <> L);
  end,
  procedure(Obj: TObject)
  begin
  end);
end;

procedure TMainFormMouseObj.SelectLayerObjects(Sender: TObject; Layer: TResource; IncludeChildren: Boolean; Kind: TLayerSelectKind);
begin
{$IFDEF MOUSE32}
 if (TwgForm = nil) or (Selector = nil) or (Layer = nil) then exit;
 if not (MouseObject is TEditMap) or (Selector.LOperation <> em_GetObject) then MouseObject := nil;
 if not (MouseObject is TEditMap) then exit;
 if (LayerFrame = nil) or not LayerFrame.ListOpen then FocusMainForm;
 TEditMap(MouseObject).SelectObjectsByLayer(Layer, IncludeChildren, Kind in [lskAll, lskAreas], Kind in [lskAll, lskLines], Kind in [lskAll, lskPoints], Kind in [lskAll, lskTexts]);
{$ENDIF}
end;

// ClassBuildII перевязывает примитивы со слоями; старые ссылки в выделении
// должны быть сняты до пересборки.
procedure TMainFormMouseObj.LayerVisibilityClassBuild(Sender: TObject);
begin
{$IFDEF MOUSE32}
 if MouseObject is TEditMap then
  TEditMap(MouseObject).Objects.DeleteAll;
{$ENDIF}
end;

// выбран другой знак: он становится знаком новых точек (в старой программе -
// пользовательское свойство 'Знак' и MouseObject.Return)
procedure TMainFormMouseObj.InstPointsZnakSelected(Sender: TObject);
begin
{$IFDEF MOUSE32}
 TopoZnakNum := InstPoints.SelectedZnakNum;
 if MouseObject is TMouseTopo then MouseObject.Return(InstPoints);
{$ENDIF}
end;

// клавиши - в обработчик мыши (выбор операции, Esc, Shift/Ctrl), кроме ввода
// в поля редактирования; только для перенесенных обработчиков (MOUSE32)
// клавиши с символом (цифры, точка, буквы) FMX передает с Key = 0 и символом в
// KeyChar - для операций мыши (коды клавиш, как в старой программе) символ
// переводится в код: цифра и латинская буква - код клавиши ('a' - 'A'), точка
// и запятая - 190 (VK_OEM_PERIOD), остальные - код символа
procedure TMainFormMouseObj.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
{$IFDEF MOUSE32}
var Hook: Boolean;
    K: Word;
// полная клавиатура панели параметров (ввод текста): символ, Backspace, Enter -
// в активную кнопку панели; клавиши букв и цифр без символа не идут операции
// (буквы - ее команды); Escape и остальные - операции
function FullKeyboardKey: Boolean;
begin
 Result := True;
 if Key = vkBack then AccuDraw.BackChar else
 if Key = vkReturn then AccuDraw.DoEnter else
 if KeyChar >= ' ' then AccuDraw.AddChar(KeyChar) else
  Result := (KeyChar = #0) and (((Key >= vk0) and (Key <= vkZ)) or ((Key >= vkNumpad0) and (Key <= vkDivide)) or (Key = vkSpace) or (Key >= vkSemicolon));
end;
{$ENDIF}
begin
// открыт диалог панелью поверх формы (Android): Esc / «Назад» закрывают его,
// остальные клавиши - элементам диалога, не операциям карты
 if DialogOpen then begin
  if not DialogKeyDown(Key, KeyChar) then inherited;
  exit;
 end;
{$IFDEF MOUSE32}
 if (AccuDraw <> nil) and AccuDraw.Visible and AccuDraw.FullKeyboard and not ((Focused <> nil) and ((Focused.GetObject is TCustomEdit) or (Focused.GetObject is TCustomMemo))) then
  if FullKeyboardKey then begin
   Key := 0;
   KeyChar := #0;
   exit;
  end;
 K := Key;
 if (K = 0) and (KeyChar <> #0) then
  if CharInSet(KeyChar, ['.', ',']) then K := 190 else
  if CharInSet(KeyChar, ['a'..'z']) then K := Ord(KeyChar) - 32 else
   K := Ord(KeyChar);
 if (MouseObject <> nil) and (K <> 0) and not ((Focused <> nil) and ((Focused.GetObject is TCustomEdit) or (Focused.GetObject is TCustomMemo))) then begin
  Hook := False;
  MouseObject.KeyDown(TwgForm, K, Shift, Hook);
  if Hook then begin
   Key := 0;
   KeyChar := #0;
   exit;
  end;
 end;
// Escape, не принятый операцией (отмена преобразования в TEditMap), - кнопка
// Esc: операция завершается, кнопки инструментов отжимаются. В поле ввода
// Escape остается полю
 if (Key = vkEscape) and not ((Focused <> nil) and ((Focused.GetObject is TCustomEdit) or (Focused.GetObject is TCustomMemo))) then begin
  btnEscClick(btnEsc);
  Key := 0;
  KeyChar := #0;
  exit;
 end;
{$ENDIF}
 inherited;
end;

procedure TMainFormMouseObj.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
{$IFDEF MOUSE32}
var Hook: Boolean;
{$ENDIF}
begin
{$IFDEF MOUSE32}
// отпускание Shift/Ctrl передается всегда, иначе ShiftPress/ControlPress залипают
 if (MouseObject <> nil) and (Key <> 0) then begin
  Hook := False;
  MouseObject.KeyUp(TwgForm, Key, Shift, Hook);
 end;
{$ENDIF}
 inherited;
end;

procedure TMainFormMouseObj.btnGPKGBClick(Sender: TObject);
begin
 inherited;
 pickGpkgFile(
  procedure(const LocalPath: string)
  var Reader: TGPKGReader;
   Tables: TStringList;
   I: Integer;
   Layer: TGPKGLayer;
   Msg, S: string;
  begin
   if LocalPath = '' then exit;
   WriteIn(['gpkg: ', LocalPath]);
   try
    WriteIn(['size: ', TFile.GetSize(LocalPath)]);
   except
   end;
   Reader := TGPKGReader.Create(LocalPath);
   try
    if not Reader.Open then
    begin
     ShowMessage('open gpkg failed');
     exit;
    end;
    PrintGPKGLayers(Reader);
    Msg := 'file: ' + LocalPath + sLineBreak;
    try
     Msg := Msg + 'size: ' + IntToStr(TFile.GetSize(LocalPath)) + sLineBreak;
    except
    end;
    Msg := Msg + sLineBreak;

    Tables := Reader.GetTableNames;
    try
     Msg := Msg + 'tables:' + sLineBreak;
     for I := 0 to Tables.Count - 1 do
      Msg := Msg + ' ' + Tables[I] + sLineBreak;
    finally
     Tables.Free;
    end;
    Msg := Msg + sLineBreak;

    Msg := Msg + 'layers (gpkg_contents):' + sLineBreak;
    for I := 0 to Reader.GetLayerCount - 1 do
    begin
     Layer := Reader.GetLayer(I);
     S := Layer.TableName;
     if Layer.Identifier <> '' then S := S + ' | ' + Layer.Identifier;
     if Layer.DataType <> '' then S := S + ' | ' + Layer.DataType;
     if Layer.Description <> '' then S := S + sLineBreak + '  ' + Layer.Description;
     S := S + sLineBreak + '  bbox: ' +
      Format('%.6f, %.6f, %.6f, %.6f', [Layer.MinX, Layer.MinY, Layer.MaxX, Layer.MaxY]);
     if Layer.LastChange <> '' then S := S + sLineBreak + '  last_change: ' + Layer.LastChange;
     Msg := Msg + S + sLineBreak + sLineBreak;
    end;

    ShowMessage(Msg);
   finally
    Reader.Free;
   end;
  end);
end;

destructor TMainFormMouseObj.Destroy;
begin
 FreeAndNil(FDelBackground);
 FreeAndNil(FTreeHintLabel);
 FreeAndNil(FTreeHintBox);
 FreeAndNil(instPoints);
 FreeAndNil(instLines);
 FreeAndNil(instBlocks);
   WriteIn(['Mouse1']);
  if FInteractionWatchTimer <> nil then
  begin
    FInteractionWatchTimer.Enabled := False;
    FInteractionWatchTimer.Free;
    FInteractionWatchTimer := nil;
  end;
  if FOverlayPainter <> nil then begin
   FOverlayPainter.Free;
   FOverlayPainter := nil;
  end;
 //
  if FMouseObject <> nil then begin
   FMouseObject.Free;
   FMouseObject := nil;
  end;
  if FSuspendedMouseObject <> nil then begin
   FSuspendedMouseObject.Free;
   FSuspendedMouseObject := nil;
  end;
   WriteIn(['Mouse2']);
  inherited Destroy;
end;

procedure TMainFormMouseObj.SkPainterMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
 FTouchCancelled := False;
 FTouchDown := False;
// средняя кнопка (перемещение карты) - всегда форме, в обработчик мыши не попадает
 If Button = TMouseButton.mbMiddle then begin
  inherited;
  exit;
 end;
// работа пером: палец только перемещает карту; перо с нажатой кнопкой - правая кнопка
 If FingerOnlyPans then begin
  inherited;
  exit;
 end;
 If StylusRightButton then begin
  Button := TMouseButton.mbRight;
  Shift := Shift - [ssLeft] + [ssRight];
 end;
// палец или перо: нажатие придерживается (долгое нажатие - правая кнопка)
 If (Button = TMouseButton.mbLeft) and (MouseObject <> nil) and (StylusTool in [stFinger, stStylus, stEraser]) then begin
  FLongPending := True;
  FLongFired := False;
  FLongSender := Sender;
  FLongShift := Shift;
  FLongPos := PointF(X, Y);
  FLongSlop := LongPressSlop; // системный допуск сдвига
  if FLongTimer = nil then begin
   FLongTimer := TTimer.Create(Self);
   FLongTimer.OnTimer := LongPressTimer;
  end;
  FLongTimer.Enabled := False;
  FLongTimer.Interval := LongPressTimeout; // системное время долгого нажатия
  FLongTimer.Enabled := True;
  exit;
 end;
 PainterDown(Sender, Button, Shift, X, Y);
end;

// нажатие - обработчику мыши, не перехвачено - форме (перемещение карты)
procedure TMainFormMouseObj.PainterDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var Hook: Boolean;
    XPix, YPix, XGeo, YGeo: Double;
begin
 Hook := False;
 If MouseObject <> nil then begin
  FTouchDown := StylusTool in [stFinger, stStylus, stEraser];
  XPix := X * LastCanvasScale; YPix := Y * LastCanvasScale;
  XGeo := Selector.XGeo(Round(XPix)); YGeo := Selector.YGeo(Round(YPix));
  MouseObject.MouseDown(TwgForm, Button, Shift, XGeo, YGeo, Hook);
  if not Hook then
    inherited SkPainterMouseDown(Sender, Button, Shift, X, Y);
 end else
  inherited SkPainterMouseDown(Sender, Button, Shift, X, Y);
end;

// придержанное нажатие - обычным нажатием (отпускание, сдвиг)
procedure TMainFormMouseObj.LongPressFlush;
begin
 if not FLongPending then exit;
 FLongPending := False;
 FLongTimer.Enabled := False;
 PainterDown(FLongSender, TMouseButton.mbLeft, FLongShift, FLongPos.X, FLongPos.Y);
end;

// удержание на месте - правая кнопка
procedure TMainFormMouseObj.LongPressTimer(Sender: TObject);
begin
 FLongTimer.Enabled := False;
 if not FLongPending then exit;
 if StylusMultiTouch then begin
  TouchCancel(FLongPos.X, FLongPos.Y);
  exit;
 end;
 FLongPending := False;
 FLongFired := True;
 PainterDown(FLongSender, TMouseButton.mbRight, FLongShift - [ssLeft] + [ssRight], FLongPos.X, FLongPos.Y);
 InvalidateOverlayLive;
 RepaintLive;
end;

procedure TMainFormMouseObj.SkPainterMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Single);
var Hook: Boolean;
    XPix, YPix, XGeo, YGeo: Double;
    T0, T1: UInt64;
begin
 Hook := False;
 MousePos := PointF(X, Y);
// касание двумя пальцами: карту перемещает и масштабирует жест (SkPainterGesture)
 If StylusMultiTouch then TouchCancel(X, Y);
 If FTouchCancelled then exit;
// придержанное нажатие: сдвиг дальше допуска - обычное нажатие, дрожание
// пальца или пера на месте - пропускается; после правой кнопки (долгое
// нажатие) движения до отпускания не обрабатываются
 If FLongPending then begin
  if (Abs(X - FLongPos.X) <= FLongSlop) and (Abs(Y - FLongPos.Y) <= FLongSlop) then exit;
  LongPressFlush;
 end;
 If FLongFired then exit;
// карта перемещается (нажато колесо или начато формой) - движение только форме:
// обработчики мыши перехватывают каждое движение (Hook) и обрывали перемещение
 If IsPanning or (ssMiddle in Shift) or FingerOnlyPans then begin
  HideTreeHintBox;
  inherited;
  UpdateStatusGeo(X, Y, '');
  exit;
 end;
 If StylusRightButton and (ssLeft in Shift) then Shift := Shift - [ssLeft] + [ssRight];
 If MouseObject <> nil then begin
  XPix := X * LastCanvasScale; YPix := Y * LastCanvasScale;
  XGeo := Selector.XGeo(Round(XPix)); YGeo := Selector.YGeo(Round(YPix));
  T0 := TThread.GetTickCount64;
  MouseObject.MouseMove(TwgForm, Shift, XGeo, YGeo, Hook);
  T1 := TThread.GetTickCount64;
  UpdateTreeHintBox(X, Y);
  UpdateStatusGeo(X, Y, MouseObject.Hint);
  InvalidateOverlayLive;
 // live-слой (резиновые линии, рамка) перерисовывается без перерендера сцены
  RepaintLive;
 // отладка фризов: обработка движения инструментом и строка состояния 30 мс и больше
 // if TThread.GetTickCount64 - T0 >= 30 then
  // WriteIn(['MouseMove ', MouseObject.ClassName, ' tool ms=', T1 - T0, ' status+live ms=', TThread.GetTickCount64 - T1]);
 // if SkPainter <> nil then
 //   SkPainter.Redraw;
  if not Hook then
    inherited;
 end
 else begin
  HideTreeHintBox;
  inherited;
  UpdateStatusGeo(X, Y, '');
 end;
end;

procedure TMainFormMouseObj.SkPainterMouseLeave(Sender: TObject);
begin
 HideTreeHintBox;
 inherited;
end;

procedure TMainFormMouseObj.SkPainterMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
// средняя кнопка (конец перемещения карты), касание двумя пальцами - форме
 If StylusMultiTouch then TouchCancel(X, Y);
 If (Button = TMouseButton.mbMiddle) or FingerOnlyPans or FTouchCancelled then begin
  FTouchCancelled := False;
  FTouchDown := False;
  inherited;
  RequestOverlayRedraw;
  exit;
 end;
// короткое нажатие пальцем или пером - щелчок; после долгого - отпускание правой
 If FLongPending then LongPressFlush;
 If StylusRightButton or FLongFired then begin
  FLongFired := False;
  Button := TMouseButton.mbRight;
  Shift := Shift - [ssLeft] + [ssRight];
 end;
 FTouchDown := False;
 PainterUp(Sender, Button, Shift, X, Y);
end;

// касание вторым пальцем: касание первым отменяется - придержанное нажатие
// сбрасывается, переданное обработчику мыши - отпускается здесь
procedure TMainFormMouseObj.TouchCancel(X, Y: Single);
begin
 if FTouchCancelled then exit;
 FTouchCancelled := True;
 if FLongPending then begin
  FLongPending := False;
  FLongTimer.Enabled := False;
 end else
 if FTouchDown then begin
  if FLongFired then PainterUp(SkPainter, TMouseButton.mbRight, [ssRight], X, Y) else PainterUp(SkPainter, TMouseButton.mbLeft, [ssLeft], X, Y);
 end;
 FLongFired := False;
 FTouchDown := False;
end;

// отпускание - обработчику мыши, не перехвачено - форме
procedure TMainFormMouseObj.PainterUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var Hook: Boolean;
    XPix, YPix, XGeo, YGeo: Double;
begin
 Hook := False;
 If MouseObject <> nil then begin
  XPix := X * LastCanvasScale; YPix := Y * LastCanvasScale;
  XGeo := Selector.XGeo(Round(XPix)); YGeo := Selector.YGeo(Round(YPix));
  MouseObject.MouseUp(TwgForm, Button, Shift, XGeo, YGeo, Hook);
 // перемещение, начатое формой, заканчивает форма (иначе PanActive остался бы
 // включенным и обработчик мыши перестал бы получать движения)
  if not Hook or IsPanning then
  begin
    inherited SkPainterMouseUp(Sender, Button, Shift, X, Y);
    RequestOverlayRedraw;
  end;
 end else
  inherited SkPainterMouseUp(Sender, Button, Shift, X, Y);
end;

// колесо (масштабирование) - всегда форме, обработчикам мыши не передается
procedure TMainFormMouseObj.SkPainterMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
var T0, Dt: UInt64;
begin
 T0 := TThread.GetTickCount64;
 inherited;
 RequestOverlayRedraw;
 Dt := TThread.GetTickCount64 - T0;
// WriteIn(['MWheel ms=', Dt]);
end;

procedure TMainFormMouseObj.PaintAfter(const ACanvas: ISkCanvas; const Rect: TRectF);
var T0, Dt: UInt64;
    NowT: UInt64;
begin
  // live overlay is drawn into the sfOverlayLive surface and composed in SkPainterDraw
end;

end.

