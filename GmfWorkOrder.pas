unit GmfWorkOrder;

interface

uses System.SysUtils, System.Generics.Collections, WPTForm2;

type
 TWorkOrderPoint = record
  Id: TGUID;
  Sign: Integer;
  LayerId: Double;
  X, Y, Angle: Double;
  Attributes: String;
  Described: Boolean;
  Deleted: Boolean;
 end;

 TWorkOrderCounts = record
  Points, Lines, Areas, Labels: Integer;
 end;

 TWorkOrderSnapshot = record
  Counts: TWorkOrderCounts;
  Plants: TArray<TWorkOrderPoint>;
  class function Capture(Map: TForm2): TWorkOrderSnapshot; static;
 end;

 TWorkOrderSave = record
  SavedAt: TDateTime;
  Counts: TWorkOrderCounts;
  Added, Described, Corrected: Integer;
  class function Compare(const Initial, Current: TWorkOrderSnapshot;
   FirstDescriptions: TDictionary<TGUID, String>;
   AddedPlants: TDictionary<TGUID, TWorkOrderPoint>; SavedAt: TDateTime): TWorkOrderSave; static;
 end;

procedure WriteWorkOrder(const FileName, MapName: String; OpenedAt: TDateTime;
 const Initial: TWorkOrderCounts; const Saves: TArray<TWorkOrderSave>);

implementation

uses System.Classes, System.Types, System.UITypes, System.Skia, System.IOUtils,
 EcDot, EcDot2, EcLot, ECText, TwgColle, newProperties;

const
 PlantSigns = [28, 34, 40, 95, 97, 98, 99, 103, 201];

class function TWorkOrderSnapshot.Capture(Map: TForm2): TWorkOrderSnapshot;
var
 I: Integer;
 J: Integer;
 Kind: Byte;
 Obj: TObject;
 Point: TPointDot;
 Lot: TLot;
 Prop: TProperty;
 Value: String;
 State: TWorkOrderPoint;
 Plants: TList<TWorkOrderPoint>;
 Attributes: TStringList;
begin
 Result := Default(TWorkOrderSnapshot);
 if (Map = nil) or (Map.Twigs = nil) then exit;
 Plants := TList<TWorkOrderPoint>.Create;
 try
  Attributes := TStringList.Create;
  try
   Attributes.Sorted := True;
   Attributes.CaseSensitive := True;
   Attributes.Duplicates := dupAccept;
   //
   for I := 0 to Map.Twigs.LotsLarge.Count - 1 do begin
    Lot := Map.Twigs.LotsLarge[I];
    if (Lot = nil) or (Lot.Closed = 0) or (Lot.TypeLot = 254) then continue;
    if Lot.TypeLot = 1 then Inc(Result.Counts.Lines)
    else Inc(Result.Counts.Areas);
   end;
   //
   for I := 0 to Map.Twigs.AnyLarge.Count - 1 do begin
    Obj := Map.Twigs.AAt(I, Kind);
    if (Obj is TDotText) or (Kind = TWG_Font) then begin
     Inc(Result.Counts.Labels);
     continue;
    end;
    if (Kind <> TWG_Point) or not (Obj is TPointDot) then continue;
    Point := TPointDot(Obj);
    Inc(Result.Counts.Points);
    if not (Point.What in PlantSigns) then continue;
    State := Default(TWorkOrderPoint);
    State.Id := Point.GUID;
    State.Sign := Point.What;
    State.LayerId := Point.Code;
    State.X := Point.XDot;
    State.Y := Point.YDot;
    State.Angle := Point.Ugol;
    State.Deleted := Point.GetProperty('#Статус') = 'Удаление';
    Attributes.Clear;
    if Point.Properties <> nil then
     for J := 0 to Point.Properties.Count - 1 do begin
      Prop := Point.Properties[J];
      if (Prop = nil) or (Prop.PropValue = nil) or
         (Pos('*', Prop.PropName) <> 1) then continue;
      Value := Trim(String(Prop.PropValue.Value));
      if (Value = '') or (Value = '-') or (Value = String(propNULL)) then continue;
      Attributes.Add(IntToStr(Length(Prop.PropName)) + ':' + String(Prop.PropName) +
       IntToStr(Length(Value)) + ':' + Value);
      if Prop.PropName <> '*Тип (ОГХ)' then State.Described := True;
     end;
    State.Attributes := Attributes.Text;
    Plants.Add(State);
   end;
   Result.Plants := Plants.ToArray;
  finally
   Attributes.Free;
  end;
 finally
  Plants.Free;
 end;
end;

class function TWorkOrderSave.Compare(const Initial, Current: TWorkOrderSnapshot;
 FirstDescriptions: TDictionary<TGUID, String>;
 AddedPlants: TDictionary<TGUID, TWorkOrderPoint>; SavedAt: TDateTime): TWorkOrderSave;
var
 OldPoint: TWorkOrderPoint;
 NewPoint: TWorkOrderPoint;
 Remaining: TDictionary<TGUID, TWorkOrderPoint>;
 FirstDescription: Boolean;
 AddedThisSession: Boolean;
 DescribedAttributes: String;
begin
 Result := Default(TWorkOrderSave);
 Result.SavedAt := SavedAt;
 Result.Counts := Current.Counts;
 Remaining := TDictionary<TGUID, TWorkOrderPoint>.Create;
 try
  for OldPoint in Initial.Plants do Remaining.AddOrSetValue(OldPoint.Id, OldPoint);
  for OldPoint in AddedPlants.Values do Remaining.AddOrSetValue(OldPoint.Id, OldPoint);
  for NewPoint in Current.Plants do begin
   if not Remaining.TryGetValue(NewPoint.Id, OldPoint) then begin
    if not NewPoint.Deleted then begin
     AddedPlants.AddOrSetValue(NewPoint.Id, NewPoint);
     Inc(Result.Added);
     if NewPoint.Described then begin
      Inc(Result.Described);
      if not FirstDescriptions.TryGetValue(NewPoint.Id, DescribedAttributes) then
       FirstDescriptions.Add(NewPoint.Id, NewPoint.Attributes)
      else if DescribedAttributes <> NewPoint.Attributes then Inc(Result.Corrected);
     end;
    end;
    continue;
   end;
   Remaining.Remove(NewPoint.Id);
   AddedThisSession := AddedPlants.ContainsKey(NewPoint.Id);
   if AddedThisSession and not NewPoint.Deleted then Inc(Result.Added);
   FirstDescription := (AddedThisSession or not OldPoint.Described) and
    NewPoint.Described and not NewPoint.Deleted;
   if FirstDescription then begin
    Inc(Result.Described);
    if not FirstDescriptions.TryGetValue(NewPoint.Id, DescribedAttributes) then
     FirstDescriptions.Add(NewPoint.Id, NewPoint.Attributes);
   end;
   if (OldPoint.Deleted <> NewPoint.Deleted) or
      (OldPoint.Sign <> NewPoint.Sign) or (OldPoint.LayerId <> NewPoint.LayerId) or
      (OldPoint.X <> NewPoint.X) or (OldPoint.Y <> NewPoint.Y) or (OldPoint.Angle <> NewPoint.Angle) or
      ((OldPoint.Attributes <> NewPoint.Attributes) and not FirstDescription) or
      (FirstDescription and FirstDescriptions.TryGetValue(NewPoint.Id, DescribedAttributes) and
       (DescribedAttributes <> NewPoint.Attributes)) then
    Inc(Result.Corrected);
  end;
  for OldPoint in Remaining.Values do
   if not OldPoint.Deleted then Inc(Result.Corrected);
 finally
  Remaining.Free;
 end;
end;

procedure WriteWorkOrder(const FileName, MapName: String; OpenedAt: TDateTime;
 const Initial: TWorkOrderCounts; const Saves: TArray<TWorkOrderSave>);
const
 PageWidth = 841.89;
 PageHeight = 595.28;
 DateFormat = 'dd.mm.yyyy hh:nn:ss';
var
 Stream: TFileStream;
 Doc: ISkDocument;
 Canvas: ISkCanvas;
 Paint: ISkPaint;
 Font: ISkFont;
 TitleFont: ISkFont;
 Typeface: ISkTypeface;
 Item: TWorkOrderSave;
 TempName: String;
 BackupName: String;
 TempId: TGUID;
 I: Integer;
 //
 procedure DrawText(const Text: String; X, Y: Single);
 begin
  Canvas.DrawSimpleText(Text, X, Y, Font, Paint);
 end;
 //
 procedure DrawRow(const Work, Element: String; Quantity: Integer; Y: Single);
 begin
  DrawText(Work, 42, Y);
  DrawText(Element, 345, Y);
  DrawText(IntToStr(Quantity), 710, Y);
 end;
begin
 CreateGUID(TempId);
 TempName := FileName + '.' + GUIDToString(TempId) + '.tmp';
 BackupName := TempName + '.bak';
 try
  Stream := TFileStream.Create(TempName, fmCreate);
  try
   Doc := TSkDocument.MakePDF(Stream);
   if Doc = nil then raise EWriteError.Create('Не удалось создать PDF наряда');
   Typeface := TSkTypeface.MakeFromName('Segoe UI', TSkFontStyle.Normal);
   if Typeface = nil then Typeface := TSkTypeface.MakeFromName('Roboto', TSkFontStyle.Normal);
   Font := TSkFont.Create(Typeface, 12);
   TitleFont := TSkFont.Create(Typeface, 21);
   Paint := TSkPaint.Create;
   Paint.AntiAlias := True;
   for I := 0 to High(Saves) do begin
    Item := Saves[I];
    Canvas := Doc.BeginPage(PageWidth, PageHeight);
    if Canvas = nil then raise EWriteError.Create('Не удалось создать страницу наряда');
    try
     Canvas.Clear(TAlphaColors.White);
     Paint.Color := $FF225E49;
     Canvas.DrawSimpleText('Наряд на работы с зелёными насаждениями', 36, 52, TitleFont, Paint);
     Paint.Color := $FF25362F;
     DrawText('Объект  ' + MapName, 36, 84);
     DrawText('Начало работ  ' + FormatDateTime(DateFormat, OpenedAt), 36, 106);
     DrawText('Сохранение ' + IntToStr(I + 1) + '  ' +
      FormatDateTime(DateFormat, Item.SavedAt), 410, 106);
     DrawText('Элементы карты', 36, 154);
     DrawText('При открытии', 510, 154);
     DrawText('При сохранении', 680, 154);
     DrawText('Точечные', 42, 181);
     DrawText('Линейные', 42, 205);
     DrawText('Площадные', 42, 229);
     DrawText('Подписи', 42, 253);
     DrawText(IntToStr(Initial.Points), 510, 181);
     DrawText(IntToStr(Initial.Lines), 510, 205);
     DrawText(IntToStr(Initial.Areas), 510, 229);
     DrawText(IntToStr(Initial.Labels), 510, 253);
     DrawText(IntToStr(Item.Counts.Points), 680, 181);
     DrawText(IntToStr(Item.Counts.Lines), 680, 205);
     DrawText(IntToStr(Item.Counts.Areas), 680, 229);
     DrawText(IntToStr(Item.Counts.Labels), 680, 253);
     //
     Paint.Color := $FF225E49;
     Canvas.DrawRect(TRectF.Create(36, 284, 806, 308), Paint);
     Paint.Color := TAlphaColors.White;
     DrawText('Вид работ', 42, 301);
     DrawText('Тип', 345, 301);
     DrawText('Количество', 680, 301);
     Paint.Color := $FF25362F;
     DrawRow('Оценка качества ЦГ¹', 'Точечные элементы', Initial.Points, 333);
     DrawRow('Оценка качества ЦГ¹', 'Линейные элементы', Initial.Lines, 357);
     DrawRow('Нанесение ЗН', 'Точечные элементы', Item.Added, 381);
     DrawRow('Описание ЗН', 'Точечные элементы', Item.Described, 405);
     DrawRow('Корректировка ЗН', 'Точечные элементы', Item.Corrected, 429);
     DrawText('¹ Количество элементов при открытии объекта.', 42, 465);
    finally
     Canvas := nil;
     Doc.EndPage;
    end;
   end;
   Doc.Close;
  finally
   Doc := nil;
   Stream.Free;
  end;
  if TFile.Exists(FileName) then TFile.Replace(TempName, FileName, BackupName)
  else TFile.Move(TempName, FileName);
 finally
  if TFile.Exists(TempName) then TFile.Delete(TempName);
  if TFile.Exists(BackupName) then TFile.Delete(BackupName);
 end;
end;

end.
