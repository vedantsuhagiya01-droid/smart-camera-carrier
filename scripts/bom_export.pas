{ ============================================================================
  bom_export.pas  —  Altium Designer DelphiScript
  Exports the project BOM to bom/BOM.csv with Ref, Qty, MPN, Value, Package.
  Run via:  Tools > Run Script > bom_export.pas > ExportBOM
  ============================================================================ }

procedure ExportBOM;
var
  Project    : IProject;
  CompIter   : IComponentIterator;
  Comp       : IComponent;
  ParamIter  : IParameterIterator;
  Param      : IParameter;
  OutFile    : TextFile;
  OutPath    : String;
  MPN, Pkg   : String;
  RefList    : TStringList;
  i          : Integer;
  AllComps   : TStringList;
  Line       : String;
begin
  Project := GetWorkspace.DM_FocusedProject;
  if Project = nil then begin
    ShowMessage('No project open. Open smart_camera_carrier.PrjPcb first.');
    Exit;
  end;

  OutPath := ExtractFilePath(Project.DM_ProjectFileName) + 'bom\BOM_altium_export.csv';
  AssignFile(OutFile, OutPath);
  Rewrite(OutFile);

  WriteLn(OutFile, 'Ref,Value,MPN,Package,Mouser PN,Unit Price (EUR),Notes');

  AllComps := TStringList.Create;
  try
    CompIter := Project.DM_GetComponentIterator(True);
    try
      Comp := CompIter.FirstComponent;
      while Comp <> nil do
      begin
        if not Comp.DM_IsPart then begin
          Comp := CompIter.NextComponent;
          Continue;
        end;

        MPN := '';
        Pkg := '';

        ParamIter := Comp.DM_GetParameterIterator;
        try
          Param := ParamIter.FirstParameter;
          while Param <> nil do begin
            if LowerCase(Param.DM_Name) = 'mpn'     then MPN := Param.DM_Value;
            if LowerCase(Param.DM_Name) = 'package'  then Pkg := Param.DM_Value;
            Param := ParamIter.NextParameter;
          end;
        finally
          ParamIter.Free;
        end;

        Line := '"' + Comp.DM_PhysicalDesignator + '",' +
                '"' + Comp.DM_Value              + '",' +
                '"' + MPN                         + '",' +
                '"' + Pkg                         + '",,,';
        AllComps.Add(Line);

        Comp := CompIter.NextComponent;
      end;
    finally
      CompIter.Free;
    end;

    AllComps.Sort;
    for i := 0 to AllComps.Count - 1 do
      WriteLn(OutFile, AllComps[i]);

  finally
    AllComps.Free;
  end;

  CloseFile(OutFile);
  ShowMessage('BOM exported to: ' + OutPath);
end;
