#!/bin/zsh
set -euo pipefail
set +x
set +v
setopt typeset_silent
export PATH="/Applications/Codex.app/Contents/Resources:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$HOME/.bun/bin"

OBSIDIAN_BIN="/Applications/Obsidian.app/Contents/MacOS/Obsidian"
VAULT_NAME="Obsidian_WarRoom_2026"
VAULT_ROOT="/Users/taehyeonkim/Obsidian_WarRoom_2026"
SESSIONS_DIR="$HOME/.openclaw/agents/main/sessions"
SESSIONS_JSON="$SESSIONS_DIR/sessions.json"
QMD_CONV_ROOT="$HOME/.openclaw/workspace/memory/conversations"
STATE_FILE="$QMD_CONV_ROOT/.last_processed_ms"
ALIAS_CSV="$VAULT_ROOT/00_Inbox/ENTITY_ALIAS_MAP.csv"

ob() {
  "$OBSIDIAN_BIN" "vault=$VAULT_NAME" "$@" </dev/null
}

note_exists() {
  local path="$1"
  local out
  out="$(ob file path="$path" 2>&1 || true)"
  if [[ "$out" == Error:* ]]; then
    return 1
  fi
  return 0
}

create_with_rename() {
  local final_path="$1"
  local dir="${final_path:h}"
  local file="${final_path:t}"
  local ext="${file:e}"
  local stem="${file:r}"
  local tmp_path

  if [[ "$ext" == "$file" ]]; then
    tmp_path="${dir}/${file}.__tmp_$(date +%s)"
  else
    tmp_path="${dir}/${stem}.__tmp_$(date +%s).${ext}"
  fi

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

slugify() {
  local raw="$1"
  print -r -- "$raw" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9가-힣]+/-/g; s/^-+//; s/-+$//; s/-{2,}/-/g' \
    | cut -c1-48
}

dedupe_lines() {
  awk 'NF>0 && !seen[$0]++'
}

extract_people() {
  local text="$1"
  local text_lc
  text_lc=$(print -r -- "$text" | tr '[:upper:]' '[:lower:]')

  {
    print -r -- "$text" | rg -o '"label":\s*"[^"]+"' | sed -E 's/^"label":\s*"//; s/"$//'

    if [[ -f "$ALIAS_CSV" ]]; then
      while IFS=, read -r canonical entity_type aliases _; do
        [[ "$canonical" == "canonical_name" ]] && continue
        [[ "${entity_type:l}" != "person" ]] && continue
        local clean_aliases="${aliases//\"/}"
        local matched=0
        local alias
        for alias in ${(s:|:)clean_aliases}; do
          [[ -z "$alias" ]] && continue
          if print -r -- "$text_lc" | rg -qi --fixed-strings "${alias:l}"; then
            matched=1
            break
          fi
        done
        if (( matched == 1 )); then
          print -r -- "$canonical"
        fi
      done < "$ALIAS_CSV"
    fi
  } | sed '/^\s*$/d' | dedupe_lines
}

extract_organizations() {
  local text="$1"
  local text_lc
  text_lc=$(print -r -- "$text" | tr '[:upper:]' '[:lower:]')

  {
    if [[ -f "$ALIAS_CSV" ]]; then
      while IFS=, read -r canonical entity_type aliases _; do
        [[ "$canonical" == "canonical_name" ]] && continue
        [[ "${entity_type:l}" != "organization" ]] && continue
        local clean_aliases="${aliases//\"/}"
        local matched=0
        local alias
        for alias in ${(s:|:)clean_aliases}; do
          [[ -z "$alias" ]] && continue
          if print -r -- "$text_lc" | rg -qi --fixed-strings "${alias:l}"; then
            matched=1
            break
          fi
        done
        if (( matched == 1 )); then
          print -r -- "$canonical"
        fi
      done < "$ALIAS_CSV"
    fi

    print -r -- "$text_lc" | rg -q --fixed-strings "star office" && print "Star Office" || true
    print -r -- "$text_lc" | rg -q --fixed-strings "openclaw" && print "OpenClaw" || true
    print -r -- "$text_lc" | rg -q --fixed-strings "obsidian" && print "Obsidian" || true
    print -r -- "$text_lc" | rg -q --fixed-strings "openai" && print "OpenAI" || true
  } | sed '/^\s*$/d' | dedupe_lines
}

append_key_facts() {
  local path="$1"
  local text="$2"
  local count=0
  local line

  while IFS= read -r line; do
    [[ -z "${line// }" ]] && continue
    local clean="${line//$'\t'/ }"
    clean="${clean//$'\r'/}"
    clean="$(print -r -- "$clean" | cut -c1-220)"
    ob append path="$path" content="- $clean" </dev/null
    count=$((count + 1))
    (( count >= 5 )) && break
  done < <(print -r -- "$text")
}

upsert_person_note() {
  local name="$1"
  local conversation_title="$2"
  local iso_date="$3"
  local sid="$4"
  local person_path="40_People/${name} - Person.md"
  local person_slug
  person_slug=$(slugify "$name")
  [[ -z "$person_slug" ]] && person_slug="person"

  if ! note_exists "$person_path"; then
    create_with_rename "$person_path"
    set_common_8_fields \
      "$person_path" \
      "K-${iso_date//-/}-person-${person_slug}" \
      "person" \
      "draft" \
      "knowledge-management" \
      "local://openclaw/sessions/${sid}.jsonl" \
      "$iso_date" \
      "$iso_date" \
      "#type/person, #domain/knowledge-management, #source/local, #status/draft"
    ob append path="$person_path" content="## Summary"
    ob append path="$person_path" content="- Auto-created from conversation entity extraction."
    ob append path="$person_path" content="## Relations"
    ob append path="$person_path" content="- supports -> [[MOC - People]]"
  fi

  ob append path="$person_path" content="- derived_from -> [[${conversation_title}]]"
}

upsert_org_note() {
  local org="$1"
  local conversation_title="$2"
  local iso_date="$3"
  local sid="$4"
  local org_path="30_Resources/Organizations/${org} - Organization.md"
  local org_slug domain
  org_slug=$(slugify "$org")
  [[ -z "$org_slug" ]] && org_slug="organization"
  domain="knowledge-management"
  [[ "${org:l}" == "star office" ]] && domain="star-office"

  if ! note_exists "$org_path"; then
    create_with_rename "$org_path"
    set_common_8_fields \
      "$org_path" \
      "K-${iso_date//-/}-organization-${org_slug}" \
      "resource" \
      "draft" \
      "$domain" \
      "local://openclaw/sessions/${sid}.jsonl" \
      "$iso_date" \
      "$iso_date" \
      "#type/resource, #domain/${domain}, #source/local, #status/draft"
    ob property:set path="$org_path" name=subtype value="organization" type=text
    ob append path="$org_path" content="## Summary"
    ob append path="$org_path" content="- Auto-created from conversation entity extraction."
    ob append path="$org_path" content="## Relations"
    ob append path="$org_path" content="- supports -> [[MOC - Resources]]"
  fi

  ob append path="$org_path" content="- derived_from -> [[${conversation_title}]]"
}

main() {
  mkdir -p "$QMD_CONV_ROOT"
  if [[ ! -f "$STATE_FILE" ]]; then
    echo "$(( $(date +%s) * 1000 ))" > "$STATE_FILE"
  fi

  local last_processed max_processed
  last_processed=$(cat "$STATE_FILE")
  max_processed="$last_processed"
  local processed=0

  local session_file
  for session_file in "$SESSIONS_DIR"/*.jsonl; do
    [[ -f "$session_file" ]] || continue

    local sid
    sid="${session_file:t:r}"

    local latest_ms
    latest_ms=$(jq -r 'select(.type=="message" and .message.role=="user") | (.message.timestamp // 0)' "$session_file" | tail -n1)
    [[ -z "$latest_ms" || "$latest_ms" == "null" ]] && continue
    (( latest_ms <= last_processed )) && continue

    local all_user_text
    all_user_text=$(jq -r 'select(.type=="message" and .message.role=="user") | .message.content[]? | select(.type=="text") | .text' "$session_file")
    [[ -z "${all_user_text// }" ]] && continue

    local session_key channel
    session_key=$(jq -r --arg sid "${sid}.jsonl" 'to_entries[] | select((.value.sessionFile // "") | endswith($sid)) | .key' "$SESSIONS_JSON" | head -n1)
    channel=$(jq -r --arg sid "${sid}.jsonl" 'to_entries[] | select((.value.sessionFile // "") | endswith($sid)) | (.value.channel // "main")' "$SESSIONS_JSON" | head -n1)
    [[ -z "$session_key" ]] && session_key="agent:main:main"
    [[ -z "$channel" ]] && channel="main"

    local epoch iso_date ymd hm yyyy mm
    epoch=$(( latest_ms / 1000 ))
    iso_date=$(date -r "$epoch" "+%Y-%m-%d")
    ymd="$iso_date"
    hm=$(date -r "$epoch" "+%H%M")
    yyyy=$(date -r "$epoch" "+%Y")
    mm=$(date -r "$epoch" "+%m")

    local first_line slug
    first_line=$(print -r -- "$all_user_text" | sed -n '1p' | tr '\n' ' ')
    slug=$(slugify "$first_line")
    [[ -z "$slug" ]] && slug="$sid"

    local title_base conv_title
    title_base="${ymd} ${hm} - Conversation - ${channel}-${slug}"
    conv_title="$title_base"

    local qmd_dir qmd_path
    qmd_dir="${QMD_CONV_ROOT}/${yyyy}/${mm}"
    qmd_path="${qmd_dir}/${title_base}.qmd"
    mkdir -p "$qmd_dir"

    local md_rel
    md_rel="30_Resources/Conversations/${yyyy}/${title_base}.md"

    local uid
    uid="K-${iso_date//-/}-conversation-${channel}-${slug}"

    cat > "$qmd_path" <<EOF
---
uid: ${uid}
type: resource
subtype: conversation
status: active
domain: knowledge-management
source: local://openclaw/sessions/${sid}.jsonl
created: ${iso_date}
updated: ${iso_date}
session_key: ${session_key}
conversation_id: ${sid}
channel: ${channel}
---

# ${conv_title}

## Summary
- Auto-synced from OpenClaw session log.

## Key Facts
$(print -r -- "$all_user_text" | sed -n '1,5p' | sed 's/^/- /')

## Transcript (User)
${all_user_text}

## Relations
- supports -> [[MOC - Resources]]
EOF

    if ! note_exists "$md_rel"; then
      create_with_rename "$md_rel"
      set_common_8_fields \
        "$md_rel" \
        "$uid" \
        "resource" \
        "active" \
        "knowledge-management" \
        "local://openclaw/sessions/${sid}.jsonl" \
        "$iso_date" \
        "$iso_date" \
        "#type/resource, #domain/knowledge-management, #source/local, #status/active, #subtype/conversation"

      ob property:set path="$md_rel" name=subtype value="conversation" type=text
      ob property:set path="$md_rel" name=conversation_id value="$sid" type=text
      ob property:set path="$md_rel" name=channel value="$channel" type=text
      ob property:set path="$md_rel" name=session_key value="$session_key" type=text

      ob append path="$md_rel" content="## Summary"
      ob append path="$md_rel" content="- Auto-synced from OpenClaw session log."
      ob append path="$md_rel" content="- Canonical QMD: ${qmd_path}"
      ob append path="$md_rel" content="## Key Facts"
      append_key_facts "$md_rel" "$all_user_text"
      ob append path="$md_rel" content="## Relations"
      ob append path="$md_rel" content="- supports -> [[MOC - Resources]]"
      ob append path="$md_rel" content="- relates_to -> [[Entity Index]]"
      ob append path="$md_rel" content="## Actionables"
      ob append path="$md_rel" content="- [ ] Validate extracted entities and links"
    fi

    local people_text orgs_text
    people_text=$(extract_people "$all_user_text")
    orgs_text=$(extract_organizations "$all_user_text")

    local entity_values=""
    local person
    while IFS= read -r person; do
      [[ -z "${person// }" ]] && continue
      upsert_person_note "$person" "$conv_title" "$iso_date" "$sid"
      ob append path="$md_rel" content="- relates_to -> [[${person} - Person]]"
      if [[ -z "$entity_values" ]]; then
        entity_values="$person"
      else
        entity_values="${entity_values}, ${person}"
      fi
    done < <(print -r -- "$people_text")

    local org
    while IFS= read -r org; do
      [[ -z "${org// }" ]] && continue
      upsert_org_note "$org" "$conv_title" "$iso_date" "$sid"
      ob append path="$md_rel" content="- relates_to -> [[${org} - Organization]]"
      if [[ -z "$entity_values" ]]; then
        entity_values="$org"
      else
        entity_values="${entity_values}, ${org}"
      fi
    done < <(print -r -- "$orgs_text")

    if [[ -n "$entity_values" ]]; then
      ob property:set path="$md_rel" name=entities value="$entity_values" type=list
    fi

    (( latest_ms > max_processed )) && max_processed="$latest_ms"
    processed=$((processed + 1))
    echo "Synced conversation: $md_rel"
  done

  echo "$max_processed" > "$STATE_FILE"
  echo "Done. processed=${processed}, state=${max_processed}"
}

main "$@"
