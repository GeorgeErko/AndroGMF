unit GrapherHookTests;

interface

procedure RunGrapherHookTests;

implementation

uses System.SysUtils, System.UITypes, System.Diagnostics, ogcBasic, ogcMouseController, ogcSelectedObjects, Writer;

type
 TProbeMode = (pmFinish, pmCancel, pmError);

 TProbeStats = record
  Cancels: Integer;
  Redraws: Integer;
  Errors: Integer;
 end;
 PProbeStats = ^TProbeStats;

 TProbeHook = class(TKeyMouseHook)
 private
  FStats: PProbeStats;
 public
  Mode: TProbeMode;
  constructor Create(AStats: PProbeStats); reintroduce;
  procedure Cancel; override;
  function MouseDown(const Event: TogsMouseEvent): TogsInputActions; override;
 end;

 TProbeObserver = class
 public
  Stats: TProbeStats;
  SelectionChanges: Integer;
  procedure Redraw(Sender: TObject);
  procedure HookError(Sender: TObject; E: Exception);
  procedure SelectionChanged(Sender: TObject);
 end;

constructor TProbeHook.Create(AStats: PProbeStats);
begin
 inherited Create;
 FStats := AStats;
end;

procedure TProbeHook.Cancel;
begin
 Inc(FStats^.Cancels);
end;

function TProbeHook.MouseDown(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := [];
 case Mode of
  pmFinish: begin
   Context.RequestRedraw;
   Context.Finish;
   Result := [iaHandled];
  end;
  pmCancel: begin
   Context.Cancel;
   Result := [iaHandled];
  end;
  pmError: raise Exception.Create('Expected hook test exception');
 end;
end;

procedure TProbeObserver.Redraw(Sender: TObject);
begin
 Inc(Stats.Redraws);
end;

procedure TProbeObserver.HookError(Sender: TObject; E: Exception);
begin
 Inc(Stats.Errors);
 WriteIn(['Hook test expected exception:', E.Message]);
end;

procedure TProbeObserver.SelectionChanged(Sender: TObject);
begin
 Inc(SelectionChanges);
end;

procedure Check(Condition: Boolean; const Message: String);
begin
 if not Condition then
  raise Exception.Create('Hook test FAIL: ' + Message);
end;

procedure RunGrapherHookTests;
var Controller: TogsMouseController;
    Observer: TProbeObserver;
    Hook: TProbeHook;
    Before, After: TogsMouseDiagnosticSnapshot;
    Timer: TStopwatch;
    I: Integer;
    SavedContext: IogsToolContext;
    PreviousID: UInt64;
    InvalidAccessBlocked: Boolean;
    Selected: TogsSelectedObjects;
    DotA, DotB: TogsDot;
    Capture: TCaptureRec;
begin
// Отдельный контроллер: активный инструмент формы не заменяется.
 Before := TogsMouseDiagnostics.Snapshot;
 Timer := TStopwatch.StartNew;
 Observer := TProbeObserver.Create;
 try
  Controller := TogsMouseController.Create(nil);
  try
   Controller.OnRedraw := Observer.Redraw;
   Controller.OnHookError := Observer.HookError;
   PreviousID := 0;
   for I := 1 to 1000 do begin
    Controller.SetHook(TProbeHook.Create(@Observer.Stats));
    Check(Controller.Session.Active, 'session activation');
    Check(Controller.Session.Hook.Active, 'hook activation');
    Check(Controller.Session.Context.SessionID > PreviousID, 'unique session ID');
    PreviousID := Controller.Session.Context.SessionID;
    Check(not Controller.MouseMove([], I, I), 'base hook passthrough');
   end;
   Controller.ClearHook;
   Controller.ClearHook;
   Check(Observer.Stats.Cancels = 1000, 'replacement and repeated cleanup');
   WriteIn(['Hook test PASS: 1000 replacements, passthrough, repeated cleanup']);

   Hook := TProbeHook.Create(@Observer.Stats);
   Hook.Mode := pmFinish;
   Controller.SetHook(Hook);
   SavedContext := Controller.Session.Context;
   SavedContext.Status := 'Waiting for input';
   Check(SavedContext.Status = 'Waiting for input', 'context status');
   Check(Controller.MouseDown(TMouseButton.mbLeft, [], 10, 20), 'finish handled');
   Check(Controller.Session = nil, 'finish cleanup');
   Check(not SavedContext.Active, 'retained context invalidation');
   InvalidAccessBlocked := False;
   try
    SavedContext.RequestRedraw;
   except
    on E: EInvalidOpException do
     InvalidAccessBlocked := True;
   end;
   Check(InvalidAccessBlocked, 'closed context access must fail');
   SavedContext := nil;
   WriteIn(['Hook test PASS: context status, unique IDs, retained context invalidation']);
   Check(Observer.Stats.Cancels = 1000, 'finish must not cancel');
   Check(Observer.Stats.Redraws = 1, 'redraw callback');
   WriteIn(['Hook test PASS: finish, handled, redraw']);

   Hook := TProbeHook.Create(@Observer.Stats);
   Hook.Mode := pmCancel;
   Controller.SetHook(Hook);
   Check(Controller.MouseDown(TMouseButton.mbLeft, [], 10, 20), 'cancel handled');
   Check(Controller.Session = nil, 'cancel cleanup');
   Check(Observer.Stats.Cancels = 1001, 'cancel callback');
   WriteIn(['Hook test PASS: cancel']);

   Hook := TProbeHook.Create(@Observer.Stats);
   Hook.Mode := pmError;
   Controller.SetHook(Hook);
   Check(Controller.MouseDown(TMouseButton.mbLeft, [], 10, 20), 'exception handled');
   Check(Controller.Session = nil, 'exception cleanup');
   Check(Observer.Stats.Cancels = 1002, 'exception cancellation');
   Check(Observer.Stats.Errors = 1, 'error callback');
   WriteIn(['Hook test PASS: exception containment and cleanup']);

   Capture := CRClearParams;
   DotA := TogsDot.Create(10, 20);
   DotB := TogsDot.Create(30, 40);
   Selected := TogsSelectedObjects.Create(Observer.SelectionChanged);
   try
    Check(Selected.Toggle(DotA, Capture), 'first object selected');
    Check(Selected.Toggle(DotB, Capture), 'second object selected');
    Check(Selected.Count = 2, 'multiple selection');
    Check(not Selected.Toggle(DotA, Capture), 'repeated object deselected');
    Check((Selected.Count = 1) and (Selected[0] = DotB), 'single-click toggle');
    Selected.BeginUpdate;
    try
     Selected.Clear;
     Selected.Add(DotA, Capture);
    finally
     Selected.EndUpdate;
    end;
    Check(Observer.SelectionChanges = 4, 'batched selection notification');
   finally
    Selected.Free;
    DotA.Free;
    DotB.Free;
   end;
   WriteIn(['Hook test PASS: non-owning multiple selection and toggle']);
  finally
   Controller.Free;
  end;
  After := TogsMouseDiagnostics.Snapshot;
  Check(After.ControllersAlive = Before.ControllersAlive, 'controller balance');
  Check(After.SessionsAlive = Before.SessionsAlive, 'session balance');
  Check(After.HooksAlive = Before.HooksAlive, 'hook balance');
  Check(After.ContextsAlive = Before.ContextsAlive, 'context balance');
  Check(After.ContextsCreated - Before.ContextsCreated = 1003, 'created contexts');
  Check(After.ContextsDestroyed - Before.ContextsDestroyed = 1003, 'destroyed contexts');
  Check(After.HooksCreated - Before.HooksCreated = 1003, 'created hooks');
  Check(After.HooksDestroyed - Before.HooksDestroyed = 1003, 'destroyed hooks');
  Check(After.SessionsCreated - Before.SessionsCreated = 1003, 'created sessions');
  Check(After.SessionsDestroyed - Before.SessionsDestroyed = 1003, 'destroyed sessions');
  Check(After.HookActivations - Before.HookActivations = 1003, 'activations');
  Check(After.HookDeactivations - Before.HookDeactivations = 1003, 'deactivations');
  WriteIn([Format('Hook test PASS: balanced 1003 hooks/sessions; elapsed=%d ms', [Timer.ElapsedMilliseconds])]);
  WriteIn(['Hook test final counters:', After.AsText]);
 except
  on E: Exception do
   WriteIn([E.ClassName, E.Message]);
 end;
 Observer.Free;
end;

end.
