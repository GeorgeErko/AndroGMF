unit GrapherPythonTests;

interface

uses ogcPythonMouseHook;

procedure RunGrapherPythonTests(const Runtime: IogsPythonRuntime; const AppDir: String);

implementation

uses System.SysUtils, System.Diagnostics, System.IOUtils, ogcMouseController, Writer;

procedure RunGrapherPythonTests(const Runtime: IogsPythonRuntime; const AppDir: String);
var Controller: TogsMouseController;
    Before, After: TogsMouseDiagnosticSnapshot;
    Timer: TStopwatch;
    I: Integer;
begin
 Before := TogsMouseDiagnostics.Snapshot;
 Timer := TStopwatch.StartNew;
 Controller := TogsMouseController.Create(nil);
 try
  for I := 1 to 100 do begin
   Controller.SetHook(TPythonMouseHook.Create(Runtime, TPath.Combine(AppDir, 'python_context.py'), TPath.Combine(AppDir, 'python_probe.py')));
   if not Controller.KeyDown(27, #0, []) or (Controller.Session <> nil) then
    raise Exception.Create('Python test FAIL: Escape did not finish session');
  end;
 finally
  Controller.Free;
 end;
 Runtime.Engine.ExecString('import gc; gc.collect()');
 After := TogsMouseDiagnostics.Snapshot;
 if (After.ControllersAlive <> Before.ControllersAlive) or (After.HooksAlive <> Before.HooksAlive) or (After.SessionsAlive <> Before.SessionsAlive) or (After.ContextsAlive <> Before.ContextsAlive) then
  raise Exception.Create('Python test FAIL: lifecycle imbalance');
 if After.HookErrors <> Before.HookErrors then
  raise Exception.Create('Python test FAIL: callback error');
 WriteIn([Format('Python test PASS: 100 script reloads, Escape, cleanup; elapsed=%d ms', [Timer.ElapsedMilliseconds])]);
 WriteIn(['Python test final counters:', After.AsText]);
end;

end.
