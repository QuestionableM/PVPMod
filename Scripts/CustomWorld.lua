dofile( "$GAME_DATA/Scripts/game/worlds/CreativeBaseWorld.lua")

local worldDimensions = {
    { cellMinX = -8, cellMinY = -8, cellMaxX = 7, cellMaxY = 7 },
    { cellMinX = -16, cellMinY = -16, cellMaxX = 15, cellMaxY = 15 }
}

for k, v in pairs(worldDimensions) do
    local className = "CustomWorld" .. math.abs(v.cellMinX) .. math.abs(v.cellMinY) .. math.abs(v.cellMaxX) .. math.abs(v.cellMaxY)

    _G[className] = class(CreativeBaseWorld)
    _G[className].terrainScript = "$GAME_DATA/Scripts/terrain/terrain_custom.lua"
    _G[className].enableSurface = true
    _G[className].enableAssets = true
    _G[className].enableClutter = true
    _G[className].enableNodes = true
    _G[className].enableCreations = true
    _G[className].enableHarvestables = true
    _G[className].enableKinematics = true
    _G[className].enableVoxelTerrain = true
    _G[className].cellMinX = v.cellMinX
    _G[className].cellMaxX = v.cellMaxX
    _G[className].cellMinY = v.cellMinY
    _G[className].cellMaxY = v.cellMaxY
end

HubWorld = class(CreativeBaseWorld)
HubWorld.terrainScript = "$CONTENT_DATA/Scripts/terrain.lua"
HubWorld.cellMinX = -2
HubWorld.cellMaxX = 1
HubWorld.cellMinY = -2
HubWorld.cellMaxY = 1
HubWorld.worldBorder = true