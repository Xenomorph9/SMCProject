# SMC Project

ScriptNow UI controls for *Throw An Egg Into Space*:

- Perfect throws toggle (`State.autoPerfect`)
- Auto throw toggle (`Toss.canStart()` / `Toss.begin()`)
- Auto curl boost toggle (tracks each `CurlBubble` ID while benching)
- Auto upgrade curl toggle (auto-buys Bench/curl stall upgrades while affordable)
- Bypass level locks toggle (tries bench upgrades even when the `LEVEL n` strength gate is active)
- Auto Toss pass unlock (the native Auto Toss gate reads client data — the toggle keeps `AutoTossPass=1` armed against server syncs)
- Auto 2x Pet Luck toggle (polls visible `PresentN` gifts and fires the button's `InputBegan` handler with a synthetic click)
- Anti AFK toggle (nudges `VirtualUser` input on `LocalPlayer.Idled` to beat the 20-minute idle kick)

## Loadstring

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Xenomorph9/SMCProject/main/SMCProject.lua"))()
```

Press Right Shift to hide or show the window. Each action has its own toggle.
