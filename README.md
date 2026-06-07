# pi-cleaner

`pi-cleaner` is a small interactive Bash utility that removes:

1. `.pi/readcache` directories
2. Empty `.pi` directories

from a chosen root directory.

The tool is designed for cleanup sweeps on projects that generate Pi-related cache folders.

## Requirements

- macOS or Linux shell with Bash
- Standard POSIX utilities: `find`, `du`, `ls`, `rm`

## Installation / setup

1. Make the script executable:

   ```bash
   chmod +x pi-cleaner.sh
   ```

2. (Optional) place it on your PATH, for example:

   ```bash
   mv pi-cleaner.sh /usr/local/bin/pi-cleaner
   ```

## Usage

```bash
pi-cleaner.sh [options] [search_root_directory]
```

- `search_root_directory`: directory to scan (default: `/Users/david/Developer`).
- options:
  - `-d`, `--dry-run` : show matches only; no prompts, no deletions
  - `-h`, `--help` : show usage and exit

Examples:

```bash
# dry-run in default location
./pi-cleaner.sh --dry-run

# clean a specific repo
./pi-cleaner.sh ~/Developer/my-project
```

## Interactive flow

The script runs in two phases:

1. **Phase 1:** delete each `.pi/readcache` directory found.
2. **Phase 2:** delete `.pi` directories that are now empty.

For each prompt:

- `y` = delete this folder
- `n` = skip this folder
- `a` = delete this one and all remaining folders in current phase
- `q` = quit immediately

If an operation is a `--dry-run`, every candidate is counted as skipped.

## Notes and safety

- Path checks are in place before deletion (`*/.pi/readcache` and `*/.pi`).
- Results and counts are shown in a final summary.
- `--dry-run` is useful to preview impact before making changes.

## Renamed artifact

The script is now named:

- `pi-cleaner.sh`

## License

This project is licensed under the
[Creative Commons Attribution-NonCommercial-NoDerivatives 4.0 International License](https://creativecommons.org/licenses/by-nc-nd/4.0/). Distributed as-is, with no warranty or support provided.
