---@alias SMCommandArgumentType
---| '"int"'
---| '"bool"'
---| '"string"'
---| '"number"'

---@alias SMCommandArgument [SMCommandArgumentType, string, boolean]

---@class PVPCommand
---@field help string Short command description
---@field args SMCommandArgument[] Command arguments
---@field hostOnly boolean|nil Determines whether the command is accessible to host only
---@field clCallback function|nil Game client callback
---@field svCallback function|nil Game server callback
---@field wdCallback function|nil World server callback

g_playerIdToCommandPermission = {}

-- Command permission

local function GetPlayerFromId(id)
	for _, v in pairs(sm.player.getAllPlayers(true)) do
		if v.id == id then return v end
	end
end

function PVPCommandPermissionGameServerCallback(self, args, caller)
	if type(args) ~= "table" then return end

	local permission = args[1]
	local commandName = args[2]
	local targetId = tonumber(args[3])
	if targetId == nil then return end

	local target = GetPlayerFromId(targetId)
	if target == nil then return end

	local commandData = CommandList["/" .. commandName]
	if commandData == nil then return end

	if commandData.hostOnly then
		self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.PermissionHostCommand })
		return
	end

	local resultTag
	if permission == "allow" then
		if type(g_playerIdToCommandPermission[target.id]) ~= "table" then
			g_playerIdToCommandPermission[target.id] = {}
		end

		if commandName == "all" then -- allow all non-host commands
			for k, _ in pairs(CommandList) do
				g_playerIdToCommandPermission[target.id][k] = true
			end

			resultTag = LOCALIZATION_TAGS.AllPermissionsGranted
		else
			g_playerIdToCommandPermission[target.id]["/" .. commandName] = true
			resultTag = LOCALIZATION_TAGS.PermissionGranted
		end
	elseif permission == "disallow" then
		if commandName == "all" then -- disallow all non-host commands
			g_playerIdToCommandPermission[target.id] = {}
			resultTag = LOCALIZATION_TAGS.AllPermissionsRevoked
		elseif type(g_playerIdToCommandPermission[target.id]) == "table" then
			g_playerIdToCommandPermission[target.id]["/" .. commandName] = nil
			resultTag = LOCALIZATION_TAGS.PermissionRevoked
		end
	end

	local resultTagArgs
	if commandName ~= "all" then
		resultTagArgs = { commandName }
	end

	self.network:sendToClient(caller, "client_showMessage", { resultTag, resultTagArgs })
end

-- PVP Command server callback

function PVPCommandPVPGameServerCallback(self, args)
	if args[1] ~= nil then
		g_pvpEnabled = args[1] == true
	else
		g_pvpEnabled = not g_pvpEnabled
	end
end

-- Custom World command callbacks

---@param self PVPGame
---@param args string
function PVPCommandCustomWorldGameServerCallback(self, args)
	if #args ~= 1 then return end

	local worldContentPath = "$CONTENT_" .. args[1]
	local success, data = pcall(sm.json.open, worldContentPath .. "/description.json")
	if not success then return end

	local finalWorldFile = worldContentPath .. "/" .. data.name .. ".world"
	local success2, data2 = pcall(sm.json.open, finalWorldFile)
	if not success2 or type(data2.cellData) ~= "table" then return end

	local minX = 0
	local minY = 0
	local maxX = 0
	local maxY = 0

	for k, v in pairs(data2.cellData) do
		minX = math.min(v.x, minX)
		minY = math.min(v.y, minY)
		maxX = math.max(v.x, maxX)
		maxY = math.max(v.y, maxY)
	end

	if minX == 0 or minY == 0 or maxX == 0 or maxY == nil then
		-- Invalid world dimensions
		return
	end

	self.network:sendToServer("server_onCreateWorld", { world = finalWorldFile, minX = minX, minY = minY, maxX = maxX, maxY = maxY })
end

-- Weather command handler

local WeatherConditions = {
	rain = "Rain",
	thunder = "ThunderRain",
	clear = "Clear",
	cloudy = "Clouds01",
	drizzle = "Drizzle",
}

---@param self PVPGame
---@param args string[]
function PVPCommandWeatherGameServerCallback(self, args)
	local condition = WeatherConditions[string.lower(args[1])]
	print(condition, args)
	if condition then
		WeatherManager.Sv_StartCondition(condition)
		self.network:sendToClients("client_showMessage", "Weather: " .. args[1])
	end
end

-- Time command handlers

function PVPCommandSetTimeOfDay(self, timeOfDay)
	print("TIMEOFDAY")
	self.sv.time.timeOfDay = math.floor( self.sv.time.timeOfDay ) + sm.util.clamp( timeOfDay, 0.0, 0.9999 )
	sm.storage.save(STORAGE_CHANNEL_TIME, self.sv.time)

	self.network:setClientData({ time = self.sv.time })
	self.network:sendToClients("client_showMessage", { LOCALIZATION_TAGS.TimeOfDaySet, self.sv.time.timeOfDay })
end

function PVPCommandDayGameServerCallback(self)
	PVPCommandSetTimeOfDay(self, 0.5)
end

function PVPCommandNightGameServerCallback(self)
	PVPCommandSetTimeOfDay(self, 0.0)
end

function PVPCommandTimeOfDayGameServerCallback(self, args)
	PVPCommandSetTimeOfDay(self, args[1])
end

function PVPCommandTimeProgressGameServerCallback(self, args)
	if args[1] == nil then
		self.sv.time.timeProgress = not self.sv.time.timeProgress
	else
		self.sv.time.timeProgress = args[1] == true
	end

	sm.storage.save(STORAGE_CHANNEL_TIME, self.sv.time)
	print("TEST")
	
	self.network:setClientData({ time = self.sv.time })
	self.network:sendToClients("client_showMessage", { self.sv.time.timeProgress and LOCALIZATION_TAGS.TimeProgressEnabled or LOCALIZATION_TAGS.TimeProgressDisabled })
end



-- PVP Command handlers



---@type table<string, PVPCommand>
local CommandList = {
	["/permission"] = {
		help = "Allows you to give certain players permission to use the command",
		args = { { "string", "allow/disallow", false, { "allow", "disallow" } }, { "string", "command name without the slash", false }, { "int", "player id", false } },
		hostOnly = true,
		svCallback = PVPCommandPermissionGameServerCallback
	},
	["/pvp"] = {
		help = "Enables or disalbes the PVP mode",
		args = { { "bool", "", true } },
		hostOnly = true,
		svCallback = PVPCommandPVPGameServerCallback
	},
	["/customWorld"] = {
		help = "Creates a custom world",
		args = { { "string", "WorldPath", false } },
		hostOnly = true,
		svCallback = PVPCommandCustomWorldGameServerCallback
	},
	["/weather"] = {
		help = "Sets the weather condition",
		args = { { "string", "condition", false, { "rain", "thunder", "clear", "cloudy", "drizzle" } } },
		svCallback = PVPCommandWeatherGameServerCallback
	},
	["/day"] = {
		help = "Sets time of day to day",
		args = {},
		svCallback = PVPCommandDayGameServerCallback
	},
	["/night"] = {
		help = "Sets time of day to night",
		args = {},
		svCallback = PVPCommandNightGameServerCallback
	},
	["/timeofday"] = {
		help = "Sets the time of the day as a fraction (0.5=mid day)",
		args = { { "number", "timeOfDay", true } },
		svCallback = PVPCommandTimeOfDayGameServerCallback
	},
	["/timeprogress"] = {
		help = "Enables or disables time progress",
		args = { { "bool", "enabled", true } },
		svCallback = PVPCommandTimeProgressGameServerCallback
	}
}

---@param self PVPGame
---@param name string
---@param data PVPCommand
local function RegisterSinglePVPGameCommand(self, name, data)
	if data.hostOnly and not sm.isHost then
		return
	end

	sm.game.bindChatCommand(name, data.args, "client_onChatCommand", data.help)
end

---@param self PVPGame
function RegisterPVPGameCommands(self)
	for k, v in pairs(CommandList) do
		RegisterSinglePVPGameCommand(self, k, v)
	end
end

---@param self PVPGame
---@param args string[]
function HandleGameClientCallback(self, args)
	print("CLIENT", args)
	local commandName = args[1]
	local commandData = CommandList[commandName]
	print(commandData, type(commandData.svCallback))

	if commandData == nil then
		sm.gui.chatMessage("#ff0000ERROR#ffffff: Invalid command")
		return
	end

	print("CLIENT FUNCTION CALL")

	table.remove(args, 1)
	if type(commandData.clCallback) == "function" then
		if not commandData.clCallback(args) then
			return
		end
	end

	print("CLIENT FUNCTION CALL SUCCEEDED")

	if commandData.svCallback then
		print("SENDING CLIENT COMMAND TO SERVER")
		self.network:sendToServer("server_onChatCommand", { commandName, args })
	end
end

---@param self PVPGame
---@param args string[]
---@param caller Player
function HandleGameServerCallback(self, args, caller)
	local commandName = args[1]
	local commandData = CommandList[commandName]

	print("SERVER", commandName, commandData, caller)

	if commandData == nil then
		return
	end

	local isHostCaller = caller == sm.player.getHostPlayer()
	if commandData.hostOnly and not isHostCaller then
		self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.NoPermission })
		return
	end

	print("HOST CHECK PASSED")

	-- Check command permissions for everyone but the host
	if not isHostCaller then
		local callerPermissions = g_playerIdToCommandPermission[caller.id]
		if not callerPermissions or callerPermissions[commandName] ~= true then
			self.network:sendToClient(caller, "client_showMessage", { LOCALIZATION_TAGS.NoPermission })
			return
		end
	end

	print("PERMISSION CHECK PASSED")

	if type(commandData.svCallback) == "function" then
		if not commandData.svCallback(self, args[2], caller) then
			return
		end
	end

	print("SERVER FUNCTION CALL PASSED")

	if commandData.wdCallback then
		sm.event.sendToWorld(self.sv.saved.world, "sv_n_onChatCommand", { commandName, args[2], caller })
	end
end

---@param self PVPGame
---@param args string[]
function HandleWorldServerCallback(self, args)

end