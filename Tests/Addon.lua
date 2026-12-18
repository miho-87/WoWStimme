local frame, binding, calls = {}, "ACTIONBUTTON1", 0
function CreateFrame(kind) assert(kind == "Frame"); return frame end
function frame:RegisterEvent(event) assert(event == "PLAYER_LOGIN") end
function frame:SetScript(name, fn) self[name] = fn end
function GetBindingAction(key, overrides)
    assert(key == "CTRL-SHIFT-F10" and overrides)
    return binding
end
function SetOverrideBinding(owner, priority, key, action)
    assert(owner == frame and priority and key == "CTRL-SHIFT-F10")
    assert(action == "OPENCHAT")
    binding, calls = action, calls + 1
end
ChatFrame1EditBox = {}
function ChatFrame1EditBox:HookScript(name, fn) self[name] = fn end
function ChatFrame1EditBox:GetText() return self.text end
function ChatFrame1EditBox:SetText(text) self.text = text; self:OnTextChanged() end
dofile("AddOns/WoWStimme/WoWStimme.lua")
frame:OnEvent("PLAYER_LOGIN")
assert(calls == 0)
binding = ""
frame:OnEvent("PLAYER_LOGIN")
assert(calls == 1 and binding == "OPENCHAT")
print("OK")
local box = ChatFrame1EditBox
for _, text in ipairs({string.char(16), string.char(239, 156, 141)}) do
    box:SetText(text)
    assert(box.text == "")
    box:SetText("Für die Horde" .. text)
    assert(box.text == "Für die Horde")
end
for _, text in ipairs({"Ich bin da", "Ä", "!", "□", "Text" .. string.char(16) .. "Mitte"}) do
    box:SetText(text)
    assert(box.text == text)
end
print("F10 filter OK")
assert(not frame.OnUpdate and not box.OnEnterPressed)
print("No controller or Enter hooks")
