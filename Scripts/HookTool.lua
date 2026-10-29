---@class HookTool : ToolClass
HookTool = class()

local G_SCRIPT_HOOKED = false
local oldUuidNew = sm.uuid.new
function sm.uuid.new(...)
    if not G_SCRIPT_HOOKED then
        G_SCRIPT_HOOKED = true
        dofile("$CONTENT_26367051-0ca3-4e58-be11-7f5cd186264b/Scripts/InitialHook.lua")
    end

    return oldUuidNew(...)
end

function HookTool:client_onCreate()
    
end

function HookTool:client_onFixedUpdate()
end