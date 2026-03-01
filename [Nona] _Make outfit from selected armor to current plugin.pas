{
    Makes an OTFT (outfit) record from the selected ARMO (armor) records to current plugin.
}
unit Userscript;

var
    outfitRecord: IwbElement;
    newEditorId: String;

function Initialize : integer;
var
    i: integer;
    frm: TForm;
    clb: TCheckListBox;
begin
    InputQuery('Give Editor Id for new Outfit record', 'Editor Id:', newEditorId);
end;

function Process(selectedElement: IInterface): integer;
var
    destinationFile: IInterface;
    newRecordGroup: IInterface;
    recordSignature: string;
    newItem: IwbElement;
    list: IInterface;
    tmp: IInterface;
begin
    destinationFile := GetFile(selectedElement);
    
    recordSignature := Signature(selectedElement);
    if (recordSignature <> 'ARMO') and (recordSignature <> 'LVLI') then
    exit;

    // Make new outfit record if needed
    if not Assigned(outfitRecord) then begin
        // Get Outfit category
        newRecordGroup := GroupBySignature(destinationFile, 'OTFT');
        // Make Outfit category if it doesn't exit already
        if not Assigned(newRecordGroup) then begin
            newRecordGroup := Add(destinationFile, 'OTFT', true);
        end;
        // create record
        outfitRecord := Add(newRecordGroup, 'OTFT', true);
        
        // set Editor ID
        SetEditorID(outfitRecord, newEditorId);
    end;

    // Get INAM list to list
    tmp := ElementByPath(outfitRecord, 'INAM');
    if not Assigned(tmp) then begin
        // Add INAM and dummy item
        Add(outfitRecord, 'INAM', true);
        list := ElementByPath(outfitRecord, 'INAM');
        newItem := ElementByIndex(list, 0);
    end else begin
        list := tmp;
    end;

    // Do we already have Items in list
    if not Assigned(newItem) then begin
        newItem := ElementAssign(list, HighInteger, nil, false);
    end;
  
    // Add INAM item to outfit
    SetEditValue(newItem, Name(selectedElement));
end;

end.
