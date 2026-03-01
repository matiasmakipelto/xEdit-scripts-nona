{
    Add conditions to recipes.

    Supported conditions: Perk, Item

    Skips custom workstations.
    Skips skyrim.esm and the other big dlcs. As a good practise, you should make overrides of recipes and then edit those.
    To easily make overrides of recipes, apply a filter to plugins using COBJ record signature.
}
unit Userscript;

const
    forbiddenPlugins = 'skyrim.esm update.esm dawnguard.esm hearthfires.esm dragonborn.esm';
    hexDigits = '0123456789abcdef';

var
    recipeBookFormID, perkFormID: string;
    recipeBookRecord, perkRecord: IwbElement;
    recipeBookPluginName, perkPluginName: string;
    keywordFormID1, keywordFormID2, keywordFormID3: string;
    inputField1, inputField2, inputField3, inputField4, inputField5: TLabeledEdit;
    forge, skyforge, tanningRack, armorTable, sharpeningWheel, smelter, cookpot: TCheckBox;
    progress: integer;
    tmpTotal: integer;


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
// Called first
function Initialize : integer;
var
    frame: TForm;
    panel: TPanel;
    textField1, textField2, textField3, textField4, textField5, textField6, textField7: TLabel;
    yesButton, noButton: TButton;
    continueExecution: Boolean;

begin
    try
        // Create frame
        frame := TForm.Create(nil);
        frame.Caption := 'Recipe choice';
        frame.Width := 385;
        frame.Height := 680;
        frame.Position := poScreenCenter;
        frame.KeyPreview := True;

        panel := TPanel.Create(frame);
        panel.Parent := frame;
        panel.Height := 680;
        panel.Align := alTop;
        panel.BevelOuter := bvNone;

        textField1 := TLabel.Create(frame);
        textField1.Parent := panel;
        textField1.Top := 10;
        textField1.Left := 16;
        textField1.Caption := 'Item to add as condition to the recipe (e.g. recipe book).' + #13#10 + 'Leave empty to not add item condition.';

        inputField1 := TLabeledEdit.Create(frame);
        inputField1.Parent := panel;
        inputField1.LabelPosition := lpLeft;
        inputField1.EditLabel.Caption := 'Item FormID';
        inputField1.Left := 79;
        inputField1.Top := textField1.Top + 32;
        inputField1.Width := 250;
        inputField1.OnChange := inputField1OnChange;

        textField2 := TLabel.Create(frame);
        textField2.Parent := panel;
        textField2.Top := inputField1.Top + 48;
        textField2.Left := 16;
        textField2.Caption := 'Perk to add as condition to the recipe.' + #13#10 + 'Leave empty to not add perk condition.';

        inputField2 := TLabeledEdit.Create(frame);
        inputField2.Parent := panel;
        inputField2.LabelPosition := lpLeft;
        inputField2.EditLabel.Caption := 'Perk FormID';
        inputField2.Left := 79;
        inputField2.Top := textField2.Top + 32;
        inputField2.Width := 250;
        inputField2.OnChange := inputField2OnChange;

        textField3 := TLabel.Create(frame);
        textField3.Parent := panel;
        textField3.Top := inputField2.Top + 48;
        textField3.Left := 16;
        textField3.Caption := 'Only apply to recipes with the following keywords in the created' + #13#10 + 'object. Leave all empty to apply to every recipe';

        inputField3 := TLabeledEdit.Create(frame);
        inputField3.Parent := panel;
        inputField3.LabelPosition := lpLeft;
        inputField3.EditLabel.Caption := 'Keyword FormID1';
        inputField3.Left := 106;
        inputField3.Top := textField3.Top + 32;
        inputField3.Width := 223;
        inputField3.OnChange := inputField3OnChange;

        inputField4 := TLabeledEdit.Create(frame);
        inputField4.Parent := panel;
        inputField4.LabelPosition := lpLeft;
        inputField4.EditLabel.Caption := 'Keyword FormID2';
        inputField4.Left := 106;
        inputField4.Top := inputField3.Top + 30;
        inputField4.Width := 223;
        inputField4.OnChange := inputField4OnChange;

        inputField5 := TLabeledEdit.Create(frame);
        inputField5.Parent := panel;
        inputField5.LabelPosition := lpLeft;
        inputField5.EditLabel.Caption := 'Keyword FormID3';
        inputField5.Left := 106;
        inputField5.Top := inputField4.Top + 30;
        inputField5.Width := 223;
        inputField5.OnChange := inputField5OnChange;

        textField4 := TLabel.Create(frame);
        textField4.Parent := panel;
        textField4.Top := inputField5.Top + 48;
        textField4.Left := 16;
        textField4.Caption := 'Normal recipes';

        forge := TCheckBox.Create(frame);
        forge.Parent := panel;
		forge.State := cbChecked;
        forge.Left := 15;
        forge.Top := textField4.Top + 20;
        forge.Width := 320;
        forge.Caption := 'Apply to recipes using forge';

        skyforge := TCheckBox.Create(frame);
        skyforge.Parent := panel;
		skyforge.State := cbChecked;
        skyforge.Left := 15;
        skyforge.Top := forge.Top + 20;
        skyforge.Width := 320;
        skyforge.Caption := 'Apply to recipes using skyforge';

        tanningRack := TCheckBox.Create(frame);
        tanningRack.Parent := panel;
		tanningRack.State := cbChecked;
        tanningRack.Left := 15;
        tanningRack.Top := skyforge.Top + 20;
        tanningRack.Width := 320;
        tanningRack.Caption := 'Apply to recipes using tanning rack';

        textField5 := TLabel.Create(frame);
        textField5.Parent := panel;
        textField5.Top := tanningRack.Top + 30;
        textField5.Left := 16;
        textField5.Caption := 'Tempering recipes';

        armorTable := TCheckBox.Create(frame);
        armorTable.Parent := panel;
        armorTable.Left := 15;
        armorTable.Top := textField5.Top + 20;
        armorTable.Width := 320;
        armorTable.Caption := 'Apply to recipes using armor table';

        sharpeningWheel := TCheckBox.Create(frame);
        sharpeningWheel.Parent := panel;
        sharpeningWheel.Left := 15;
        sharpeningWheel.Top := armorTable.Top + 20;
        sharpeningWheel.Width := 320;
        sharpeningWheel.Caption := 'Apply to recipes using sharpening wheel';

        textField6 := TLabel.Create(frame);
        textField6.Parent := panel;
        textField6.Top := sharpeningWheel.Top + 30;
        textField6.Left := 16;
        textField6.Caption := 'Dismantling recipes';

        smelter := TCheckBox.Create(frame);
        smelter.Parent := panel;
        smelter.Left := 15;
        smelter.Top := textField6.Top + 20;
        smelter.Width := 320;
        smelter.Caption := 'Apply to recipes using smelter';

        textField7 := TLabel.Create(frame);
        textField7.Parent := panel;
        textField7.Top := smelter.Top + 30;
        textField7.Left := 16;
        textField7.Caption := 'Cooking recipes';

        cookpot := TCheckBox.Create(frame);
        cookpot.Parent := panel;
        cookpot.Left := 15;
        cookpot.Top := textField7.Top + 20;
        cookpot.Width := 320;
        cookpot.Caption := 'Apply to recipes using cookpot';

        yesButton := TButton.Create(frame);
        yesButton.Parent := panel;
        yesButton.Height := 30;
        yesButton.Width := 60;
        yesButton.Left := 80;
        yesButton.Top := cookpot.Top + 40;
        yesButton.Caption := 'Ok';
        yesButton.ModalResult := mrOk;

        noButton := TButton.Create(frame);
        noButton.Parent := panel;
        noButton.Height := 30;
        noButton.Width := 60;
        noButton.Left := 220;
        noButton.Top := yesButton.Top;
        noButton.Caption := 'Cancel';
        noButton.ModalResult := mrCancel;

        if frame.ShowModal = mrOk then begin;
            continueExecution := true;
        end else begin
            continueExecution := false;
        end;
    finally
        frame.Free;
    end;

    if not continueExecution then begin
        Result := 1;
        exit;
    end;
    
    if (not (Assigned(recipeBookFormID))) and
       (not (Assigned(perkFormID))) then begin
        AddMessage('Nothing to do.');
        Result := 1;
        exit;
    end;

    if Assigned(recipeBookFormID) then begin
        // Check if recipe book exists
        // Terminate if given book doesn't exist
        recipeBookRecord := FindElementWithFormID(recipeBookFormID);
        if not Assigned(recipeBookRecord) then begin
            AddMessage('No recipe book found with given formID');
            Result := -1;
            exit;
        end;
        recipeBookPluginName := GetFileName(GetFile(recipeBookRecord));
    end;

    if Assigned(perkFormID) then begin
        // Check if perk exists
        // Terminate if given perk doesn't exist
        perkRecord := FindElementWithFormID(perkFormID);
        if not Assigned(perkRecord) then begin
            AddMessage('No perk found with given formID');
            Result := -1;
            exit;
        end;
        perkPluginName := GetFileName(GetFile(perkRecord));
    end;
end;

//===========================================================================
// on key down event handler for inputField1
procedure inputField1OnChange(Sender: TObject);
begin
  recipeBookFormID := LowerCase(inputField1.Text);
end;

//===========================================================================
// on key down event handler for inputField2
procedure inputField2OnChange(Sender: TObject);
begin
  perkFormID := LowerCase(inputField2.Text);
end;

//===========================================================================
// on key down event handler for inputField3
procedure inputField3OnChange(Sender: TObject);
begin
  keywordFormID1 := LowerCase(inputField3.Text);
end;

//===========================================================================
// on key down event handler for inputField4
procedure inputField4OnChange(Sender: TObject);
begin
  keywordFormID2 := LowerCase(inputField4.Text);
end;

//===========================================================================
// on key down event handler for inputField5
procedure inputField5OnChange(Sender: TObject);
begin
  keywordFormID3 := LowerCase(inputField5.Text);
end;

//===========================================================================
// returns true if contains the keyword, false otherwise
function ContainsKeyword(selectedElement: IInterface; keywordToFind: string): boolean;
var
    returnValue: boolean;
    createdObject, keyword: IInterface;
    createdObjectKeywords : IwbElement;
    i: integer;

begin
    // No need to check items
    if keywordToFind = '' then begin
        Result := true;
        exit;
    end;
    
    returnValue := false;

    createdObject := LinksTo(ElementByName(selectedElement, 'CNAM - Created Object'));
    if Assigned(createdObject) then begin
        createdObjectKeywords := ElementBySignature(createdObject, 'KWDA');
        for i := Pred(ElementCount(createdObjectKeywords)) downto 0 do begin
            keyword := LinksTo(ElementByIndex(createdObjectKeywords, i));
            if keywordToFind = LowerCase(IntToHex(FormID(keyword), 8)) then begin
                returnValue := true;
            end;
        end;
    end else begin
        // Recipe doesn't create anything. (wtf?)
        AddMessage('Recipe ' + EditorID(selectedElement) + ' was skipped. It doesn''t create anything');
        returnValue := false;
        exit;
    end;

    Result := returnValue;
end;

//===========================================================================
function EditValueStringToFormID(text: string): string;
begin
    Result := copy(text, Length(text) - 8, 8);
end;

//===========================================================================
// Called for every selected item
function Process(selectedElement: IInterface): integer;
var
    workbench: string;
    createdObject, keyword: IInterface;
    createdObjectKeywords : IwbElement;
    i: integer;
    conditions: IInterface;
    condition: IwbElement;
    recipeFunction: string;
    inventoryObject, perk: string;
    applyRecipeBook, applyPerk, hasRecipeBook, hasPerk: boolean;

begin
    // Prevent edit to Skyrim.esm, Update.esm, Dawnguard.esm, HearthFires.esm, and Dragonborn.esm
    if (pos(LowerCase(GetFileName(selectedElement)), forbiddenPlugins) <> 0) then begin
        AddMessage('failed');
        exit;
    end;

    // Skip all that is not a COBJ
    if not (Signature(selectedElement) = 'COBJ') then
        exit;

    progress := progress + 1;
    if progress mod 100 = 0 then begin
        AddMessage(IntToStr(progress) + ' recipes processed');
    end;

    // Skip recipes that use wrong workstations
    workbench := GetElementEditValues(selectedElement, 'BNAM');
    if workbench = '' then begin
        exit; // Don't know what to do with recipes without workstations
    end;
    if (not (workbench = 'CraftingSmithingForge [KYWD:00088105]')) and
       (not (workbench = 'CraftingSmithingSkyforge [KYWD:000F46CE]')) and
       (not (workbench = 'CraftingTanningRack [KYWD:0007866A]')) and
       (not (workbench = 'CraftingSmithingArmorTable [KYWD:000ADB78]')) and
       (not (workbench = 'CraftingSmithingSharpeningWheel [KYWD:00088108]')) and
       (not (workbench = 'CraftingSmelter [KYWD:000A5CCE]')) and
       (not (workbench = 'CraftingCookpot [KYWD:000A5CB3]')) then begin
        AddMessage('Skipped unknown workstation ' + workbench);
        exit;
    end;
    if not forge.Checked then begin
        if workbench = 'CraftingSmithingForge [KYWD:00088105]' then begin
            exit;
        end;
    end;
    if not skyforge.Checked then begin
        if workbench = 'CraftingSmithingSkyforge [KYWD:000F46CE]' then begin
            exit;
        end;
    end;
    if not tanningRack.Checked then begin
        if workbench = 'CraftingTanningRack [KYWD:0007866A]' then begin
            exit;
        end;
    end;
    if not armorTable.Checked then begin
        if workbench = 'CraftingSmithingArmorTable [KYWD:000ADB78]' then begin
            exit;
        end;
    end;
    if not sharpeningWheel.Checked then begin
        if workbench = 'CraftingSmithingSharpeningWheel [KYWD:00088108]' then begin
            exit;
        end;
    end;
    if not smelter.Checked then begin
        if workbench = 'CraftingSmelter [KYWD:000A5CCE]' then begin
            exit;
        end;
    end;
    if not cookpot.Checked then begin
        if workbench = 'CraftingCookpot [KYWD:000A5CB3]' then begin
            exit;
        end;
    end;


    // Skip recipes with wrong keywords in created item
    if Assigned(keywordFormID1) then begin
        if not ContainsKeyword(selectedElement, keywordFormID1) then begin
            exit;
        end;
    end;
    if Assigned(keywordFormID2) then begin
        if not ContainsKeyword(selectedElement, keywordFormID2) then begin
            exit;
        end;
    end;
    if Assigned(keywordFormID3) then begin
        if not ContainsKeyword(selectedElement, keywordFormID3) then begin
            exit;
        end;
    end;

    // Make sure target doesn't already have condition we will add
    if Assigned(recipeBookPluginName) then
        applyRecipeBook := true
    else
        applyRecipeBook := false;
    
    if Assigned(perkPluginName) then
        applyPerk := true
    else
        applyPerk := false;
    
    hasRecipeBook := false;
    if applyRecipeBook then begin
        conditions := ElementByName(selectedElement, 'Conditions');
        if Assigned(conditions) then begin
            for i := 0 to Pred(ElementCount(conditions)) do begin
                condition := ElementBySignature(ElementByIndex(conditions, i), 'CTDA');
                recipeFunction := GetEditValue(ElementByIndex(condition, 3));

                if recipeFunction <> 'GetItemCount' then
                    continue;

                inventoryObject := EditValueStringToFormID(GetEditValue(ElementByName(condition, 'Inventory Object')));
                if CompareText(inventoryObject, recipeBookFormID) = 0 then begin
                    hasRecipeBook := true;
                end;
            end;
        end;
    end;

    hasPerk := false;
    if applyPerk then begin
        conditions := ElementByName(selectedElement, 'Conditions');
        if Assigned(conditions) then begin
            for i := 0 to Pred(ElementCount(conditions)) do begin
                condition := ElementBySignature(ElementByIndex(conditions, i), 'CTDA');
                recipeFunction := GetEditValue(ElementByIndex(condition, 3));

                if recipeFunction <> 'HasPerk' then
                    continue;

                perk := EditValueStringToFormID(GetEditValue(ElementByName(condition, 'Perk')));
                if CompareText(perk, perkFormID) = 0 then begin
                    hasPerk := true;
                end;
            end;
        end;
    end;

    // Do we have anything left to do?
    if (not applyRecipeBook or hasRecipeBook) and (not applyPerk or hasPerk) then begin
        exit;
    end;

    // Add master if necessary and possible
    if not (GetFileName(GetFile(selectedElement)) = recipeBookPluginName) then begin
        AddMasterIfMissing(GetFile(selectedElement), recipeBookPluginName);
    end;

    // Add recipe condition
    if applyRecipeBook and not hasRecipeBook then begin
        conditions := ElementByName(selectedElement, 'Conditions');
        if not Assigned(conditions) then begin
            Add(selectedElement, 'Conditions', true);
            condition := ElementByPath(selectedElement, 'Conditions\Condition\CTDA');
        end else begin
            ElementAssign(conditions, HighInteger, nil, false);
            conditions := ElementByName(selectedElement, 'Conditions');
            condition := ElementBySignature(ElementByIndex(conditions, ElementCount(conditions) - 1), 'CTDA');
        end;

        // Set condition values
        SetEditValue(ElementByIndex(condition, 0), '11000000');
        SetEditValue(ElementByIndex(condition, 2), 1.000000);
        SetEditValue(ElementByIndex(condition, 3), 'GetItemCount');
        SetEditValue(ElementByName(condition, 'Inventory Object'), Name(recipeBookRecord));
    end;

    // Add perk condition
    if applyPerk and not hasPerk then begin
        conditions := ElementByName(selectedElement, 'Conditions');
        if not Assigned(conditions) then begin
            Add(selectedElement, 'Conditions', true);
            condition := ElementByPath(selectedElement, 'Conditions\Condition\CTDA');
        end else begin
            ElementAssign(conditions, HighInteger, nil, false);
            conditions := ElementByName(selectedElement, 'Conditions');
            condition := ElementBySignature(ElementByIndex(conditions, ElementCount(conditions) - 1), 'CTDA');
        end;

        // Set condition values
        SetEditValue(ElementByIndex(condition, 0), '10000000');
        SetEditValue(ElementByIndex(condition, 2), 1.000000);
        SetEditValue(ElementByIndex(condition, 3), 'HasPerk');
        SetEditValue(ElementByName(condition, 'Perk'), Name(perkRecord));
    end;
end;

end.