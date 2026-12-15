# BTS Industrial Tycoon

**v0.1.0-alpha.2 · Compatible with BeamNG.drive 0.41 · Experimental prerelease**

[Download the installable mod ZIP](https://github.com/briandraganski/BTS-Industrial-Tycoon/releases/download/v0.1.0-alpha.2/BTS_IndustrialTycoon.zip) · [Release notes](https://github.com/briandraganski/BTS-Industrial-Tycoon/releases/tag/v0.1.0-alpha.2)

On BeamNG.drive 0.41.0.0 (build 332972), the HQ computer loaded, on-foot arrival worked and a D15 4WD purchase was saved. Resale and failure recovery were tested in simulations. Full progression remains unverified in-game. To upgrade, back up settings/btsIndustrial*.json and replace the previous mod ZIP with the new one while the game is closed.

This is a single-player mod for Industrial Site Freeroam. Build a small freight business with a stock Gavril D15 automatic and $5,000. The mod uses its own account, vehicle storage, HQ and job board. No third-party mods are required.

## First drive

1. Place the intact BTS_IndustrialTycoon.zip in the active BeamNG user folder under mods. Load Industrial Site in single-player Freeroam.
2. Choose a flat, clear parking spot. Face the intended spawn direction and leave at least 8 m free to the east. Pause and select **Set HQ Here**, then confirm. Reload Industrial Site.
3. Start on foot. Open **Pause > Industrial HQ Computer** and spawn the pickup.
4. Select **Freight Jobs** at HQ and choose a parcel. Follow GPS and stop inside the orange destination zone to collect payment. Open the board there for the next leg.

The factory, port, docks, tank farm and container yard use named spawn points in the installed map. A stop within 65 m of HQ or another stop is skipped. The HQ zone is 30 m. Other zones are 16 m. Outside a zone the board offers GPS directions.

## Progression

| Level | Requirement | Work | Reward |
| --- | --- | --- | --- |
| 1 | Starting rank | Parcels | $80 plus $0.20 per straight-line meter, 10 XP |
| 2 | 30 XP | Pickup freight | $160 plus $0.36 per straight-line meter, 15 XP |

Payouts round down to whole dollars. Both load types are virtual. The truck must stop at the destination. The garage and quick travel are unavailable during a run. Cancel from the board without a fee. Active contracts end on map exit. Earned funds, XP and completed deliveries persist.

### Dealership

Open Pause → Industrial HQ Computer → Dealership. Stop within 65 m of HQ and finish or cancel deliveries before trading. Confirm a purchase, then return to the garage to spawn it. Choose one of each configuration, subject to available cash. The D15 4WD costs $4,500, H15 Vanster $8,500, MD70 Box Truck $22,000 and T82 $45,000. All use the existing virtual freight system. No trailer or payout bonuses are included.

Store a purchased vehicle before selling it. Confirming a sale deletes its build and credits 70% of its original price. The free starter stays available.

After HQ setup, ordinary vehicle selection is restricted on this map. The garage can save a build, store it, reset it for free and return it to the bay. Fuel and damage are not persisted. This prototype is separate from native Career Mode.

## Profile and development

Back up the btsIndustrial*.json files in the active user settings folder before resetting. The Account file contains the ledger, progression and purchased builds. Garage contains the starter build. Home contains the HQ pose. With the game closed, moving only the Home file out of settings lets you choose a new location.

Use Python 3.11 or 3.12 and Node.js 22 or newer. From this folder run

~~~sh
python -m pip install -r requirements.txt
python garage_test.py
node pause.cjs
node jobs.cjs
python package.py
~~~

The package test loads the built ZIP into a simulated game environment. Run an in-game playthrough before promoting a build to stable. The source archive is not installable.

- src/scripts/btsindustrial initializes missing profile files and loads both Lua modules.
- src/lua/ge/extensions/btsindustrial handles HQ, ownership, garage and spawn restrictions.
- src/lua/ge/extensions/tycoonjobs defines destinations, tiers, GPS, delivery checks and payouts.
- src/ui/ui-vue/mods contains the two pause-menu panels.

## Planned beyond this prototype

Utility trailer contracts, box trucks, semi hauls, tanker work and terminal ownership are future progression stages. Dealerships, fuel charges, paid repairs, reputation and a company asset goal are still open design work.
