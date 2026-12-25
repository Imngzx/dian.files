#Requires AutoHotkey v2.0
#SingleInstance Force
#Warn All, StdOut

; keyd-compatible Windows layout:
;   Caps Lock          -> Left Control
;   Left Ctrl          -> Caps Lock
;   Left Alt + H/J/K/L -> Left/Down/Up/Right
;   Backspace <-> Backslash (US keyboard)

InstallKeybdHook()

; Left Ctrl becomes the real Caps Lock key, including its toggle behavior.
LControl::CapsLock

; Caps Lock becomes Left Ctrl.
CapsLock::LControl

; Swap Backspace and Backslash for US keyboard (virtual key 0xDC).
Backspace::vkDC
vkDC::Backspace

; Left Alt navigation layer, matching keyd's [nav:A] layer.
<!h::Left
<!j::Down
<!k::Up
<!l::Right
