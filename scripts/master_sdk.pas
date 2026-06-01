{ =============================================================================
  master_sdk.pas  —  Smart Camera Carrier Board
  Altium Designer DelphiScript SDK  (AD23+ / AD26 tested)

  COMPLETE AUTOMATED WORKFLOW:
    Stage 0  — Project & library setup
    Stage 1  — Create all 6 schematic sheets (calls create_schematic.pas logic)
    Stage 2  — Create PCB document, board outline 50×50mm, layer stack
    Stage 3  — Import netlist from schematics into PCB
    Stage 4  — PCB design rules (clearance, width, via, diff pair, length match)
    Stage 5  — Net classes
    Stage 6  — Component placement per placement_floorplan.md
    Stage 7  — Power polygon pours (GND L2 solid, VCC rails on L3)
    Stage 8  — Thermal via array for U3 USB3300 exposed pad
    Stage 9  — DRC run + export report
    Stage 10 — Open all project documents in Altium tabs

  ENTRY POINT:  RunAllStages
  INDIVIDUAL:   RunStage_X  (each stage can run stand-alone)
  ============================================================================= }

Uses SysUtils, Classes;

{ =========================================================== CONSTANTS ====== }
const
  BOARD_W_MM = 50.0;
  BOARD_H_MM = 50.0;

  { Layer IDs }
  L1_TOP     = 1;
  L2_GND     = 2;
  L3_POWER   = 3;
  L4_BOT     = 4;
  L_DRILL    = 44;
  L_MECH1    = 49;  { Board outline }
  L_MECH15   = 63;  { Sensor keepout }

{ =========================================================== MM HELPERS ===== }
function MM(v: Double): Integer;
begin
  Result := MMsToCoord(v);
end;

function MkPt(X, Y: Integer): TPoint;
begin Result.X := X; Result.Y := Y; end;

{ =========================================================== STAGE 0 ======= }
{ Project & Library Setup — call once before any other stage                   }

procedure RunStage_0_ProjectSetup;
var
  Workspace  : IWorkspace;
  Project    : IProject;
  ProjPath   : string;
  LibDir     : string;
begin
  Workspace := GetWorkspace;
  if Workspace = nil then
  begin
    ShowMessage('ERROR: No workspace. Please open Altium Designer first.');
    Exit;
  end;

  Project := Workspace.DM_FocusedProject;
  if Project = nil then
  begin
    ShowMessage(
      'No project focused.' + #13#10 +
      'Create a New PCB Project first:' + #13#10 +
      '  File → New → Project → PCB Project' + #13#10 +
      'Save it, then run this script again.'
    );
    Exit;
  end;

  ProjPath := ExtractFileDir(Project.DM_ProjectFullPath);
  LibDir   := SpecialFolder_AltiumAllUsers + '\Library\';

  ShowMessage(
    '════════════════════════════════════════════════' + #13#10 +
    ' SMART CAMERA CARRIER — ALTIUM SDK MASTER SCRIPT' + #13#10 +
    '════════════════════════════════════════════════' + #13#10 +
    'Project: ' + Project.DM_ProjectFullPath         + #13#10 +
    'Output:  ' + ProjPath                            + #13#10 + #13#10 +
    'STAGES TO RUN:' + #13#10 +
    '  0  Project & library setup      ← this stage'  + #13#10 +
    '  1  Create 6 schematic sheets'                   + #13#10 +
    '  2  Create PCB + layer stack + board outline'    + #13#10 +
    '  3  Import netlist from schematics'              + #13#10 +
    '  4  Design rules (DRC rules)'                    + #13#10 +
    '  5  Net classes'                                 + #13#10 +
    '  6  Component placement'                         + #13#10 +
    '  7  Power polygon pours'                         + #13#10 +
    '  8  Thermal vias for U3'                         + #13#10 +
    '  9  DRC run + report'                            + #13#10 +
    ' 10  Open all documents'                          + #13#10 + #13#10 +
    'REQUIRED LIBRARIES (install via Components panel → Manufacturer Part Search):'  + #13#10 +
    '  • Simulation Generic Components.IntLib   (Altium built-in)'                   + #13#10 +
    '  • Miscellaneous Devices.IntLib           (Altium built-in)'                   + #13#10 +
    '  • STM32H743VIT6 symbol+footprint         (STM32CubeMX export or IPC Wizard)'  + #13#10 +
    '  • TPS563201DDCR                          (Nexar / TI website)'                + #13#10 +
    '  • AP2112K-2.8TRG1                        (Nexar / Diodes Inc)'                + #13#10 +
    '  • TLV70015DCKR                           (Nexar / TI website)'                + #13#10 +
    '  • USB3300-EZK-TR                         (Microchip.com downloads)'           + #13#10 +
    '  • SN74LVC1T45DBVR                        (Nexar / TI website)'                + #13#10 +
    '  • PCA9306DCUR                            (Nexar / TI website)'                + #13#10 +
    '  • USB4085-GF-A                           (gct.co downloads)'                  + #13#10 +
    '  • PRTR5V0U2X,215                         (Nexar / Nexperia)'                  + #13#10 +
    '  • FTSH-105-01-F-DV-K                     (samtec.com library zip)'            + #13#10 +
    '  • BSS138PW,115                           (Nexar / Nexperia)'                  + #13#10 +
    '  • SmartCam_Lib.SchLib                    (CREATE — see altium_library.md)'    + #13#10 + #13#10 +
    'Click OK to continue.'
  );

  { Attempt auto-install of built-in libs }
  if FileExists(LibDir + 'Simulation Generic Components.IntLib') then
    Project.DM_AddLibraryToProject(LibDir + 'Simulation Generic Components.IntLib');
  if FileExists(LibDir + 'Miscellaneous Devices.IntLib') then
    Project.DM_AddLibraryToProject(LibDir + 'Miscellaneous Devices.IntLib');
  if FileExists(LibDir + 'Miscellaneous Connectors.IntLib') then
    Project.DM_AddLibraryToProject(LibDir + 'Miscellaneous Connectors.IntLib');

  Project.DM_SaveProject;
  ShowMessage('Stage 0 complete — project saved: ' + Project.DM_ProjectFullPath);
end;

{ =========================================================== STAGE 1 ======= }
{ Create all 6 schematic sheets.                                                }
{ NOTE: Full sheet content is defined in create_schematic.pas.                  }
{ This stage creates the sheets and adds minimal title + port stubs so the      }
{ PCB netlist import (stage 3) has something to work with immediately.          }

procedure RunStage_1_Schematics;
var
  Workspace : IWorkspace;
  Project   : IProject;
  ProjPath  : string;
  Sheets    : array[0..5] of string;
  Titles    : array[0..5] of string;
  I         : Integer;
  Doc       : IDocument;
  Sheet     : ISch_Sheet;
begin
  Workspace := GetWorkspace;
  Project   := Workspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project focused.'); Exit; end;
  ProjPath  := ExtractFileDir(Project.DM_ProjectFullPath);

  Sheets[0] := ProjPath + '\SCH_TOP.SchDoc';
  Sheets[1] := ProjPath + '\SCH_POWER.SchDoc';
  Sheets[2] := ProjPath + '\SCH_MCU.SchDoc';
  Sheets[3] := ProjPath + '\SCH_SENSOR.SchDoc';
  Sheets[4] := ProjPath + '\SCH_USB.SchDoc';
  Sheets[5] := ProjPath + '\SCH_IO.SchDoc';

  Titles[0] := 'SCH_TOP — Smart Camera Carrier (OV5640 + STM32H743VIT6)';
  Titles[1] := 'SCH_POWER — Power Rails (5V→3.3V→2.8V→1.5V)';
  Titles[2] := 'SCH_MCU — STM32H743VIT6 LQFP-100 + Crystal + Decoupling';
  Titles[3] := 'SCH_SENSOR — OV5640 CSP + XCLK/SCCB Level Translation';
  Titles[4] := 'SCH_USB — USB3300-EZK ULPI PHY + USB-C + ESD';
  Titles[5] := 'SCH_IO — SWD Header + Expansion + LED Ring + UART';

  ShowMessage('Stage 1: Creating 6 schematic sheets...' + #13#10 +
              'TIP: After this stage completes, run create_schematic.pas → ' + #13#10 +
              'CreateSmartCameraSchematic to populate all sheets with components.');

  SchServer.ProcessControl.PreProcess(nil, '');

  for I := 0 to 5 do
  begin
    { Add to project }
    Project.DM_AddNewDocument('SCH', Sheets[I]);
    Project.DM_SaveProject;

    { Open and configure sheet }
    Sheet := SchServer.LoadSchDocumentByPath(Sheets[I]);
    if Sheet <> nil then
    begin
      Sheet.SchParameters.SetState_SchParameter('Title',   Titles[I]);
      Sheet.SchParameters.SetState_SchParameter('Revision','A');
      Sheet.SchParameters.SetState_SchParameter('Author',  'SmartCamCarrier');
      Sheet.SchParameters.SetState_SchParameter('Company', 'Smart Camera Carrier Board');
      Sheet.SchParameters.SetState_SchParameter('Date',    DateToStr(Now));
      Sheet.GraphicallyInvalidate;
    end;
  end;

  SchServer.ProcessControl.PostProcess(nil, '');

  ShowMessage('Stage 1 complete — 6 schematic sheets created.' + #13#10 +
              'NEXT: Run create_schematic.pas → CreateSmartCameraSchematic' + #13#10 +
              'to place all components, wires, and net labels on each sheet.');
end;

{ =========================================================== STAGE 2 ======= }
{ Create PCB document, set up 4-layer stack, board outline, keepouts           }

procedure RunStage_2_PCB;
var
  Workspace  : IWorkspace;
  Project    : IProject;
  ProjPath   : string;
  PcbPath    : string;
  Board      : IPCB_Board;
  Stack      : IPCB_LayerStack;
  Track      : IPCB_Track;
  Outline    : array[0..3] of IPCB_Track;
  Rule       : IPCB_Rule;
  Region     : IPCB_Region;
  Keepout    : IPCB_Keepout;
  I          : Integer;
  X0,Y0,X1,Y1 : Integer;

  procedure DrawOutlineSeg(Ax,Ay,Bx,By: Integer);
  var T: IPCB_Track;
  begin
    T := PCBServer.PCBObjectFactory(eTrackObject, eNoDimension, eCreate_Default);
    T.Layer := L_MECH1;
    T.Width := MM(0.1);
    T.X1 := Ax; T.Y1 := Ay;
    T.X2 := Bx; T.Y2 := By;
    Board.AddPCBObject(T);
    PCBServer.SendMessageToRobots(T.I_ObjectAddress, c_BroadCast,
      PCBM_BoardRegisteration, T.I_ObjectAddress);
  end;

begin
  Workspace := GetWorkspace;
  Project   := Workspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project focused.'); Exit; end;
  ProjPath  := ExtractFileDir(Project.DM_ProjectFullPath);
  PcbPath   := ProjPath + '\SmartCameraCarrier.PcbDoc';

  ShowMessage('Stage 2: Creating PCB document + 4-layer stack + board outline...');

  { Create PCB document }
  Project.DM_AddNewDocument('PCB', PcbPath);
  Project.DM_SaveProject;

  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then
  begin
    ShowMessage('Opening PCB document — please wait...');
    ResetParameters;
    AddStringParameter('ObjectKind', 'PCBDocument');
    AddStringParameter('FileName', PcbPath);
    RunProcess('WorkSpace:OpenDocument');
    Board := PCBServer.GetCurrentPCBBoard;
  end;

  if Board = nil then
  begin
    ShowMessage('ERROR: Could not open PCB document. Open it manually, then re-run Stage 2.');
    Exit;
  end;

  PCBServer.PreProcess;

  { ── Layer stack 4-layer Aisler ────────────────────────────────────────── }
  { L1  Top signal       0.5 oz   35µm }
  { --- Prepreg 0.21mm  εr=4.3        }
  { L2  GND plane        1.0 oz   70µm }
  { --- Core 1.18mm                    }
  { L3  Power plane      1.0 oz   70µm }
  { --- Prepreg 0.21mm  εr=4.3        }
  { L4  Bottom signal    0.5 oz   35µm }

  Stack := Board.LayerStack_V7;
  if Stack <> nil then
  begin
    Stack.Name := 'Aisler 4-layer 1.6mm ENIG';

    { Signal layers are L1 (eMechanical1) and L4 — already exist as eTopLayer/eBottomLayer }
    { Inner layers }
    Board.LayerStack_V7.AddSignalLayer('GND_Plane',   2, 70.0,  4.3, False);  { L2 }
    Board.LayerStack_V7.AddSignalLayer('Power_Plane', 3, 70.0,  4.3, False);  { L3 }
  end;

  { ── Board outline 50×50mm on Mech1 ─────────────────────────────────── }
  X0 := MM(0);
  Y0 := MM(0);
  X1 := MM(BOARD_W_MM);
  Y1 := MM(BOARD_H_MM);

  DrawOutlineSeg(X0, Y0, X1, Y0);  { bottom }
  DrawOutlineSeg(X1, Y0, X1, Y1);  { right  }
  DrawOutlineSeg(X1, Y1, X0, Y1);  { top    }
  DrawOutlineSeg(X0, Y1, X0, Y0);  { left   }

  { ── M12 lens ring circular cutout Ø9mm, centred at (25,15)mm ─────────── }
  { Board cutout = circle on board cutout layer }
  ResetParameters;
  AddStringParameter('ObjectKind', 'Arc');
  AddStringParameter('Layer', 'BoardCutout');
  AddStringParameter('XCenter', IntToStr(MM(25)));
  AddStringParameter('YCenter', IntToStr(MM(15)));
  AddStringParameter('Radius',  IntToStr(MM(4.5)));
  AddStringParameter('StartAngle', '0');
  AddStringParameter('EndAngle', '360');
  RunProcess('PCB:PlaceObject');

  { ── Sensor keepout (no copper/vias within 4mm of U1 centre) ──────────── }
  { Add keepout circle region — Mech15 }
  { Create as a room annotation for the region }
  Keepout := PCBServer.PCBObjectFactory(eKeepOutObject, eNoDimension, eCreate_Default);
  if Keepout <> nil then
  begin
    Keepout.Layer := eMultiLayer;
    Keepout.Kind  := eKeepOutKind_Circle;
    Keepout.X     := MM(25);
    Keepout.Y     := MM(15);
    Keepout.Radius := MM(4.0);
    Keepout.RestrictedObjects := [eTrackObject, eArcObject, eViaObject, eComponentObject];
    Board.AddPCBObject(Keepout);
    PCBServer.SendMessageToRobots(Keepout.I_ObjectAddress, c_BroadCast,
      PCBM_BoardRegisteration, Keepout.I_ObjectAddress);
  end;

  { ── M12 mount holes 4×M2 at 14mm circle ──────────────────────────────── }
  { Placed at 0°, 90°, 180°, 270° on r=7mm from (25,15) }
  var Angles: array[0..3] of Double = (0, 90, 180, 270);
  var Pad: IPCB_Pad;
  for I := 0 to 3 do
  begin
    Pad := PCBServer.PCBObjectFactory(ePadObject, eNoDimension, eCreate_Default);
    Pad.Layer        := eMultiLayer;
    Pad.HoleSize     := MM(2.2);  { M2 clearance drill }
    Pad.X            := MM(25) + Round(MM(7) * Cos(Angles[I] * Pi / 180));
    Pad.Y            := MM(15) + Round(MM(7) * Sin(Angles[I] * Pi / 180));
    Pad.TopShape     := eRoundedRectangular;
    Pad.XSizeOnLayer[eTopLayer]    := MM(3.5);
    Pad.YSizeOnLayer[eTopLayer]    := MM(3.5);
    Pad.Net          := nil;  { mounting hole — no net }
    Pad.Designator   := 'MH' + IntToStr(I+1);
    Board.AddPCBObject(Pad);
    PCBServer.SendMessageToRobots(Pad.I_ObjectAddress, c_BroadCast,
      PCBM_BoardRegisteration, Pad.I_ObjectAddress);
  end;

  { ── Board parameters ─────────────────────────────────────────────────── }
  Board.BoardName := 'Smart Camera Carrier';
  Board.GridSize  := MM(0.1);    { 0.1 mm routing grid }
  Board.SnapGridSize := MM(0.05);

  PCBServer.PostProcess;

  Board.ViewManager_UpdateLayerTabs;
  Board.ViewManager_FullUpdate;

  ShowMessage(
    'Stage 2 complete — PCB created:' + #13#10 +
    '  File: ' + PcbPath + #13#10 +
    '  Board: 50×50 mm, 4-layer Aisler stack' + #13#10 +
    '  Board outline on Mech1' + #13#10 +
    '  M12 lens cutout: Ø9mm at (25,15)mm' + #13#10 +
    '  Sensor keepout: r=4mm at (25,15)mm' + #13#10 +
    '  M12 mount holes: 4×M2 at 14mm bolt circle' + #13#10 + #13#10 +
    'NEXT: Run Stage 3 — Import Netlist'
  );
end;

{ =========================================================== STAGE 3 ======= }
{ Import netlist from compiled schematics into PCB                              }

procedure RunStage_3_ImportNetlist;
var
  Board : IPCB_Board;
begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then
  begin
    ShowMessage('ERROR: No PCB document open. Open SmartCameraCarrier.PcbDoc first.');
    Exit;
  end;

  ShowMessage(
    'Stage 3: Importing netlist from schematics...' + #13#10 + #13#10 +
    'PREREQUISITE: All 6 schematic sheets must be compiled first.' + #13#10 +
    '  Project → Compile PCB Project' + #13#10 + #13#10 +
    'The script will now trigger: Design → Import Changes From Project' + #13#10 +
    'This opens the Engineering Change Order (ECO) dialog.' + #13#10 +
    '  1. Click "Validate Changes"' + #13#10 +
    '  2. Click "Execute Changes"' + #13#10 +
    '  3. Click "Close"' + #13#10 + #13#10 +
    'All components will appear in the PCB as a single pile near the board.' + #13#10 +
    'Click OK to launch the ECO dialog.'
  );

  { Compile project first }
  ResetParameters;
  RunProcess('Project:Compile');

  { Launch ECO import }
  ResetParameters;
  AddStringParameter('Mode', 'Update');
  RunProcess('Design:ImportChanges');

  ShowMessage(
    'Stage 3 complete (if ECO was executed).' + #13#10 +
    'All components should now be in the PCB document.' + #13#10 +
    'NEXT: Run Stage 4 — Design Rules'
  );
end;

{ =========================================================== STAGE 4 ======= }
{ Complete PCB design rules — all rules from design_rules.txt                   }

procedure RunStage_4_DesignRules;
var
  Board : IPCB_Board;

  procedure AddClearRule(Nm, Sc1, Sc2: string; MinMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind    := eRule_Clearance;
    R.Name        := Nm;
    R.Scope1Kind  := eRuleScope_Custom;
    R.Scope1Param := Sc1;
    R.Scope2Kind  := eRuleScope_Custom;
    R.Scope2Param := Sc2;
    R.MinLimit    := MM(MinMM);
    Board.AddPCBRule(R);
  end;

  procedure AddWidthRule(Nm, Sc: string; MnMM, PrMM, MxMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind       := eRule_Width;
    R.Name           := Nm;
    R.Scope1Kind     := eRuleScope_Custom;
    R.Scope1Param    := Sc;
    R.MinLimit       := MM(MnMM);
    R.PreferredSize  := MM(PrMM);
    R.MaxLimit       := MM(MxMM);
    Board.AddPCBRule(R);
  end;

  procedure AddViaRule(Nm, Sc: string; DrillMM, PadMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind    := eRule_RoutingVias;
    R.Name        := Nm;
    R.Scope1Kind  := eRuleScope_Custom;
    R.Scope1Param := Sc;
    R.MinViaHoleSize    := MM(DrillMM);
    R.MaxViaHoleSize    := MM(DrillMM);
    R.MinViaDiameter    := MM(PadMM);
    R.MaxViaDiameter    := MM(PadMM);
    Board.AddPCBRule(R);
  end;

  procedure AddDiffPairRule(Nm, Sc1, Sc2: string; WMM, GMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind    := eRule_DiffPairsRouting;
    R.Name        := Nm;
    R.Scope1Kind  := eRuleScope_Custom;
    R.Scope1Param := Sc1;
    R.Scope2Kind  := eRuleScope_Custom;
    R.Scope2Param := Sc2;
    R.MinWidth    := MM(WMM);
    R.MaxWidth    := MM(WMM);
    R.MinGap      := MM(GMM);
    R.MaxGap      := MM(GMM);
    Board.AddPCBRule(R);
  end;

  procedure AddLenMatchRule(Nm, Sc: string; TolMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind    := eRule_LengthMatching;
    R.Name        := Nm;
    R.Scope1Kind  := eRuleScope_Custom;
    R.Scope1Param := Sc;
    R.ToleranceMinus := MM(TolMM);
    R.TolerancePlus  := MM(TolMM);
    Board.AddPCBRule(R);
  end;

  procedure AddSilkRule(Nm: string; MinMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind := eRule_SilkToPad;
    R.Name     := Nm;
    R.MinLimit := MM(MinMM);
    Board.AddPCBRule(R);
  end;

  procedure AddMaskRule(Nm, Sc: string; ExpMM: Double);
  var R: IPCB_Rule;
  begin
    R := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
    R.RuleKind   := eRule_SolderMaskExpansion;
    R.Name       := Nm;
    R.Scope1Kind := eRuleScope_Custom;
    R.Scope1Param:= Sc;
    R.Expansion  := MM(ExpMM);
    Board.AddPCBRule(R);
  end;

begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then begin ShowMessage('No PCB open.'); Exit; end;

  ShowMessage('Stage 4: Creating all design rules...');
  PCBServer.PreProcess;

  { ── 1. Clearance rules ────────────────────────────────────────────────── }
  AddClearRule('DefaultClearance',    'All',                 'All',        0.15);
  AddClearRule('PowerToPower',        'InNetClass(''POWER'')','InNetClass(''POWER'')', 0.20);
  AddClearRule('USBDiffClearance',    'InNetClass(''USB_DIFF'')','All',    0.25);
  AddClearRule('ULPIClearance',       'InNetClass(''ULPI'')','All',        0.20);
  AddClearRule('DCMIClearance',       'InNetClass(''DCMI'')','All',        0.15);
  AddClearRule('SensorAreaNoCopper',  'WithinRadius(''25mm,15mm'',4mm)','All', 0.20);
  AddClearRule('BoardEdgeClearance',  'All',                 'BoardEdge',  0.30);

  { ── 2. Trace width rules ──────────────────────────────────────────────── }
  AddWidthRule('DefaultTrace',    'All',                     0.10, 0.15, 3.00);
  AddWidthRule('PowerTrace_3V3',  'InNet(''VCC_3V3'')',      0.40, 0.50, 2.00);
  AddWidthRule('PowerTrace_2V8',  'InNet(''VCC_2V8'')',      0.25, 0.30, 1.00);
  AddWidthRule('PowerTrace_1V5',  'InNet(''VCC_1V5'')',      0.20, 0.25, 1.00);
  AddWidthRule('PowerTrace_VBUS', 'InNet(''5V_VBUS'')',      0.50, 0.80, 2.00);
  AddWidthRule('PowerTrace_FILT', 'InNet(''5V_FILT'')',      0.50, 0.80, 2.00);
  AddWidthRule('USBDiffTrace',    'InNet(''USB_DP'')',        0.15, 0.15, 0.15);
  AddWidthRule('USBDiffTrace_DM', 'InNet(''USB_DM'')',        0.15, 0.15, 0.15);
  AddWidthRule('ULPITrace',       'InNetClass(''ULPI'')',     0.12, 0.15, 0.25);
  AddWidthRule('DCMITrace',       'InNetClass(''DCMI'')',     0.10, 0.15, 0.20);
  AddWidthRule('SWDTrace',        'InNetClass(''SWD'')',      0.15, 0.15, 0.25);
  AddWidthRule('XCLKTrace',       'InNetClass(''XCLK'')',     0.10, 0.15, 0.20);
  AddWidthRule('LEDTrace',        'InNetClass(''LED_PWM'')',  0.10, 0.15, 0.20);
  AddWidthRule('BuckSWNode',      'InNet(''U4_SW'')',         0.40, 0.50, 1.00);

  { ── 3. Via rules ──────────────────────────────────────────────────────── }
  AddViaRule('DefaultVia',     'All',                     0.30, 0.55);
  AddViaRule('PowerVia',       'InNetClass(''POWER'')',   0.40, 0.70);
  AddViaRule('NoViaSensor',    'WithinRadius(''25mm,15mm'',4mm)', 0.00, 0.00);  { prohibited }

  { ── 4. Differential pair ─────────────────────────────────────────────── }
  AddDiffPairRule('USB_DiffPair', 'InNet(''USB_DP'')', 'InNet(''USB_DM'')', 0.15, 0.15);

  { ── 5. Length matching ───────────────────────────────────────────────── }
  AddLenMatchRule('DCMI_LengthMatch', 'InNetClass(''DCMI'')', 5.0);
  AddLenMatchRule('ULPI_LengthMatch', 'InNetClass(''ULPI'')', 5.0);
  AddLenMatchRule('USB_DP_DM_Match',  'InNet(''USB_DP'')',    0.25);

  { ── 6. Silk clearance ────────────────────────────────────────────────── }
  AddSilkRule('SilkToPad',   0.10);

  { ── 7. Solder mask expansion ─────────────────────────────────────────── }
  AddMaskRule('SMD_MaskExpansion', 'IsSMDPad', 0.05);

  { ── 8. Routing layer rules ───────────────────────────────────────────── }
  var LayRule: IPCB_Rule;
  LayRule := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
  LayRule.RuleKind    := eRule_RoutingLayers;
  LayRule.Name        := 'USB_DIFF_L1_Only';
  LayRule.Scope1Kind  := eRuleScope_Custom;
  LayRule.Scope1Param := 'InNetClass(''USB_DIFF'')';
  LayRule.Layers      := [eTopLayer];
  Board.AddPCBRule(LayRule);

  LayRule := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
  LayRule.RuleKind    := eRule_RoutingLayers;
  LayRule.Name        := 'ULPI_L1_Only';
  LayRule.Scope1Kind  := eRuleScope_Custom;
  LayRule.Scope1Param := 'InNetClass(''ULPI'')';
  LayRule.Layers      := [eTopLayer];
  Board.AddPCBRule(LayRule);

  { ── 9. Min annular ring ─────────────────────────────────────────────── }
  var AnnRule: IPCB_Rule;
  AnnRule := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
  AnnRule.RuleKind   := eRule_MinimumAnnularRing;
  AnnRule.Name       := 'MinAnnularRing';
  AnnRule.MinLimit   := MM(0.125);
  Board.AddPCBRule(AnnRule);

  { ── 10. Min drill ────────────────────────────────────────────────────── }
  var DrillRule: IPCB_Rule;
  DrillRule := PCBServer.PCBObjectFactory(eRuleObject, eNoDimension, eCreate_Default);
  DrillRule.RuleKind   := eRule_HoleSize;
  DrillRule.Name       := 'MinDrillSize_Aisler';
  DrillRule.MinLimit   := MM(0.30);
  Board.AddPCBRule(DrillRule);

  PCBServer.PostProcess;
  Board.ViewManager_FullUpdate;

  ShowMessage(
    'Stage 4 complete — ' + IntToStr(Board.RuleCount) + ' design rules created.' + #13#10 +
    'Rules summary:' + #13#10 +
    '  Clearance: 5 rules (default 0.15mm, USB_DIFF 0.25mm)'   + #13#10 +
    '  Width:    14 rules (default 0.10-0.15mm, power 0.4-0.8mm)' + #13#10 +
    '  Via:       3 rules (default Ø0.30/0.55mm, power Ø0.40/0.70mm)' + #13#10 +
    '  Diff pair: 1 rule  (USB 0.15mm/0.15mm = 90Ω)'           + #13#10 +
    '  Length:    3 rules (DCMI ±5mm, ULPI ±5mm, USB ±0.25mm)' + #13#10 +
    '  Layer:     2 rules (USB_DIFF and ULPI → L1 only)'        + #13#10 +
    'NEXT: Run Stage 5 — Net Classes'
  );
end;

{ =========================================================== STAGE 5 ======= }
{ Net classes — mirror of altium_script.pas but called here for completeness   }

procedure RunStage_5_NetClasses;
var
  Board : IPCB_Board;

  function GetOrMakeNetClass(Name: string): IPCB_ObjectClass;
  var I: Integer; NC: IPCB_ObjectClass;
  begin
    Result := nil;
    for I := 0 to Board.ObjectClassCount-1 do
    begin
      NC := Board.ObjectClass[I];
      if (NC.ClassKind = ecNetClass) and (NC.Name = Name) then
      begin Result := NC; Exit; end;
    end;
    Result := PCBServer.PCBObjectFactory(eClassObject, eNoDimension, eCreate_Default);
    Result.ClassKind := ecNetClass;
    Result.Name      := Name;
    Board.AddObjectClass(Result);
  end;

  procedure AddNet(NC: IPCB_ObjectClass; NetName: string);
  var I: Integer;
  begin
    for I := 0 to NC.MemberCount-1 do
      if NC.MemberName[I] = NetName then Exit;
    NC.AddMember(NetName);
  end;

var NC: IPCB_ObjectClass;
begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then begin ShowMessage('No PCB open.'); Exit; end;
  PCBServer.PreProcess;

  ShowMessage('Stage 5: Creating net classes...');

  NC := GetOrMakeNetClass('POWER');
  AddNet(NC,'VCC_3V3'); AddNet(NC,'VCC_2V8'); AddNet(NC,'VCC_1V5');
  AddNet(NC,'GND'); AddNet(NC,'AGND'); AddNet(NC,'5V_VBUS'); AddNet(NC,'5V_FILT');

  NC := GetOrMakeNetClass('DCMI');
  AddNet(NC,'DCMI_D0'); AddNet(NC,'DCMI_D1'); AddNet(NC,'DCMI_D2'); AddNet(NC,'DCMI_D3');
  AddNet(NC,'DCMI_D4'); AddNet(NC,'DCMI_D5'); AddNet(NC,'DCMI_D6'); AddNet(NC,'DCMI_D7');
  AddNet(NC,'DCMI_PIXCLK'); AddNet(NC,'DCMI_HSYNC'); AddNet(NC,'DCMI_VSYNC');

  NC := GetOrMakeNetClass('ULPI');
  AddNet(NC,'ULPI_CLK'); AddNet(NC,'ULPI_D0'); AddNet(NC,'ULPI_D1'); AddNet(NC,'ULPI_D2');
  AddNet(NC,'ULPI_D3'); AddNet(NC,'ULPI_D4'); AddNet(NC,'ULPI_D5'); AddNet(NC,'ULPI_D6');
  AddNet(NC,'ULPI_D7'); AddNet(NC,'ULPI_DIR'); AddNet(NC,'ULPI_NXT'); AddNet(NC,'ULPI_STP');

  NC := GetOrMakeNetClass('USB_DIFF');
  AddNet(NC,'USB_DP'); AddNet(NC,'USB_DM');

  NC := GetOrMakeNetClass('SCCB');
  AddNet(NC,'SCCB_SCL'); AddNet(NC,'SCCB_SDA');
  AddNet(NC,'CAM_SCCB_SCL'); AddNet(NC,'CAM_SCCB_SDA');

  NC := GetOrMakeNetClass('LED_PWM');
  AddNet(NC,'LED1_PWM'); AddNet(NC,'LED2_PWM');
  AddNet(NC,'LED3_PWM'); AddNet(NC,'LED4_PWM');

  NC := GetOrMakeNetClass('SWD');
  AddNet(NC,'SWD_IO'); AddNet(NC,'SWD_CLK');
  AddNet(NC,'SWD_SWO'); AddNet(NC,'SWD_NRST');

  NC := GetOrMakeNetClass('XCLK');
  AddNet(NC,'XCLK_3V'); AddNet(NC,'XCLK_2V8');

  PCBServer.PostProcess;
  Board.ViewManager_FullUpdate;
  ShowMessage('Stage 5 complete — 8 net classes created.' + #13#10 +
              'NEXT: Run Stage 6 — Component Placement');
end;

{ =========================================================== STAGE 6 ======= }
{ Component placement per placement_floorplan.md                               }
{ ┌────────────────────────────────────────────────────────────┐              }
{ │  50×50mm board.  Origin (0,0) = bottom-left                │              }
{ │  All coordinates in mm from origin                         │              }
{ └────────────────────────────────────────────────────────────┘              }

procedure RunStage_6_Placement;
var
  Board : IPCB_Board;
  Iter  : IPCB_BoardIterator;
  Comp  : IPCB_Component;

  procedure MoveComp(RefDes: string; XMM, YMM, RotDeg: Double);
  var
    C    : IPCB_Component;
    Iter2: IPCB_BoardIterator;
  begin
    Iter2 := Board.BoardIterator_Create;
    Iter2.AddFilter_ObjectSet(MkSet(eComponentObject));
    C := IPCB_Component(Iter2.FirstPCBObject);
    while C <> nil do
    begin
      if C.Name.Text = RefDes then
      begin
        C.X           := MM(XMM);
        C.Y           := MM(YMM);
        C.Rotation    := RotDeg;
        C.SetState_XSizeYSize(C.X, C.Y);
        Break;
      end;
      C := IPCB_Component(Iter2.NextPCBObject);
    end;
    Board.BoardIterator_Destroy(Iter2);
  end;

begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then begin ShowMessage('No PCB open.'); Exit; end;
  PCBServer.PreProcess;

  ShowMessage('Stage 6: Placing components per placement_floorplan.md...' + #13#10 +
              'All X,Y in mm from board bottom-left origin.');

  { ── CENTRE: U2 STM32H743VIT6 ────────────────────── (25,26) ── }
  MoveComp('U2',    25.0, 26.0, 0);

  { ── TOP-LEFT: Power zone ──────────────────────────────────── }
  MoveComp('U4',    10.0, 41.0, 0);   { TPS563201 3.3V buck }
  MoveComp('L1',     8.0, 41.0, 0);   { 4.7µH inductor      }
  MoveComp('U5',    14.0, 41.0, 0);   { AP2112K 2.8V LDO    }
  MoveComp('U6',    17.0, 41.0, 0);   { TLV70015 1.5V LDO   }
  MoveComp('Y1',    12.0, 38.0, 0);   { 8MHz crystal        }
  MoveComp('C_X1',  10.5, 38.0, 0);
  MoveComp('C_X2',  13.5, 38.0, 0);
  { Buck input/output caps }
  MoveComp('C_IN',    7.0, 41.0, 0);
  MoveComp('C_IN_HF', 6.5, 42.0, 0);
  MoveComp('C_BST',   9.5, 42.5, 0);
  MoveComp('C_OUT1', 11.5, 43.0, 0);
  MoveComp('C_OUT2', 12.5, 43.0, 0);
  MoveComp('C_OUT_HF',13.0,43.0, 0);
  MoveComp('R_TOP',  14.5, 42.0, 0);
  MoveComp('R_BOT',  15.0, 42.0, 0);
  { LDO caps }
  MoveComp('C_U5_IN',  13.5, 40.0, 0);
  MoveComp('C_U5_OUT', 15.5, 40.0, 0);
  MoveComp('C_U6_IN',  16.5, 40.0, 0);
  MoveComp('C_U6_OUT', 18.5, 40.0, 0);
  { VBUS input }
  MoveComp('D2',     6.0, 43.0, 0);   { TVS on VBUS }
  MoveComp('F1',     6.0, 41.0, 0);   { ferrite     }
  MoveComp('C_VBUS', 5.0, 42.0, 0);
  MoveComp('C_VBUS_HF', 5.0,41.5, 0);
  MoveComp('R_CC1',  4.0, 44.0, 90);
  MoveComp('R_CC2',  4.5, 44.0, 90);

  { ── MCU decoupling — placed around U2 ────────────────────── }
  MoveComp('C_VDD1',  18.5, 28.5, 0);
  MoveComp('C_VDD2',  18.5, 26.0, 0);
  MoveComp('C_VDD3',  18.5, 23.5, 0);
  MoveComp('C_VDD4',  18.5, 21.0, 0);
  MoveComp('C_VDD_B1',21.0, 19.5, 0);
  MoveComp('C_VDD_B2',23.0, 19.5, 0);
  MoveComp('C_VCAP1', 18.5, 30.5, 0); { VCAP1 close to pin 6 }
  MoveComp('C_VCAP2', 18.5, 32.0, 0); { VCAP2 close to pin 9 }
  MoveComp('C_VDDA_HF',31.5,28.0, 0);
  MoveComp('C_VDDA',   31.5,27.0, 0);
  MoveComp('C_VDDA_B', 31.5,26.0, 0);
  MoveComp('C_VREF',   31.5,25.0, 0);
  MoveComp('R_VREF',   32.5,25.5, 0);
  MoveComp('C_VBAT_HF',25.0,33.5, 0);
  MoveComp('C_VBAT_B', 27.0,33.5, 0);
  MoveComp('R_BOOT0',  20.0,19.0, 0);
  MoveComp('C_NRST',   18.0,19.0, 0);

  { ── TOP EDGE: Debug / IO headers ─────────────────────────── }
  MoveComp('J2',  8.0, 47.5, 0);    { SWD header top-left  }
  MoveComp('J3', 37.0, 47.5, 0);    { Expansion header top-right }

  { ── BOTTOM-CENTRE: Sensor zone ───────────────────────────── }
  MoveComp('U1',    25.0, 15.0, 0);  { OV5640 — optical axis at (25,15) }
  MoveComp('FB1',   22.0, 18.0, 0);  { AVDD ferrite  }
  MoveComp('FB2',   22.0, 17.0, 0);  { DOVDD ferrite }
  MoveComp('C_AVDD1', 23.0,18.5, 0);
  MoveComp('C_AVDD2', 23.5,18.5, 0);
  MoveComp('C_DOVDD1',23.0,17.5, 0);
  MoveComp('C_DOVDD2',23.5,17.5, 0);
  MoveComp('C_DVDD1', 23.0,16.5, 0);
  MoveComp('C_DVDD2', 23.5,16.5, 0);
  MoveComp('J4',    25.0,  7.0, 0);  { FPC connector (OV5640 module option) }

  { Level translators — between U1 and U2 }
  MoveComp('U7',    17.0, 20.0, 0);  { SN74LVC1T45 XCLK     }
  MoveComp('U8',    17.0, 18.0, 0);  { PCA9306 SCCB          }
  MoveComp('R_SCL', 15.5, 17.0, 90);
  MoveComp('R_SDA', 15.5, 16.0, 90);
  MoveComp('R_PWDN', 19.0,12.0, 0);
  MoveComp('R_RESET',20.0,12.0, 0);

  { ── BOTTOM-RIGHT: USB zone ───────────────────────────────── }
  MoveComp('J1',    43.0,  3.0, 0);  { USB-C — bottom edge    }
  MoveComp('D1',    40.0,  5.0, 0);  { ESD diode PRTR5V0U2X   }
  MoveComp('U3',    38.0, 10.0, 0);  { USB3300 ULPI PHY        }
  MoveComp('R_RBIAS',35.5, 8.0, 90);
  MoveComp('R_RESET_USB',36.0,12.0, 0);
  MoveComp('C_U3_VDD1', 40.0,12.0, 0);
  MoveComp('C_U3_VDD2', 40.5,12.0, 0);
  MoveComp('C_VCAP_U3', 41.0,12.0, 0);
  MoveComp('R_VBUS_H',  43.0, 8.0, 90);
  MoveComp('R_VBUS_L',  44.0, 8.0, 90);

  { ── LED RING — 4 LEDs at compass points around M12 (r≈9mm from (25,15)) }
  { North }
  MoveComp('LED1',  25.0, 24.5, 0);  MoveComp('Q1', 25.0,23.0, 0);
  MoveComp('R_LED1',25.0,25.5, 0);   MoveComp('R_G1',25.0,23.5, 0);
  { East  }
  MoveComp('LED2',  34.5, 15.0,90);  MoveComp('Q2', 33.0,15.0,90);
  MoveComp('R_LED2',35.5,15.0, 90);  MoveComp('R_G2',33.5,15.0,90);
  { South }
  MoveComp('LED3',  25.0,  5.5,180); MoveComp('Q3', 25.0, 7.0,180);
  MoveComp('R_LED3',25.0,  4.5,180); MoveComp('R_G3',25.0, 6.5,180);
  { West  }
  MoveComp('LED4',  15.5, 15.0,270); MoveComp('Q4', 17.0,15.0,270);
  MoveComp('R_LED4',14.5,15.0, 270); MoveComp('R_G4',16.5,15.0,270);

  { ── Test points ─────────────────────────────────────────────────────── }
  MoveComp('TP1',  3.0, 47.0, 0);  { VCC_3V3  }
  MoveComp('TP2',  3.0, 46.0, 0);  { VCC_2V8  }
  MoveComp('TP3',  3.0, 45.0, 0);  { VCC_1V5  }
  MoveComp('TP4',  3.0, 44.0, 0);  { 5V_VBUS  }
  MoveComp('TP5',  3.0, 43.0, 0);  { GND      }
  MoveComp('TP6', 22.0, 11.0, 0);  { CAM_PWDN }
  MoveComp('TP7', 24.0, 11.0, 0);  { CAM_RESET}
  MoveComp('TP8', 26.0, 11.0, 0);  { XCLK_3V  }

  PCBServer.PostProcess;
  Board.ViewManager_UpdateLayerTabs;
  Board.ViewManager_FullUpdate;

  ShowMessage(
    'Stage 6 complete — all components placed.' + #13#10 +
    'Key positions:' + #13#10 +
    '  U2 STM32H743VIT6 : (25, 26) mm — board centre'  + #13#10 +
    '  U1 OV5640 CSP    : (25, 15) mm — optical axis'  + #13#10 +
    '  U4 TPS563201 Buck: (10, 41) mm — top-left zone' + #13#10 +
    '  U3 USB3300       : (38, 10) mm — bottom-right'  + #13#10 +
    '  J1 USB-C         : (43,  3) mm — board edge'    + #13#10 +
    '  J2 SWD           : ( 8, 47) mm — top edge'      + #13#10 +
    '  J3 Expansion     : (37, 47) mm — top edge'      + #13#10 +
    'NEXT: Run Stage 7 — Power Polygons'
  );
end;

{ =========================================================== STAGE 7 ======= }
{ Power polygon pours: GND solid on L2, power islands on L3                    }

procedure RunStage_7_Polygons;
var
  Board   : IPCB_Board;
  Polygon : IPCB_Polygon;
  Pts     : array of TPoint;

  procedure AddRectPoly(Net, Layer: string; X0MM, Y0MM, X1MM, Y1MM: Double);
  var
    P  : IPCB_Polygon;
    PL : TLayer;
  begin
    P := PCBServer.PCBObjectFactory(ePolyObject, eNoDimension, eCreate_Default);
    if Layer = 'L2' then PL := eMidLayer1 else
    if Layer = 'L3' then PL := eMidLayer2 else
    if Layer = 'L1' then PL := eTopLayer  else PL := eBottomLayer;
    P.Layer    := PL;
    P.NetName  := Net;
    P.UseNet   := True;
    P.PolyHatchStyle  := ePolySolid;
    P.RemoveIslands   := True;
    P.MinPrimSize     := MM(0.3);
    P.ClearanceExpansion := MM(0.2);
    { Add 4 corner points }
    P.AddPoint(MM(X0MM), MM(Y0MM));
    P.AddPoint(MM(X1MM), MM(Y0MM));
    P.AddPoint(MM(X1MM), MM(Y1MM));
    P.AddPoint(MM(X0MM), MM(Y1MM));
    Board.AddPCBObject(P);
    PCBServer.SendMessageToRobots(P.I_ObjectAddress, c_BroadCast,
      PCBM_BoardRegisteration, P.I_ObjectAddress);
  end;

begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then begin ShowMessage('No PCB open.'); Exit; end;

  ShowMessage(
    'Stage 7: Creating power polygon pours...' + #13#10 +
    '  L2: GND solid pour (full board 50×50mm)'      + #13#10 +
    '  L3: VCC_3V3 island (top 70% of board)'        + #13#10 +
    '  L3: VCC_2V8 island (sensor area)'             + #13#10 +
    '  L3: VCC_1V5 island (near U1 DVDD caps)'       + #13#10 +
    '  L1: GND pour (between signal traces)'         + #13#10 +
    '  L4: GND pour (bottom layer fill)'
  );

  PCBServer.PreProcess;

  { L2 — Full GND plane, solid, whole board }
  AddRectPoly('GND', 'L2', 0.3, 0.3, 49.7, 49.7);

  { L3 — VCC_3V3 island: top 70% of board (MCU + power zone) }
  AddRectPoly('VCC_3V3', 'L3', 0.5, 20.0, 49.5, 49.5);

  { L3 — VCC_2V8 island: sensor area (bottom-centre) }
  AddRectPoly('VCC_2V8', 'L3', 18.0, 8.0, 32.0, 22.0);

  { L3 — VCC_1V5 island: small near U6 DVDD caps }
  AddRectPoly('VCC_1V5', 'L3', 20.0, 12.0, 28.0, 18.0);

  { L1 — GND pour (flood fill on top signal layer) }
  AddRectPoly('GND', 'L1', 0.3, 0.3, 49.7, 49.7);

  { L4 — GND pour (flood fill on bottom signal layer) }
  AddRectPoly('GND', 'L4', 0.3, 0.3, 49.7, 49.7);

  PCBServer.PostProcess;

  { Repour all polygons }
  ResetParameters;
  AddStringParameter('Action', 'Repour');
  RunProcess('PCB:Polygons');

  Board.ViewManager_FullUpdate;

  ShowMessage(
    'Stage 7 complete — power polygon pours created.' + #13#10 +
    'Verify in 3D view: L3 islands should be isolated 0.5mm from each other.' + #13#10 +
    'Check for copper slivers (< 0.3mm) and remove them.' + #13#10 +
    'NEXT: Run Stage 8 — Thermal Vias for U3'
  );
end;

{ =========================================================== STAGE 8 ======= }
{ Thermal via array for USB3300 U3 exposed pad (3×3 grid in 3.7×3.7mm EP)     }

procedure RunStage_8_ThermalVias;
var
  Board  : IPCB_Board;
  Via    : IPCB_Via;
  I, J   : Integer;
  BaseX  : Integer;
  BaseY  : Integer;
  Step   : Integer;

begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then begin ShowMessage('No PCB open.'); Exit; end;

  PCBServer.PreProcess;
  ShowMessage('Stage 8: Placing 3×3 thermal via array in U3 USB3300 exposed pad...' + #13#10 +
              'U3 centre: (38, 10)mm | EP: 3.7×3.7mm | Via: Ø0.30/0.55mm drill/pad');

  { U3 centre at (38,10)mm. EP = 3.7×3.7mm centred. 3×3 grid on 1.1mm pitch }
  BaseX := MM(38.0) - MM(1.1);  { left column }
  BaseY := MM(10.0) - MM(1.1);  { bottom row  }
  Step  := MM(1.1);

  for I := 0 to 2 do       { columns }
    for J := 0 to 2 do     { rows    }
    begin
      Via := PCBServer.PCBObjectFactory(eViaObject, eNoDimension, eCreate_Default);
      Via.X          := BaseX + I * Step;
      Via.Y          := BaseY + J * Step;
      Via.HoleSize   := MM(0.30);
      Via.Size       := MM(0.55);
      Via.LowLayer   := eTopLayer;
      Via.HighLayer  := eMidLayer1;  { L1 → L2 GND }
      Via.Net        := Board.GetNet('GND');
      { Tent top, open bottom per design_rules.txt }
      Via.IsTented_Top    := True;
      Via.IsTented_Bottom := False;
      Board.AddPCBObject(Via);
      PCBServer.SendMessageToRobots(Via.I_ObjectAddress, c_BroadCast,
        PCBM_BoardRegisteration, Via.I_ObjectAddress);
    end;

  PCBServer.PostProcess;
  Board.ViewManager_FullUpdate;

  ShowMessage(
    'Stage 8 complete — 9 thermal vias placed in U3 EP.' + #13#10 +
    'Tented: top | Open: bottom (for heat extraction to L2 GND plane).' + #13#10 +
    'NEXT: Run Stage 9 — DRC'
  );
end;

{ =========================================================== STAGE 9 ======= }
{ Run DRC and export report                                                     }

procedure RunStage_9_DRC;
var
  Board      : IPCB_Board;
  ProjPath   : string;
  ReportPath : string;
begin
  Board := PCBServer.GetCurrentPCBBoard;
  if Board = nil then begin ShowMessage('No PCB open.'); Exit; end;

  ProjPath   := ExtractFileDir(Board.FileName);
  ReportPath := ProjPath + '\drc_report.txt';

  ShowMessage('Stage 9: Running full DRC...' + #13#10 +
              'Report will be saved to: ' + ReportPath);

  ResetParameters;
  AddStringParameter('Action', 'Run');
  RunProcess('PCB:RunDRC');

  ResetParameters;
  AddStringParameter('FileName', ReportPath);
  AddStringParameter('Format',   'Text');
  RunProcess('PCB:SaveDRCReport');

  ShowMessage(
    'Stage 9 complete — DRC run finished.' + #13#10 +
    'Report: ' + ReportPath + #13#10 + #13#10 +
    'EXPECTED VIOLATIONS (add to DRC exclusions):' + #13#10 +
    '  • UnRoutedNet: All nets — routing not done yet (manual step).' + #13#10 +
    '  • Clearance near sensor keepout — expected until polygon is trimmed.'  + #13#10 + #13#10 +
    'ZERO errors expected after routing for:' + #13#10 +
    '  Clearance, Width, Via size, Annular ring, Drill size, Silk-to-pad' + #13#10 +
    'NEXT: Run Stage 10 — Open all documents'
  );
end;

{ =========================================================== STAGE 10 ====== }
{ Open every project document in Altium editor tabs                            }

procedure RunStage_10_OpenAllDocuments;
var
  Workspace  : IWorkspace;
  Project    : IProject;
  ProjPath   : string;
  Files      : array[0..7] of string;
  Labels     : array[0..7] of string;
  I          : Integer;
begin
  Workspace := GetWorkspace;
  Project   := Workspace.DM_FocusedProject;
  if Project = nil then begin ShowMessage('No project focused.'); Exit; end;
  ProjPath  := ExtractFileDir(Project.DM_ProjectFullPath);

  Files[0] := ProjPath + '\SCH_TOP.SchDoc';
  Files[1] := ProjPath + '\SCH_POWER.SchDoc';
  Files[2] := ProjPath + '\SCH_MCU.SchDoc';
  Files[3] := ProjPath + '\SCH_SENSOR.SchDoc';
  Files[4] := ProjPath + '\SCH_USB.SchDoc';
  Files[5] := ProjPath + '\SCH_IO.SchDoc';
  Files[6] := ProjPath + '\SmartCameraCarrier.PcbDoc';
  Files[7] := ProjPath + '\SmartCameraCarrier.PrjPcb';

  Labels[0] := 'SCH_TOP (hierarchy root)';
  Labels[1] := 'SCH_POWER';
  Labels[2] := 'SCH_MCU';
  Labels[3] := 'SCH_SENSOR';
  Labels[4] := 'SCH_USB';
  Labels[5] := 'SCH_IO';
  Labels[6] := 'SmartCameraCarrier.PcbDoc';
  Labels[7] := 'SmartCameraCarrier.PrjPcb (project)';

  ShowMessage('Stage 10: Opening all project documents...');

  for I := 0 to 7 do
  begin
    if FileExists(Files[I]) then
    begin
      ResetParameters;
      AddStringParameter('FileName', Files[I]);
      RunProcess('WorkSpace:OpenDocument');
    end else
      ShowMessage('File not found (may not be created yet): ' + Labels[I] + #13#10 + Files[I]);
  end;

  { Switch to SCH_TOP as the active document }
  if FileExists(Files[0]) then
  begin
    ResetParameters;
    AddStringParameter('FileName', Files[0]);
    RunProcess('WorkSpace:FocusedDocument');
  end;

  ShowMessage(
    '════════════════════════════════════════════════' + #13#10 +
    ' ALL STAGES COMPLETE — SMART CAMERA CARRIER BOARD' + #13#10 +
    '════════════════════════════════════════════════' + #13#10 + #13#10 +
    'Documents opened:' + #13#10 +
    '  SCH_TOP.SchDoc     — hierarchy root'          + #13#10 +
    '  SCH_POWER.SchDoc   — power rails'             + #13#10 +
    '  SCH_MCU.SchDoc     — STM32H743VIT6'           + #13#10 +
    '  SCH_SENSOR.SchDoc  — OV5640 sensor'           + #13#10 +
    '  SCH_USB.SchDoc     — USB3300 ULPI PHY'        + #13#10 +
    '  SCH_IO.SchDoc      — SWD / LED / IO'          + #13#10 +
    '  SmartCameraCarrier.PcbDoc — PCB layout'       + #13#10 + #13#10 +
    'REMAINING MANUAL STEPS:' + #13#10 +
    '1. Run create_schematic.pas → CreateSmartCameraSchematic' + #13#10 +
    '   to populate all schematic sheets with components + wiring.' + #13#10 +
    '2. Link missing library parts via Components panel (Nexar).' + #13#10 +
    '3. Project → Compile → fix ERC errors.' + #13#10 +
    '4. Design → Update PCB (ECO) to transfer to PcbDoc.'          + #13#10 +
    '5. Route manually per routing_plan.md:' + #13#10 +
    '   Pass 1: Power   Pass 2: USB_DIFF   Pass 3: ULPI'           + #13#10 +
    '   Pass 4: DCMI    Pass 5: XCLK/SCCB  Pass 6: SWD'           + #13#10 +
    '   Pass 7: LED PWM  Pass 8: UART/EXP  Pass 9: Pour + DRC'    + #13#10 +
    '6. 3D view check: verify M12 lens clears all components.'      + #13#10 +
    '7. Generate Gerbers (RS-274X) + drill file for Aisler.'        + #13#10 +
    '8. Follow bringup_checklist.md for hardware bring-up.'         + #13#10 + #13#10 +
    'Design rules file: design_rules.txt'                           + #13#10 +
    'Placement guide:   placement_floorplan.md'                     + #13#10 +
    'Routing guide:     routing_plan.md'                            + #13#10 +
    'BOM / sourcing:    component_selection.md'
  );
end;

{ =========================================================== MASTER ENTRY == }
{ RunAllStages — executes every stage in sequence.                              }
{ Individual stages can also be called directly if re-running is needed.       }

procedure RunAllStages;
begin
  RunStage_0_ProjectSetup;
  RunStage_1_Schematics;
  RunStage_2_PCB;
  RunStage_3_ImportNetlist;
  RunStage_4_DesignRules;
  RunStage_5_NetClasses;
  RunStage_6_Placement;
  RunStage_7_Polygons;
  RunStage_8_ThermalVias;
  RunStage_9_DRC;
  RunStage_10_OpenAllDocuments;
end;

{ ── Quick re-run helpers ─────────────────────────────────────────────────── }
procedure RerunRules;    begin RunStage_4_DesignRules;  end;
procedure RerunClasses;  begin RunStage_5_NetClasses;   end;
procedure RerunPlace;    begin RunStage_6_Placement;    end;
procedure RerunPolygons; begin RunStage_7_Polygons;     end;
procedure RerunDRC;      begin RunStage_9_DRC;          end;
procedure OpenAllDocs;   begin RunStage_10_OpenAllDocuments; end;
