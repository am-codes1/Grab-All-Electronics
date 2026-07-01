--#region TESTS
--[[
  1. SOLVED: What if only one item exist? No need for this mod; check if #GAE.FoundItems == 1
  2. SOLVED: What if items are stacked? Only "Grab Grab/Half/Grab All" should show up, right?
]]
--#endregion

-- Can be found in `Distributions.lua` under `inventorymale` and `inventoryfemale`
local GAE = {
  ValidTypes  = {
    WristWatch_Right_DigitalBlack = true,
    WristWatch_Left_DigitalBlack  = true,
    WristWatch_Right_DigitalRed   = true,
    WristWatch_Left_DigitalRed    = true,
    WristWatch_Right_DigitalDress = true,
    WristWatch_Left_DigitalDress  = true,
    WalkieTalkie1                 = true,
    WalkieTalkie2                 = true,
    WalkieTalkie3                 = true,
    WalkieTalkie4                 = true,
    WalkieTalkie5                 = true,
    WalkieTalkieMakeShift         = true,
    Camera                        = true,
    CameraDisposable              = true,
    CameraExpensive               = true,
    Earbuds                       = true,
    Headphones                    = true,
    Handtorch                     = true,
    -- B42 "Outfit" zombies
    Pager                         = true,
    VideoGame                     = true,
    Calculator                    = true,
    CDPlayer                      = true,
    CordlessPhone                 = true,
    PenLight                      = true,
  },
  ItemsSelectedCount  = 0,
  ItemsFound          = {},
  isSingleItemStacked = false
}

local function getKeys(t)
  if type(t) ~= "table" then return nil end

  local keys  = {}
  for k, _  in pairs(t) do
    keys[#keys + 1] = k
  end

  return keys
end

function GAE.validateSelection(items)
  local isContainer         = not items[1].items
  local isInPlayerInventory = not isContainer and items[1].items[1]:isInPlayerInventory()

  if isContainer or isInPlayerInventory then return false end

  local isValidElectronic   = false
  local testItem            = nil
  local type                = ""
  GAE.ItemsSelectedCount    = 0

  for i, v in ipairs(items) do
    testItem            = v.items[1]
    type                = testItem:getType()
    isValidElectronic   = GAE.ValidTypes[type]

    if not isValidElectronic then
      return false
    end

    GAE.ItemsSelectedCount = GAE.ItemsSelectedCount + (v.count - 1)
  end

  return true
end

function GAE.grabAllElectronics(playerNum)
  GAE.ItemsFound  = {}
  -- The primary container the player is interacting with.
  -- Will at least be FLoor.
  local worldLoot = getPlayerLoot(playerNum)

  -- All containers the player is within reach of, including Floor
  -- local containers      = worldLoot.children -- B41
  local containers      = worldLoot.backpacks

  if containers then
    local allLoot = nil
    local item    = nil
    local type    = ""
    local stack   = {}

    for k, v in pairs(containers) do
      allLoot  = v.inventory:getItems()

      for i = 0, allLoot:size() - 1 do
        item  = allLoot:get(i)
        type  = item:getType()

        if GAE.ValidTypes[type] then
          local count = #GAE.ItemsFound + 1
          GAE.ItemsFound[count] = item

          if not stack[k] then
            stack[k] = {}
          end

          stack[k][type]  = ""
        end
      end
    end

    local c                   = getKeys(stack)
    local singleItemStacked  = c and #c == 1

    if singleItemStacked then
      local k = getKeys(stack[c[1]])

      singleItemStacked  = k and #k == 1
    end

    GAE.isSingleItemStacked = singleItemStacked
  end
end

local function OnFillInventoryObjectContextMenu(playerNum, context, items)
  -- make sure only items of valid types are selected
	if not GAE.validateSelection(items) then
    return
  end
  -- grab all valid items
  GAE.grabAllElectronics(playerNum)
  -- no need for this mod if only one item found
  if #GAE.ItemsFound < 2 then return end
  -- no need for this mod if all valid items were already selected
  if #GAE.ItemsFound == GAE.ItemsSelectedCount then return end
  -- no need for this mod if single stacked item
  if GAE.isSingleItemStacked then return end
  -- check which context menu option to put ours after
  local grab        = getText("ContextMenu_Grab")
  local grabAll     = getText("ContextMenu_Grab_all")
  local prevOption  = context:getOptionFromName(grab) and grab or grabAll
  -- add our context menu option
  context:insertOptionAfter(
    prevOption,
    getText("ContextMenu_GAE_GrabAllElectronics"),
    GAE.ItemsFound, -- "target" is actually param1
    ISInventoryPaneContextMenu.onGrabItems,
    playerNum -- "param1" is actually "param2"
  )
end

Events.OnFillInventoryObjectContextMenu.Add(OnFillInventoryObjectContextMenu)