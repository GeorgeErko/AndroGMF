unit objMouseDendro;

interface

uses System.SysUtils, EcDot, EcLot, objTopo32, TextManager;

type
 // Точка действительна во время вызова редактора. Пустой номер означает отмену.
 // Apply переносит поля подтвержденной строки в точку перед ее вставкой.
 TDendroPointDone = reference to procedure(const Number: String; const Apply: TProc<TPointDot>);
 TDendroPointEditor = procedure(Sender: TObject; Draft: TPointDot; const Done: TDendroPointDone) of object;
 TDendroNextNumber = function: String of object;
 TDendroPlantInserted = procedure(Sender: TObject; const Number: String) of object;

 TMouseDendro = class(TMouseTopo)
  private
   function SetPlantNumber(APoint: TPointDot; const Number: String; const Apply: TProc<TPointDot>): Boolean;
  protected
   procedure EditPointAttributes(HasText: Boolean; const Done: TTextsDone); override;
   procedure LineInserted(Lot: TLot); override;
  public
   OnEditPoint: TDendroPointEditor;
   OnPlantInserted: TDendroPlantInserted;
   OnNextGroupNumber: TDendroNextNumber;
   GroupSign: Integer;
   function InsertPoint(PD: TPointDot): Boolean; override;
 end;

implementation

uses System.Classes, WpTwigs, WpTForm2, FMX.Dialogs, FrameDendro;

function TMouseDendro.SetPlantNumber(APoint: TPointDot; const Number: String; const Apply: TProc<TPointDot>): Boolean;
var Value: AnsiString;
begin
 Value := AnsiString(Trim(Number));
 Result := (Value <> '') and APoint.TextManager.SetAttrValue('№ растения', Value);
 if not Result then exit;
 APoint.SetProperty('*Тип (ОГХ)', 'Деревья/Кустарники');
 case APoint.GetZnak of
  34, 40, 97: begin
   APoint.SetProperty('*Количество, шт.', '1');
   APoint.SetProperty(PerechetkaPropertyName('*Количество, шт.'), '1');
  end;
  98: APoint.TextManager.SetAttrValue('NAME', 'ГК');
  99: APoint.TextManager.SetAttrValue('NAME', 'ГД');
 end;
 if Assigned(Apply) then Apply(APoint);
 APoint.SetProperty('*№Растения', Value);
 APoint.SetProperty(PerechetkaPropertyName('*№Растения'), Value);
 APoint.TextManager.UpdateText;
end;

procedure TMouseDendro.EditPointAttributes(HasText: Boolean; const Done: TTextsDone);
var AliveFlag: IAliveFlag;
    Completed: Boolean;
begin
 if not HasText or not Assigned(OnEditPoint) then begin
  Done(False);
  exit;
 end;
 AliveFlag := FAlive;
 Completed := False;
 OnEditPoint(Self, Point,
  procedure(const Number: String; const Apply: TProc<TPointDot>)
  begin
   if not AliveFlag.Alive or Completed then exit;
   Completed := True;
   Done(SetPlantNumber(Point, Number, Apply));
  end);
end;

function TMouseDendro.InsertPoint(PD: TPointDot): Boolean;
var Number: String;
    AliveFlag: IAliveFlag;
begin
 Result := inherited InsertPoint(PD);
 if not Result or not Assigned(OnPlantInserted) then exit;
 Number := Trim(String(PD.GetProperty(PerechetkaPropertyName('*№Растения'))));
 if Number = '' then exit;
 AliveFlag := FAlive;
 TThread.ForceQueue(nil,
  procedure
  begin
   if not AliveFlag.Alive then exit;
   if Assigned(OnPlantInserted) then OnPlantInserted(Self, Number);
  end);
end;

procedure TMouseDendro.LineInserted(Lot: TLot);
var Origin: TDot;
    Marker: TPointDot;
    Number: String;
begin
 if not Assigned(OnNextGroupNumber) then exit;
 Number := OnNextGroupNumber();
 Origin := Lot.GetTwig(Twigs.Twigs, 0).Coord[0];
 Marker := NewPoint(Origin.XDot, Origin.YDot);
 try
  Marker.SetProperty('Знак', AnsiString(IntToStr(GroupSign)));
  if PreparePointText(Marker) and SetPlantNumber(Marker, Number, nil) and InsertPoint(Marker) then begin
   Marker := nil;
   Lot.SetProperty('*Тип (ОГХ)', 'Деревья/Кустарники');
   Lot.SetProperty('*№Растения', AnsiString(Number));
   Lot.SetProperty(PerechetkaPropertyName('*№Растения'), AnsiString(Number));
  end else
   FMX.Dialogs.ShowMessage('Линия построена, но установить номерной знак группы не удалось.');
 finally
  Marker.Free;
 end;
end;

end.
