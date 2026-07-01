require "Foraging/ISBaseIcon"
local BF = require("BF/Options")
local OPS = BF.Options

----------------------------------------------------------
-- Helpers
----------------------------------------------------------

local function Clamp01(v)
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

-- Get effective config for this icon (global + optional per-icon override)
function BF.getArrowConfig(self)
    -- Per-icon configs:
    --   self.worldMarkerConfig = { nearColor = {...}, ... }
    if self.worldMarkerConfig then
        return self.worldMarkerConfig
    end
    return {
        -- Colour near the player (bright / obvious)
        nearColor = OPS.getArrowNearColor(),

        -- Colour at max distance (darker / quieter)
        farColor  = OPS.getArrowFarColor(),

        -- Optional pulsing:
        --   0.0 = OFF (no pulse)
        --   >0  = ON  (max strength near player, fades with distance)
        pulseStrength  = 0.0,  -- default: no pulsing
        pulseFrequency = 1.5,  -- pulses per second when enabled

        -- Clamp alpha to this range
        minAlpha = 0.10,
        maxAlpha = 1.00,
    }
end

----------------------------------------------------------
-- 1) Add visual updater
----------------------------------------------------------

if not ISBaseIcon.updateWorldMarkerVisual then
    --- Update the homing arrow colour/alpha based on distance and optional pulse.
    function ISBaseIcon:updateWorldMarkerVisual()
        local marker = self.worldMarker
        if not marker then return end

        local cfg = BF.getArrowConfig(self)

        -- Normalised distance [0,1]
        local dist    = self.distanceToPlayer or 0
        local maxDist = self.maxRadius or self.viewDistance or 1
        if maxDist <= 0 then maxDist = 1 end
        local t = Clamp01(dist / maxDist)

        -- Lerp colour
        local nc = cfg.nearColor
        local fc = cfg.farColor

        local r = nc.r + (fc.r - nc.r) * t
        local g = nc.g + (fc.g - nc.g) * t
        local b = nc.b + (fc.b - nc.b) * t

        -- Lerp alpha
        local nearAlpha = nc.a
        local farAlpha  = fc.a
        local baseAlpha = nearAlpha + (farAlpha - nearAlpha) * t
        local alpha     = baseAlpha

        -- Optional pulse (OFF by default: pulseStrength = 0)
        local pulseStrength  = cfg.pulseStrength
        local pulseFrequency = cfg.pulseFrequency
        if pulseStrength and pulseStrength > 0 then
            local gameTime = getGameTime and getGameTime() or nil
            if gameTime then
                local dt = gameTime:getRealworldSecondsSinceLastUpdate() or 0.0
                self.worldMarkerPulseTime = (self.worldMarkerPulseTime or 0.0) + dt

                local strength = pulseStrength * (1 - t) -- stronger when close
                local pulse    = math.sin(self.worldMarkerPulseTime * 6.2831853 * pulseFrequency)

                local pulseFactor = 1.0 + strength * pulse
                alpha = baseAlpha * pulseFactor
            end
        end

        -- Clamp alpha
        local minA = cfg.minAlpha
        local maxA = cfg.maxAlpha

        if alpha < minA then alpha = minA end
        if alpha > maxA then alpha = maxA end

        marker:setR(r)
        marker:setG(g)
        marker:setB(b)
        marker:setA(alpha)
    end
end

----------------------------------------------------------
-- 2) Patch addWorldMarker
----------------------------------------------------------

if not ISBaseIcon._BC_Forage_Original_addWorldMarker then
    ISBaseIcon._BC_Forage_Original_addWorldMarker = ISBaseIcon.addWorldMarker

    function ISBaseIcon:addWorldMarker(...)
        -- Call vanilla implementation to create the marker
        ISBaseIcon._BC_Forage_Original_addWorldMarker(self, ...)

        -- First visual sync right after creation
        if self.worldMarker and self.updateWorldMarkerVisual then
            self:updateWorldMarkerVisual()
        end
    end
end

----------------------------------------------------------
-- 3) Patch updateWorldMarker
----------------------------------------------------------

if not ISBaseIcon._BC_Forage_Original_updateWorldMarker then
    ISBaseIcon._BC_Forage_Original_updateWorldMarker = ISBaseIcon.updateWorldMarker

    function ISBaseIcon:updateWorldMarker(...)
        -- Vanilla behaviour (create/remove marker, position, iso marker, etc.)
        ISBaseIcon._BC_Forage_Original_updateWorldMarker(self, ...)

        -- Apply our visual logic whenever a marker exists
        if self.worldMarker and self.updateWorldMarkerVisual then
            self:updateWorldMarkerVisual()
        end
    end
end

local BF_old_updateZoom = ISBaseIcon.updateZoom

function ISBaseIcon:updateZoom()
    -- Vanilla still calculates zoom — keep it if you want to inspect it
    BF_old_updateZoom(self)

    -- Force pin zoom to a fixed value
    self.zoom = OPS.getIconScale()   -- ← this is the key line

    -- If you ever want to scale icons globally:
    -- self.zoom = 1.0 / BF_Settings.PinScale
end