--!nolint FunctionUnused
-- update, onClick and onIpc are entry points called by Noctalia, not this file.
-- Noctalia bar widget for MSI CoolerBoost.
--
-- Shows a propeller glyph in the bar. The glyph uses the palette's error
-- color when CoolerBoost is enabled and the normal text color when off.
-- Left click toggles CoolerBoost by running `sudo isw -b on/off`.
--
-- The widget also answers the "toggle" IPC event, so a niri keybind can call
-- the same toggle logic the widget uses:
--   noctalia msg plugin xodium/msi-coolerboost:coolerboost all toggle
--
-- The MSI EC drops the boost bit across suspend while /tmp survives, so the
-- widget detects a resume and re-applies the mode the state file records.

-- Mirrors isw's internal state: file present with content = ON, absent = OFF.
-- Lives in /tmp so the state resets with the hardware on reboot.
local STATE_FILE = "/tmp/isw_coolerboost"

-- Wall-clock gap between update() ticks that means the machine slept; ordinary
-- ticks are a second apart and an idle machine keeps ticking.
local RESUME_GAP_SECONDS = 10

-- Wall-clock seconds at the previous update() tick; nil until the first tick.
local lastTick = nil

-- Guards against overlapping isw runs (a toggle and a resume restore);
-- cleared by their runAsync callbacks.
local running = false

local function isOn()
  local contents = noctalia.readFile(STATE_FILE)
  return contents ~= nil and noctalia.string.trim(contents) ~= ""
end

local function render()
  local on = isOn()
  barWidget.setGlyph(on and "propeller" or "propeller-off")
  barWidget.setGlyphColor(on and "error" or "on_surface")
  barWidget.setTooltip("MSI CoolerBoost: " .. (on and "ON" or "OFF"))
end

local function notifyFailure(title, result)
  local message = noctalia.string.trim(result.stderr)
  if message == "" then
    message = "isw exited with code " .. result.exitCode
  end
  noctalia.notifyError(title, message)
end

local function toggle()
  if running then
    return
  end
  running = true

  local on = isOn()
  -- Run isw and update the mirrored state file in one shell command so the
  -- widget state stays in lock-step with the hardware command.
  local cmd
  if on then
    cmd = "sudo isw -b off && rm -f " .. STATE_FILE
  else
    cmd = "sudo isw -b on && echo on > " .. STATE_FILE
  end

  local accepted = noctalia.runAsync(cmd, function(result)
    running = false
    if result.exitCode == 0 then
      noctalia.notify(
        "CoolerBoost " .. (on and "OFF" or "ON"),
        on and "Fan boost disabled" or "Fan boost enabled"
      )
    else
      notifyFailure("CoolerBoost failed to toggle", result)
    end
    render()
  end)
  if not accepted then
    running = false
    noctalia.notifyError("CoolerBoost failed to toggle", "could not run the isw command")
  end
end

-- Re-applies the boost bit after a resume, silently: the mode was already on,
-- so only a failure is worth reporting.
local function restore()
  if running or not isOn() then
    return
  end
  running = true

  local accepted = noctalia.runAsync("sudo isw -b on", function(result)
    running = false
    if result.exitCode ~= 0 then
      notifyFailure("CoolerBoost failed to restore", result)
    end
  end)
  if not accepted then
    running = false
    noctalia.notifyError("CoolerBoost failed to restore", "could not run the isw command")
  end
end

function update()
  noctalia.setUpdateInterval(1000)

  local previous = lastTick
  lastTick = os.time()
  if previous ~= nil and lastTick - previous > RESUME_GAP_SECONDS then
    restore()
  end

  render()
end

function onClick()
  toggle()
end

function onIpc(event, _payload)
  if event == "toggle" then
    toggle()
  end
end
