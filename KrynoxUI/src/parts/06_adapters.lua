local function managerFilesystem(root)
    root = tostring(root or "KrynoxUI")
    assert(root ~= "" and not root:find("..", 1, true) and root:sub(1, 1) ~= "/" and root:sub(1, 1) ~= "\\"
        and not root:find("//", 1, true) and root:sub(-1) ~= "/", "Invalid filesystem root")
    assert(root:match("^[%w_/%-]+$"), "Filesystem root may contain only letters, digits, underscore, dash and slash")
    local function safe(name)
        assert(type(name) == "string" and name:match("^[%w _%-]+$") and #name <= 48, "Invalid config name")
        return name
    end
    local function ensure()
        local isFolder = runtimeFunction("isfolder")
        local makeFolder = runtimeFunction("makefolder")
        if not makeFolder then
            if isFolder and isFolder(root) then return end
            error("makefolder is unavailable", 2)
        end
        local current = ""
        for segment in root:gmatch("[^/]+") do
            current = current == "" and segment or (current .. "/" .. segment)
            local exists = false
            if isFolder then
                local ok, result = pcall(isFolder, current)
                exists = ok and result == true
            end
            if not exists then
                local ok, err = pcall(makeFolder, current)
                if not ok then
                    local confirmed = false
                    if isFolder then
                        local checkOk, result = pcall(isFolder, current)
                        confirmed = checkOk and result == true
                    end
                    if not confirmed then error(err, 2) end
                end
            end
        end
    end
    local adapter = {
        Name = "Filesystem",
        Root = root,
        Ensure = ensure,
        ResolveAsset = function(path)
            assert(type(path) == "string", "Asset path must be a string")
            local getAsset = runtimeFunction("getcustomasset")
            if getAsset then
                local ok, asset = pcall(getAsset, path)
                if ok and type(asset) == "string" then return asset end
            end
            return path
        end,
        Write = function(name, data)
            local write = runtimeFunction("writefile")
            assert(write, "writefile is unavailable")
            assert(type(data) == "string", "Configuration payload must be a string")
            ensure(); write(root .. "/" .. safe(name) .. ".json", data)
        end,
        Read = function(name)
            local read = runtimeFunction("readfile")
            assert(read, "readfile is unavailable")
            return read(root .. "/" .. safe(name) .. ".json")
        end,
        Exists = function(name)
            local isFile = runtimeFunction("isfile")
            if not isFile then return nil end
            local path = root .. "/" .. safe(name) .. ".json"
            local ok, result = pcall(isFile, path)
            if not ok then error(result, 2) end
            return result == true
        end,
        List = function()
            local listFiles = runtimeFunction("listfiles")
            assert(listFiles, "listfiles is unavailable")
            ensure()

            local ok, paths = pcall(listFiles, root)
            if not ok then error(paths, 2) end
            assert(type(paths) == "table", "listfiles must return an array")

            local isFile = runtimeFunction("isfile")
            local found, names = {}, {}
            for _, item in ipairs(paths) do
                if type(item) == "string" then
                    local normalized = item:gsub("\\", "/")
                    local base = normalized:match("([^/]+)$")
                    local name = base and base:match("^(.-)%.json$")
                    if name and name ~= "" and not found[name] then
                        local candidate = root .. "/" .. name .. ".json"
                        local isConfig = true
                        if isFile then
                            local checkOk, result = pcall(isFile, candidate)
                            isConfig = checkOk and result == true
                        end
                        if isConfig then
                            local validName = pcall(safe, name)
                            if validName then
                                found[name] = true
                                names[#names + 1] = name
                            end
                        end
                    end
                end
            end
            table.sort(names, function(a, b) return a:lower() < b:lower() end)
            return names
        end,
        Delete = function(name)
            local deleteFile = runtimeFunction("delfile")
            assert(deleteFile, "delfile is unavailable")
            local path = root .. "/" .. safe(name) .. ".json"
            local isFile = runtimeFunction("isfile")
            if isFile then
                local checkOk, exists = pcall(isFile, path)
                if not checkOk then error(exists, 2) end
                if not exists then return true end
            end
            local ok, err = pcall(deleteFile, path)
            if not ok then error(err, 2) end
            return true
        end,
    }
    return adapter
end
KrynoxUI.CreateFilesystemAdapter = managerFilesystem
KrynoxUI.CreateUNCFilesystemAdapter = managerFilesystem

function KrynoxUI.CreatePotassiumAdapter(root)
    local adapter = managerFilesystem(root)
    adapter.Name = "Potassium"
    adapter.Copy = function(text)
        local writer = runtimeFunction("setclipboard") or runtimeFunction("toclipboard")
        if not writer then return false, "Potassium clipboard API is unavailable" end
        local ok, err = pcall(writer, tostring(text or ""))
        if not ok then return false, tostring(err) end
        return true
    end
    adapter.GetCapabilities = function()
        local names = {"readfile", "writefile", "appendfile", "listfiles", "makefolder",
            "isfile", "isfolder", "delfile", "getcustomasset", "setclipboard", "toclipboard"}
        local result = {}
        for _, name in ipairs(names) do result[name] = runtimeFunction(name) ~= nil end
        result.FolderSupport = result.makefolder or result.isfolder
        result.Filesystem = result.readfile and result.writefile and result.FolderSupport
        result.List = result.listfiles == true
        result.Delete = result.delfile == true
        result.Clipboard = result.setclipboard or result.toclipboard
        result.AssetResolver = result.getcustomasset == true
        return result
    end
    return adapter
end

function Window:CreatePotassiumConfigManager(root)
    assert(not self.dead, "Window is destroyed")
    local adapter = KrynoxUI.CreatePotassiumAdapter(root)
    local ok, err = pcall(adapter.Ensure)
    if not ok then return nil, tostring(err) end
    return KrynoxUI:CreateConfigManager(self, adapter), adapter
end
