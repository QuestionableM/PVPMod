dofile("$CONTENT_DATA/Scripts/World/CreativeBaseWorldHook.lua")

-- CUSTOM WORLD DEFINITIONS

local worldDimensions = {
    { minX = -8 , minY = -8 , maxX = 7 , maxY = 7  },
    { minX = -4 , minY = -4 , maxX = 3 , maxY = 3  },
    { minX = -16, minY = -16, maxX = 15, maxY = 15 }
}

for k, v in pairs(worldDimensions) do
    local className = "CustomWorld" .. math.abs(v.minX) .. math.abs(v.minY) .. math.abs(v.maxX) .. math.abs(v.maxY)

    _G[className] = class(CreativeBaseWorldHook)
    _G[className].terrainScript = "$GAME_DATA/Scripts/terrain/terrain_custom.lua"
    _G[className].enableSurface = true
    _G[className].enableAssets = true
    _G[className].enableClutter = true
    _G[className].enableNodes = true
    _G[className].enableCreations = true
    _G[className].enableHarvestables = true
    _G[className].enableKinematics = true
    _G[className].enableVoxelTerrain = true
    _G[className].cellMinX = v.minX
    _G[className].cellMaxX = v.maxX
    _G[className].cellMinY = v.minY
    _G[className].cellMaxY = v.maxY
    _G[className].isStatic = true
end

-- CREATIVE TERRAIN WORLD DEFINITIONS

local creativeWorldDimensions = {
    Small      = { minX = -7 , maxX = 6 , minY = -7 , maxY = 6  },
    Medium     = { minX = -15, maxX = 14, minY = -15, maxY = 14 },
    Large      = { minX = -32, maxX = 31, minY = -32, maxY = 31 },
    ExtraLarge = { minX = -64, maxX = 63, minY = -64, maxY = 63 }
}

for k, v in pairs(creativeWorldDimensions) do
    local className = "PVPCreativeTerrain" .. k

    for i = 1, 2 do
        if i == 2 then className = className .. "Static" end

        _G[className] = class(CreativeBaseWorldHook)
        _G[className].terrainScript = "$CONTENT_DATA/Scripts/Terrain/creative_terrain.lua"
        _G[className].enableSurface = true
        _G[className].enableAssets = true
        _G[className].enableClutter = true
        _G[className].enableNodes = true
        _G[className].enableCreations = false
        _G[className].enableHarvestables = true
        _G[className].enableKinematics = true
        _G[className].cellMinX = v.minX
        _G[className].cellMaxX = v.maxX
        _G[className].cellMinY = v.minY
        _G[className].cellMaxY = v.maxY
        _G[className].isStatic = (i == 2)
    end
end

-- HUB WORLD DEFINITION

HubWorld = class(CreativeBaseWorldHook)
HubWorld.terrainScript = "$CONTENT_DATA/Scripts/Terrain/terrain.lua"
HubWorld.cellMinX = -2
HubWorld.cellMaxX = 1
HubWorld.cellMinY = -2
HubWorld.cellMaxY = 1
HubWorld.worldBorder = true