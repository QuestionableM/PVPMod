
--[[
---function MyGameScript.onChatCommand( self, params )
---	if params[1] == "/enable_client_toilet" then
---		self.settings.enable_client_toilet = params[2]
---	end
---end
]]

local G_CHAT_COMMANDS_HOOKED = false
local oldBindChatCommand = sm.game.bindChatCommand
function sm.game.bindChatCommand(command, params, callback, help)
    if not G_CHAT_COMMANDS_HOOKED then
        G_CHAT_COMMANDS_HOOKED = true
        oldBindChatCommand("/pvp", { { "bool", "enabled", false } }, "cl_onPvpChatCommand", "Enables the PVP")
    end

    return oldBindChatCommand(command, params, callback, help)
end