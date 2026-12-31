-- Messages: fills in the player's warning texts, and the text box that edits them on the options pages.
local _, ns = ...

local maxLetters = 80

-- Replaces {name} with its value. {NAME} gives the value in capitals, and unknown names stay as typed.
function ns.FormatMessage(message, values)
    return (message:gsub("{(%a+)}", function(name)
        local value = values[name:lower()]
        if value == nil then return nil end
        return name == name:upper() and tostring(value):upper() or tostring(value)
    end))
end

-- A row on an options page with a label and a text box. The template is in Messages.xml.
GalsHunterToolsMessageControlMixin = CreateFromMixins(SettingsControlMixin)
local control = GalsHunterToolsMessageControlMixin

function control:OnLoad()
    SettingsControlMixin.OnLoad(self)
    local box = CreateFrame("EditBox", nil, self, "InputBoxTemplate")
    self.EditBox = box
    box:SetAutoFocus(false)
    box:SetMaxLetters(maxLetters)
    box:SetHeight(22)
    box:SetPoint("LEFT", self, "CENTER", -72, 0)
    box:SetPoint("RIGHT", self, "RIGHT", -35, 0)
    -- Leaving the box saves, so Escape puts the saved text back first.
    box:SetScript("OnEscapePressed", function()
        self:SetValue(self:GetSetting():GetValue())
        box:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", function()
        box:ClearFocus()
        local options = self.data.options
        ns.Alert("test", options.severity, ns.FormatMessage(self:GetSetting():GetValue(), options.preview))
    end)
    box:HookScript("OnEditFocusLost", function() self:Save() end)
    box:SetScript("OnEnter", function() self.Tooltip:OnEnter() end)
    box:SetScript("OnLeave", function() self.Tooltip:OnLeave() end)
end

function control:Init(initializer)
    SettingsControlMixin.Init(self, initializer)
    self:SetValue(self:GetSetting():GetValue())
    self:EvaluateState()
    self:SetSmartNavCursorAnchor(self.EditBox)
end

function control:Release()
    self.EditBox:ClearFocus() -- rows are reused, so save before this one shows another setting
    SettingsControlMixin.Release(self)
end

function control:SetValue(value)
    self.EditBox:SetText(value)
    self.EditBox:SetCursorPosition(0) -- long texts show their start
end

function control:Save()
    if not self.data then return end
    local setting = self:GetSetting()
    local text = strtrim(self.EditBox:GetText())
    if text == "" then text = setting:GetDefaultValue() end
    setting:SetValue(text) -- also puts the saved text back in the box
end
