unit GrapherMarkerProbe;

interface

uses System.SysUtils, System.UITypes, System.Math, ogcBasic, ogcMouseController, ogcMouseMarker;

type
 TMarkerProbeHook = class(TKeyMouseHook)
 private
  FCursor, FFixed: TogsMouseMarker;
  FStyle: TogsMarkerStyle;
 public
  constructor Create; override;
  procedure Activate; override;
  function MouseMove(const Event: TogsMouseEvent): TogsInputActions; override;
  function MouseDown(const Event: TogsMouseEvent): TogsInputActions; override;
  function KeyDown(const Event: TogsKeyEvent): TogsInputActions; override;
 end;

procedure RunGrapherMarkerTests;

implementation

uses Writer;

constructor TMarkerProbeHook.Create;
begin
 inherited Create;
 FStyle := TogsMarkerStyle.Default;
 FCursor := Markers.Add;
 FFixed := Markers.Add;
end;

procedure TMarkerProbeHook.Activate;
begin
 inherited Activate;
 Context.Status := 'Markers: gray cursor, red point, blue line, magenta polygon, left click pin, right click hide, Esc cancel';
end;

function TMarkerProbeHook.MouseMove(const Event: TogsMouseEvent): TogsInputActions;
var Params: TCaptureRec;
    Style: TogsMarkerStyle;
begin
 Result := [];
 if not Event.WorldValid then begin
  FCursor.Remove;
  exit;
 end;
 Style := FStyle;
 Style.Color := TAlphaColors.Gray;
 FCursor.AssignStyle(Style);
 FCursor.Move(Event.WorldPos.X, Event.WorldPos.Y, FCursor.Angle);
 Params := CRClearParams([ckPoint, ckLine, ckPolygon]);
 if SelectByPoint(Event, Params) and Params.resPointValid then begin
  Style := FStyle;
  case Params.resCaptureOf of
   ckPoint: begin
    Style.Kind := mkDiagCross;
    Style.Color := TAlphaColors.Red;
   end;
   ckLine: begin
    Style.Kind := mkMarker;
    Style.Color := TAlphaColors.Blue;
   end;
   ckSinglePolygon, ckPolygon, ckMultiPolygon: begin
    Style.Kind := mkRect;
    Style.Color := TAlphaColors.Fuchsia;
   end;
  end;
  FCursor.AssignStyle(Style);
  FCursor.Move(Params.resX, Params.resY, FCursor.Angle);
 end;
end;

function TMarkerProbeHook.MouseDown(const Event: TogsMouseEvent): TogsInputActions;
var Style: TogsMarkerStyle;
begin
 Result := [];
 if Event.Button = TMouseButton.mbRight then begin
  Markers.RemoveAll;
  exit([iaHandled]);
 end;
 if (Event.Button = TMouseButton.mbLeft) and FCursor.Visible then begin
  Style := FStyle;
  Style.Color := TAlphaColors.Lime;
  FFixed.AssignStyle(Style);
  FFixed.Move(FCursor.X, FCursor.Y, FCursor.Angle);
  WriteIn([Format('Marker pinned: X=%.3f Y=%.3f size=%.0f kind=%d', [FFixed.X, FFixed.Y, FFixed.Style.Size, Ord(FFixed.Style.Kind)])]);
  Result := [iaHandled];
 end;
end;

function TMarkerProbeHook.KeyDown(const Event: TogsKeyEvent): TogsInputActions;
var Digit: Integer;
begin
 Result := [];
 if Event.Key = 27 then
  exit([iaHandled, iaCancel]);
 Digit := 0;
 if CharInSet(Event.KeyChar, ['1'..'7']) then
  Digit := Ord(Event.KeyChar) - Ord('0')
 else if (Event.Key >= Ord('1')) and (Event.Key <= Ord('7')) then
  Digit := Event.Key - Ord('0');
 if Digit <> 0 then
  FStyle.Kind := TogsMarkerKind(Digit - 1)
 else if Event.KeyChar = '+' then
  FStyle.Size := FStyle.Size + 2
 else if Event.KeyChar = '-' then
  FStyle.Size := Max(2, FStyle.Size - 2)
 else if (Event.Key = 32) or (Event.KeyChar = ' ') then begin
  FStyle.Rotation := True;
  FCursor.Move(FCursor.X, FCursor.Y, FCursor.Angle + Pi / 8);
 end else
  exit;
 FCursor.AssignStyle(FStyle);
 WriteIn([Format('Marker style: kind=%d size=%.0f angle=%.3f', [Ord(FStyle.Kind), FStyle.Size, FCursor.Angle])]);
 Result := [iaHandled];
end;

procedure RunGrapherMarkerTests;
var Before, After: TogsMarkerDiagnostics;
    Marker: TogsMouseMarker;
    Style: TogsMarkerStyle;
    Controller: TogsMouseController;
    Params: TCaptureRec;
    I: Integer;
begin
 Params := CRClearParams([ckPoint, ckLine]);
 if Params.resPointValid then
  raise Exception.Create('Marker test FAIL: cleared capture result');
 Params.SetCapPoint(10, 20);
 if Params.resPointValid then
  raise Exception.Create('Marker test FAIL: input point changed result state');
 Params.SetResultPoint(30, 40);
 if not Params.resPointValid or (Params.resX <> 30) or (Params.resY <> 40) then
  raise Exception.Create('Marker test FAIL: capture result point');
 Before := TogsMouseMarkers.Diagnostics;
 Marker := TogsMouseMarker.Create(nil);
 try
  if Marker.Visible then
   raise Exception.Create('Marker test FAIL: initial visibility');
  for I := Ord(Low(TogsMarkerKind)) to Ord(High(TogsMarkerKind)) do begin
   Style := TogsMarkerStyle.Default;
   Style.Kind := TogsMarkerKind(I);
   Marker.AssignStyle(Style);
   Marker.Move(123456789.123, -987654321.456, Pi / 4);
   if not Marker.Visible or (Abs(Marker.X - 123456789.123) > 0.000001) then
    raise Exception.Create('Marker test FAIL: move/precision');
   Marker.Resize(24);
   if Marker.Style.Size <> 24 then
    raise Exception.Create('Marker test FAIL: resize');
   Marker.Remove;
   Marker.Remove;
   if Marker.Visible then
    raise Exception.Create('Marker test FAIL: remove');
  end;
 finally
  Marker.Free;
 end;
 Controller := TogsMouseController.Create(nil);
 try
  for I := 1 to 1000 do
   Controller.SetHook(TMarkerProbeHook.Create);
 finally
  Controller.Free;
 end;
 After := TogsMouseMarkers.Diagnostics;
 if (After.Alive <> Before.Alive) or (After.Created - Before.Created <> 2001) or (After.Destroyed - Before.Destroyed <> 2001) then
  raise Exception.Create('Marker test FAIL: ownership balance');
 WriteIn(['Marker test PASS: capture result, 7 styles, move/remove/resize, 1000 hooks, 2001 markers released']);
end;

end.
