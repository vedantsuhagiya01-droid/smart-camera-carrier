{ =============================================================================
  schematic_design.pas  —  Smart Camera Carrier Board  (OV5640 + STM32H743VIT6)
  Altium Designer DelphiScript  AD26 / DelphiScript API v6

  ENTRY POINT :  DesignSchematic
  SINGLE SHEET:  Build_Power / Build_MCU / Build_Sensor / Build_USB / Build_IO

  COORDINATE SYSTEM : mils  (100-mil grid).  Origin = bottom-left of A3 sheet.
  A3 working area   : 16200 wide × 11400 tall (in mils)

  HOW TO USE:
    1. Open Altium Designer 26.
    2. Create a new PCB Project  (File → New → Project → PCB Project).
    3. Save the project to a folder.
    4. DXP → Run Script → browse to this file → run  DesignSchematic.
    5. Accept every dialog that appears.
    6. When complete, open SCH_TOP.SchDoc — the full hierarchy is ready.
  ============================================================================= }

Uses SysUtils, Classes;

{ ═══════════════════════════════════════════════════════ GLOBAL PRIMITIVES ══ }

var  gSheet : ISch_Sheet;   { active sheet — set before each Build_* call }

{ ─── Point helper ─────────────────────────────────────────────────────────── }
function Pt(X, Y : Integer) : TPoint;
begin  Result.X := X;  Result.Y := Y;  end;

{ ─── Wire (auto-handles H and V segments; do NOT route diagonals) ─────────── }
procedure W(X1,Y1,X2,Y2 : Integer);
var Obj : ISch_Wire;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_Wire, eCreate_Default);
  Obj.SetState_StartPoint(Pt(X1,Y1));
  Obj.SetState_EndPoint(Pt(X2,Y2));
  gSheet.AddSchObject(Obj);
  SchServer.RobotManager.SendMessage(Obj.I_ObjectAddress,
    c_BroadCast, SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
end;

{ ─── Junction dot (use wherever 3+ wires meet at a point) ─────────────────── }
procedure J(X, Y : Integer);
var Obj : ISch_Junction;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_Junction, eCreate_Default);
  Obj.Location := Pt(X, Y);
  gSheet.AddSchObject(Obj);
end;

{ ─── Net label  (Rot 0=right, 1=up, 2=left, 3=down) ─────────────────────── }
procedure NL(Name : string; X, Y, Rot : Integer);
var Obj : ISch_NetLabel;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_NetLabel, eCreate_Default);
  Obj.Location    := Pt(X, Y);
  Obj.Text        := Name;
  Obj.Orientation := Rot;
  gSheet.AddSchObject(Obj);
  SchServer.RobotManager.SendMessage(Obj.I_ObjectAddress,
    c_BroadCast, SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
end;

{ ─── Power port
    Style: eNetPort_Bar=VCC style  eNetPort_Wave=GND  eNetPort_Arrow=right-arrow
    Rot  : 0=up(VCC) 1=down(GND)  2=right  3=left                               }
procedure PP(Name : string; X, Y : Integer; Style : TPowerStyle; Rot : Integer);
var Obj : ISch_PowerPort;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_PowerPort, eCreate_Default);
  Obj.Location    := Pt(X, Y);
  Obj.Text        := Name;
  Obj.Style       := Style;
  Obj.Orientation := Rot;
  gSheet.AddSchObject(Obj);
  SchServer.RobotManager.SendMessage(Obj.I_ObjectAddress,
    c_BroadCast, SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
end;

{ Convenience wrappers for the two most common power ports }
procedure VCC(Name:string; X,Y:Integer);  begin PP(Name,X,Y,eNetPort_Bar,  0); end;
procedure GND(X,Y:Integer);               begin PP('GND', X,Y,eNetPort_Wave,1); end;
procedure AGND_P(X,Y:Integer);            begin PP('AGND',X,Y,eNetPort_Wave,1); end;

{ ─── No-connect marker ────────────────────────────────────────────────────── }
procedure NC(X, Y : Integer);
var Obj : ISch_NoConnect;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_NoConnect, eCreate_Default);
  Obj.Location := Pt(X, Y);
  gSheet.AddSchObject(Obj);
end;

{ ─── Text annotation ─────────────────────────────────────────────────────── }
procedure TX(Txt : string; X, Y : Integer; Bold : Boolean);
var Obj : ISch_Label;
begin
  Obj           := SchServer.SchObjectFactory(eSchObject_Label, eCreate_Default);
  Obj.Location  := Pt(X, Y);
  Obj.Text      := Txt;
  Obj.IsBold    := Bold;
  gSheet.AddSchObject(Obj);
end;

{ ─── Thin annotation line / box ──────────────────────────────────────────── }
procedure BoxLine(X1,Y1,X2,Y2 : Integer);
var Obj : ISch_Line;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_Line, eCreate_Default);
  Obj.Location := Pt(X1,Y1);
  Obj.Corner   := Pt(X2,Y2);
  Obj.LineWidth:= eSmall;
  Obj.Color    := $008080FF;
  gSheet.AddSchObject(Obj);
end;

{ ─── Filled rectangle (zone marker) ─────────────────────────────────────── }
procedure ZoneBox(X1,Y1,X2,Y2 : Integer; Title:string);
var R : ISch_Rectangle;
begin
  R := SchServer.SchObjectFactory(eSchObject_Rectangle, eCreate_Default);
  R.Location  := Pt(X1, Y1);
  R.Corner    := Pt(X2, Y2);
  R.AreaColor := $00FFFFF0;
  R.LineWidth := eSmall;
  gSheet.AddSchObject(R);
  TX(Title, X1+30, Y2-100, True);
end;

{ ─── Place a component from a library ────────────────────────────────────── }
{  LibFile  : library filename  e.g. 'Miscellaneous Devices.IntLib'
   LibRef   : component name   e.g. 'Res2'
   Desig    : reference designator
   Comment  : value / comment string
   X, Y     : placement point in mils
   Rot      : 0,90,180,270
   Mirror   : False normally                                                    }
function Comp(LibFile, LibRef, Desig, Comment : string;
              X, Y, Rot : Integer; Mirror : Boolean) : ISch_Component;
var C : ISch_Component;
begin
  C := SchServer.SchObjectFactory(eSchObject_Component, eCreate_Default);
  C.LibReference      := LibRef;
  C.SourceLibraryName := LibFile;
  C.Designator.Text   := Desig;
  C.Designator.IsHidden := False;
  C.Comment.Text      := Comment;
  C.Comment.IsHidden  := False;
  C.Location          := Pt(X, Y);
  C.Orientation       := Rot;
  C.IsMirrored        := Mirror;
  gSheet.AddSchObject(C);
  SchServer.RobotManager.SendMessage(C.I_ObjectAddress,
    c_BroadCast, SCHM_PrimitiveRegistration, C.I_ObjectAddress);
  Result := C;
end;

{ Shorthand — most components are not mirrored }
function IC(LibFile, LibRef, Desig, Comment:string; X,Y,Rot:Integer):ISch_Component;
begin  Result := Comp(LibFile, LibRef, Desig, Comment, X, Y, Rot, False);  end;

{ ─── Sheet port (for cross-sheet connections) ────────────────────────────── }
procedure SchPort(Name:string; X,Y,Side,Style:Integer);
var Obj : ISch_Port;
begin
  Obj := SchServer.SchObjectFactory(eSchObject_Port, eCreate_Default);
  Obj.Location  := Pt(X, Y);
  Obj.Name      := Name;
  Obj.IOType    := Side;    { eInput=0  eOutput=1  eBidirectional=2 }
  Obj.Style     := Style;   { eLeft=0 eRight=1 … }
  gSheet.AddSchObject(Obj);
  SchServer.RobotManager.SendMessage(Obj.I_ObjectAddress,
    c_BroadCast, SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
end;

{ ─── Set sheet title block ──────────────────────────────────────────────── }
procedure SetTitle(Sheet : ISch_Sheet; Title, SheetNum, Rev : string);
begin
  Sheet.SchParameters.SetState_SchParameter('Title',       Title);
  Sheet.SchParameters.SetState_SchParameter('SheetNumber', SheetNum);
  Sheet.SchParameters.SetState_SchParameter('SheetTotal',  '6');
  Sheet.SchParameters.SetState_SchParameter('Revision',    Rev);
  Sheet.SchParameters.SetState_SchParameter('Author',      'Smart Camera Carrier');
  Sheet.SchParameters.SetState_SchParameter('Company',     'OV5640 + STM32H743VIT6');
  Sheet.SchParameters.SetState_SchParameter('Date',        DateToStr(Now));
  Sheet.SchParameters.SetState_SchParameter('DocumentNumber','SCH-2024');
end;

{ ─── Open or create a .SchDoc and set it as gSheet ─────────────────────── }
function OpenSheet(Project : IProject; Path : string) : ISch_Sheet;
begin
  if not FileExists(Path) then
    Project.DM_AddNewDocument('SCH', Path);
  Project.DM_SaveProject;
  Result  := SchServer.LoadSchDocumentByPath(Path);
  gSheet  := Result;
end;

{ ════════════════════════════════════════════ SHEET 0 — SCH_TOP (hierarchy) ═ }

procedure Build_Top(Project : IProject; ProjDir : string);
var
  S    : ISch_Sheet;
  Sym  : ISch_SheetSymbol;
  Ent  : ISch_SheetEntry;

  procedure SheetSym(X1,Y1,X2,Y2: Integer; FileName, Desig, ShTitle: string;
                     Nets: array of string);
  var I : Integer;
  begin
    Sym := SchServer.SchObjectFactory(eSchObject_SheetSymbol, eCreate_Default);
    Sym.Location    := Pt(X1, Y1);
    Sym.Corner      := Pt(X2, Y2);
    Sym.FileName.Text     := FileName;
    Sym.Designator.Text   := Desig;
    Sym.Designator.IsHidden := False;
    gSheet.AddSchObject(Sym);
    TX(ShTitle, X1+100, Y2-150, True);
    for I := 0 to High(Nets) do
    begin
      Ent := SchServer.SchObjectFactory(eSchObject_SheetEntry, eCreate_Default);
      Ent.Name             := Nets[I];
      Ent.Side             := eRight;
      Ent.DistanceFromTop  := 200 + I*200;
      Ent.IOType           := eBidirectional;
      Sym.AddSchObject(Ent);
    end;
  end;

begin
  S := OpenSheet(Project, ProjDir + '\SCH_TOP.SchDoc');
  SetTitle(S, 'Smart Camera Carrier — Top Level Hierarchy', '1', 'A');

  { ── Title block header ─────────────────────────────────────────────── }
  TX('SMART CAMERA CARRIER BOARD', 4000, 10800, True);
  TX('OV5640 5MP  ·  STM32H743VIT6 480MHz  ·  USB 2.0 HS  ·  50×50mm 4-layer', 3400, 10550, False);
  TX('Rev A  —  ' + DateToStr(Now), 7000, 10300, False);

  { ── Sheet symbols (2 rows of 3) ─────────────────────────────────────── }
  { Row 1 }
  SheetSym(300,7200,3300,8800, 'SCH_POWER.SchDoc',  'U_PWR',
    'Sheet 1: Power Rails',
    ['VCC_3V3','VCC_2V8','VCC_1V5','5V_VBUS','5V_FILT']);

  SheetSym(3700,7200,6700,8800, 'SCH_MCU.SchDoc', 'U_MCU',
    'Sheet 2: STM32H743VIT6',
    ['DCMI_D0','DCMI_D7','DCMI_PIXCLK','SCCB_SCL','ULPI_CLK',
     'SWD_IO','LED1_PWM','XCLK_3V','DBG_TX']);

  SheetSym(7100,7200,10100,8800, 'SCH_SENSOR.SchDoc', 'U_SNS',
    'Sheet 3: OV5640 Sensor',
    ['DCMI_D0','DCMI_D7','DCMI_PIXCLK','SCCB_SCL','XCLK_2V8',
     'CAM_PWDN','CAM_RESET']);

  { Row 2 }
  SheetSym(300,4800,3300,6400, 'SCH_USB.SchDoc',  'U_USB',
    'Sheet 4: USB3300 ULPI PHY',
    ['USB_DP','USB_DM','ULPI_CLK','ULPI_D0','ULPI_D7']);

  SheetSym(3700,4800,6700,6400, 'SCH_IO.SchDoc',   'U_IO',
    'Sheet 5: SWD / LEDs / IO',
    ['SWD_IO','SWD_CLK','LED1_PWM','LED4_PWM','DBG_TX','DBG_RX']);

  { ── Global power propagation note ──────────────────────────────────── }
  ZoneBox(300, 3600, 10200, 4600, 'GLOBAL POWER NETS (propagate without sheet entries)');
  TX('VCC_3V3', 600,  4200, False);   VCC('VCC_3V3',  900,  4300);
  TX('VCC_2V8', 1600, 4200, False);   VCC('VCC_2V8', 1900,  4300);
  TX('VCC_1V5', 2600, 4200, False);   VCC('VCC_1V5', 2900,  4300);
  TX('GND',     3600, 4200, False);   GND(3800, 4050);
  TX('AGND',    4400, 4200, False);   AGND_P(4600, 4050);

  { ── Net class summary ───────────────────────────────────────────────── }
  ZoneBox(300, 1800, 10200, 3400, 'NET CLASSES');
  TX('POWER   : VCC_3V3, VCC_2V8, VCC_1V5, GND, AGND — polygon pours, wide traces', 400, 3200, False);
  TX('DCMI    : DCMI_D0–D7, PIXCLK, HSYNC, VSYNC — L1, length-match ±5 mm',         400, 3000, False);
  TX('ULPI    : ULPI_D0–D7, CLK, DIR, NXT, STP — L1, ctrl-impedance, ±5 mm',        400, 2800, False);
  TX('USB_DIFF: USB_DP, USB_DM — L1, 90 Ω diff pair, W=0.15 S=0.15 mm',             400, 2600, False);
  TX('SCCB    : SCCB_SCL, SCCB_SDA — 2.2 kΩ pull-ups to VCC_2V8 (U8 side-2)',      400, 2400, False);
  TX('LED_PWM : LED1_PWM–LED4_PWM — short gate traces 0.15 mm',                      400, 2200, False);
  TX('SWD     : SWD_IO, SWD_CLK, SWD_SWO, SWD_NRST',                                400, 2000, False);
  TX('XCLK    : XCLK_3V (3.3 V MCO1), XCLK_2V8 (2.8 V to sensor) — 50 Ω short',   400, 1800, False);

  S.GraphicallyInvalidate;
end;

{ ═══════════════════════════════════════════════════ SHEET 1 — SCH_POWER ════ }
{ J1 USB-C, D2 VBUS TVS, F1 ferrite, R_CC1/CC2
  U4 TPS563201 3.3V buck  (L1, Cin, Cout, Cbst, R_top/bot)
  U5 AP2112K-2.8  2.8V LDO
  U6 TLV70015     1.5V LDO
  Test points TP1–TP5, PWR_FLAGs                                               }

procedure Build_Power(Project : IProject; ProjDir : string);
var S : ISch_Sheet;
begin
  S := OpenSheet(Project, ProjDir + '\SCH_POWER.SchDoc');
  SetTitle(S, 'Power Rails — 5V→3.3V→2.8V→1.5V', '2', 'A');

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE A — USB-C input, VBUS filter                                        }
  ZoneBox(200,9200,5800,10800, 'A — USB-C INPUT  /  VBUS FILTER  /  CC PULL-DOWNS');

  { J1 GCT USB4085-GF-A — 14-pin SMD USB-C }
  IC('SmartCam_Lib.SchLib','USB4085-GF-A','J1','GCT USB4085-GF-A',700,10200,0);
  TX('J1  GCT USB4085-GF-A  USB-C 2.0', 200, 10650, True);

  { D2 TVS SMAJ5.0A on VBUS }
  IC('Simulation Generic Components.IntLib','Diode Zener','D2','SMAJ5.0A TVS',2100,10200,0);

  { F1 ferrite BLM18PG600 (600Ω@100MHz, 2A) }
  IC('Simulation Generic Components.IntLib','Ferrite Bead','F1','BLM18PG600SN1D',3000,10200,0);

  { C_VBUS_BULK 100µF/10V Tant }
  IC('Miscellaneous Devices.IntLib','Cap Pol2','C_VBUS_BULK','100uF 10V TANT',1700,9600,0);
  { C_VBUS_HF 100nF }
  IC('Miscellaneous Devices.IntLib','Cap','C_VBUS_HF','100nF 10V X7R',2000,9600,0);

  { R_CC1 5.1k — UFP pull-down }
  IC('Miscellaneous Devices.IntLib','Res2','R_CC1','5.1k 1% 0402',1000,9400,90);
  IC('Miscellaneous Devices.IntLib','Res2','R_CC2','5.1k 1% 0402',1300,9400,90);

  { Wires }
  W(1000,10200,1800,10200);          { J1 VBUS → D2 anode }
  W(2300,10200,2800,10200);          { D2 cath → F1 pin1  }
  J(2300,10200);
  W(2300,10200,2300,9700);           { tap to C_VBUS_BULK  }
  W(2300,9700,1700,9700);
  W(2300,9700,2000,9700); J(2300,9700);
  W(1700,9500,1700,9300); GND(1700,9300);
  W(2000,9500,2000,9300); GND(2000,9300);
  W(3300,10200,5800,10200);
  NL('5V_FILT',3400,10200,0);
  NL('5V_VBUS',1100,10300,0);
  { CC1 / CC2 to GND }
  NL('CC1',800,9800,0);  W(900,9800,1000,9700); W(1000,9400,1000,9200); GND(1000,9200);
  NL('CC2',1100,9700,0); W(1200,9700,1300,9600); W(1300,9400,1300,9200); GND(1300,9200);
  { D+/D− net labels on J1 }
  NL('USB_DP',200,10450,0);  W(600,10450,700,10450);
  NL('USB_DM',200,10350,0);  W(600,10350,700,10350);
  TX('⚠ Place D1 ESD (PRTR5V0U2X) within 3mm of J1 on USB sheet', 200,9250,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE B — TPS563201 3.3V / 3A Buck Converter                              }
  ZoneBox(200,7000,9000,9000, 'B — U4 TPS563201  3.3V / 3A SYNCHRONOUS BUCK');

  IC('SmartCam_Lib.SchLib','TPS563201DDCR','U4','TPS563201 SOT-23-6',3800,8400,0);
  TX('Vout = 0.765 × (1 + R_TOP/R_BOT) = 0.765 × (1+332k/100k) = 3.305 V', 4500,8700,False);

  { L1 buck inductor SRR4028-4R7Y }
  IC('Miscellaneous Devices.IntLib','Inductor Iron','L1','SRR4028 4.7uH 3A',5600,8400,0);

  { Input caps }
  IC('Miscellaneous Devices.IntLib','Cap','C_IN',  '10uF 10V X5R 0805',3000,7600,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_IN_HF','100nF 10V X7R 0402',3300,7600,0);

  { Bootstrap cap }
  IC('Miscellaneous Devices.IntLib','Cap','C_BST','100nF 10V X7R 0402',4600,8800,0);

  { Output caps }
  IC('Miscellaneous Devices.IntLib','Cap','C_OUT1',  '22uF 6.3V X5R 0805',6400,7600,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_OUT2',  '22uF 6.3V X5R 0805',6800,7600,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_OUT_HF','100nF 10V X7R 0402', 7200,7600,0);

  { FB voltage divider }
  IC('Miscellaneous Devices.IntLib','Res2','R_TOP','332k 1% 0402',7800,8200,90);
  IC('Miscellaneous Devices.IntLib','Res2','R_BOT','100k 1% 0402',7800,7600,90);

  { Buck wiring }
  NL('5V_VBUS',2700,8500,0);   W(2800,8500,3500,8500);     { VIN to U4 }
  W(3000,8500,3000,7700);       { branch to C_IN }
  W(3000,7700,3000,7700); J(3000,7700);
  W(3000,7700,3300,7700);
  W(3000,7400,3000,7200); GND(3000,7200);
  W(3300,7400,3300,7200); GND(3300,7200);
  { SW node  U4.SW(pin3) → L1 }
  W(4300,8400,5400,8400);
  TX('← SW NODE: keep loop < 5mm, no signal traces alongside', 4300,8250,False);
  { L1 → Vout node }
  W(5900,8400,6200,8400);
  W(6200,8400,6200,7800);        { drop to C_OUT1 }
  W(6200,7800,6400,7800); J(6200,7800);
  W(6200,7800,6800,7800); J(6800,7800);
  W(6200,7800,7200,7800);        { branch to C_OUT_HF }
  { R_TOP/BOT feedback to FB pin }
  W(7800,8000,7800,7800); J(7800,7800);
  W(7800,7800,7200,7800);
  W(7800,7800,7800,7600);
  W(7800,7400,7800,7200); GND(7800,7200);
  W(6400,7400,6400,7200); GND(6400,7200);
  W(6800,7400,6800,7200); GND(6800,7200);
  W(7200,7400,7200,7200); GND(7200,7200);
  { Bootstrap: BST pin to cap }
  W(4000,8600,4600,8600);
  W(4600,8600,4600,8900);
  W(4600,9100,4600,9200); GND(4600,9200);
  { Output: Vout label }
  VCC('VCC_3V3',8300,8400);
  W(8000,8400,8100,8400);
  TX('C_BST pin: 100nF BST cap', 4700,8700,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE C — AP2112K-2.8  2.8V / 600mA LDO                                  }
  ZoneBox(200,4800,4400,6800, 'C — U5 AP2112K-2.8  2.8V LDO (AVDD + DOVDD)');

  IC('SmartCam_Lib.SchLib','AP2112K-2.8TRG1','U5','AP2112K-2.8 SOT-25',1800,6000,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_U5_IN', '1uF 10V X5R 0402',1000,5400,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_U5_OUT','2.2uF 10V X5R 0402',2700,5400,0);

  VCC('VCC_3V3',1000,6200);  W(1000,6200,1000,6100); W(1000,6100,1500,6100);
  W(1000,6100,1000,5600);  J(1000,6100);             { branch to Cin }
  W(1000,5200,1000,5000); GND(1000,5000);
  VCC('VCC_2V8',3200,6100);  W(2100,6100,2300,6100); W(2300,6100,3200,6100);
  W(2700,6100,2700,5600); J(2700,6100);
  W(2700,5200,2700,5000); GND(2700,5000);
  { EN pin → VCC_3V3 (always on) }
  W(1800,5800,1400,5800); W(1400,5800,1400,6200);
  VCC('VCC_3V3',1400,6300);
  TX('EN: tied HIGH → always on', 1200,5700,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE D — TLV70015  1.5V / 200mA LDO                                     }
  ZoneBox(4600,4800,9000,6800, 'D — U6 TLV70015  1.5V LDO (DVDD core)');

  IC('SmartCam_Lib.SchLib','TLV70015DCKR','U6','TLV70015 SOT-23-5',6200,6000,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_U6_IN', '1uF 10V X5R 0402',5400,5400,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_U6_OUT','1uF 10V X5R 0402',7200,5400,0);

  VCC('VCC_3V3',5400,6200);  W(5400,6200,5400,6100); W(5400,6100,5800,6100);
  W(5400,6100,5400,5600); J(5400,6100);
  W(5400,5200,5400,5000); GND(5400,5000);
  VCC('VCC_1V5',7800,6100);  W(6600,6100,6800,6100); W(6800,6100,7800,6100);
  W(7200,6100,7200,5600); J(7200,6100);
  W(7200,5200,7200,5000); GND(7200,5000);
  W(6200,5800,5900,5800); W(5900,5800,5900,6200);
  VCC('VCC_3V3',5900,6300);  { EN tied high }
  TX('EN: tied HIGH → always on', 5600,5700,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE E — Test points + PWR_FLAGs                                         }
  ZoneBox(9200,6000,11200,10800, 'E — TEST POINTS + PWR_FLAGS');

  IC('Miscellaneous Devices.IntLib','Test Point','TP1','VCC_3V3', 9600,10200,0);
  IC('Miscellaneous Devices.IntLib','Test Point','TP2','VCC_2V8', 9600, 9700,0);
  IC('Miscellaneous Devices.IntLib','Test Point','TP3','VCC_1V5', 9600, 9200,0);
  IC('Miscellaneous Devices.IntLib','Test Point','TP4','5V_VBUS', 9600, 8700,0);
  IC('Miscellaneous Devices.IntLib','Test Point','TP5','GND',     9600, 8200,0);

  VCC('VCC_3V3',10200,10300); W(9800,10200,10100,10200);
  VCC('VCC_2V8',10200, 9800); W(9800, 9700,10100, 9700);
  VCC('VCC_1V5',10200, 9300); W(9800, 9200,10100, 9200);
  NL('5V_VBUS', 10200, 8800, 0); W(9800,8700,10100,8700);
  GND(10200,8050);              W(9800,8200,10200,8200);

  { PWR_FLAG (suppresses ERC "No power source" warning) }
  IC('Simulation Generic Components.IntLib','PWR_FLAG','PWR1','PWR_FLAG',10600,7800,0);
  IC('Simulation Generic Components.IntLib','PWR_FLAG','PWR2','PWR_FLAG',10600,7400,0);
  IC('Simulation Generic Components.IntLib','PWR_FLAG','PWR3','PWR_FLAG',10600,7000,0);
  IC('Simulation Generic Components.IntLib','PWR_FLAG','PWR4','PWR_FLAG',10600,6600,0);
  VCC('VCC_3V3',10900,7900); VCC('VCC_2V8',10900,7500);
  VCC('VCC_1V5',10900,7100); GND(10900,6450);

  TX('One PWR_FLAG per supply rail to suppress ERC warnings.', 9200,6100,False);

  S.GraphicallyInvalidate;
end;

{ ═══════════════════════════════════════════════════════ SHEET 2 — SCH_MCU ══ }
{ STM32H743VIT6 LQFP-100, Y1 crystal, VCAP1/2, all VDD/VDDA decoupling       }

procedure Build_MCU(Project : IProject; ProjDir : string);
var S : ISch_Sheet;
    I : Integer;
begin
  S := OpenSheet(Project, ProjDir + '\SCH_MCU.SchDoc');
  SetTitle(S, 'STM32H743VIT6 — MCU + Crystal + Decoupling', '3', 'A');

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE A — STM32H743VIT6 (centre) with all power + signal net labels       }
  ZoneBox(3400,2200,12800,10400, 'A — STM32H743VIT6  LQFP-100  480MHz Cortex-M7');

  IC('SmartCam_Lib.SchLib','STM32H743VIT6','U2','STM32H743VIT6 LQFP-100',6000,6000,0);

  { ── U2 Power connections (global nets) ─────────────────────────────── }
  VCC('VCC_3V3',5500,9400);  { VDD ×4 }
  VCC('VCC_3V3',5700,9400);
  VCC('VCC_3V3',5900,9400);
  VCC('VCC_3V3',6100,9400);
  VCC('VCC_3V3',5500,9000);  { VDDA   }
  VCC('VCC_3V3',5700,9000);  { VREF+  }
  VCC('VCC_3V3',5500,8600);  { VBAT   }
  GND(5500,2800);
  GND(5700,2800);
  GND(5900,2800);
  GND(6100,2800);
  GND(6300,2800);

  { ── Left-side signal nets: DCMI bus ────────────────────────────────── }
  TX('─── DCMI BUS → Sheet 3 (OV5640) ───', 3500,8100,True);
  NL('DCMI_D0',    3500,8000,0);  W(3600,8000,4000,8000);
  NL('DCMI_D1',    3500,7800,0);  W(3600,7800,4000,7800);
  NL('DCMI_D2',    3500,7600,0);  W(3600,7600,4000,7600);
  NL('DCMI_D3',    3500,7400,0);  W(3600,7400,4000,7400);
  NL('DCMI_D4',    3500,7200,0);  W(3600,7200,4000,7200);
  NL('DCMI_D5',    3500,7000,0);  W(3600,7000,4000,7000);
  NL('DCMI_D6',    3500,6800,0);  W(3600,6800,4000,6800);
  NL('DCMI_D7',    3500,6600,0);  W(3600,6600,4000,6600);
  NL('DCMI_PIXCLK',3500,6400,0);  W(3600,6400,4000,6400);
  NL('DCMI_HSYNC', 3500,6200,0);  W(3600,6200,4000,6200);
  NL('DCMI_VSYNC', 3500,6000,0);  W(3600,6000,4000,6000);
  TX('PC6–PC9,PC11,PB6,PB8,PB9,PA6,PA4,PB7  AF13', 3500,5900,False);

  { SCCB }
  TX('─── SCCB → U8 PCA9306 → OV5640 ───', 3500,5700,True);
  NL('SCCB_SCL',3500,5600,0);  W(3600,5600,4000,5600);
  NL('SCCB_SDA',3500,5400,0);  W(3600,5400,4000,5400);
  TX('PD12(I2C4_SCL AF4) / PD13(I2C4_SDA AF4)', 3500,5300,False);

  { Camera control }
  TX('─── CAM CONTROL ───', 3500,5100,True);
  NL('CAM_PWDN', 3500,5000,0);  W(3600,5000,4000,5000);
  NL('CAM_RESET',3500,4800,0);  W(3600,4800,4000,4800);
  TX('PD0(GPIO_OUT) / PD1(GPIO_OUT)', 3500,4700,False);

  { XCLK MCO1 }
  TX('─── XCLK MCO1 → U7 ───', 3500,4500,True);
  NL('XCLK_3V',3500,4400,0);  W(3600,4400,4000,4400);
  TX('PA8/MCO1 — PLL2_P output @ 24MHz', 3500,4300,False);

  { ── Right-side signal nets: ULPI ───────────────────────────────────── }
  TX('─── ULPI BUS → U3 USB3300 (Sheet 4) ───', 8600,8100,True);
  NL('ULPI_CLK',8600,8000,0);  W(8000,8000,8500,8000);
  NL('ULPI_D0', 8600,7800,0);  W(8000,7800,8500,7800);
  NL('ULPI_D1', 8600,7600,0);  W(8000,7600,8500,7600);
  NL('ULPI_D2', 8600,7400,0);  W(8000,7400,8500,7400);
  NL('ULPI_D3', 8600,7200,0);  W(8000,7200,8500,7200);
  NL('ULPI_D4', 8600,7000,0);  W(8000,7000,8500,7000);
  NL('ULPI_D5', 8600,6800,0);  W(8000,6800,8500,6800);
  NL('ULPI_D6', 8600,6600,0);  W(8000,6600,8500,6600);
  NL('ULPI_D7', 8600,6400,0);  W(8000,6400,8500,6400);
  NL('ULPI_DIR',8600,6200,0);  W(8000,6200,8500,6200);
  NL('ULPI_NXT',8600,6000,0);  W(8000,6000,8500,6000);
  NL('ULPI_STP',8600,5800,0);  W(8000,5800,8500,5800);
  TX('PA5,PA3,PB0,PB1,PB10–13,PB5,PI11,PH4,PC0  AF10', 8600,5700,False);

  { SWD }
  TX('─── SWD → J2 FTSH-105 (Sheet 5) ───', 8600,5500,True);
  NL('SWD_IO',  8600,5400,0);  W(8000,5400,8500,5400);
  NL('SWD_CLK', 8600,5200,0);  W(8000,5200,8500,5200);
  NL('SWD_SWO', 8600,5000,0);  W(8000,5000,8500,5000);
  NL('SWD_NRST',8600,4800,0);  W(8000,4800,8500,4800);
  TX('PA13(AF0) / PA14(AF0) / PB3(AF0) / NRST', 8600,4700,False);

  { LED PWM }
  TX('─── TIM1 PWM → LED Ring (Sheet 5) ───', 8600,4500,True);
  NL('LED1_PWM',8600,4400,0);  W(8000,4400,8500,4400);
  NL('LED2_PWM',8600,4200,0);  W(8000,4200,8500,4200);
  NL('LED3_PWM',8600,4000,0);  W(8000,4000,8500,4000);
  NL('LED4_PWM',8600,3800,0);  W(8000,3800,8500,3800);
  TX('PE9/PE11/PE13/PE14  TIM1_CH1–CH4  AF1', 8600,3700,False);

  { UART debug }
  TX('─── USART3 → J3 Expansion (Sheet 5) ───', 8600,3500,True);
  NL('DBG_TX',8600,3400,0);  W(8000,3400,8500,3400);
  NL('DBG_RX',8600,3200,0);  W(8000,3200,8500,3200);
  TX('PD8(USART3_TX AF7) / PD9(USART3_RX AF7)', 8600,3100,False);

  { VBUS sense }
  NL('MCU_VBUS_SENSE',8600,2900,0); W(8000,2900,8500,2900);
  TX('PA9 ADC / GPIO — VBUS sense divider (Sheet 4)', 8600,2800,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE B — 8MHz HSE Crystal                                                }
  ZoneBox(200,8400,3200,10200, 'B — Y1  8MHz HSE  CRYSTAL');

  IC('Miscellaneous Devices.IntLib','Crystal','Y1','NX3225SA 8MHz CL=12pF',1200,9400,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_X1','18pF C0G 0402',600, 9000,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_X2','18pF C0G 0402',1700,9000,0);

  NL('MCU_PH0_OSC_IN', 200,9500,0);  W(300,9500,800,9500); W(800,9500,800,9400);
  W(800,9400,1000,9400);
  NL('MCU_PH1_OSC_OUT',200,9300,0);  W(300,9300,1700,9300); W(1700,9300,1700,9400);
  W(1700,9400,1400,9400);
  W(600,9400,600,9100);  W(600,8800,600,8600);  GND(600,8600);
  W(1700,9400,1700,9100);W(1700,8800,1700,8600);GND(1700,8600);
  W(1200,9000,1200,8600);GND(1200,8600);        { Crystal case GND }
  J(600,9400); J(1700,9400);
  TX('C_X1/C_X2 = 2×(CL−Cstray) = 2×(12−3) = 18pF  (AN2867)', 200,8500,False);
  TX('⚠ Y1 must be within 5mm of U2 OSC pins (PH0/PH1)', 200,8450,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE C — VDD / VDDA decoupling                                           }
  ZoneBox(200,5600,3200,8200, 'C — VDD DECOUPLING  (4×100nF + 2×4.7µF)');

  for I := 0 to 3 do
  begin
    IC('Miscellaneous Devices.IntLib','Cap',Format('C_VDD%d',[I+1]),
       '100nF X7R 0402', 400+I*600, 7600, 0);
    VCC('VCC_3V3',400+I*600,7900);
    GND(400+I*600,7300);
    W(400+I*600,7900,400+I*600,7800);
    W(400+I*600,7400,400+I*600,7300);
  end;
  IC('Miscellaneous Devices.IntLib','Cap','C_VDD_B1','4.7uF X5R 0805',400, 7000,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_VDD_B2','4.7uF X5R 0805',1000,7000,0);
  VCC('VCC_3V3',400, 7300); GND(400, 6700);
  VCC('VCC_3V3',1000,7300); GND(1000,6700);
  TX('One 100nF per VDD pin (pins 11,28,50,75). Place ≤0.5mm from pin.', 200,5700,False);

  { VDDA }
  IC('Miscellaneous Devices.IntLib','Cap','C_VDDA_HF','10nF C0G 0402',  400, 6400,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_VDDA',   '1uF X5R 0402',   900, 6400,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_VDDA_B',  '4.7uF X5R 0805',1400,6400,0);
  VCC('VCC_3V3',400,6700); GND(400,6100);
  VCC('VCC_3V3',900,6700); GND(900,6100);
  VCC('VCC_3V3',1400,6700);GND(1400,6100);
  { VREF+ → 10Ω to VDDA }
  IC('Miscellaneous Devices.IntLib','Res2','R_VREF','10R 1% 0402',2000,6500,0);
  IC('Miscellaneous Devices.IntLib','Cap', 'C_VREF','1uF X5R 0402',2600,6400,0);
  VCC('VCC_3V3',1800,6700); W(1800,6700,1800,6500); W(1800,6500,2000,6500);
  W(2200,6500,2600,6500); W(2600,6500,2600,6600);
  NL('MCU_VREF_PLUS',2900,6500,0);
  GND(2600,6100); W(2600,6200,2600,6100);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE D — VCAP1 / VCAP2  *** CRITICAL ***                                 }
  ZoneBox(200,3400,3200,5400, 'D — VCAP1/VCAP2  INTERNAL CORE LDO  *** CRITICAL ***');

  IC('Miscellaneous Devices.IntLib','Cap','C_VCAP1','2.2uF X5R 0402',600, 4800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_VCAP2','2.2uF X5R 0402',1400,4800,0);
  NL('MCU_VCAP1',400, 5000,0);  W(400,5000,500,4900); W(500,4900,500,4800); W(500,4800,600,4800);
  NL('MCU_VCAP2',1200,5000,0); W(1200,5000,1300,4900);W(1300,4900,1300,4800);W(1300,4800,1400,4800);
  GND(600, 4500);
  GND(1400,4500);
  TX('⚠ VCAP = Internal 1.2V LDO output (pins 6 & 9).', 200,3800,True);
  TX('   Connect ONLY a 2.2µF cap to GND. NO external supply!', 200,3650,False);
  TX('   See RM0433 §6.5. Incorrect connection destroys MCU.', 200,3500,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE E — VBAT + BOOT0 + NRST                                             }
  ZoneBox(200,1200,3200,3200, 'E — VBAT  /  BOOT0  /  NRST');

  { VBAT: no battery → tie to VCC_3V3 through 0Ω, decouple }
  IC('Miscellaneous Devices.IntLib','Cap','C_VBAT_HF','100nF X7R 0402',600, 2800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_VBAT_B', '4.7uF X5R 0603',1100,2800,0);
  NL('MCU_VBAT',300,3000,0);
  VCC('VCC_3V3',600,3100);  W(600,3100,600,3000);  W(600,3000,300,3000); J(600,3000);
  W(600,3000,600,2900); W(600,2600,600,2400); GND(600,2400);
  VCC('VCC_3V3',1100,3100); W(1100,3100,1100,3000);W(1100,3000,600,3000);
  W(1100,3000,1100,2900); W(1100,2600,1100,2400); GND(1100,2400);
  TX('VBAT: no battery → tie to VCC_3V3 (0Ω link optional)', 200,2350,False);

  { BOOT0: 10k pull-down → boot from flash }
  IC('Miscellaneous Devices.IntLib','Res2','R_BOOT0','10k 0402',1800,2800,90);
  NL('MCU_BOOT0',1600,3000,0); W(1700,3000,1800,3000); W(1800,2600,1800,2400); GND(1800,2400);
  TX('BOOT0: 10k→GND = boot from flash', 1600,2350,False);

  { NRST: 100nF filter cap }
  IC('Miscellaneous Devices.IntLib','Cap','C_NRST','100nF X7R 0402',2400,2800,0);
  NL('SWD_NRST',2200,3000,0); W(2300,3000,2400,3000); W(2400,2600,2400,2400); GND(2400,2400);
  TX('NRST: 100nF→GND (noise filter)', 2200,2350,False);

  S.GraphicallyInvalidate;
end;

{ ══════════════════════════════════════════════════════ SHEET 3 — SCH_SENSOR }
{ U1 OV5640 CSP, FB1/FB2 ferrites, decoupling caps
  U7 SN74LVC1T45 (XCLK 3.3V→2.8V)
  U8 PCA9306 (SCCB bidirectional level shift)
  R_PWDN / R_RESET camera control
  J4 FPC connector (OV5640 module option)                                      }

procedure Build_Sensor(Project : IProject; ProjDir : string);
var S : ISch_Sheet;
begin
  S := OpenSheet(Project, ProjDir + '\SCH_SENSOR.SchDoc');
  SetTitle(S, 'OV5640 Sensor + XCLK/SCCB Level Translation', '4', 'A');

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE A — OV5640 CSP  U1                                                   }
  ZoneBox(3800,4400,10200,10200, 'A — U1  OmniVision OV5640  5MP CSP  4.224×4.224mm');

  IC('SmartCam_Lib.SchLib','OV5640','U1','OV5640 CSP 5MP',6400,7400,0);
  TX('U1  OmniVision OV5640  CSP  4.224×4.224mm  0.5mm pitch', 3900,10050,True);
  TX('OPTION A: bare CSP (reflow only)   OPTION B: use J4 FPC + ArduCam module',3900,9900,False);

  { ── DCMI outputs — right side to MCU ─────────────────────────────── }
  TX('DCMI bus (direct — no level shift; DOVDD=2.8V → Voh≥2.24V > STM32 Vih=2.31V)', 4000,4500,False);
  NL('DCMI_D0',    10300,7600,0); W(10200,7600,10300,7600);
  NL('DCMI_D1',    10300,7400,0); W(10200,7400,10300,7400);
  NL('DCMI_D2',    10300,7200,0); W(10200,7200,10300,7200);
  NL('DCMI_D3',    10300,7000,0); W(10200,7000,10300,7000);
  NL('DCMI_D4',    10300,6800,0); W(10200,6800,10300,6800);
  NL('DCMI_D5',    10300,6600,0); W(10200,6600,10300,6600);
  NL('DCMI_D6',    10300,6400,0); W(10200,6400,10300,6400);
  NL('DCMI_D7',    10300,6200,0); W(10200,6200,10300,6200);
  NL('DCMI_PIXCLK',10300,8200,0); W(10200,8200,10300,8200);
  NL('DCMI_HSYNC', 10300,8000,0); W(10200,8000,10300,8000);
  NL('DCMI_VSYNC', 10300,7800,0); W(10200,7800,10300,7800);

  { XCLK input from U7 }
  NL('XCLK_2V8',3700,8400,0);  W(3800,8400,4400,8400);
  TX('24MHz from U7 (SN74LVC1T45 level-shifted)', 3700,8300,False);

  { SCCB from U8 }
  NL('CAM_SCCB_SCL',3700,8000,0); W(3800,8000,4400,8000);
  NL('CAM_SCCB_SDA',3700,7800,0); W(3800,7800,4400,7800);
  TX('I2C SCCB 400kHz (via U8 PCA9306, 2.8V side)', 3700,7700,False);
  TX('OV5640 SCCB addr: 0x3C (7-bit)', 3700,7600,False);

  { Camera control }
  NL('CAM_PWDN', 3700,7200,0);  W(3800,7200,4400,7200);
  NL('CAM_RESET',3700,7000,0);  W(3800,7000,4400,7000);

  { OV5640 STROBE — NC }
  NC(10300,5800);
  TX('STROBE: NC (not used)', 10200,5750,False);

  { ── OV5640 power supply ──────────────────────────────────────────── }
  VCC('VCC_2V8',6400,9800);   { AVDD via FB1  }
  VCC('VCC_2V8',6700,9800);   { DOVDD via FB2 }
  VCC('VCC_1V5',7000,9800);   { DVDD          }
  AGND_P(6400,4700);
  AGND_P(6700,4700);
  GND(7000,4700);

  { ── Ferrite beads FB1/FB2 (separate AVDD and DOVDD from same LDO) ─── }
  ZoneBox(3800,9000,9000,10000, 'AVDD/DOVDD Ferrite Separation (both from U5 AP2112K-2.8)');
  IC('Miscellaneous Devices.IntLib','Ferrite Bead','FB1','BLM18PG600SN1D AVDD', 5200,9600,0);
  IC('Miscellaneous Devices.IntLib','Ferrite Bead','FB2','BLM18PG600SN1D DOVDD',6800,9600,0);
  VCC('VCC_2V8',4800,9700); W(4800,9700,4800,9600);W(4800,9600,5000,9600);
  W(5400,9600,5800,9600);   NL('VCC_2V8_AVDD',5900,9600,0);
  VCC('VCC_2V8',6400,9700); W(6400,9700,6400,9600);W(6400,9600,6600,9600);
  W(7000,9600,7400,9600);   NL('VCC_2V8_DOVDD',7500,9600,0);
  TX('FB1/FB2: 600Ω@100MHz — isolate sensor analog supply from digital switching noise',3900,9100,False);

  { ── Decoupling caps for OV5640 supply pins ────────────────────────── }
  IC('Miscellaneous Devices.IntLib','Cap','C_AVDD1', '4.7uF X5R 0402',5800,8800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_AVDD2', '100nF X7R 0402', 6200,8800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_DOVDD1','4.7uF X5R 0402', 6600,8800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_DOVDD2','100nF X7R 0402', 7000,8800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_DVDD1', '4.7uF X5R 0402', 7400,8800,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_DVDD2', '100nF X7R 0402', 7800,8800,0);
  NL('VCC_2V8_AVDD', 5600,9100,0); W(5600,9100,5800,9000); W(5600,9100,6200,9000); J(5600,9100);
  NL('VCC_2V8_DOVDD',6400,9100,0); W(6400,9100,6600,9000); W(6400,9100,7000,9000); J(6400,9100);
  VCC('VCC_1V5',7200,9100); W(7200,9100,7400,9000); W(7200,9100,7800,9000); J(7200,9100);
  AGND_P(5800,8500); AGND_P(6200,8500); AGND_P(6600,8500);
  AGND_P(7000,8500); AGND_P(7400,8500); AGND_P(7800,8500);

  { ── AGND note ─────────────────────────────────────────────────────── }
  TX('⚠ AGND: star point at U6 output cap. Route separate from DGND.', 3900,4800,False);
  TX('   Join AGND to GND at single via under U1 on L2 GND plane.',     3900,4700,False);

  { ── Camera control pull resistors ─────────────────────────────────── }
  ZoneBox(200,6400,3400,7600, 'CAM CONTROL PULL RESISTORS');
  IC('Miscellaneous Devices.IntLib','Res2','R_PWDN', '10k 0402',800, 7200,90);
  IC('Miscellaneous Devices.IntLib','Res2','R_RESET','10k 0402',800, 7000,90);
  NL('CAM_PWDN', 400,7300,0);  W(500,7300,600,7200); W(800,7200,1000,7200);
  GND(1000,6900);  W(1000,7000,1000,6900);
  TX('10k→GND: camera active when MCU tristates',1100,7150,False);
  NL('CAM_RESET',400,7100,0);  W(500,7100,600,7000); W(800,7000,1000,7000);
  VCC('VCC_2V8',1000,7300);    W(1000,7300,1000,7200);
  TX('10k→VCC_2V8: sensor out of reset when MCU tristates',1100,6950,False);

  { ── Test points ─────────────────────────────────────────────────────── }
  IC('Miscellaneous Devices.IntLib','Test Point','TP6','CAM_PWDN', 1600,7200,0);
  IC('Miscellaneous Devices.IntLib','Test Point','TP7','CAM_RESET',1600,7000,0);
  IC('Miscellaneous Devices.IntLib','Test Point','TP8','XCLK_3V',  1600,6800,0);
  NL('CAM_PWDN', 1800,7200,0); NL('CAM_RESET',1800,7000,0); NL('XCLK_3V',1800,6800,0);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE B — U7  SN74LVC1T45  XCLK Level Translator  3.3V → 2.8V            }
  ZoneBox(200,4200,3400,6200, 'B — U7  SN74LVC1T45  XCLK 3.3V→2.8V');

  IC('SmartCam_Lib.SchLib','SN74LVC1T45DBVR','U7','SN74LVC1T45 SOT-23-5',1400,5400,0);

  VCC('VCC_3V3',800, 5700);   { VCCA }
  VCC('VCC_2V8',2000,5700);   { VCCB }
  GND(1400,4900);
  W(800,5700,800,5600);  W(800,5600,1100,5600);   { VCCA to IC }
  W(2000,5700,2000,5600);W(2000,5600,1700,5600);  { VCCB to IC }

  NL('XCLK_3V', 400, 5400,0);  W(500,5400,1100,5400);  { A pin input  }
  NL('XCLK_2V8',2200,5400,0); W(1700,5400,2100,5400);  { B pin output }

  { DIR → VCCA (force A→B direction always) }
  W(1400,5200,1400,5100); W(1400,5100,800,5100); W(800,5100,800,5600); J(800,5600);
  TX('DIR → VCCA: A→B fixed (MCO1 3.3V → OV5640 2.8V)', 200,4950,False);
  TX('24MHz. No bidirectional needed for clock.', 200,4850,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE C — U8  PCA9306  SCCB Bidirectional Level Translator               }
  ZoneBox(200,2200,3400,4000, 'C — U8  PCA9306  SCCB 3.3V↔2.8V Bidir Level Translator');

  IC('SmartCam_Lib.SchLib','PCA9306DCUR','U8','PCA9306 SOT-23-6',1400,3400,0);

  VCC('VCC_3V3',800,3700);   { VREF1 }
  VCC('VCC_2V8',2000,3700);  { VREF2 }
  GND(1400,2900);
  W(800, 3700,800, 3600); W(800, 3600,1100,3600);
  W(2000,3700,2000,3600); W(2000,3600,1700,3600);

  { MCU side (3.3V): SCL1 / SDA1 }
  NL('SCCB_SCL',400,3500,0);  W(500,3500,1100,3500);
  NL('SCCB_SDA',400,3300,0);  W(500,3300,1100,3300);

  { Sensor side (2.8V): SCL2 / SDA2 + pull-up resistors }
  IC('Miscellaneous Devices.IntLib','Res2','R_SCL','2.2k 0402',2400,3600,90);
  IC('Miscellaneous Devices.IntLib','Res2','R_SDA','2.2k 0402',2900,3600,90);
  VCC('VCC_2V8',2400,3900); W(2400,3900,2400,3800);
  VCC('VCC_2V8',2900,3900); W(2900,3900,2900,3800);
  W(2400,3400,2400,3300); NL('CAM_SCCB_SCL',2500,3300,0);
  W(2900,3200,2900,3100); NL('CAM_SCCB_SDA',3000,3100,0);
  W(1700,3500,2200,3500); W(2200,3500,2400,3500); J(2400,3500);
  W(1700,3300,2700,3300); W(2700,3300,2900,3300); J(2900,3300);

  { OE pulled high = always enabled }
  W(1100,3200,900,3200); W(900,3200,900,3700); J(900,3700);
  TX('OE: tied to VREF1 = always enabled', 200,3100,False);
  TX('SCCB: I2C-compatible 400kHz. Slave (OV5640) no clock-stretching.', 200,2900,False);
  TX('I2C4 on STM32H743: PD12=SCL, PD13=SDA', 200,2800,False);
  TX('⚠ Use PCA9306 (passive, no clock stretch). NOT TXS0108 (causes glitches).', 200,2700,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE D — J4 FPC connector (OV5640 module alternative)                    }
  ZoneBox(200,200,3400,2000, 'D — J4  FPC  OV5640 Module Option (Option B)');
  IC('SmartCam_Lib.SchLib','FH12A-24S-0.5SH','J4','Hirose FH12A-24S 24-pin 0.5mm FPC',1600,1200,0);
  NL('DCMI_D0',    200,1800,0);  NL('DCMI_D7',   200,1600,0);
  NL('DCMI_PIXCLK',200,1400,0); NL('XCLK_2V8',  200,1200,0);
  NL('CAM_SCCB_SCL',200,1000,0);NL('CAM_SCCB_SDA',200,800,0);
  VCC('VCC_2V8',3200,1800); GND(3200,600);
  TX('J4 used only if OV5640 bare CSP not fitted (DNP U1).', 200,300,False);
  TX('ArduCam B0268 or equivalent OV5640 AF module.', 200,200,False);

  S.GraphicallyInvalidate;
end;

{ ════════════════════════════════════════════════════════ SHEET 4 — SCH_USB ══ }
{ D1 PRTR5V0U2X ESD, U3 USB3300-EZK-TR ULPI PHY,
  J1 nets referenced, RBIAS, RESETB, VCAP, VBUS sense divider                  }

procedure Build_USB(Project : IProject; ProjDir : string);
var S : ISch_Sheet;
    I : Integer;
begin
  S := OpenSheet(Project, ProjDir + '\SCH_USB.SchDoc');
  SetTitle(S, 'USB3300 ULPI PHY + USB-C ESD', '5', 'A');

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE A — ESD protection D1 PRTR5V0U2X                                    }
  ZoneBox(200,8800,4400,10400, 'A — D1  PRTR5V0U2X  Dual ESD on D+/D−  (SOT-363)');
  TX('⚠ Place D1 within 3mm of J1 USB-C connector.', 200,10250,True);
  TX('No vias on USB_DP/USB_DM between J1 and D1.', 200,10100,False);

  IC('SmartCam_Lib.SchLib','PRTR5V0U2X','D1','PRTR5V0U2X ESD SOT-363',2000,9600,0);
  NL('USB_DP',400, 9800,0);  W(500,9800,1600,9800);
  NL('USB_DM',400, 9400,0);  W(500,9400,1600,9400);
  NL('USB_DP',2600,9800,0);  W(2400,9800,2500,9800);
  NL('USB_DM',2600,9400,0);  W(2400,9400,2500,9400);
  GND(2000,9000);
  TX('Clamping: 7V max. Bidirectional TVS on D+/D−.', 200,8900,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE B — USB3300-EZK-TR ULPI PHY  QFN-32 5×5mm                          }
  ZoneBox(200,4400,9600,8600, 'B — U3  Microchip USB3300-EZK-TR  USB 2.0 HS ULPI PHY  QFN-32');

  IC('SmartCam_Lib.SchLib','USB3300-EZK','U3','USB3300 ULPI QFN-32',4400,6600,0);
  VCC('VCC_3V3',4400,8200);
  GND(4400,5000);

  { D+/D− → PHY from ESD }
  NL('USB_DP',2000,7000,0);  W(2100,7000,3600,7000);
  NL('USB_DM',2000,6800,0);  W(2100,6800,3600,6800);
  TX('90Ω differential pair  W=0.15mm S=0.15mm  L1 only', 2000,6600,False);
  TX('No layer-changes (no vias) between J1 and U3.', 2000,6500,False);
  TX('No 90° bends. Intra-pair skew ≤ 0.25mm (≈1.7ps).', 2000,6400,False);

  { VDD33 decoupling }
  IC('Miscellaneous Devices.IntLib','Cap','C_U3_VDD_B','4.7uF X5R 0805',6600,8000,0);
  IC('Miscellaneous Devices.IntLib','Cap','C_U3_VDD_HF','100nF X7R 0402',7200,8000,0);
  VCC('VCC_3V3',6600,8300); GND(6600,7700);
  VCC('VCC_3V3',7200,8300); GND(7200,7700);

  { VCAP 100nF — internal 1.8V LDO (must be < 200nF!) }
  IC('Miscellaneous Devices.IntLib','Cap','C_VCAP_U3','100nF X7R 0402',7800,8000,0);
  NL('U3_VCAP',7600,8100,0);  W(7700,8100,7800,8000);
  GND(7800,7700);
  TX('⚠ VCAP: internal 1.8V LDO. Must be exactly < 200nF!', 6600,7600,False);

  { RBIAS 12kΩ → GND (sets HS driver impedance) }
  IC('Miscellaneous Devices.IntLib','Res2','R_RBIAS','12k 1% 0402',2400,5600,90);
  NL('U3_RBIAS',2000,5700,0);  W(2100,5700,2200,5700); W(2200,5700,2400,5700);
  W(2400,5400,2400,5200); GND(2400,5200);
  TX('RBIAS 12k→GND: sets HS differential driver impedance (USB3300 §3.3)', 2600,5600,False);

  { RESETB pull-up to 3.3V (MCU can pull low to reset PHY) }
  IC('Miscellaneous Devices.IntLib','Res2','R_RESET_USB','10k 0402',3000,8000,90);
  VCC('VCC_3V3',3000,8300);  W(3000,8300,3000,8200);
  W(3000,7800,3000,7700);    NL('USB3300_RST',2600,7700,0);
  W(3100,7700,3200,7700);    W(3200,7700,3600,7700);
  TX('RESETB: 10k→3.3V. MCU pulls low for PHY reset.', 3100,7600,False);

  { CLKIN from MCU MCO2 @ 24MHz (no crystal on U3) }
  NL('ULPI_CLKIN_24M',2000,5200,0);  W(2100,5200,3600,5200);
  TX('CLKIN: 24MHz from STM32H743 MCO2 (PA9 route to U3.CLKIN).', 2000,5100,False);
  TX('USB3300 supports: 8/12/24/25MHz CLKIN. No crystal needed.', 2000,5000,False);

  { ULPI bus to MCU — net labels }
  TX('─── ULPI BUS → U2 MCU (Sheet 2) ───', 6000,5000,True);
  NL('ULPI_CLK',6200,7200,0);  W(5200,7200,6100,7200);
  NL('ULPI_D0', 6200,7000,0);  W(5200,7000,6100,7000);
  NL('ULPI_D1', 6200,6800,0);  W(5200,6800,6100,6800);
  NL('ULPI_D2', 6200,6600,0);  W(5200,6600,6100,6600);
  NL('ULPI_D3', 6200,6400,0);  W(5200,6400,6100,6400);
  NL('ULPI_D4', 6200,6200,0);  W(5200,6200,6100,6200);
  NL('ULPI_D5', 6200,6000,0);  W(5200,6000,6100,6000);
  NL('ULPI_D6', 6200,5800,0);  W(5200,5800,6100,5800);
  NL('ULPI_D7', 6200,5600,0);  W(5200,5600,6100,5600);
  NL('ULPI_DIR',6200,5400,0);  W(5200,5400,6100,5400);
  NL('ULPI_NXT',6200,5200,0);  W(5200,5200,6100,5200);
  NL('ULPI_STP',6200,5000,0);  W(5200,5000,6100,5000);
  NL('USB3300_RST',6200,4800,0); W(5200,4800,6100,4800);

  { Exposed pad note }
  TX('EP (exposed pad): connect to GND. 3×3 thermal vias 0.3/0.55mm (tent top, open bot).', 200,4500,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE C — VBUS sense divider for MCU PA9                                  }
  ZoneBox(200,2800,5000,4200, 'C — VBUS SENSE DIVIDER → MCU PA9');
  IC('Miscellaneous Devices.IntLib','Res2','R_VBUS_H','100k 1% 0402',1200,3600,0);
  IC('Miscellaneous Devices.IntLib','Res2','R_VBUS_L','47k  1% 0402', 2200,3600,0);
  NL('5V_VBUS',600,3700,0); W(700,3700,800,3700); W(800,3700,1200,3700);
  W(1600,3700,2200,3700);
  W(2000,3700,2000,3400); GND(2000,3200);
  W(2600,3700,3200,3700); NL('MCU_VBUS_SENSE',3300,3700,0);
  W(2200,3400,2200,3200); GND(2200,3200); J(2200,3400);
  TX('Vdiv = 5.0 × 47k/(100k+47k) = 1.60V < 3.3V — safe for MCU ADC.', 200,2900,False);
  TX('MCU PA9 GPIO_IN: reads VBUS presence for USB plug detect.', 200,2800,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE D — USB routing design notes                                         }
  ZoneBox(5200,2800,9600,4400, 'D — USB DIFFERENTIAL PAIR ROUTING NOTES');
  TX('Route USB_DP / USB_DM as 90Ω diff pair on L1 (top copper).', 5400,4200,True);
  TX('Target: W = 0.15mm, S = 0.15mm (edge-to-edge).', 5400,4000,False);
  TX('Stack: L1 microstrip on prepreg 0.21mm / εr=4.3 → Zdiff ≈ 90Ω.', 5400,3800,False);
  TX('Verify W/S with Aisler impedance calculator before ordering.',   5400,3600,False);
  TX('Path: J1.D+/D− → D1 ESD → U3.DP/DM. Total length < 30mm.',    5400,3400,False);
  TX('Intra-pair skew ≤ 0.25mm (= 1.7ps). Use meander on short side.',5400,3200,False);
  TX('No 90° bends — use 45° or curved routing only.',                 5400,3000,False);
  TX('Clearance from other traces: 0.25mm minimum.',                   5400,2900,False);

  S.GraphicallyInvalidate;
end;

{ ═══════════════════════════════════════════════════════ SHEET 5 — SCH_IO ════ }
{ J2 FTSH-105 SWD, J3 20-pin expansion, 4×LED ring (Q1-4 BSS138, R_LED, R_G)
  UART debug breakout, ERC exclusion list                                       }

procedure Build_IO(Project : IProject; ProjDir : string);
var S : ISch_Sheet;
    I : Integer;
    XBase, YBase : Integer;
    PinNames  : array[0..9] of string;
    PinNets   : array[0..9] of string;
begin
  S := OpenSheet(Project, ProjDir + '\SCH_IO.SchDoc');
  SetTitle(S, 'SWD Debug + Expansion Header + LED Ring + UART', '6', 'A');

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE A — J2 FTSH-105 10-pin Cortex SWD header                           }
  ZoneBox(200,8600,5600,10600, 'A — J2  Samtec FTSH-105  10-pin Cortex SWD  (2×5, 1.27mm)');

  IC('SmartCam_Lib.SchLib','FTSH-105-01-F-DV-K','J2','Samtec FTSH-105 SWD',2600,9600,0);

  { Left side connections }
  NL('SWD_IO',  600,9800,0);  W(700, 9800,2200,9800);  { pin 2 SWDIO  }
  NL('SWD_CLK', 600,9600,0);  W(700, 9600,2200,9600);  { pin 4 SWDCLK }
  NL('SWD_SWO', 600,9400,0);  W(700, 9400,2200,9400);  { pin 6 SWO    }
  NL('SWD_NRST',600,9200,0);  W(700, 9200,2200,9200);  { pin 10 nRST  }
  VCC('VCC_3V3',600,10000);   W(700,10000,2200,10000);  { pin 1 VCC    }
  GND(600, 8800);  W(700,8800,2200,8800);                { pin 3 GND    }
  GND(600, 8600);                                         { pin 5 GND    }
  { pin 7 KEY — no-connect }
  NC(4000,9800);
  { pin 8 NC }
  NC(4000,9600);
  { VCC/GND right }
  GND(4200,9400);  W(4000,9400,4100,9400);
  VCC('VCC_3V3',4200,9000);

  TX('Cortex-M Debug Connector pinout:', 200,8700,True);
  TX('1=VCC  2=SWDIO  3=GND  4=SWDCLK  5=GND  6=SWO  7=KEY(NC)  8=NC  9=GND  10=nRST', 200,8650,False);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE B — J3 20-pin expansion header                                      }
  ZoneBox(200,6400,6000,8400, 'B — J3  Wurth 61201021621  20-pin 2.54mm Expansion Header');

  IC('SmartCam_Lib.SchLib','61201021621','J3','20-pin 2.54mm 2×10',3000,7400,0);

  { Expansion signal assignments }
  NL('EXP_I2C3_SCL', 600,8000,0); W(700,8000,2600,8000);
  NL('EXP_I2C3_SDA', 600,7800,0); W(700,7800,2600,7800);
  NL('EXP_SPI4_SCK', 600,7600,0); W(700,7600,2600,7600);
  NL('EXP_SPI4_MOSI',600,7400,0); W(700,7400,2600,7400);
  NL('EXP_SPI4_MISO',600,7200,0); W(700,7200,2600,7200);
  NL('EXP_SPI4_CS',  600,7000,0); W(700,7000,2600,7000);
  NL('DBG_TX',       600,6800,0); W(700,6800,2600,6800);
  NL('DBG_RX',       600,6600,0); W(700,6600,2600,6600);
  VCC('VCC_3V3',5200,8000);        GND(5200,6400);
  NC(5200,7800); NC(5200,7600); NC(5200,7400);  { spare pins }
  TX('Remaining pins: GPIO. Assign in firmware.', 200,6450,False);

  { ── UART Debug note ─────────────────────────────────────────────────── }
  ZoneBox(6200,7000,10000,8400, 'UART3 DEBUG BREAKOUT (via J3)');
  TX('DBG_TX = USART3_TX  PD8  AF7 → J3',  6400,8200,True);
  TX('DBG_RX = USART3_RX  PD9  AF7 → J3',  6400,8000,False);
  TX('115200 8N1 no flow-control (printf debug)',6400,7800,False);
  TX('Connect: USB-UART adapter TX→J3.DBG_RX  RX→J3.DBG_TX', 6400,7600,False);
  NL('DBG_TX',7000,7400,0); NL('DBG_RX',7000,7200,0);

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE C — 4× White LED Ring (5V VBUS, BSS138 low-side, TIM1 PWM)          }
  ZoneBox(200,1400,14000,6200, 'C — 4× WHITE LED RING  (5V_FILT, BSS138 N-MOSFET low-side, TIM1 CH1–CH4)');
  TX('If = (5.0−3.2) / 91Ω = 19.8mA per LED.  Use 0603 for R_LED (P=36mW > 0402 63mW limit).', 200,6050,False);
  TX('LEDs powered from 5V_FILT (after F1 ferrite). MOSFETs switched by 3.3V PWM from TIM1.',  200,5950,False);

  for I := 1 to 4 do
  begin
    XBase := 800 + (I-1)*3200;
    YBase := 4600;

    { LED anode resistor 91Ω 0603 }
    IC('Miscellaneous Devices.IntLib','Res2', Format('R_LED%d',[I]), '91R 1% 0603', XBase+400,YBase+800,90);
    { LED white 0603 }
    IC('Miscellaneous Devices.IntLib','LED0', Format('LED%d',  [I]), 'WE 150141WW73100 White', XBase+400,YBase,0);
    { Gate series resistor 100Ω }
    IC('Miscellaneous Devices.IntLib','Res2', Format('R_G%d',  [I]), '100R 0402',  XBase+400,YBase-600,90);
    { BSS138 N-MOSFET SOT-323 }
    IC('Miscellaneous Devices.IntLib','MOSFET N','Q' + IntToStr(I), 'BSS138PW SOT-323', XBase+400,YBase-1200,0);

    { 5V_FILT → R_LED → LED+ }
    NL('5V_FILT',XBase,YBase+1100,0);
    W(XBase+100,YBase+1100,XBase+400,YBase+1100);
    W(XBase+400,YBase+1100,XBase+400,YBase+1000);
    W(XBase+400,YBase+600,XBase+400,YBase+400);   { R_LED top → LED anode }

    { LED cathode → MOSFET drain }
    W(XBase+400,YBase-200,XBase+400,YBase-400);   { LED cath }
    W(XBase+400,YBase-400,XBase+400,YBase-500);   { R_G top  }
    W(XBase+400,YBase-700,XBase+400,YBase-1000);  { R_G bot → MOSFET gate }

    { PWM net label }
    NL(Format('LED%d_PWM',[I]), XBase+800,YBase-700,0);
    W(XBase+500,YBase-700,XBase+700,YBase-700);

    { MOSFET source → GND }
    GND(XBase+400,YBase-1600);

    { Annotation }
    TX(Format('LED%d path: 5V→R_LED%d→LED%d→Q%d drain→GND',[I,I,I,I]), XBase,YBase-1800,False);
    TX(Format('TIM1_CH%d → PE%d (AF1) → R_G%d 100R → Q%d gate',[I,8+I+(I-1),I,I]), XBase,YBase-1950,False);
  end;

  { ════════════════════════════════════════════════════════════════════════ }
  { ZONE D — ERC Exclusion list                                               }
  ZoneBox(200,200,14000,1200, 'D — ERC EXCLUSION LIST  (add in Project → ERC Exclusions)');
  TX('1. U2.VCAP1, U2.VCAP2 — "Pin unconnected": 2.2µF cap to GND only — CORRECT by design.',    300,1000,False);
  TX('2. SWD_IO (PA13/SWDIO) — "Output drives output": pin is bidirectional at runtime.',          300, 850,False);
  TX('3. Y1 GND pin (crystal case) — "Passive unconnected": explicitly tied to GND above.',        300, 700,False);
  TX('4. Multiple PWR_FLAG on VCC_3V3 — expected; one PWR_FLAG per rail (placed on Sheet 1).',     300, 550,False);
  TX('5. OV5640 NC pads — all tied to GND or VCC_2V8 per OV5640 datasheet Table 3.',              300, 400,False);
  TX('6. USB_DP/USB_DM — "Output drives output": USB PHY differential driver.  Add exclusion.',   300, 250,False);

  S.GraphicallyInvalidate;
end;

{ ════════════════════════════════════════════════════════ MAIN ENTRY POINT ═══ }

procedure DesignSchematic;
var
  Workspace : IWorkspace;
  Project   : IProject;
  ProjDir   : string;
begin
  Workspace := GetWorkspace;
  if Workspace = nil then
  begin
    ShowMessage('ERROR: No workspace.' + #13#10 +
                'Open Altium Designer and create/open a PCB Project first.');
    Exit;
  end;

  Project := Workspace.DM_FocusedProject;
  if Project = nil then
  begin
    ShowMessage('ERROR: No project focused.' + #13#10 +
                '  File → New → Project → PCB Project' + #13#10 +
                'Save the project, then run this script again.');
    Exit;
  end;

  ProjDir := ExtractFileDir(Project.DM_ProjectFullPath);

  ShowMessage(
    '══════════════════════════════════════════════' + #13#10 +
    ' SMART CAMERA CARRIER — SCHEMATIC DESIGNER'     + #13#10 +
    '══════════════════════════════════════════════' + #13#10 +
    'Project: ' + Project.DM_ProjectFullPath         + #13#10 +
    'Output:  ' + ProjDir                            + #13#10 + #13#10 +
    'Creating 6 schematic sheets:' + #13#10 +
    '  SCH_TOP.SchDoc    — hierarchy root + net class summary'  + #13#10 +
    '  SCH_POWER.SchDoc  — USB-C input, buck, 3 LDOs, decoupling' + #13#10 +
    '  SCH_MCU.SchDoc    — STM32H743VIT6 + crystal + all decoupling' + #13#10 +
    '  SCH_SENSOR.SchDoc — OV5640 CSP + XCLK + SCCB level shifters' + #13#10 +
    '  SCH_USB.SchDoc    — ESD + USB3300 ULPI PHY + VBUS sense'  + #13#10 +
    '  SCH_IO.SchDoc     — SWD header + expansion + LED ring + UART' + #13#10 + #13#10 +
    'REQUIRED LIBRARIES (install before running):' + #13#10 +
    '  Miscellaneous Devices.IntLib   — Altium built-in' + #13#10 +
    '  Simulation Generic Components.IntLib — built-in' + #13#10 +
    '  SmartCam_Lib.SchLib — custom (see altium_library.md)' + #13#10 + #13#10 +
    'Click OK to start schematic generation.'
  );

  SchServer.ProcessControl.PreProcess(nil, '');

  try
    Build_Top(Project, ProjDir);
    ShowMessage('Sheet 1/6 complete: SCH_TOP');

    Build_Power(Project, ProjDir);
    ShowMessage('Sheet 2/6 complete: SCH_POWER');

    Build_MCU(Project, ProjDir);
    ShowMessage('Sheet 3/6 complete: SCH_MCU');

    Build_Sensor(Project, ProjDir);
    ShowMessage('Sheet 4/6 complete: SCH_SENSOR');

    Build_USB(Project, ProjDir);
    ShowMessage('Sheet 5/6 complete: SCH_USB');

    Build_IO(Project, ProjDir);
    ShowMessage('Sheet 6/6 complete: SCH_IO');

    Project.DM_SaveProject;

  finally
    SchServer.ProcessControl.PostProcess(nil, '');
  end;

  ShowMessage(
    '══════════════════════════════════════════════' + #13#10 +
    ' SCHEMATIC COMPLETE — ALL 6 SHEETS CREATED'     + #13#10 +
    '══════════════════════════════════════════════' + #13#10 + #13#10 +
    'NEXT STEPS:' + #13#10 +
    '1. Tools → Annotate Schematic (auto-number refdes).'          + #13#10 +
    '2. Re-link any components via Components panel (Nexar).'      + #13#10 +
    '3. Project → Compile → review ERC; add exclusions from Sheet 6.' + #13#10 +
    '4. Design → Update PCB (ECO) → validate + execute.'           + #13#10 +
    '5. Run altium_script.pas → SmartCameraSetup for PCB rules.'   + #13#10 +
    '6. Route per routing_plan.md (9 routing passes).'             + #13#10 + #13#10 +
    'Output files in: ' + ProjDir
  );
end;
