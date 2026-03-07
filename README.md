
# TradeGPT

TradeGPT is a small quality-of-life mod for Sid Meier's Civilization VI that automatically fills AI trade deals with Gold per Turn (GPT).

## Features
- Automatic GPT deal calculation
- Instant trade autofill when opening diplomacy
- Manual rebuild using `Space` hotkey
- Ignores deals containing non-gold items (resources, open borders, etc.)
- Lightweight UI mod, no gameplay changes

## Installation

1. Download the mod.

2. Extract the `TradeGPT` folder into `Sid Meier's Civilization VI/Mods/`
   ```
   Mods/
   └─ TradeGPT/
      ├─ TradeGPT.modinfo
      ├─ TradeGPT.xml
      ├─ TradeGPT.lua
      ├─ TradeGPT_Diplo.lua
      ├─ TradeGPT_Diplo_X1.lua
      └─ TradeGPT_Diplo_X2.lua
   ```

3. Start the game.

4. Open **Additional Content → Mods**.

5. Enable **TradeGPT**.

6. Start or load a game.

## Usage

When you open the **Make Deal** screen with an AI leader, TradeGPT automatically:

- detects the maximum **Gold per Turn (GPT)** the AI can offer
- calculates the value of the deal
- fills the trade window with the corresponding **GPT → Gold** exchange

After that, review the proposed deal, adjust it if necessary, and confirm the transaction.

If the trade window gets stuck or needs to be rebuilt, press **Space** to reset and refill the deal.

The GPT price is defined in `TradeGPT.lua` by the parameter:

GPT_PRICE = 21

**The mod does not send the deal automatically — it only fills the trade window, allowing the player to review or modify the offer.**

![TradeGPT Demo](TradeGPT.gif)

## Compatibility

- Works with Civilization VI (Base / Rise & Fall / Gathering Storm)

- May conflict with mods that replace DiplomacyActionView UI scripts

## License
MIT License

## Author
Developer: [AlexKlos](https://github.com/AlexKlos)