#!/bin/zsh
set -euo pipefail
export PATH="/Applications/Codex.app/Contents/Resources:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$HOME/.bun/bin"

OBSIDIAN_BIN="/Applications/Obsidian.app/Contents/MacOS/Obsidian"
VAULT_NAME="Obsidian_WarRoom_2026"
VAULT_ROOT="/Users/taehyeonkim/Obsidian_WarRoom_2026"
CSV_REL="00_Inbox/MIGRATION_MAP_BATCH_2026Q1.csv"
BATCH_SIZE="${1:-50}"

ob() {
  "$OBSIDIAN_BIN" "vault=$VAULT_NAME" "$@" </dev/null
}

note_exists() {
  local path="$1"
  local out
  out="$(ob file path="$path" 2>&1 || true)"
  [[ "$out" != Error:* ]]
}

create_with_rename() {
  local final_path="$1"
  local dir="${final_path:h}"
  local file="${final_path:t}"
  local ext="${file:e}"
  local stem="${file:r}"
  local tmp_path="${dir}/${stem}.__tmp_${$}.${ext}"
  ob create path="$tmp_path"
  ob rename path="$tmp_path" name="$file"
}

set_common_8_fields() {
  local path="$1"
  local uid="$2"
  local type="$3"
  local status="$4"
  local domain="$5"
  local source="$6"
  local created="$7"
  local updated="$8"
  local tags="$9"

  ob property:set path="$path" name=uid value="$uid" type=text
  ob property:set path="$path" name=type value="$type" type=text
  ob property:set path="$path" name=status value="$status" type=text
  ob property:set path="$path" name=domain value="$domain" type=text
  ob property:set path="$path" name=source value="$source" type=text
  ob property:set path="$path" name=created value="$created" type=date
  ob property:set path="$path" name=updated value="$updated" type=date
  ob property:set path="$path" name=tags value="$tags" type=list
}

main() {
  local csv_path="$VAULT_ROOT/$CSV_REL"
  if [[ ! -f "$csv_path" ]]; then
    echo "Missing CSV: $csv_path"
    exit 1
  fi

  local today="2026-03-02"
  local processed=0
  local skipped=0

  # shellcheck disable=SC2162
  while IFS=, read src_path src_kind target_folder title uid type domain status_col source tags relations; do
    [[ "$src_path" == "src_path" ]] && continue
    [[ -z "$src_path" ]] && continue
    [[ "$src_path" == "PENDING_SOURCE_PATH" ]] && { skipped=$((skipped + 1)); continue; }
    [[ ! -f "$src_path" ]] && { skipped=$((skipped + 1)); continue; }

    local note_rel="${target_folder}/${title}.md"
    local tags_list="${tags//|/, }"
    tags_list="${tags_list//\"/}"
    local relation_line="${relations//\"/}"

    if ! note_exists "$note_rel"; then
      create_with_rename "$note_rel"
      set_common_8_fields \
        "$note_rel" \
        "$uid" \
        "$type" \
        "$status_col" \
        "$domain" \
        "$source" \
        "$today" \
        "$today" \
        "$tags_list"

      ob append path="$note_rel" content="## Summary"
      ob append path="$note_rel" content="- Migrated by batch pipeline from: ${src_path}"
      ob append path="$note_rel" content="- Source kind: ${src_kind}"
      ob append path="$note_rel" content="## Source Extract"

      local line_count=0
      local line
      while IFS= read -r line; do
        [[ -z "${line// }" ]] && continue
        ob append path="$note_rel" content="- ${line}" </dev/null
        line_count=$((line_count + 1))
        (( line_count >= 20 )) && break
      done < "$src_path"

      ob append path="$note_rel" content="## Relations"
      [[ -n "$relation_line" ]] && ob append path="$note_rel" content="- ${relation_line}"
      ob append path="$note_rel" content="- supports -> [[MOC - Resources]]"
    fi

    processed=$((processed + 1))
    (( processed >= BATCH_SIZE )) && break
  done < "$csv_path"

  echo "Batch done. processed=${processed}, skipped=${skipped}, batch_size=${BATCH_SIZE}"
}

main "$@"
