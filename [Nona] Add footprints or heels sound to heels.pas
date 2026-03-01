{
    Adds footprints and/or heels sound to high heels.
    High heels are recognized by looking at nif files.

    Does not add duplicate keywords. Does not check if element with heel sounds are boots.
}
unit Userscript;

uses 'lib\mteFunctions';

const
    minimumHeelHeight = 3.5; // If z offset is greater than this, the item is high heel.

var
    printNumber: Integer;
    checkHeels, heelsSound, destinationFile: IInterface;
    addFootprints, addSound, createNewFile, checkArchives, fileEdited: Boolean;
    archives: TwbFastStringList;
    archiveAssets, archiveIndex: TStringList;

function Initialize : integer;
var
    i: integer;
    frm: TForm;
    frm2: TForm;
    clb: TCheckListBox;
    panel: TPanel;
    yesButton, noButton: TButton;
    footprints, sound, oldFile, archives: TCheckBox;

begin
    footprints := False;
    sound := False;
    oldFile := False;
    checkArchives := False;
    fileEdited := False;

    try
        // Get settings
        frm2 := TForm.Create(nil);
        frm2.Caption := 'Select operations';
        frm2.Width := 200;
        frm2.Height := 210;
        frm2.Position := poScreenCenter;
        frm2.KeyPreview := True;

        panel := TPanel.Create(frm2);
        panel.Parent := frm2;
        panel.Height := 400;
        panel.Align := alTop;
        panel.BevelOuter := bvNone;

        footprints := TCheckBox.Create(frm2);
        footprints.Parent := panel;
        footprints.State := cbChecked;
        footprints.Left := 15;
        footprints.Width := 155;
        footprints.Top := 15;
        footprints.Caption := 'Add footprints';

        sound := TCheckBox.Create(frm2);
        sound.Parent := panel;
        sound.State := cbChecked;
        sound.Left := 15;
        sound.Width := 155;
        sound.Top := footprints.Top + 25;
        sound.Caption := 'Add heels sound';

        oldFile := TCheckBox.Create(frm2);
        oldFile.Parent := panel;
        oldFile.State := cbChecked;
        oldFile.Left := 15;
        oldFile.Width := 155;
        oldFile.Top := sound.Top + 25;
        oldFile.Caption := 'Modify original plugins';
        sound.Caption := 'Add heels sound';

        archives := TCheckBox.Create(frm2);
        archives.Parent := panel;
        //archives.State := cbChecked;
        archives.Left := 15;
        archives.Width := 155;
        archives.Top := oldFile.Top + 25;
        archives.Caption := 'Check inside archives (slow)';

        yesButton := TButton.Create(frm2);
        yesButton.Parent := panel;
        yesButton.Height := 30;
        yesButton.Width := 60;
        yesButton.Left := 15;
        yesButton.Top := archives.Top + 35;
        yesButton.Caption := 'Ok';
        yesButton.ModalResult := mrOk;

        noButton := TButton.Create(frm2);
        noButton.Parent := panel;
        noButton.Height := 30;
        noButton.Width := 60;
        noButton.Left := yesButton.Left + yesButton.Width + 35;
        noButton.Top := yesButton.Top;
        noButton.Caption := 'Cancel';
        noButton.ModalResult := mrCancel;

        if frm2.ShowModal <> mrOk then begin;
            Result := 1;
            Exit;
        end;

        if footprints.Checked then
            addFootprints := True;
        if sound.Checked then
            addSound := True;
        if not oldFile.Checked then
            createNewFile := True;
        if archives.Checked then
            checkArchives := True;

        // Get new plugin
        if createNewFile then begin
            frm := frmFileSelect;
            // Initialize dialog
            frm.Caption := 'Select a plugin for results';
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
            
            // Nothing was selected
            if not Assigned(destinationFile) then begin
                Result := 1;
                Exit;
            end;
        end;

    finally
        frm2.Free;
        if Assigned(frm) then
            frm.Free;
    end;

    checkHeels := ElementByIndex(GroupBySignature(FileByName('footprints-heelsAddon.esp'), 'KYWD'), 0);
    heelsSound := ElementByIndex(GroupBySignature(FileByName('Heels Sound.esm'), 'FSTS'), 0);

    if checkArchives then
        InitializeArchives();
end;

procedure InitializeArchives();
var
    assets: TwbFastStringList;
    i, j, count: Integer;

begin
    AddMessage('Indexing archive files');

    archiveIndex := TStringList.Create;
    archiveAssets := TStringList.Create;
    archives := TwbFastStringList.Create;
    assets := TwbFastStringList.Create;
    ResourceContainerList(archives);

    count := 0;
    for i := 0 to Pred(archives.Count) do begin
        // Skip data folder
        if pos('data\', lowercase(archives[i])) = Length(archives[i]) - 4 then begin
            archives.Delete(i);
            Continue;
        end;

        assets.Clear;
        ResourceList(archives[i], assets);
        RemoveNonMeshes(assets);
        assets.Sort;
        wbRemoveDuplicateStrings(assets); // doesn't work if not sorted

        archiveIndex.Add(IntToStr(count));
        count := count + assets.Count;
        for j := 0 to Pred(assets.Count) do begin
            archiveAssets.Add(assets[j]);
        end;
    end;

    for i := Pred(archives.Count) downto 0 do begin
        if i > 0 then begin
            if CompareText(archiveIndex[i], archiveIndex[i-1]) = 0 then begin
                archiveIndex.Delete(i-1);
                archives.Delete(i-1);
                i := i - 1;
            end;
        end;
    end;

    assets.Free;
end;

function FindArchive(assetName: string): string;
var
    i, j: Integer;
    found: Boolean;

begin
    found := False;
    for i := 0 to Pred(archiveAssets.Count) do begin
        if CompareText(lowercase(archiveAssets[i]), lowercase(assetName)) = 0 then begin
            for j := 0 to Pred(archiveIndex.Count) do begin
                if StrToInt(archiveIndex[j]) > i then begin
                    found := true;
                    Break;
                end;
            end;
            Break;
        end;
    end;
    if found then begin
        Result := archives[j - 1];
    end else begin
        Result := '';
    end;
end;

procedure RemoveNonMeshes(akList: TwbFastStringList);
var
    i: Integer;
begin
    for i := Pred(akList.Count) downto 0 do begin
        if pos('meshes', lowercase(akList[i])) <> 1 then begin
            akList.Delete(i);
        end else begin
            if pos('.nif', lowercase(akList[i])) = 0 then begin
                akList.Delete(i);
            end;
        end;;
    end;
end;




function Process(selectedElement: IInterface): integer;
var
    armature, nifFilename, keywords, newKeyword, newElement, newKeywords, footstepSound, heelssoundDestinationFile, footprintDestinationFile, tmp: IInterface;
    nif: TwbNifFile;
    block: TwbNifBlock;
    isHighHeel, hasCheckHeels, hasHeelsSound: Boolean;
    i: Integer;
    bodyslots, sdtaData, archiveName: String;
    offset: Float;

begin
    isHighHeel := false;

    // Log if applying to long load orders
    printNumber := printNumber + 1;
    if printNumber mod 50000 = 0 then begin
        AddMessage(IntToStr(printNumber) + ' records processed');
    end;

    // Skip all that is not an ARMO
    if not (Signature(selectedElement) = 'ARMO') then
    exit;

    // Use winning override if it exists
    if not isWinningOverride(selectedElement) then begin
        selectedElement := WinningOverride(selectedElement);
    end;

    // Armature exists
    armature := ElementByPath(selectedElement, 'Armature');
    if not Assigned(armature) then
    exit;
    
    // Get (first) armature element
    armature := LinksTo(ElementByPath(armature,'MODL'));

    // Use winning override if it exists
    if not isWinningOverride(armature) then begin
        armature := WinningOverride(armature);
    end;

    // Skip armature that isn't boots
    bodyslots := GetElementEditValues(armature, 'BOD2\First Person Flags');
    if not Assigned(bodyslots) then
        bodyslots := GetElementEditValues(armature, 'BODT\First Person Flags');

    if (Length(bodyslots) = 0) or (Length(bodyslots) < 8) then
    exit;
    
    if bodyslots[8] <> '1' then
    exit;

    // See if boots are high heels using extra data in nif
    try
        try
            nif := TwbNifFile.Create;
            nifFilename := GetElementEditValues(armature, 'Female world model\MOD3');
            if not Assigned(nifFilename) then begin // For new SSEEdit version
                nifFilename := GetElementEditValues(armature, 'Female biped model\MOD3');
            end;
            if not Assigned(nifFilename) then begin // For male only high heels
                nifFilename := GetElementEditValues(armature, 'Male world model\MOD2');
            end;
            if not Assigned(nifFilename) then begin
                nifFilename := GetElementEditValues(armature, 'Male biped model\MOD2');
            end;

            // If doesn't start with meshes, add it. For some reason, Skyrim works even when there are two meshes folders, so we need to check for that case.
            if pos('meshes\', lowercase(nifFilename)) <> 1 then begin
                nifFilename := 'meshes\' + nifFilename;
            end;

            if not checkArchives then begin
                nif.LoadFromFile(DataPath + nifFilename);
            end else begin
                try
                    nif.LoadFromFile(DataPath + nifFilename);
                except
                    archiveName := FindArchive(nifFilename);
                    nif.LoadFromResource(archiveName, nifFilename);
                end;
            end;

            // Find extra data with offset
            for i := 0 to Pred(nif.BlocksCount) do begin
                block := nif.Blocks[i];

                if block.BlockType = 'NiStringExtraData' then begin
                    if lowercase(block.EditValues['Name']) = 'sdta' then begin
                        sdtaData := block.EditValues['Data'];

                        if pos('npc', lowercase(sdtaData)) <> 0 then begin
                            // Example sdtaData: [{"name":"NPC","pos":[0, 0, 10.00]}]
                            sdtaData := copy(sdtaData, pos('pos', lowercase(sdtaData)), Length(sdtaData));
                            sdtaData := copy(sdtaData, pos(',', lowercase(sdtaData)) + 1, Length(sdtaData));
                            sdtaData := copy(sdtaData, pos(',', lowercase(sdtaData)) + 2, Length(sdtaData));
                            sdtaData := copy(sdtaData, 0, pos(']', lowercase(sdtaData)) - 1);
                            offset := StrToFloat(sdtaData);

                            if offset >= minimumHeelHeight then begin
                                isHighHeel := true;
                                Break;
                            end;
                        end;
                    end;
                end;

                if block.BlockType = 'NiFloatExtraData' then begin
                    if lowercase(block.EditValues['Name']) = 'hh_offset' then begin
                        offset := StrToFloat(block.EditValues['Float Data']);
                        if offset >= minimumHeelHeight then begin
                            isHighHeel := true;
                            Break;
                        end;
                    end;
                end;
            end;
        except
            if not checkArchives then begin
                AddMessage('Could not look data in mesh. Mesh is likely in a bsa archive, or the mesh has not been built with bodyslide.');
                AddMessage(DataPath + nifFilename);
                AddMessage(Name(armature));
                AddMessage(Name(selectedElement));
                AddMessage(GetFileName(GetFile(armature)));
                AddMessage(' ');
                exit;
            end else begin
                AddMessage('Error loading following file. File not found. Try building the mesh in bodyslide.');
                AddMessage(nifFilename);
                AddMessage(Name(armature));
                AddMessage(Name(selectedElement));
                AddMessage(GetFileName(GetFile(armature)));
                AddMessage(archiveName);
                AddMessage(' ');
                exit;
            end;
        end;
    finally
        nif.Free;
    end;

    if not isHighHeel then
    exit;

    if createNewFile then begin
        heelssoundDestinationFile := destinationFile;
        footprintDestinationFile := destinationFile;
    end else begin
        heelssoundDestinationFile := GetFile(armature);
        footprintDestinationFile := GetFile(selectedElement);
    end;

    // Add footprints
    if addFootprints then begin
        // Original record has keywords
        hasCheckHeels := false;
        keywords := ElementByPath(selectedElement, 'KWDA');
        if Assigned(keywords) then begin
            // Keywords contain checkHeels
            for i := 0 to ElementCount(keywords) - 1 do begin
                if (CompareStr(GetEditValue(ElementByIndex(keywords, i)), Name(checkHeels)) = 0) then begin
                    hasCheckHeels := true;
                    Break;
                end;
            end;
        end;

        if not hasCheckHeels then begin
            // Copy record to new file
            // Add masters silently
            if not (lowercase(GetFileName(footprintDestinationFile)) = lowercase(GetFileName(GetFile(selectedElement)))) then begin
                AddMasterIfMissing(footprintDestinationFile, GetFileName(GetFile(selectedElement)));
            end;
            AddMasterIfMissing(footprintDestinationFile, GetFileName(GetFile(checkHeels)));
            // Add masters that didn't get added silently
            // ...yes
            if not (lowercase(GetFileName(footprintDestinationFile)) = lowercase(GetFileName(GetFile(selectedElement)))) then begin
                AddRequiredElementMasters(selectedElement, footprintDestinationFile, False);
            end;
            AddRequiredElementMasters(checkHeels, footprintDestinationFile, False);
            newElement := wbCopyElementToFile(selectedElement, footprintDestinationFile, False, True);

            // Add keywords record if necessary
            if not Assigned(keywords) then begin
                Add(newElement, 'KWDA', true);
            end;

            newKeywords := ElementByPath(newElement, 'KWDA');

            // Add checkHeels
            newKeyword := ElementAssign(newKeywords, HighInteger, nil, False);
            SetEditValue(newKeyword, Name(checkHeels));

            fileEdited := True;
        end;
    end;

    
    // Add heels sound
    if addSound then begin
        // Original record has heels sound
        hasHeelsSound := false;
        footstepSound := ElementByPath(armature, 'SNDD');
        if Assigned(footstepSound) then begin
            if pos('AngelFSTHeelsFootstepSet', GetEditValue(footstepSound)) <> 0 then
                hasHeelsSound := true;

            if pos('zadx', GetEditValue(footstepSound)) = 1 then
                hasHeelsSound := true;
        end;

        if not hasHeelsSound then begin
            // Copy record to new file
            // Add masters
            if not (lowercase(GetFileName(heelssoundDestinationFile)) = lowercase(GetFileName(GetFile(armature)))) then begin
                AddMasterIfMissing(heelssoundDestinationFile, GetFileName(GetFile(armature)));
            end;
            AddMasterIfMissing(heelssoundDestinationFile, GetFileName(GetFile(heelsSound)));
            if not (lowercase(GetFileName(heelssoundDestinationFile)) = lowercase(GetFileName(GetFile(armature)))) then begin
                AddRequiredElementMasters(armature, heelssoundDestinationFile, False);
            end;
            AddRequiredElementMasters(heelsSound, heelssoundDestinationFile, False);
            newElement := wbCopyElementToFile(armature, heelssoundDestinationFile, False, True);

            SetElementEditValues(newElement, 'SNDD', Name(heelsSound));
            
            fileEdited := True;
        end;
    end;
    
    // Fix masters if plugin changes and we have modified it
    if fileEdited then begin
        SortMasters(heelssoundDestinationFile);
        CleanMasters(heelssoundDestinationFile);
        SortMasters(footprintDestinationFile);
        CleanMasters(footprintDestinationFile);
        fileEdited := False;
    end;
    
end;

//function Finalize: integer;
//begin
//    if checkArchives then begin
//        archives.Free;
//        archiveAssets.Free;
//        archiveIndex.Free;
//    end;
//
//    if fileEdited then begin
//        SortMasters(destinationFile);
//        CleanMasters(destinationFile);
//    end;
//end;

end.