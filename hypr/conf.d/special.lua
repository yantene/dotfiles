-- Special workspace slots (Super-U / I / O / P)
--
-- 各キーに special workspace を 1 つずつ割り当てる。
--   Super + <key>         : その special の表示を切り替える
--   Super + SHIFT + <key> : フォーカス中の窓をその special へ送る
-- app を持つスロットは、窓が無ければアプリを起動し、開いたところで表示する (run-or-raise)。
-- アプリの窓は起動経路 (autostart 含む) によらずウィンドウルールでそのスロットへ送る。

local mainMod = "SUPER"

local slots = {
  { key = "U", name = "u" },
  { key = "I", name = "claude", app = { class = "com.anthropic.Claude", cmd = "claude-desktop --password-store=gnome-libsecret" } },
  { key = "O", name = "journal", app = { class = "journalite", cmd = "journalite --ozone-platform-hint=auto" } },
  { key = "P", name = "vault", app = { class = "Bitwarden", cmd = "bitwarden-desktop" } },
}

-- 起動を頼んだスロット。窓が開いたら表示する
local pending = {}

local function toggle(slot)
  return function()
    local app = slot.app
    if app and not hl.get_windows({ class = app.class })[1] then
      pending[app.class] = slot
      hl.exec_cmd(app.cmd)
      return
    end
    hl.dispatch(hl.dsp.workspace.toggle_special(slot.name))
  end
end

hl.on("window.open", function(win)
  local slot = win and pending[win.class]
  if not slot then
    return
  end
  pending[win.class] = nil

  -- 既に表示中なら閉じてしまわないよう、そのときは切り替えない
  local active = hl.get_active_special_workspace()
  if not (active and active.name == "special:" .. slot.name) then
    hl.dispatch(hl.dsp.workspace.toggle_special(slot.name))
  end
  hl.dispatch(hl.dsp.focus({ window = win }))
end)

for _, slot in ipairs(slots) do
  local target = "special:" .. slot.name

  if slot.app then
    hl.window_rule({
      match = { class = "^(" .. slot.app.class .. ")$" },
      workspace = target .. " silent",
    })
  end

  hl.bind(mainMod .. " + " .. slot.key, toggle(slot),
    { description = "Toggle special workspace " .. slot.name })
  hl.bind(mainMod .. " + SHIFT + " .. slot.key, hl.dsp.window.move({ workspace = target }),
    { description = "Move to special workspace " .. slot.name })
end

-- special は外側の余白を大きく取り、下の作業の上に浮いた「パネル」に見せる。
-- looknfeel.lua の smart gaps (窓 1 枚なら余白・枠・角丸なし) より後に読むので、こちらで上書きする。
hl.workspace_rule({ workspace = "s[true]", gaps_out = { top = 60, right = 200, bottom = 60, left = 200 }, no_border = false, no_rounding = false })

hl.config({
  -- special を開いている間、後ろの作業を暗く沈める (既定は 0.2)
  decoration = { dim_special = 0.4 },
  -- special を開いたまま別のワークスペースへ移ったら閉じる
  binds = { hide_special_on_workspace_change = true },
})
