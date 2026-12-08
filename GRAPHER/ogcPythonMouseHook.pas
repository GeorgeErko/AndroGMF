unit ogcPythonMouseHook;

interface

uses System.SysUtils, System.Classes, System.Variants, System.IOUtils, PythonEngine, VarPyth, ogcMouseController;

type
 IogsPythonRuntime = interface
  ['{8600FC31-2BDA-4FB5-B931-3C5DFD96B5D8}']
  function GetEngine: TPythonEngine;
  procedure CheckThread;
  property Engine: TPythonEngine read GetEngine;
 end;

 TPythonMouseHook = class(TKeyMouseHook)
 private
  FRuntime: IogsPythonRuntime;
  FGlobals, FTool, FPyContext: Variant;
  function Dispatch(const Name: String; const Event: Variant): TogsInputActions;
  procedure ApplyContext;
  function MouseEvent(const Event: TogsMouseEvent): Variant;
  function KeyEvent(const Event: TogsKeyEvent): Variant;
 public
  constructor Create(const Runtime: IogsPythonRuntime; const BootstrapFile, ScriptFile: String); reintroduce;
  destructor Destroy; override;
  procedure Activate; override;
  procedure Deactivate; override;
  procedure Cancel; override;
  function MouseDown(const Event: TogsMouseEvent): TogsInputActions; override;
  function MouseMove(const Event: TogsMouseEvent): TogsInputActions; override;
  function MouseUp(const Event: TogsMouseEvent): TogsInputActions; override;
  function MouseWheel(const Event: TogsMouseEvent): TogsInputActions; override;
  function KeyDown(const Event: TogsKeyEvent): TogsInputActions; override;
  function KeyUp(const Event: TogsKeyEvent): TogsInputActions; override;
 end;

function CreatePythonHookRuntime(const PythonHome: String): IogsPythonRuntime;

implementation

uses Writer;

type
 TPythonHookRuntime = class(TInterfacedObject, IogsPythonRuntime)
 private
  FEngine: TPythonEngine;
  FThreadID: TThreadID;
 public
  constructor Create(const PythonHome: String);
  destructor Destroy; override;
  function GetEngine: TPythonEngine;
  procedure CheckThread;
 end;

constructor TPythonHookRuntime.Create(const PythonHome: String);
begin
 inherited Create;
 FThreadID := TThread.CurrentThread.ThreadID;
 FEngine := TPythonEngine.Create(nil);
 FEngine.AutoLoad := False;
 FEngine.UseLastKnownVersion := False;
 FEngine.DllPath := IncludeTrailingPathDelimiter(PythonHome);
 FEngine.DllName := 'python311.dll';
 FEngine.RegVersion := '3.11';
 FEngine.PythonHome := PythonHome;
 FEngine.RedirectIO := False;
 FEngine.LoadDll;
 WriteIn(['Python runtime loaded: Python 3.11 Win64']);
end;

destructor TPythonHookRuntime.Destroy;
begin
 FEngine.Free;
 WriteIn(['Python runtime unloaded']);
 inherited Destroy;
end;

procedure TPythonHookRuntime.CheckThread;
begin
 if TThread.CurrentThread.ThreadID <> FThreadID then
  raise EInvalidOpException.Create('Python hook must run on its runtime thread');
end;

function TPythonHookRuntime.GetEngine: TPythonEngine;
begin
 CheckThread;
 Result := FEngine;
end;

function CreatePythonHookRuntime(const PythonHome: String): IogsPythonRuntime;
begin
 Result := TPythonHookRuntime.Create(PythonHome);
end;

constructor TPythonMouseHook.Create(const Runtime: IogsPythonRuntime; const BootstrapFile, ScriptFile: String);
var Factory: Variant;
begin
 inherited Create;
 if Runtime = nil then
  raise EArgumentNilException.Create('Runtime');
 FRuntime := Runtime;
 FRuntime.CheckThread;
 FGlobals := NewPythonDict;
 FRuntime.Engine.ExecString(UTF8Encode(TFile.ReadAllText(BootstrapFile, TEncoding.UTF8)), ExtractPythonObjectFrom(FGlobals), ExtractPythonObjectFrom(FGlobals), BootstrapFile);
 FRuntime.Engine.ExecString(UTF8Encode(TFile.ReadAllText(ScriptFile, TEncoding.UTF8)), ExtractPythonObjectFrom(FGlobals), ExtractPythonObjectFrom(FGlobals), ScriptFile);
 Factory := FGlobals.__getitem__('Tool');
 FTool := Factory.__call__();
end;

destructor TPythonMouseHook.Destroy;
begin
 if not VarIsEmpty(FPyContext) then
  FPyContext.invalidate();
 VarClear(FTool);
 VarClear(FPyContext);
 VarClear(FGlobals);
 FRuntime := nil;
 inherited Destroy;
end;

procedure TPythonMouseHook.ApplyContext;
var Commands: Integer;
    LogText: String;
begin
 Commands := FPyContext.drain();
 Context.Status := String(FPyContext.status);
 LogText := FPyContext.take_log();
 if LogText <> '' then
  WriteIn(['Python:', LogText]);
 if Commands and 2 <> 0 then
  Context.RequestRedraw;
 if Commands and 4 <> 0 then
  Context.Finish;
 if Commands and 8 <> 0 then
  Context.Cancel;
end;

function TPythonMouseHook.Dispatch(const Name: String; const Event: Variant): TogsInputActions;
var Callback, Reply: Variant;
begin
 FRuntime.CheckThread;
 Callback := FGlobals.__getitem__('_dispatch');
 Reply := Callback.__call__(FTool, Name, Event, FPyContext);
 Result := [];
 if VarIsTrue(Reply) then
  Include(Result, iaHandled);
 ApplyContext;
end;

procedure TPythonMouseHook.Activate;
var Factory: Variant;
begin
 inherited Activate;
 Factory := FGlobals.__getitem__('_Context');
 FPyContext := Factory.__call__(Int64(Context.SessionID));
 Dispatch('on_activate', None);
end;

procedure TPythonMouseHook.Deactivate;
begin
 try
  Dispatch('on_deactivate', None);
 finally
  FPyContext.invalidate();
  inherited Deactivate;
 end;
end;

procedure TPythonMouseHook.Cancel;
begin
 Dispatch('on_cancel', None);
end;

function TPythonMouseHook.MouseEvent(const Event: TogsMouseEvent): Variant;
begin
 Result := NewPythonDict;
 Result.__setitem__('screen_x', Event.ScreenPos.X);
 Result.__setitem__('screen_y', Event.ScreenPos.Y);
 Result.__setitem__('world_x', Event.WorldPos.X);
 Result.__setitem__('world_y', Event.WorldPos.Y);
 Result.__setitem__('world_valid', Event.WorldValid);
 Result.__setitem__('button', Ord(Event.Button));
 Result.__setitem__('has_button', Event.HasButton);
 Result.__setitem__('wheel_delta', Event.WheelDelta);
 Result.__setitem__('sequence', Int64(Event.Sequence));
 Result.__setitem__('shift', ssShift in Event.Shift);
 Result.__setitem__('ctrl', ssCtrl in Event.Shift);
 Result.__setitem__('alt', ssAlt in Event.Shift);
end;

function TPythonMouseHook.KeyEvent(const Event: TogsKeyEvent): Variant;
begin
 Result := NewPythonDict;
 Result.__setitem__('key', Event.Key);
 Result.__setitem__('char', String(Event.KeyChar));
 Result.__setitem__('sequence', Int64(Event.Sequence));
 Result.__setitem__('shift', ssShift in Event.Shift);
 Result.__setitem__('ctrl', ssCtrl in Event.Shift);
 Result.__setitem__('alt', ssAlt in Event.Shift);
end;

function TPythonMouseHook.MouseDown(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := Dispatch('on_mouse_down', MouseEvent(Event));
end;

function TPythonMouseHook.MouseMove(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := Dispatch('on_mouse_move', MouseEvent(Event));
end;

function TPythonMouseHook.MouseUp(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := Dispatch('on_mouse_up', MouseEvent(Event));
end;

function TPythonMouseHook.MouseWheel(const Event: TogsMouseEvent): TogsInputActions;
begin
 Result := Dispatch('on_mouse_wheel', MouseEvent(Event));
end;

function TPythonMouseHook.KeyDown(const Event: TogsKeyEvent): TogsInputActions;
begin
 Result := Dispatch('on_key_down', KeyEvent(Event));
end;

function TPythonMouseHook.KeyUp(const Event: TogsKeyEvent): TogsInputActions;
begin
 Result := Dispatch('on_key_up', KeyEvent(Event));
end;

end.
