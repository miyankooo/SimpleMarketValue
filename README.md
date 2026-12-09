<img src="https://raw.githubusercontent.com/miyankooo/SimpleMarketValue/main/.github/icon.png" width="64" height="64" alt="">

# Simple Market Value

Use your Auctionator and TSM price data without shopping in their Auction House UI.

- **Reads** the prices Auctionator and the TSM desktop app store
- **Calculates** each item's 14-day market value itself
- **Shows** every auction price as a % of it, right in Blizzard's Auction House

## Why use it

- **Blizzard's Auction House stays your shop.** The % column sits in its search results, buy and sell lists.
- **Auctionator becomes a data source.** Its price history turns into a 14-day average, weighted like TSM's Market Value.
- **TSM without the TSM addon.** Reads the TSM desktop app's data directly, even with TradeSkillMaster disabled.
- **Deals jump out.** Cheap listings glow green.

## Features

### Relative column

- In Blizzard's auction lists and Auctionator's Shopping and Selling tabs
- Green is a good price, yellow fair, red poor
- Gray rests on fewer than 3 days of prices
- Sort by it in Auctionator's lists to find the cheapest listings

### Tooltips

- **Auctionator:** price age, 14-Day Average, Now vs Average
- **TSM (optional):** Market Value of your faction's Auction House, Now vs Market Value, Region Sale Avg, Now vs Region Sale Avg, Region Sale Rate
- Off by default: 60-Day Historical of your faction's Auction House, Region Sold per Day
- Region figures cover every ruleset and both factions, as TSM publishes sales per region only
- **Combined (optional):** Simple Market Value, a cautious price for selling quickly: TSM's Market Value moved halfway toward TSM's latest scan, or Auctionator's average where that is lower; and Now vs Simple Market Value
- Hide any line on the Tooltip settings page, such as the TSM lines TradeSkillMaster's own tooltip already shows

### Highlight Deals

- Deals glow green in Blizzard's and Auctionator's buy lists
- A deal is at least 20% below market value by default
- With TSM, a deal must also sell often: Region Sale Rate 60% for gear, 80% for other items by default
- The checkbox label counts the deals found

### Selling

- Items worth selling glow green in Auctionator's Selling tab
- **Sale Scan** refreshes the prices of everything in your bags in one click

### Full Scan

- One click on Auctionator's Shopping tab reads the lowest price of every item
- Progress shows on the button, such as Full Scan 42%
- Optional: read every listing for a TSM-style Market Value, the cheapest 15 to 30% of listings without outliers, averaged over the days with such a scan once an item has 3. Blizzard allows it once every 15 minutes.

## How the market value works

- Each day's lowest price from Auctionator
- Averaged over 14 days, newest days counting most, as TSM weighs its Market Value
- With TSM, lists and deals measure against TSM's Market Value of your faction's Auction House wherever it has one
- The Auction House settings page switches them to TSM's Region Sale Avg, the Simple Market Value or Auctionator's average alone

## Quick start

1. Open the Auction House
2. Click **Full Scan** on Auctionator's Shopping tab
3. Shop in Blizzard's or Auctionator's lists: green is a deal
4. Type `/smv` for settings, `/smv help` for commands

## Settings

Type `/smv` or pick Simple Market Value in the addon menu.

- Getting Started page: the first scan, reading prices, buying and selling, and setting up the TSM desktop app
- Hover any setting for what it does, with a worked example on the price sliders
- Good Buying Price, for gear and for other items
- Good Selling Price
- Minimum TSM Sale Rate, or ignore it
- Full Scan Reads Every Listing
- Tooltip page: show or hide each tooltip line
- Auction House page: what the Relative column measures against (TSM Market Value, TSM Region Sale Avg, Simple Market Value or Auctionator 14-Day Average), and on or off for the Relative column in Auctionator and in Blizzard's lists, Highlight Deals, the selling glow, Full Scan and Sale Scan

## Requirements

- **Auctionator**, which the CurseForge app installs with it
- **Optional:** the TSM desktop app and the TradeSkillMaster addon
  - Add your ruleset and faction in the app with Add Realm, such as EU - PvP (A), so it downloads that Auction House's data
  - TradeSkillMaster can stay disabled: Simple Market Value reads the app's data itself
  - New TSM data shows after a login or /reload
- The included Simple Market Value TSM helper loads only when TSM is installed
