{
    Makes an OTFT (outfit) record from json set in the const.
    To use this script, set the json and the jsonKeys values and then run the script.
}
unit Userscript;

uses 'lib\mteFunctions';

const
    json = '{"0" : ["nordbikini","","[COCO] Ahri Uniforms.esp","803","[COCO] KDA AO Ahri.esp","818","Deadly Wenches.esp","65F70"],"100" :["nordbikini2","","[COCO] Ahri Uniforms.esp","801","[COCO] KDA AO Ahri.esp","818","Deadly Wenches.esp","65F70"]}';
    jsonKeys = '0,100';
    hexDigits = '0123456789abcdef';

var
    destinationFile: IInterface;
    outfitRecord: IwbElement;
    makeNewOutfitRecord: Boolean;

//===========================================================================
function HexStrToInt(const str: string): Integer;
begin
  Result := StrToInt('$' + str);
end;

//-------------------------------------------------------------------------------
// Split String
//-------------------------------------------------------------------------------
procedure SplitText(aDelimiter: Char; const s: String; aList: TStringList);
	begin
		aList.Delimiter := aDelimiter;
		aList.StrictDelimiter := True; // Spaces excluded from being a delimiter
		aList.DelimitedText := s;
	end;

function Initialize : integer;
var
    i, j, k: integer;
    frm: TForm;
    clb: TCheckListBox;
    jsonObj: TJsonObject;
    splitKeys: TStringList;
    newEditorId: String;
    pluginName: String;
    formIdString: String;
    formIdItrString: String;
    armorFile: IwbFile;
    armorElement: IwbElement;
    foundPlugin, foundElement: Boolean;

begin
    // Get file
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
    finally
        frm.Free;
    end;
    // Nothing was selected
    if not Assigned(destinationFile) then begin
        Result := 1;
        Exit;
    end;

    // Get json
    jsonObj := TJsonObject.Parse(json);

    // Get json keys
    splitKeys := TStringList.Create;
    SplitText(',', jsonKeys, splitKeys);

    // Loop keys
    for i := 0 to splitKeys.Count - 1 do begin
        AddMessage('key: ' + splitKeys[i]);
        for j := 0 to jsonObj.A[splitKeys[i]].Count - 1 do begin
            // Get editor id
            if j = 0 then begin
                newEditorId := jsonObj.A[splitKeys[i]].S[j];
                AddMessage('EDID: ' + newEditorId);
                makeNewOutfitRecord := true;
                Continue;
            end else if j = 1 then begin
                Continue;
            end;

            // Get plugin
            if j mod 2 = 0 then begin
                foundPlugin := false;
                pluginName := jsonObj.A[splitKeys[i]].S[j];
                for k := 0 to Pred(FileCount) do begin
                    if GetFileName(FileByIndex(k)) = pluginName then begin
                        armorFile := FileByIndex(k);
                        AddMessage('Found plugin: ' + pluginName);
                        foundPlugin := true;
                        Break;
                    end;
                end;

                if not foundPlugin then begin
                    AddMessage('Couldnt find plugin ' + pluginName);
                end;
                Continue;
            end;

            // Get record
            if j mod 2 = 1 then begin
                foundElement := false;
                formIdString := jsonObj.A[splitKeys[i]].S[j];
                for k := 0 to RecordCount(armorFile) do begin
                    formIdItrString := IntToHex(GetLoadOrderFormID(RecordByIndex(armorFile, k)), 8);
                    if StrEndsWith(formIdItrString, formIdString) then begin
                        armorElement := RecordByIndex(armorFile, k);
                        AddMessage('Found element: ' + formIdItrString + ', ' + EditorID(armorElement));
                        foundElement := true;
                    end;
                end;

                if not foundElement then begin
                    AddMessage('Couldnt find element ' + formIdString);
                end;
                
                // Add to outfit
                MakeOutfit(armorElement, newEditorId);
            end;
        end;
    end;
end;

procedure MakeOutfit(selectedElement: IInterface; newEditorId: String;);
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
    if makeNewOutfitRecord then begin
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

        makeNewOutfitRecord := false;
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
