include("DiplomacyActionView_Expansion1")

local TradeGPT_Base_OnInputHandler = OnInputHandler

function OnInputHandler(input)
  if input ~= nil then
    local msg = input:GetMessageType()
    local key = input:GetKey()

    if msg == KeyEvents.KeyUp and key == Keys.VK_SPACE then
      local api = ExposedMembers and ExposedMembers.TradeGPT

      if api and api.ForceRebuildCurrentDeal then
        api.ForceRebuildCurrentDeal()
        return true
      end
    end
  end

  if TradeGPT_Base_OnInputHandler then
    return TradeGPT_Base_OnInputHandler(input)
  end

  return false
end

if ContextPtr and ContextPtr.SetInputHandler then
  ContextPtr:SetInputHandler(OnInputHandler, true)
end
