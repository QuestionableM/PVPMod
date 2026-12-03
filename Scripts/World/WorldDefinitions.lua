---@param self WorldClass
function SpawnNewCharacterInWorld(self, params)
    local player = params.player
    if type(player) ~= "Player" or not sm.exists(player) then
        return
    end

    local spawnRayBegin = sm.vec3.new(params.x, params.y, 1024)
    local spawnRayEnd = sm.vec3.new(params.x, params.y, -1024)

    local oldCharacter = player.character
    if not sm.exists(oldCharacter) then
        oldCharacter = nil
    end

    local success, result = sm.physics.spherecast(spawnRayBegin, spawnRayEnd, 0.3, oldCharacter)
    local pos
    if success then
        pos = sm.vec3.lerp( spawnRayBegin, spawnRayEnd, result.fraction ) + sm.vec3.new(0, 0, 0.4)
    else
        pos = sm.vec3.new(params.x, params.y, 100)
    end

    player:setCharacter(sm.character.createCharacter(player, self.world, pos))
    g_worldDestructionQueueStopped = nil
end