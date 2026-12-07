"""Assemble the readable Luau bundle and a Roblox-importable ModuleScript model."""
from hashlib import sha256
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
parts = sorted((ROOT / "src/parts").glob("[0-9][0-9]_*.lua"))
if not parts or parts[-1].name != "99_export.lua":
    raise SystemExit("Expected 99_export.lua to be the final unit")
chunks = []
for part in parts:
    source = part.read_text(encoding="utf-8").rstrip()
    if not source:
        raise SystemExit(f"Empty source unit: {part}")
    chunks.append(f"\n-- ===== SOURCE UNIT: {part.name} =====\n{source}\n")
bundle = "".join(chunks)
if not bundle.rstrip().endswith("return KrynoxUI"):
    raise SystemExit("Missing library return")
dist = ROOT / "dist"
dist.mkdir(exist_ok=True)
for path in [dist / "KrynoxUI.lua", ROOT / "src/KrynoxUI.lua"]:
    path.write_bytes(bundle.encode())
model = ET.Element("roblox", version="4")
module = ET.SubElement(model, "Item", {"class": "ModuleScript", "referent": "RBX0"})
properties = ET.SubElement(module, "Properties")
ET.SubElement(properties, "string", name="Name").text = "KrynoxUI"
ET.SubElement(properties, "ProtectedString", name="Source").text = bundle
ET.ElementTree(model).write(dist / "KrynoxUI.rbxmx", encoding="utf-8", xml_declaration=False)
print(f"{len(parts)} source units · {len(bundle.splitlines())} lines · SHA256 {sha256(bundle.encode()).hexdigest()}")

# Standalone local previews; no remote code or gameplay dependencies.
for filename, factory in [("KrynoxUI_Demo.lua", "examples/Obsidian.lua"), ("KrynoxUI_Starter.lua", "templates/KrynoxUI_Template.lua")]:
    body = (ROOT / factory).read_text(encoding="utf-8")
    (dist / filename).write_text("-- Generated from the library and factory. Do not edit directly.\nlocal UI = (function()\n" + bundle + "\nend)()\nlocal create = (function()\n" + body + "\nend)()\nreturn create(UI)\n", encoding="utf-8")
