unit ogcMouseSelector;

interface

uses System.Types, System.UITypes, System.Skia, ogcBasic, ogcMouseController, ogcSelectedObjects;

type
 TogsMouseSelector = class(TKeyMouseHook)
 private
  FObjects: TogsSelectedObjects;
  procedure ObjectsChanged(Sender: TObject);
  procedure DrawSelectedObjects(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF);
 public
  constructor Create; override;
  destructor Destroy; override;
  procedure Cancel; override;
  function HasVisibleTemp: Boolean; override;
  procedure DrawTemp(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF; Background: TAlphaColor); override;
  function MouseDown(const Event: TogsMouseEvent): TogsInputActions; override;
  property Objects: TogsSelectedObjects read FObjects;
 end;

implementation

uses ogcSkiaDrawer;

constructor TogsMouseSelector.Create;
begin
 inherited Create;
 FObjects := TogsSelectedObjects.Create(ObjectsChanged);
end;

destructor TogsMouseSelector.Destroy;
begin
 FObjects.Free;
 inherited Destroy;
end;

procedure TogsMouseSelector.Cancel;
begin
 FObjects.Clear;
 inherited Cancel;
end;

function TogsMouseSelector.HasVisibleTemp: Boolean;
begin
 Result := (FObjects.Count > 0) or inherited HasVisibleTemp;
end;

procedure TogsMouseSelector.ObjectsChanged(Sender: TObject);
begin
 if (Context <> nil) and Context.Active then Context.RequestRedraw;
end;

function TogsMouseSelector.MouseDown(const Event: TogsMouseEvent): TogsInputActions;
var Params: TCaptureRec;
    Geometry: TogsGeometry;
begin
 Result := inherited MouseDown(Event);
 if not Event.HasButton or (Event.Button <> TMouseButton.mbLeft) then exit;
 Params := CRClearParams([ckPoint, ckLine, ckPolygon]);
 if not SelectByPoint(Event, Params) or (Params.resObject = nil) then exit;
 Geometry := TogsGeometry(Params.resObject);
 FObjects.Toggle(Geometry, Params);
 Result := Result + [iaHandled, iaRedraw];
end;

procedure TogsMouseSelector.DrawSelectedObjects(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF);
var Drawer: TogsSkiaDrawer;
    Geometry: TogsGeometry;
    WasSelected: Boolean;
    I: Integer;
begin
 if (Canvas = nil) or (Selector = nil) or not (Selector.ogsDrawer is TogsSkiaDrawer) then exit;
 Drawer := TogsSkiaDrawer(Selector.ogsDrawer);
 Drawer.BeginFrame(Canvas, Dest);
 try
  for I := 0 to FObjects.Count - 1 do begin
   Geometry := FObjects[I];
   WasSelected := Geometry.Selected;
   Geometry.Selected := True;
   try
    Geometry.Draw(Drawer);
    Geometry.DrawPoint(Drawer);
   finally
    Geometry.Selected := WasSelected;
   end;
  end;
 finally
  Drawer.EndFrame;
 end;
end;

procedure TogsMouseSelector.DrawTemp(const Canvas: ISkCanvas; Selector: TogsSelector; const Dest: TRectF; Background: TAlphaColor);
begin
 DrawSelectedObjects(Canvas, Selector, Dest);
 inherited DrawTemp(Canvas, Selector, Dest, Background);
end;

end.
