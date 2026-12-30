# Koyuki Shell in fish: ln -s <this file> ~/.config/fish/conf.d/
# A terminal opens empty, and koyuki_fetch shows the picture. While another shell runs,
# its greeting is left as it is.
status is-interactive; and set -q HYPRLAND_INSTANCE_SIGNATURE; and type -q qs fastfetch; or exit

set -g koyuki_terminal (path dirname (path resolve (status filename)))
# Answers only while Koyuki Shell runs on this very screen.
set -l look (qs ipc -c koyuki call login theme 2>/dev/null | string match -r '^(?:accent|sub|alert)="#[0-9a-f]{6}"$')
test (count $look) -eq 3; or exit

set -g koyuki_colours (string replace -r '.*#(..)(..)(..)"' '$1/$2/$3' $look)

function fish_greeting
end

function koyuki_fetch
    # The three colours of the picture, in places of the palette that nothing else uses.
    for i in 1 2 3
        printf '\e]4;%d;rgb:%s\e\\' (math 15 + $i) $koyuki_colours[$i]
    end
    set -l beside --logo-position left --logo-padding-right 3
    # Fish itself does not know the width before its first prompt.
    set -l wide (stty size 2>/dev/null | string split -f 2 ' ')
    test "$wide" -gt 0 -a "$wide" -lt 76 2>/dev/null; and set beside --logo-position top
    fastfetch -c $koyuki_terminal/fastfetch.jsonc --logo-type file --logo $koyuki_terminal/art.txt --logo-color-1 '38;5;16' --logo-padding-left 2 --logo-padding-top 1 $beside
    echo
end
