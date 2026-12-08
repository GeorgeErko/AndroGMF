unit ogcMouseController;

interface

uses System.SysUtils, System.Types, System.UITypes, System.Classes, System.Skia, FMX.Types, ogcBasic, ogcMapSpace, ogcMouseMarker;

type
 TogsWorldPoint = record
  X: Double;
  Y: Double;
 end;

 TogsMouseEvent = record
  ScreenPos: TPointF;
  WorldPos: TogsWorldPoint;
  WorldValid: Boolean;
  Button: TMouseButton;
  HasButton: Boolean;
  Shift: TShiftState;
  WheelDelta: Integer;
  Sequence: UInt64;
 end;

 TogsKeyEvent = record
  Key: Word;
  KeyChar: WideChar;
  Shift: TShiftState;
  Sequence: UInt64;
 end;

 TogsInputAction = (iaHandled, iaRedraw, iaFinish, iaCancel);
 TogsInputActions = set of TogsInputAction;

 IogsToolContext = interface
  ['{D81F012D-F93D-4D1E-B83B-98F31429C37E}']
  function GetSessionID: UInt64;
  function GetActive: Boolean;
  function GetStatus: String;
  procedure SetStatus(const Value: String);
  procedure RequestRedraw;
  procedure Finish;
  procedure Cancel;
  property SessionID: UInt64 read GetSessionID;
  property Active: Boolean read GetActive;
  property Status: String read GetStatus write SetStatus;
 end;

 TogsToolContext = class(TInterfacedObject, IogsToolContext)
 private
  FSessionID: UInt64;
  FActive: Boolean;
  FStatus: String;
  FActions: TogsInputActions;
  procedure RequireActive;
 public
  constructor Create(ASessionID: UInt64);
  destructor Destroy; override;
  function GetSessionID: UInt64;
  function GetActive: Boolean;
  function GetStatus: String;
  procedure SetStatus(const Value: String);
  procedure RequestRedraw;
  procedure Finish;
  procedure Cancel;
  procedure Invalidate;
  function TakeActions: TogsInputActions;
 end;

 TogsMouseDiagnosticSnapshot = record
  ControllersCreated: Int64;
  ControllersDestroyed: Int64;
  ControllersAlive: Int64;
  SessionsCreated: Int64;
  SessionsDestroyed: Int64;
  SessionsAlive: Int64;
  HooksCreated: Int64;
  HooksDestroyed: Int64;
  HooksAlive: Int64;
  ContextsCreated: Int64;
  ContextsDestroyed: Int64;
  ContextsAlive: Int64;
  HookActivations: Int64;
  HookDeactivations: Int64;
  MouseEvents: Int64;
  KeyEvents: Int64;
  HandledEvents: Int64;
  RedrawRequests: Int64;
  HookErrors: Int64;
  function AsText: String;
 end;

 TogsMouseDiagnostics = class
 public
  class function Snapshot: TogsMouseDiagnosticSnapshot; static;
  class procedure ResetEventCounters; static;
 end;

 TKeyMouseHook = class
 private
  FActive: Boolean;
  FContext: IogsToolContext;
  FMarkers: TogsMouseMarkers;
  FSelector: TogsSelector;
  procedure MarkersChanged(Sender: TObject);
  function GetMapSpace: TogsMapSpace;
 protected
  property Context: IogsToolContext read FContext;
  property Markers: TogsMouseMarkers read FMarkers;
  property Selector: TogsSelector read FSelector;
  property MapSpace: TogsMapSpace read GetMapSpace;
  function SelectByPoint(const Event: TogsMouseEvent; var Params: TCaptureRec): Boolean;
 public
  constructor Create; virtual;
  destructor Destroy; override;
  procedure Activate; virtual;
  procedure Deactivate; virtual;
  procedure Cancel; virtual;
  function HasVisibleTemp: Boolean; virtual;
  procedure DrawTemp(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF; Background: TAlphaColor); virtual;
  function MouseDown(const Event: TogsMouseEvent): TogsInputActions; virtual;
  function MouseMove(const Event: TogsMouseEvent): TogsInputActions; virtual;
  function MouseUp(const Event: TogsMouseEvent): TogsInputActions; virtual;
  function MouseWheel(const Event: TogsMouseEvent): TogsInputActions; virtual;
  function KeyDown(const Event: TogsKeyEvent): TogsInputActions; virtual;
  function KeyUp(const Event: TogsKeyEvent): TogsInputActions; virtual;
  property Active: Boolean read FActive;
 end;

 TogsToolSession = class
 private
  FHook: TKeyMouseHook;
  FActive: Boolean;
  FContext: IogsToolContext;
  FContextObject: TogsToolContext;
 public
  constructor Create(AHook: TKeyMouseHook; ASelector: TogsSelector);
  destructor Destroy; override;
  procedure Activate;
  procedure Close(Cancelled: Boolean);
  function TakeActions: TogsInputActions;
  property Context: IogsToolContext read FContext;
  property Hook: TKeyMouseHook read FHook;
  property Active: Boolean read FActive;
 end;

 TogsHookErrorEvent = procedure(Sender: TObject; E: Exception) of object;

 TogsMouseController = class
 private
  FSelector: TogsSelector;
  FSession: TogsToolSession;
  FOnRedraw: TNotifyEvent;
  FOnHookError: TogsHookErrorEvent;
  FSequence: UInt64;
  procedure SetSelector(const Value: TogsSelector);
  function NewMouseEvent(X, Y: Single; Button: TMouseButton; HasButton: Boolean; Shift: TShiftState; WheelDelta: Integer): TogsMouseEvent;
  function NewKeyEvent(Key: Word; KeyChar: WideChar; Shift: TShiftState): TogsKeyEvent;
  function ApplyResult(const Actions: TogsInputActions): Boolean;
  procedure HookError(E: Exception);
 public
  constructor Create(ASelector: TogsSelector);
  destructor Destroy; override;
  procedure SetHook(AHook: TKeyMouseHook);
  procedure ClearHook(Cancelled: Boolean = True);
  procedure DrawTemp(const Canvas: ISkCanvas; const Dest: TRectF; Background: TAlphaColor = TAlphaColors.White);
  function MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single): Boolean;
  function MouseMove(Shift: TShiftState; X, Y: Single): Boolean;
  function MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single): Boolean;
  function MouseWheel(Shift: TShiftState; WheelDelta: Integer; X, Y: Single): Boolean;
  function KeyDown(Key: Word; KeyChar: WideChar; Shift: TShiftState): Boolean;
  function KeyUp(Key: Word; KeyChar: WideChar; Shift: TShiftState): Boolean;
  property Selector: TogsSelector read FSelector write SetSelector;
  property Session: TogsToolSession read FSession;
  property OnRedraw: TNotifyEvent read FOnRedraw write FOnRedraw;
  property OnHookError: TogsHookErrorEvent read FOnHookError write FOnHookError;
 end;

implementation

var
// Контроллер вызывается из UI-потока FMX; счетчики пока не требуют atomic.
 GDiagnostics: TogsMouseDiagnosticSnapshot;
 GNextSessionID: UInt64;

{ TogsToolContext }

constructor TogsToolContext.Create(ASessionID: UInt64);
begin
 inherited Create;
 FSessionID := ASessionID;
 FActive := True;
 Inc(GDiagnostics.ContextsCreated);
 Inc(GDiagnostics.ContextsAlive);
end;

destructor TogsToolContext.Destroy;
begin
 Inc(GDiagnostics.ContextsDestroyed);
 Dec(GDiagnostics.ContextsAlive);
 inherited Destroy;
end;

procedure TogsToolContext.RequireActive;
begin
 if not FActive then
  raise EInvalidOpException.Create('Tool session is closed');
end;

function TogsToolContext.GetSessionID: UInt64;
begin
 Result := FSessionID;
end;

function TogsToolContext.GetActive: Boolean;
begin
 Result := FActive;
end;

function TogsToolContext.GetStatus: String;
begin
 RequireActive;
 Result := FStatus;
end;

procedure TogsToolContext.SetStatus(const Value: String);
begin
 RequireActive;
 FStatus := Value;
end;

procedure TogsToolContext.RequestRedraw;
begin
 RequireActive;
 Include(FActions, iaRedraw);
end;

procedure TogsToolContext.Finish;
begin
 RequireActive;
 Include(FActions, iaFinish);
end;

procedure TogsToolContext.Cancel;
begin
 RequireActive;
 Include(FActions, iaCancel);
end;

procedure TogsToolContext.Invalidate;
begin
 FActive := False;
 FActions := [];
 FStatus := '';
end;

function TogsToolContext.TakeActions: TogsInputActions;
begin
 RequireActive;
 Result := FActions;
 FActions := [];
end;

{ TogsMouseDiagnosticSnapshot }

function TogsMouseDiagnosticSnapshot.AsText: String;
begin
 Result := Format('controllers created/destroyed/alive: %d/%d/%d; sessions: %d/%d/%d; hooks: %d/%d/%d; contexts: %d/%d/%d; activate/deactivate: %d/%d; mouse/key: %d/%d; handled/redraw/errors: %d/%d/%d', [ControllersCreated, ControllersDestroyed, ControllersAlive, SessionsCreated, SessionsDestroyed, SessionsAlive, HooksCreated, HooksDestroyed, HooksAlive, ContextsCreated, ContextsDestroyed, ContextsAlive, HookActivations, HookDeactivations, MouseEvents, KeyEvents, HandledEvents, RedrawRequests, HookErrors]);
end;

{ TogsMouseDiagnostics }

class function TogsMouseDiagnostics.Snapshot: TogsMouseDiagnosticSnapshot;
begin
 Result := GDiagnostics;
end;

class procedure TogsMouseDiagnostics.ResetEventCounters;
begin
 GDiagnostics.MouseEvents := 0;
 GDiagnostics.KeyEvents := 0;
 GDiagnostics.HandledEvents := 0;
 GDiagnostics.RedrawRequests := 0;
 GDiagnostics.HookErrors := 0;
end;

{ TKeyMouseHook }

constructor TKeyMouseHook.Create;
begin
 inherited Create;
 FMarkers := TogsMouseMarkers.Create(MarkersChanged);
 Inc(GDiagnostics.HooksCreated);
 Inc(GDiagnostics.HooksAlive);
end;

destructor TKeyMouseHook.Destroy;
begin
 FMarkers.Free;
 if FActive then begin
  FActive := False;
  Inc(GDiagnostics.HookDeactivations);
 end;
 Inc(GDiagnostics.HooksDestroyed);
 Dec(GDiagnostics.HooksAlive);
 inherited Destroy;
end;

procedure TKeyMouseHook.Activate;
begin
 if FActive then
  Exit;
 FActive := True;
 Inc(GDiagnostics.HookActivations);
end;

procedure TKeyMouseHook.Deactivate;
begin
 if not FActive then
  Exit;
 FActive := False;
 Inc(GDiagnostics.HookDeactivations);
end;

procedure TKeyMouseHook.Cancel;
begin
end;

function TKeyMouseHook.HasVisibleTemp: Boolean;
begin
 Result := FMarkers.HasVisible;
end;

procedure TKeyMouseHook.MarkersChanged(Sender: TObject);
begin
 if (FContext <> nil) and FContext.Active then
  FContext.RequestRedraw;
end;

function TKeyMouseHook.GetMapSpace: TogsMapSpace;
begin
 Result := nil;
 if (FSelector <> nil) and (FSelector.Parent is TogsMapSpace) then Result := TogsMapSpace(FSelector.Parent);
end;

function TKeyMouseHook.SelectByPoint(const Event: TogsMouseEvent; var Params: TCaptureRec): Boolean;
begin
 Result := False;
 if not Event.WorldValid or (MapSpace = nil) then exit;
 Params.SetCapPoint(Event.WorldPos.X, Event.WorldPos.Y);
 Result := MapSpace.SelectByPoint(Event.WorldPos.X, Event.WorldPos.Y, Params);
end;

procedure TKeyMouseHook.DrawTemp(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF; Background: TAlphaColor);
begin
 FMarkers.Draw(Canvas, Selector, Dest, Background);
end;

function TKeyMouseHook.MouseDown(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := [];
end;

function TKeyMouseHook.MouseMove(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := [];
end;

function TKeyMouseHook.MouseUp(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := [];
end;

function TKeyMouseHook.MouseWheel(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := [];
end;

function TKeyMouseHook.KeyDown(const Event: TogsKeyEvent): TogsInputActions;
begin
 Result := [];
end;

function TKeyMouseHook.KeyUp(const Event: TogsKeyEvent): TogsInputActions;
begin
 Result := [];
end;

{ TogsToolSession }

constructor TogsToolSession.Create(AHook: TKeyMouseHook; ASelector: TogsSelector);
begin
 inherited Create;
 if AHook = nil then
  raise EArgumentNilException.Create('AHook');
 FHook := AHook;
 Inc(GNextSessionID);
 FContextObject := TogsToolContext.Create(GNextSessionID);
 FContext := FContextObject;
 FHook.FContext := FContext;
 FHook.FSelector := ASelector;
 Inc(GDiagnostics.SessionsCreated);
 Inc(GDiagnostics.SessionsAlive);
end;

destructor TogsToolSession.Destroy;
begin
 if FActive then
  try
   Close(True);
  except
  end;
 if FContextObject <> nil then
  FContextObject.Invalidate;
 FHook.Free;
 FContext := nil;
 FContextObject := nil;
 Inc(GDiagnostics.SessionsDestroyed);
 Dec(GDiagnostics.SessionsAlive);
 inherited Destroy;
end;

procedure TogsToolSession.Activate;
begin
 if FActive then
  Exit;
 FHook.Activate;
 FActive := True;
end;

procedure TogsToolSession.Close(Cancelled: Boolean);
begin
 if not FActive then
  Exit;
 try
  if Cancelled then
   FHook.Cancel;
 finally
  try
   FHook.Deactivate;
  finally
   FActive := False;
   FContextObject.Invalidate;
  end;
 end;
end;

{ TogsMouseController }

function TogsToolSession.TakeActions: TogsInputActions;
begin
 Result := FContextObject.TakeActions;
end;

constructor TogsMouseController.Create(ASelector: TogsSelector);
begin
 inherited Create;
 FSelector := ASelector;
 Inc(GDiagnostics.ControllersCreated);
 Inc(GDiagnostics.ControllersAlive);
end;

procedure TogsMouseController.SetSelector(const Value: TogsSelector);
begin
 if FSelector = Value then exit;
 ClearHook(True);
 FSelector := Value;
end;

destructor TogsMouseController.Destroy;
begin
 ClearHook(True);
 Inc(GDiagnostics.ControllersDestroyed);
 Dec(GDiagnostics.ControllersAlive);
 inherited Destroy;
end;

procedure TogsMouseController.SetHook(AHook: TKeyMouseHook);
var NewSession: TogsToolSession;
begin
 if (FSession <> nil) and (FSession.Hook = AHook) then
  Exit;
 ClearHook(True);
 if AHook = nil then
  Exit;
 NewSession := TogsToolSession.Create(AHook, FSelector);
 try
  NewSession.Activate;
  FSession := NewSession;
 except
  NewSession.Free;
  raise;
 end;
end;

procedure TogsMouseController.ClearHook(Cancelled: Boolean);
var OldSession: TogsToolSession;
    WasVisible: Boolean;
begin
 OldSession := FSession;
 FSession := nil;
 if OldSession = nil then
  Exit;
 WasVisible := OldSession.Hook.HasVisibleTemp;
 try
  try
   OldSession.Close(Cancelled);
  except
   on E: Exception do
    HookError(E);
  end;
 finally
  OldSession.Free;
  if WasVisible and Assigned(FOnRedraw) then
   FOnRedraw(Self);
 end;
end;

procedure TogsMouseController.DrawTemp(const Canvas: ISkCanvas; const Dest: TRectF; Background: TAlphaColor = TAlphaColors.White);
var LayerPaint: ISkPaint;
begin
 if (Canvas = nil) or (FSession = nil) then
  exit;
 LayerPaint := TSkPaint.Create;
 LayerPaint.Blender := TSkBlender.MakeMode(TSkBlendMode.Difference);
 Canvas.SaveLayer(Dest, LayerPaint);
 try
  try
   FSession.Hook.DrawTemp(Canvas, FSelector, Dest, Background);
  except
   on E: Exception do begin
    HookError(E);
    ClearHook(True);
   end;
  end;
 finally
  Canvas.Restore;
 end;
end;

function TogsMouseController.NewMouseEvent(X, Y: Single; Button: TMouseButton; HasButton: Boolean; Shift: TShiftState; WheelDelta: Integer): TogsMouseEvent;
begin
 Inc(FSequence);
 Result.ScreenPos := PointF(X, Y);
 Result.WorldPos.X := 0;
 Result.WorldPos.Y := 0;
 Result.WorldValid := FSelector <> nil;
 if Result.WorldValid then begin
  Result.WorldPos.X := FSelector.XGeo(Round(X));
  Result.WorldPos.Y := FSelector.YGeo(Round(Y));
 end;
 Result.Button := Button;
 Result.HasButton := HasButton;
 Result.Shift := Shift;
 Result.WheelDelta := WheelDelta;
 Result.Sequence := FSequence;
end;

function TogsMouseController.NewKeyEvent(Key: Word; KeyChar: WideChar; Shift: TShiftState): TogsKeyEvent;
begin
 Inc(FSequence);
 Result.Key := Key;
 Result.KeyChar := KeyChar;
 Result.Shift := Shift;
 Result.Sequence := FSequence;
end;

function TogsMouseController.ApplyResult(const Actions: TogsInputActions): Boolean;
var Pending: TogsInputActions;
begin
 Pending := Actions;
 if FSession <> nil then
  Pending := Pending + FSession.TakeActions;
 Result := iaHandled in Pending;
 if Result then
  Inc(GDiagnostics.HandledEvents);
 if iaRedraw in Pending then begin
  Inc(GDiagnostics.RedrawRequests);
  if Assigned(FOnRedraw) then
   FOnRedraw(Self);
 end;
 if iaCancel in Pending then
  ClearHook(True)
 else if iaFinish in Pending then
  ClearHook(False);
end;

procedure TogsMouseController.HookError(E: Exception);
begin
 Inc(GDiagnostics.HookErrors);
 if Assigned(FOnHookError) then
  FOnHookError(Self, E);
end;

function TogsMouseController.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single): Boolean;
var Event: TogsMouseEvent;
begin
 Result := False;
 if FSession = nil then
  Exit;
 Inc(GDiagnostics.MouseEvents);
 Event := NewMouseEvent(X, Y, Button, True, Shift, 0);
 try
  Result := ApplyResult(FSession.Hook.MouseDown(Event));
 except
  on E: Exception do begin
   HookError(E);
   ClearHook(True);
   Result := True;
  end;
 end;
end;

function TogsMouseController.MouseMove(Shift: TShiftState; X, Y: Single): Boolean;
var Event: TogsMouseEvent;
begin
 Result := False;
 if FSession = nil then
  Exit;
 Inc(GDiagnostics.MouseEvents);
 Event := NewMouseEvent(X, Y, TMouseButton.mbLeft, False, Shift, 0);
 try
  Result := ApplyResult(FSession.Hook.MouseMove(Event));
 except
  on E: Exception do begin
   HookError(E);
   ClearHook(True);
   Result := True;
  end;
 end;
end;

function TogsMouseController.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single): Boolean;
var Event: TogsMouseEvent;
begin
 Result := False;
 if FSession = nil then
  Exit;
 Inc(GDiagnostics.MouseEvents);
 Event := NewMouseEvent(X, Y, Button, True, Shift, 0);
 try
  Result := ApplyResult(FSession.Hook.MouseUp(Event));
 except
  on E: Exception do begin
   HookError(E);
   ClearHook(True);
   Result := True;
  end;
 end;
end;

function TogsMouseController.MouseWheel(Shift: TShiftState; WheelDelta: Integer; X, Y: Single): Boolean;
var Event: TogsMouseEvent;
begin
 Result := False;
 if FSession = nil then
  Exit;
 Inc(GDiagnostics.MouseEvents);
 Event := NewMouseEvent(X, Y, TMouseButton.mbLeft, False, Shift, WheelDelta);
 try
  Result := ApplyResult(FSession.Hook.MouseWheel(Event));
 except
  on E: Exception do begin
   HookError(E);
   ClearHook(True);
   Result := True;
  end;
 end;
end;

function TogsMouseController.KeyDown(Key: Word; KeyChar: WideChar; Shift: TShiftState): Boolean;
var Event: TogsKeyEvent;
begin
 Result := False;
 if FSession = nil then
  Exit;
 Inc(GDiagnostics.KeyEvents);
 Event := NewKeyEvent(Key, KeyChar, Shift);
 try
  Result := ApplyResult(FSession.Hook.KeyDown(Event));
 except
  on E: Exception do begin
   HookError(E);
   ClearHook(True);
   Result := True;
  end;
 end;
end;

function TogsMouseController.KeyUp(Key: Word; KeyChar: WideChar; Shift: TShiftState): Boolean;
var Event: TogsKeyEvent;
begin
 Result := False;
 if FSession = nil then
  Exit;
 Inc(GDiagnostics.KeyEvents);
 Event := NewKeyEvent(Key, KeyChar, Shift);
 try
  Result := ApplyResult(FSession.Hook.KeyUp(Event));
 except
  on E: Exception do begin
   HookError(E);
   ClearHook(True);
   Result := True;
  end;
 end;
end;

end.
