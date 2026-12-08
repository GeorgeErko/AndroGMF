unit ogcMouseOperations;

interface

uses System.SysUtils, System.Classes, System.Generics.Collections, ogcMouseController;

type
 TogsMouseOperationSource = (mosProgram, mosButton, mosMenu, mosShortcut);
 TKeyMouseHookClass = class of TKeyMouseHook;
 TogsCreateMouseHookEvent = function: TKeyMouseHook of object;

 TogsMouseOperation = class
 private
  FID: String;
  FCaption: String;
  FShortcutKey: Word;
  FShortcutShift: TShiftState;
  FHookClass: TKeyMouseHookClass;
  FCreateHook: TogsCreateMouseHookEvent;
 public
  constructor CreateClass(const AID, ACaption: String; AHookClass: TKeyMouseHookClass; AShortcutKey: Word = 0; AShortcutShift: TShiftState = []);
  constructor CreateFactory(const AID, ACaption: String; ACreateHook: TogsCreateMouseHookEvent; AShortcutKey: Word = 0; AShortcutShift: TShiftState = []);
  function CreateHook: TKeyMouseHook;
  function MatchesShortcut(Key: Word; Shift: TShiftState): Boolean;
  property ID: String read FID;
  property Caption: String read FCaption;
  property ShortcutKey: Word read FShortcutKey;
  property ShortcutShift: TShiftState read FShortcutShift;
 end;

 TogsMouseOperationEvent = procedure(Sender: TObject; Operation: TogsMouseOperation; Source: TogsMouseOperationSource) of object;

 TogsMouseOperations = class
 private
  FController: TogsMouseController;
  FItems: TObjectList<TogsMouseOperation>;
  FActiveID: String;
  FActiveHook: TKeyMouseHook;
  FOnExecuted: TogsMouseOperationEvent;
  function GetCount: Integer;
  function GetItem(Index: Integer): TogsMouseOperation;
  function GetActiveID: String;
 public
  constructor Create(AController: TogsMouseController);
  destructor Destroy; override;
  function Find(const OperationID: String): TogsMouseOperation;
  function RegisterClass(const OperationID, Caption: String; HookClass: TKeyMouseHookClass; ShortcutKey: Word = 0; ShortcutShift: TShiftState = []): TogsMouseOperation;
  function RegisterFactory(const OperationID, Caption: String; CreateHook: TogsCreateMouseHookEvent; ShortcutKey: Word = 0; ShortcutShift: TShiftState = []): TogsMouseOperation;
  function Execute(const OperationID: String; Source: TogsMouseOperationSource = mosProgram): Boolean;
  function ExecuteShortcut(Key: Word; Shift: TShiftState): Boolean;
  procedure Cancel;
  property Count: Integer read GetCount;
  property Items[Index: Integer]: TogsMouseOperation read GetItem; default;
  property ActiveID: String read GetActiveID;
  property OnExecuted: TogsMouseOperationEvent read FOnExecuted write FOnExecuted;
 end;

implementation

{ TogsMouseOperation }

constructor TogsMouseOperation.CreateClass(const AID, ACaption: String; AHookClass: TKeyMouseHookClass; AShortcutKey: Word; AShortcutShift: TShiftState);
begin
 inherited Create;
 if AID = '' then raise EArgumentException.Create('Mouse operation ID is empty');
 if AHookClass = nil then raise EArgumentNilException.Create('AHookClass');
 FID := AID;
 FCaption := ACaption;
 FHookClass := AHookClass;
 FShortcutKey := AShortcutKey;
 FShortcutShift := AShortcutShift;
end;

constructor TogsMouseOperation.CreateFactory(const AID, ACaption: String; ACreateHook: TogsCreateMouseHookEvent; AShortcutKey: Word; AShortcutShift: TShiftState);
begin
 inherited Create;
 if AID = '' then raise EArgumentException.Create('Mouse operation ID is empty');
 if not Assigned(ACreateHook) then raise EArgumentNilException.Create('ACreateHook');
 FID := AID;
 FCaption := ACaption;
 FCreateHook := ACreateHook;
 FShortcutKey := AShortcutKey;
 FShortcutShift := AShortcutShift;
end;

function TogsMouseOperation.CreateHook: TKeyMouseHook;
begin
 if Assigned(FCreateHook) then Result := FCreateHook() else Result := FHookClass.Create;
 if Result = nil then raise EInvalidOpException.CreateFmt('Mouse operation "%s" returned nil hook', [FID]);
end;

function TogsMouseOperation.MatchesShortcut(Key: Word; Shift: TShiftState): Boolean;
begin
 Result := (FShortcutKey <> 0) and (FShortcutKey = Key) and (FShortcutShift = Shift * [ssShift, ssCtrl, ssAlt]);
end;

{ TogsMouseOperations }

constructor TogsMouseOperations.Create(AController: TogsMouseController);
begin
 inherited Create;
 if AController = nil then raise EArgumentNilException.Create('AController');
 FController := AController;
 FItems := TObjectList<TogsMouseOperation>.Create(True);
end;

destructor TogsMouseOperations.Destroy;
begin
 Cancel;
 FItems.Free;
 FController := nil;
 inherited Destroy;
end;

function TogsMouseOperations.GetCount: Integer;
begin
 Result := FItems.Count;
end;

function TogsMouseOperations.GetItem(Index: Integer): TogsMouseOperation;
begin
 Result := FItems[Index];
end;

function TogsMouseOperations.GetActiveID: String;
begin
 if (FController.Session = nil) or (FController.Session.Hook <> FActiveHook) then begin
  FActiveID := '';
  FActiveHook := nil;
 end;
 Result := FActiveID;
end;

function TogsMouseOperations.Find(const OperationID: String): TogsMouseOperation;
var Operation: TogsMouseOperation;
begin
 for Operation in FItems do
  if SameText(Operation.ID, OperationID) then exit(Operation);
 Result := nil;
end;

function TogsMouseOperations.RegisterClass(const OperationID, Caption: String; HookClass: TKeyMouseHookClass; ShortcutKey: Word; ShortcutShift: TShiftState): TogsMouseOperation;
begin
 if Find(OperationID) <> nil then raise EInvalidOpException.CreateFmt('Mouse operation "%s" is already registered', [OperationID]);
 Result := TogsMouseOperation.CreateClass(OperationID, Caption, HookClass, ShortcutKey, ShortcutShift);
 FItems.Add(Result);
end;

function TogsMouseOperations.RegisterFactory(const OperationID, Caption: String; CreateHook: TogsCreateMouseHookEvent; ShortcutKey: Word; ShortcutShift: TShiftState): TogsMouseOperation;
begin
 if Find(OperationID) <> nil then raise EInvalidOpException.CreateFmt('Mouse operation "%s" is already registered', [OperationID]);
 Result := TogsMouseOperation.CreateFactory(OperationID, Caption, CreateHook, ShortcutKey, ShortcutShift);
 FItems.Add(Result);
end;

function TogsMouseOperations.Execute(const OperationID: String; Source: TogsMouseOperationSource): Boolean;
var Operation: TogsMouseOperation;
    Hook: TKeyMouseHook;
begin
 Operation := Find(OperationID);
 if Operation = nil then raise EInvalidOpException.CreateFmt('Mouse operation "%s" is not registered', [OperationID]);
 Hook := Operation.CreateHook;
 FController.SetHook(Hook);
 FActiveID := Operation.ID;
 FActiveHook := Hook;
 Result := True;
 if Assigned(FOnExecuted) then FOnExecuted(Self, Operation, Source);
end;

function TogsMouseOperations.ExecuteShortcut(Key: Word; Shift: TShiftState): Boolean;
var Operation: TogsMouseOperation;
begin
 for Operation in FItems do
  if Operation.MatchesShortcut(Key, Shift) then exit(Execute(Operation.ID, mosShortcut));
 Result := False;
end;

procedure TogsMouseOperations.Cancel;
begin
 FActiveID := '';
 FActiveHook := nil;
 if FController <> nil then FController.ClearHook(True);
end;

end.
