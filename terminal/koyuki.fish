# Koyuki Shell in fish: ln -s <this file> ~/.config/fish/conf.d/
# A terminal opens with your picture (~/.face) where it can show one, as kitty does, and else
# with art.txt, and koyuki_fetch shows it with the computer beside.
# While another shell runs, its greeting is left as it is.
status is-interactive; and set -q HYPRLAND_INSTANCE_SIGNATURE; or exit

# As the desktop for good, Koyuki has colours for terminals. Printed this late, they
# win from any that config.fish prints.
if set -q KOYUKI_OWN
    function fish_greeting
        set -l state $HOME/.local/state
        set -q XDG_STATE_HOME; and set state $XDG_STATE_HOME
        cat $state/koyuki/terminal 2>/dev/null
    end
end
type -q qs; or exit

set -g koyuki_terminal (path dirname (path resolve (status filename)))
# Answers only while Koyuki Shell runs on this very screen.
set -l look (qs ipc -c koyuki call login theme 2>/dev/null | string match -r '^(?:accent|sub|alert)="#[0-9a-f]{6}"$')
test (count $look) -eq 3; or exit

set -g koyuki_colours (string replace -r '.*#(..)(..)(..)"' '$1/$2/$3' $look)

functions -q fish_greeting; and set -q KOYUKI_OWN; and functions -c fish_greeting koyuki_tint
function fish_greeting
    functions -q koyuki_tint; and koyuki_tint
    if set -l face (koyuki_face)
        # The kitty graphics protocol: a PNG by its path, eleven lines high.
        printf '\n  \e_Ga=T,f=100,t=f,q=2,r=11;%s\e\\\\\n\n' (printf %s $face | base64 -w0)
        return
    end
    koyuki_ink
    printf '\n\e[38;5;16m'
    string replace -r '^' '  ' <$koyuki_terminal/art.txt
    printf '\e[0m\n'
end

# The three colours of the picture, in places of the palette that nothing else uses.
function koyuki_ink
    for i in 1 2 3
        printf '\e]4;%d;rgb:%s\e\\' (math 15 + $i) $koyuki_colours[$i]
    end
end

# Your picture, round and with a ring in the colour of the shell. Made once for each colour.
function koyuki_face
    test "$TERM" = xterm-kitty -o "$TERM_PROGRAM" = ghostty; and test -r ~/.face; and type -q magick; or return 1
    set -l cache $HOME/.cache/koyuki
    set -q XDG_CACHE_HOME; and set cache $XDG_CACHE_HOME/koyuki
    set -l ring (string replace -a / '' $koyuki_colours[1])
    set -l made $cache/face-$ring-(path mtime ~/.face).png
    if not test -s $made
        set -l old $cache/face-*.png
        mkdir -p $cache; and rm -f $old
        magick ~/.face'[0]' -auto-orient -resize 440x440^ -gravity center -extent 440x440 \
            \( -size 440x440 xc:black -fill white -draw 'circle 220,220 220,12' \) -alpha off -compose CopyOpacity -composite \
            -compose Over -fill none -stroke "#$ring" -strokewidth 9 -draw 'circle 220,220 220,6' $made 2>/dev/null; or return 1
    end
    echo $made
end

function koyuki_fetch
    koyuki_ink
    set -l beside --logo-position left --logo-padding-right 3
    # Fish itself does not know the width before its first prompt.
    set -l wide (stty size 2>/dev/null | string split -f 2 ' ')
    test "$wide" -gt 0 -a "$wide" -lt 76 2>/dev/null; and set beside --logo-position top
    if set -l face (koyuki_face)
        fastfetch -c $koyuki_terminal/fastfetch.jsonc --logo-type kitty-direct --logo $face --logo-width 24 --logo-height 12 --logo-padding-left 2 --logo-padding-top 1 $beside
        echo
        return
    end
    fastfetch -c $koyuki_terminal/fastfetch.jsonc --logo-type file --logo $koyuki_terminal/art.txt --logo-color-1 '38;5;16' --logo-padding-left 2 --logo-padding-top 1 $beside
    echo
end
