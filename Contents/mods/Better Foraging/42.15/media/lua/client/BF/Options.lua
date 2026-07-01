local MODULE_ID = "EURY_FORAGING"
local BF = rawget(_G, MODULE_ID)
if not BF then
    BF = {}
    _G.EURY_FORAGING = BF
end
BF.MODULE_ID = MODULE_ID

local DEFAULT_COLOR = { r = 0.8, g = 0.8, b = 0.8, a = 1.0 }

BF.Options = {
    ArrowNearColor =  DEFAULT_COLOR,
    ArrowFarColor = DEFAULT_COLOR,
    OverrideIconScale = true,
    IconScale = 0.8,
}

local OPS = BF.Options

function OPS.getArrowNearColor()
    return OPS.ArrowNearColor
end

function OPS.getArrowFarColor()
    return OPS.ArrowFarColor
end

function OPS.shouldOverrideIconScale()
    return OPS.OverrideIconScale
end

function OPS.getIconScale()
    local zoom = OPS.IconScale
    if not OPS.shouldOverrideIconScale() then
        local player = getSpecificPlayer(0)
        local idx = 0
        if player and player.getPlayerNum then
            idx = player:getPlayerNum()
        end
        zoom = getCore():getZoom(idx)
    end
    return zoom
end

local function cloneColor(c)
    return { r=c.r, g=c.g, b=c.b, a=c.a }
end

local config = {
    ArrowNearColor =  nil,
    ArrowFarColor = nil,
    OverrideIconScale = nil,
    IconScale = nil,
}

local function applyOptions()
    local options = PZAPI.ModOptions:getOptions(MODULE_ID)

    if options then
        OPS.ArrowNearColor  = options:getOption("ArrowNearColor"):getValue()
        OPS.ArrowFarColor = options:getOption("ArrowFarColor"):getValue()
        OPS.OverrideIconScale = options:getOption("OverrideIconScale"):getValue()
        OPS.IconScale = options:getOption("IconScale"):getValue()
    else
        DebugLog.log(DebugType.General, "BF: Could not load saved settings.  Using defaults.")
    end
end

local function initConfig()
    local options = PZAPI.ModOptions:create(MODULE_ID, getTextOrNull("UI_BF_Options_header") or "Better Foraging")

    options:addDescription(getTextOrNull("UI_BF_Options_Arrow_header") or "Foraging Homing Arrows")

    local n = OPS.ArrowNearColor
    config.ArrowNearColor = options:addColorPicker(
        "ArrowNearColor",
        getTextOrNull("UI_BF_Options_ArrowNearColor") or "Near Colour",
        n.r, n.g, n.b, n.a,
        getTextOrNull("UI_BF_Options_ArrowNearColor_tooltip") or "Set the colour of the Foraging Arrow for objects that are near."
    )

    local f = OPS.ArrowFarColor
    config.ArrowFarColor = options:addColorPicker(
        "ArrowFarColor",
        getTextOrNull("UI_BF_Options_ArrowFarColor") or "Far Colour",
        f.r, f.g, f.b, f.a,
        getTextOrNull("UI_BF_Options_ArrowFarColor_tooltip") or "Set the colour of the Foraging Arrow for objects at a distance."
    )

    local function onClick_ResetArrowColor()
        -- Reset both near/far arrow colors back to DEFAULT_COLOR
        if config.ArrowNearColor and config.ArrowNearColor.setValue then
            config.ArrowNearColor:setValue(cloneColor(DEFAULT_COLOR))
        end

        if config.ArrowFarColor and config.ArrowFarColor.setValue then
            config.ArrowFarColor:setValue(cloneColor(DEFAULT_COLOR))
        end
    end

    options:addButton(
        "ResetArrowColor",
        getTextOrNull("UI_BF_Options_ResetArrowColor") or "Reset",
        getTextOrNull("UI_BF_Options_ResetArrowColor_tooltip") or "Reset Arrow Colour Values",
        onClick_ResetArrowColor
    )

    options:addDescription(getTextOrNull("UI_BF_Options_Icon_header") or "Foraging Icons")

    config.OverrideIconScale = options:addTickBox(
        "OverrideIconScale",
        getTextOrNull("UI_BF_Options_OverrideIconScale") or "Override Icon Scale",
        OPS.OverrideIconScale,
        getTextOrNull("UI_BF_Options_OverrideIconScale_tooltip") or "When Enabled will override Foraging Icon Scale with the value below - Smaller number means Bigger icons"
    )

    config.IconScale = options:addSlider(
        "IconScale",
        getTextOrNull("UI_BF_Options_IconScale") or "Icon Scale",
        0.05,
        2.0,
        0.05,
        OPS.IconScale,
        getTextOrNull("UI_BF_Options_IconScale_tooltip") or "Scale of Foraging Icons - Smaller number means Bigger icons"
    )

    options.apply = function ()
        applyOptions()
    end
end

initConfig()

Events.OnMainMenuEnter.Add(function()
    applyOptions()
end)

return BF