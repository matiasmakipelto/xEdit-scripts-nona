{
    Makes an OTFT (outfit) record from the selected ARMO (armor) records.
}
unit Userscript;

var
    destinationFile: IInterface;
    outfitRecord: IwbElement;
    newEditorId: String;

function Initialize : integer;
var
    i: integer;
    frm: TForm;
    clb: TCheckListBox;
begin
    frm := frmFileSelect;
    try
        // Initialize dialog
        frm.Caption := 'Select a plugin for outfit';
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
        // Get Editor ID of new record
        InputQuery('Give Editor Id for new Outfit record', 'Editor Id:', newEditorId);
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
    newRecordGroup: IInterface;
    recordSignature: string;
    newItem: IwbElement;
    list: IInterface;
    tmp: IInterface;
begin
    // Add masters
    AddRequiredElementMasters(selectedElement, destinationFile, False);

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
