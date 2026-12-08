unit MainFrmDendro;

// Главная форма ОЗН (дендро): кнопки панели ToolBarOZN (бывшая pDendro старой
// программы MainSkinFormDendro) и служебные процедуры из MasterDendroForm.
// Кнопки ОЗН идут в ToolButtonClick формы (единая схема включения операций
// мыши) и обрабатываются здесь (DendroButtonClick).
// Перенесено: установка дерева лиственного/хвойного, кустарника (sbSetD,
// sbSetE, sbSetK - TMasterDendro.sbSetDClick): знак на вкладке «Паспорт
// зеленых насаждений», операция TMouseTopo mp_SetP, диалог атрибутов
// TVarSetDlg1 (режим TABLET) или TVarSetDlg.
// Номер участка газона (sbNumUCH, Tag = 14): знак 201, диалог TVarSetDlg2; меню
// sbNumUchDropDown (pmLawn старой программы): «Ввод» - то же, в режиме TABLET -
// пункты «тип + состояние» (код 11..53): атрибуты газона без диалога.
// Группы (sbSetG - гк, sbGD - гд, sbGI - жи, sbGC - цв, sbGR - кр; Tag 0..4):
// рисуется контур (живая изгородь - линия, остальные - полигон), по его
// завершении (OnCreateLine2, TMasterDendro.CreateLine) - установка знака с
// атрибутом NAME = ГК/ГД/ЖИ/ЦВ, точка - в начало контура; при включенном
// cbOnlyAttr - только знак, без контура. Диалог: цветник - TVarSetDlg3,
// остальные - TVarSetDlg1 (режим TABLET).
// Изменение атрибутов (нумерации) знака (sbNum - TMasterDendro.sbNumClick):
// обработчик TDataZnkSet (objDataZnk32), операция Lo_TextZnak, VarSetForm1 = 1.
// Притягивание (sbP2P 101, sSpeedButton40 102, sSpeedButton39 103,
// sSpeedButton42 104 - TSkinFormDendro.sbP2PClick): TMouseTopo (objTopo32),
// меню автопритягивания (PopUpAttraction), радиусы поиска UpDown1 (+-0.25) и
// UpDown2 (+-0.1, автопритягивание заново).
// Не перенесено: связь с сервером (dendroAddPrim, dendroModifiedPrim, Tree.gmf),
// засечки.

interface

{$DEFINE MOUSE32}

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Graphics, FMX.Controls, FMX.Forms, FMX.Dialogs, FMX.StdCtrls,
  MainFrmOSM, FMX.Memo.Types, System.Skia, System.ImageList, FMX.ImgList,
  InstLayerFrame, FMX.Ani, FMX.Layouts, FMX.Skia, FMX.Objects,
  FMX.Controls.Presentation, FMX.ScrollBox, FMX.Memo, FMX.Menus, FMX.ListBox,
  SelectedObjects, FrameDendro, FrameJSON, newForm0, GmfWorkOrder, System.Generics.Collections, EcLot;

const
// вкладка дендро-знаков панели точечных знаков
  DendroTabName = 'Паспорт зеленых насаждений';

type
  TMainFormDendro = class(TMainFormOSM)
    btnSave: TCornerButton;
    btnSaveAs: TCornerButton;
    sbTrack: TSpeedButton;
    sbHint: TSpeedButton;
    sbAutoLawn: TSpeedButton;
    ImageListTrack: TImageList;
    btnFit: TCornerButton;
    btnRest: TCornerButton;
    pnlHistory: TLayout;
    btnUndo: TButton;
    btnRedo: TButton;
    procedure btnSaveClick(Sender: TObject);
    procedure btnSaveAsClick(Sender: TObject);
    procedure ToolButtonClick(Sender: TObject);
    procedure btnFitClick(Sender: TObject);
    procedure btnPaintClick(Sender: TObject);
    procedure btnRestClick(Sender: TObject);
    procedure btnUndoClick(Sender: TObject);
    procedure btnRedoClick(Sender: TObject);
  private
    FAttractionMenu: TPopupMenu; // меню автопритягивания (PopUpAttraction)
    FAttractionPopup: Boolean; // меню показывается - пересоздавать его нельзя
    FGroupTag: Integer; // вид группы, контур которой рисуется
    FTrackMouse: TObject; // обработчик рисования трека (сравнение с MouseObject)
    FWorkOrderOpenedAt: TDateTime;
    FReleaseExitPending: Boolean;
    FReleaseTimer: TTimer;
    FReleaseLock: TRectangle;
    FWorkOrderInitial: TWorkOrderSnapshot;
    FWorkOrderSaves: TArray<TWorkOrderSave>;
    FWorkOrderDescriptions: TDictionary<TGUID, String>;
    FWorkOrderAddedPlants: TDictionary<TGUID, TWorkOrderPoint>;
    FFrameDendro: TFrameDendro;
    FFrameJSON: TFrameJSON;
    FButtonMenu: TPopupMenu; // выпадающее меню кнопки (sbFindZN, sbExportCSV, sSpeedButton36)
    FMenuShade: TRectangle;  // Android: подложка меню кнопки-панели (нажатие мимо - закрыть)
    FMenuAction: TNotifyEvent;
    procedure StartWorkOrder;
    procedure UpdateHistoryButtons(Sender: TObject);
    procedure ApplyHistoryStep(IsRedo: Boolean);
    procedure CheckRelease(Sender: TObject);
    procedure ShowReleaseExpired;
    procedure ReleaseSaveClick(Sender: TObject);
    procedure ReleaseCloseClick(Sender: TObject);
    procedure StoreReleaseMapRecord;
    procedure ReadReleaseMapRecord;
    procedure SaveWorkOrder(const MapPath: String);
   // Tag - вид насаждения (10, 11, 12, 14), Mode - режим диалога атрибутов
   // (TMouseTopo.VarSetForm1: 0 - TVarSetDlg, 1 - форма по виду, >1 - код газона)
    procedure DendroSetZnak(Sender: TObject; Tag: Integer; Mode: Byte);
    procedure LawnMenuPopup;
    procedure LawnMenuClick(Sender: TObject);
    procedure AutoLawn;
    procedure PlaceLawnNumbers(const Lots: TArray<TLot>; FirstNumber: Int64; Skipped: Integer);
   // группы: Tag 0..4 - знак, контур, установка знака по контуру
    procedure DendroGroup(Sender: TObject; Tag: Integer);
    procedure DendroCreateLine(Sender: TObject);
   // трек (sbTrack): полилиния со знаком 2002, знаки начала 2003 и конца 2004
    procedure DendroTrack(Sender: TObject);
    procedure DendroCreateTrack(Sender: TObject);
    function DendroAddTrackMark(F: TObject; Lot: TObject; D: TObject; Znak: Integer; const Attr, Value: String): Boolean;
    procedure OnlyAttrChange(Sender: TObject);
    procedure SetDendroDialogClass(Tag: Integer);
   // изменение атрибутов знака под курсором (sbNum)
    procedure DendroNum(Sender: TObject);
   // установка точки методом перпендикуляров (dnrPerp) и обратной засечки
   // (dnrZas) в слой «Точки пользователя» - TZas32 (objAddZas32)
    procedure DendroZas(Sender: TObject);
   // притягивание (sbP2P, sSpeedButton40/39/42 - TSkinFormDendro.sbP2PClick):
   // TMouseTopo, операция = Tag кнопки (mp_Point2Point..mp_Point2Point4)
    procedure DendroAttraction(Sender: TObject);
    procedure AttractionMenuPopup(Sender: TObject);
    procedure BuildAttractionMenu;
    procedure AttractionMenuClick(Sender: TObject);
   // радиусы поиска (UpDown1 - ручные методы, UpDown2 - автопритягивание)
    procedure UpDown1Click(Sender: TObject);
    procedure UpDown2Click(Sender: TObject);
    procedure UpdateRadiusHints;
   // знак вида Tag на вкладке дендро-знаков панели точечных знаков
   // операции ЗН (pOprZN) и актуализация (pActual) старой программы
    function DendroFrame: TFrameDendro;
    function JSONFrame: TFrameJSON;
   // выбранные объекты (TEditMap), nil - выбора нет
    function SelectedObjects: TSelectedObjects;
   // карта изменена: пересборка классов, сцена заново
    procedure DendroChanged(Sender: TObject);
    procedure RestoreTwigs(Recovery: TTwigsCollect);
    procedure SaveMapTo(AskName: Boolean; const AfterSave: TProc = nil);
    function MapModified: Boolean;
    procedure ResetMapModified;
    procedure ConfirmSaveThen(const Next: TProc);
    procedure ShowButtonMenu(Btn: TControl; const Items: array of String; const Tags: array of Integer; Action: TNotifyEvent = nil; MinWidth: Single = 220);
    procedure ButtonMenuClick(Sender: TObject);
   // Android: меню кнопки - панель в форме под кнопкой
    procedure ShowButtonMenuPanel(Btn: TControl; const Items: array of String; const Tags: array of Integer; Action: TNotifyEvent; MinWidth: Single);
    procedure CloseButtonMenuPanel;
    procedure MenuShadeClick(Sender: TObject);
    procedure MenuPanelItemClick(const Sender: TCustomListBox; const Item: TListBoxItem);
    procedure OrderProperties;
    procedure AutoProps;
    procedure ImportTrees;
    procedure StatDelete(Restore: Boolean);
    procedure PointZNLawn(OldNums: Boolean);
    procedure ExportFoto;
    procedure ExportTrack;
    procedure ExportDXF(CorrectionOnly: Boolean);
    procedure ImportDXF;
  protected
    FCloseConfirmed: Boolean; // ответ о сохранении перед закрытием получен
    FOpenConfirmed: Boolean;  // ответ о сохранении перед открытием получен
    function SelectDendroZnak(Tag: Integer): Boolean;
    function DendroButtonClick(Sender: TObject): Boolean; override;
    procedure DoShow; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure OpenGmfFileSkia(const LocalPath: string; SaveInPlace: Boolean = False); override;
    procedure MapOpened(const LocalPath: string; NewMap: Boolean); override;
  public
   // режим TABLET: диалог атрибутов TVarSetDlg1 (SetTexts2), иначе - TVarSetDlg
    Tablet: Boolean;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
   // несохраненная карта - вопрос о сохранении перед закрытием программы
    function CloseQuery: Boolean; override;
  end;

var
  MainFormDendro: TMainFormDendro;

implementation

uses Lib, Lines2, UndoColNew, GBFWUndo, newClassBuilder, Writer, newProcs, newSelector, UpdateMessages, VarSetForm, VarSetForm1, VarSetForm2, VarSetForm3
     {$IFDEF MOUSE32}, objMouse32, objMouseDraw32, objTopo32, objDataZnk32, objEditMap32, objAddZas32{$ENDIF}, Collect,
     StreamSelfTest, DlgGlobalSave, System.IOUtils, System.Generics.Defaults, FMX.DialogService,
     newConsts, newProperties, newResource, newBlock, UserObject, LBN, EcDot, ECText,
     WpTwigs, FramePropEditor, WpTForm2, EcDot2, TwgDraw, GmfReleasePolicy, System.DateUtils, DXFExport, DXFImport, Polygons, System.StrUtils, System.Math, MainFrmMouseObj, AppForms, AppUI;

{$R *.fmx}

const
 WorkOrderPdfEnabled = False;
 LawnInputTag = 100;
 LawnTypes: array[1..5] of String = ('Обыкновенный', 'Луговой, разнотравный', 'Партерный', 'На откосе', 'Иного типа');

function LoadRecoveryTwigs(const FileName: String; Selector: TSelector;
 out MapVersion: Integer): TTwigsCollect;
const
 Signature: array[0..7] of AnsiChar = ('G','M','F','S','A','V','0','1');
 RecoveryVersion = 1;
 MaxPrimitiveCount = 10000000;
var Stream: TBufStream;
    FileSignature: array[0..7] of AnsiChar;
    Recovery: TTwigsCollect;
    Obj: TTwgObject;
    Count, I, FileRecoveryVersion, OldMapVersion: Integer;
 //
 function ReadInteger(const Name: String): Integer;
 begin
  if Stream.GetSize - Stream.GetPos < SizeOf(FixedInt) then
   raise EStreamError.CreateFmt('Неожиданный конец .sav перед полем «%s»', [Name]);
  Result := Stream.ReadInt32;
 end;
 //
 procedure CheckCount(const Name: String; Value: Integer);
 begin
  if (Value < 0) or (Value > MaxPrimitiveCount) then
   raise EStreamError.CreateFmt('Недопустимое количество %s: %d', [Name, Value]);
 end;
//
begin
 MapVersion := 0;
 Stream := TBufStream.InitFileStream(AnsiString(FileName), fmOpenRead or fmShareDenyWrite);
 try
  Stream.Selector := Selector;
  if Stream.Read(FileSignature, SizeOf(FileSignature)) <> SizeOf(FileSignature) then
   raise EStreamError.Create('Заголовок .sav поврежден');
  if not CompareMem(@FileSignature, @Signature, SizeOf(Signature)) then
   raise EStreamError.Create('Неверная сигнатура .sav');
  FileRecoveryVersion := ReadInteger('версия восстановления');
  if FileRecoveryVersion <> RecoveryVersion then
   raise EStreamError.CreateFmt('Версия формата восстановления %d не поддерживается', [FileRecoveryVersion]);
  MapVersion := ReadInteger('версия карты');
  if (MapVersion < 1) or (MapVersion > newConsts.VerConst) then
   raise EStreamError.CreateFmt('Версия карты %d не поддерживается', [MapVersion]);
  //
  Recovery := TTwigsCollect.Create(Selector);
  OldMapVersion := newConsts.Version;
  newConsts.Version := MapVersion;
  try
   Count := ReadInteger('линейные примитивы');
   CheckCount('линейных примитивов', Count);
   Recovery.TwigsLarge.SetLimit(Count);
   for I := 0 to Count - 1 do begin
    Obj := Stream.Get;
    Recovery.TwigsLarge.Insert(Obj);
    if not (Obj is TTwig) then
     raise EStreamError.CreateFmt('Объект %d не является линейным примитивом', [I]);
   end;
   //
   Count := ReadInteger('площадные примитивы');
   CheckCount('площадных примитивов', Count);
   Recovery.LotsLarge.SetLimit(Count);
   for I := 0 to Count - 1 do begin
    Obj := Stream.Get;
    Recovery.LotsLarge.Insert(Obj);
    if not (Obj is TLot) then
     raise EStreamError.CreateFmt('Объект %d не является площадным примитивом', [I]);
   end;
   //
   Count := ReadInteger('точечные примитивы и подписи');
   CheckCount('точечных примитивов и подписей', Count);
   Recovery.PAnyLarge.SetLimit(Count);
   Recovery.AnyLarge.SetLimit(Count);
   for I := 0 to Count - 1 do begin
    Obj := Stream.Get;
    Recovery.PAnyLarge.Insert(Obj);
    if not (Obj is TPtr) then
     raise EStreamError.CreateFmt('Тип примитива %d поврежден', [I]);
    Obj := Stream.Get;
    Recovery.AnyLarge.Insert(Obj);
    if Obj = nil then
     raise EStreamError.CreateFmt('Примитив %d отсутствует', [I]);
   end;
   if Stream.GetPos <> Stream.GetSize then
    raise EStreamError.CreateFmt('После данных .sav осталось %d лишних байт',
     [Stream.GetSize - Stream.GetPos]);
   Recovery.TwigsCount := Recovery.TwigsLarge.Count;
   Recovery.LotsCount := Recovery.LotsLarge.Count;
   Recovery.AnyCount := Recovery.AnyLarge.Count;
   Result := Recovery;
   Recovery := nil;
  finally
   newConsts.Version := OldMapVersion;
   Recovery.Free;
  end;
 finally
  Stream.Free;
 end;
end;

function TwigsStatistics(const Title: String; Twigs: TTwigsCollect): String;
begin
 Result := Title + sLineBreak +
  'Линейных: ' + IntToStr(Twigs.TwigsLarge.Count) + sLineBreak +
  'Площадных: ' + IntToStr(Twigs.LotsLarge.Count) + sLineBreak +
  'Точечных и подписей: ' + IntToStr(Twigs.AnyLarge.Count) + sLineBreak +
  'Всего: ' + IntToStr(Twigs.TwigsLarge.Count + Twigs.LotsLarge.Count + Twigs.AnyLarge.Count);
end;

// Обычное сохранение локально открытой карты - по ее текущему пути.
// Для «Сохранить как» и карты из облака используется выбор папки.
// AfterSave вызывается после успешной записи карты.
procedure TMainFormDendro.SaveMapTo(AskName: Boolean; const AfterSave: TProc = nil);
var Map: TForm2;
    SaveToPath: TProc<string>;
begin
 Map := TwgForm;
 if Map = nil then exit;
 SaveToPath :=
  procedure(FullPath: string)
  var Log: TStringList;
      Ok, ReportFailed: Boolean;
      PreviousPath, PreviousName: AnsiString;
  begin
   if (FullPath = '') or (TwgForm <> Map) then exit;
   Log := TStringList.Create;
   PreviousPath := Map.About.Path;
   PreviousName := Map.About.MyName;
   Ok := False;
   try
    Map.About.Path := AnsiString(IncludeTrailingPathDelimiter(ExtractFileDir(FullPath)));
    Map.About.MyName := AnsiString(ExtractFileName(FullPath));
    StoreReleaseMapRecord;
    Ok := SaveGmfChecked(Map, FullPath, Log);
    ReportFailed := False;
    if Ok then begin
     ResetMapModified;
     UpdateMapCaption;
     if WorkOrderPdfEnabled then
      try
       SaveWorkOrder(FullPath);
      except
       on E: Exception do begin
        ReportFailed := True;
        Log.Add('Карта сохранена. Ошибка записи наряда: ' + E.Message);
       end;
      end;
    end;
    if not Ok or ReportFailed or not Assigned(AfterSave) then ShowMessage(Log.Text);
   finally
    if not Ok then begin
     Map.About.Path := PreviousPath;
     Map.About.MyName := PreviousName;
    end;
    Log.Free;
   end;
   if Ok and Assigned(AfterSave) then AfterSave;
  end;
 if MapSaveInPlace and not AskName then
  SaveToPath(TPath.Combine(String(Map.About.Path), String(Map.About.MyName)))
 else
  SaveMapPicker(String(Map.About.MyName), AskName, SaveToPath);
end;

// карта изменена: TwgForm.Modified ставят изменение свойств, отменяемые
// операции (TUndo: Twigs - это форма карты) и редактирование
function TMainFormDendro.MapModified: Boolean;
begin
 Result := (TwgForm <> nil) and TwgForm.Modified;
end;

// карта открыта или сохранена - изменений нет (TwgForm.Modified хранится и
// в файле - About.ModifiedObject, поэтому после открытия сбрасывается)
procedure TMainFormDendro.ResetMapModified;
begin
 if TwgForm <> nil then TwgForm.Modified := False;
end;

// карта изменена - вопрос о сохранении: Да - сохранение (окно папки, как у
// «Сохранить») и затем Next, Нет - сразу Next, Отмена - ничего
procedure TMainFormDendro.ConfirmSaveThen(const Next: TProc);
begin
 if not MapModified then begin
  Next;
  exit;
 end;
 TDialogService.MessageDialog('Карта ' + string(TwgForm.About.MyName) + ' изменена. Сохранить изменения?',
  TMsgDlgType.mtConfirmation, [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo, TMsgDlgBtn.mbCancel], TMsgDlgBtn.mbYes, 0,
  procedure(const AResult: TModalResult)
  begin
   case AResult of
    mrYes: SaveMapTo(False, Next);
    mrNo: Next;
   end;
  end);
end;

procedure TMainFormDendro.RestoreTwigs(Recovery: TTwigsCollect);
var Current: TTwigsCollect;
    Collection: PCollection;
    I, J: Integer;
    B: Byte;
    Twig: TTwig;
    Lot: TLot;
    Point: TPointDot;
    Font: TEFont;
procedure SwapCollections(var Left, Right: PCollection);
begin
 Collection := Left;
 Left := Right;
 Right := Collection;
end;
begin
 if (TwgForm = nil) or (Recovery = nil) then exit;
 Current := TwgForm.Twigs;
//
 if MouseObject <> nil then MouseObject.DisableRecoverySave;
 MouseObject := nil;
 if TwgForm.Undo <> nil then TUndo(TwgForm.Undo).Clear;
 TwgForm.UndoColl.FreeAll;
 TwgForm.ActiveTwig.FreeAll;
 TwgForm.ActiveText.FreeAll;
 TwgForm.ActiveLotZnak.FreeAll;
 TwgForm.ArcTwigs.DeleteAll;
 TwgForm.LotActive.DeleteAll;
 TwgForm.LotTwig.DeleteAll;
 Current.IndexLarge.DeleteAll;
//
 SwapCollections(Current.TwigsLarge, Recovery.TwigsLarge);
 SwapCollections(Current.LotsLarge, Recovery.LotsLarge);
 SwapCollections(Current.AnyLarge, Recovery.AnyLarge);
 SwapCollections(Current.PAnyLarge, Recovery.PAnyLarge);
 Current.TwigsCount := Current.TwigsLarge.Count;
 Current.LotsCount := Current.LotsLarge.Count;
 Current.AnyCount := Current.AnyLarge.Count;
 Current.TwgForm := TwgForm;
//
 for I := 0 to Current.TwigsCount - 1 do
  TTwig(Current.TwigsLarge[I]).ParentIndex := I;
 for I := 0 to Current.LotsCount - 1 do
  TLot(Current.LotsLarge[I]).ParentIndex := I;
 for I := 0 to Current.AnyCount - 1 do
  if Current.PAt(I) = Twg_Point then TPointDot(Current.AnyLarge[I]).ParentIndex := I;
//
 Selector.Clear;
 for I := 1 to Current.TwigsCount - 1 do begin
  Twig := Current.TAt(I);
  Twig.SetMinMax;
  for J := 0 to Twig.Coord.Count - 1 do
   Selector.AddCoord(Twig[J].XDot, Twig[J].YDot);
 end;
 for I := 0 to Current.AnyCount - 1 do begin
  case Current.PAt(I) of
   Twg_Point: begin
    Point := Current.AAt(I, B);
    Selector.AddCoord(Point.XDot, Point.YDot);
   end;
   Twg_Font: begin
    Font := Current.AAt(I, B);
    Selector.AddCoord(Font.XF, Font.YF);
   end;
  end;
 end;
 for I := 0 to Current.LotsCount - 1 do begin
  Lot := Current.LAt(I);
  Lot.SetMinMax(Current);
 end;
 Selector.UpdateRects(True);
 //
 if MouseObject <> nil then MouseObject.DisableRecoverySave;
 MouseObject := nil;
 TwgForm.Modified := True;
end;

procedure TMainFormDendro.btnRestClick(Sender: TObject);
var MapName, SavFile, Dir, MessageText: String;
    Recovery: TTwigsCollect;
    SavMapVersion: Integer;
begin
 if (TwgForm = nil) or (TwgForm.Twigs = nil) then exit;
 MapName := ExtractFileName(String(TwgForm.About.MyName));
 if MapName = '' then begin
  TDialogService.ShowMessage('У текущей карты нет имени файла');
  exit;
 end;
 Dir := String(TwgForm.About.Path);
 if Dir = '' then Dir := TPath.GetDocumentsPath;
 SavFile := TPath.Combine(Dir, ChangeFileExt(MapName, '.sav'));
 if not TFile.Exists(SavFile) then begin
  TDialogService.ShowMessage('Файл восстановления не найден:' + sLineBreak + SavFile);
  exit;
 end;
 //
 Recovery := nil;
 try
  Recovery := LoadRecoveryTwigs(SavFile, Selector, SavMapVersion);
 except
  on E: Exception do begin
   TDialogService.ShowMessage('Файл восстановления не прочитан:' + sLineBreak + E.Message);
   exit;
  end;
 end;
 //
 try
  MessageText := TwigsStatistics('Текущая карта', TwgForm.Twigs) +
   sLineBreak + sLineBreak + TwigsStatistics('Файл восстановления', Recovery) +
   sLineBreak + 'Версия карты: ' + IntToStr(SavMapVersion) +
   sLineBreak + 'Дата файла: ' + FormatDateTime('dd.mm.yyyy hh:nn:ss', TFile.GetLastWriteTime(SavFile)) +
   sLineBreak + 'Размер файла: ' + FormatFloat('0.0', TFile.GetSize(SavFile) / 1024) + ' КБ' +
   sLineBreak + sLineBreak + 'Восстановить примитивы из .sav?';
  TDialogService.MessageDialog(MessageText, TMsgDlgType.mtConfirmation,
   [TMsgDlgBtn.mbOK, TMsgDlgBtn.mbCancel], TMsgDlgBtn.mbCancel, 0,
   procedure(const AResult: TModalResult)
   begin
    try
     if AResult = mrOK then begin
      RestoreTwigs(Recovery);
      btnPaintClick(nil);
{$IFDEF DEBUG}
      if TwgForm.Undo <> nil then TUndo(TwgForm.Undo).Trace('map.restored');
{$ENDIF}
      TDialogService.ShowMessage('Примитивы восстановлены из:' + sLineBreak + SavFile);
     end;
    except
     on E: Exception do
      TDialogService.ShowMessage('Ошибка восстановления:' + sLineBreak + E.Message);
    end;
    FreeAndNil(Recovery);
   end);
 except
  Recovery.Free;
  raise;
 end;
end;

procedure TMainFormDendro.DoShow;
begin
 inherited;
 if FReleaseTimer = nil then begin
  GmfReleaseInitialize(AppVersion, TTimeZone.Local.ToUniversalTime(Now));
  FReleaseTimer := TTimer.Create(Self);
  FReleaseTimer.Interval := 30000;
  FReleaseTimer.OnTimer := CheckRelease;
  FReleaseTimer.Enabled := True;
 end;
 CheckRelease(nil);
end;

procedure TMainFormDendro.CheckRelease(Sender: TObject);
begin
 if FReleaseExitPending or DialogOpen then exit;
 if (Screen.ActiveForm <> nil) and (Screen.ActiveForm <> Self) then exit;
 if not GmfReleaseExpired(TTimeZone.Local.ToUniversalTime(Now)) then exit;
 FReleaseExitPending := True;
 FReleaseTimer.Enabled := False;
 TThread.ForceQueue(nil, ShowReleaseExpired);
end;

procedure TMainFormDendro.ShowReleaseExpired;
var Panel: TRectangle;
    Notice: TLabel;
    Buttons: TLayout;
    SaveButton, CloseButton: TButton;
begin
 Focused := nil;
 FReleaseLock := TRectangle.Create(Self);
 FReleaseLock.Stored := False;
 FReleaseLock.Parent := Self;
 FReleaseLock.Align := TAlignLayout.Contents;
 FReleaseLock.Fill.Color := $CC202020;
 FReleaseLock.Stroke.Kind := TBrushKind.None;
 FReleaseLock.HitTest := True;
 Panel := TRectangle.Create(FReleaseLock);
 Panel.Parent := FReleaseLock;
 Panel.Align := TAlignLayout.Center;
 Panel.Width := Min(460, ClientWidth - 16);
 Panel.Height := Min(200, ClientHeight - 16);
 Panel.Fill.Color := TAlphaColors.White;
 Panel.Stroke.Kind := TBrushKind.None;
 Panel.Padding.Rect := TRectF.Create(12, 12, 12, 12);
 Notice := TLabel.Create(Panel);
 Notice.Parent := Panel;
 Notice.Align := TAlignLayout.Client;
 Notice.TextSettings.WordWrap := True;
 Notice.Text := GmfReleaseExpiredMessage;
 Buttons := TLayout.Create(Panel);
 Buttons.Parent := Panel;
 Buttons.Align := TAlignLayout.Bottom;
 Buttons.Height := 42;
 CloseButton := TButton.Create(Buttons);
 CloseButton.Parent := Buttons;
 CloseButton.Align := TAlignLayout.Right;
 CloseButton.Width := 130;
 CloseButton.Text := 'Закрыть';
 CloseButton.OnClick := ReleaseCloseClick;
 SaveButton := TButton.Create(Buttons);
 SaveButton.Parent := Buttons;
 SaveButton.Align := TAlignLayout.Client;
 SaveButton.Margins.Right := 8;
 SaveButton.Text := 'Сохранить и закрыть';
 SaveButton.Visible := TwgForm <> nil;
 SaveButton.OnClick := ReleaseSaveClick;
 FReleaseLock.BringToFront;
end;

procedure TMainFormDendro.ReleaseSaveClick(Sender: TObject);
begin
 SaveMapTo(False, procedure begin Close; end);
end;

procedure TMainFormDendro.ReleaseCloseClick(Sender: TObject);
begin
 Close;
end;

procedure TMainFormDendro.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
 if FReleaseExitPending and not DialogOpen then begin
  Key := 0;
  KeyChar := #0;
  exit;
 end;
 inherited;
end;

// закрытие программы: несохраненная карта - вопрос; закрытие - после ответа
// (диалог на Android не модальный), повторный Close уже без вопроса
function TMainFormDendro.CloseQuery: Boolean;
begin
 Result := inherited CloseQuery;
 if not Result or FCloseConfirmed or not MapModified then exit;
 Result := False;
 ConfirmSaveThen(
  procedure
  begin
   TThread.ForceQueue(nil,
    procedure
    begin
     FCloseConfirmed := True;
     Close;
    end);
  end);
end;

// открытие другой карты: несохраненная текущая - вопрос; открытая карта -
// без изменений
procedure TMainFormDendro.OpenGmfFileSkia(const LocalPath: string; SaveInPlace: Boolean);
var Path: string;
begin
 CheckRelease(nil);
 if FReleaseExitPending or GmfReleaseExpired(TTimeZone.Local.ToUniversalTime(Now)) then exit;
 if not FOpenConfirmed and MapModified then begin
  Path := LocalPath;
  ConfirmSaveThen(
   procedure
   begin
    FOpenConfirmed := True;
    try
     OpenGmfFileSkia(Path, SaveInPlace);
    finally
     FOpenConfirmed := False;
    end;
   end);
  exit;
 end;
 inherited;
end;

// новая карта прочитана (фоновое чтение) - изменений нет
procedure TMainFormDendro.StoreReleaseMapRecord;
var Twig: TTwig;
    Key, Value: AnsiString;
begin
 Key := GmfReleaseMapKey;
 Value := GmfReleaseMapRecord;
 if (Key = '') or (Value = '') or (TwgForm.Twigs.TwigsCount = 0) then exit;
 Twig := TwgForm.Twigs.TAt(0);
 if Twig.Properties = nil then Twig.Properties := TProperties.Create;
 Twig.Properties.AddProperty(Key, Value);
end;

procedure TMainFormDendro.ReadReleaseMapRecord;
var Twig: TTwig;
    Key: AnsiString;
begin
 Key := GmfReleaseMapKey;
 if (Key = '') or (TwgForm.Twigs.TwigsCount = 0) then exit;
 Twig := TwgForm.Twigs.TAt(0);
 if Twig.Properties = nil then exit;
 GmfReleaseReadMapRecord(Twig.Properties.GetStringValueDef(Key, ''), TTimeZone.Local.ToUniversalTime(Now));
 CheckRelease(nil);
end;

procedure TMainFormDendro.MapOpened(const LocalPath: string; NewMap: Boolean);
begin
 inherited;
 if (TwgForm <> nil) and (TwgForm.Undo <> nil) then begin
  TUndo(TwgForm.Undo).OnHistoryChanged := UpdateHistoryButtons;
  UpdateHistoryButtons(TwgForm.Undo);
 end else UpdateHistoryButtons(nil);
{$IFDEF DEBUG}
 if (TwgForm <> nil) and (TwgForm.Undo <> nil) then TUndo(TwgForm.Undo).Trace('map.opened', nil, 'path=' + LocalPath);
{$ENDIF}
 if NewMap then begin
  ReadReleaseMapRecord;
  ResetMapModified;
  if WorkOrderPdfEnabled then StartWorkOrder;
 end;
end;

procedure TMainFormDendro.UpdateHistoryButtons(Sender: TObject);
var UndoSteps, RedoSteps: Integer;
begin
 UndoSteps := 0;
 RedoSteps := 0;
 if Sender is TUndo then begin
  UndoSteps := TUndo(Sender).UndoStepCount;
  RedoSteps := TUndo(Sender).RedoColl.Count;
 end;
 btnUndo.Text := IntToStr(UndoSteps);
 btnRedo.Text := IntToStr(RedoSteps);
end;

procedure TMainFormDendro.btnUndoClick(Sender: TObject);
begin
 ApplyHistoryStep(False);
end;

procedure TMainFormDendro.btnRedoClick(Sender: TObject);
begin
 ApplyHistoryStep(True);
end;

procedure TMainFormDendro.ApplyHistoryStep(IsRedo: Boolean);
var History: TUndo;
    ActionName: String;
    Available: Integer;
procedure Apply;
begin
 if IsRedo then History.Redo else History.Undo;
end;
begin
 if (TwgForm = nil) or (TwgForm.Undo = nil) then exit;
 History := TUndo(TwgForm.Undo);
 if IsRedo then begin
  ActionName := 'Redo';
  Available := History.RedoColl.Count;
  if not TUndo.RedoSupported then begin
   Apply;
   PanelHint.Text := 'Redo пока отключён';
   exit;
  end;
 end else begin
  ActionName := 'Undo';
  Available := History.Count;
 end;
 if History.Locked or History.TransActionStarted then begin
  History.Trace(LowerCase(ActionName) + '.ui.blocked', History.Last, 'history locked or transaction open');
  PanelHint.Text := 'Завершите текущую операцию перед ' + ActionName;
  exit;
 end;
 if Available = 0 then begin
  Apply;
  PanelHint.Text := 'Нет операций для ' + ActionName;
  exit;
 end;
// Снять выделение перед заменой примитивов истории.
 btnEscClick(btnEsc);
 MouseObject := nil;
 try
  Apply;
 finally
  RefreshMapAfterHistory;
 end;
end;

procedure TMainFormDendro.btnFitClick(Sender: TObject);
begin
 FitView;
end;

procedure TMainFormDendro.btnPaintClick(Sender: TObject);
begin
 inherited;
 if FTwgForm <> nil then begin
  ClassReBuildIndex := True;
  FTwgForm.ClassBuildII;
 end;
end;

procedure TMainFormDendro.btnSaveAsClick(Sender: TObject);
begin
 SaveMapTo(True);
end;

procedure TMainFormDendro.btnSaveClick(Sender: TObject);
begin
 SaveMapTo(False);
end;


procedure TMainFormDendro.StartWorkOrder;
begin
 FWorkOrderOpenedAt := Now;
 FWorkOrderInitial := TWorkOrderSnapshot.Capture(TwgForm);
 FWorkOrderSaves := nil;
 if FWorkOrderDescriptions = nil then
  FWorkOrderDescriptions := TDictionary<TGUID, String>.Create
 else FWorkOrderDescriptions.Clear;
 if FWorkOrderAddedPlants = nil then
  FWorkOrderAddedPlants := TDictionary<TGUID, TWorkOrderPoint>.Create
 else FWorkOrderAddedPlants.Clear;
end;

procedure TMainFormDendro.SaveWorkOrder(const MapPath: String);
var
 Current: TWorkOrderSnapshot;
 Saved: TWorkOrderSave;
 ReportPath: String;
begin
 if FWorkOrderOpenedAt = 0 then exit;
 Current := TWorkOrderSnapshot.Capture(TwgForm);
 Saved := TWorkOrderSave.Compare(FWorkOrderInitial, Current,
  FWorkOrderDescriptions, FWorkOrderAddedPlants, Now);
 FWorkOrderSaves := FWorkOrderSaves + [Saved];
 ReportPath := ChangeFileExt(MapPath, '') + '_наряд_' +
  FormatDateTime('yyyymmdd_hhnnss_zzz', FWorkOrderOpenedAt) + '.pdf';
 WriteWorkOrder(ReportPath, ExtractFileName(MapPath), FWorkOrderOpenedAt,
  FWorkOrderInitial.Counts, FWorkOrderSaves);
end;

destructor TMainFormDendro.Destroy;
begin
{$IFDEF DEBUG}
 try
  WriteUndoLog('[UNDO] event=session.end');
 except
 end;
{$ENDIF}
 FWorkOrderAddedPlants.Free;
 FWorkOrderDescriptions.Free;
 inherited;
end;

constructor TMainFormDendro.Create(AOwner: TComponent);
begin
{$IFDEF DEBUG}
 try
  StartUndoLog;
 except
  on E: Exception do WriteIn(['Undo log init failed:', E.Message]);
 end;
{$ENDIF}
 inherited;
{$IF not Defined(DEBUG) and not Defined(ANDROID)}
// pnlHistory.Visible := False;
{$ENDIF}
 if not TUndo.RedoSupported then btnRedo.Hint := 'Повтор отменённого изменения пока отключён';
// Tablet := GReadInteger(AnsiString(Name + '_Tablet'), 1) = 1;
 Tablet := True;
 FGroupTag := -1;
 if cbOnlyAttr <> nil then cbOnlyAttr.OnChange := OnlyAttrChange;
// притягивание: стрелки радиусов поиска и подсказки кнопок
 UpDown1Up.OnClick := UpDown1Click;
 UpDown1Down.OnClick := UpDown1Click;
 UpDown2Up.OnClick := UpDown2Click;
 UpDown2Down.OnClick := UpDown2Click;
 sbP2P.Hint := 'Перенос точки в точку: щелчок по первой точке, по второй, затем щелчок - перенос';
 sSpeedButton40.Hint := 'Притягивание дерева к точке съемки: наведение на дерево, щелчок по линии к точке';
 sSpeedButton39.Hint := 'Притягивание дерева к точке съемки: щелчок по дереву, щелчок по линии к точке';
 sSpeedButton42.Hint := 'Автопритягивание деревьев к точкам съемки: щелчок по помеченному дереву, правая кнопка - меню';
// радиусы из настроек читаются при первом использовании (MainPath на Android
// задается при открытии файла)
 UpdateRadiusHints;
end;

// «только знак»: текущая операция отменяется (TMasterDendro.cbOnlyAttrClick)
procedure TMainFormDendro.OnlyAttrChange(Sender: TObject);
begin
 if MouseObject <> nil then btnEscClick(btnEsc);
end;

// кнопки панели ОЗН; остальные кнопки - обычные операции мыши
function TMainFormDendro.DendroButtonClick(Sender: TObject): Boolean;
begin
 Result := (Sender = sbSetD) or (Sender = sbSetE) or (Sender = sbSetK) or (Sender = sbGD) or
           (Sender = sbSetG) or (Sender = sbGI) or (Sender = sbGC) or (Sender = sbGR) or
           (Sender = sbNum) or (Sender = sbNumUCH) or (Sender = sbNumUchDropDown) or
           (Sender = dnrPerp) or (Sender = dnrZas) or (Sender = sbP2P) or (Sender = sSpeedButton40) or
           (Sender = sSpeedButton39) or (Sender = sSpeedButton42) or (Sender = SpeedButton6) or
           (Sender = sbCancel) or
           (Sender = sbOrderProperties) or (Sender = sbAutoDT) or (Sender = sbAutoZN) or (Sender = sbFLKZN) or
           (Sender = sbAttrZN) or (Sender = sbFindZN) or (Sender = sbExportCSV) or (Sender = sSpeedButton36) or
           (Sender = sbStatDelete) or (Sender = sbStatRestore) or (Sender = sbTrack) or (Sender = sbAutoLawn);
 if not Result then exit;
// операции ЗН и актуализация
 if Sender = sbTrack then DendroTrack(Sender) else
 if Sender = sbAutoLawn then AutoLawn else
 if Sender = sbOrderProperties then OrderProperties else
 if Sender = sbAutoDT then AutoProps else
 if Sender = sbAutoZN then ImportTrees else
 if (Sender = sbFLKZN) or (Sender = sbAttrZN) then begin
  DendroFrame.CheckFLK(Sender = sbAttrZN);
  DendroChanged(nil);
 end else
 if Sender = sbFindZN then ShowButtonMenu(sbFindZN, ['Растений без газонов', 'Дубликатов растений'], [1, 2]) else
 if Sender = sbExportCSV then ShowButtonMenu(sbExportCSV, ['Импорт перечетки', 'Экспорт перечетки', '-', 'Экспорт фотофиксации', 'Экспорт трека', 'Экспорт DXF', 'Экспорт DXF full', 'Импорт DXF'], [11, 12, 0, 13, 14, 15, 16, 17]) else
 if Sender = sSpeedButton36 then ShowButtonMenu(sSpeedButton36, ['Из точечных', 'Из пространственных'], [21, -22]) else
 if (Sender = sbStatDelete) or (Sender = sbStatRestore) then StatDelete(Sender = sbStatRestore) else
 if (Sender = sbSetD) or (Sender = sbSetE) or (Sender = sbSetK) or (Sender = sbNumUCH) then
  DendroSetZnak(Sender, TComponent(Sender).Tag, Ord(Tablet)) else
 if Sender = sbNumUchDropDown then LawnMenuPopup else
 if Sender = sbNum then DendroNum(Sender) else
 if (Sender = dnrPerp) or (Sender = dnrZas) then DendroZas(Sender) else
 if (Sender = sbP2P) or (Sender = sSpeedButton40) or (Sender = sSpeedButton39) or (Sender = sSpeedButton42) then DendroAttraction(Sender) else
 if (Sender = sbSetG) or (Sender = sbGD) or (Sender = sbGI) or (Sender = sbGC) or (Sender = sbGR) then
  DendroGroup(Sender, TComponent(Sender).Tag);
// остальные кнопки ОЗН пока не реализованы
end;

// установка дендро-знака точкой (TMasterDendro.sbSetDClick): Tag - вид
// насаждения (10 - дерево лиственное, 11 - хвойное, 12 - кустарник, 14 - номер
// участка газона)
// знак вида насаждения Tag: 10 - дерево лиственное, 11 - хвойное, 12 - кустарник,
// 14 - номер участка газона, 0 - группа кустарников, 1 - группа деревьев,
// 2 - живая изгородь, 3 - цветник, 4 - растения Красной книги
function TMainFormDendro.SelectDendroZnak(Tag: Integer): Boolean;
var Z: Integer;
begin
 Result := False;
 case Tag of
  10: Z := 40;
  11: Z := 34;
  12: Z := 97;
  14: Z := 201;
  0: Z := 98;
  1: Z := 99;
  2: Z := 95;
  3: Z := 28;
  4: Z := 103;
 else
  exit;
 end;
 if (Selector = nil) or (TwgForm = nil) or (InstPoints = nil) then exit;
// знак на вкладке панели точечных знаков (слой знака - активный, знак новых
// точек); панель не открывается - фрейм заполнен и при скрытой панели
 Result := InstPoints.SelectZnakByNum(DendroTabName, Z);
 if not Result then
  FMX.Dialogs.ShowMessage('Не найден знак ' + IntToStr(Z) + ' на вкладке «' + DendroTabName + '» панели точечных знаков');
end;

// форма диалога атрибутов: без режима TABLET - TVarSetDlg; газон - TVarSetDlg2,
// цветник - TVarSetDlg3, остальные - TVarSetDlg1
procedure TMainFormDendro.SetDendroDialogClass(Tag: Integer);
begin
 if not Tablet then GlobalVarSetDlgClass := TVarSetDlg else
 if Tag = 14 then GlobalVarSetDlgClass := TVarSetDlg2 else
 if Tag = 3 then GlobalVarSetDlgClass := TVarSetDlg3 else
                 GlobalVarSetDlgClass := TVarSetDlg1;
end;

procedure TMainFormDendro.ToolButtonClick(Sender: TObject);
begin
  inherited;

end;

// изменение атрибутов знака (TMasterDendro.sbNumClick -> TFlyZnkData.rsSetZnakClick
// с rsResetZnak2, VarSetForm1 = 1): знак под курсором, щелчок - диалог атрибутов
// по виду насаждения (TVarSetDlg1/2/3)
procedure TMainFormDendro.DendroNum(Sender: TObject);
{$IFDEF MOUSE32}
var I: Integer;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if (Selector = nil) or (TwgForm = nil) then exit;
// кнопки инструментов рисования отжимаются
 for I := 0 to ComponentCount - 1 do
  if (Components[I] is TSpeedButton) and (TSpeedButton(Components[I]).GroupName = 'PaintTools') then TSpeedButton(Components[I]).IsPressed := False;
 Selector.LOperation := Lo_TextZnak;
 MouseObject := TDataZnkSet.Create(TwgForm, nil);
 TDataZnkSet(MouseObject).VarSetForm1 := 1;
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 UpdateEscButton(1);
{$ENDIF}
end;

// установка точки методом перпендикуляров и обратной засечки
// (TSkinFormDendro.dnrPerpClick/dnrZasClick -> TMasterDendro.dnrPerpClick/
// dnrZasClick): TZas32, операция Lo_Perpend или Lo_InvZas, третий щелчок
// засечки ставит точку (QuickInvZas); активный слой - «Точки пользователя»,
// знак новых точек - знак слоя
procedure TMainFormDendro.DendroZas(Sender: TObject);
{$IFDEF MOUSE32}
var I: Integer;
    Layer: TResource;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if (Selector = nil) or (TwgForm = nil) then exit;
 Layer := TwgForm.LayerTable.LayerName['Точки пользователя'];
 if Layer = nil then begin FMX.Dialogs.ShowMessage('Не найден слой «Точки пользователя»'); exit; end;
// кнопки инструментов рисования отжимаются
 for I := 0 to ComponentCount - 1 do
  if (Components[I] is TSpeedButton) and (TSpeedButton(Components[I]).GroupName = 'PaintTools') then TSpeedButton(Components[I]).IsPressed := False;
 if Sender = dnrPerp then Selector.LOperation := Lo_Perpend else Selector.LOperation := Lo_InvZas;
 MouseObject := TZas32.Create(TwgForm, nil);
 TZas32(MouseObject).QuickInvZas := True;
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 if LayerFrame <> nil then LayerFrame.ActiveLayer := Layer else TwgForm.LayerTable.ActiveLayer := Layer;
 if PropEditorForm <> nil then PropEditorForm.SetDefaultProperty('Знак', IntToStr(Layer.ZnkInd.SPInd));
 UpdateEscButton(1);
{$ENDIF}
end;

// притягивание: обработчик TMouseTopo с операцией = Tag кнопки (101..104);
// автопритягивание - пометки деревьев сразу, меню по правой кнопке
procedure TMainFormDendro.DendroAttraction(Sender: TObject);
begin
{$IFDEF MOUSE32}
 InstPointsTool(Sender, TComponent(Sender).Tag);
 if MouseObject is TMouseTopo then TMouseTopo(MouseObject).OnAttractionMenu := AttractionMenuPopup;
 UpdateRadiusHints;
 InvalidateOverlayLive;
 RepaintLive;
{$ENDIF}
end;

// меню автопритягивания (PopUpAttraction): исправить красные, голубые, все
// меню вызывается из обработчика правой кнопки мыши: точка - положение
// курсора на экране в момент щелчка (MousePos - последнее движение над картой,
// не точка щелчка); меню показывается после выхода из обработчика мыши
// (очередью) и каждый раз создается заново - повторный Popup того же меню из
// обработчика мыши открывался в точке 0,0 окна
procedure TMainFormDendro.AttractionMenuPopup(Sender: TObject);
var P: TPointF;
begin
 P := Screen.MousePos;
 TThread.ForceQueue(nil,
  procedure
  begin
  // Popup может крутить свой цикл сообщений: очередь сработает внутри него
   if FAttractionPopup then exit;
   FAttractionPopup := True;
   try
    BuildAttractionMenu;
    FAttractionMenu.Popup(P.X, P.Y);
   finally
    FAttractionPopup := False;
   end;
  end);
end;

procedure TMainFormDendro.BuildAttractionMenu;
procedure AddItem(const AText: String; ATag: Integer);
var MI: TMenuItem;
begin
 MI := TMenuItem.Create(FAttractionMenu);
 MI.Text := AText;
 MI.Tag := ATag;
 if ATag > 0 then MI.OnClick := AttractionMenuClick;
 FAttractionMenu.AddObject(MI);
end;
begin
 FreeAndNil(FAttractionMenu);
 FAttractionMenu := TPopupMenu.Create(Self);
 FAttractionMenu.Parent := Self;
 AddItem('Исправить красные', 1);
 AddItem('Исправить голубые', 2);
 AddItem('-', 0);
 AddItem('Исправить все', 3);
end;

procedure TMainFormDendro.AttractionMenuClick(Sender: TObject);
begin
{$IFDEF MOUSE32}
 if MouseObject is TMouseTopo then TMouseTopo(MouseObject).FixMarks(TComponent(Sender).Tag);
 InvalidateOverlayLive;
 RepaintLive;
{$ENDIF}
end;

procedure TMainFormDendro.UpdateRadiusHints;
var S: String;
begin
{$IFDEF MOUSE32}
 S := 'Радиус поиска для ручных методов = ' + FloatToStrF(AttractionRadius, ffFixed, 15, 2);
 UpDown1Up.Hint := S;
 UpDown1Down.Hint := S;
 S := 'Радиус поиска для автопритягивания = ' + FloatToStrF(AutoRadius, ffFixed, 15, 1);
 UpDown2Up.Hint := S;
 UpDown2Down.Hint := S;
{$ENDIF}
end;

// радиус ручных методов +-0.25 (Tag стрелки 1/-1); выбранное дерево - заново
procedure TMainFormDendro.UpDown1Click(Sender: TObject);
begin
{$IFDEF MOUSE32}
 LoadAttractionRadius;
 AttractionRadius := AttractionRadius + 0.25 * TComponent(Sender).Tag;
 if AttractionRadius < 0.25 then AttractionRadius := 0.25;
 SaveAttractionRadius;
 UpdateRadiusHints;
 if PanelHint <> nil then PanelHint.Text := TControl(Sender).Hint;
 if (MouseObject is TMouseTopo) and (TMouseTopo(MouseObject).LOperation in [mp_Point2Point2, mp_Point2Point3]) then begin
  TMouseTopo(MouseObject).RefreshAttraction;
  InvalidateOverlayLive;
  RepaintLive;
 end;
{$ENDIF}
end;

// радиус автопритягивания +-0.1; автопритягивание запускается заново
procedure TMainFormDendro.UpDown2Click(Sender: TObject);
begin
{$IFDEF MOUSE32}
 LoadAttractionRadius;
 AutoRadius := AutoRadius + 0.1 * TComponent(Sender).Tag;
 if AutoRadius < 0.1 then AutoRadius := 0.1;
 SaveAttractionRadius;
 UpdateRadiusHints;
 if PanelHint <> nil then PanelHint.Text := TControl(Sender).Hint;
 DendroAttraction(sSpeedButton42);
{$ENDIF}
end;

procedure TMainFormDendro.DendroSetZnak(Sender: TObject; Tag: Integer; Mode: Byte);
begin
 if not SelectDendroZnak(Tag) then exit;
 SetDendroDialogClass(Tag);
// установка знака точкой (TMouseTopo, mp_SetP)
{$IFDEF MOUSE32}
 InstPointsTool(Sender, mp_SetP);
 if MouseObject is TMouseTopo then TMouseTopo(MouseObject).VarSetForm1 := Mode;
{$ENDIF}
end;

// меню номера участка газона (pmLawn): «Ввод» и, в режиме TABLET, коды
// «тип + состояние» - номер = код, десятки - тип, единицы - состояние
procedure TMainFormDendro.LawnMenuPopup;
const LawnStates: array[1..3] of String = ('Хорошее', 'Удовлетворительное', 'Неудовлетворительное');
var T, St, I: Integer;
    Items: TArray<String>;
    Tags: TArray<Integer>;
begin
 Items := ['Ввод'];
 Tags := [LawnInputTag];
 if Tablet then begin
  SetLength(Items, 1 + Length(LawnTypes) * Length(LawnStates));
  SetLength(Tags, Length(Items));
  I := 1;
  for T := Low(LawnTypes) to High(LawnTypes) do
   for St := Low(LawnStates) to High(LawnStates) do begin
    Tags[I] := T * 10 + St;
    Items[I] := Format('%d. %s + %s', [Tags[I], LawnTypes[T], LawnStates[St]]);
    Inc(I);
   end;
 end;
 if Tablet then ShowButtonMenu(sbNumUchDropDown, Items, Tags, LawnMenuClick, 380)
 else ShowButtonMenu(sbNumUchDropDown, Items, Tags, LawnMenuClick);
end;

procedure TMainFormDendro.LawnMenuClick(Sender: TObject);
var Code: Integer;
begin
 Code := TComponent(Sender).Tag;
 if Code = LawnInputTag then DendroSetZnak(sbNumUCH, 14, Ord(Tablet)) else
                  DendroSetZnak(sbNumUCH, 14, Code);
end;


procedure TMainFormDendro.AutoLawn;
const LawnSign = 201;
var I, MaxNum, Skipped: Integer;
    B: Byte;
    Map: TForm2;
    LawnGroup, Layer: TResource;
    Lot: TLot;
    Mark: TPointDot;
    Marks: TList<TPointDot>;
    Lawns: TList<TLot>;
    Occupied: TDictionary<TLot, TArray<TPointDot>>;
    Matches: TArray<TPointDot>;
    FreeLots: TArray<TLot>;
 //
 function LawnNumber(Point: TPointDot): Integer;
 begin
  if (Point.TextManager <> nil) and TryStrToInt(Trim(String(Point.TextManager.AttrValue('№УУ'))), Result) and (Result > 0) then exit;
  if not TryStrToInt(Trim(String(Point.GetProperty('*№Участка'))), Result) or (Result < 0) then Result := 0;
 end;
//
begin
 Map := TwgForm;
 if (Map = nil) or (Selector = nil) or (Map.LayerTable = nil) or (Map.MkLib = nil) or (Map.MkLib.PSLib = nil) then exit;
 LawnGroup := Map.LayerTable.LayerName['Газоны=lawn'];
 if LawnGroup = nil then LawnGroup := Map.LayerTable.SearchLayer(1800);
 if LawnGroup = nil then begin
  FMX.Dialogs.ShowMessage('Не найдена группа слоёв «Газоны=lawn»');
  exit;
 end;
 MaxNum := 0;
 Marks := TList<TPointDot>.Create;
 Lawns := TList<TLot>.Create;
 Occupied := TDictionary<TLot, TArray<TPointDot>>.Create;
 try
  for I := 0 to Map.Twigs.AnyCount - 1 do begin
   Mark := Map.Twigs.AAt(I, B);
   if (B = TWG_Point) and (Mark <> nil) and (Mark.GetZnak = LawnSign) and (Mark.GetProperty('#Статус') <> 'Удаление') then Marks.Add(Mark);
  end;
  for I := 0 to Map.Twigs.LotsCount - 1 do begin
   Lot := Map.Twigs.LAt(I);
   if (Lot.TypeLot <> 2) or (Lot.ClassHandle = nil) or (Lot.Coord.Count = 0) then continue;
   Layer := Lot.ClassHandle;
   while (Layer <> nil) and (Layer <> LawnGroup) do Layer := Layer.Parent;
   if Layer = nil then continue;
   Lawns.Add(Lot);
   if Marks.Count = 0 then continue;
   Matches := nil;
   try
    Lot.InsClipDotsParall(Map.Twigs);
    if Lot.Points.Count < 3 then continue;
    for Mark in Marks do begin
     if (Mark.XDot < Lot.XMin) or (Mark.XDot > Lot.XMax) or (Mark.YDot < Lot.YMin) or (Mark.YDot > Lot.YMax) then continue;
     if Point_Inside_Polygon(Mark.XDot, Mark.YDot, Lot.Points) > 0 then begin
      Matches := Matches + [Mark];
      MaxNum := Max(MaxNum, LawnNumber(Mark));
     end;
    end;
   finally
    FreeAndNil(Lot.Points);
   end;
   if Length(Matches) > 0 then Occupied.Add(Lot, Matches);
  end;
  Skipped := Occupied.Count;
  for I := Lawns.Count - 1 downto 0 do
   if Occupied.ContainsKey(Lawns[I]) then Lawns.Delete(I);
  FreeLots := Lawns.ToArray;
 finally
  Occupied.Free;
  Lawns.Free;
  Marks.Free;
 end;
 if Skipped = 0 then begin
  PlaceLawnNumbers(FreeLots, 0, 0);
  exit;
 end;
 TDialogService.MessageDialog('Найдены номера газонов в контурах. Максимальный номер = ' + IntToStr(MaxNum) + '. Выполнить расстановку?', TMsgDlgType.mtConfirmation, [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo], TMsgDlgBtn.mbNo, 0,
  procedure(const AResult: TModalResult)
  begin
   if (AResult = mrYes) and (TwgForm = Map) then PlaceLawnNumbers(FreeLots, Int64(MaxNum) + 1, Skipped);
  end);
end;

procedure TMainFormDendro.PlaceLawnNumbers(const Lots: TArray<TLot>; FirstNumber: Int64; Skipped: Integer);
const LawnSign = 201;
      LawnState = 2;
var SignIndex, TypeIndex, Added: Integer;
    Lot: TLot;
    Center: TDot;
    PD: TPointDot;
    Sign: TPoint_Sign;
    UndoItem: TPrimUndo;
    Number: AnsiString;
 //
 function FindLawnType(const Value: AnsiString): Integer;
 var N, P: Integer;
     Name: String;
 begin
  Name := Trim(String(Value));
  P := Pos('[', Name);
  if P > 0 then Name := Trim(Copy(Name, 1, P - 1));
  for N := Low(LawnTypes) to High(LawnTypes) do
   if SameText(Name, LawnTypes[N]) then exit(N);
  if MatchText(Name, ['Луговой', 'Луговые', 'Луговые, разнотравные', 'meadow_grass']) then exit(2);
  if SameText(Name, 'Обыкновенные') then exit(1);
  if SameText(Name, 'Партерные') then exit(3);
  if SameText(Name, 'Газоны на откосах') then exit(4);
  Result := 0;
 end;
 //
begin
 SignIndex := SearchThis(TwgForm.MkLib.PSLib, LawnSign);
 if SignIndex = -1 then begin
  FMX.Dialogs.ShowMessage('Не найден условный знак 201');
  exit;
 end;
 Sign := TwgForm.MkLib.PSLib[SignIndex];
 Center := TDot.Create(0, 0, 0);
 UndoItem := nil;
 Added := 0;
 try
  for Lot in Lots do begin
   try
    Lot.InsClipDotsParall(TwgForm.Twigs);
    if (Lot.Points.Count < 3) or not Lot.GetPointIn(Center, TwgForm.Twigs) then begin
     Inc(Skipped);
     continue;
    end;
   finally
    FreeAndNil(Lot.Points);
   end;
   TypeIndex := FindLawnType(Lot.GetProperty('*Тип газона'));
   if TypeIndex = 0 then TypeIndex := FindLawnType(Lot.ClassHandle.RecString);
   if TypeIndex = 0 then TypeIndex := High(LawnTypes);
   if FirstNumber > 0 then Number := AnsiString(IntToStr(FirstNumber + Added))
   else Number := AnsiString(IntToStr(TypeIndex * 10 + LawnState));
   PD := TPointDot.CreateTaheo(Lot.ClassHandle, -1, '', Center.XDot, Center.YDot, ZNull);
   try
    PD.Selector := Selector;
    PD.SetProperty('Знак', '201');
    PD.SetProperty('*Тип (ОГХ)', 'Газоны_МГГТ');
    PD.SetProperty('*Тип газона', AnsiString(LawnTypes[TypeIndex]));
    PD.SetProperty('*Состояние газона', 'Удовлетворительное');
    PD.SetProperty('*№Участка', Number);
    PD.CreateTextManager(Sign);
    if (PD.TextManager = nil) or not PD.TextManager.SetAttrValue('№УУ', Number) then begin
     FMX.Dialogs.ShowMessage('У знака 201 отсутствует атрибут «№УУ»');
     exit;
    end;
    BuildPoint1(Selector, TwgForm.LayerTable, TwgForm.Twigs, PD);
    if not UpdateMessage.AddPrim(PD) then begin
     Inc(Skipped);
     continue;
    end;
    if UndoItem = nil then begin
     UndoItem := TPrimUndo.Create(TwgForm, LU_AddPrim, 'Номера газонов');
     TUndo(TwgForm.Undo).AddUndoItem(UndoItem);
    end;
    UndoItem.AddModifiedPrim(PD);
    TwgForm.Twigs.Insert(TWG_Point, PD);
    PD := nil;
    Inc(Added);
   finally
    PD.Free;
   end;
  end;
 finally
  Center.Free;
  if Added > 0 then begin
   Selector.UpdateImage(usmAdd);
   DendroChanged(nil);
  end;
 end;
 FMX.Dialogs.ShowMessage(Format('Знаков газонов добавлено: %d. Пропущено: %d.', [Added, Skipped]));
end;

// группа (TMasterDendro.sbSetDClick, Tag 0..4): знак группы; с cbOnlyAttr -
// сразу установка знака, иначе - рисование контура (группа кустарников -
// полигон, остальные - линия), знак - по завершении контура (DendroCreateLine)
procedure TMainFormDendro.DendroGroup(Sender: TObject; Tag: Integer);
var I: Integer;
begin
 if not SelectDendroZnak(Tag) then exit;
 SetDendroDialogClass(Tag);
 if cbOnlyAttr.IsChecked then begin
  DendroSetZnak(Sender, Tag, Ord(Tablet));
  exit;
 end;
{$IFDEF MOUSE32}
 FGroupTag := Tag;
// кнопки инструментов рисования отжимаются
 for I := 0 to ComponentCount - 1 do
  if (Components[I] is TSpeedButton) and (TSpeedButton(Components[I]).GroupName = 'PaintTools') then TSpeedButton(Components[I]).IsPressed := False;
 if Sender = sbGC then Selector.LOperation := sysDrawPoly else Selector.LOperation := sysDrawLine;
 MouseObject := TMousePainter.Create(TwgForm, nil);
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 TMousePainter(MouseObject).OnCreateLine2 := DendroCreateLine;
 UpdateEscButton(1);
{$ENDIF}
end;

// контур группы нарисован (TMasterDendro.CreateLine): установка знака группы
// с атрибутом NAME, точка - в начало контура (LastPrim). Обработчик мыши
// заменяется после выхода из обработчика рисования (он вызывает это событие)
procedure TMainFormDendro.DendroCreateLine(Sender: TObject);
{$IFDEF MOUSE32}
var LastPrim: Pointer;
    Lot: TObject;
    Tag: Integer;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if not (MouseObject is TMousePainter) then exit;
 LastPrim := TMousePainter(MouseObject).LastPrim;
 Lot := Sender;
 Tag := FGroupTag;
 TThread.ForceQueue(nil,
  procedure
  var T: TMouseTopo;
  begin
  // новый контур - в сцену
   if (Lot is TObject) and (Selector <> nil) then Selector.UpdateImage(usmAdd, Lot);
   InstPointsTool(sbSetG, mp_SetP);
   if not (MouseObject is TMouseTopo) then exit;
   T := TMouseTopo(MouseObject);
   T.VarSetForm1 := Ord(Tablet);
   T.LastPrim := LastPrim;
   case Tag of
    0: T.DendroValue := 'ГК';
    1: T.DendroValue := 'ГД';
    2: T.DendroValue := 'ЖИ';
    3: T.DendroValue := 'ЦВ';
   end;
   if Tag in [0..3] then T.DendroAttr := 'NAME';
   T.DendroUpdate := True;
  end);
{$ENDIF}
end;

// трек (sbTrack): рисование как у полилинии (sysDrawLine). Повторное нажатие -
// выход из операции. Слой - Корректура_фотофиксация (его читает экспорт трека),
// без такого слоя - активный
procedure TMainFormDendro.DendroTrack(Sender: TObject);
{$IFDEF MOUSE32}
var Layer: TResource;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if (Selector = nil) or (TwgForm = nil) then begin
  sbTrack.IsPressed := False;
  exit;
 end;
 if (FTrackMouse <> nil) and (TObject(MouseObject) = FTrackMouse) then begin
  FTrackMouse := nil;
  sbTrack.IsPressed := False;
  MouseObject := nil;
  exit;
 end;
 if (SearchLine(TwgForm.MkLib.LSLib, 2002) = -1) or (SearchThis(TwgForm.MkLib.PSLib, 2003) = -1) or (SearchThis(TwgForm.MkLib.PSLib, 2004) = -1) then begin
  sbTrack.IsPressed := False;
  FMX.Dialogs.ShowMessage('В библиотеке карты нет знаков трека: линейного 2002 или точечных 2003, 2004');
  exit;
 end;
 sbTrack.IsPressed := True;
 Selector.LOperation := sysDrawLine;
 MouseObject := TMousePainter.Create(TwgForm, nil);
 FTrackMouse := MouseObject;
 MouseObject.OnAddPrim := UpdateMessage.AddPrim;
 MouseObject.OnModifiedPrim := UpdateMessage.ModifiedPrim;
 if LayerFrame <> nil then UpdateMessage.OnSetLayer := LayerFrame.ActivateLayer;
 MouseObject.OnSetActiveLayer := UpdateMessage.SetActiveLayer;
 MouseObject.OnDeletePrim := UpdateMessage.DeletePrim;
 TMousePainter(MouseObject).OnCreateLine2 := DendroCreateTrack;
 Layer := TwgForm.LayerTable.LayerName['Корректура_фотофиксация'];
 if Layer <> nil then
  if LayerFrame <> nil then LayerFrame.ActiveLayer := Layer else TwgForm.LayerTable.ActiveLayer := Layer;
 UpdateEscButton(1);
 if PanelHint <> nil then PanelHint.Text := MouseObject.Hint;
{$ENDIF}
end;

// знак начала или конца трека в точке D - в слой линии, имя точки - в атрибут
// Attr знака; False - имя задано, но у знака нет такого атрибута
function TMainFormDendro.DendroAddTrackMark(F: TObject; Lot: TObject; D: TObject; Znak: Integer; const Attr, Value: String): Boolean;
var Form: TForm2;
    PD: TPointDot;
    I: Integer;
begin
 Result := True;
 Form := TForm2(F);
 PD := TPointDot.CreateTaheo(TLot(Lot).ClassHandle, -1, '', TDot(D).XDot, TDot(D).YDot, ZNull);
 PD.Selector := Selector;
 if not UpdateMessage.AddPrim(PD) then begin
  PD.Free;
  exit;
 end;
 if PropEditorForm <> nil then PropEditorForm.ApplyDefaults(PD);
 PD.SetProperty('Знак', AnsiString(IntToStr(Znak)));
 BuildPoint1(Selector, Form.LayerTable, Form.Twigs, PD);
 I := SearchThis(Form.MkLib.PSLib, Znak);
 if (I <> -1) and Lib.TPoint_Sign(Form.MkLib.PSLib[I]).UseFont then PD.CreateTextManager;
 if Value <> '' then Result := (PD.TextManager <> nil) and PD.TextManager.SetAttrValue(AnsiString(Attr), AnsiString(Value));
 if PD.TextManager <> nil then BuildPoint1(Selector, Form.LayerTable, Form.Twigs, PD);
 TUndo(Form.Undo).AddUndoItem(TPrimUndo.Create(Form, LU_AddPrim, 'UndoAddNewPoint...Track'));
 Form.Twigs.Insert(TWG_Point, PD);
 TPrimUndo(TUndo(Form.Undo).Last).AddModifiedPrim(PD);
 Selector.UpdateImage(usmAdd, PD);
end;

// трек нарисован: линия получает знак 2002, запрашиваются имена точек, в концы
// линии ставятся знаки 2003 (атрибут Трек_начало) и 2004 (Трек_конец); отказ от
// ввода - знаки без имен. Выполняется после выхода из обработчика рисования (он
// вызывает это событие); обработчик остается - можно рисовать следующий трек
procedure TMainFormDendro.DendroCreateTrack(Sender: TObject);
{$IFDEF MOUSE32}
var Lot: TLot;
    F: TForm2;
{$ENDIF}
begin
{$IFDEF MOUSE32}
 if not (Sender is TLot) or (TwgForm = nil) then exit;
 Lot := TLot(Sender);
 Lot.ClassHandle := TwgForm.LayerTable.AddExistSysLayer('Корректура_фотофиксация');
 Lot.ClassCode := Lot.ClassHandle.ID;
 F := TwgForm;
 Lot.SetProperty('Тип линии', '2002');
 Selector.UpdateImage(usmAdd, Lot);
 TThread.ForceQueue(nil,
  procedure
  begin
   TDialogService.InputQuery('Трек', ['Имя начальной точки', 'Имя конечной точки'], ['', ''],
    procedure(const AResult: TModalResult; const AValues: array of string)
    var Undo: TUndo;
        Tw: TTwig;
        NameBeg, NameEnd: String;
        AllSet: Boolean;
    begin
     if TwgForm <> F then exit;
     NameBeg := '';
     NameEnd := '';
     if AResult = mrOk then begin
      NameBeg := Trim(AValues[0]);
      NameEnd := Trim(AValues[0]);
     end;
     AllSet := True;
     Undo := TUndo(F.Undo);
     Undo.StartTransAction;
     try
      Tw := Lot.GetTwig(F.Twigs, 0);
      AllSet := DendroAddTrackMark(F, Lot, Tw.Coord[0], 2003, 'Трек_начало', NameBeg);
      Tw := Lot.GetTwig(F.Twigs, Lot.Coord.Count - 1);
      AllSet := DendroAddTrackMark(F, Lot, Tw.Coord[Tw.Coord.Count - 1], 2004, 'Трек_конец', NameEnd) and AllSet;
      Undo.Commit;
     except
      on E: Exception do begin
       WriteIn(['DendroCreateTrack ', E.Message]);
       Undo.RollBack;
      end;
     end;
     F.ClassBuildII;
     F.Modified := True;
     Selector.UpdateImage(usmAdd, Lot);
     if not AllSet then TDialogService.ShowMessage('У знаков трека 2003, 2004 нет атрибута Трек_начало или Трек_конец: имена не записаны');
    end);
  end);
{$ENDIF}
end;

{ операции ЗН и актуализация }

function TMainFormDendro.DendroFrame: TFrameDendro;
begin
 if FFrameDendro = nil then FFrameDendro := TFrameDendro.Create(Self);
 FFrameDendro.TwgForm := TwgForm;
 Result := FFrameDendro;
end;

function TMainFormDendro.JSONFrame: TFrameJSON;
begin
 if FFrameJSON = nil then begin
  FFrameJSON := TFrameJSON.Create(Self);
  FFrameJSON.OnChanged := DendroChanged;
 end;
 Result := FFrameJSON;
end;

function TMainFormDendro.SelectedObjects: TSelectedObjects;
begin
 Result := nil;
{$IFDEF MOUSE32}
 if MouseObject is TEditMap then Result := TEditMap(MouseObject).Objects;
{$ENDIF}
end;

procedure TMainFormDendro.DendroChanged(Sender: TObject);
begin
 if TwgForm = nil then exit;
 TwgForm.Modified := True;
 SceneDirty := True;
 InvalidateOverlayAll;
 if SkPainter <> nil then SkPainter.Redraw;
end;

// выпадающее меню под кнопкой (pmFind, pmCSV, pmAttr старой программы); Tag
// пункта < 0 - пункт недоступен (не перенесен), 0 - разделитель. Меню каждый
// раз создается заново
procedure TMainFormDendro.ShowButtonMenu(Btn: TControl; const Items: array of String; const Tags: array of Integer; Action: TNotifyEvent; MinWidth: Single);
var I: Integer;
    MI: TMenuItem;
    P: TPointF;
begin
 if not Assigned(Action) then Action := ButtonMenuClick;
{$IFDEF ANDROID}
 ShowButtonMenuPanel(Btn, Items, Tags, Action, MinWidth);
 exit;
{$ENDIF}
 FreeAndNil(FButtonMenu);
 FButtonMenu := TPopupMenu.Create(Self);
 FButtonMenu.Parent := Self;
 for I := 0 to High(Items) do begin
  MI := TMenuItem.Create(FButtonMenu);
  MI.Text := Items[I];
  MI.Tag := Tags[I];
  MI.Enabled := Tags[I] >= 0;
  if Tags[I] > 0 then MI.OnClick := Action;
  FButtonMenu.AddObject(MI);
 end;
 P := Btn.LocalToScreen(PointF(0, Btn.Height));
 FButtonMenu.Popup(P.X, P.Y);
end;

// TPopupMenu на Android - отдельное окно, его позиция по экранным координатам
// смещается (как у TPopup списка слоев), и меню оказывалось не под кнопкой.
// Панель - в самой форме, поверх прозрачной подложки на всю форму; пункт - как
// TMenuItem (Tag < 0 - недоступен, 0 - разделитель)
procedure TMainFormDendro.ShowButtonMenuPanel(Btn: TControl; const Items: array of String; const Tags: array of Integer; Action: TNotifyEvent; MinWidth: Single);
const RowH = 36;
      SepH = 7;
var I: Integer;
    Panel: TRectangle;
    LB: TListBox;
    It: TListBoxItem;
    P: TPointF;
    W, H, Above, Below: Single;
begin
 CloseButtonMenuPanel;
 FMenuAction := Action;
 FMenuShade := TRectangle.Create(Self);
 FMenuShade.Stored := False;
 FMenuShade.Parent := Self;
 FMenuShade.Align := TAlignLayout.Contents;
 FMenuShade.Fill.Kind := TBrushKind.None;
 FMenuShade.Stroke.Kind := TBrushKind.None;
 FMenuShade.HitTest := True;
 FMenuShade.OnClick := MenuShadeClick;
 Panel := TRectangle.Create(FMenuShade);
 Panel.Parent := FMenuShade;
 Panel.Fill.Color := TAlphaColors.White;
 Panel.Stroke.Color := TAlphaColors.Gray;
 Panel.Padding.Rect := TRectF.Create(1, 1, 1, 1);
 LB := TListBox.Create(Panel);
 LB.Parent := Panel;
 LB.Align := TAlignLayout.Client;
 LB.OnItemClick := MenuPanelItemClick;
 for I := 0 to High(Items) do begin
  It := TListBoxItem.Create(LB);
  It.Parent := LB;
  It.Tag := Tags[I];
  if Tags[I] = 0 then begin
   It.Height := SepH;
   It.Enabled := False;
  end else begin
   It.Text := Items[I];
   It.Height := RowH;
   It.Enabled := Tags[I] > 0;
  end;
 end;
{$IFDEF ANDROID}
 if (Btn = sbNumUchDropDown) or (Btn = sSpeedButton36) or (Btn = sbExportCSV) then UISetRule(LB, 'ui:android:font-3');
{$ENDIF}
 H := Panel.Padding.Top + Panel.Padding.Bottom;
 for I := 0 to LB.Count - 1 do begin
  It := LB.ListItems[I];
  It.ApplyStyleLookup;
  if It.Tag = 0 then It.Height := SepH;
  H := H + It.Height;
 end;
 W := Min(ClientWidth, Max(Btn.Width, MinWidth));
 P := Btn.LocalToAbsolute(PointF(0, Btn.Height));
 P.X := EnsureRange(P.X, 0, ClientWidth - W);
 Above := EnsureRange(Btn.LocalToAbsolute(PointF(0, 0)).Y, 0, ClientHeight);
 Below := Max(0, ClientHeight - P.Y);
 if (Below < H) and (Above > Below) then begin
  LB.ShowScrollBars := H > Above;
  H := Min(H, Above);
  P.Y := Above - H;
 end else begin
  LB.ShowScrollBars := H > Below;
  H := Min(H, Below);
 end;
 Panel.SetBounds(P.X, P.Y, W, H);
 FMenuShade.BringToFront;
end;

// закрытие - после обработчика нажатия: подложка и пункт еще в событии
procedure TMainFormDendro.CloseButtonMenuPanel;
begin
 FreeAndNil(FMenuShade);
 FMenuAction := nil;
end;

procedure TMainFormDendro.MenuShadeClick(Sender: TObject);
begin
 TThread.ForceQueue(nil, procedure begin CloseButtonMenuPanel; end);
end;

procedure TMainFormDendro.MenuPanelItemClick(const Sender: TCustomListBox; const Item: TListBoxItem);
begin
 if (Item = nil) or (Item.Tag <= 0) then exit;
 TThread.ForceQueue(nil, procedure begin CloseButtonMenuPanel; end);
 if Assigned(FMenuAction) then FMenuAction(Item);
end;

procedure TMainFormDendro.ButtonMenuClick(Sender: TObject);
begin
 if TwgForm = nil then exit;
 case TComponent(Sender).Tag of
 // поиск
  1: begin
    DendroFrame.FindWithoutLawn;
    DendroChanged(nil);
   end;
  2: begin
   // обработчик мыши держит ссылки на точки карты (притягивание: Pnts, Marks,
   // выделение) - текущая операция отменяется до удаления точек
    if MouseObject <> nil then btnEscClick(btnEsc);
   // удаляемые точки не должны оставаться в выделении
    if SelectedObjects <> nil then SelectedObjects.DeleteAll;
    TwgForm.ClearSelection;
    if DendroFrame.DeleteDuplicates > 0 then DendroChanged(nil);
   end;
 // CSV: импорт - текущая операция отменяется; экспорт - выбранные ЗН
  11: begin
    if MouseObject <> nil then btnEscClick(btnEsc);
    JSONFrame.ExecuteImportExport(nil, TwgForm, True);
   end;
  12: JSONFrame.ExecuteImportExport(SelectedObjects, TwgForm, False);
  13: ExportFoto;
  14: ExportTrack;
  15: ExportDXF(True);
  16: ExportDXF(False);
  17: ImportDXF;
 // атрибуты газонов из точечных: нумерация - по новой технологии или старой
  21: TDialogService.MessageDialog('Принять по новой технологии нумерации?', TMsgDlgType.mtConfirmation,
       [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo], TMsgDlgBtn.mbYes, 0,
       procedure(const AResult: TModalResult)
       begin
        PointZNLawn(AResult = mrNo);
       end);
 end;
end;

type
 TPropByIndex = class(TComparer<TProperty>)
  function Compare(const Left, Right: TProperty): Integer; override;
 end;

function TPropByIndex.Compare(const Left, Right: TProperty): Integer;
begin
 Result := Left.Index - Right.Index;
end;

// сортировка атрибутов ЗН по справочнику (sbOrderPropertiesClick): свойства из
// секции Names.txt вида '*Тип (ОГХ)' - в начало списка в порядке секции
procedure TMainFormDendro.OrderProperties;
var I, J, Idx, CurrentIndex: Integer;
    PD: TPointDot;
    B: Byte;
    LNames: TListByName;
    Section: TSectionName;
    Changed: Boolean;
function SortByIndex: Boolean;
var I: Integer;
    List: TList<TProperty>;
begin
 Result := False;
 List := TList<TProperty>.Create(TPropByIndex.Create);
 try
  for I := PD.Properties.Count - 1 downto 0 do
   if PD.Properties[I].Index > 0 then begin
    List.Add(PD.Properties[I]);
    PD.Properties.Properties.AtDelete(I);
    Result := True;
   end;
  List.Sort;
  for I := List.Count - 1 downto 0 do PD.Properties.Properties.AtInsert(0, List[I]);
 finally
  List.Free;
 end;
end;
begin
 if TwgForm = nil then exit;
 Changed := False;
 LNames := TListByName.Create;
 try
  LNames.LoadFromFile(AnsiString(DendroDictPath('Names.txt')), AnsiString(oghObjectType(TwgForm)));
  with TwgForm do
   for I := 0 to Twigs.AnyCount - 1 do begin
    PD := Twigs.AAt(I, B);
    if (B <> TWG_Point) or (PD.Properties = nil) then continue;
    if not (PD.What in [40, 97, 95, 34, 98, 99, 28, 103, 201]) then continue;
    if PD.GetProperty(OGHType) = byLayer then continue;
    Section := LNames.FindByName2(PD.GetProperty(OGHType), 0);
    if Section = nil then continue;
    for J := 0 to PD.Properties.Count - 1 do PD.Properties[J].Index := 0;
    CurrentIndex := 1;
    for J := 0 to Section.Count - 1 do begin
     Idx := PD.Properties.IndexOf('*' + Section.GetValueForIndex(J, 0));
     if Idx = -1 then continue;
     PD.Properties[Idx].Index := CurrentIndex;
     Inc(CurrentIndex);
    end;
    if SortByIndex then Changed := True;
   end;
 finally
  LNames.Free;
 end;
 if Changed and (PropEditorForm <> nil) and (SelectedObjects <> nil) then PropEditorForm.Update(SelectedObjects);
end;

// этажность здания по подписям внутри контура (odhGetFloors)
function GetFloors(TwgForm: TForm2; Lot: TLot): String;
var I, Max, Floor: Integer;
    PD: TPointDot;
    B: Byte;
    Material, S: String;
procedure Del(const Sub: String);
begin
 Material := StringReplace(Material, Sub, '', [rfReplaceAll]);
end;
begin
 Max := 1;
 with TwgForm do
  for I := 0 to Twigs.AnyCount - 1 do begin
   PD := Twigs.AAt(I, B);
   if not Lot.PointIn(Twigs, PD.XDot, PD.YDot) then continue;
   Material := '';
   if PD is TDotText then Material := String(TDotText(PD).Text.Text) else
   if PD.TextManager <> nil then Material := String(PD.TextManager.AttrValue('Этажность'));
   if Trim(Material) = '' then continue;
   Material := Trim(AnsiUpperCase(Material));
   S := Material;
   Del('МН'); Del('КН'); Del('Д'); Del('КЖ'); Del('СМН'); Del('СМЖ'); Del('Н'); Del('Ж');
   if S = Material then continue;
   Floor := StrToIntDef(Trim(Material), 0);
   if Floor > Max then Max := Floor;
  end;
 Result := IntToStr(Max);
end;

// автоматизация ДТ (TMasterReliefVersia.MIAutoProps): свойства по умолчанию из
// слоя (и по номеру знака '#<знак>'), количество/площадь/протяженность,
// принадлежность объекту, признак «Разновысотные отметки»
procedure TMainFormDendro.AutoProps;
var I: Integer;
    B: Byte;
    PD: TPointDot;
    Lot: TLot;
    Block: TGeoBlock;
    T: AnsiString;
function Num(V: Double; Digits: Integer): AnsiString;
begin
 Result := AnsiString(FloatToStrF(V, ffFixed, _LD, Digits));
end;
procedure SetPropRVO(Obj: TTD);
begin
 if AnsiLowerCase(String(Obj.GetProperty('*Признак «Разновысотные отметки»'))) <> 'да' then
  Obj.SetProperty('*Признак «Разновысотные отметки»', 'Нет');
end;
procedure SetProperties(Prim: TTD; Properties: TProperties; const Znak: String);
var I: Integer;
    St: TStrings;
    Props2: TProperties;
begin
 if Properties = nil then exit;
 gEqualCaseInsProps := False;
 try
  for I := 0 to Properties.Count - 1 do
   if Pos('*', String(Properties[I].PropName)) = 1 then
    if (Znak = '@') or (Prim.GetProperty(Properties[I].PropName) = byLayer) or (Prim.GetProperty(Properties[I].PropName) = '-') then
     Prim.SetProperty(Properties[I].PropName, Properties[I].PropValue.Value);
  if Znak = '@' then exit;
 // свойства по номеру знака: '#<знак>' = 'имя=значение;...'
  St := TStringList.Create;
  try
   for I := 0 to Properties.Count - 1 do
    if (Pos('#', String(Properties[I].PropName)) = 1) and (Znak = String(DelSubStr2(Properties[I].PropName, '#'))) then begin
     St.Text := String(MakeString(Properties[I].PropValue.Value, ';'));
     Props2 := TProperties.Create;
     try
      Props2.GetList(St);
      SetProperties(Prim, Props2, '@');
     finally
      Props2.Free;
     end;
    end;
  finally
   St.Free;
  end;
 finally
  gEqualCaseInsProps := True;
 end;
end;
procedure AddIn(PD: TPointDot; Prim: TTD);
var I, TL: Integer;
    L: TLot;
    S, Prin: AnsiString;
    Sel: TSelectedObjects;
    P: PCollection;
begin
 Prin := '-';
 with TwgForm do
  for I := Twigs.LotsCount - 1 downto 0 do begin
   L := Twigs.LAtIndex(I);
   if (L = Prim) or (L.TypeLot = 1) then continue;
   if L.PointIn(Twigs, PD.XDot, PD.YDot) then begin
    Prin := 'Иного типа';
    S := L.GetProperty(OGHType);
    if S <> byLayer then begin
     Prim.SetProperty('*Принадлежность объекту', S);
     exit;
    end;
   end;
  end;
// площадной контур внутри выбранного контура - 'Иного типа'
 Sel := SelectedObjects;
 if (Prim is TLot) and (TLot(Prim).TypeLot = 2) and (Sel <> nil) then
  for I := 0 to Sel.Count - 1 do
   if TObject(Sel[I]) is TLot then begin
    L := Sel[I];
    TL := L.TypeLot;
    if L.TypeLot = 1 then L.TypeLot := 2;
    P := TLot(Prim).Points;
    try
     L.SetSqwear(TwgForm.Twigs);
     if L.LotIn(TwgForm.Twigs, TLot(Prim)) then begin
      Prim.SetProperty('*Принадлежность объекту', 'Иного типа');
      exit;
     end;
    finally
     L.TypeLot := TL;
     if TL = 1 then L.Plo := 0;
     TLot(Prim).Points := P;
    end;
   end;
 Prim.SetProperty('*Принадлежность объекту', Prin);
end;
procedure ClearStarProps(Props: TProperties);
var I: Integer;
begin
 for I := Props.Count - 1 downto 0 do
  if Pos('*', String(Props[I].PropName)) = 1 then Props.Properties.AtFree(I);
end;
procedure AddPropertiesPoint;
begin
 if PD.Properties = nil then PD.Properties := TProperties.Create;
 if PD.ClassHandle <> nil then SetProperties(PD, PD.ClassHandle.Properties, IntToStr(PD.GetZnak));
 if PD.UseProperty('*Количество') then begin
  PD.SetProperty('*Количество', '1');
  PD.SetProperty('*Единица измерения', 'Штуки');
 end;
 SetPropRVO(PD);
 if not PD.UseProperty('*Принадлежность объекту') then exit;
 AddIn(PD, PD);
 if PD.GetProperty('*Принадлежность объекту') = '-' then ClearStarProps(PD.Properties);
end;
procedure AddPropertiesBlock;
var I: Integer;
begin
 for I := 0 to Block.Properties.Count - 1 do
  if Pos('*', String(Block.Properties[I].PropName)) = 1 then
   if (PD.Properties = nil) or (PD.GetProperty(Block.Properties[I].PropName) = byLayer) or (PD.GetProperty(Block.Properties[I].PropName) = '-') then
    PD.SetProperty(Block.Properties[I].PropName, Block.Properties[I].PropValue.Value);
 if PD.UseProperty('*Количество') then begin
  PD.SetProperty('*Количество', '1');
  PD.SetProperty('*Единица измерения', 'Штуки');
 end;
 SetPropRVO(PD);
 if not PD.UseProperty('*Принадлежность объекту') then exit;
 AddIn(PD, PD);
 if (PD.Properties <> nil) and (PD.GetProperty('*Принадлежность объекту') = '-') then ClearStarProps(PD.Properties);
end;
procedure AddPropertiesLot;
var ODN, MGN: AnsiString;
    UseODN, UseMGN: Boolean;
    D: TPointDot;
    Len: AnsiString;
procedure SetODN(Required: Boolean);
begin
 if (ODN = '0') or (ODN = '-') or Required then Lot.SetProperty('*Однолетники, кв.м.', Num(Lot.ClearPlo, Const_Of_DecimalSqwear));
end;
procedure SetMGN(Required: Boolean);
begin
 if (MGN = '0') or (MGN = '-') or Required then Lot.SetProperty('*Многолетники, кв.м.', Num(Lot.ClearPlo, Const_Of_DecimalSqwear));
end;
procedure SetLength;
begin
 Len := Num(Lot.GetLength(TwgForm.Twigs), Const_Of_DecimalLength);
 if Lot.UseProperty('*Количество') then begin
  Lot.SetProperty('*Количество', Len);
  Lot.SetProperty('*Единица измерения', 'Метры погонные');
 end;
 if Lot.UseProperty('*Количество, п.м.') then Lot.SetProperty('*Количество, п.м.', Len);
 if Lot.UseProperty('*Протяженность, п.м.') then Lot.SetProperty('*Протяженность, п.м.', Len);
end;
begin
 if Lot.Properties = nil then Lot.Properties := TProperties.Create;
 if Lot.ClassHandle <> nil then SetProperties(Lot, Lot.ClassHandle.Properties, IntToStr(Lot.csLineZnak));
// площадным - площадь, линейным - протяженность
 if Lot.TypeLot = 2 then begin
  if Lot.UseProperty('*Количество') then begin
   Lot.SetProperty('*Количество', Num(Lot.ClearPlo, Const_Of_DecimalSqwear));
   Lot.SetProperty('*Единица измерения', 'Метры квадратные');
  end;
  if Lot.UseProperty('*Площадь, кв.м.') then Lot.SetProperty('*Площадь, кв.м.', Num(Lot.ClearPlo, Const_Of_DecimalSqwear));
  if Lot.GetProperty(OGHType) = 'Цветники' then begin
   UseODN := Lot.UseProperty('*Однолетники, кв.м.');
   UseMGN := Lot.UseProperty('*Многолетники, кв.м.');
   ODN := Lot.GetProperty('*Однолетники, кв.м.');
   MGN := Lot.GetProperty('*Многолетники, кв.м.');
   if not UseODN then begin
    if UseMGN then SetMGN(False) else SetODN(True);
   end else
   if not UseMGN then SetODN(False) else
   if (MGN = '-') or (MGN = '0') then SetODN(False);
  end;
 end else
 if Lot.GetProperty(OGHType) = 'Деревья/Кустарники' then begin
  if Lot.ClassHandle = TwgForm.LayerTable.LayerName['Кустарник ряд'] then SetLength else begin
   Lot.DeleteProperty('*Протяженность, п.м.');
   Lot.DeleteProperty('*Количество, п.м.');
  end;
 end else
  SetLength;
 if not Lot.UseProperty('*Принадлежность объекту') then exit;
// ограждения и т.п.: принадлежность объекту по точке внутри контура
 Lot.SetProperty('*Принадлежность объекту', 'Иного типа');
 D := TPointDot.Create(0, 0, 0);
 try
  Lot.InsClipDotsParall(TwgForm.Twigs);
  Lot.GetPointIn(D, TwgForm.Twigs);
  AddIn(D, Lot);
 finally
  Lot.Points.Free;
  Lot.Points := nil;
  D.Free;
 end;
 if Lot.GetProperty('*Принадлежность объекту') = '-' then ClearStarProps(Lot.Properties);
end;
begin
 if TwgForm = nil then exit;
 with TwgForm do begin
  for I := 0 to LayerTable.LinearLayers.Count - 1 do LayerTable.LinearLayer[I].CreateProperties;
  try
  // площадные и линейные объекты
   for I := 0 to Twigs.LotsCount - 1 do begin
    Lot := Twigs.LAtIndex(I);
    if Lot.Closed = 0 then continue;
    AddPropertiesLot;
    if Lot.UseProperty('*Этажность') then Lot.SetProperty('*Этажность', AnsiString(GetFloors(TwgForm, Lot)));
    T := Lot.GetProperty(OGHType);
    if (T = 'Дворовые территории') and (Lot.GetProperty('*Список файлов') = byLayer) then Lot.SetProperty('*Список файлов', '-');
    if T = 'Места сбора отходов' then Lot.SetProperty('*ID', '-');
    if T = 'Системы функционального обеспечения' then begin
     if Lot.ClassHandle = LayerTable.LayerName['Дорожная разметка для аварийно-спасательной техники'] then
      Lot.SetProperty('*Признак «Разновысотные отметки»', 'Да') else SetPropRVO(Lot);
    end else
    if (T = 'Газоны') or (T = 'Объекты капитального строительства') or (T = 'Дорожно-тропиночные сети') or
       (T = 'Места сбора отходов') or (T = 'Плоскостные сооружения') or
       (T = 'Некапитальные объекты для обеспечения производственной деятельности по содержанию и ремонту территорий') or
       (T = 'Закрытые велопарковки для долгосрочного хранения велосипедов') or (T = 'Цветники') or
       (T = 'Элементы благоустройства для маломобильных групп населения') or (T = 'Элементы организации рельефа') or
       (T = 'Малые архитектурные формы и элементы благоустройства') or (T = 'Иные некапитальные объекты') or
       (T = 'Иной объект капитального строительства') or (T = 'Объекты озеленения') then SetPropRVO(Lot) else
    if T = 'Деревья/Кустарники' then begin
     SetPropRVO(Lot);
     if Lot.TypeLot = 2 then Lot.TypeLot := 1;
    end;
   end;
  // точечные объекты и блоки (МАФ)
   for I := 0 to Twigs.AnyCount - 1 do begin
    PD := Twigs.AAt(I, B);
    if (B <> TWG_Point) or PD.Closed or (PD.GetZnak = 5056) then continue;
    if PD.userObj is TGeoBlock then begin
     Block := TGeoBlock(PD.userObj);
     if Block.Properties <> nil then AddPropertiesBlock;
    end else
     AddPropertiesPoint;
   end;
  finally
   for I := 0 to LayerTable.LinearLayers.Count - 1 do LayerTable.LinearLayer[I].FreeProperties;
  end;
 end;
 DendroChanged(nil);
 MessageInform('Автоматизация ДТ выполнена');
end;

// автоматизация ЗН (TMasterReliefVersia.MIAutoZelenkaClick -> dtImportTrees):
// атрибуты растений из подписей знака, атрибуты групп - их контурам
procedure TMainFormDendro.ImportTrees;
var I, N: Integer;
    PD: TPointDot;
    B: Byte;
function ValidV(const V: AnsiString): Boolean;
begin
 Result := not ((V = byLayer) or (V = byNone) or (V = '-') or (V = ''));
end;
procedure ImportProps(Point: TPointDot);
function T(const S: AnsiString): AnsiString;
begin
 Result := DelSubStr2(S, '''');
 if (Result = byLayer) or (Result = '-') then Result := '';
end;
procedure SetSost(S: String);
procedure SetBoth(const Sost, Utoch: AnsiString);
begin
 Point.SetProperty('*Состояние', Sost);
 Point.SetProperty('*Уточнения состояния', Utoch);
end;
begin
 SetBoth('-', '-');
 S := AnsiLowerCase(S);
 if Pos('без признаков ослабления', S) <> 0 then SetBoth('Хорошее', 'без признаков ослабления') else
 if Pos('сильно ослабленные', S) <> 0 then SetBoth('Удовлетворительное', 'сильно ослабленное') else
 if Pos('ослабленные', S) <> 0 then SetBoth('Удовлетворительное', 'ослабленное') else
 if Pos('сухостой прошлых лет', S) <> 0 then SetBoth('Неудовлетворительное', 'сухостой прошлых лет') else
 if Pos('сухостой тек. года', S) <> 0 then SetBoth('Неудовлетворительное', 'сухостой текущего года') else
 if Pos('усыхающие', S) <> 0 then SetBoth('Неудовлетворительное', 'усыхающее') else
 if Pos('сухостой', S) <> 0 then SetBoth('Неудовлетворительное', 'cухостой прошлых лет');
 if Point.GetProperty('*Состояние') = '-' then Point.DeleteProperty('*Состояние');
 if Point.GetProperty('*Уточнения состояния') = '-' then Point.DeleteProperty('*Уточнения состояния');
end;
procedure SetProp(const PropName, PropValue: AnsiString);
begin
 if ValidV(Point.GetProperty(PropName)) then begin
  if PropValue <> '' then Point.SetProperty(PropName, PropValue);
 end else
 if PropValue <> '' then Point.SetProperty(PropName, PropValue) else Point.DeleteProperty(PropName);
end;
begin
 if Point.TextManager = nil then exit;
 with Point.TextManager do begin
  if (Point.Properties <> nil) and (Point.GetProperty('*№дерева') <> byLayer) then begin
   Point.DeleteProperty('*№растения');
   Point.Properties.RenameProperty('*№дерева', '*№Растения');
  end;
  SetProp('*Тип (ОГХ)', 'Деревья/Кустарники');
  SetProp('*№Участка', AttrValue('№ участка'));
  SetProp('*№Растения', AttrValue('№ растения'));
  Point.SetProperty('*№Биогруппы', '0');
  SetProp('*Тип насаждения', AttrValue('Тип насаждения'));
  SetProp('*Порода', T(AttrValue('Порода')));
  SetProp('*Характеристика состояния', T(AttrValue('Характеристика состояния')));
  SetProp('*Рекомендации по уходу', T(AttrValue('Рекомендации')));
  SetProp('*Количество, шт.', AttrValue('Количество (шт)'));
  SetProp('*Диаметр на высоте 1.3м., см.', AttrValue('Диаметр'));
  SetProp('*Возраст, лет', AttrValue('Возраст'));
  SetProp('*Высота, м.', AttrValue('Высота'));
  SetProp('*Жизненная форма ДИТ', AttrValue('Жизненная форма'));
  SetProp('*Площадь, кв.м.', AttrValue('Количество (кв.м)'));
  SetProp('*Акция Миллион деревьев', 'Нет');
  SetProp('*Протяженность, п.м.', AttrValue('Количество (пог.м)'));
  if ValidV(AttrValue('Состояние')) then SetSost(String(AttrValue('Состояние'))) else
  if not ValidV(Point.GetProperty('*Состояние')) then begin
   SetProp('*Состояние', 'Хорошее');
   SetProp('*Уточнения состояния', 'без признаков ослабления');
  end;
 end;
end;
// группа, изгородь, цветник: атрибуты точки - контуру, на линии которого она
procedure GetGroup(Point: TPointDot);
const Props: array[0..18] of AnsiString = ('*№Участка', '*№Растения', '*№Биогруппы', '*Тип насаждения', '*Порода',
       '*Характеристика состояния', '*Рекомендации по уходу', '*Количество, шт.', '*Диаметр на высоте 1.3м., см.',
       '*Возраст, лет', '*Высота, м.', '*Жизненная форма ДИТ', '*Площадь, кв.м.', '*Акция Миллион деревьев',
       '*Протяженность, п.м.', '*Состояние', '*Уточнения состояния', '*Признак «Особо ценные»',
       '*Признак «Разновысотные отметки»');
var I, J, K: Integer;
    Lot: TLot;
    Tw: TTwig;
    MM: Double;
    OnLine: Boolean;
begin
 if not (Point.GetZnak in [95, 98, 99, 28]) then exit;
 with TwgForm do
  for I := 0 to Twigs.LotsCount - 1 do begin
   Lot := Twigs.LAt(I);
   if (Lot.ClassHandle = nil) or (Lot.ClassHandle.Parent = nil) then continue;
   if Pos(AnsiLowerCase('Деревья'), AnsiLowerCase(String(Lot.ClassHandle.Parent.RecString))) <> 1 then continue;
   OnLine := False;
   for K := 0 to Lot.Coord.Count - 1 do begin
    Tw := Lot.GetTwig(Twigs, K);
    if (Tw <> nil) and (Tw.GetTwigDist(Point.XDot, Point.YDot, MM, MM) <= 0.03) then begin
     OnLine := True;
     break;
    end;
   end;
   if not OnLine then continue;
   Lot.SetProperty('*Тип (ОГХ)', 'Деревья/Кустарники');
   for J := 0 to High(Props) do Lot.SetProperty(Props[J], Point.GetProperty(Props[J]));
   if Lot.Properties <> nil then
    for J := Lot.Properties.Count - 1 downto 0 do
     if Lot.GetProperty(Lot.Properties[J].PropName) = byLayer then Lot.DeleteProperty(Lot.Properties[J].PropName);
  end;
end;
begin
 if TwgForm = nil then exit;
 with TwgForm do
  for I := 0 to Twigs.AnyCount - 1 do begin
   PD := Twigs.AAt(I, B);
   if B <> TWG_Point then continue;
   N := PD.GetZnak;
   if not (N in [40, 97, 34, 95, 98, 99, 28]) then continue;
   ImportProps(PD);
   GetGroup(PD);
  end;
 DendroChanged(nil);
 MessageInform('Автоматизация ЗН выполнена');
end;

// признак удаления для выбранных точечных ЗН (sbStatDeleteClick)
procedure TMainFormDendro.StatDelete(Restore: Boolean);
var I, Count: Integer;
    PD: TPointDot;
    Sel: TSelectedObjects;
begin
 Sel := SelectedObjects;
 if (Sel = nil) or (Sel.Count = 0) then begin
  MessageError('Выберите точечные ЗН');
  exit;
 end;
 Count := 0;
 for I := 0 to Sel.Count - 1 do begin
  if not (TObject(Sel[I]) is TPointDot) then continue;
  PD := Sel[I];
  if not (PD.What in [40, 97, 95, 34, 98, 99, 28, 103, 201]) then continue;
  if PD.Properties = nil then continue;
  if Restore then PD.Properties.DeleteProperty('#Статус') else PD.Properties.InsertProperty(0, '#Статус', 'Удаление');
  Inc(Count);
 end;
 if Count = 0 then MessageError('Выберите точечные ЗН') else begin
  DendroChanged(nil);
  MessageInform(AnsiString('Выполнено для ' + IntToStr(Count) + ' объектов ЗН'));
 end;
end;

// атрибуты газонов из точечных (MIPointZNLawnClick): номер участка газона из
// подписи №УУ знака 201 (по новой технологии - тип и состояние газона по
// цифрам номера) - газону и точечным ЗН на нем
procedure TMainFormDendro.PointZNLawn(OldNums: Boolean);
var I, Count, LotCount: Integer;
    PD: TPointDot;
    B: Byte;
    Lot: TLot;
function EduLawnPoint: Boolean;
var I, N: Integer;
    S, LawnS: String;
    Point: TPointDot;
    B: Byte;
procedure MarkDelete;
begin
 if PD.Properties = nil then PD.Properties := TProperties.Create;
 PD.Properties.InsertProperty(0, '#Статус', 'Удаление');
end;
begin
 Result := False;
 LawnS := String(PD.TextManager.AttrValue('№УУ'));
 if OldNums then begin
 // по старому алгоритму: не число - только цифры номера
  S := LawnS;
  if not TryStrToInt(LawnS, N) then begin
   S := '';
   for I := 1 to Length(LawnS) do
    if CharInSet(LawnS[I], ['0'..'9']) then S := S + LawnS[I];
  end;
  if S = '' then begin
   MarkDelete;
   exit;
  end;
  PD.TextManager.SetAttrValue('№УУ', AnsiString(S));
  PD.SetProperty('*№Участка', AnsiString(S));
  LawnS := S;
 end else begin
 // по новой технологии: две цифры - тип и состояние газона
  PD.SetProperty('*№Участка', AnsiString(LawnS));
  if Length(LawnS) <> 2 then exit;
  Result := True;
  if not TryStrToInt(LawnS, N) then begin
   MarkDelete;
   exit(False);
  end;
  case N mod 10 of
   1: PD.SetProperty('*Состояние газона', 'Хорошее');
   2: PD.SetProperty('*Состояние газона', 'Удовлетворительное');
   3: PD.SetProperty('*Состояние газона', 'Неудовлетворительное');
  end;
  case N div 10 of
   1: PD.SetProperty('*Тип газона', 'Обыкновенный');
   2: PD.SetProperty('*Тип газона', 'Луговой, разнотравный');
   3: PD.SetProperty('*Тип газона', 'Партерный');
   4: PD.SetProperty('*Тип газона', 'На откосе');
   5: PD.SetProperty('*Тип газона', 'Иного типа');
  end;
 end;
// газон: номер, тип, состояние - ему и точечным ЗН на нем
 if znPointIn(TwgForm, PD, Lot, False) and (Lot <> nil) then begin
  Lot.SetProperty('*№Участка', AnsiString(LawnS));
  Lot.SetProperty('*Тип газона', PD.GetProperty('*Тип газона'));
  Lot.SetProperty('*Состояние газона', PD.GetProperty('*Состояние газона'));
  with TwgForm do
   for I := 0 to Twigs.AnyCount - 1 do begin
    Point := Twigs.AAt(I, B);
    if (B <> TWG_Point) or not (Point.What in [40, 97, 95, 34, 98, 99, 28]) then continue;
    if not Lot.PointIn(Twigs, Point.XDot, Point.YDot) then continue;
    if Point.TextManager <> nil then
     if Point.What = 28 then Point.SetProperty('*№Растения', Point.TextManager.AttrValue('PLANT_ID')) else
      Point.SetProperty('*№Растения', Point.TextManager.AttrValue('№ растения'));
    Point.SetProperty('*№Участка', AnsiString(LawnS));
   end;
  Inc(LotCount);
 end else
  PD.SetProperty('#Статус', 'Удаление');
end;
begin
 if TwgForm = nil then exit;
 Count := 0;
 LotCount := 0;
 with TwgForm do begin
  for I := 0 to Twigs.AnyCount - 1 do begin
   PD := Twigs.AAt(I, B);
   if (B = TWG_Point) and (PD.GetZnak = 201) and (PD.TextManager <> nil) and EduLawnPoint then Inc(Count);
  end;
 // номер растения и участка - контурам групп
  for I := 0 to Twigs.AnyCount - 1 do begin
   PD := Twigs.AAt(I, B);
   if (B <> TWG_Point) or not (PD.What in [40, 97, 95, 34, 98, 99, 28]) then continue;
   if znPointIn(TwgForm, PD, Lot, False) and (Lot <> nil) then begin
    Lot.SetProperty('*№Растения', PD.GetProperty('*№Растения'));
    Lot.SetProperty('*№Участка', PD.GetProperty('*№Участка'));
   end;
  end;
 end;
 DendroChanged(nil);
 MessageInform(AnsiString('Обучено: ' + IntToStr(Count) + ' точечных, ' + IntToStr(LotCount) + ' площадных газонов'));
end;

// экспорт фотофиксации (N3Click): блоки Foto_X с номером - Номер;X;Y
procedure TMainFormDendro.ExportFoto;
const Sep = ';';
var I: Integer;
    PD: TPointDot;
    B: Byte;
    Block: TGeoBlock;
    St: TStrings;
begin
 if TwgForm = nil then exit;
 St := TStringList.Create;
 St.Add('Номер' + Sep + 'X' + Sep + 'Y');
 with TwgForm do
  for I := 0 to Twigs.AnyCount - 1 do begin
   PD := Twigs.AAt(I, B);
   if not (PD.userObj is TGeoBlock) then continue;
   Block := TGeoBlock(PD.userObj);
   if Block.Name <> 'Foto_X' then continue;
   if Block.GetProperty('Номер') = byLayer then continue;
   St.Add(String(PD.GetProperty('Номер')) + Sep + CsvFloatStr(-PD.YDot) + Sep + CsvFloatStr(PD.XDot));
  end;
 DendroSaveFile(Self, String(TwgForm.About.Path), 'Фотофиксация.csv',
  procedure(FileName: String)
  begin
   try
    if FileName = '' then exit;
    CsvSave(St, FileName);
    MessageInform(AnsiString(IntToStr(St.Count - 1) + ' точек фотофиксации сохранено в файле ' + FileName));
   finally
    St.Free;
   end;
  end);
end;

// экспорт трека (N5Click): контуры слоя Корректура_фотофиксация - номер
// трека (подпись начала/конца, знак 2003), X;Y точки, Geometry 'X,Y|X,Y...'
procedure TMainFormDendro.ExportTrack;
var Pr: TResource;
    Lot: TLot;
    St: TStrings;
    S: String;
    DefaultName: String;
    I: Integer;
function FindPoint: String;
var I, J: Integer;
    PD: TPointDot;
    B: Byte;
    D: TDot;
begin
 Result := '';
 if Lot.Points.Count = 0 then exit;
 with TwgForm do
  for I := 0 to Twigs.AnyCount - 1 do begin
   PD := Twigs.AAt(I, B);
   if (B <> TWG_Point) or (PD.ClassHandle <> Pr) or (PD.What <> 2003) or (PD.TextManager = nil) then continue;
   if Selector.EqualPoints(PD, Lot.Points[0]) then begin
    Result := String(PD.TextManager.AttrValue('Трек_начало')) + ';' + CsvFloatStr(-PD.YDot) + ';' + CsvFloatStr(PD.XDot) + ';';
    break;
   end;
   if Selector.EqualPoints(PD, Lot.Points[Lot.Points.Count - 1]) then begin
    Result := String(PD.TextManager.AttrValue('Трек_конец')) + ';' + CsvFloatStr(-PD.YDot) + ';' + CsvFloatStr(PD.XDot) + ';';
    break;
   end;
  end;
 if Result = '' then Result := ';;;';
 for J := 0 to Lot.Points.Count - 1 do begin
  D := TDot(Lot.Points[J]);
  Result := Result + CsvFloatStr(-D.YDot) + ',' + CsvFloatStr(D.XDot);
  if J <> Lot.Points.Count - 1 then Result := Result + '|';
 end;
end;
begin
 if TwgForm = nil then exit;
 Pr := TwgForm.LayerTable.LayerName['Корректура_фотофиксация'];
 if Pr = nil then begin
  MessageError('Не найден слой "Корректура_фотофиксация"');
  exit;
 end;
 St := TStringList.Create;
 St.Add('Номер трека;X;Y;Geometry');
 with TwgForm do
  for I := 0 to Twigs.LotsCount - 1 do begin
   Lot := Twigs.LAt(I);
   if Lot.ClassHandle <> Pr then continue;
   Lot.InsClipDotsParall(Twigs);
   try
    S := FindPoint;
    if S <> '' then St.Add(S);
   finally
    Lot.Points.Free;
    Lot.Points := nil;
   end;
  end;
 DefaultName := ChangeFileExt(ExtractFileName(String(TwgForm.About.MyName)), '');
 if DefaultName = '' then DefaultName := 'map';
 DefaultName := DefaultName + '_треки.csv';
 DendroSaveFile(Self, String(TwgForm.About.Path), DefaultName,
  procedure(FileName: String)
  begin
   try
    if FileName = '' then exit;
    CsvSave(St, FileName);
    MessageInform(AnsiString(IntToStr(St.Count - 1) + ' треков сохранено в файле ' + FileName));
   finally
    St.Free;
   end;
  end);
end;

procedure TMainFormDendro.ExportDXF(CorrectionOnly: Boolean);
var Map: TForm2;
    Dir, DefaultName: String;
    SaveDXF: TProc<String, Boolean>;
begin
 Map := TwgForm;
 if Map = nil then exit;
 Dir := String(Map.About.Path);
 if Dir = '' then Dir := TPath.GetDocumentsPath;
 DefaultName := ExtractFileName(String(Map.About.MyName));
 if DefaultName = '' then DefaultName := 'map';
 DefaultName := ChangeFileExt(DefaultName, '.dxf');
 SaveDXF := procedure(FileName: String; ExportCorrection: Boolean)
 var ExportedCount: Integer;
 begin
  if (FileName = '') or (TwgForm <> Map) then exit;
  FileName := ChangeFileExt(FileName, '.dxf');
  try
   ExportedCount := ExportVisibleLayersToDXF(Map, FileName, ExportCorrection);
   TDialogService.ShowMessage(Format('Экспортировано примитивов: %d'#13#10'%s', [ExportedCount, FileName]));
  except
   on E: Exception do TDialogService.ShowMessage('Ошибка экспорта DXF: ' + E.Message);
  end;
 end;
 DendroSaveFile(Self, Dir, DefaultName, CorrectionOnly, SaveDXF);
end;

procedure TMainFormDendro.ImportDXF;
var Map: TForm2;
    Dir: String;
    FileSelected: TProc<String>;
begin
 Map := TwgForm;
 if Map = nil then exit;
 Dir := String(Map.About.Path);
 if Dir = '' then Dir := TPath.GetDocumentsPath;
 FileSelected := procedure(FileName: String)
 var Imported: TDXFImportResult;
 begin
  if (FileName = '') or (TwgForm <> Map) then exit;
  if MouseObject <> nil then btnEscClick(btnEsc);
  try
{$IFDEF DEBUG}
   if Map.Undo <> nil then TUndo(Map.Undo).Trace('import.dxf.begin');
{$ENDIF}
   Imported := DXFImport.ImportDXF(Map, FileName);
{$IFDEF DEBUG}
   if Map.Undo <> nil then TUndo(Map.Undo).Trace('import.dxf.result', nil, Format('imported=%d newLayers=%d skipped=%d', [Imported.Imported, Imported.NewLayers, Imported.Skipped]));
{$ENDIF}
   if Imported.Imported > 0 then begin
    if Map.Undo <> nil then TUndo(Map.Undo).Clear;
    Map.Modified := True;
    ClassReBuildIndex := True;
    Map.ClassBuildII;
    if LayerFrame <> nil then LayerFrame.RefreshUI;
    DendroChanged(nil);
   end;
   TDialogService.ShowMessage(Format('Импортировано примитивов: %d'#13#10'Новых слоёв: %d'#13#10'Пропущено объектов DXF: %d', [Imported.Imported, Imported.NewLayers, Imported.Skipped]));
  except
   on E: Exception do begin
{$IFDEF DEBUG}
    if Map.Undo <> nil then TUndo(Map.Undo).Trace('import.dxf.error', nil, E.Message);
{$ENDIF}
    TDialogService.ShowMessage('Ошибка импорта DXF: ' + E.Message);
   end;
  end;
 end;
 DendroPickFile(Self, Dir, '*.dxf', FileSelected);
end;

end.
