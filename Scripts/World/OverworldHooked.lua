dofile("$SURVIVAL_DATA/Scripts/game/worlds/Overworld.lua")
dofile("$CONTENT_DATA/Scripts/World/WorldDefinitions.lua")

OverworldHooked = class(Overworld)

function OverworldHooked:sv_e_spawnNewCharacter(params)
    SpawnNewCharacterInWorld(self, params)
end

function OverworldHooked:server_onDestroy()
    if sm.exists(self.sv.ambienceManager) then
		self.sv.ambienceManager:destroy()
		self.sv.ambienceManager = nil
	end
    BaseWorld.server_onDestroy( self )
end