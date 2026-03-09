#!/usr/bin/env bash
set -euo pipefail

DOWNLOADS_DIR="${1:-$HOME/Downloads}"
DRY_RUN=0

if [[ "${2:-}" == "--dry-run" || "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
fi

log() {
  printf '%s\n' "$1"
}

normalize_archive_name() {
  local name="$1"
  local changed=1

  # Remove generated duplicate markers from prior runs.
  name="$(printf '%s' "$name" | sed -E 's/ \(duplicate [0-9]+\)//g')"

  # Strip archive/compression suffixes iteratively for odd names like "x.tar.gz".
  while [[ "$changed" -eq 1 ]]; do
    changed=0
    case "$name" in
      *.tar.gz)
        name="${name%.tar.gz}"
        changed=1
        ;;
      *.tar.bz2)
        name="${name%.tar.bz2}"
        changed=1
        ;;
      *.tgz)
        name="${name%.tgz}"
        changed=1
        ;;
      *.zip)
        name="${name%.zip}"
        changed=1
        ;;
      *.tar)
        name="${name%.tar}"
        changed=1
        ;;
      *.gz)
        name="${name%.gz}"
        changed=1
        ;;
      *.bz2)
        name="${name%.bz2}"
        changed=1
        ;;
    esac
  done

  printf '%s' "$name"
}

next_available_path() {
  local dest_dir="$1"
  local base="$2"
  local stem ext candidate n

  stem="$base"
  ext=""

  if [[ "$base" == *.* && "$base" != .* ]]; then
    stem="${base%.*}"
    ext=".${base##*.}"
  fi

  candidate="$dest_dir/$base"
  n=1
  while [[ -e "$candidate" ]]; do
    candidate="$dest_dir/${stem} (duplicate $n)${ext}"
    n=$((n + 1))
  done

  printf '%s' "$candidate"
}

move_item() {
  local src="$1"
  local dest_dir="$2"
  local base target

  [[ -e "$src" ]] || return 0
  mkdir -p "$dest_dir"
  base="$(basename "$src")"

  target="$dest_dir/$base"
  if [[ -e "$target" ]]; then
    target="$(next_available_path "$dest_dir" "$base")"
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "DRY-RUN: $base -> $(basename "$target")"
  else
    mv "$src" "$target"
    log "MOVED: $base -> $(basename "$target")"
  fi
}

case_rename_dir() {
  local old_dir="$1"
  local new_dir="$2"
  local parent old_name new_name tmp

  [[ -d "$old_dir" ]] || return 0
  [[ "$old_dir" != "$new_dir" ]] || return 0

  parent="$(dirname "$old_dir")"
  old_name="$(basename "$old_dir")"
  new_name="$(basename "$new_dir")"

  if [[ "${old_name,,}" == "${new_name,,}" ]]; then
    tmp="$parent/.rename_tmp_${old_name}_$$"
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log "DRY-RUN: rename $old_name -> $new_name (case-only)"
    else
      mv "$old_dir" "$tmp"
      mv "$tmp" "$new_dir"
      log "RENAMED: $old_name -> $new_name"
    fi
  fi
}

rename_and_merge_dir() {
  local old_dir="$1"
  local new_dir="$2"

  [[ -d "$old_dir" ]] || return 0

  case_rename_dir "$old_dir" "$new_dir"

  if [[ "$old_dir" != "$new_dir" && -d "$old_dir" ]]; then
    mkdir -p "$new_dir"

    shopt -s dotglob nullglob
    for item in "$old_dir"/*; do
      move_item "$item" "$new_dir"
    done
    shopt -u dotglob nullglob

    if [[ "$DRY_RUN" -eq 0 ]]; then
      rmdir "$old_dir" 2>/dev/null || true
    fi

    log "MERGED: $(basename "$old_dir") -> $(basename "$new_dir")"
  fi
}

organize_archive_extracted_dirs() {
  local archives_dir="$DOWNLOADS_DIR/Archives"
  local names_file

  names_file="$(mktemp)"
  mkdir -p "$archives_dir"

  # Build a set of normalized archive basenames from Zips.
  while IFS= read -r -d '' archive; do
    local base normalized
    base="$(basename "$archive")"
    normalized="$(normalize_archive_name "$base")"
    if [[ -n "$normalized" ]]; then
      printf '%s\n' "$normalized" >> "$names_file"
    fi
  done < <(find "$DOWNLOADS_DIR/Zips" -maxdepth 1 -type f -print0)

  sort -u "$names_file" -o "$names_file"

  while IFS= read -r -d '' dir; do
    local name
    name="$(basename "$dir")"

    case "$name" in
      .DS_Store|.localized|Archives|Texts|Sqls|Csvs|Jsons|Yamls|Htmls|Images|Pdfs|Presentations|Docs|Spreadsheets|Zips|Excalidraws|Installers|Scripts|Mds|Videos|Misc)
        continue
        ;;
      *.app)
        continue
        ;;
    esac

    if grep -Fxq "$name" "$names_file"; then
      move_item "$dir" "$archives_dir"
    fi
  done < <(find "$DOWNLOADS_DIR" -maxdepth 1 -mindepth 1 -type d -print0)

  rm -f "$names_file"
}

# 1) Rename/merge existing category directories to Title Case
rename_and_merge_dir "$DOWNLOADS_DIR/sqls" "$DOWNLOADS_DIR/Sqls"
rename_and_merge_dir "$DOWNLOADS_DIR/csvs" "$DOWNLOADS_DIR/Csvs"
rename_and_merge_dir "$DOWNLOADS_DIR/pdfs" "$DOWNLOADS_DIR/Pdfs"
rename_and_merge_dir "$DOWNLOADS_DIR/excalidraw" "$DOWNLOADS_DIR/Excalidraws"
rename_and_merge_dir "$DOWNLOADS_DIR/imgs" "$DOWNLOADS_DIR/Images"
rename_and_merge_dir "$DOWNLOADS_DIR/mds" "$DOWNLOADS_DIR/Mds"
rename_and_merge_dir "$DOWNLOADS_DIR/zips" "$DOWNLOADS_DIR/Zips"

# 2) Merge screenshots into Images
rename_and_merge_dir "$DOWNLOADS_DIR/Screenshots" "$DOWNLOADS_DIR/Images"

# 3) Ensure all destination directories exist
mkdir -p \
  "$DOWNLOADS_DIR/Texts" \
  "$DOWNLOADS_DIR/Sqls" \
  "$DOWNLOADS_DIR/Csvs" \
  "$DOWNLOADS_DIR/Jsons" \
  "$DOWNLOADS_DIR/Yamls" \
  "$DOWNLOADS_DIR/Htmls" \
  "$DOWNLOADS_DIR/Images" \
  "$DOWNLOADS_DIR/Pdfs" \
  "$DOWNLOADS_DIR/Presentations" \
  "$DOWNLOADS_DIR/Docs" \
  "$DOWNLOADS_DIR/Spreadsheets" \
  "$DOWNLOADS_DIR/Zips" \
  "$DOWNLOADS_DIR/Excalidraws" \
  "$DOWNLOADS_DIR/Installers" \
  "$DOWNLOADS_DIR/Scripts" \
  "$DOWNLOADS_DIR/Mds" \
  "$DOWNLOADS_DIR/Videos" \
  "$DOWNLOADS_DIR/Misc" \
  "$DOWNLOADS_DIR/Archives"

# 4) Move only files at Downloads root, never directories
while IFS= read -r -d '' file; do
  base="$(basename "$file")"
  lower="$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')"
  dest=""

  case "$base" in
    .DS_Store|.localized|organize_downloads.sh)
      continue
      ;;
  esac

  case "$lower" in
    *.txt)
      dest="Texts"
      ;;
    *.sql|*.sql.gz)
      dest="Sqls"
      ;;
    *.csv)
      dest="Csvs"
      ;;
    *.json)
      dest="Jsons"
      ;;
    *.yaml|*.yml)
      dest="Yamls"
      ;;
    *.html)
      dest="Htmls"
      ;;
    *.png|*.jpg|*.jpeg|*.webp|*.svg)
      dest="Images"
      ;;
    *.pdf)
      dest="Pdfs"
      ;;
    *.ppt|*.pptx)
      dest="Presentations"
      ;;
    *.doc|*.docx|*.odt|*.rtf)
      dest="Docs"
      ;;
    *.xls|*.xlsx)
      dest="Spreadsheets"
      ;;
    *.zip|*.tar|*.tar.gz|*.tgz|*.tar.bz2)
      dest="Zips"
      ;;
    *.excalidraw)
      dest="Excalidraws"
      ;;
    *.dmg|*.msi|*.appimage)
      dest="Installers"
      ;;
    *.py|*.sh|*.java|*.pyz)
      dest="Scripts"
      ;;
    *.md)
      dest="Mds"
      ;;
    *.mp4|*.mov)
      dest="Videos"
      ;;
    *.pcap|*.har|*.bin|*.cff|*.ics|*.eml|*.msg|*.pem|*.ppk|*.jwt|*.xml|*.tldr|*.waveform)
      dest="Misc"
      ;;
  esac

  if [[ -n "$dest" ]]; then
    move_item "$file" "$DOWNLOADS_DIR/$dest"
  fi
done < <(find "$DOWNLOADS_DIR" -maxdepth 1 -type f -print0)

# 5) Move archive-extracted root directories into Archives
organize_archive_extracted_dirs

log "Done organizing: $DOWNLOADS_DIR"
