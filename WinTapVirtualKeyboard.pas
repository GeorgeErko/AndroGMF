unit WinTapVirtualKeyboard;

interface

procedure InstallWinTapVirtualKeyboardService;

implementation

{$IFDEF WIN64}

uses
 System.SysUtils,
 Winapi.Windows, Winapi.Messages,
 FMX.Types, FMX.Forms, FMX.Platform,
 FMX.Platform.Win, FMX.VirtualKeyboard;

type
 TWinTapVirtualKeyboardService = class(TInterfacedObject,
  IFMXVirtualKeyboardService)
 private
  FService: IFMXVirtualKeyboardService;
  FHook: HHOOK;
  function TouchRequestedKeyboard(const AControl: TFmxObject): Boolean;
  function GetVirtualKeyboardState: TVirtualKeyboardStates;
 public
  constructor Create(const AService: IFMXVirtualKeyboardService);
  destructor Destroy; override;
  function ShowVirtualKeyboard(const AControl: TFmxObject): Boolean;
  function HideVirtualKeyboard: Boolean;
  procedure SetTransientState(Value: Boolean);
 end;

var
 TapVirtualKeyboardService: IFMXVirtualKeyboardService;
 TapHook: HHOOK;
 LastTouchTick: UInt64;
 LastTouchWnd: HWND;

function TapCallWndProc(Code: Integer; wParam: WPARAM;
 lParam: LPARAM): LRESULT; stdcall;
var Data: PCWPStruct;
begin
 if Code >= 0 then begin
  Data := PCWPStruct(lParam);
  if (Data <> nil) and (Data.message = WM_POINTERDOWN) and
   IS_POINTER_PRIMARY_WPARAM(Data.wParam) then begin
   LastTouchTick := GetTickCount64;
   LastTouchWnd := GetAncestor(Data.hwnd, GA_ROOT);
  end;
 end;
 Result := CallNextHookEx(TapHook, Code, wParam, lParam);
end;

constructor TWinTapVirtualKeyboardService.Create(
 const AService: IFMXVirtualKeyboardService);
begin
 inherited Create;
 FService := AService;
 FHook := SetWindowsHookEx(WH_CALLWNDPROC, @TapCallWndProc, 0,
  GetCurrentThreadId);
 TapHook := FHook;
end;

destructor TWinTapVirtualKeyboardService.Destroy;
begin
 if FHook <> 0 then begin
  UnhookWindowsHookEx(FHook);
  if TapHook = FHook then TapHook := 0;
 end;
 inherited;
end;

function TWinTapVirtualKeyboardService.TouchRequestedKeyboard(
 const AControl: TFmxObject): Boolean;
const TouchTimeout = 750;
var Root: IRoot;
    Form: TCommonCustomForm;
    FormWnd: HWND;
    TouchTick: UInt64;
begin
 Result := False;
 TouchTick := LastTouchTick;
 LastTouchTick := 0;
 if (TouchTick = 0) or
  (GetTickCount64 - TouchTick > TouchTimeout) then exit;
 Form := nil;
 if AControl <> nil then begin
  Root := AControl.Root;
  if (Root <> nil) and (Root.GetObject is TCommonCustomForm) then
   Form := TCommonCustomForm(Root.GetObject);
 end;
 if Form = nil then Form := Application.MainForm;
 if Form = nil then exit;
 FormWnd := FormToHWND(Form);
 if FormWnd <> 0 then FormWnd := GetAncestor(FormWnd, GA_ROOT);
 Result := (FormWnd <> 0) and (FormWnd = LastTouchWnd);
end;

function TWinTapVirtualKeyboardService.ShowVirtualKeyboard(
 const AControl: TFmxObject): Boolean;
begin
 if TVirtualKeyboardState.Visible in FService.VirtualKeyboardState then
  exit(True);
 if not TouchRequestedKeyboard(AControl) then exit(False);
 Result := FService.ShowVirtualKeyboard(AControl);
end;

function TWinTapVirtualKeyboardService.HideVirtualKeyboard: Boolean;
begin
 Result := FService.HideVirtualKeyboard;
end;

procedure TWinTapVirtualKeyboardService.SetTransientState(Value: Boolean);
begin
 FService.SetTransientState(Value);
end;

function TWinTapVirtualKeyboardService.GetVirtualKeyboardState:
 TVirtualKeyboardStates;
begin
 Result := FService.VirtualKeyboardState;
end;

procedure InstallWinTapVirtualKeyboardService;
var OldService: IFMXVirtualKeyboardService;
begin
 if TapVirtualKeyboardService <> nil then exit;
 if not TOSVersion.Check(6, 2) then exit;
 if not TPlatformServices.Current.SupportsPlatformService(
  IFMXVirtualKeyboardService, OldService) then exit;
 TapVirtualKeyboardService :=
  TWinTapVirtualKeyboardService.Create(OldService);
 TPlatformServices.Current.RemovePlatformService(
  IFMXVirtualKeyboardService);
 TPlatformServices.Current.AddPlatformService(
  IFMXVirtualKeyboardService, TapVirtualKeyboardService);
end;

{$ELSE}

procedure InstallWinTapVirtualKeyboardService;
begin
end;

{$ENDIF}

end.
