{ ============================================================================
  gerber_export.pas  —  Altium Designer DelphiScript
  Exports Gerber RS-274X + NC Drill files to "Project Outputs\Gerber\"
  Ready for Aisler / JLCPCB / PCBWay submission.
  Run via:  Tools > Run Script > gerber_export.pas > ExportGerbers
  ============================================================================ }

procedure ExportGerbers;
var
  Project   : IProject;
  PCBDoc    : IPCB_Board;
  GerberMgr : IGerberOutputManager;
  OutPath   : String;
begin
  Project := GetWorkspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project open.'); Exit; end;

  PCBDoc := PCBServer.GetCurrentPCBBoard;
  if PCBDoc = nil then begin
    ShowMessage('No PCB document open. Open smart_camera_carrier.PcbDoc first.');
    Exit;
  end;

  OutPath := ExtractFilePath(Project.DM_ProjectFileName) + 'Project Outputs\Gerber\';
  ForceDirectories(OutPath);

  { Layer stackup for 4-layer board:
      GTL  = Top Copper
      G2L  = Inner Layer 1 (GND plane)
      G3L  = Inner Layer 2 (Power plane)
      GBL  = Bottom Copper
      GTO  = Top Overlay
      GBO  = Bottom Overlay
      GTS  = Top Soldermask
      GBS  = Bottom Soldermask
      GTP  = Top Paste
      GKO  = Board Outline (Keep-out)
  }

  RunScript('Gerber', 'Default', OutPath);

  ShowMessage('Gerber export complete.' + #13#10 +
              'Output: ' + OutPath + #13#10 +
              'Submit GTL,G2L,G3L,GBL,GTO,GBO,GTS,GBS,GTP,GKO + .XLN drill file to Aisler.');
end;

procedure ExportDrillFile;
var
  Project : IProject;
  PCBDoc  : IPCB_Board;
  OutPath : String;
begin
  Project := GetWorkspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project open.'); Exit; end;

  PCBDoc := PCBServer.GetCurrentPCBBoard;
  if PCBDoc = nil then begin ShowMessage('No PCB document open.'); Exit; end;

  OutPath := ExtractFilePath(Project.DM_ProjectFileName) + 'Project Outputs\NC Drill\';
  ForceDirectories(OutPath);

  RunScript('NCDrill', 'Default', OutPath);
  ShowMessage('NC Drill file exported to: ' + OutPath);
end;

procedure ExportAll;
begin
  ExportGerbers;
  ExportDrillFile;
  ShowMessage('All fabrication files exported. Zip "Project Outputs\Gerber\" for submission.');
end;
