"""Optional Lua 5.4 compatibility checks (Linux liblua5.4). Not a Luau or Roblox runtime."""
from pathlib import Path
import re, ctypes, ctypes.util, tempfile
ROOT=Path(__file__).resolve().parents[1]
lib=ctypes.CDLL(ctypes.util.find_library('lua5.4') or 'liblua5.4.so.0')
lib.luaL_newstate.restype=ctypes.c_void_p
lib.luaL_openlibs.argtypes=[ctypes.c_void_p]
lib.luaL_loadbufferx.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_size_t,ctypes.c_char_p,ctypes.c_char_p];lib.luaL_loadbufferx.restype=ctypes.c_int
lib.lua_pcallk.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int,ctypes.c_longlong,ctypes.c_void_p];lib.lua_pcallk.restype=ctypes.c_int
lib.lua_tolstring.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_void_p];lib.lua_tolstring.restype=ctypes.c_char_p
lib.lua_close.argtypes=[ctypes.c_void_p]
pattern=r'\b([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\s*(\.\.|[+%*/-])=\s*([^\n]+?)(?=\s+end\s*(?:$|;)|\n|$)'
def translate(source):
    return re.sub(pattern,lambda m:f'{m[1]} = {m[1]} {m[2]} ({m[3].strip()})',source,flags=re.M)
def evaluate(code,name,execute=False):
    L=lib.luaL_newstate();lib.luaL_openlibs(L)
    try:
        b=code.encode();status=lib.luaL_loadbufferx(L,b,len(b),name.encode(),b't')
        if not status and execute:status=lib.lua_pcallk(L,0,0,0,0,None)
        if status:raise RuntimeError(lib.lua_tolstring(L,-1,None).decode())
    finally:lib.lua_close(L)
with tempfile.TemporaryDirectory() as tmp:
    for name in ['KrynoxUI.lua','KrynoxUI_Demo.lua','KrynoxUI_Starter.lua']:
        source=translate((ROOT/'dist'/name).read_text())
        evaluate(source,name); print('PASS Lua 5.4 compatibility compile:',name,flush=True)
        (Path(tmp)/name).write_text(source)
    def quote(path):return '"'+str(path).replace('\\','\\\\').replace('"','\\"')+'"'
    fixture='KRYNOX_BUNDLE='+quote(Path(tmp)/'KrynoxUI.lua')+'\nKRYNOX_EXAMPLE='+quote(ROOT/'examples/Obsidian.lua')+'\n'+(ROOT/'tests/LogicMock.lua').read_text()
    evaluate(fixture,'LogicMock',True)
