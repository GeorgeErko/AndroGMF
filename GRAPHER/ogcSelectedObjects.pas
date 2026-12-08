unit ogcSelectedObjects;

interface

uses System.SysUtils, System.Classes, System.Generics.Collections, ogcBasic;

type
 TogsSelectedItem = class
 private
  FGeometry: TogsGeometry;
  FCapture: TCaptureRec;
 public
  constructor Create(AGeometry: TogsGeometry; const ACapture: TCaptureRec);
  property Geometry: TogsGeometry read FGeometry;
  property Capture: TCaptureRec read FCapture;
 end;

 TogsSelectedObjects = class
 private
  FItems: TObjectList<TogsSelectedItem>;
  FOnChanged: TNotifyEvent;
  FUpdateCount: Integer;
  FChanged: Boolean;
  function GetCount: Integer;
  function GetGeometry(Index: Integer): TogsGeometry;
  function GetCapture(Index: Integer): TCaptureRec;
  procedure Changed;
 public
  constructor Create(AOnChanged: TNotifyEvent);
  destructor Destroy; override;
  procedure BeginUpdate;
  procedure EndUpdate;
  function IndexOf(AGeometry: TogsGeometry): Integer;
  function Contains(AGeometry: TogsGeometry): Boolean;
  function Add(AGeometry: TogsGeometry; const ACapture: TCaptureRec): Integer;
  function Remove(AGeometry: TogsGeometry): Boolean;
  function Toggle(AGeometry: TogsGeometry; const ACapture: TCaptureRec): Boolean;
  procedure Clear;
  property Count: Integer read GetCount;
  property Geometry[Index: Integer]: TogsGeometry read GetGeometry; default;
  property Capture[Index: Integer]: TCaptureRec read GetCapture;
  property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
 end;

implementation

{ TogsSelectedItem }

constructor TogsSelectedItem.Create(AGeometry: TogsGeometry; const ACapture: TCaptureRec);
begin
 inherited Create;
 FGeometry := AGeometry;
 FCapture := ACapture;
end;

{ TogsSelectedObjects }

constructor TogsSelectedObjects.Create(AOnChanged: TNotifyEvent);
begin
 inherited Create;
 FOnChanged := AOnChanged;
 FItems := TObjectList<TogsSelectedItem>.Create(True);
end;

destructor TogsSelectedObjects.Destroy;
begin
 FOnChanged := nil;
 FItems.Free;
 inherited Destroy;
end;

procedure TogsSelectedObjects.BeginUpdate;
begin
 Inc(FUpdateCount);
end;

procedure TogsSelectedObjects.EndUpdate;
begin
 if FUpdateCount = 0 then
  raise EInvalidOpException.Create('TogsSelectedObjects.EndUpdate without BeginUpdate');
 Dec(FUpdateCount);
 if (FUpdateCount = 0) and FChanged then begin
  FChanged := False;
  if Assigned(FOnChanged) then FOnChanged(Self);
 end;
end;

procedure TogsSelectedObjects.Changed;
begin
 if FUpdateCount > 0 then begin
  FChanged := True;
  exit;
 end;
 if Assigned(FOnChanged) then FOnChanged(Self);
end;

function TogsSelectedObjects.GetCount: Integer;
begin
 Result := FItems.Count;
end;

function TogsSelectedObjects.GetGeometry(Index: Integer): TogsGeometry;
begin
 Result := FItems[Index].Geometry;
end;

function TogsSelectedObjects.GetCapture(Index: Integer): TCaptureRec;
begin
 Result := FItems[Index].Capture;
end;

function TogsSelectedObjects.IndexOf(AGeometry: TogsGeometry): Integer;
var I: Integer;
begin
 for I := 0 to FItems.Count - 1 do
  if FItems[I].Geometry = AGeometry then exit(I);
 Result := -1;
end;

function TogsSelectedObjects.Contains(AGeometry: TogsGeometry): Boolean;
begin
 Result := IndexOf(AGeometry) >= 0;
end;

function TogsSelectedObjects.Add(AGeometry: TogsGeometry; const ACapture: TCaptureRec): Integer;
begin
 if AGeometry = nil then
  raise EArgumentNilException.Create('AGeometry');
 Result := IndexOf(AGeometry);
 if Result >= 0 then exit;
 Result := FItems.Add(TogsSelectedItem.Create(AGeometry, ACapture));
 Changed;
end;

function TogsSelectedObjects.Remove(AGeometry: TogsGeometry): Boolean;
var Index: Integer;
begin
 Index := IndexOf(AGeometry);
 Result := Index >= 0;
 if not Result then exit;
 FItems.Delete(Index);
 Changed;
end;

function TogsSelectedObjects.Toggle(AGeometry: TogsGeometry; const ACapture: TCaptureRec): Boolean;
begin
 if Contains(AGeometry) then begin
  Remove(AGeometry);
  Result := False;
 end else begin
  Add(AGeometry, ACapture);
  Result := True;
 end;
end;

procedure TogsSelectedObjects.Clear;
begin
 if FItems.Count = 0 then exit;
 FItems.Clear;
 Changed;
end;

end.
