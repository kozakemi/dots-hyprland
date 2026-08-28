-- Start Fcitx5 after the Hyprland session and D-Bus are available.
hl.on("hyprland.start", function ()
    hl.exec_cmd("sleep 2 && fcitx5 -d --replace")
end)
