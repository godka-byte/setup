-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- Omarchy menu ao soltar a tecla Super sozinha (antes: SUPER + SPACE).
-- Estilo Caelestia: apertar o Super "arma" o menu; qualquer outra tecla ou
-- clique enquanto o Super está seguro (ex: Super+2) desarma; soltar o Super
-- só abre o menu se ainda estiver armado.
hl.unbind("SUPER + SPACE")

local super_menu_armed = false

o.bind("SUPER + Super_L", nil, function()
  super_menu_armed = true
end, { ignore_mods = true })

o.bind("SUPER + Super_L", "Omarchy menu", function()
  if super_menu_armed then
    super_menu_armed = false
    hl.exec_cmd("omarchy-menu toggle root")
  end
end, { release = true, ignore_mods = true, transparent = true })

local function super_menu_interrupt()
  super_menu_armed = false
end
-- O Lua do Hyprland não aceita "catchall", então cobre cada tecla pelo keycode
-- (9-255), menos o próprio Super_L (133).
for code = 9, 255 do
  if code ~= 133 then
    o.bind("SUPER + code:" .. code, nil, super_menu_interrupt, { ignore_mods = true, non_consuming = true })
  end
end
o.bind("SUPER + mouse:272", nil, super_menu_interrupt, { ignore_mods = true, non_consuming = true })
o.bind("SUPER + mouse:273", nil, super_menu_interrupt, { ignore_mods = true, non_consuming = true })

-- Gerenciador de arquivos: SUPER + E (antes: SUPER + SHIFT + F e SUPER + SHIFT + ALT + F).
hl.unbind("SUPER + SHIFT + F")
hl.unbind("SUPER + ALT + SHIFT + F")
o.bind("SUPER + E", "File manager", { omarchy = "nautilus" })

-- Navegador: SUPER + W (antes: fechar janela; SUPER + Q continua fechando).
hl.unbind("SUPER + W")
o.bind("SUPER + W", "Browser", { omarchy = "browser" })

-- Removidos: SUPER + SHIFT + B e SUPER + SHIFT + RETURN (navegador agora em SUPER + W).
hl.unbind("SUPER + SHIFT + B")
hl.unbind("SUPER + SHIFT + RETURN")

-- Navegador privado: SUPER + ALT + W (antes: SUPER + SHIFT + ALT + B).
hl.unbind("SUPER + SHIFT + ALT + B")
o.bind("SUPER + ALT + W", "Browser (private)", { omarchy = "browser --private" })

-- Bloquear tela: SUPER + L (antes: ciclar layout do workspace; SUPER + CTRL + L continua bloqueando).
o.rebind("SUPER + L", "Lock system", "omarchy-system-lock")

-- Ciclar layout do workspace: SUPER + SHIFT + L (SUPER + ALT + L continua voltando).
o.bind("SUPER + SHIFT + L", "Cycle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

-- Removido: SUPER + CTRL + L (bloqueio agora em SUPER + L).
hl.unbind("SUPER + CTRL + L")

-- Mover janela: SUPER + SHIFT + setas (antes: trocar/swap). Move tira a janela da
-- pilha e a reposiciona do lado do vizinho, funcionando em dwindle e scrolling.
o.rebind("SUPER + SHIFT + LEFT", "Move window left", hl.dsp.window.move({ direction = "l" }))
o.rebind("SUPER + SHIFT + RIGHT", "Move window right", hl.dsp.window.move({ direction = "r" }))
o.rebind("SUPER + SHIFT + UP", "Move window up", hl.dsp.window.move({ direction = "u" }))
o.rebind("SUPER + SHIFT + DOWN", "Move window down", hl.dsp.window.move({ direction = "d" }))

-- Screenshot com selecao (smart region): CTRL + SHIFT + S
o.bind("CTRL + SHIFT + S", "Screenshot", "omarchy screenshot")

-- Screenshot tambem em SUPER + SHIFT + S (antes: Google Maps, agora em SUPER + ALT + SHIFT + S)
o.rebind("SUPER + SHIFT + S", "Screenshot", "omarchy screenshot")
o.bind("SUPER + ALT + SHIFT + S", "Google Maps", { webapp = "https://maps.google.com/", focus = true })

-- Reiniciar o shell: SUPER + SHIFT + R
o.bind("SUPER + SHIFT + R", "Restart shell", "omarchy restart shell")

-- SUPER + scroll: trocar de workspace, incluindo os vazios, desarmando o menu do
-- Super para ele não abrir ao soltar a tecla.
-- Sem espera entre eventos de scroll (padrão: 300 ms), para a roda livre ser fluida.
hl.config({ binds = { scroll_event_delay = 0 } })

local function scroll_workspace(target)
  super_menu_armed = false
  hl.dispatch(hl.dsp.focus({ workspace = target }))
end

o.rebind("SUPER + mouse_down", "Scroll active workspace forward", function() scroll_workspace("r+1") end)
o.rebind("SUPER + mouse_up", "Scroll active workspace backward", function() scroll_workspace("r-1") end)

-- SUPER + SHIFT + scroll: mover a janela ativa para o workspace seguinte/anterior
-- (e ir junto com ela).
local function move_window_to_workspace(target)
  super_menu_armed = false
  hl.dispatch(hl.dsp.window.move({ workspace = target }))
end

o.bind("SUPER + SHIFT + mouse_down", "Move window to next workspace", function() move_window_to_workspace("r+1") end)
o.bind("SUPER + SHIFT + mouse_up", "Move window to previous workspace", function() move_window_to_workspace("r-1") end)
