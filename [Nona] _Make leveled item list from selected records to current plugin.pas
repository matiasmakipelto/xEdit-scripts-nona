{
    Makes an LVLI (leveled list item) record from the selected records. Do not select something that shouldn't be in LVLI.
}
unit Userscript;

const
    listType = 'LVLI';

var
    llRecord: IwbElement;
    llTopLevel: IInterface;
    destinationFile: IInterface;
    newEditorId: String;

function Initialize : integer;
begin
    if not InputQuery('Give Editor Id for new ' + listType + ' record', 'Editor Id:', newEditorId) then begin
        // User cancelled giving editor id
        Result := 1;
        Exit;
    end;
end;

function Process(selectedElement: IInterface): integer;
var
    entry, entries: IInterface;
    selectedElementFormID: string;
begin
    destinationFile := GetFile(selectedElement);

    // Add masters
    AddRequiredElementMasters(selectedElement, destinationFile, False);

    // Make new LVLI/LVLN/LVSP category if needed
    llTopLevel := GroupBySignature(destinationFile, listType);
    if not Assigned(llTopLevel) then begin
        llTopLevel := Add(destinationFile, listType, true);
    end;

    // Make leveled list entry if needed
    if not Assigned(llRecord) then begin
        llRecord := Add(llTopLevel, listType, true);
        SetEditorID(llRecord, newEditorId);
    end;

    // Make new Leveled List Entry
    entries := ElementByName(llRecord, 'Leveled List Entries');
    if not Assigned(entries) then begin
        entries := Add(llRecord, 'Leveled List Entries', true);
    end else begin
        ElementAssign(entries, HighInteger, nil, false);
    end;

    // New entry is first
    selectedElementFormID := copy(GetElementEditValues(selectedElement, 'Record Header\FormID'), Length(GetElementEditValues(selectedElement, 'Record Header\FormID')) - 8, 8);
    entry := ElementByIndex(entries, 0);
    SetElementNativeValues(entry, 'LVLO\Level', 1);
    SetElementEditValues(entry, 'LVLO\Reference', selectedElementFormID);
    SetElementNativeValues(entry, 'LVLO\Count', 1);
end;

end.
