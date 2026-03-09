# Downloads Organizer

This folder includes `organize_downloads.sh`, a safe organizer for `~/Downloads`.

## What It Does

- Organizes loose files in Downloads into category folders (for example: `Texts`, `Sqls`, `Csvs`, `Images`, `Pdfs`, `Zips`, `Installers`, `Misc`).
- Renames/merges old lowercase category folders into Title Case folders.
- Moves archive-extracted root folders into `Archives/` when their names match archive files in `Zips/`.
- Leaves project/app folders untouched unless they are detected as archive-extracted folders.

## Safety Behavior

- No overwrite: if a name already exists, the script creates a ` (duplicate N)` name.
- Root-only file sorting: it only sorts files at the Downloads root.
- Skips system/script files like `.DS_Store`, `.localized`, and `organize_downloads.sh`.

## Usage

```bash
cd ~/Downloads
./organize_downloads.sh
```

Optional dry run:

```bash
./organize_downloads.sh ~/Downloads --dry-run
```
