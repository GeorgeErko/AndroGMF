unit FrmSpeciesEditor;

interface

uses System.Classes, FMX.Forms, FMX.Edit, FMX.StdCtrls, FMX.TreeView;

type
 TSpeciesEditorSave = procedure(Sender: TObject; const Code, FullName: String) of object;

 TSpeciesEditorFrame = class(TFrame)
 private
  FCode: TEdit;
  FTree: TTreeView;
  FAccept: TButton;
  function LoadTree(const FullName: String): Boolean;
  procedure InputChanged(Sender: TObject);
  procedure AcceptClick(Sender: TObject);
  procedure CancelClick(Sender: TObject);
 public
  OnSave: TSpeciesEditorSave;
  OnCancel: TNotifyEvent;
  constructor Create(AOwner: TComponent); override;
  function LoadEntry(const Code, FullName: String): Boolean;
 end;

implementation

uses System.SysUtils, System.Types, System.UITypes, System.Generics.Collections, System.IOUtils, FMX.Types, FMX.Graphics, FMX.Layouts, FMX.Dialogs, LBN{$IFDEF ANDROID}, FrameDendro{$ENDIF};

{$R *.fmx}

constructor TSpeciesEditorFrame.Create(AOwner: TComponent);
var Body: TPanel;
    Actions: TLayout;
    LabelCode, LabelSpecies: TLabel;
    Cancel: TButton;
begin
 inherited;
 Body := TPanel.Create(Self);
 Body.Parent := Self;
 Body.Align := TAlignLayout.Client;
 Body.Padding.Rect := TRectF.Create(12, 12, 12, 12);
 LabelCode := TLabel.Create(Self);
 LabelCode.Parent := Body;
 LabelCode.Align := TAlignLayout.Top;
 LabelCode.Text := 'Сокращённое название';
 FCode := TEdit.Create(Self);
 FCode.Parent := Body;
 FCode.Position.Y := LabelCode.Height;
 FCode.Align := TAlignLayout.Top;
 FCode.Height := 32;
 FCode.CharCase := TEditCharCase.ecUpperCase;
 FCode.StyledSettings := FCode.StyledSettings - [TStyledSetting.Style];
 FCode.TextSettings.Font.Style := [TFontStyle.fsBold];
 FCode.OnChangeTracking := InputChanged;
 LabelSpecies := TLabel.Create(Self);
 LabelSpecies.Parent := Body;
 LabelSpecies.Position.Y := FCode.Position.Y + FCode.Height;
 LabelSpecies.Align := TAlignLayout.Top;
 LabelSpecies.Text := 'Полное название';
 Actions := TLayout.Create(Self);
 Actions.Parent := Body;
 Actions.Align := TAlignLayout.Bottom;
 Actions.Height := 20;
 Cancel := TButton.Create(Self);
 Cancel.Parent := Actions;
 Cancel.Align := TAlignLayout.Right;
 Cancel.Width := 100;
 Cancel.Text := 'Отмена';
 Cancel.OnClick := CancelClick;
 FAccept := TButton.Create(Self);
 FAccept.Parent := Actions;
 FAccept.Position.X := -1;
 FAccept.Align := TAlignLayout.Right;
 FAccept.Width := 100;
 FAccept.Margins.Right := 8;
 FAccept.Text := 'Сохранить';
 FAccept.Enabled := False;
 FAccept.OnClick := AcceptClick;
 FTree := TTreeView.Create(Self);
 FTree.Parent := Body;
 FTree.Align := TAlignLayout.Client;
 FTree.OnChange := InputChanged;
end;

function TSpeciesEditorFrame.LoadTree(const FullName: String): Boolean;
var Lines: TStringList;
    Groups: TDictionary<String, TTreeViewItem>;
    TreeRoot, ShrubRoot, Root, Group, Leaf, SelectedLeaf: TTreeViewItem;
    FileName, Line, S, BaseName: String;
    I: Integer;
function AddNode(AParent: TFmxObject; const Text: String; IsLeaf: Boolean): TTreeViewItem;
begin
 Result := TTreeViewItem.Create(FTree);
 Result.Text := Text;
 Result.Tag := Ord(IsLeaf);
 Result.Parent := AParent;
end;
begin
 Result := False;
 {$IFDEF ANDROID}
 FileName := DendroDictPath('Dendro.ini');
 {$ELSE}
 FileName := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Dendro.ini');
 {$ENDIF}
 Lines := TStringList.Create;
 Groups := TDictionary<String, TTreeViewItem>.Create;
 FTree.BeginUpdate;
 try
  try
   LoadDictLines(FileName, Lines);
  except
   on E: Exception do begin
    FMX.Dialogs.ShowMessage('Не удалось прочитать ' + FileName + sLineBreak + E.Message);
    exit;
   end;
  end;
  FTree.Clear;
  TreeRoot := AddNode(FTree, 'Дерево', False);
  ShrubRoot := AddNode(FTree, 'Кустарник', False);
  Root := nil;
  SelectedLeaf := nil;
  for Line in Lines do begin
   S := Trim(Line);
   if S = '' then continue;
   if S[1] = '[' then begin
    if SameText(S, '[Дерево]') then Root := TreeRoot else
    if SameText(S, '[Кустарник]') then Root := ShrubRoot else Root := nil;
    continue;
   end;
   if (Root = nil) or CharInSet(S[1], [';', '#']) then continue;
   I := 1;
   while (I <= Length(S)) and not CharInSet(S[I], [' ', #9]) do Inc(I);
   BaseName := Copy(S, 1, I - 1);
   if not Groups.TryGetValue(Root.Text + '/' + BaseName, Group) then begin
    Group := AddNode(Root, BaseName, False);
    Groups.Add(Root.Text + '/' + BaseName, Group);
   end;
   Leaf := AddNode(Group, S, True);
   if (SelectedLeaf = nil) and SameText(S, FullName) then SelectedLeaf := Leaf;
  end;
  for Group in Groups.Values do begin
   if Group.Count <> 1 then continue;
   Leaf := Group.Items[0];
   Group.Text := Leaf.Text;
   Group.Tag := Leaf.Tag;
   if SelectedLeaf = Leaf then SelectedLeaf := Group;
   Leaf.Free;
  end;
  Result := (TreeRoot.Count > 0) and (ShrubRoot.Count > 0);
  if not Result then begin
   FMX.Dialogs.ShowMessage('В Dendro.ini нужны непустые секции [Дерево] и [Кустарник].');
   exit;
  end;
  if SelectedLeaf <> nil then begin
   Group := SelectedLeaf.ParentItem;
   while Group <> nil do begin
    Group.Expand;
    Group := Group.ParentItem;
   end;
   FTree.Selected := SelectedLeaf;
  end;
 finally
  FTree.EndUpdate;
  Groups.Free;
  Lines.Free;
 end;
end;

procedure TSpeciesEditorFrame.InputChanged(Sender: TObject);
begin
 FAccept.Enabled := (Trim(FCode.Text) <> '') and (FTree.Selected <> nil) and (FTree.Selected.Tag = 1);
end;

procedure TSpeciesEditorFrame.AcceptClick(Sender: TObject);
var Code: String;
begin
 if not FAccept.Enabled then exit;
 Code := Trim(FCode.Text).ToUpper;
 if Pos(#9, Code) > 0 then begin
  FMX.Dialogs.ShowMessage('Сокращение не должно содержать табуляцию.');
  exit;
 end;
 if Assigned(OnSave) then OnSave(Self, Code, FTree.Selected.Text);
end;

procedure TSpeciesEditorFrame.CancelClick(Sender: TObject);
begin
 if Assigned(OnCancel) then OnCancel(Self);
end;

function TSpeciesEditorFrame.LoadEntry(const Code, FullName: String): Boolean;
begin
 FCode.Text := Code;
 Result := LoadTree(FullName);
 InputChanged(nil);
end;

end.
