local _, AP = ...

-- Rows right under Auctionator's own Vendor and Auction lines on item tooltips, which stay as Auctionator writes them.
-- A section per source that has figures, its name followed by the age of its data:
-- Auctionator: the 14-day average of the daily prices, and Auctionator's last minimum buyout against it.
-- TSM, from the TSM desktop app: TSM's Market Value of the player's own Auction House and the same minimum buyout
-- against it; the region sale average, what items actually sell for, and the minimum buyout against that; the region
-- sale rate; on request also the 60-day historical price and the units sold per day. Combined, on request: the
-- addon's own Simple Market Value of both and the same minimum buyout against it. The region rows say so in their
-- labels, since they mix every ruleset and both factions. Every percentage, Now vs ..., starts from Auctionator's
-- latest minimum buyout, the price its Auction line shows, and each label names the figure it measures against. Each
-- row shows only with its figure and while its box on the Tooltip settings page is ticked, and a heading only over a
-- row that shows. Prices are for one item

-- Only the two player-facing tooltips get the block
local PLAYER_TOOLTIPS = { [GameTooltip] = true, [ItemRefTooltip] = true }

local function money(amount)
    return amount and GetMoneyString(amount, true)
end

-- Units sold per day: whole units with thousands separators from 10, one decimal from 1, three below, as finely as TSM
-- records it
local function units(amount)
    if not amount then return nil end
    if amount >= 10 then return BreakUpLargeNumbers(math.floor(amount + 0.5)) end
    return (amount >= 1 and "%.1f" or "%.3f"):format(amount)
end

-- How easily an item sells by TSM's sale rate: the lowest whole percent of each colour, best first; red below the last
local SALE_RATE_COLORS = {
    { 80, GREEN_FONT_COLOR },
    { 60, YELLOW_FONT_COLOR },
    { 40, ORANGE_FONT_COLOR },
}

-- "78%" for a sale rate of 0.779, green from 80%, yellow from 60%, orange from 40%, red below
local function share(rate)
    local pct = AP.Trend.SalePercent(rate)
    if not pct then return nil end
    local color = RED_FONT_COLOR
    for _, band in ipairs(SALE_RATE_COLORS) do
        if pct >= band[1] then
            color = band[2]
            break
        end
    end
    return color:WrapTextInColorCode(("%d%%"):format(pct))
end

-- When Auctionator last got a price for the key: to the minute once the addon saw it, otherwise in Auctionator's
-- whole scan days, "<1d" for a price from today
local function auctionatorAge(dbKey)
    if dbKey == nil then return nil end
    local seen = AP.Bridge.SeenTime(dbKey)
    if seen then return AP.Age(seen) end
    local days = AP.Bridge.PriceAge(dbKey)
    if days then return days == 0 and "<1d" or ("%dd"):format(days) end
    return nil
end

-- A source's sub-heading in gold, the colour of Auctionator's Vendor and Auction labels above it, the age of its data
-- after it in grey brackets: "Auctionator (13m)"
local function addHeading(tooltip, title, dataAge)
    if dataAge then title = title .. " " .. GRAY_FONT_COLOR:WrapTextInColorCode("(" .. dataAge .. ")") end
    GameTooltip_AddNormalLine(tooltip, title)
end

-- Rows sit one grid step in from their sub-heading, through the helpers' own leftOffset (SharedTooltipTemplates.lua)
local ROW_INDENT = 8

-- A source's rows, each a label, its setting key and its text, or nil where it has no figure. The ticked rows with a
-- figure go under the source's heading; the heading goes in only over at least one of them
local function addSection(tooltip, title, dataAge, rows)
    local db, shown = AP.DB(), {}
    for _, row in ipairs(rows) do
        if row[3] and db[row[2]] then shown[#shown + 1] = row end
    end
    if #shown == 0 then return end
    addHeading(tooltip, title, dataAge)
    for _, row in ipairs(shown) do
        GameTooltip_AddColoredDoubleLine(tooltip, row[1], row[3], HIGHLIGHT_FONT_COLOR, HIGHLIGHT_FONT_COLOR, false, ROW_INDENT)
    end
end

local function addBlock(tooltip, itemLink)
    local lastPrice, priceKey = AP.Bridge.AuctionPrice(itemLink)
    local average, days, averageKey = AP.Trend.AverageFor(itemLink)
    local marketValue, historical = AP.TSM.MarketValue(itemLink), AP.TSM.Historical(itemLink)
    local saleRate, soldPerDay, saleAverage = AP.TSM.SaleRate(itemLink), AP.TSM.SoldPerDay(itemLink), AP.TSM.SaleAverage(itemLink)
    local tsm = marketValue or historical or saleRate or soldPerDay or saleAverage
    if not (average or tsm) then return end

    local mode = AP.Trend.Mode()
    if average then
        addSection(tooltip, "Auctionator", auctionatorAge(priceKey or averageKey), {
            { "14-Day Average", "tooltipAverage", money(average) },
            { "Now vs Average", "tooltipAverageTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, average), mode, days, itemLink) },
        })
    end
    if tsm then
        local built = AP.TSM.BuiltTime()
        addSection(tooltip, "TSM", built and AP.Age(built), {
            { "Market Value", "tooltipMarketValue", money(marketValue) },
            { "Now vs Market Value", "tooltipMarketTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, marketValue), mode, nil, itemLink) },
            { "60-Day Historical", "tooltipHistorical", money(historical) },
            { "Region Sale Avg", "tooltipRegionSale", money(saleAverage) },
            { "Now vs Region Sale Avg", "tooltipRegionSaleTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, saleAverage), mode, nil, itemLink) },
            { "Region Sale Rate", "tooltipSaleRate", share(saleRate) },
            { "Region Sold per Day", "tooltipSoldPerDay", units(soldPerDay) },
        })
    end

    -- Only with TSM's figure, since without it the Simple Market Value is Auctionator's own average above; worked out
    -- only while one of its rows is ticked
    local db = AP.DB()
    if marketValue and (db.tooltipSimple or db.tooltipSimpleTrend) then
        local simple = AP.Trend.SimpleMarketValue(itemLink)
        addSection(tooltip, "Combined", nil, {
            { "Simple Market Value", "tooltipSimple", money(simple) },
            { "Now vs Simple Market Value", "tooltipSimpleTrend", AP.Trend.Colorize(AP.Trend.Percent(lastPrice, simple), mode, nil, itemLink) },
        })
    end

    -- Resize so the added lines render inside the tooltip frame
    tooltip:Show()
end

-- Right after Auctionator's own Vendor and Auction lines, in the same call that adds them, so other addons' tooltip
-- lines, such as Questie's or RestedXP's, never come between; also when Auctionator adds its lines later, once an
-- item's data has loaded. Only on a player tooltip that shows one item: Auctionator also prices every item of a
-- mail with several, on a tooltip that is no item tooltip
AP.Bridge.AfterPriceLines(function(tooltip, itemLink)
    if PLAYER_TOOLTIPS[tooltip] and tooltip:IsTooltipType(Enum.TooltipDataType.Item) then
        pcall(addBlock, tooltip, itemLink)
    end
end)
