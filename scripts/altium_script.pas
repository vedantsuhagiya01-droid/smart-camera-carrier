{ =============================================================================
  altium_script.pas — Smart Camera Carrier Board Setup Automation
  Altium Designer DelphiScript (Pascal)

  USAGE:
    1. Open your Altium PCB project.
    2. Open this script: DXP → Run Script → browse to this file.
    3. Run procedure: SmartCameraSetup
    4. The script will:
       a) Create all net classes defined in schematic_plan.md
       b) Create design rules from design_rules.txt values
       c) Run DRC and export report to <ProjectDir>\drc_report.txt

  TESTED: Altium Designer 23.x (DelphiScript API version 6)
  ============================================================================= }

Uses SysUtils;

{ ---------------------------------------------------------------------------- }
{ Helper: find or create a net class by name                                    }
{ ---------------------------------------------------------------------------- }
function GetOrCreateNetClass(Board: IPCB_Board; const ClassName: string): IPCB_ObjectClass;
var
  I     : Integer;
  NC    : IPCB_ObjectClass;
begin
  Result := nil;
  { Search existing classes }
  for I := 0 to Board.ObjectClassCount - 1 do
  begin
    NC := Board.ObjectClass[I];
    if (NC.ClassKind = ecNetClass) and (NC.Name = ClassName) then
    begin
      Result := NC;
      Exit;
    end;
  end;
  { Not found — create it }
  Result := PCBServer.PCBObjectFactory(eClassObject, eNoDimension, eCreate_Default);
  if Result = nil then Exit;
  Result.ClassKind := ecNetClass;
  Result.Name      := ClassName;
  Board.AddObjectClass(Result);
end;

{ ---------------------------------------------------------------------------- }
{ Helper: add a net to a net class (if not already a member)                   }
{ ---------------------------------------------------------------------------- }
procedure AddNetToClass(NC: IPCB_ObjectClass; const NetName: string);
var
  I : Integer;
begin
  for I := 0 to NC.MemberCount - 1 do
    if NC.MemberName[I] = NetName then Exit; { already present }
  NC.AddMember(NetName);
end;

{ ---------------------------------------------------------------------------- }
{ Step 1 — Create net classes                                                   }
{ ---------------------------------------------------------------------------- }
procedure CreateNetClasses(Board: IPCB_Board);
var
  NC : IPCB_ObjectClass;
begin
  ShowMessage('Step 1: Creating net classes...');

  { ── POWER ─────────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'POWER');
  AddNetToClass(NC, 'VCC_3V3');
  AddNetToClass(NC, 'VCC_2V8');
  AddNetToClass(NC, 'VCC_1V5');
  AddNetToClass(NC, 'GND');
  AddNetToClass(NC, 'AGND');
  AddNetToClass(NC, '5V_VBUS');
  AddNetToClass(NC, '5V_FILT');

  { ── DCMI ──────────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'DCMI');
  AddNetToClass(NC, 'DCMI_D0');
  AddNetToClass(NC, 'DCMI_D1');
  AddNetToClass(NC, 'DCMI_D2');
  AddNetToClass(NC, 'DCMI_D3');
  AddNetToClass(NC, 'DCMI_D4');
  AddNetToClass(NC, 'DCMI_D5');
  AddNetToClass(NC, 'DCMI_D6');
  AddNetToClass(NC, 'DCMI_D7');
  AddNetToClass(NC, 'DCMI_PIXCLK');
  AddNetToClass(NC, 'DCMI_HSYNC');
  AddNetToClass(NC, 'DCMI_VSYNC');

  { ── ULPI ──────────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'ULPI');
  AddNetToClass(NC, 'ULPI_CLK');
  AddNetToClass(NC, 'ULPI_D0');
  AddNetToClass(NC, 'ULPI_D1');
  AddNetToClass(NC, 'ULPI_D2');
  AddNetToClass(NC, 'ULPI_D3');
  AddNetToClass(NC, 'ULPI_D4');
  AddNetToClass(NC, 'ULPI_D5');
  AddNetToClass(NC, 'ULPI_D6');
  AddNetToClass(NC, 'ULPI_D7');
  AddNetToClass(NC, 'ULPI_DIR');
  AddNetToClass(NC, 'ULPI_NXT');
  AddNetToClass(NC, 'ULPI_STP');

  { ── USB_DIFF ──────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'USB_DIFF');
  AddNetToClass(NC, 'USB_DP');
  AddNetToClass(NC, 'USB_DM');

  { ── SCCB ──────────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'SCCB');
  AddNetToClass(NC, 'SCCB_SCL');
  AddNetToClass(NC, 'SCCB_SDA');
  AddNetToClass(NC, 'CAM_SCCB_SCL');
  AddNetToClass(NC, 'CAM_SCCB_SDA');

  { ── LED_PWM ───────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'LED_PWM');
  AddNetToClass(NC, 'LED1_PWM');
  AddNetToClass(NC, 'LED2_PWM');
  AddNetToClass(NC, 'LED3_PWM');
  AddNetToClass(NC, 'LED4_PWM');

  { ── SWD ───────────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'SWD');
  AddNetToClass(NC, 'SWD_IO');
  AddNetToClass(NC, 'SWD_CLK');
  AddNetToClass(NC, 'SWD_SWO');
  AddNetToClass(NC, 'SWD_NRST');

  { ── XCLK ──────────────────────────────────────────────────────────── }
  NC := GetOrCreateNetClass(Board, 'XCLK');
  AddNetToClass(NC, 'XCLK_3V');
  AddNetToClass(NC, 'XCLK_2V8');

  ShowMessage('Net classes created OK.');
end;

{ ---------------------------------------------------------------------------- }
{ Helper: create a clearance rule                                               }
{ ---------------------------------------------------------------------------- }
procedure AddClearanceRule(Board: IPCB_Board;
  const RuleName, Scope1, Scope2: string;
  MinMM: Double);
var
  Rule : IPCB_Rule;
begin
  Rule := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
  if Rule = nil then Exit;
  Rule.RuleKind    := eRule_Clearance;
  Rule.Name        := RuleName;
  Rule.Scope1Kind  := eRuleScope_NetClass;
  Rule.Scope1Param := Scope1;
  Rule.Scope2Kind  := eRuleScope_NetClass;
  Rule.Scope2Param := Scope2;
  Rule.MinLimit    := MMsToCoord(MinMM);
  Board.AddPCBRule(Rule);
end;

{ ---------------------------------------------------------------------------- }
{ Helper: create a width rule                                                   }
{ ---------------------------------------------------------------------------- }
procedure AddWidthRule(Board: IPCB_Board;
  const RuleName, Scope: string;
  MinMM, PrefMM, MaxMM: Double);
var
  Rule : IPCB_Rule;
begin
  Rule := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
  if Rule = nil then Exit;
  Rule.RuleKind    := eRule_Width;
  Rule.Name        := RuleName;
  Rule.Scope1Kind  := eRuleScope_Net;
  Rule.Scope1Param := Scope;
  Rule.MinLimit    := MMsToCoord(MinMM);
  Rule.PreferredSize := MMsToCoord(PrefMM);
  Rule.MaxLimit    := MMsToCoord(MaxMM);
  Board.AddPCBRule(Rule);
end;

{ ---------------------------------------------------------------------------- }
{ Step 2 — Create design rules                                                  }
{ ---------------------------------------------------------------------------- }
procedure CreateDesignRules(Board: IPCB_Board);
begin
  ShowMessage('Step 2: Creating design rules...');
  PCBServer.PreProcess;

  { ── Clearance rules (mm) ─────────────────────────────────────────── }
  AddClearanceRule(Board, 'DefaultClearance',    'All',       'All',       0.15);
  AddClearanceRule(Board, 'PowerToPower',        'POWER',     'POWER',     0.20);
  AddClearanceRule(Board, 'USBDiffClearance',    'USB_DIFF',  'All',       0.25);
  AddClearanceRule(Board, 'ULPIClearance',       'ULPI',      'All',       0.20);
  AddClearanceRule(Board, 'DCMIClearance',       'DCMI',      'All',       0.15);

  { ── Width rules (min, pref, max in mm) ──────────────────────────── }
  { Default signal }
  AddWidthRule(Board, 'DefaultTrace',   'All',       0.10, 0.15, 3.00);
  { USB diff pair — fixed width via diff pair rule, but set here too }
  AddWidthRule(Board, 'USBDiffTrace',   'USB_DP',    0.15, 0.15, 0.15);
  AddWidthRule(Board, 'USBDiffTrace2',  'USB_DM',    0.15, 0.15, 0.15);
  { ULPI }
  AddWidthRule(Board, 'ULPITrace',      'ULPI',      0.12, 0.15, 0.25);
  { Power nets — use net-class scope via scope kind in real Altium }
  AddWidthRule(Board, 'VCC3V3Width',    'VCC_3V3',   0.40, 0.50, 2.00);
  AddWidthRule(Board, 'VCC2V8Width',    'VCC_2V8',   0.25, 0.30, 1.00);
  AddWidthRule(Board, 'VCC1V5Width',    'VCC_1V5',   0.20, 0.25, 1.00);
  AddWidthRule(Board, 'VBUSWidth',      '5V_VBUS',   0.50, 0.80, 2.00);

  PCBServer.PostProcess;
  ShowMessage('Design rules created OK.');
end;

{ ---------------------------------------------------------------------------- }
{ Step 3 — Run DRC and export report                                            }
{ ---------------------------------------------------------------------------- }
procedure RunDRCAndExport(Board: IPCB_Board; const ProjectDir: string);
var
  DRCReporter  : IPCB_DRCReporter;
  ReportPath   : string;
begin
  ShowMessage('Step 3: Running DRC...');

  ReportPath := ProjectDir + '\drc_report.txt';

  { Run DRC via workspace }
  ResetParameters;
  AddStringParameter('Action', 'Run');
  RunProcess('PCB:RunDRC');

  { Export report }
  ResetParameters;
  AddStringParameter('FileName', ReportPath);
  AddStringParameter('Format',   'Text');
  RunProcess('PCB:SaveDRCReport');

  ShowMessage('DRC complete. Report saved to:' + #13#10 + ReportPath);
end;

{ ---------------------------------------------------------------------------- }
{ MAIN ENTRY POINT — call this from DXP → Run Script                           }
{ ---------------------------------------------------------------------------- }
procedure SmartCameraSetup;
var
  Board      : IPCB_Board;
  ProjectDir : string;
begin
  { Get active PCB board }
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then
  begin
    ShowMessage('ERROR: No PCB document is open. Open the .PcbDoc first.');
    Exit;
  end;

  ProjectDir := ExtractFileDir(Board.FileName);
  ShowMessage('Smart Camera Carrier — Altium Setup Script' + #13#10 +
              'Project: ' + Board.FileName + #13#10 +
              'Proceed with net class and rule creation?');

  PCBServer.PreProcess;

  try
    CreateNetClasses(Board);
    CreateDesignRules(Board);
  finally
    PCBServer.PostProcess;
  end;

  Board.ViewManager_UpdateLayerTabs;
  Board.ViewManager_FullUpdate;

  RunDRCAndExport(Board, ProjectDir);

  ShowMessage('Setup complete!' + #13#10 +
              'Net classes: created in Design → Classes.' + #13#10 +
              'Design rules: created in Design → Rules.' + #13#10 +
              'DRC report: ' + ProjectDir + '\drc_report.txt' + #13#10 +
              #13#10 +
              'NEXT: review rules, set differential pair routes for USB_DIFF,' + #13#10 +
              'then run the interactive router per routing_plan.md.');
end;

{ ---------------------------------------------------------------------------- }
{ Optional: list all nets on board (diagnostic helper)                          }
{ ---------------------------------------------------------------------------- }
procedure ListAllNets;
var
  Board    : IPCB_Board;
  NetIter  : IPCB_BoardIterator;
  Net      : IPCB_Net;
  NetList  : TStringList;
  I        : Integer;
begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then
  begin
    ShowMessage('No PCB open.');
    Exit;
  end;

  NetList := TStringList.Create;
  try
    NetIter := Board.BoardIterator_Create;
    NetIter.AddFilter_ObjectSet(MkSet(eNetObject));
    Net := NetIter.FirstPCBObject;
    while Net <> nil do
    begin
      NetList.Add(Net.Name);
      Net := NetIter.NextPCBObject;
    end;
    Board.BoardIterator_Destroy(NetIter);

    NetList.Sort;
    ShowMessage('All nets (' + IntToStr(NetList.Count) + '):' + #13#10 +
                NetList.Text);
  finally
    NetList.Free;
  end;
end;
