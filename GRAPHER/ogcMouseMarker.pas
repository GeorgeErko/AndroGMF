unit ogcMouseMarker;

interface

uses System.Classes, System.Types, System.UITypes, System.Math, System.Generics.Collections, System.Skia, ogcBasic;

type
 TogsMarkerKind = (mkCross, mkDiagCross, mkRect, mkTriangle, mkInvTriangle, mkDoubleTriangle, mkMarker);

 TogsMarkerStyle = record
  Kind: TogsMarkerKind;
  Color: TAlphaColor;
  Size: Single;
  Width: Single;
  Rotation: Boolean;
  class function Default: TogsMarkerStyle; static;
 end;

 TogsMarkerDiagnostics = record
  Created: Int64;
  Destroyed: Int64;
  Alive: Int64;
 end;

 TogsMouseMarker = class
 private
  FX, FY, FAngle: Double;
  FVisible: Boolean;
  FStyle: TogsMarkerStyle;
  FOnChanged: TNotifyEvent;
  procedure Changed;
 public
  constructor Create(AOnChanged: TNotifyEvent);
  destructor Destroy; override;
  procedure AssignStyle(const Value: TogsMarkerStyle);
  procedure Move(X, Y: Double; Angle: Double = 0);
  procedure Remove;
  procedure Resize(Size: Single);
  procedure Draw(const Canvas: ISkCanvas; const ScreenPoint: TPointF; Background: TAlphaColor);
  property X: Double read FX;
  property Y: Double read FY;
  property Angle: Double read FAngle;
  property Visible: Boolean read FVisible;
  property Style: TogsMarkerStyle read FStyle;
 end;

 TogsMouseMarkers = class
 private
  FItems: TObjectList<TogsMouseMarker>;
  FOnChanged: TNotifyEvent;
 public
  constructor Create(AOnChanged: TNotifyEvent);
  destructor Destroy; override;
  function Add: TogsMouseMarker;
  procedure RemoveAll;
  function HasVisible: Boolean;
  procedure Draw(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF; Background: TAlphaColor);
  class function Diagnostics: TogsMarkerDiagnostics; static;
 end;

implementation

var GMarkerDiagnostics: TogsMarkerDiagnostics;

class function TogsMarkerStyle.Default: TogsMarkerStyle;
begin
 Result.Kind := mkDiagCross;
 Result.Color := TAlphaColors.Red;
 Result.Size := 20;
 Result.Width := 2;
 Result.Rotation := False;
end;

constructor TogsMouseMarker.Create(AOnChanged: TNotifyEvent);
begin
 inherited Create;
 FOnChanged := AOnChanged;
 FStyle := TogsMarkerStyle.Default;
 Inc(GMarkerDiagnostics.Created);
 Inc(GMarkerDiagnostics.Alive);
end;

destructor TogsMouseMarker.Destroy;
begin
 Inc(GMarkerDiagnostics.Destroyed);
 Dec(GMarkerDiagnostics.Alive);
 inherited Destroy;
end;

procedure TogsMouseMarker.Changed;
begin
 if Assigned(FOnChanged) then
  FOnChanged(Self);
end;

procedure TogsMouseMarker.AssignStyle(const Value: TogsMarkerStyle);
begin
 FStyle := Value;
 FStyle.Size := Max(2, FStyle.Size);
 FStyle.Width := Max(1, FStyle.Width);
 Changed;
end;

procedure TogsMouseMarker.Move(X, Y: Double; Angle: Double = 0);
begin
 FX := X;
 FY := Y;
 FAngle := Angle;
 FVisible := True;
 Changed;
end;

procedure TogsMouseMarker.Remove;
begin
 if not FVisible then
  exit;
 FVisible := False;
 Changed;
end;

procedure TogsMouseMarker.Resize(Size: Single);
begin
 FStyle.Size := Max(2, Size);
 Changed;
end;

procedure TogsMouseMarker.Draw(const Canvas: ISkCanvas; const ScreenPoint: TPointF; Background: TAlphaColor);
var Paint: ISkPaint;
    R: Single;
begin
 if not FVisible or (Canvas = nil) then
  exit;
 R := FStyle.Size * 0.5;
 Paint := TSkPaint.Create(TSkPaintStyle.Stroke);
 Paint.AntiAlias := True;
 Paint.StrokeWidth := FStyle.Width;
 Paint.Color := FStyle.Color;
// Цвет подготовлен для Difference-слоя, как в mpMarker.
 if Background <> TAlphaColors.Black then
  Paint.Color := $FF000000 or (not FStyle.Color and $00FFFFFF);
 Canvas.Save;
 try
  Canvas.Translate(ScreenPoint.X, ScreenPoint.Y);
  if FStyle.Rotation then
   Canvas.Rotate(RadToDeg(FAngle));
  case FStyle.Kind of
   mkCross: begin
    Canvas.DrawLine(-R, 0, R, 0, Paint);
    Canvas.DrawLine(0, -R, 0, R, Paint);
   end;
   mkDiagCross: begin
    Canvas.DrawLine(-R, -R, R, R, Paint);
    Canvas.DrawLine(R, -R, -R, R, Paint);
   end;
   mkRect: Canvas.DrawRect(RectF(-R, -R, R, R), Paint);
   mkTriangle: begin
    Canvas.DrawLine(0, -R, R, R, Paint);
    Canvas.DrawLine(R, R, -R, R, Paint);
    Canvas.DrawLine(-R, R, 0, -R, Paint);
   end;
   mkInvTriangle: begin
    Canvas.DrawLine(0, R, -R, -R, Paint);
    Canvas.DrawLine(-R, -R, R, -R, Paint);
    Canvas.DrawLine(R, -R, 0, R, Paint);
   end;
   mkDoubleTriangle: begin
    Canvas.DrawLine(0, 0, -R / 2, -R, Paint);
    Canvas.DrawLine(-R / 2, -R, R / 2, -R, Paint);
    Canvas.DrawLine(R / 2, -R, 0, 0, Paint);
    Canvas.DrawLine(0, 0, R / 2, R, Paint);
    Canvas.DrawLine(R / 2, R, -R / 2, R, Paint);
    Canvas.DrawLine(-R / 2, R, 0, 0, Paint);
   end;
   mkMarker: begin
    Canvas.DrawLine(-R, 0, -R / 2, 0, Paint);
    Canvas.DrawLine(R / 2, 0, R, 0, Paint);
    Canvas.DrawLine(0, -R, 0, -R / 2, Paint);
    Canvas.DrawLine(0, R / 2, 0, R, Paint);
   end;
  end;
 finally
  Canvas.Restore;
 end;
end;

constructor TogsMouseMarkers.Create(AOnChanged: TNotifyEvent);
begin
 inherited Create;
 FOnChanged := AOnChanged;
 FItems := TObjectList<TogsMouseMarker>.Create(True);
end;

destructor TogsMouseMarkers.Destroy;
begin
 FItems.Free;
 inherited Destroy;
end;

function TogsMouseMarkers.Add: TogsMouseMarker;
begin
 Result := TogsMouseMarker.Create(FOnChanged);
 FItems.Add(Result);
end;

procedure TogsMouseMarkers.RemoveAll;
var Marker: TogsMouseMarker;
begin
 for Marker in FItems do
  Marker.Remove;
end;

function TogsMouseMarkers.HasVisible: Boolean;
var Marker: TogsMouseMarker;
begin
 for Marker in FItems do
  if Marker.Visible then
   exit(True);
 Result := False;
end;

procedure TogsMouseMarkers.Draw(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF; Background: TAlphaColor);
var Marker: TogsMouseMarker;
begin
 if (Canvas = nil) or (Selector = nil) then
  exit;
 for Marker in FItems do
  if Marker.Visible then
   Marker.Draw(Canvas, PointF(Dest.Left + Selector.XPix(Marker.X), Dest.Top + Selector.YPix(Marker.Y)), Background);
end;

class function TogsMouseMarkers.Diagnostics: TogsMarkerDiagnostics;
begin
 Result := GMarkerDiagnostics;
end;

end.
