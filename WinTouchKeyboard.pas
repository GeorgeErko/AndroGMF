unit WinTouchKeyboard;

interface

procedure InstallWinTouchKeyboardService;

implementation

{$IFDEF WIN64}

uses
 System.SysUtils, System.Types, System.IOUtils, System.Messaging,
 Winapi.Windows, Winapi.Messages, Winapi.ShellAPI,
 Winapi.UI.ViewManagement, FMX.Types, FMX.Forms, FMX.Platform,
 FMX.Platform.Win, FMX.VirtualKeyboard;

type
 TWinTouchKeyboardService = class(TInterfacedObject,
  IFMXVirtualKeyboardService)
 private
  FInputPane: IInputPane;
  FInputPane2: IInputPane2;
  FVisible: Boolean;
  FTransient: Boolean;
  FFocusedForm: TCommonCustomForm;
  FFocusedControl: IControl;
  function PrepareInputPane(const AControl: TFmxObject): Boolean;
  function GetVirtualKeyboardState: TVirtualKeyboardStates;
  procedure SendState(Visible: Boolean);
  function StartTabTip: Boolean;
 public
  function ShowVirtualKeyboard(const AControl: TFmxObject): Boolean;
  function HideVirtualKeyboard: Boolean;
  procedure SetTransientState(Value: Boolean);
 end;

var
 TouchKeyboardService: IFMXVirtualKeyboardService;

function TWinTouchKeyboardService.PrepareInputPane(
 const AControl: TFmxObject): Boolean;
var Root: IRoot;
    Form: TCommonCustomForm;
    FormHandle: HWND;
begin
 Result := False;
 Form := nil;
 if AControl <> nil then begin
  Root := AControl.Root;
  if (Root <> nil) and (Root.GetObject is TCommonCustomForm) then
   Form := TCommonCustomForm(Root.GetObject);
 end;
 if Form = nil then Form := Application.MainForm;
 if Form = nil then exit;
 FFocusedForm := Form;
 FFocusedControl := Form.Focused;
 FormHandle := FormToHWND(Form);
 if FormHandle = 0 then exit;
 try
  FInputPane := TInputPane.Interop.GetForWindow(FormHandle, IInputPane);
  Result := Supports(FInputPane, IInputPane2, FInputPane2);
 except
  FInputPane := nil;
  FInputPane2 := nil;
 end;
end;

function TWinTouchKeyboardService.StartTabTip: Boolean;
var KeyboardPath: string;
begin
 KeyboardPath := GetEnvironmentVariable('CommonProgramFiles');
 if KeyboardPath <> '' then
  KeyboardPath := TPath.Combine(KeyboardPath,
   'microsoft shared\ink\TabTip.exe');
 Result := (KeyboardPath <> '') and TFile.Exists(KeyboardPath) and
  (ShellExecute(0, 'open', PChar(KeyboardPath), nil,
   PChar(ExtractFileDir(KeyboardPath)), SW_SHOWNOACTIVATE) > 32);
end;

procedure TWinTouchKeyboardService.SendState(Visible: Boolean);
begin
 TMessageManager.DefaultManager.SendMessage(Self,
  TVKStateChangeMessage.Create(Visible, TRect.Create(0, 0, 0, 0)), True);
end;

function TWinTouchKeyboardService.ShowVirtualKeyboard(
 const AControl: TFmxObject): Boolean;
begin
 Result := False;
 if FVisible then exit(True);
 if PrepareInputPane(AControl) then
  try
   Result := FInputPane2.TryShow;
  except
   Result := False;
  end;
 if not Result then begin
  StartTabTip;
  if PrepareInputPane(AControl) then
   try
    Result := FInputPane2.TryShow;
   except
    Result := False;
   end;
 end;
 FVisible := Result;
 if Result then SendState(True);
end;

function TWinTouchKeyboardService.HideVirtualKeyboard: Boolean;
begin
 if FTransient then exit(True);
 if (FFocusedForm <> nil) and (FFocusedControl <> nil) and
  (FFocusedForm.Focused = FFocusedControl) then exit(True);
 Result := False;
 if FInputPane2 <> nil then
  try
   Result := FInputPane2.TryHide;
  except
   Result := False;
  end;
 FVisible := False;
 FFocusedForm := nil;
 FFocusedControl := nil;
 SendState(False);
end;

procedure TWinTouchKeyboardService.SetTransientState(Value: Boolean);
begin
 FTransient := Value;
end;

function TWinTouchKeyboardService.GetVirtualKeyboardState:
 TVirtualKeyboardStates;
begin
 Result := [];
 if VKAutoShowMode = TVKAutoShowMode.Always then
  Include(Result, TVirtualKeyboardState.AutoShow);
 if FVisible then Include(Result, TVirtualKeyboardState.Visible);
 if FTransient then Include(Result, TVirtualKeyboardState.Transient);
end;

procedure InstallWinTouchKeyboardService;
var OldService: IFMXVirtualKeyboardService;
begin
 if TouchKeyboardService <> nil then exit;
 if not TOSVersion.Check(10) then exit;
 if TPlatformServices.Current.SupportsPlatformService(
  IFMXVirtualKeyboardService, OldService) then
  TPlatformServices.Current.RemovePlatformService(
   IFMXVirtualKeyboardService);
 TouchKeyboardService := TWinTouchKeyboardService.Create;
 TPlatformServices.Current.AddPlatformService(
  IFMXVirtualKeyboardService, TouchKeyboardService);
end;

{$ELSE}

procedure InstallWinTouchKeyboardService;
begin
end;

{$ENDIF}

end.
