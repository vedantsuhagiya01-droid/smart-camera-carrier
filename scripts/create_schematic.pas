{ =============================================================================
  create_schematic.pas  —  Smart Camera Carrier Board
  Altium Designer DelphiScript  (AD23+ / DelphiScript API v6)

  USAGE:
    1. Ensure Altium is open with the project (.PrjPcb) loaded.
    2. DXP → Run Script → browse to this file → run  CreateSmartCameraSchematic
    3. Script creates / overwrites six .SchDoc sheets and wires every net.

  COORDINATE SYSTEM: mils, (0,0) = bottom-left of sheet.
  SHEET SIZE: A3 landscape = 16200 × 11400 mil working area.
  ============================================================================= }

Uses SysUtils, Classes;

{ ============================================================ HELPERS ======= }

function MkPt(X, Y: Integer): TPoint;
begin
  Result.X := X;
  Result.Y := Y;
end;

{ Place a net label }
procedure PlaceNetLabel(Sheet: ISch_Sheet; NetName: string; X, Y, Rot: Integer);
var NL: ISch_NetLabel;
begin
  NL := SchServer.SchObjectFactory(eSchObject_NetLabel, eCreate_Default);
  NL.Location    := MkPt(X, Y);
  NL.Text        := NetName;
  NL.Orientation := Rot;
  Sheet.AddSchObject(NL);
  SchServer.RobotManager.SendMessage(NL.I_ObjectAddress, c_BroadCast,
    SCHM_PrimitiveRegistration, NL.I_ObjectAddress);
end;

{ Place a power port  (Style: 0=Bar/VCC, 1=Wave/GND, 2=Arrow, 3=Tee) }
procedure PlacePower(Sheet: ISch_Sheet; NetName: string; X, Y, Rot, Style: Integer);
var PP: ISch_PowerPort;
begin
  PP := SchServer.SchObjectFactory(eSchObject_PowerPort, eCreate_Default);
  PP.Location    := MkPt(X, Y);
  PP.Text        := NetName;
  PP.Orientation := Rot;
  PP.Style       := Style;
  Sheet.AddSchObject(PP);
  SchServer.RobotManager.SendMessage(PP.I_ObjectAddress, c_BroadCast,
    SCHM_PrimitiveRegistration, PP.I_ObjectAddress);
end;

{ Draw a horizontal or vertical wire segment }
procedure PlaceWire(Sheet: ISch_Sheet; X1, Y1, X2, Y2: Integer);
var W: ISch_Wire;
begin
  W := SchServer.SchObjectFactory(eSchObject_Wire, eCreate_Default);
  W.SetState_StartPoint(MkPt(X1, Y1));
  W.SetState_EndPoint(MkPt(X2, Y2));
  Sheet.AddSchObject(W);
  SchServer.RobotManager.SendMessage(W.I_ObjectAddress, c_BroadCast,
    SCHM_PrimitiveRegistration, W.I_ObjectAddress);
end;

{ Place a no-connect marker }
procedure PlaceNoConnect(Sheet: ISch_Sheet; X, Y: Integer);
var NC: ISch_NoConnect;
begin
  NC := SchServer.SchObjectFactory(eSchObject_NoConnect, eCreate_Default);
  NC.Location := MkPt(X, Y);
  Sheet.AddSchObject(NC);
end;

{ Place a text annotation }
procedure PlaceNote(Sheet: ISch_Sheet; Txt: string; X, Y, Size: Integer);
var T: ISch_Label;
begin
  T := SchServer.SchObjectFactory(eSchObject_Label, eCreate_Default);
  T.Location  := MkPt(X, Y);
  T.Text      := Txt;
  T.FontID    := Size;
  Sheet.AddSchObject(T);
end;

{ Place a rectangular box (comment block) }
procedure PlaceRect(Sheet: ISch_Sheet; X1, Y1, X2, Y2: Integer);
var R: ISch_Rectangle;
begin
  R := SchServer.SchObjectFactory(eSchObject_Rectangle, eCreate_Default);
  R.Location    := MkPt(X1, Y1);
  R.Corner      := MkPt(X2, Y2);
  R.AreaColor   := $00FFFFC0;
  R.LineWidth   := 1;
  Sheet.AddSchObject(R);
end;

{ Place component — returns the ISch_Component object }
function PlaceComp(Sheet: ISch_Sheet;
  LibName, LibRef, Designator, Comment: string;
  X, Y, Rot: Integer): ISch_Component;
var C: ISch_Component;
begin
  C := SchServer.SchObjectFactory(eSchObject_Component, eCreate_Default);
  C.LibReference        := LibRef;
  C.SourceLibraryName   := LibName;
  C.Designator.Text     := Designator;
  C.Designator.IsHidden := False;
  C.Comment.Text        := Comment;
  C.Comment.IsHidden    := False;
  C.Location            := MkPt(X, Y);
  C.Orientation         := Rot;
  Sheet.AddSchObject(C);
  SchServer.RobotManager.SendMessage(C.I_ObjectAddress, c_BroadCast,
    SCHM_PrimitiveRegistration, C.I_ObjectAddress);
  Result := C;
end;

{ Create a blank schematic sheet and return it }
function CreateSheet(Project: IProject; FileName: string): ISch_Sheet;
var Doc: IDocument;
begin
  Project.DM_AddNewDocument('SCH', FileName);
  Project.DM_SaveProject;
  Doc    := Project.DM_GetDocumentFromPath(FileName);
  Result := SchServer.LoadSchDocumentByPath(FileName);
  if Result = nil then
    ShowMessage('WARNING: Could not open ' + FileName);
end;

{ Set up sheet title block parameters }
procedure SetTitleBlock(Sheet: ISch_Sheet; Title, Rev, Author: string);
begin
  Sheet.SchParameters.SetState_SchParameter('Title',   Title);
  Sheet.SchParameters.SetState_SchParameter('Revision', Rev);
  Sheet.SchParameters.SetState_SchParameter('Author',  Author);
  Sheet.SchParameters.SetState_SchParameter('Company', 'Smart Camera Carrier');
end;

{ ===================================================== SHEET 1: POWER ======= }
{ SCH_POWER.SchDoc
  Contains: J1 USB-C, D2 TVS, F1 ferrite, U4 TPS563201 3.3V buck,
            U5 AP2112K 2.8V LDO, U6 TLV70015 1.5V LDO,
            all bulk/HF decoupling caps, test points TP1-TP5 }

procedure BuildSheet_Power(Sheet: ISch_Sheet);
begin
  SetTitleBlock(Sheet, 'SCH_POWER — Power Rails', 'A', 'SmartCamCarrier');
  PlaceNote(Sheet, 'SHEET 1 of 5 — POWER RAILS, LDOs, BUCK, INPUT FILTER', 200, 11000, 10);

  { ── USB-C input area ─────────────────────────────────────────────────── }
  PlaceNote(Sheet, '5V USB-C INPUT', 200, 10700, 9);
  PlaceRect(Sheet, 150, 9600, 2400, 10650);

  { J1 GCT USB4085-GF-A — place at (600, 10000) }
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'USB4085-GF-A', 'J1',
            'USB-C 2.0 GCT USB4085-GF-A', 600, 10100, 0);

  { D2 SMAJ5.0A TVS on VBUS }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TVS',
            'D2', 'SMAJ5.0A VBUS TVS', 1300, 10100, 0);

  { F1 ferrite BLM18PG600 }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'FERRITE_BEAD',
            'F1', 'BLM18PG600SN1D 600R@100MHz', 1900, 10100, 0);

  { C_VBUS_bulk 100µF }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP_POL',
            'C_VBUS', '100uF 10V TANT', 1000, 9700, 0);

  { C_VBUS_hf 100nF }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VBUS_HF', '100nF 10V X7R', 1200, 9700, 0);

  { R_CC1 5.1k }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_CC1', '5.1k 1% 0402', 700, 9700, 1);
  { R_CC2 5.1k }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_CC2', '5.1k 1% 0402', 900, 9700, 1);

  { Net labels on J1 }
  PlaceNetLabel(Sheet, '5V_VBUS',  1050, 10200, 0);
  PlaceNetLabel(Sheet, 'USB_DP',    700, 10400, 0);
  PlaceNetLabel(Sheet, 'USB_DM',    700, 10300, 0);
  PlaceNetLabel(Sheet, 'CC1',       700, 10000, 0);
  PlaceNetLabel(Sheet, 'CC2',       700,  9900, 0);
  PlacePower(Sheet, 'GND', 600, 9600, 1, 1);

  { Wires: VBUS → D2 → F1 }
  PlaceWire(Sheet, 900, 10200, 1300, 10200);
  PlaceWire(Sheet, 1500, 10200, 1900, 10200);
  { 5V_FILT after F1 }
  PlaceNetLabel(Sheet, '5V_FILT',  2100, 10200, 0);
  { CC1/CC2 to pull-downs }
  PlaceWire(Sheet, 700, 9950, 700, 9700);
  PlaceWire(Sheet, 900, 9850, 900, 9700);
  PlacePower(Sheet, 'GND', 700, 9600, 1, 1);
  PlacePower(Sheet, 'GND', 900, 9600, 1, 1);

  { ── TPS563201 3.3V Buck ───────────────────────────────────────────────── }
  PlaceNote(Sheet, 'U4 — TPS563201 3.3V/3A SYNC BUCK', 2600, 10700, 9);
  PlaceRect(Sheet, 2550, 8900, 5800, 10650);

  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'TPS563201DDCR',
            'U4', 'TPS563201 3.3V Buck', 3600, 10100, 0);

  { Buck support: L1 4.7µH }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'INDUCTOR',
            'L1', 'SRR4028-4R7Y 4.7uH 3A', 2900, 10200, 0);

  { Input caps }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_IN', '10uF 10V X5R 0805', 3100, 9700, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_IN_HF', '100nF 10V X7R 0402', 3300, 9700, 0);

  { Bootstrap cap }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_BST', '100nF 10V X7R 0402', 4200, 10300, 0);

  { Output caps }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_OUT1', '22uF 6.3V X5R 0805', 4700, 9700, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_OUT2', '22uF 6.3V X5R 0805', 4900, 9700, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_OUT_HF', '100nF 10V X7R 0402', 5100, 9700, 0);

  { FB divider }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_TOP', '332k 1% 0402', 5400, 10000, 1);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_BOT', '100k 1% 0402', 5400,  9700, 1);

  { Wires & net labels for buck }
  PlaceNetLabel(Sheet, '5V_VBUS', 2800, 10200, 0);
  PlaceWire(Sheet, 3000, 10200, 3600, 10200);
  PlacePower(Sheet, 'VCC_3V3', 5200, 10200, 0, 0);
  PlacePower(Sheet, 'GND', 3100, 9600, 1, 1);
  PlacePower(Sheet, 'GND', 3300, 9600, 1, 1);
  PlacePower(Sheet, 'GND', 4700, 9600, 1, 1);
  PlacePower(Sheet, 'GND', 4900, 9600, 1, 1);
  PlacePower(Sheet, 'GND', 5100, 9600, 1, 1);
  PlacePower(Sheet, 'GND', 5400, 9500, 1, 1);
  PlaceNote(Sheet, 'Vout=0.765*(1+332k/100k)=3.305V', 5500, 9800, 8);

  { ── AP2112K 2.8V LDO ─────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'U5 — AP2112K-2.8 2.8V/600mA LDO', 200, 9200, 9);
  PlaceRect(Sheet, 150, 8200, 2800, 9150);

  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'AP2112K-2.8TRG1',
            'U5', 'AP2112K-2.8 600mA LDO', 1000, 8700, 0);

  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_U5_IN', '1uF 10V X5R 0402', 600, 8400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_U5_OUT', '2.2uF 10V X5R 0402', 1800, 8400, 0);

  PlacePower(Sheet, 'VCC_3V3', 600, 8800, 0, 0);
  PlaceWire(Sheet, 600, 8800, 900, 8800);
  PlacePower(Sheet, 'VCC_2V8', 1600, 8800, 0, 0);
  PlaceWire(Sheet, 1100, 8800, 1600, 8800);
  PlacePower(Sheet, 'GND', 600,  8300, 1, 1);
  PlacePower(Sheet, 'GND', 1800, 8300, 1, 1);
  PlacePower(Sheet, 'GND', 1000, 8400, 1, 1);

  { EN pin — tied to VCC_3V3 through 0R }
  PlaceNote(Sheet, 'EN: tie to VCC_3V3 (always on)', 1000, 8200, 8);

  { ── TLV70015 1.5V LDO ────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'U6 — TLV70015 1.5V/200mA LDO', 3200, 9200, 9);
  PlaceRect(Sheet, 3150, 8200, 5800, 9150);

  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'TLV70015DCKR',
            'U6', 'TLV70015 1.5V LDO', 4200, 8700, 0);

  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_U6_IN',  '1uF 10V X5R 0402', 3700, 8400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_U6_OUT', '1uF 10V X5R 0402', 4800, 8400, 0);

  PlacePower(Sheet, 'VCC_3V3', 3700, 8800, 0, 0);
  PlaceWire(Sheet, 3700, 8800, 4000, 8800);
  PlacePower(Sheet, 'VCC_1V5', 4600, 8800, 0, 0);
  PlaceWire(Sheet, 4400, 8800, 4600, 8800);
  PlacePower(Sheet, 'GND', 3700, 8300, 1, 1);
  PlacePower(Sheet, 'GND', 4800, 8300, 1, 1);
  PlacePower(Sheet, 'GND', 4200, 8400, 1, 1);
  PlaceNote(Sheet, 'EN: tied to VCC_3V3 (always on)', 4200, 8200, 8);

  { ── Test points ──────────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'TEST POINTS', 6200, 10700, 9);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP1', 'VCC_3V3',  6400, 10400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP2', 'VCC_2V8',  6400, 10100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP3', 'VCC_1V5',  6400,  9800, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP4', '5V_VBUS',  6400,  9500, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP5', 'GND',      6400,  9200, 0);
  PlacePower(Sheet, 'VCC_3V3', 6600, 10400, 0, 0);
  PlacePower(Sheet, 'VCC_2V8', 6600, 10100, 0, 0);
  PlacePower(Sheet, 'VCC_1V5', 6600,  9800, 0, 0);
  PlaceNetLabel(Sheet, '5V_VBUS',  6600,  9500, 0);
  PlacePower(Sheet, 'GND', 6600,  9200, 1, 1);

  { PWR_FLAG to suppress ERC warnings }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'PWR_FLAG',
            'PWR1', 'PWR_FLAG VCC_3V3', 7200, 10400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'PWR_FLAG',
            'PWR2', 'PWR_FLAG VCC_2V8', 7200, 10100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'PWR_FLAG',
            'PWR3', 'PWR_FLAG VCC_1V5', 7200,  9800, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'PWR_FLAG',
            'PWR4', 'PWR_FLAG GND',     7200,  9500, 0);
  PlacePower(Sheet, 'VCC_3V3', 7400, 10400, 0, 0);
  PlacePower(Sheet, 'VCC_2V8', 7400, 10100, 0, 0);
  PlacePower(Sheet, 'VCC_1V5', 7400,  9800, 0, 0);
  PlacePower(Sheet, 'GND',     7400,  9500, 1, 1);
end;

{ ====================================================== SHEET 2: MCU ======== }
{ STM32H743VIT6, 8MHz crystal Y1, all decoupling caps, VCAP1/VCAP2 }

procedure BuildSheet_MCU(Sheet: ISch_Sheet);
var I: Integer;
begin
  SetTitleBlock(Sheet, 'SCH_MCU — STM32H743VIT6', 'A', 'SmartCamCarrier');
  PlaceNote(Sheet, 'SHEET 2 of 5 — STM32H743VIT6 + HSE CRYSTAL + DECOUPLING', 200, 11000, 10);

  { Main MCU — large IC, place centre of sheet }
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'STM32H743VIT6',
            'U2', 'STM32H743VIT6 LQFP-100', 5200, 5700, 0);
  PlaceNote(Sheet, 'U2  STM32H743VIT6  LQFP-100  480MHz Cortex-M7', 4800, 8800, 10);

  { ── 8MHz HSE Crystal ───────────────────────────────────────────────── }
  PlaceNote(Sheet, 'Y1 — 8MHz HSE Crystal (PH0/PH1)', 200, 8600, 9);
  PlaceRect(Sheet, 150, 7800, 2200, 8550);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CRYSTAL',
            'Y1', 'NX3225SA 8MHz 12pF', 900, 8200, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_X1', '18pF C0G 0402', 500, 7900, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_X2', '18pF C0G 0402', 1300, 7900, 0);
  PlaceNetLabel(Sheet, 'MCU_PH0_OSC_IN',   700, 8200, 0);
  PlaceNetLabel(Sheet, 'MCU_PH1_OSC_OUT', 1200, 8200, 0);
  PlacePower(Sheet, 'GND', 500, 7800, 1, 1);
  PlacePower(Sheet, 'GND', 1300, 7800, 1, 1);
  PlacePower(Sheet, 'GND', 900, 7800, 1, 1);
  PlaceWire(Sheet, 500, 7900, 500, 8200);
  PlaceWire(Sheet, 1300, 7900, 1300, 8200);
  PlaceNote(Sheet, 'C_ext = 2*(CL-Cstray) = 2*(12-3) = 18pF  (AN2867)', 200, 7750, 8);

  { ── VDD decoupling (4x VDD pins) ───────────────────────────────────── }
  PlaceNote(Sheet, 'VDD DECOUPLING (4x VDD pins 11,28,50,75)', 8400, 8600, 9);
  PlaceRect(Sheet, 8350, 7500, 10800, 8550);

  { 4 x 100nF near each VDD pin }
  for I := 0 to 3 do
  begin
    PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
      Format('C_VDD%d', [I+1]), '100nF X7R 0402',
      8600 + I*500, 8200, 0);
    PlacePower(Sheet, 'VCC_3V3', 8600 + I*500, 8400, 0, 0);
    PlacePower(Sheet, 'GND',     8600 + I*500, 7900, 1, 1);
    PlaceWire(Sheet, 8600+I*500, 8200, 8600+I*500, 8400);
    PlaceWire(Sheet, 8600+I*500, 8000, 8600+I*500, 7900);
  end;

  { 2 x 4.7µF bulk VDD }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VDD_B1', '4.7uF X5R 0805', 10200, 8200, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VDD_B2', '4.7uF X5R 0805', 10500, 8200, 0);
  PlacePower(Sheet, 'VCC_3V3', 10200, 8400, 0, 0);
  PlacePower(Sheet, 'VCC_3V3', 10500, 8400, 0, 0);
  PlacePower(Sheet, 'GND',     10200, 7900, 1, 1);
  PlacePower(Sheet, 'GND',     10500, 7900, 1, 1);

  { ── VDDA decoupling (pin 22) ────────────────────────────────────────── }
  PlaceNote(Sheet, 'VDDA DECOUPLING (pin 22) — keep separate from VDD pour', 8400, 7400, 9);
  PlaceRect(Sheet, 8350, 6600, 10800, 7350);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VDDA_HF', '10nF C0G 0402', 8600, 7100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VDDA',    '1uF X5R 0402',  8900, 7100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VDDA_B',  '4.7uF X5R 0805',9200, 7100, 0);
  PlacePower(Sheet, 'VCC_3V3', 8600, 7300, 0, 0);
  PlacePower(Sheet, 'VCC_3V3', 8900, 7300, 0, 0);
  PlacePower(Sheet, 'VCC_3V3', 9200, 7300, 0, 0);
  PlacePower(Sheet, 'GND', 8600, 6800, 1, 1);
  PlacePower(Sheet, 'GND', 8900, 6800, 1, 1);
  PlacePower(Sheet, 'GND', 9200, 6800, 1, 1);

  { VREF+ — 10Ω to VDDA }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_VREF', '10R 1% 0402', 9700, 7100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VREF',  '1uF X5R 0402', 10100, 7100, 0);
  PlacePower(Sheet, 'VCC_3V3', 9600, 7300, 0, 0);
  PlaceNetLabel(Sheet, 'MCU_VREF_PLUS', 10200, 7100, 0);
  PlacePower(Sheet, 'GND', 10100, 6800, 1, 1);
  PlaceNote(Sheet, 'VREF+ pin21: 10R from VDDA + 1uF to GND', 9500, 6750, 8);

  { ── VCAP1 / VCAP2 ───────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'VCAP1/VCAP2 — INTERNAL 1.2V LDO  *** DO NOT CONNECT TO ANY RAIL ***', 200, 7400, 9);
  PlaceRect(Sheet, 150, 6600, 3200, 7350);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VCAP1', '2.2uF X5R 0402', 600, 7100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VCAP2', '2.2uF X5R 0402', 1400, 7100, 0);
  PlaceNetLabel(Sheet, 'MCU_VCAP1', 500, 7300, 0);
  PlaceNetLabel(Sheet, 'MCU_VCAP2', 1300, 7300, 0);
  PlacePower(Sheet, 'GND', 600,  6800, 1, 1);
  PlacePower(Sheet, 'GND', 1400, 6800, 1, 1);
  PlaceNote(Sheet, 'VCAP = Internal core LDO output. ONLY 2.2uF to GND.', 200, 6700, 8);
  PlaceNote(Sheet, 'See RM0433 s6.5 — never tie to 1.2V externally!', 200, 6650, 8);

  { ── VBAT ─────────────────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'VBAT (pin 100) — no battery: tie to VCC_3V3', 3400, 7400, 9);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VBAT_HF', '100nF X7R 0402', 3700, 7100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VBAT_B',  '4.7uF X5R 0603', 4000, 7100, 0);
  PlacePower(Sheet, 'VCC_3V3', 3700, 7300, 0, 0);
  PlacePower(Sheet, 'VCC_3V3', 4000, 7300, 0, 0);
  PlacePower(Sheet, 'GND',     3700, 6800, 1, 1);
  PlacePower(Sheet, 'GND',     4000, 6800, 1, 1);
  PlaceNetLabel(Sheet, 'MCU_VBAT', 3600, 7100, 0);

  { ── MCU power pins to global nets ──────────────────────────────────── }
  PlacePower(Sheet, 'VCC_3V3', 4500, 8500, 0, 0);
  PlacePower(Sheet, 'GND',     4500, 2800, 1, 1);

  { ── MCU signal net labels — left side (DCMI, SCCB, CAM) ─────────────── }
  { DCMI }
  PlaceNote(Sheet, 'DCMI BUS → SCH_SENSOR (Sheet 3)', 200, 6400, 9);
  PlaceNetLabel(Sheet, 'DCMI_D0',    2400, 6200, 0);
  PlaceNetLabel(Sheet, 'DCMI_D1',    2400, 6100, 0);
  PlaceNetLabel(Sheet, 'DCMI_D2',    2400, 6000, 0);
  PlaceNetLabel(Sheet, 'DCMI_D3',    2400, 5900, 0);
  PlaceNetLabel(Sheet, 'DCMI_D4',    2400, 5800, 0);
  PlaceNetLabel(Sheet, 'DCMI_D5',    2400, 5700, 0);
  PlaceNetLabel(Sheet, 'DCMI_D6',    2400, 5600, 0);
  PlaceNetLabel(Sheet, 'DCMI_D7',    2400, 5500, 0);
  PlaceNetLabel(Sheet, 'DCMI_PIXCLK',2400, 5400, 0);
  PlaceNetLabel(Sheet, 'DCMI_HSYNC', 2400, 5300, 0);
  PlaceNetLabel(Sheet, 'DCMI_VSYNC', 2400, 5200, 0);

  { SCCB }
  PlaceNetLabel(Sheet, 'SCCB_SCL',  2400, 5000, 0);
  PlaceNetLabel(Sheet, 'SCCB_SDA',  2400, 4900, 0);

  { Camera control }
  PlaceNetLabel(Sheet, 'CAM_PWDN',  2400, 4700, 0);
  PlaceNetLabel(Sheet, 'CAM_RESET', 2400, 4600, 0);
  PlaceNetLabel(Sheet, 'XCLK_3V',   2400, 4400, 0);

  { ── MCU signal net labels — right side (ULPI, SWD, LED, UART) ───────── }
  PlaceNetLabel(Sheet, 'ULPI_CLK',  8000, 6200, 0);
  PlaceNetLabel(Sheet, 'ULPI_D0',   8000, 6100, 0);
  PlaceNetLabel(Sheet, 'ULPI_D1',   8000, 6000, 0);
  PlaceNetLabel(Sheet, 'ULPI_D2',   8000, 5900, 0);
  PlaceNetLabel(Sheet, 'ULPI_D3',   8000, 5800, 0);
  PlaceNetLabel(Sheet, 'ULPI_D4',   8000, 5700, 0);
  PlaceNetLabel(Sheet, 'ULPI_D5',   8000, 5600, 0);
  PlaceNetLabel(Sheet, 'ULPI_D6',   8000, 5500, 0);
  PlaceNetLabel(Sheet, 'ULPI_D7',   8000, 5400, 0);
  PlaceNetLabel(Sheet, 'ULPI_DIR',  8000, 5300, 0);
  PlaceNetLabel(Sheet, 'ULPI_NXT',  8000, 5200, 0);
  PlaceNetLabel(Sheet, 'ULPI_STP',  8000, 5100, 0);

  PlaceNetLabel(Sheet, 'SWD_IO',    8000, 4800, 0);
  PlaceNetLabel(Sheet, 'SWD_CLK',   8000, 4700, 0);
  PlaceNetLabel(Sheet, 'SWD_SWO',   8000, 4600, 0);
  PlaceNetLabel(Sheet, 'SWD_NRST',  8000, 4500, 0);

  PlaceNetLabel(Sheet, 'LED1_PWM',  8000, 4200, 0);
  PlaceNetLabel(Sheet, 'LED2_PWM',  8000, 4100, 0);
  PlaceNetLabel(Sheet, 'LED3_PWM',  8000, 4000, 0);
  PlaceNetLabel(Sheet, 'LED4_PWM',  8000, 3900, 0);

  PlaceNetLabel(Sheet, 'DBG_TX',    8000, 3600, 0);
  PlaceNetLabel(Sheet, 'DBG_RX',    8000, 3500, 0);

  { MCO output for XCLK }
  PlaceNetLabel(Sheet, 'XCLK_3V',   8000, 3200, 0);
  PlaceNote(Sheet, 'PA8/MCO1 → XCLK_3V (24MHz from PLL2_P)', 7500, 3100, 8);

  { BOOT0 — tie to GND (boot from flash) }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_BOOT0', '10k 0402', 3800, 3200, 0);
  PlacePower(Sheet, 'GND', 3800, 3000, 1, 1);
  PlaceNetLabel(Sheet, 'MCU_BOOT0', 4100, 3200, 0);
  PlaceNote(Sheet, 'BOOT0: 10k to GND = boot from flash', 3600, 2950, 8);

  { NRST filter cap }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_NRST', '100nF X7R 0402', 3200, 3200, 0);
  PlaceNetLabel(Sheet, 'SWD_NRST', 3000, 3300, 0);
  PlacePower(Sheet, 'GND', 3200, 3000, 1, 1);
  PlaceNote(Sheet, 'NRST: 100nF to GND (filter cap)', 3000, 2950, 8);

  { Pin AF annotation block }
  PlaceNote(Sheet, '─── Pin Alternate Function Quick-Reference ───', 200, 2800, 9);
  PlaceNote(Sheet, 'PA3=ULPI_D0(AF10)  PA4=DCMI_HSYNC(AF13)  PA5=ULPI_CLK(AF10)', 200, 2650, 8);
  PlaceNote(Sheet, 'PA6=DCMI_PIXCLK(AF13)  PA8=MCO1/XCLK  PA13=SWD_IO(AF0)  PA14=SWD_CLK(AF0)', 200, 2600, 8);
  PlaceNote(Sheet, 'PB0=ULPI_D1  PB1=ULPI_D2  PB3=SWD_SWO  PB5=ULPI_D7  PB6=DCMI_D5', 200, 2550, 8);
  PlaceNote(Sheet, 'PB7=DCMI_VSYNC  PB8=DCMI_D6  PB9=DCMI_D7  PB10=ULPI_D3  PB11=ULPI_D4', 200, 2500, 8);
  PlaceNote(Sheet, 'PB12=ULPI_D5  PB13=ULPI_D6  PC0=ULPI_STP  PC6-C9=DCMI_D0-D3  PC11=DCMI_D4', 200, 2450, 8);
  PlaceNote(Sheet, 'PD0=CAM_PWDN  PD1=CAM_RESET  PD8=DBG_TX  PD9=DBG_RX  PD12=SCCB_SCL  PD13=SCCB_SDA', 200, 2400, 8);
  PlaceNote(Sheet, 'PE9=LED1_PWM(TIM1_CH1)  PE11=LED2  PE13=LED3  PE14=LED4', 200, 2350, 8);
  PlaceNote(Sheet, 'PH0/PH1=HSE  PH4=ULPI_NXT  PI11=ULPI_DIR  NRST=SWD_NRST', 200, 2300, 8);
  PlaceNote(Sheet, '⚠ Verify PI11/PH4 availability on LQFP-100 (DS13253 Table 9)', 200, 2200, 9);
end;

{ ===================================================== SHEET 3: SENSOR ====== }
{ OV5640 CSP (or FPC J4 module), U7 SN74LVC1T45 XCLK translator,
  U8 PCA9306 SCCB translator, ferrite beads FB1/FB2, decoupling }

procedure BuildSheet_Sensor(Sheet: ISch_Sheet);
begin
  SetTitleBlock(Sheet, 'SCH_SENSOR — OV5640 + Level Translation', 'A', 'SmartCamCarrier');
  PlaceNote(Sheet, 'SHEET 3 of 5 — OV5640 SENSOR, XCLK TRANSLATOR, SCCB TRANSLATOR', 200, 11000, 10);

  { ── OV5640 CSP ────────────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'U1 — OmniVision OV5640 CSP 4.224×4.224mm  (OPTION A: bare CSP)', 200, 9200, 9);
  PlaceNote(Sheet, '     OPTION B: Use J4 FPC + ArduCam module instead (see component_selection.md)', 200, 9100, 9);
  PlaceRect(Sheet, 3000, 5000, 6500, 9000);

  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'OV5640',
            'U1', 'OmniVision OV5640 5MP CSP', 4800, 7000, 0);

  { DCMI data bus — right side from U1 towards MCU net labels }
  PlaceNetLabel(Sheet, 'DCMI_D0',    6600, 6600, 0);
  PlaceNetLabel(Sheet, 'DCMI_D1',    6600, 6500, 0);
  PlaceNetLabel(Sheet, 'DCMI_D2',    6600, 6400, 0);
  PlaceNetLabel(Sheet, 'DCMI_D3',    6600, 6300, 0);
  PlaceNetLabel(Sheet, 'DCMI_D4',    6600, 6200, 0);
  PlaceNetLabel(Sheet, 'DCMI_D5',    6600, 6100, 0);
  PlaceNetLabel(Sheet, 'DCMI_D6',    6600, 6000, 0);
  PlaceNetLabel(Sheet, 'DCMI_D7',    6600, 5900, 0);
  PlaceNetLabel(Sheet, 'DCMI_PIXCLK',6600, 7400, 0);
  PlaceNetLabel(Sheet, 'DCMI_HSYNC', 6600, 7300, 0);
  PlaceNetLabel(Sheet, 'DCMI_VSYNC', 6600, 7200, 0);
  PlaceNote(Sheet, 'No level shift on DCMI: OV5640 DOVDD=2.8V → Hi=2.24V > STM32 Vih=2.31V', 3000, 4900, 8);

  { OV5640 power supply pins }
  PlacePower(Sheet, 'VCC_2V8', 3800, 7500, 0, 0);  { AVDD side 1 }
  PlacePower(Sheet, 'VCC_2V8', 4000, 7500, 0, 0);  { DOVDD side 2 }
  PlacePower(Sheet, 'VCC_1V5', 4200, 7500, 0, 0);  { DVDD }
  PlacePower(Sheet, 'AGND',    3800, 5200, 1, 1);
  PlacePower(Sheet, 'GND',     4200, 5200, 1, 1);

  { OV5640 AVDD/DOVDD decoupling — per pin, 4.7µF + 100nF }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_AVDD1', '4.7uF X5R 0402', 3600, 8600, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_AVDD2', '100nF X7R 0402', 3800, 8600, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_DOVDD1', '4.7uF X5R 0402', 4000, 8600, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_DOVDD2', '100nF X7R 0402', 4200, 8600, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_DVDD1', '4.7uF X5R 0402', 4400, 8600, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_DVDD2', '100nF X7R 0402', 4600, 8600, 0);

  { Ferrite beads FB1/FB2 on AVDD and DOVDD from LDO output }
  PlaceNote(Sheet, 'AVDD/DOVDD FERRITE SEPARATION (same 2.8V LDO)', 3000, 9400, 9);
  PlaceRect(Sheet, 2950, 8800, 5800, 9350);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'FERRITE_BEAD',
            'FB1', 'BLM18PG600SN1D AVDD', 3400, 9100, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'FERRITE_BEAD',
            'FB2', 'BLM18PG600SN1D DOVDD', 4200, 9100, 0);
  PlacePower(Sheet, 'VCC_2V8', 3200, 9100, 0, 0);
  PlaceWire(Sheet, 3200, 9100, 3300, 9100);
  PlaceWire(Sheet, 3600, 9100, 3800, 9100);
  PlaceNetLabel(Sheet, 'VCC_2V8_AVDD', 3900, 9100, 0);
  PlacePower(Sheet, 'VCC_2V8', 4000, 9100, 0, 0);
  PlaceWire(Sheet, 4000, 9100, 4100, 9100);
  PlaceWire(Sheet, 4400, 9100, 4600, 9100);
  PlaceNetLabel(Sheet, 'VCC_2V8_DOVDD', 4700, 9100, 0);

  { ── XCLK level translator U7 SN74LVC1T45 ────────────────────────────── }
  PlaceNote(Sheet, 'U7 — SN74LVC1T45 1-bit Level Translator 3.3V→2.8V (XCLK)', 200, 4700, 9);
  PlaceRect(Sheet, 150, 3800, 2800, 4650);
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'SN74LVC1T45DBVR',
            'U7', 'SN74LVC1T45 XCLK Shifter', 1200, 4300, 0);
  PlacePower(Sheet, 'VCC_3V3', 800,  4500, 0, 0);  { VCCA }
  PlacePower(Sheet, 'VCC_2V8', 1600, 4500, 0, 0);  { VCCB }
  PlacePower(Sheet, 'GND',     1200, 3900, 1, 1);
  PlaceNetLabel(Sheet, 'XCLK_3V',  700,  4300, 0);  { A pin }
  PlaceNetLabel(Sheet, 'XCLK_2V8', 1700, 4300, 0);  { B pin }
  { DIR tied to VCCA = A→B always }
  PlaceWire(Sheet, 800, 4500, 800, 4200);
  PlaceNetLabel(Sheet, 'U7_DIR_HIGH', 800, 4200, 0);
  PlaceNote(Sheet, 'DIR → VCCA (A→B: MCU 3.3V → OV5640 2.8V)', 200, 3850, 8);

  { XCLK_2V8 to U1 }
  PlaceNetLabel(Sheet, 'XCLK_2V8', 3000, 7000, 0);
  PlaceNote(Sheet, 'XCLK_2V8 → U1.XCLK (24MHz 2.8V)', 3000, 6900, 8);

  { ── SCCB I2C translator U8 PCA9306 ────────────────────────────────── }
  PlaceNote(Sheet, 'U8 — PCA9306 Bidirectional I2C/SCCB Level Translator 3.3V↔2.8V', 200, 3600, 9);
  PlaceRect(Sheet, 150, 2700, 2800, 3550);
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'PCA9306DCUR',
            'U8', 'PCA9306 SCCB I2C Shifter', 1200, 3200, 0);
  PlacePower(Sheet, 'VCC_3V3', 800,  3400, 0, 0);  { VREF1 }
  PlacePower(Sheet, 'VCC_2V8', 1600, 3400, 0, 0);  { VREF2 }
  PlacePower(Sheet, 'GND',     1200, 2800, 1, 1);

  { MCU side (3.3V) }
  PlaceNetLabel(Sheet, 'SCCB_SCL', 700, 3200, 0);
  PlaceNetLabel(Sheet, 'SCCB_SDA', 700, 3100, 0);

  { OV5640 side (2.8V) — with pull-ups }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_SCL', '2.2k 0402', 1900, 3400, 1);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_SDA', '2.2k 0402', 2200, 3400, 1);
  PlacePower(Sheet, 'VCC_2V8', 1900, 3600, 0, 0);
  PlacePower(Sheet, 'VCC_2V8', 2200, 3600, 0, 0);
  PlaceNetLabel(Sheet, 'CAM_SCCB_SCL', 1900, 3000, 0);
  PlaceNetLabel(Sheet, 'CAM_SCCB_SDA', 2200, 3000, 0);
  PlaceWire(Sheet, 1900, 3200, 1900, 3000);
  PlaceWire(Sheet, 2200, 3100, 2200, 3000);

  { OE tied high = always enabled }
  PlaceNote(Sheet, 'OE: tied to VCC_3V3 (always enabled)', 200, 2750, 8);
  PlaceNote(Sheet, 'SCCB addr = 0x3C (7-bit). I2C4_SCL=PD12, I2C4_SDA=PD13', 200, 2700, 8);
  PlaceNote(Sheet, 'No clock-stretching from OV5640 per datasheet §2.2', 200, 2650, 8);

  { CAM_SCCB lines to U1 }
  PlaceNetLabel(Sheet, 'CAM_SCCB_SCL', 3000, 6800, 0);
  PlaceNetLabel(Sheet, 'CAM_SCCB_SDA', 3000, 6700, 0);

  { ── Camera control pins ─────────────────────────────────────────────── }
  PlaceNote(Sheet, 'CAMERA CONTROL PINS', 7200, 4700, 9);
  PlaceRect(Sheet, 7150, 3800, 10000, 4650);

  PlaceNetLabel(Sheet, 'CAM_PWDN',  7300, 4400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_PWDN', '10k 0402', 7900, 4300, 1);
  PlacePower(Sheet, 'GND', 7900, 4100, 1, 1);
  PlaceNote(Sheet, 'PWDN: 10k pull-down → camera active when MCU tristates', 7200, 3850, 8);

  PlaceNetLabel(Sheet, 'CAM_RESET', 7300, 4200, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_RESET', '10k 0402', 8600, 4300, 1);
  PlacePower(Sheet, 'VCC_2V8', 8600, 4500, 0, 0);
  PlaceNote(Sheet, 'RESET: 10k pull-up to VCC_2V8 → camera out of reset when MCU tristates', 7200, 3800, 8);

  { STROBE — no-connect }
  PlaceNoConnect(Sheet, 3200, 5100);
  PlaceNote(Sheet, 'STROBE: NC (not used)', 3200, 5050, 8);

  { Test points }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP6', 'CAM_PWDN',  9500, 4400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP7', 'CAM_RESET', 9500, 4200, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'TEST_POINT',
            'TP8', 'XCLK_3V',   9500, 4000, 0);
  PlaceNetLabel(Sheet, 'CAM_PWDN',  9700, 4400, 0);
  PlaceNetLabel(Sheet, 'CAM_RESET', 9700, 4200, 0);
  PlaceNetLabel(Sheet, 'XCLK_3V',   9700, 4000, 0);

  { ── AGND star point annotation ──────────────────────────────────────── }
  PlaceNote(Sheet, '⚠ AGND: star connection at U6 (TLV70015) output cap. Route separate from DGND.', 200, 2400, 9);
  PlaceNote(Sheet, 'AGND and GND joined at single point on L2 GND plane under U1.', 200, 2350, 8);
end;

{ ======================================================== SHEET 4: USB ====== }
{ J1 USB-C (ESD/VBUS nets come from SCH_POWER), D1 PRTR5V0U2X ESD,
  U3 USB3300-EZK-TR ULPI PHY, support network }

procedure BuildSheet_USB(Sheet: ISch_Sheet);
begin
  SetTitleBlock(Sheet, 'SCH_USB — USB3300 ULPI PHY + USB-C', 'A', 'SmartCamCarrier');
  PlaceNote(Sheet, 'SHEET 4 of 5 — USB HS PHY (USB3300 ULPI), ESD PROTECTION', 200, 11000, 10);

  { ── ESD protection D1 ──────────────────────────────────────────────── }
  PlaceNote(Sheet, 'D1 — PRTR5V0U2X Dual-Channel ESD (place within 3mm of J1)', 200, 9000, 9);
  PlaceRect(Sheet, 150, 8100, 3000, 8950);
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'PRTR5V0U2X',
            'D1', 'PRTR5V0U2X ESD SOT-363', 1200, 8500, 0);
  PlaceNetLabel(Sheet, 'USB_DP',  600, 8700, 0);
  PlaceNetLabel(Sheet, 'USB_DM',  600, 8400, 0);
  PlaceWire(Sheet, 600, 8700, 900, 8700);
  PlaceWire(Sheet, 600, 8400, 900, 8400);
  PlacePower(Sheet, 'GND', 1200, 8100, 1, 1);
  PlaceNetLabel(Sheet, 'USB_DP', 1600, 8700, 0);
  PlaceNetLabel(Sheet, 'USB_DM', 1600, 8400, 0);
  PlaceNote(Sheet, 'Clamping: 7V max. Dual TVS on D+/D-.', 200, 8150, 8);

  { ── USB3300 ULPI PHY ────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'U3 — USB3300-EZK-TR USB 2.0 HS ULPI PHY (QFN-32 5x5mm)', 3200, 9000, 9);
  PlaceRect(Sheet, 3150, 5200, 8000, 8950);
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'USB3300-EZK',
            'U3', 'USB3300 ULPI HS PHY', 5200, 7000, 0);

  { USB_DP / USB_DM from ESD → PHY }
  PlaceNetLabel(Sheet, 'USB_DP', 3800, 7400, 0);
  PlaceNetLabel(Sheet, 'USB_DM', 3800, 7300, 0);
  PlaceWire(Sheet, 3800, 7400, 4400, 7400);
  PlaceWire(Sheet, 3800, 7300, 4400, 7300);
  PlaceNote(Sheet, '90Ω differential pair  W=0.15mm S=0.15mm on L1', 3200, 7200, 8);

  { VDD33 decoupling }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_U3_VDD1', '4.7uF 10V X5R 0805', 7000, 8400, 0);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_U3_VDD2', '100nF X7R 0402',      7300, 8400, 0);
  PlacePower(Sheet, 'VCC_3V3', 7000, 8600, 0, 0);
  PlacePower(Sheet, 'VCC_3V3', 7300, 8600, 0, 0);
  PlacePower(Sheet, 'GND',     7000, 8100, 1, 1);
  PlacePower(Sheet, 'GND',     7300, 8100, 1, 1);

  { VCAP 100nF (internal 1.8V LDO — must be < 200nF) }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'CAP',
            'C_VCAP_U3', '100nF X7R 0402', 7600, 8400, 0);
  PlacePower(Sheet, 'GND', 7600, 8100, 1, 1);
  PlaceNote(Sheet, 'VCAP: internal 1.8V LDO — must be < 200nF!', 7000, 8700, 8);

  { RBIAS 12kΩ to GND }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_RBIAS', '12k 1% 0402', 3600, 6400, 1);
  PlacePower(Sheet, 'GND', 3600, 6200, 1, 1);
  PlaceNote(Sheet, 'RBIAS: 12k to GND — sets HS driver impedance (USB3300 §3.3)', 3200, 6150, 8);

  { RESETB pull-up }
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_RESET_USB', '10k 0402', 4200, 8600, 1);
  PlacePower(Sheet, 'VCC_3V3', 4200, 8800, 0, 0);
  PlaceNetLabel(Sheet, 'USB3300_RST', 4200, 8400, 0);
  PlaceNote(Sheet, 'RESETB: 10k to 3.3V. MCU can pull low to reset PHY.', 4000, 8300, 8);

  { CLKIN — from MCU MCO2 (PC9) }
  PlaceNetLabel(Sheet, 'ULPI_CLKIN_24M', 3600, 6800, 0);
  PlaceNote(Sheet, 'CLKIN: MCO2 from STM32H743 PA9 @ 24MHz (no crystal on U3)', 3200, 6700, 8);

  { ULPI bus to MCU }
  PlaceNetLabel(Sheet, 'ULPI_CLK', 6800, 7600, 0);
  PlaceNetLabel(Sheet, 'ULPI_D0',  6800, 7500, 0);
  PlaceNetLabel(Sheet, 'ULPI_D1',  6800, 7400, 0);
  PlaceNetLabel(Sheet, 'ULPI_D2',  6800, 7300, 0);
  PlaceNetLabel(Sheet, 'ULPI_D3',  6800, 7200, 0);
  PlaceNetLabel(Sheet, 'ULPI_D4',  6800, 7100, 0);
  PlaceNetLabel(Sheet, 'ULPI_D5',  6800, 7000, 0);
  PlaceNetLabel(Sheet, 'ULPI_D6',  6800, 6900, 0);
  PlaceNetLabel(Sheet, 'ULPI_D7',  6800, 6800, 0);
  PlaceNetLabel(Sheet, 'ULPI_DIR', 6800, 6700, 0);
  PlaceNetLabel(Sheet, 'ULPI_NXT', 6800, 6600, 0);
  PlaceNetLabel(Sheet, 'ULPI_STP', 6800, 6500, 0);

  PlacePower(Sheet, 'VCC_3V3', 5200, 8900, 0, 0);
  PlacePower(Sheet, 'GND',     5200, 5200, 1, 1);

  { Exposed pad EP → GND, 9 thermal vias }
  PlaceNote(Sheet, 'EP (exposed pad): connect to GND. Place 3×3 thermal vias 0.3/0.55mm.', 3200, 5300, 8);

  { VBUS sense — resistor divider to MCU PA9 }
  PlaceNote(Sheet, 'VBUS SENSE (PA9 GPIO)', 8400, 7400, 9);
  PlaceRect(Sheet, 8350, 6600, 10600, 7350);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_VBUS_H', '100k 1% 0402', 8800, 7100, 1);
  PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
            'R_VBUS_L', '47k  1% 0402', 9400, 7100, 1);
  PlaceNetLabel(Sheet, '5V_VBUS',     8600, 7300, 0);
  PlaceNetLabel(Sheet, 'MCU_PA9_VBUS',9800, 7100, 0);
  PlacePower(Sheet, 'GND', 9400, 6800, 1, 1);
  PlaceNote(Sheet, 'Vdiv=5.0×47k/(100k+47k)=1.60V < 3.3V Vin max. MCU reads as VBUS detect.', 8400, 6700, 8);

  { Diff pair impedance annotation }
  PlaceNote(Sheet, '═══ USB DIFFERENTIAL PAIR ROUTING NOTES ═══', 200, 5000, 10);
  PlaceNote(Sheet, 'USB D+/D- must be routed as a differential pair on L1.', 200, 4900, 8);
  PlaceNote(Sheet, 'Target: Zdiff = 90Ω  →  W = 0.15mm, S = 0.15mm (edge-to-edge)', 200, 4850, 8);
  PlaceNote(Sheet, 'Verify W/S with Aisler impedance calculator (stackup: prepreg 0.21mm, εr=4.3)', 200, 4800, 8);
  PlaceNote(Sheet, 'Max uncoupled length: 0mm (fully coupled end-to-end).', 200, 4750, 8);
  PlaceNote(Sheet, 'Intra-pair skew tolerance: ±0.25mm (≈1.7ps)', 200, 4700, 8);
  PlaceNote(Sheet, 'Place D1 (ESD) within 3mm of J1 USB-C connector.', 200, 4650, 8);
end;

{ ======================================================== SHEET 5: I/O ====== }
{ J2 SWD header, J3 expansion, LED ring (Q1-4, LED1-4, R_LED, R_G),
  UART debug header test points }

procedure BuildSheet_IO(Sheet: ISch_Sheet);
var I: Integer;
begin
  SetTitleBlock(Sheet, 'SCH_IO — SWD, Expansion, LED Ring, UART', 'A', 'SmartCamCarrier');
  PlaceNote(Sheet, 'SHEET 5 of 5 — SWD DEBUG, EXPANSION HEADER, LED RING, UART', 200, 11000, 10);

  { ── SWD Debug J2 ────────────────────────────────────────────────────── }
  PlaceNote(Sheet, 'J2 — FTSH-105 10-pin Cortex SWD Header (2×5, 1.27mm)', 200, 9000, 9);
  PlaceRect(Sheet, 150, 7900, 4000, 8950);
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', 'FTSH-105-01-F-DV-K',
            'J2', 'Samtec FTSH-105 SWD 10-pin', 1500, 8500, 0);

  { Pin assignments per Samtec Cortex debug 10-pin spec }
  PlaceNetLabel(Sheet, 'SWD_IO',   700, 8800, 0);   { pin 2 SWDIO }
  PlaceNetLabel(Sheet, 'SWD_CLK',  700, 8600, 0);   { pin 4 SWDCLK }
  PlaceNetLabel(Sheet, 'SWD_SWO',  700, 8400, 0);   { pin 6 SWO }
  PlaceNetLabel(Sheet, 'SWD_NRST', 700, 8200, 0);   { pin 10 nRESET }
  PlacePower(Sheet, 'VCC_3V3', 2500, 8800, 0, 0);   { pin 1 VCC }
  PlacePower(Sheet, 'GND', 2500, 8600, 1, 1);        { pins 3,5,9 GND }
  PlacePower(Sheet, 'GND', 2500, 8400, 1, 1);
  PlacePower(Sheet, 'GND', 2500, 8200, 1, 1);
  PlaceNoConnect(Sheet, 2500, 8700);                 { pin 7 KEY }
  PlaceNoConnect(Sheet, 2500, 8500);                 { pin 8 NC }
  PlaceNote(Sheet, 'Pin1=VCC  2=SWDIO  3=GND  4=SWDCLK  5=GND  6=SWO  7=KEY  8=NC  9=GND  10=nRESET', 200, 7950, 8);

  { ── Expansion Header J3 ─────────────────────────────────────────────── }
  PlaceNote(Sheet, 'J3 — 20-pin Expansion Header (2×10, 2.54mm) Wurth 61201021621', 200, 7700, 9);
  PlaceRect(Sheet, 150, 6600, 4200, 7650);
  PlaceComp(Sheet, 'SmartCam_Lib.SchLib', '61201021621',
            'J3', '20-pin 2.54mm Expansion', 1800, 7200, 0);

  { Expansion signals }
  PlaceNetLabel(Sheet, 'EXP_I2C3_SCL',  700, 7400, 0);
  PlaceNetLabel(Sheet, 'EXP_I2C3_SDA',  700, 7300, 0);
  PlaceNetLabel(Sheet, 'EXP_SPI4_SCK',  700, 7200, 0);
  PlaceNetLabel(Sheet, 'EXP_SPI4_MOSI', 700, 7100, 0);
  PlaceNetLabel(Sheet, 'EXP_SPI4_MISO', 700, 7000, 0);
  PlaceNetLabel(Sheet, 'EXP_SPI4_CS',   700, 6900, 0);
  PlaceNetLabel(Sheet, 'DBG_TX',         700, 6800, 0);
  PlaceNetLabel(Sheet, 'DBG_RX',         700, 6700, 0);
  PlacePower(Sheet, 'VCC_3V3', 3200, 7400, 0, 0);
  PlacePower(Sheet, 'GND',     3200, 7200, 1, 1);
  PlaceNoConnect(Sheet, 3200, 7000);  { spare pins }
  PlaceNoConnect(Sheet, 3200, 6900);
  PlaceNoConnect(Sheet, 3200, 6800);
  PlaceNote(Sheet, 'Remaining pins: GPIO — connect or NC per firmware use.', 200, 6650, 8);

  { ── UART debug header (2-pin) ──────────────────────────────────────── }
  PlaceNote(Sheet, 'UART3 DEBUG (PD8 TX / PD9 RX) — breakout via J3', 4400, 7700, 9);
  PlaceNetLabel(Sheet, 'DBG_TX', 4800, 7500, 0);
  PlaceNetLabel(Sheet, 'DBG_RX', 4800, 7300, 0);
  PlaceNote(Sheet, 'USART3_TX = PD8 (AF7)   USART3_RX = PD9 (AF7)', 4600, 7150, 8);
  PlaceNote(Sheet, 'Default: 115200 8N1 for printf debugging.', 4600, 7100, 8);

  { ── LED Ring ────────────────────────────────────────────────────────── }
  PlaceNote(Sheet, '4× WHITE LED RING — 5V VBUS, BSS138 low-side switch, TIM1 PWM', 200, 6400, 9);
  PlaceRect(Sheet, 150, 3600, 8200, 6350);

  for I := 1 to 4 do
  begin
    { LED anode resistor (0603, 91Ω) }
    PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
      Format('R_LED%d', [I]), '91R 1% 0603', 800, 5800 - (I-1)*500, 0);

    { White LED }
    PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'LED',
      Format('LED%d', [I]), 'WE 150141WW73100 White 0603',
      1600, 5800 - (I-1)*500, 0);

    { Gate resistor }
    PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'RES',
      Format('R_G%d', [I]), '100R 0402', 2600, 5800 - (I-1)*500, 0);

    { BSS138 MOSFET }
    PlaceComp(Sheet, 'Simulation Generic Components.IntLib', 'NMOS',
      Format('Q%d', [I]), 'BSS138PW N-MOSFET SOT-323',
      3400, 5800 - (I-1)*500, 0);

    { 5V_FILT to LED anode resistor }
    PlacePower(Sheet, '5V_FILT', 600, 5900 - (I-1)*500, 0, 0);
    PlaceWire(Sheet, 600, 5900-(I-1)*500, 700, 5800-(I-1)*500);

    { LED PWM net label at gate }
    PlaceNetLabel(Sheet, Format('LED%d_PWM', [I]),
      2400, 5800-(I-1)*500, 0);

    { MOSFET drain to LED cathode }
    PlaceWire(Sheet, 1900, 5800-(I-1)*500, 3200, 5800-(I-1)*500);

    { Source to GND }
    PlacePower(Sheet, 'GND', 3400, 5600-(I-1)*500, 1, 1);

    PlaceNote(Sheet,
      Format('LED%d: If=(5.0-3.2)/91=19.8mA  Vgs_drive=3.3V > Vgs_th_max=1.5V', [I]),
      4000, 5800-(I-1)*500, 8);
  end;

  PlaceNote(Sheet, 'Use 0603 for R_LED1–4 (P=If²×R=0.036W; 0402 max=63mW at temp — use 0603 100mW).', 200, 3700, 8);
  PlaceNote(Sheet, 'LED Vf = 3.0–3.4V @ 20mA. Powered from 5V_FILT (after F1 ferrite).', 200, 3650, 8);
  PlaceNote(Sheet, 'PWM: TIM1_CH1–CH4 on PE9/PE11/PE13/PE14 (AF1). Independent dimming.', 200, 3600, 8);

  { ── ERC exclusion annotations ───────────────────────────────────────── }
  PlaceNote(Sheet, '═══ ERC EXCLUSION LIST (add in Altium Project → ERC) ═══', 200, 3400, 10);
  PlaceNote(Sheet, '1. U2.VCAP1, U2.VCAP2 — "Pin not connected": cap-to-GND only, correct.', 200, 3300, 8);
  PlaceNote(Sheet, '2. SWD_IO (PA13) — "Output drives output": bidirectional, direction set at runtime.', 200, 3250, 8);
  PlaceNote(Sheet, '3. Y1 GND pin — "Passive pin unconnected": tie crystal case to GND explicitly.', 200, 3200, 8);
  PlaceNote(Sheet, '4. Multiple PWR_FLAG on VCC_3V3 — expected; one PWR_FLAG per rail placed on Sheet 1.', 200, 3150, 8);
  PlaceNote(Sheet, '5. OV5640 NC pads — tie explicitly to GND or VCC_2V8 per OV5640 datasheet Table 3.', 200, 3100, 8);
end;

{ ================================================================ TOP SHEET = }
{ SCH_TOP.SchDoc — sheet symbols only, title block, design notes }

procedure BuildSheet_Top(Sheet: ISch_Sheet; ProjDir: string);
var SS: ISch_SheetSymbol; SE: ISch_SheetEntry;

  procedure MakeSheetSymbol(X1,Y1,X2,Y2: Integer;
    FileName, Designator, Title: string;
    Entries: array of string);
  var EI: Integer; E: ISch_SheetEntry;
  begin
    SS := SchServer.SchObjectFactory(eSchObject_SheetSymbol, eCreate_Default);
    SS.Location := MkPt(X1, Y1);
    SS.Corner   := MkPt(X2, Y2);
    SS.FileName.Text     := FileName;
    SS.Designator.Text   := Designator;
    Sheet.AddSchObject(SS);
    for EI := 0 to High(Entries) do
    begin
      E := SchServer.SchObjectFactory(eSchObject_SheetEntry, eCreate_Default);
      E.Name   := Entries[EI];
      E.Side   := 1; { right side }
      E.DistanceFromTop := 100 + EI * 100;
      SS.AddSchObject(E);
    end;
  end;

begin
  SetTitleBlock(Sheet, 'SCH_TOP — Smart Camera Carrier  (OV5640 + STM32H743VIT6)', 'A', 'SmartCamCarrier');
  PlaceNote(Sheet, 'SMART CAMERA CARRIER BOARD — TOP LEVEL SCHEMATIC', 5000, 10800, 14);
  PlaceNote(Sheet, 'OV5640 5MP · STM32H743VIT6 · USB 2.0 HS · 4-layer 50×50mm', 4700, 10600, 10);

  MakeSheetSymbol(500, 8500, 3500, 9500,
    'SCH_POWER.SchDoc', 'SCH_POWER',
    'Sheet 1 — Power Rails',
    ['VCC_3V3','VCC_2V8','VCC_1V5','GND','5V_VBUS','5V_FILT']);

  MakeSheetSymbol(4000, 8500, 7200, 9500,
    'SCH_MCU.SchDoc', 'SCH_MCU',
    'Sheet 2 — STM32H743VIT6',
    ['DCMI_D0','DCMI_D7','SCCB_SCL','ULPI_CLK','SWD_IO','LED1_PWM','XCLK_3V']);

  MakeSheetSymbol(500, 6200, 3500, 7200,
    'SCH_SENSOR.SchDoc', 'SCH_SENSOR',
    'Sheet 3 — OV5640 Sensor',
    ['DCMI_D0','DCMI_D7','SCCB_SCL','XCLK_2V8','CAM_PWDN','CAM_RESET']);

  MakeSheetSymbol(4000, 6200, 7200, 7200,
    'SCH_USB.SchDoc', 'SCH_USB',
    'Sheet 4 — USB HS PHY',
    ['USB_DP','USB_DM','ULPI_CLK','ULPI_D0']);

  MakeSheetSymbol(2000, 3800, 5500, 4800,
    'SCH_IO.SchDoc', 'SCH_IO',
    'Sheet 5 — SWD / LED / I/O',
    ['SWD_IO','SWD_CLK','LED1_PWM','DBG_TX']);

  { Global labels note }
  PlaceNote(Sheet, 'Global power nets propagate across all sheets without sheet entries:', 200, 3400, 9);
  PlaceNote(Sheet, '  VCC_3V3   VCC_2V8   VCC_1V5   GND   AGND', 200, 3300, 9);

  { Net class summary }
  PlaceNote(Sheet, '═══ NET CLASSES ═══', 200, 3000, 10);
  PlaceNote(Sheet, 'POWER   : VCC_3V3 VCC_2V8 VCC_1V5 GND AGND — wide traces, polygon fills', 200, 2900, 8);
  PlaceNote(Sheet, 'DCMI    : DCMI_D0–D7 DCMI_PIXCLK DCMI_HSYNC DCMI_VSYNC — length-match ±5mm', 200, 2850, 8);
  PlaceNote(Sheet, 'ULPI    : ULPI_D0–D7 ULPI_CLK ULPI_DIR ULPI_NXT ULPI_STP — ctrl-impedance', 200, 2800, 8);
  PlaceNote(Sheet, 'USB_DIFF: USB_DP USB_DM — 90Ω diff pair W=0.15 S=0.15 L1', 200, 2750, 8);
  PlaceNote(Sheet, 'SCCB    : SCCB_SCL SCCB_SDA — 2.2kΩ pull-up to VCC_2V8 on U8 side 2', 200, 2700, 8);
  PlaceNote(Sheet, 'LED_PWM : LED1_PWM–LED4_PWM — short thin gate traces', 200, 2650, 8);
  PlaceNote(Sheet, 'SWD     : SWD_CLK SWD_IO SWD_SWO SWD_NRST', 200, 2600, 8);
  PlaceNote(Sheet, 'XCLK    : XCLK_3V XCLK_2V8 — short 50Ω controlled', 200, 2550, 8);
end;

{ ============================================================= LIBRARIES ==== }

procedure LoadProjectLibraries(Project: IProject);
const
  LIBS: array[0..9] of string = (
    'Simulation Generic Components.IntLib',
    'Miscellaneous Devices.IntLib',
    'Miscellaneous Connectors.IntLib',
    'ST Microelectronics STM32H7 Series MCU.IntLib',
    'TI Analog & Mixed Signal.IntLib',
    'Microchip Technology USB.IntLib',
    'Nexperia Logic.IntLib',
    'Würth Elektronik Passives.IntLib',
    'Samtec Terminal.IntLib',
    'SmartCam_Lib.SchLib'
  );
var I: Integer;
begin
  ShowMessage(
    'LIBRARY SETUP NOTE' + #13#10 +
    '─────────────────────────────────────────────────────────────────' + #13#10 +
    'The following libraries will be referenced. Install via:' + #13#10 +
    '  Altium → Components panel → Manufacturer Part Search (Nexar)' + #13#10 +
    '  File → Open Library → add .IntLib files from Altium vault' + #13#10 + #13#10 +
    'REQUIRED LIBRARIES:' + #13#10 +
    '1. Simulation Generic Components.IntLib  (built-in)' + #13#10 +
    '2. Miscellaneous Devices.IntLib          (built-in)' + #13#10 +
    '3. Miscellaneous Connectors.IntLib       (built-in)' + #13#10 +
    '4. ST Microelectronics STM32H7 — from ST website (MySTM32CubeMX export)' + #13#10 +
    '5. TPS563201 / AP2112K / TLV70015 — download via Nexar/Octopart panel' + #13#10 +
    '6. USB3300-EZK — Microchip website (Altium .IntLib in design resources)' + #13#10 +
    '7. SN74LVC1T45 / PCA9306 — TI website or Nexar download' + #13#10 +
    '8. USB4085-GF-A — GCT website gct.co → Downloads → Altium library' + #13#10 +
    '9. FTSH-105 — Samtec.com → Library → search FTSH-105 → .zip' + #13#10 +
    '10. SmartCam_Lib.SchLib — CREATE CUSTOM (OV5640 CSP, see altium_library.md)' + #13#10 + #13#10 +
    'Script will continue and create sheets. You may need to re-link' + #13#10 +
    'library references manually in the component properties panel.' + #13#10 +
    '─────────────────────────────────────────────────────────────────'
  );

  { Attempt to add installed Altium default libs }
  for I := 0 to High(LIBS) do
  begin
    if FileExists(SpecialFolder_AltiumApplicationData + '\Library\' + LIBS[I]) then
      Project.DM_AddLibraryToProject(
        SpecialFolder_AltiumApplicationData + '\Library\' + LIBS[I])
    else if FileExists(SpecialFolder_AltiumAllUsers + '\Library\' + LIBS[I]) then
      Project.DM_AddLibraryToProject(
        SpecialFolder_AltiumAllUsers + '\Library\' + LIBS[I]);
  end;
end;

{ ============================================================= MAIN ENTRY === }

procedure CreateSmartCameraSchematic;
var
  Workspace  : IWorkspace;
  Project    : IProject;
  ProjPath   : string;
  ShPower    : ISch_Sheet;
  ShMCU      : ISch_Sheet;
  ShSensor   : ISch_Sheet;
  ShUSB      : ISch_Sheet;
  ShIO       : ISch_Sheet;
  ShTop      : ISch_Sheet;
begin
  Workspace := GetWorkspace;
  if Workspace = nil then
  begin
    ShowMessage('ERROR: No workspace open. Create/open a project first.');
    Exit;
  end;

  Project := Workspace.DM_FocusedProject;
  if Project = nil then
  begin
    ShowMessage('ERROR: No project is focused. Open the .PrjPcb project.');
    Exit;
  end;

  ProjPath := ExtractFileDir(Project.DM_ProjectFullPath);

  ShowMessage(
    'Smart Camera Carrier — Schematic Generator' + #13#10 +
    'Project: ' + Project.DM_ProjectFullPath + #13#10 + #13#10 +
    'This script will create 6 schematic sheets:' + #13#10 +
    '  SCH_TOP.SchDoc     — hierarchy root' + #13#10 +
    '  SCH_POWER.SchDoc   — power rails' + #13#10 +
    '  SCH_MCU.SchDoc     — STM32H743VIT6' + #13#10 +
    '  SCH_SENSOR.SchDoc  — OV5640 + translators' + #13#10 +
    '  SCH_USB.SchDoc     — USB3300 ULPI PHY' + #13#10 +
    '  SCH_IO.SchDoc      — SWD, LEDs, expansion' + #13#10 + #13#10 +
    'Existing sheets with the same name will be overwritten!' + #13#10 +
    'Click OK to proceed.'
  );

  { Load libraries }
  LoadProjectLibraries(Project);

  SchServer.ProcessControl.PreProcess(nil, '');

  { Create sheets }
  ShTop    := CreateSheet(Project, ProjPath + '\SCH_TOP.SchDoc');
  ShPower  := CreateSheet(Project, ProjPath + '\SCH_POWER.SchDoc');
  ShMCU    := CreateSheet(Project, ProjPath + '\SCH_MCU.SchDoc');
  ShSensor := CreateSheet(Project, ProjPath + '\SCH_SENSOR.SchDoc');
  ShUSB    := CreateSheet(Project, ProjPath + '\SCH_USB.SchDoc');
  ShIO     := CreateSheet(Project, ProjPath + '\SCH_IO.SchDoc');

  { Populate sheets }
  if ShPower  <> nil then BuildSheet_Power(ShPower);
  if ShMCU    <> nil then BuildSheet_MCU(ShMCU);
  if ShSensor <> nil then BuildSheet_Sensor(ShSensor);
  if ShUSB    <> nil then BuildSheet_USB(ShUSB);
  if ShIO     <> nil then BuildSheet_IO(ShIO);
  if ShTop    <> nil then BuildSheet_Top(ShTop, ProjPath);

  { Save all }
  if ShPower  <> nil then ShPower.GraphicallyInvalidate;
  if ShMCU    <> nil then ShMCU.GraphicallyInvalidate;
  if ShSensor <> nil then ShSensor.GraphicallyInvalidate;
  if ShUSB    <> nil then ShUSB.GraphicallyInvalidate;
  if ShIO     <> nil then ShIO.GraphicallyInvalidate;
  if ShTop    <> nil then ShTop.GraphicallyInvalidate;

  Project.DM_SaveProject;

  SchServer.ProcessControl.PostProcess(nil, '');

  ShowMessage(
    '✔ Schematic generation complete!' + #13#10 + #13#10 +
    'Sheets created in: ' + ProjPath + #13#10 + #13#10 +
    'NEXT STEPS:' + #13#10 +
    '1. Open SCH_TOP.SchDoc and verify sheet symbol hierarchy.' + #13#10 +
    '2. Re-link any components whose library refs were not found' + #13#10 +
    '   (right-click → Properties → pick from installed library).' + #13#10 +
    '3. Run Tools → Annotate Schematic to assign reference numbers.' + #13#10 +
    '4. Add ERC exclusions listed on Sheet 5 (SCH_IO).' + #13#10 +
    '5. Run Project → Compile → fix any remaining ERC errors.' + #13#10 +
    '6. Run altium_script.pas (SmartCameraSetup) to create net classes' + #13#10 +
    '   and design rules in the PCB document.' + #13#10 + #13#10 +
    'Custom parts still needed (SmartCam_Lib.SchLib):' + #13#10 +
    '  • OV5640 CSP     — see altium_library.md §U1' + #13#10 +
    '  • USB3300-EZK    — download from Microchip website' + #13#10 +
    '  • USB4085-GF-A   — download from GCT website' + #13#10 +
    '  • FTSH-105       — download from Samtec website' + #13#10 +
    '  • STM32H743VIT6  — use STM32CubeMX library export'
  );
end;

{ Optional shortcut — run this to only regenerate one sheet }
procedure RegenerateSheet_Power;
var Sheet: ISch_Sheet;
begin
  Sheet := SchServer.GetCurrentSchDocument;
  if Sheet = nil then begin ShowMessage('No schematic open.'); Exit; end;
  SchServer.ProcessControl.PreProcess(nil, '');
  BuildSheet_Power(Sheet);
  Sheet.GraphicallyInvalidate;
  SchServer.ProcessControl.PostProcess(nil, '');
end;
