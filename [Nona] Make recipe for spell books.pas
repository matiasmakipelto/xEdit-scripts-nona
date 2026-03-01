{
    Makes recipes for each selected spell book.
    This script will make duplicate recipes.
}
unit SpellBookRecipe;




//===========================================================================
// Helper functions

const
    hexDigits = '0123456789abcdef';

//===========================================================================
// First two chars converter to decimal
function GetFileNumber(formID: string) : cardinal;
var
    i, hex1, hex2 : cardinal;

begin
    hex1 := pos(LowerCase(copy(formID, 1, 1)), hexDigits) - 1;
    hex2 := pos(LowerCase(copy(formID, 2, 1)), hexDigits) - 1;
    Result := hex1 * 16 + hex2;
end;

//===========================================================================
// First five chars converted to decimal
function GetEslFileNumber(formID: string) : cardinal;
var
    i, hex1, hex2, hex3, hex4, hex5 : cardinal;

begin
    hex1 := pos(LowerCase(copy(formID, 1, 1)), hexDigits) - 1;
    hex2 := pos(LowerCase(copy(formID, 2, 1)), hexDigits) - 1;
    hex3 := pos(LowerCase(copy(formID, 3, 1)), hexDigits) - 1;
    hex4 := pos(LowerCase(copy(formID, 4, 1)), hexDigits) - 1;
    hex5 := pos(LowerCase(copy(formID, 5, 1)), hexDigits) - 1;
    Result := hex1 * 16 * 16 * 16 * 16 + hex2 * 16 * 16 * 16  + hex3 * 16 * 16 + hex4 * 16  + hex5;
end;

//===========================================================================
// Get element with given formID string
// Does not perform well, so don't do it many times
function FindElementWithFormID(formID: string) : IwbElement;
var
    baseFileNumber: cardinal;
    i: integer;
    tmpFileNumber: cardinal;
    iFile: IwbFile;
    lastRecord: IInterface;
    currentFormID: string;
    rec: IwbMainRecord;

begin
    baseFileNumber := GetFileNumber(formID);

    if baseFileNumber = 254 then begin // esl
        baseFileNumber := GetEslFileNumber(formID);
    end;

    // For some reason, xEdit can't find files with the prefix of a file. This is due to esl flagged files
    // Therefore, loop through all files
    try
        for i := 0 to Pred(FileCount) do begin
            iFile := FileByLoadOrder(i);
            if RecordCount(iFile) = 0 then // File has no records
                continue;


            lastRecord := RecordByIndex(iFile, Pred(RecordCount(iFile)));
            if not IsMaster(lastRecord) then begin // File has no own records
                continue;
            end;

            // Get file prefix
            currentFormID := IntToHex(GetLoadOrderFormID(RecordByIndex(iFile, Pred(RecordCount(iFile)))), 8);

            tmpFileNumber := GetFileNumber(currentFormID);

            if tmpFileNumber = 254 then begin // esl
                tmpFileNumber := GetEslFileNumber(currentFormID);
            end;

            // If prefix matches, we have found our plugin
            if tmpFileNumber = baseFileNumber then begin
                rec := RecordByFormID(iFile, formID, true);
                if Assigned(rec) then begin
                    Result := rec;
                end;

                break;
            end;
        end;
    except
        exit;
    finally
        exit;
    end;
end;

//===========================================================================
// End of helper functions






var
    destinationFile: IInterface;
    workbenchFormId: String;
    workbenchMasterSet: Boolean;
    stopExecution: Boolean;

function Initialize : integer;
var
    i: integer;
    frm: TForm;
    clb: TCheckListBox;
    workbenchRecord: IwbElement;

begin
    stopExecution := false;
    frm := frmFileSelect;
    try
        // Initialize dialog
        frm.Caption := 'Select a plugin for recipes';
        clb := TCheckListBox(frm.FindComponent('CheckListBox1'));
        clb.Items.Add('<new file>');
        clb.Items.Add('<new file - ESL flagged>');
        for i := 0 to Pred(FileCount) do
            clb.Items.InsertObject(2, GetFileName(FileByIndex(i)), FileByIndex(i));

        // Check if OK was pressed
        if frm.ShowModal <> mrOk then begin
            Result := 1;
            Exit;
        end;

        // Check which item was selected
        for i := 0 to Pred(clb.Items.Count) do
            if clb.Checked[i] then begin
            if i = 0 then begin
                destinationFile := AddNewFile;
            end;
            if i = 1 then begin
                destinationFile := AddNewFile;
                SetElementNativeValues(ElementByIndex(destinationFile, 0), 'Record Header\Record Flags\ESL', 1);
            end;
            if i > 1 then begin
                destinationFile := ObjectToElement(clb.Items.Objects[i]);
            end;
            Break;
            end;

        // Get Form ID of workbench
        if not InputQuery('Give form Id of workbench.', 'Form Id (For example "00088108" for sharpening wheel):', workbenchFormId) then begin
            Result := 1;
            Exit;
        end;

        // Add workbench master
        workbenchRecord := FindElementWithFormID(workbenchFormId);
        AddRequiredElementMasters(workbenchRecord, destinationFile, False);

    finally
        frm.Free;
    end;
    
    // Nothing was selected
    if not Assigned(destinationFile) then begin
        Result := 1;
        Exit;
    end;
end;

function Process(selectedElement: IInterface): integer;
var
	s, selectedElementFormId : String;
    recordGroup, items, recipeItem: IInterface;
    recipeRecord: IwbElement;

begin
    // Skip all that is not a BOOK
    if not (Signature(selectedElement) = 'BOOK') then
    exit;

    // Skip books that don't teach anything
	s := GetElementEditValues(selectedElement,'DATA\Flags');
    if length(s) <> 3 then
    exit;

    // Add masters
    AddRequiredElementMasters(selectedElement, destinationFile, False);

    // Create recipe
    // Get COBJ category
    recordGroup := GroupBySignature(destinationFile, 'COBJ');
    // Make COBJ category if it doesn't exit already
    if not Assigned(recordGroup) then begin
        recordGroup := Add(destinationFile, 'COBJ', true);
    end;
    
    // Create record
    recipeRecord := Add(recordGroup, 'COBJ', true);

    // Set values
    SetElementEditValues(recipeRecord, 'EDID', GetElementEditValues(selectedElement, 'FULL') + ' recipe');
    SetElementEditValues(recipeRecord, 'CNAM', GetElementEditValues(selectedElement, 'Record Header\FormID'));
    SetElementEditValues(recipeRecord, 'BNAM', workbenchFormId);
    SetElementEditValues(recipeRecord, 'NAM1', '1');
    
    // Add recipe ingredient 1: 1 leather
    items := Add(recipeRecord, 'Items', true);
    recipeItem := ElementByIndex(items, 0);

    SetElementEditValues(recipeItem, 'CNTO\Item', '000DB5D2');
    SetElementNativeValues(recipeItem, 'CNTO\Count', 1);
    
    // Change / repeat these 3 rows to create new requirements for the recipe
    // Add new recipe ingredient: 5 roll of paper
    recipeItem := ElementAssign(items, HighInteger, nil, False);
    SetElementEditValues(recipeItem, 'CNTO\Item', '00033761');
    SetElementNativeValues(recipeItem, 'CNTO\Count', 5);
end;

function Finalize: integer;
begin
	CleanMasters(destinationFile);
	SortMasters(destinationFile);
    Result := 0;
end;

end.
