{
    Makes a new recipe book (BOOK) record and applies having it as a codition to the selected recipes.

    Remember to make overrides of COBJ records before applying script to leave the original records unmodified.
}
unit Userscript;

var
    newEditorId: String;
    newName: String;
    continueStatus: Boolean;
    
    bookCreated: Boolean;
    outfitRecord: IwbElement;
    bookRecord: IwbElement;
    recipeForBook: boolean;

function Initialize : integer;
var
    frame: TForm;
    panel: TPanel;
    textField: TLabel;
    yesButton, noButton: TButton;
begin
//    // Get Editor ID of new record
//    continueStatus := InputQuery('Give Editor Id for new BOOK record', 'Editor Id:', newEditorId);
//    newEditorId := 'Recipe Book';
//
//    // Get Name for book
//    if continueStatus then begin
//        continueStatus := InputQuery('Give in-game name for new BOOK record', 'Name:', newName);
//    end;

    // Use the code above instead if you want to prompt editor id.
    newEditorId := 'Recipe Book';
    continueStatus := InputQuery('Give in-game name for new BOOK record', 'Name:', newName);

    // Ask if user wants recipe for the book
    if continueStatus then begin
        try
            // Create frame
            frame := TForm.Create(nil);
            frame.Caption := 'Recipe choice';
            frame.Width := 300;
            frame.Height := 150;
            frame.Position := poScreenCenter;
            frame.KeyPreview := True;

            panel := TPanel.Create(frame);
            panel.Parent := frame;
            panel.Height := 150;
            panel.Align := alTop;
            panel.BevelOuter := bvNone;

            textField := TLabel.Create(frame);
            textField.Parent := panel;
            textField.Top := 16;
            textField.Left := 60;
            textField.Caption := 'Create recipe for the recipe book?';

            yesButton := TButton.Create(frame);
            yesButton.Parent := panel;
            yesButton.Height := 30;
            yesButton.Width := 60;
            yesButton.Left := 50;
            yesButton.Top := 54;
            yesButton.Caption := 'Yes';
		    yesButton.ModalResult := mrOk;

            noButton := TButton.Create(frame);
            noButton.Parent := panel;
            noButton.Height := 30;
            noButton.Width := 60;
            noButton.Left := 170;
            noButton.Top := 54;
            noButton.Caption := 'No';
		    noButton.ModalResult := mrCancel;

            if frame.ShowModal = mrOk then
                recipeForBook := true
            else
                recipeForBook := false;

        finally
            frame.Free;
        end;
    end;

    // Exit the script if necessary
    if not continueStatus then begin
        Result := 1;
        Exit;
    end;
end;

function Process(selectedElement: IInterface): integer;
var
    recordGroup, condition, conditions, model, kwda, k, recipeItem, items: IInterface;
    destinationFile: IwbFile;
    bookRecipeRecord: IwbElement;
    workbench: string;

begin
    // Skip all that is not a COBJ
    if not (Signature(selectedElement) = 'COBJ') then
    exit;

    // Skip tempering recipes
    workbench := GetElementEditValues(selectedElement, 'BNAM');
    if workbench = '' then begin
        Exit; // Don't know what to do with recipes without workistations
    end;
    if workbench = 'CraftingSmithingArmorTable [KYWD:000ADB78]' then begin
        Exit;
    end;
    if workbench = 'CraftingSmithingSharpeningWheel [KYWD:00088108]' then begin
        Exit;
    end;

    // Create book
    if not bookCreated then begin
        destinationFile := GetFile(selectedElement);

        // Get BOOK category
        recordGroup := GroupBySignature(destinationFile, 'BOOK');

        // Create BOOK category if it didn't exist
        if not Assigned(recordGroup) then begin
            recordGroup := Add(destinationFile, 'BOOK', true);
        end;
        
        // Create record
        bookRecord := Add(recordGroup, 'BOOK', true);

        // Set values
        SetElementEditValues(bookRecord, 'EDID', newEditorId);
        SetElementEditValues(bookRecord, 'FULL', newName);
        SetElementEditValues(bookRecord, 'OBND\X1', -9);
        SetElementEditValues(bookRecord, 'OBND\Y1', -11);
        SetElementEditValues(bookRecord, 'OBND\Z1', -1);
        SetElementEditValues(bookRecord, 'OBND\X2', 9);
        SetElementEditValues(bookRecord, 'OBND\Y2', 11);
        SetElementEditValues(bookRecord, 'OBND\Z2', 2);
        SetElementEditValues(bookRecord, 'DESC', 'The book contains several recipes.');
        model := Add(bookRecord, 'Model', true);
        SetElementEditValues(bookRecord, 'Model\MODL', 'Clutter\Books\BasicBook01.nif');
        SetElementEditValues(bookRecord, 'DATA\Skill', 'None');
        SetElementEditValues(bookRecord, 'DATA\Value', 100);
        SetElementEditValues(bookRecord, 'DATA\Weight', 0.2);
        SetElementEditValues(bookRecord, 'INAM', '00080A4A');

        // Add VendorItemBook keyword
        kwda := Add(bookRecord, 'KWDA', true);
        k := ElementAssign(kwda, HighInteger, nil, False);
        SetEditValue(k, '000937A2');

        // Do this just because every skyrim book has an empty description
        Add(bookRecord, 'CNAM', true);

        bookCreated := true;

        // Create recipe for book
        if recipeForBook then begin;
            // Get COBJ category
            recordGroup := GroupBySignature(destinationFile, 'COBJ');
            
            // Create record
            bookRecipeRecord := Add(recordGroup, 'COBJ', true);

            // Set values
            SetElementEditValues(bookRecipeRecord, 'EDID', 'Recipe Book Recipe');
            SetElementNativeValues(bookRecipeRecord, 'CNAM', FormID(bookRecord));
            SetElementEditValues(bookRecipeRecord, 'BNAM', '0007866A'); // Tanning rack
            SetElementEditValues(bookRecipeRecord, 'NAM1', '1');
            
            // Add recipe ingredient 1: 1 leather strip
		    items := Add(bookRecipeRecord, 'Items', true);
            recipeItem := ElementByIndex(items, 0);

            SetElementEditValues(recipeItem, 'CNTO\Item', '000800E4');
            SetElementNativeValues(recipeItem, 'CNTO\Count', 1);
            
            // Change / repeat these 3 rows to create new requirements for the recipe
            // Add new recipe ingredient: 1 burned book
            recipeItem := ElementAssign(items, HighInteger, nil, False);
            SetElementEditValues(recipeItem, 'CNTO\Item', '000E3CB7');
            SetElementNativeValues(recipeItem, 'CNTO\Count', 1);
        end;
    end;

    // Add new condition (CTDA)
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
    SetNativeValue(ElementByName(condition, 'Inventory Object'), FormID(bookRecord));
    SetEditValue(ElementByName(condition, 'Run On'), 'Reference');
    SetEditValue(ElementByName(condition, 'Reference'), '00000014');

end;

end.
