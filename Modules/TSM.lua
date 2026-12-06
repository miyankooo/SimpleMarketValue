local addonName, AP = ...

-- TSM's figures for an item, read straight from the TSM desktop app's data file, so the TradeSkillMaster addon can be
-- disabled or load in any order. Three of the app's blocks:
-- - The Market Value of the player's own Auction House, filed by ruleset and faction, such as PvP-Alliance: TSM's
--   weighted 14-day average of the cheapest listings there (DBMarket). It is the TSM counterpart of Auctionator's
--   14-day average, and the market value the list percentages measure against wherever it exists.
-- - The 60-day average of that Market Value and the Market Value of TSM's latest scan alone, filed the same way
--   (DBHistorical, DBRecent).
-- - The region's sale figures, from the sales and purchases TSM users record (DBRegionSaleAvg, DBRegionSaleRate,
--   DBRegionSoldPerDay). The region is Forever in the player's region, every ruleset and both factions, hardcore
--   apart: TSM publishes sales per region only, so every sale figure is the region's, and says so in its label.
-- Never a single auction's price: that comes from Auctionator, which holds what the player saw in the Auction House.
-- AppData.lua hands each block to SimpleMarketValue_LoadTSMData, as TradeSkillMaster_AppHelper's own load of the same
-- file hands it to TSM (see Loading below). Each figure is nil without its block. Tags, keys, fields and packing as
-- TSM v4.15.12 reads them (LibTSMService AppHelper/AppHelper.lua and AuctionDB/AuctionDB.lua, LibTSMApp
-- Config/AuctionDBConfig.lua, LibTSMWoW Util/SessionInfo.lua)
AP.TSM = {}

-- ===== The blocks =====
local MARKET_TAG, HISTORICAL_TAG, RECENT_TAG = "AUCTIONDB_NON_COMMODITY_SCAN_STAT", "AUCTIONDB_NON_COMMODITY_HISTORICAL",
    "AUCTIONDB_NON_COMMODITY_DATA"
local SALE_TAG = "AUCTIONDB_REGION_SALE"

-- Forever's realm name in TSM's words: the ruleset (SessionInfo.lua)
local function rulesetName()
    local isActive, rule = C_GameRules.IsGameRuleActive, Enum.GameRule
    if isActive(rule.HardcoreRuleset) then return "Hardcore" end
    local roleplay, pvp = isActive(rule.RPRuleset), isActive(rule.PvPRuleset)
    if roleplay and pvp then return "Roleplay PvP" end
    if roleplay then return "Roleplay" end
    if pvp then return "PvP" end
    return "Normal"
end

-- The key the app files each block under for this character, as TSM matches it (AppHelper.lua): the realm blocks by
-- ruleset and faction, the region block by Forever-<region> or Forever-HC-<region>
local function realmKey() return rulesetName() .. "-" .. UnitFactionGroup("player") end
local KEYS = {
    [MARKET_TAG] = realmKey,
    [HISTORICAL_TAG] = realmKey,
    [RECENT_TAG] = realmKey,
    [SALE_TAG] = function()
        local hardcore = C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset)
        return (hardcore and "Forever-HC-" or "Forever-") .. GetCurrentRegionName()
    end,
}

-- Each tag's key in lower case, false where the client cannot say; and the blocks by tag, each { fields = field to
-- column, built = time(), body = its rows as text until the first lookup parses them into rows }
local keys, blocks = {}, {}

-- AppData.lua calls this once per block as select(2, ...).LoadData(tag, realmOrRegion, data), through the helper's
-- first file, so it is a global: add-ons share no tables. A block is kept as text and parsed at its first lookup, so
-- login pays only for a few string matches
function SimpleMarketValue_LoadTSMData(tag, realmOrRegion, data)
    local keyFor = KEYS[tag]
    if not keyFor or type(realmOrRegion) ~= "string" or type(data) ~= "string" then return end
    -- An error here would stop the rest of the file, so an unknown key only means no block matches
    if keys[tag] == nil then
        local ok, key = pcall(keyFor)
        keys[tag] = ok and type(key) == "string" and key:lower() or false
    end
    if realmOrRegion:lower() ~= keys[tag] then return end

    -- The payload reads return {downloadTime=...,fields={"itemString",...},data={{item,value,...},...}}
    local _, dataStart = data:find(",data={", 1, true)
    local fieldList = dataStart and data:sub(1, dataStart):match("fields={(.-)}")
    if not fieldList then return end
    -- itemString is the first field and the key of each row, so the nth field is the row's (n - 1)th value
    local fields, column = {}, 0
    for field in fieldList:gmatch('"([^"]+)"') do
        if column > 0 then fields[field] = column end
        column = column + 1
    end
    -- downloadTime is when TSM built the block, the time TSM's own "last updated" goes by (AuctionDB.lua)
    local built = tonumber(data:sub(1, dataStart):match("downloadTime=(%d+)"))
    blocks[tag] = { fields = fields, built = built, body = data:sub(dataStart + 1, -3) }
end

-- A block's rows by item string, "i:<itemID>" for a plain item. A variant such as i:259891::i1 also answers for its
-- base item, since the addon looks items up by item ID and TSM falls back to the base item
local function rows(block)
    if not block.rows then
        local parsed = {}
        for item, values in block.body:gmatch('{"?([^,"]+)"?,([^}]+)}') do
            local key = tonumber(item) and ("i:" .. item) or item
            local base = key:match("^i:%d+")
            if base and base ~= key and not parsed[base] then parsed[base] = values end
            parsed[key] = values
        end
        block.rows, block.body = parsed, nil
    end
    return block.rows
end

-- TSM packs each value in base 32 and cuts values over 6 digits in two, since tonumber only holds 32 bits
local function unpack32(packed)
    if #packed > 6 then
        local low, high = tonumber(packed:sub(-6), 32), tonumber(packed:sub(1, -7), 32)
        return low and high and low + high * 2 ^ 30 or 0
    end
    return tonumber(packed, 32) or 0
end

-- An item's field in a block; nil when missing or zero, as TSM's own lookup. A row is unpacked at its first lookup and
-- kept unpacked, as TSM does. Takes a link, an item string or an auction item key
local function value(tag, field, itemRef)
    local block = blocks[tag]
    local column = block and block.fields[field]
    local itemID = column and (type(itemRef) == "table" and itemRef.itemID
        or type(itemRef) == "string" and (itemRef:match("item:(%d+)") or itemRef:match("^i:(%d+)")))
    if not itemID then return nil end
    local all, key = rows(block), "i:" .. itemID
    local row = all[key]
    if type(row) == "string" then
        local values = { strsplit(",", row) }
        for index, packed in ipairs(values) do values[index] = unpack32(packed) end
        all[key], row = values, values
    end
    local amount = row and row[column]
    return amount and amount > 0 and amount or nil
end

-- ===== Figures =====
-- What the item lists for on the player's own Auction House, in copper (DBMarket)
function AP.TSM.MarketValue(itemRef)
    return value(MARKET_TAG, "marketValue", itemRef)
end

-- The 60-day average of the item's Market Value on the player's own Auction House, in copper (DBHistorical)
function AP.TSM.Historical(itemRef)
    return value(HISTORICAL_TAG, "historical", itemRef)
end

-- The Market Value of TSM's latest scan of the player's own Auction House alone, in copper (DBRecent)
function AP.TSM.Recent(itemRef)
    return value(RECENT_TAG, "marketValueRecent", itemRef)
end

-- What TSM users paid and received for the item across the region, in copper (DBRegionSaleAvg)
function AP.TSM.SaleAverage(itemRef)
    return value(SALE_TAG, "regionSale", itemRef)
end

-- The share of the item's auctions that sell across the region, from 0 to 1; the app writes it in thousandths
-- (DBRegionSaleRate)
function AP.TSM.SaleRate(itemRef)
    local permille = value(SALE_TAG, "regionSalePercent", itemRef)
    return permille and permille / 1000
end

-- Units of the item sold per day on an average Auction House of the region; the app writes it in thousandths
-- (DBRegionSoldPerDay, which TSM's own tooltip shows with three decimals)
function AP.TSM.SoldPerDay(itemRef)
    local thousandths = value(SALE_TAG, "regionSoldPerDay", itemRef)
    return thousandths and thousandths / 1000
end

-- Whether the app's data for the player's own Auction House is loaded, which TSM's Market Value needs
function AP.TSM.HasMarketValues()
    return blocks[MARKET_TAG] ~= nil and blocks[MARKET_TAG].fields.marketValue ~= nil
end

-- Whether the app's 60-day figures for the player's own Auction House are loaded
function AP.TSM.HasHistorical()
    return blocks[HISTORICAL_TAG] ~= nil and blocks[HISTORICAL_TAG].fields.historical ~= nil
end

-- Whether the app's data for this region carries sale rates, which deals need
function AP.TSM.HasSaleRates()
    return blocks[SALE_TAG] ~= nil and blocks[SALE_TAG].fields.regionSalePercent ~= nil
end

-- When TSM built its Market Values, else its region sale figures, as time(), every few hours or about daily. Not when
-- the app last synced, which says only that the app looked for news. nil without either
function AP.TSM.BuiltTime()
    local block = blocks[MARKET_TAG] or blocks[SALE_TAG]
    return block and block.built
end

-- ===== Parsing ahead =====
-- A block takes a few milliseconds to parse, so the first tooltip would pay for every block it reads at once. A few
-- seconds after login, once the login rush is over, each loaded block is parsed on a frame of its own; a lookup before
-- then parses its block itself
local PARSE_DELAY_SECONDS = 5

EventUtil.ContinueOnPlayerLogin(function()
    local pending = {}
    for _, block in pairs(blocks) do pending[#pending + 1] = block end
    local function parseNext()
        local block = table.remove(pending)
        if not block then return end
        rows(block)
        C_Timer.After(0, parseNext)
    end
    C_Timer.After(PARSE_DELAY_SECONDS, parseNext)
end)

-- ===== Loading =====
-- AppData.lua lives in TSM's AppHelper folder, which players without TSM do not have, and a toc line naming a missing
-- file raises a Lua warning at every login (seen in game on 2026-11-12). So the file is listed by a load-on-demand
-- helper shipped with the addon, SimpleMarketValue_TSM, loaded only where the AppHelper folder exists, enabled or not
local HELPER, APP_HELPER = "SimpleMarketValue_TSM", "TradeSkillMaster_AppHelper"

-- At this addon's own load, before login, so the data is there for the first tooltip and the welcome line; once, as
-- the client loads an add-on
EventUtil.ContinueOnAddOnLoaded(addonName, function()
    if C_AddOns.DoesAddOnExist(APP_HELPER) and C_AddOns.DoesAddOnExist(HELPER) then
        C_AddOns.LoadAddOn(HELPER)
    end
end)
