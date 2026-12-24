# SMC Project

ScriptNow UI controls for *Throw An Egg Into Space*:

- Perfect throws toggle (`State.autoPerfect`)
- Auto throw toggle (`Toss.canStart()` / `Toss.begin()`)
- Auto curl boost toggle (tracks each `CurlBubble` ID while benching)
- Auto 2x Pet Luck toggle (clicks each falling `PresentN` gift as it spawns)

## Loadstring

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Xenomorph9/SMCProject/main/SMCProject.lua"))()
```

Press Right Shift to hide or show the window. Each action has its own toggle.
