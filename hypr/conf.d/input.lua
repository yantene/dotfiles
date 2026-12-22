-- See https://wiki.hypr.land/Configuring/Basics/Variables/ for more
hl.config({
  input = {
    kb_layout = "us",
    kb_variant = "",
    kb_model = "",
    kb_options = "",
    kb_rules = "",

    follow_mouse = 1,

    touchpad = {
      natural_scroll = true,
      clickfinger_behavior = true,
    },

    sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.
  },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
-- 4 本指の上下スワイプ: special workspace (conf.d/special.lua) を開け閉めする。
-- 下へのスワイプで Super-U の special を開き、上へのスワイプで開いている special を (どのスロットでも) 閉じる。
-- 既に開いている / 閉じているときは何もしない (toggle にすると逆の動きになってしまうため)。
local function special_name(workspace)
  return workspace and workspace.name:gsub("^special:", "")
end

local function open_special(name)
  return function(ev)
    if ev and ev.cancelled then
      return
    end
    if special_name(hl.get_active_special_workspace()) ~= name then
      hl.dispatch(hl.dsp.workspace.toggle_special(name))
    end
  end
end

local function close_special(ev)
  if ev and ev.cancelled then
    return
  end
  local name = special_name(hl.get_active_special_workspace())
  if name then
    hl.dispatch(hl.dsp.workspace.toggle_special(name))
  end
end

hl.gesture({ fingers = 4, direction = "down", action = open_special("u") })
hl.gesture({ fingers = 4, direction = "up", action = close_special })

-- 4 本指の左右スワイプ: 戻る / 進む。
-- マウスのサイドボタン (275 = 戻る, 276 = 進む) を送る。ブラウザやファイラは履歴の移動として扱い、
-- 履歴を持たないアプリ (ターミナルなど) は無視する。
-- 向きは natural_scroll に合わせ、右へのスワイプを「戻る」にしている。
local function send_side_button(button)
  return function(ev)
    if ev and ev.cancelled then
      return
    end
    hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = "mouse:" .. button }))
  end
end

hl.gesture({ fingers = 4, direction = "right", action = send_side_button(275) })
hl.gesture({ fingers = 4, direction = "left", action = send_side_button(276) })

-- 3 本指の上下スワイプ: フローティング <=> タイル <=> フルスクリーン を 1 段ずつ移る。
-- 上へのスワイプでフルスクリーン側へ、下へのスワイプでフローティング側へ進み、端では止まる。
-- タイルから浮かせた窓は、そのままだとタイルのときと同じ大きさ・位置に残って見分けがつかない。
-- モニタの 75% に縮めて中央へ寄せ、浮いたことが一目でわかるようにする。
local function float_out(window)
  local monitor = window.monitor or hl.get_monitor_at_cursor()
  if not monitor then
    return
  end

  hl.dispatch(hl.dsp.window.resize({
    x = math.floor(monitor.width / monitor.scale * 0.75),
    y = math.floor(monitor.height / monitor.scale * 0.75),
    relative = false,
    window = window,
  }))
  hl.dispatch(hl.dsp.window.center())
end

local function step_window_state(toward_fullscreen)
  return function(ev)
    if ev and ev.cancelled then
      return
    end

    local window = hl.get_active_window()
    if not window then
      return
    end

    -- dispatch で状態が変わる前の値を控えておく
    local is_fullscreen = (window.fullscreen or 0) ~= 0
    local is_floating = window.floating

    if toward_fullscreen then
      if is_fullscreen then
        return
      end
      if is_floating then
        hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
      else
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" }))
      end
      return
    end

    if is_fullscreen then
      hl.dispatch(hl.dsp.window.fullscreen({ action = "unset" }))
      -- フローティングのままフルスクリーンにしていた窓は、タイルを飛ばさないようここでタイルに戻す
      if is_floating then
        hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
      end
    elseif not is_floating then
      hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
      float_out(window)
    end
  end
end

hl.gesture({ fingers = 3, direction = "up", action = step_window_state(true) })
hl.gesture({ fingers = 3, direction = "down", action = step_window_state(false) })
