#!/bin/sh
# apply.sh name=#rrggbb ... mode=dark
# Gives the shell's colours to other programs. Files that were someone else's are kept
# once as FILE.before-koyuki; "koyuki uninstall" puts those back. Only what is
# installed gets a file. A theme named Koyuki is only used where it is chosen.
here=$(dirname "$(readlink -f "$0")")
config=${XDG_CONFIG_HOME:-$HOME/.config}
state=${XDG_STATE_HOME:-$HOME/.local/state}/koyuki
mkdir -p "$state" || exit 1

rules=
for pair in "$@"; do
    name=${pair%%=*} value=${pair#*=}
    case $name$value in *[!a-z0-9_#]*) echo "apply.sh: not a colour: $pair" >&2; exit 2 ;; esac
    rules="$rules;s/@$name@/$value/g"
    eval "c_$name=\$value"
done
rules=${rules#;}

has() { command -v "$1" > /dev/null 2>&1; }

# put FILE: takes the text from the input, and leaves a file that is already so alone
put() {
    mkdir -p "$(dirname "$1")" || return 1
    cat > "$1.koyuki-new" || return 1
    if cmp -s "$1.koyuki-new" "$1"; then rm "$1.koyuki-new"; return 1; fi
    if [ -e "$1" ] && [ ! -e "$1.before-koyuki" ] && ! grep -qi koyuki "$1"; then cp -p "$1" "$1.before-koyuki"; fi
    mv "$1.koyuki-new" "$1"
}
fill() { sed "$rules" "$here/$1"; }

if has btop; then
    fill btop.theme | put "$config/btop/themes/koyuki.theme" && pkill -USR2 -x btop
fi
{ has zeditor || has zed; } && fill zed.json | put "$config/zed/themes/koyuki.json"
if has spicetify; then # it wants colours without the #
    fill spicetify.ini | sed 's/= #/= /' | put "$config/spicetify/Themes/koyuki/color.ini"
    [ -e "$config/spicetify/Themes/koyuki/user.css" ] || : > "$config/spicetify/Themes/koyuki/user.css"
fi

# Only the profiles that "koyuki firefox on" was used for.
for dir in "$config"/mozilla/firefox/*/chrome/koyuki "$HOME"/.mozilla/firefox/*/chrome/koyuki; do
    [ -d "$dir" ] || continue
    fill firefox/colours.css | put "$dir/colours.css"
    put "$dir/window.css" < "$here/firefox/window.css"
    put "$dir/pages.css" < "$here/firefox/pages.css"
done

# The window that asks for a file belongs to a service that reads its colours only when it
# starts. It is started anew, but not under an open window, and once for several changes.
file_window() {
    exec 9> "$state/file-window.lock"
    flock -n 9 || return 0
    sleep 3
    while hyprctl clients 2> /dev/null | grep -q 'class: xdg-desktop-portal-gtk'; do sleep 2; done
    systemctl --user try-restart xdg-desktop-portal-gtk.service 9>&-
}
fill gtk.css | put "$config/gtk-3.0/gtk.css" && file_window < /dev/null > /dev/null 2>&1 &
# GTK 4 programs read that only when they start. This small part, which they load through
# GTK_PATH, reads it again for those that are open.
live() {
    where=$(pkg-config --variable=gtk_binary_version gtk4 2> /dev/null) && [ -n "$where" ] || return 0
    has cc || return 0
    part=$state/gtk/$where/immodules/libkoyuki-colours.so
    if [ ! -e "$part" ] || [ "$here/gtk-live.c" -nt "$part" ]; then
        mkdir -p "${part%/*}" && cc -shared -fPIC -O2 -w "$here/gtk-live.c" -o "$part.new" $(pkg-config --cflags --libs gtk4) && mv "$part.new" "$part" || return 0
    fi
    # For those that are started by the session instead of the desktop.
    has dbus-update-activation-environment && [ -n "$GTK_PATH" ] && dbus-update-activation-environment --systemd GTK_PATH > /dev/null 2>&1
}
live
fill gtk.css | put "$config/gtk-4.0/gtk.css"
if has gsettings; then
    gsettings set org.gnome.desktop.interface color-scheme "prefer-$c_mode"
    [ -d /usr/share/themes/adw-gtk3 ] && gsettings set org.gnome.desktop.interface gtk-theme "$([ "$c_mode" = dark ] && echo adw-gtk3-dark || echo adw-gtk3)"
fi

if [ -d /etc/qtengine ] || [ -d "$config/qtengine" ]; then
    fill qt.colors | put "$config/qtengine/koyuki.colors"
    if [ -e "$config/qtengine/config.json" ]; then
        sed "s#\"colorScheme\": *\"[^\"]*\"#\"colorScheme\": \"$config/qtengine/koyuki.colors\"#" "$config/qtengine/config.json" | put "$config/qtengine/config.json"
    else
        printf '{ "theme": { "colorScheme": "%s", "style": "Fusion" } }\n' "$config/qtengine/koyuki.colors" | put "$config/qtengine/config.json"
    fi
fi

# Terminals take colours as codes: new ones print this file, see terminal/koyuki.fish,
# and open ones get it now.
code() { # code NUMBER... #rrggbb
    hex=${2#\#}
    printf '\033]%s;rgb:%s/%s/%s\033\\' "$1" "$(echo "$hex" | cut -c1-2)" "$(echo "$hex" | cut -c3-4)" "$(echo "$hex" | cut -c5-6)"
}
{
    code 10 "$c_text"; code 11 "$c_field"; code 12 "$c_accent"; code 17 "$c_edge"
    i=0
    for name in black red green yellow blue magenta cyan white; do
        eval "code '4;$i' \"\$c_$name\"; code '4;$((i + 8))' \"\$c_bright_$name\""
        i=$((i + 1))
    done
} | put "$state/terminal" || exit 0
for screen in "${KOYUKI_PTS:-/dev/pts}"/[0-9]*; do
    [ -O "$screen" ] && [ -w "$screen" ] && timeout 1 cat "$state/terminal" > "$screen" 2> /dev/null
done
exit 0
