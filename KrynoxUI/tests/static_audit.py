"""Dependency-free package integrity checks; not a substitute for Luau compiler/Lune."""
from collections import Counter
from pathlib import Path
import re
import sys
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]

def strip_comments_and_strings(source: str) -> str:
    output = []
    i = 0
    while i < len(source):
        if source.startswith("--", i):
            match = re.match(r"--(\[=*)\[", source[i:])
            if match:
                equals = match.group(1)[1:]
                close = "]" + "=" * len(equals) + "]"
                end = source.find(close, i + len(match.group(0)))
                i = len(source) if end < 0 else end + len(close)
            else:
                end = source.find("\n", i)
                i = len(source) if end < 0 else end + 1
            output.append(" ")
        elif source[i] in "'\"":
            quote = source[i]
            i += 1
            while i < len(source):
                if source[i] == "\\":
                    i += 2
                    continue
                if source[i] == quote:
                    i += 1
                    break
                i += 1
            output.append(" ")
        elif source[i] == "[":
            match = re.match(r"\[(=*)\[", source[i:])
            if match:
                close = "]" + match.group(1) + "]"
                end = source.find(close, i + len(match.group(0)))
                i = len(source) if end < 0 else end + len(close)
                output.append(" ")
            else:
                output.append(source[i])
                i += 1
        else:
            output.append(source[i])
            i += 1
    return "".join(output)

def check_blocks(path: Path) -> None:
    code = strip_comments_and_strings(path.read_text(encoding="utf-8"))
    tokens = list(re.finditer(r"[A-Za-z_][A-Za-z0-9_]*", code))
    stack = []
    pending_do = 0
    for match in tokens:
        token = match.group()
        line = code.count("\n", 0, match.start()) + 1
        if token in ("function", "if", "repeat"):
            stack.append((token, line))
        elif token in ("for", "while"):
            stack.append((token, line))
            pending_do += 1
        elif token == "do":
            if pending_do:
                pending_do -= 1
            else:
                stack.append((token, line))
        elif token == "end":
            if not stack or stack[-1][0] == "repeat":
                raise AssertionError(f"{path}:{line}: unexpected end")
            stack.pop()
        elif token == "until":
            if not stack or stack[-1][0] != "repeat":
                raise AssertionError(f"{path}:{line}: unexpected until")
            stack.pop()
    if stack:
        raise AssertionError(f"{path}:{stack[-1][1]}: unclosed {stack[-1][0]}")

scripts = sorted(p for p in ROOT.rglob("*") if p.suffix in (".lua", ".luau"))
for script in scripts:
    check_blocks(script)

bundle = (ROOT / "dist/KrynoxUI.lua").read_text(encoding="utf-8")
assert bundle == (ROOT / "src/KrynoxUI.lua").read_text(encoding="utf-8")
model = ET.parse(ROOT / "dist/KrynoxUI.rbxmx")
model_source = model.find(".//ProtectedString[@name='Source']")
assert model_source is not None and model_source.text == bundle
assert model.find(".//Item[@class='ModuleScript']") is not None
assert 'return "0.18.1-rc.1"' in bundle
assert "Window.OpenCommandPalette = Window.OpenSearch" not in bundle
assert "Window.CloseCommandPalette = Window.CloseSearch" not in bundle
assert "Section.AddSegmentedControl = addRadioGroup" not in bundle
assert "function Window:RegisterCommand" in bundle
assert "function Window:OpenCommandPalette" in bundle
assert "local function addSegmentedControl" in bundle
assert "function Window:CreateThemeManager" in bundle
assert "function Window:CreateConfigPanel" in bundle

assert "function Window:OnDestroy" in bundle
assert "columnRatio" in bundle
assert "Classic = {" in bundle

named = re.findall(r"^function (Window|Section|Tab|KrynoxUI)([:.])(\w+)\(", bundle, re.M)
duplicates = [item for item, count in Counter(named).items() if count > 1]
assert not duplicates, f"Duplicate named methods: {duplicates}"

print(f"PASS static block balance: {len(scripts)} Lua/Luau files")
print("PASS bundle/source/model synchronization")
print("PASS version, API wiring, and duplicate named method checks")
print("NOTE This is a structural check, not a Luau parser, analyzer, or runtime test.")
