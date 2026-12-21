#!/usr/bin/env bash
# Attaches a release's screenshots to its GitHub release and folds them into
# the notes. Images are release assets, so no repository holds them.
#
#   release-shots.sh <owner/repo> <version> [folder]
#
# folder defaults to ~/Work Zone/release-shots/<repo name>/<version>. Each
# .png, .jpg, .gif or .webp in it is one image; its file name, without the
# extension, is the caption. Files are taken in name order, so a leading
# "1-", "2-" sets the order (it is left out of the caption).
#
# Running it again replaces the images and the notes block.
set -euo pipefail

repo=${1:?owner/repo}
version=${2:?version, like 0.4.2}
version=${version#v}
tag="v$version"
dir=${3:-"$HOME/Work Zone/release-shots/${repo#*/}/$version"}
max=1600
begin='<!-- release-shots -->'
end='<!-- /release-shots -->'

[ -d "$dir" ] || { echo "No folder $dir" >&2; exit 1; }
gh release view "$tag" -R "$repo" --json tagName >/dev/null

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# HTML-escape text for an attribute.
esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'; }

# Remove the images an earlier run attached.
gh release view "$tag" -R "$repo" --json assets --jq '.assets[].name | select(startswith("shot-"))' |
	while read -r old; do gh release delete-asset "$tag" "$old" -R "$repo" --yes >/dev/null; done

n=0
uploads=()
while IFS= read -r -d '' file; do
	n=$((n + 1))
	base=$(basename "$file")
	ext=$(printf '%s' "${base##*.}" | tr '[:upper:]' '[:lower:]')
	caption=$(printf '%s' "${base%.*}" | sed -E 's/^[0-9]+[-_ ]+//')
	slug=$(printf '%s' "$caption" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g' | cut -c1-60)
	name=$(printf 'shot-%02d-%s.%s' "$n" "${slug:-image}" "$ext")
	cp "$file" "$work/$name"
	# Shrink still images to at most $max px on the longest side; a GIF stays as it is.
	if [ "$ext" != gif ] && command -v sips >/dev/null; then
		sips -Z "$max" "$work/$name" >/dev/null 2>&1 || true
	fi
	uploads+=("$work/$name#$caption")
done < <(find "$dir" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.gif' -o -iname '*.webp' \) -print0 | sort -z)

[ "$n" -gt 0 ] || { echo "No images in $dir" >&2; exit 1; }
gh release upload "$tag" "${uploads[@]}" -R "$repo" --clobber

# The notes: the changelog as the workflow wrote it, then one closed block.
gh release view "$tag" -R "$repo" --json body --jq .body > "$work/body.md"
awk -v b="$begin" -v e="$end" '$0 == b { skip = 1 } !skip { print } $0 == e { skip = 0 }' "$work/body.md" |
	sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' > "$work/notes.md"

{
	printf '\n%s\n<details><summary>Screenshots (%d)</summary>\n\n' "$begin" "$n"
	gh release view "$tag" -R "$repo" --json assets \
		--jq '.assets | sort_by(.name) | .[] | select(.name | startswith("shot-")) | [.url, (.label // .name)] | @tsv' |
		while IFS=$'\t' read -r url label; do
			alt=$(printf '%s' "$label" | esc)
			printf '<a href="%s"><img src="%s" width="400" alt="%s" title="%s"></a>\n' "$url" "$url" "$alt" "$alt"
		done
	printf '\n</details>\n%s\n' "$end"
} >> "$work/notes.md"

gh release edit "$tag" -R "$repo" --notes-file "$work/notes.md" >/dev/null
echo "Attached $n image(s) to $repo $tag: $(gh release view "$tag" -R "$repo" --json url --jq .url)"
