local TAG = "TradeGPT"
local GPT_PRICE = 21

local g_ctx = nil
local g_uiIdleHooked = false
local g_lastOtherID = nil

local function Log(s)
  print(TAG .. ": " .. tostring(s))
end

local function ClearDeal(pDeal)
  if pDeal == nil then
    return
  end

  local ids = {}

  for item in pDeal:Items() do
    ids[#ids + 1] = item:GetID()
  end

  for i = 1, #ids do
    pDeal:RemoveItemByID(ids[i])
  end
end

local function ClearWorkingDeals(otherID)
  local localID = Game.GetLocalPlayer()

  if localID == -1 or otherID == nil or otherID == -1 then
    return
  end

  local pIn = DealManager.GetWorkingDeal(DealDirection.INCOMING, localID, otherID)
  local pOut = DealManager.GetWorkingDeal(DealDirection.OUTGOING, localID, otherID)

  ClearDeal(pIn)
  ClearDeal(pOut)
end

local function GetPlayerGold(pid)
  local gold = 0
  local p = Players[pid]

  if p and p.GetTreasury then
    local treasury = p:GetTreasury()

    if treasury then
      if treasury.GetGoldBalance then
        gold = treasury:GetGoldBalance()
      elseif treasury.GetGold then
        gold = treasury:GetGold()
      end
    end
  end

  if type(gold) ~= "number" then
    gold = 0
  end

  return math.floor(gold)
end

local function FindMaxGPT(otherID, localID)
  local possible = DealManager.GetPossibleDealItems(otherID, localID, DealItemTypes.GOLD)

  if possible == nil then
    return 0, 0, false
  end

  local bestMax = 0
  local bestDur = 0
  local sawLump = false

  for _, entry in ipairs(possible) do
    if entry and entry.IsValid then
      local amount = entry.MaxAmount or 0
      local duration = entry.Duration or 0

      if duration == 0 and amount > 0 then
        sawLump = true
      end

      if duration > 0 and amount > bestMax then
        bestMax = amount
        bestDur = duration
      end
    end
  end

  return bestMax, bestDur, sawLump
end

local function FireDealUpdated(otherID)
  if not LuaEvents or not LuaEvents.DiploPopup_DealUpdated then
    return
  end

  local action = 3

  if type(DealProposalAction) == "table" and DealProposalAction.ADJUSTED ~= nil then
    action = DealProposalAction.ADJUSTED
  end

  LuaEvents.DiploPopup_DealUpdated(otherID, action, "")
end

local function StopUIIdle()
  if g_uiIdleHooked and Events and Events.UIIdle then
    Events.UIIdle.Remove(TradeGPT_UIIdle_Tick)
  end

  g_uiIdleHooked = false
end

local function ResetState()
  g_ctx = nil
  StopUIIdle()
end

local function EnsureUIIdle()
  if g_uiIdleHooked then
    return
  end

  if Events and Events.UIIdle then
    Events.UIIdle.Add(TradeGPT_UIIdle_Tick)
    g_uiIdleHooked = true
  end
end

local function DealHasNonGoldItems(pDeal)
  if pDeal == nil then
    return false
  end

  for item in pDeal:Items() do
    local itemType = item:GetType()

    if itemType ~= nil and itemType ~= DealItemTypes.GOLD then
      return true
    end
  end

  return false
end

local function ShouldSkipBecauseNonGoldInWorkingDeal(otherID)
  local localID = Game.GetLocalPlayer()

  if localID == -1 or otherID == nil or otherID == -1 then
    return true
  end

  local pIn = DealManager.GetWorkingDeal(DealDirection.INCOMING, localID, otherID)
  local pOut = DealManager.GetWorkingDeal(DealDirection.OUTGOING, localID, otherID)

  if DealHasNonGoldItems(pIn) or DealHasNonGoldItems(pOut) then
    return true
  end

  return false
end

local function ShouldAutofill(otherID)
  local localID = Game.GetLocalPlayer()

  if localID == -1 then
    return false
  end

  if otherID == nil or otherID == -1 then
    return false
  end

  if PlayerConfigurations[otherID] and PlayerConfigurations[otherID]:IsHuman() then
    return false
  end

  return true
end

local function ApplyAutofill(otherID)
  local localID = Game.GetLocalPlayer()

  if localID == -1 or otherID == nil or otherID == -1 then
    return false, "bad_ids"
  end

  local pIn = DealManager.GetWorkingDeal(DealDirection.INCOMING, localID, otherID)

  if pIn == nil then
    return false, "IN=nil"
  end

  ClearDeal(pIn)

  local maxGPT, dur, sawLump = FindMaxGPT(otherID, localID)

  if maxGPT <= 0 then
    if sawLump then
      return false, "no_gpt_but_saw_lump"
    end

    return false, "no_gpt"
  end

  if dur <= 0 then
    dur = 30
  end

  local budget = GetPlayerGold(localID)
  local gpt = math.min(maxGPT, math.floor(budget / GPT_PRICE))

  if gpt < 1 then
    FireDealUpdated(otherID)
    return true, "not_enough_gold"
  end

  local gold = gpt * GPT_PRICE

  local itGPT = pIn:AddItemOfType(DealItemTypes.GOLD, otherID)
  itGPT:SetDuration(dur)
  itGPT:SetAmount(gpt)

  local itPay = pIn:AddItemOfType(DealItemTypes.GOLD, localID)
  itPay:SetDuration(0)
  itPay:SetAmount(gold)

  FireDealUpdated(otherID)

  return true, "ok"
end

function TradeGPT_UIIdle_Tick()
  if g_ctx == nil then
    ResetState()
    return
  end

  local otherID = g_ctx.otherID
  g_ctx.tries = g_ctx.tries + 1

  if not ShouldAutofill(otherID) then
    ResetState()
    return
  end

  if not g_ctx.force and ShouldSkipBecauseNonGoldInWorkingDeal(otherID) then
    ResetState()
    return
  end

  ClearWorkingDeals(otherID)

  local ok, reason = ApplyAutofill(otherID)

  if ok and reason == "ok" then
    ResetState()
    return
  end

  if g_ctx.tries >= g_ctx.maxTries then
    ResetState()
    return
  end

  if reason ~= "no_gpt_but_saw_lump" and reason ~= "IN=nil" then
    ResetState()
    return
  end
end

local function StartAutofillWithRetry(otherID, force)
  ResetState()
  g_lastOtherID = otherID

  if not ShouldAutofill(otherID) then
    return
  end

  if not force and ShouldSkipBecauseNonGoldInWorkingDeal(otherID) then
    return
  end

  ClearWorkingDeals(otherID)

  local ok, reason = ApplyAutofill(otherID)

  if ok and reason == "ok" then
    return
  end

  if reason == "no_gpt_but_saw_lump" or reason == "IN=nil" then
    g_ctx = {
      otherID = otherID,
      tries = 0,
      maxTries = 12,
      force = force
    }

    EnsureUIIdle()
  end
end

local function ForceRebuildCurrentDeal()
  local otherID = g_lastOtherID

  if otherID == nil or otherID == -1 then
    return
  end

  Log("ForceRebuildCurrentDeal otherID=" .. tostring(otherID))

  ResetState()
  ClearWorkingDeals(otherID)
  StartAutofillWithRetry(otherID, true)
end

local function OnShowMakeDeal(otherID)
  Log("OnShowMakeDeal otherID=" .. tostring(otherID))
  StartAutofillWithRetry(otherID, false)
end

local function Initialize()
  Log("Initialize")

  ExposedMembers.TradeGPT = ExposedMembers.TradeGPT or {}
  ExposedMembers.TradeGPT.ForceRebuildCurrentDeal = ForceRebuildCurrentDeal

  if LuaEvents and LuaEvents.DiploPopup_ShowMakeDeal then
    LuaEvents.DiploPopup_ShowMakeDeal.Add(OnShowMakeDeal)
  end
end

Initialize()
