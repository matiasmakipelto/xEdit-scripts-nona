{
    Makes an LVSP (leveled list spell) record from the selected records. Do not select something that shouldn't be in LVSP.
}
unit Userscript;

const
    listType = 'LVSP';

var
    llRecord: IwbElement;
    llTopLevel: IInterface;
    destinationFile: IInterface;
    newEditorId: String;
    listFormID: String;

function Initialize : integer;
var
    i: integer;
    frm: TForm;
    clb: TCheckListBox;
    frame: TForm; // for editor id (existing leveled list)
    panel: TPanel;
    edidContainer: TComboBox;
    continueButton: TButton;
    textField1: TLabel;
    notCancelled: Boolean;
begin
    notCancelled := true;
    frm := frmFileSelect;
    try
        // Initialize dialog
        frm.Caption := 'Select a plugin for leveled list item';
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
        // Make list of existing leveled lists
        llTopLevel := GroupBySignature(destinationFile, listType);
        if not Assigned(llTopLevel) then begin
            // No existing leveled lists: Get new editor ID
            notCancelled := InputQuery('Give Editor Id for new ' + listType + ' record', 'Editor Id:', newEditorId);
        end else begin
            // Make sure leveled list is not empty
            if ElementCount(llTopLevel) = 0 then begin
                // No existing leveled lists: Get new editor ID
                notCancelled := InputQuery('Give Editor Id for new ' + listType + ' record', 'Editor Id:', newEditorId);
            end else begin
                // Create frame
                frame := TForm.Create(nil);
                frame.Caption := 'Select leveled list';
                frame.Width := 340;
                frame.Height := 145;
                frame.Position := poScreenCenter;
                frame.KeyPreview := True;

                panel := TPanel.Create(frame);
                panel.Parent := frame;
                panel.Height := frame.Height;
                panel.Align := alTop;
                panel.BevelOuter := bvNone;

                textField1 := TLabel.Create(frame);
                textField1.Parent := panel;
                textField1.Top := 10;
                textField1.Left := 12;
                textField1.Caption := 'Select leveled list:';

                edidContainer := TComboBox.Create(frame); edidContainer.Parent := panel;
                edidContainer.Left := panel.Width - 312;
                edidContainer.Top := textField1.Top + 24;
                edidContainer.Width := 300;
                edidContainer.Style := csDropDownList;
                edidContainer.DropDownCount := 20;
                edidContainer.Anchors := [akTop, akRight];
                edidContainer.Items.Add('<new list>');
                for i := 0 to Pred(ElementCount(llTopLevel)) do
                    edidContainer.Items.Add(IntToHex(GetLoadOrderFormID(ElementByIndex(llTopLevel, i)), 8)+' '+EditorID(ElementByIndex(llTopLevel, i)));
                edidContainer.ItemIndex := 0;

                continueButton := TButton.Create(frame);
                continueButton.Parent := panel;
                continueButton.Height := 30;
                continueButton.Width := 100;
                continueButton.Left := panel.Width - 112;
                continueButton.Top := edidContainer.Top + 30;
                continueButton.Caption := 'Continue';
                continueButton.ModalResult := mrOK;
                
                if frame.ShowModal <> mrOK then begin
                    Result := 1;
                    exit;
                end;

                if edidContainer.ItemIndex = 0 then begin // New list
                    notCancelled := InputQuery('Give Editor Id for new ' + listType + ' record', 'Editor Id:', newEditorId);
                end else begin
                    // -1 because 0 is new list
                    llRecord := ElementByIndex(llTopLevel, edidContainer.ItemIndex-1);
                end;
            end;
        end;
    finally
        frm.Free;
        if Assigned(frame) then begin
            frame.Free;
        end;
    end;
    // Nothing was selected
    if not Assigned(destinationFile) then begin
        Result := 1;
        Exit;
    end;
    // User cancelled giving editor id
    if not notCancelled then begin
        Result := 1;
        Exit;
    end;
end;

function Process(selectedElement: IInterface): integer;
var
    entry, entries: IInterface;
    selectedElementFormID: string;
begin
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
