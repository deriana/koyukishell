#!/bin/sh
# Puts the look of the login screen into a folder that SDDM can read.
#   sync.sh FOLDER LOOK PICTURE [VIDEO]
# Leaves with 3 when there is no such folder: the login screen is not in use then.
dir=$1 look=$2 picture=$3 video=$4
[ -d "$dir" ] && [ -w "$dir" ] || exit 3
umask 022
exec 9> "$dir/.lock"
command -v flock > /dev/null && flock 9

# The name changes with the file, so what is there already is not copied again.
keep=
put() {
    [ -f "$2" ] || return 1
    name=$1-$(stat -Lc '%n %Y %s' "$2" | cksum | cut -d' ' -f1)
    case $2 in *.*) [ "$1" = face ] || name=$name.${2##*.} ;; esac
    if [ ! -f "$dir/$name" ]; then
        { cp -L --reflink=auto "$2" "$dir/.new" 2> /dev/null || cp -L "$2" "$dir/.new"; } || { rm -f "$dir/.new"; return 1; }
        chmod 644 "$dir/.new"
        mv "$dir/.new" "$dir/$name"
    fi
    keep="$keep $name"
}

{
    echo "$look"
    if put picture "$picture"; then echo "picture=\"$dir/$name\""; fi
    case $picture in */assets/wallpapers/stairs.png) echo "pictureTop=1" ;; esac
    if [ -n "$video" ] && put video "$video"; then echo "video=\"$dir/$name\""; fi
    if put face "$HOME/.face"; then
        echo "avatar=\"$dir/$name\""
        echo "avatarOf=\"$(id -un)\""
    fi
} > "$dir/.look"
mv "$dir/.look" "$dir/look.conf"

for old in "$dir"/picture-* "$dir"/video-* "$dir"/face-*; do
    case " $keep " in *" ${old##*/} "*) ;; *) rm -f "$old" ;; esac
done
exit 0
