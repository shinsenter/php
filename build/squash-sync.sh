#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Runs in the last squash stage, on the parent image, with the squashed tree
# mounted at /.squash. It makes / equal to that tree and writes only the paths
# that differ, so the new layer holds what the app changed and no more.

set -euo pipefail
src=/.squash
tab=$'\t'

# Paths of the RUN itself, not of the image
list() {
    (cd "$1" && find . -path ./proc -prune -o -path ./sys -prune -o -path ./dev -prune \
        -o -path ./.squash -prune -o -path ./etc/hosts -o -path ./etc/hostname \
        -o -path ./etc/resolv.conf -o ! -path . -exec stat -c "$2" {} +) | LC_ALL=C sort
}

# Lines are "<path> <raw mode> <mode> <uid> <gid> <size> <mtime>".
# A regular file with a new mtime only is compared by content.
fmt="%n$tab%f$tab%a$tab%u$tab%g$tab%s$tab%Y"
plan="$(awk -F'\t' -v OFS='\t' '
    NR == FNR { old[$1] = $0; next }
    { seen[$1] = 1; split(old[$1], o, "\t") }
    $0 == old[$1] { next }
    substr($2, 1, 1) == "4" && o[2] != "" && substr(o[2], 1, 1) == "4" {
        if ($3 != o[3] || $4 != o[4] || $5 != o[5]) print "meta", $1, $3, $4, $5
        next
    }
    substr($2, 1, 1) == "4" { print "dir", $1, $3, $4, $5; next }
    substr($2, 1, 1) == "8" && $2 == o[2] && $4 == o[4] && $5 == o[5] && $6 == o[6] { print "cmp", $1; next }
    { print "copy", $1 }
    END { for (p in old) if (!(p in seen)) print "rm", p }
' <(list / "$fmt") <(list "$src" "$fmt") | LC_ALL=C sort -s -k1,1r)"

# rm runs first, then dir, meta, copy and cmp, each in path order
while IFS="$tab" read -r action path mode uid gid; do
    case "$action" in
        rm)   rm -rf "/$path" ;;
        dir)  rm -rf "/$path"; mkdir "/$path"; chown "$uid:$gid" "/$path"; chmod "$mode" "/$path" ;;
        meta) chown "$uid:$gid" "/$path"; chmod "$mode" "/$path" ;;
        cmp)  cmp -s "$src/$path" "/$path" || { rm -rf "/$path"; cp -a "$src/$path" "/$path"; } ;;
        copy) rm -rf "/$path"; cp -a "$src/$path" "/$path" ;;
    esac
done <<<"$plan"
echo "Layer on the parent: $(cut -f1 <<<"$plan" | uniq -c | xargs)"

# The result must match the squashed tree, or the build fails
tree() { list "$1" "%n$tab%f$tab%u$tab%g$tab%s$tab%N" | awk -F'\t' -v OFS='\t' 'substr($2, 1, 1) == "4" { $5 = 0 } 1'; }
diff <(tree /) <(tree "$src")
