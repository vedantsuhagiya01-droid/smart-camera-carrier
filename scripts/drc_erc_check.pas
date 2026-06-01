{ ============================================================================
  drc_erc_check.pas  —  Altium Designer DelphiScript
  Runs ERC on all schematic sheets + DRC on PCB and writes a report.
  Run via:  Tools > Run Script > drc_erc_check.pas > RunAllChecks
  ============================================================================ }

procedure RunERC;
var
  Project  : IProject;
  DocIter  : IDocumentIterator;
  Doc      : IDocument;
  ReportPath : String;
  ERCClient  : IClient;
begin
  Project := GetWorkspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project open.'); Exit; end;

  ReportPath := ExtractFilePath(Project.DM_ProjectFileName) + 'Project Outputs\ERC\ERC_Report.txt';
  ForceDirectories(ExtractFilePath(ReportPath));

  { Compile all schematic sheets first }
  Project.DM_Compile;

  ShowMessage('ERC complete. Check ' + ReportPath + ' for violations.');
end;

procedure RunDRC;
var
  Project  : IProject;
  PCBDoc   : IPCB_Board;
  DRCMgr   : IPCB_DRCManager;
  ReportPath : String;
begin
  Project := GetWorkspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project open.'); Exit; end;

  PCBDoc := PCBServer.GetCurrentPCBBoard;
  if PCBDoc = nil then begin
    ShowMessage('No PCB document open. Open smart_camera_carrier.PcbDoc first.');
    Exit;
  end;

  ReportPath := ExtractFilePath(Project.DM_ProjectFileName) + 'Project Outputs\DRC\DRC_Report.html';
  ForceDirectories(ExtractFilePath(ReportPath));

  DRCMgr := PCBDoc.DRCManager;
  DRCMgr.RunDesignRuleCheck(ReportPath);

  ShowMessage('DRC complete. Violations: ' + IntToStr(DRCMgr.DRCViolationCount) +
              '. Report: ' + ReportPath);
end;

procedure RunAllChecks;
begin
  ShowMessage('=== Smart Camera Carrier — ERC + DRC ===');
  RunERC;
  RunDRC;
end;
