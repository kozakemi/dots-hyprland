-- Qt Quick AI/sidebar input fields use Fcitx5's Qt frontend.
-- Keep GTK_IM_MODULE unset on native Wayland; GTK should use Wayland text-input.
hl.env("QT_IM_MODULE", "fcitx")

-- Use Firefox's native Wayland input-method frontend.
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- Kitty uses GLFW; Fcitx5 provides an IBus-compatible frontend for it.
hl.env("GLFW_IM_MODULE", "ibus")
