dofile( "$SURVIVAL_DATA/Scripts/game/managers/UnitManager.lua" )
dofile( "$GAME_DATA/Scripts/game/managers/KinematicManager.lua" )
dofile( "$SURVIVAL_DATA/Scripts/game/managers/WorldManager.lua" )
dofile("$CONTENT_DATA/Scripts/PVPRespawnManager.lua")

---@class PVPGame : GameClass
---@field sv table
PVPGame = class( nil )

function PVPGame:server_onCreate()
    self.sv = {}
	self.sv.saved = self.storage:load()
    if self.sv.saved == nil then
		self.sv.saved = {}
		self.sv.saved.world = sm.world.createWorld( "$CONTENT_DATA/Scripts/World.lua", "World" )
		self.storage:save( self.sv.saved )
	end

    g_kinematicManager = KinematicManager()
	g_kinematicManager:sv_onCreate()

    g_unitManager = UnitManager()
	g_unitManager:sv_onCreate( nil, { aggroCreations = true } )

    g_beaconManager = BeaconManager()
	g_beaconManager:sv_onCreate()

    g_respawnManager = RespawnManager()
	g_respawnManager:sv_onCreate( self.sv.saved.world )

    WorldManager.Sv_OnCreate()

    self:loadCraftingRecipes()
end

function PVPGame:client_onCreate()
    if not sm.isHost then
		self:loadCraftingRecipes()
	end

    sm.game.bindChatCommand("/customWorld", { { "string", "WorldPath", false } }, "client_onChatCommand", "Creates a custom world")
    sm.game.bindChatCommand("/pvp", { { "bool", "Enabled", true } }, "client_onChatCommand", "Enables or disables the PVP")

    self.cl = {}

    WorldManager.Cl_OnCreate()
    self.cl.renderManager = sm.clientScriptableObject.createScriptableObject( sm.uuid.new( "54563daa-dd25-4f43-9e49-7e58bd59f66a" ) )

    if g_respawnManager == nil then
		assert( not sm.isHost )
		g_respawnManager = RespawnManager()
	end
	g_respawnManager:cl_onCreate()

    if g_unitManager == nil then
		assert( not sm.isHost )
		g_unitManager = UnitManager()
	end

    if g_beaconManager == nil then
		assert( not sm.isHost )
		g_beaconManager = BeaconManager()
	end
	g_beaconManager:cl_onCreate()

    g_radioTransmitter = sm.effect.createEffect( "Radio - Transmitter" )
	g_radioTransmitter:setWorldAny()
	g_boomboxTransmitter = sm.effect.createEffect( "Boombox - Transmitter" )
	g_boomboxTransmitter:setWorldAny()

    self.cl.compassEnabled = sm.game.getSettingBoolean( "CompassHud" )
	g_compassHud = sm.gui.createCompassHudGui()
	assert(g_compassHud)
	self:cl_compassHudEnable( self.cl.compassEnabled )
end

function PVPGame:loadCraftingRecipes()
	local recipeSets = sm.json.open( "$SURVIVAL_DATA/CraftingRecipes/craftbot/craftbot.json" )
	recipeSets.sawtable = "$SURVIVAL_DATA/CraftingRecipes/sawtable.json"
	recipeSets.portablecrafter = "$SURVIVAL_DATA/CraftingRecipes/portablecrafter.json"
	LoadCraftingRecipes( recipeSets )
end

function PVPGame:client_onFixedUpdate(dt)
    local compassSetting = sm.game.getSettingBoolean( "CompassHud" )
	if self.cl.compassEnabled ~= compassSetting then
		self.cl.compassEnabled = compassSetting
		self:cl_compassHudEnable( self.cl.compassEnabled )
	end
end

function PVPGame:cl_compassHudEnable(enable)
	if enable == true then
		g_compassHud:open()
	else
		g_compassHud:close()
	end
end

function PVPGame:server_onFixedUpdate(dt)
    g_unitManager:sv_onFixedUpdate()

    if g_respawnManager then
		g_respawnManager:sv_onFixedUpdate()
	end
end

function PVPGame:server_onCreateWorld(data)
    if self.sv.saved.world then
        self.sv.saved.world:destroy()
    end

    local className = "CustomWorld" .. math.abs( data.minX ) .. math.abs( data.minY ) .. math.abs( data.maxX ) .. math.abs( data.maxY )
    self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/CustomWorld.lua", className, { worldFile = data.world })
    self.storage:save(self.sv.saved)

    -- Move all players to the new world
    for k, v in pairs(sm.player.getAllPlayers()) do
        local newChar = sm.character.createCharacter(v, self.sv.saved.world, sm.vec3.new(0, 0, 64), 0, 0, true)
        v:setCharacter(newChar)
    end
end

function PVPGame:sv_e_respawn(params)
    local spawnPoint = sm.vec3.new(0, 0, 64)

    if params.player.character and sm.exists( params.player.character ) then
		g_respawnManager:sv_requestRespawnCharacter( spawnPoint, params.player )
	else
		if not sm.exists( self.sv.saved.world ) then
			sm.world.loadWorld( self.sv.saved.world )
		end
		self.sv.saved.world:loadCell( math.floor( spawnPoint.x/64 ), math.floor( spawnPoint.y/64 ), params.player, "sv_createNewPlayer" )
	end
end

function PVPGame:sv_loadedRespawnCell(world, x, y, player)
    g_respawnManager:sv_respawnCharacter( player, world )
end

function PVPGame.sv_createNewPlayer( self, world, x, y, player )
	local params = { player = player, x = x, y = y }
	sm.event.sendToWorld( self.sv.saved.world, "sv_spawnNewCharacter", params )
end

function PVPGame:client_onChatCommand(args)
    if args[1] == "/customWorld" then
        local worldContentPath = "$CONTENT_" .. args[2]
        local success, data = pcall(sm.json.open, worldContentPath .. "/description.json")
        if not success then
            return
        end

        local finalWorldFile = worldContentPath .. "/" .. data.name .. ".world"
        local success2, data2 = pcall(sm.json.open, finalWorldFile)
        if not success2 then
            return
        end

        local minX = 0
        local minY = 0
        local maxX = 0
        local maxY = 0

        for k, v in pairs(data2.cellData) do
            minX = math.min( v.x, minX )
            minY = math.min( v.y, minY )
            maxX = math.max( v.x, maxX )
            maxY = math.max( v.y, maxY )
        end

        if sm.json.fileExists(finalWorldFile) then
            self.network:sendToServer("server_onCreateWorld", { world = finalWorldFile, minX = minX, minY = minY, maxX = maxX, maxY = maxY })
        end
    elseif args[1] == "/pvp" then
        if args[2] ~= nil then
            self.sv.pvpEnabled = args[2]
        else
            self.sv.pvpEnabled = not self.sv.pvpEnabled
        end
    end
end

function PVPGame:server_onPlayerJoined(player, isNewPlayer)
    if isNewPlayer then
        if not sm.exists( self.sv.saved.world ) then
            sm.world.loadWorld( self.sv.saved.world )
        end
        self.sv.saved.world:loadCell( 0, 0, player, "sv_createPlayerCharacter" )
    end
end

function PVPGame:sv_createPlayerCharacter(world, x, y, player, params)
    local character = sm.character.createCharacter( player, world, sm.vec3.new( 32, 32, 5 ), 0, 0 )
	player:setCharacter( character )
end