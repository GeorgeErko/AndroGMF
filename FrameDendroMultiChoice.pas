unit FrameDendroMultiChoice;

interface

uses System.Classes, System.Types, System.Rtti, FMX.Forms, FMX.StdCtrls, FMX.Graphics, FMX.Grid, FMX.Edit;

type
 TDendroChoice = record
  Code: String;
  Name: String;
 end;

 TDendroMultiChoiceFrame = class(TFrame)
 private
  FGrid: TGrid;
  FSelectedEdit: TEdit;
  FNextButton: TButton;
  FTitle: TLabel;
  FOptions: TArray<TDendroChoice>;
  FSelected: TArray<Boolean>;
  FEmptyAllowed: Boolean;
  FEmptyLabel: String;
  procedure CellClick(const Column: TColumn; const Row: Integer);
  procedure DrawCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
  procedure UpdateSelection;
  procedure NextClick(Sender: TObject);
  procedure BackClick(Sender: TObject);
 public
  OnNext: TNotifyEvent;
  OnBack: TNotifyEvent;
  constructor Create(AOwner: TComponent); override;
  procedure LoadChoices(const Title, NextCaption, EmptyLabel: String; const Options: TArray<TDendroChoice>; const Previous: String; EmptyAllowed: Boolean);
  function IsSelected(Index: Integer): Boolean;
  function SelectedNames: String;
  property Grid: TGrid read FGrid;
 end;

const
 DendroChoiceColumns = 5;

function DendroInitials(const Text: String): String;
function MakeDendroChoice(const Name: String): TDendroChoice;
procedure AssignUniqueDendroCodes(var Choices: TArray<TDendroChoice>);

implementation

uses System.SysUtils, System.UITypes, FMX.Types, FMX.Layouts, FMX.ScrollBox;

{$R *.fmx}

function DendroInitials(const Text: String): String;
var Word: String;
begin
 Result := '';
 for Word in Text.Split([' ', #9], TStringSplitOptions.ExcludeEmpty) do
  Result := Result + Copy(Word, 1, 1);
 Result := Result.ToUpper;
end;

function MakeDendroChoice(const Name: String): TDendroChoice;
begin
 Result.Name := Name;
 if SameText(Name, 'Сухобочина') then Result.Code := 'СБ' else
 if SameText(Name, 'Дупло') then Result.Code := 'Д' else
 if SameText(Name, 'Вырубка') or SameText(Name, 'Подлежит вырубке') then Result.Code := 'В' else
 if SameText(Name, 'Вырезать поросль') or SameText(Name, 'Поросль подлежит вырубке') then Result.Code := 'ВП' else begin
  Result.Code := DendroInitials(Name);
  if (Length(Result.Code) = 1) and (Name <> '*') then Result.Code := Copy(Name, 1, 2).ToUpper;
 end;
end;

procedure AssignUniqueDendroCodes(var Choices: TArray<TDendroChoice>);
var UsedCodes: TStringList;
    I, Suffix: Integer;
    Base: String;
begin
 UsedCodes := TStringList.Create;
 try
  for I := 0 to High(Choices) do begin
   Base := Choices[I].Code;
   Suffix := 1;
   while UsedCodes.IndexOf(Choices[I].Code) >= 0 do begin
    Inc(Suffix);
    Choices[I].Code := Base + IntToStr(Suffix);
   end;
   UsedCodes.Add(Choices[I].Code);
  end;
 finally
  UsedCodes.Free;
 end;
end;

constructor TDendroMultiChoiceFrame.Create(AOwner: TComponent);
var Panel: TPanel;
    Header, Actions: TLayout;
    BackButton: TButton;
    Column: TStringColumn;
    I: Integer;
begin
 inherited;
 Panel := TPanel.Create(Self);
 Panel.Parent := Self;
 Panel.Align := TAlignLayout.Client;
 Header := TLayout.Create(Self);
 Header.Parent := Panel;
 Header.Align := TAlignLayout.Top;
 Header.Height := 56;
 Header.Padding.Rect := TRectF.Create(26, 3, 8, 3);
 FTitle := TLabel.Create(Self);
 FTitle.Parent := Header;
 FTitle.Align := TAlignLayout.Top;
 FTitle.Height := 22;
 FSelectedEdit := TEdit.Create(Self);
 FSelectedEdit.Parent := Header;
 FSelectedEdit.Align := TAlignLayout.Client;
 FSelectedEdit.ReadOnly := True;
 Actions := TLayout.Create(Self);
 Actions.Parent := Panel;
 Actions.Align := TAlignLayout.Bottom;
 Actions.Height := 28;
 Actions.Padding.Rect := TRectF.Create(8, 4, 8, 4);
 BackButton := TButton.Create(Self);
 BackButton.Parent := Actions;
 BackButton.Align := TAlignLayout.Left;
 BackButton.Width := 90;
 BackButton.Text := 'Назад';
 BackButton.OnClick := BackClick;
 FNextButton := TButton.Create(Self);
 FNextButton.Parent := Actions;
 FNextButton.Align := TAlignLayout.Right;
 FNextButton.Width := 90;
 FNextButton.OnClick := NextClick;
 FGrid := TGrid.Create(Self);
 FGrid.Parent := Panel;
 FGrid.Align := TAlignLayout.Client;
 FGrid.Options := [TGridOption.ColLines, TGridOption.RowLines];
 FGrid.Model.ScrollDirections := TScrollDirections.Vertical;
 FGrid.DefaultDrawing := False;
 FGrid.RowHeight := 54;
 FGrid.RowCount := 0;
 for I := 0 to DendroChoiceColumns - 1 do begin
  Column := TStringColumn.Create(FGrid);
  Column.Parent := FGrid;
  Column.ReadOnly := True;
 end;
 FGrid.OnCellClick := CellClick;
 FGrid.OnDrawColumnCell := DrawCell;
end;

procedure TDendroMultiChoiceFrame.NextClick(Sender: TObject);
begin
 if FNextButton.Enabled and Assigned(OnNext) then OnNext(Self);
end;

procedure TDendroMultiChoiceFrame.BackClick(Sender: TObject);
begin
 if Assigned(OnBack) then OnBack(Self);
end;

procedure TDendroMultiChoiceFrame.LoadChoices(const Title, NextCaption, EmptyLabel: String; const Options: TArray<TDendroChoice>; const Previous: String; EmptyAllowed: Boolean);
var Names: TStringList;
    I: Integer;
begin
 FTitle.Text := Title;
 FNextButton.Text := NextCaption;
 FEmptyLabel := EmptyLabel;
 FEmptyAllowed := EmptyAllowed;
 FOptions := Copy(Options);
 FSelected := nil;
 SetLength(FSelected, Length(FOptions));
 AssignUniqueDendroCodes(FOptions);
 Names := TStringList.Create;
 try
  Names.Text := Previous.Replace(',', sLineBreak);
  for I := 0 to Names.Count - 1 do Names[I] := Trim(Names[I]);
  for I := 0 to High(FOptions) do
   FSelected[I] := (Names.IndexOf(FOptions[I].Name) >= 0) or ((FOptions[I].Name = '*') and (Trim(Previous) = ''));
 finally
  Names.Free;
 end;
 FGrid.RowCount := (Length(FOptions) + DendroChoiceColumns - 1) div DendroChoiceColumns;
 FGrid.SetTopLeft(0, 0);
 UpdateSelection;
end;

function TDendroMultiChoiceFrame.IsSelected(Index: Integer): Boolean;
begin
 Result := FSelected[Index];
end;

function TDendroMultiChoiceFrame.SelectedNames: String;
var I: Integer;
begin
 Result := '';
 for I := 0 to High(FOptions) do
  if FSelected[I] and (FOptions[I].Name <> '*') then begin
   if Result <> '' then Result := Result + ', ';
   Result := Result + FOptions[I].Name;
  end;
end;

procedure TDendroMultiChoiceFrame.UpdateSelection;
var Codes: String;
    I: Integer;
begin
 Codes := '';
 for I := 0 to High(FOptions) do
  if FSelected[I] then begin
   if Codes <> '' then Codes := Codes + ', ';
   Codes := Codes + FOptions[I].Code;
  end;
 FSelectedEdit.Text := Codes;
 FNextButton.Enabled := (Codes <> '') or (FEmptyAllowed and (Length(FOptions) = 0));
 FGrid.Repaint;
end;

procedure TDendroMultiChoiceFrame.CellClick(const Column: TColumn; const Row: Integer);
var Index, I: Integer;
begin
 Index := Row * DendroChoiceColumns + Column.Index;
 if (Index < 0) or (Index >= Length(FOptions)) then exit;
 FSelected[Index] := not FSelected[Index];
 if FSelected[Index] then
  for I := 0 to High(FOptions) do
   if (I <> Index) and ((FOptions[Index].Name = '*') or (FOptions[I].Name = '*')) then FSelected[I] := False;
 UpdateSelection;
end;

procedure TDendroMultiChoiceFrame.DrawCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
var Index: Integer;
    R: TRectF;
    Saved: TCanvasSaveState;
    Caption: String;
procedure DrawLine(const Text: String; Bold: Boolean);
var Width: Single;
begin
 Canvas.Font.Assign(Column.DefaultTextSettings.Font);
 if Bold then Canvas.Font.Style := [TFontStyle.fsBold] else Canvas.Font.Style := [];
 Width := Canvas.TextWidth(Text);
 if (Width > R.Width) and (R.Width > 0) then
  Canvas.Font.Size := Canvas.Font.Size * R.Width / Width;
 Canvas.FillText(R, Text, False, 1, [], TTextAlign.Center, TTextAlign.Center);
end;
begin
 Index := Row * DendroChoiceColumns + Column.Index;
 if (Index < 0) or (Index >= Length(FOptions)) then exit;
 Saved := Canvas.SaveState;
 try
  Canvas.Fill.Kind := TBrushKind.Solid;
  if FSelected[Index] then begin
   Canvas.Fill.Color := TAlphaColorRec.LightSkyBlue;
   Canvas.FillRect(Bounds, 0, 0, [], 1);
   Canvas.Fill.Color := TAlphaColorRec.Black;
  end else Canvas.Fill.Color := Column.DefaultTextSettings.FontColor;
  R := Bounds;
  R.Inflate(-4, -4);
  R.Bottom := (Bounds.Top + Bounds.Bottom) / 2;
  DrawLine(FOptions[Index].Code, True);
  R.Top := R.Bottom;
  R.Bottom := Bounds.Bottom - 4;
  Caption := FOptions[Index].Name;
  if Caption = '*' then Caption := FEmptyLabel;
  DrawLine(Caption, False);
 finally
  Canvas.RestoreState(Saved);
 end;
end;

end.
