{
    Add armor to eyes up here formid list "EUHSexyOutfitsCustom"
}
unit Userscript;

uses 'lib\mteFunctions';

function Process(selectedElement: IInterface): integer;
var
    i: integer;
    e, formids, formid, entry, flstGroup: IInterface;

begin
    if Signature(selectedElement) <> 'ARMO' then
    exit;

    AddRequiredElementMasters(selectedElement, FileByName('EyesUpHere-patch.esp'), False);

    flstGroup := GroupBySignature(FileByName('EyesUpHere-patch.esp'), 'FLST');

    // Get correct FormID list
    for i := 0 to Pred(ElementCount(flstGroup)) do begin
        e := ElementByIndex(flstGroup, i);

        if EditorID(e) = 'EUHSexyOutfitsCustom' then
        break;
    end;

    if not Assigned(e) then
    exit;

    formids := ElementByName(e, 'FormIDs');

    // No formid category
    if not Assigned(formids) then begin
        formids := Add(e, 'FormIDs', True);
        entry := ElementByIndex(formids, 0);
    end;

    // Check if already exists. If not, make new entry
    if not Assigned(entry) then begin // Skip check if had no formid category
        for i := 0 to Pred(ElementCount(formids)) do begin
            entry := ElementByIndex(formids, i);
            if Name(selectedElement) = GetEditValue(entry) then begin
                AddMessage('Already exists: ' + Name(selectedElement));
                exit;
            end;
        end;

        entry := ElementAssign(formids, HighInteger, nil, False);
    end;

    SetEditValue(entry, Name(selectedElement));
end;

end.
