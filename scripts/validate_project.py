#!/usr/bin/env python3
"""
validate_project.py — Smart Camera Carrier design validator
Runs in CI (no Altium required). Checks:
  1. PrjPcb project file structure
  2. BOM CSV completeness
  3. Required schematic sheets referenced
  4. Design rules file completeness
  5. Required Altium scripts exist
  6. Bringup checklist sections present
"""

import sys, os, csv, re
from pathlib import Path

ROOT   = Path(__file__).resolve().parent.parent
ERRORS = []
WARNS  = []

def err(msg):  ERRORS.append(f"  ERROR: {msg}")
def warn(msg): WARNS.append(f"  WARN:  {msg}")
def ok(msg):   print(f"  OK:    {msg}")

# ── 1. PrjPcb structure ──────────────────────────────────────────────────────
print("\n[1] Checking smart_camera_carrier.PrjPcb ...")
prj = ROOT / "smart_camera_carrier.PrjPcb"
if not prj.exists():
    err("smart_camera_carrier.PrjPcb missing")
else:
    text = prj.read_text(errors="replace")
    for key in ["DocumentType=SCH", "DocumentType=PCB", "OutputType=BOM",
                "OutputType=Gerber", "OutputType=NCDrill"]:
        if key in text: ok(key)
        else:            warn(f"PrjPcb missing section: {key}")
    required_sheets = ["SCH_TOP.SchDoc", "SCH_MCU.SchDoc",
                       "SCH_POWER.SchDoc", "SCH_USB.SchDoc", "SCH_SENSOR.SchDoc"]
    for sheet in required_sheets:
        if sheet in text: ok(f"Sheet referenced: {sheet}")
        else:              warn(f"Sheet not in PrjPcb: {sheet}")

# ── 2. BOM CSV completeness ──────────────────────────────────────────────────
print("\n[2] Checking bom/BOM.csv ...")
bom = ROOT / "bom" / "BOM.csv"
if not bom.exists():
    err("bom/BOM.csv missing")
else:
    rows = list(csv.DictReader(bom.open()))
    if len(rows) < 5:
        err(f"BOM too short: only {len(rows)} rows")
    else:
        ok(f"BOM has {len(rows)} components")
    refs_found = {r.get("Ref","").split(",")[0].strip() for r in rows}
    for ref in ["U1","U2","U3","U4","U5","U6","J1","J2","D1","Y1"]:
        if ref in refs_found: ok(f"BOM ref present: {ref}")
        else:                  err(f"BOM missing ref: {ref}")
    # Check no empty MPN
    for r in rows:
        if not r.get("MPN","").strip() and r.get("Ref","").startswith("U"):
            warn(f"IC {r.get('Ref')} has no MPN")

# ── 3. Altium scripts exist ───────────────────────────────────────────────────
print("\n[3] Checking required Altium scripts ...")
scripts = {
    "scripts/bom_export.pas":      "BOM export",
    "scripts/drc_erc_check.pas":   "DRC/ERC check",
    "scripts/gerber_export.pas":   "Gerber export",
    "scripts/altium_script.pas":   "Master script",
    "scripts/create_schematic.pas":"Schematic creation",
}
for rel, label in scripts.items():
    p = ROOT / rel
    if p.exists(): ok(f"{label}: {rel}")
    else:           err(f"Missing script: {rel}")

# ── 4. Design rules completeness ──────────────────────────────────────────────
print("\n[4] Checking design_rules.txt ...")
drf = ROOT / "design_rules.txt"
if not drf.exists():
    err("design_rules.txt missing")
else:
    text = drf.read_text(errors="replace").lower()
    for kw in ["clearance","trace","via","drill","impedance","layer"]:
        if kw in text: ok(f"Rule keyword present: {kw}")
        else:           warn(f"design_rules.txt missing keyword: {kw}")

# ── 5. Bringup checklist sections ────────────────────────────────────────────
print("\n[5] Checking bringup_checklist.md sections ...")
bl = ROOT / "bringup_checklist.md"
if not bl.exists():
    err("bringup_checklist.md missing")
else:
    text = bl.read_text(errors="replace").lower()
    for sec in ["visual inspection","power","usb","stm32","ov5640","led"]:
        if sec in text: ok(f"Checklist section: '{sec}'")
        else:            warn(f"Checklist missing section: '{sec}'")

# ── 6. Fabrication output structure ──────────────────────────────────────────
print("\n[6] Checking fabrication notes in routing_plan.md ...")
rp = ROOT / "routing_plan.md"
if rp.exists():
    text = rp.read_text(errors="replace").lower()
    for kw in ["gerber","layer","impedance","stackup"]:
        if kw in text: ok(f"routing_plan.md mentions: {kw}")
        else:           warn(f"routing_plan.md missing: {kw}")

# ── Summary ───────────────────────────────────────────────────────────────────
print("\n" + "="*60)
print(f"WARNINGS : {len(WARNS)}")
print(f"ERRORS   : {len(ERRORS)}")
if WARNS:
    print("\nWarnings:")
    print("\n".join(WARNS))
if ERRORS:
    print("\nErrors (blocking):")
    print("\n".join(ERRORS))
    print("="*60)
    sys.exit(1)
print("\n  VALIDATION PASSED")
print("="*60)
