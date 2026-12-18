-- WoW handles chat opening and focus. macOS can also deliver the F10
-- function character U+F70D (or DLE) as text when the field opens.
local function removeF10(box)
    local text = box:GetText()
    if issecretvalue and issecretvalue(text) then return end
    local f10 = string.char(239, 156, 141)
    if text:sub(-3) == f10 then
        box:SetText(text:sub(1, -4))
    elseif text:sub(-1) == string.char(16) then
        box:SetText(text:sub(1, -2))
    end
end
local key = "CTRL-SHIFT-F10"
local owner = CreateFrame("Frame")
owner:RegisterEvent("PLAYER_LOGIN")
owner:SetScript("OnEvent", function()
    local binding = GetBindingAction(key, true)
    if binding and binding ~= "" then
        print("WoWStimme: " .. key .. " belegt durch " .. binding)
        return
    end
    SetOverrideBinding(owner, true, key, "OPENCHAT")
    if GetBindingAction(key, true) == "OPENCHAT" then
        for i = 1, (NUM_CHAT_WINDOWS or 10) do
            local box = _G["ChatFrame" .. i .. "EditBox"]
            if box then box:HookScript("OnTextChanged", removeF10) end
        end
        print("WoWStimme bereit: " .. key .. " (OPENCHAT, F10-Filter)")
    else
        print("WoWStimme: Chat-Taste nicht verfügbar.")
    end
end)
