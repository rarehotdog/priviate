#!/bin/zsh
set -euo pipefail
export PATH="/Applications/Codex.app/Contents/Resources:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$HOME/.bun/bin"

OBSIDIAN_BIN="/Applications/Obsidian.app/Contents/MacOS/Obsidian"
VAULT_NAME="Obsidian_WarRoom_2026"
VAULT_ROOT="/Users/taehyeonkim/Obsidian_WarRoom_2026"
QMD_CONV_ROOT="$HOME/.openclaw/workspace/memory/conversations"
STATE_FILE="$QMD_CONV_ROOT/.last_processed_ms"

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

bootstrap_entity_index() {
  local path="30_Resources/Entity Index.md"
  if note_exists "$path"; then
    echo "Skip existing: $path"
    return
  fi

  create_with_rename "$path"
  set_common_8_fields \
    "$path" \
    "K-20260302-moc-entity-index" \
    "moc" \
    "active" \
    "knowledge-management" \
    "manual://phase3-entity-index" \
    "2026-03-02" \
    "2026-03-02" \
    "#type/moc, #domain/knowledge-management, #source/manual, #status/active, #entity/index"

  ob append path="$path" content="## Role"
  ob append path="$path" content="- Canonical entity hub for people and organizations extracted from conversations."
  ob append path="$path" content="## Key Links"
  ob append path="$path" content="- [[MOC - Resources]]"
  ob append path="$path" content="- [[MOC - People]]"
  ob append path="$path" content="- [[Knowledge Ontology]]"
  ob append path="$path" content="## Weekly Review"
  ob append path="$path" content="- [ ] Validate new entity notes (person/organization)"
  ob append path="$path" content="- [ ] Merge aliases and remove duplicates"
  ob append path="$path" content="- [ ] Confirm orphan=0 outside 00_Inbox"
  ob append path="$path" content="## Relations"
  ob append path="$path" content="- supports -> [[MOC - Resources]]"
  ob append path="$path" content="- supports -> [[MOC - People]]"
  ob append path="$path" content="- relates_to -> [[Knowledge Ontology]]"
}

bootstrap_conversation_readme() {
  local path="30_Resources/Conversations/README.md"
  if note_exists "$path"; then
    echo "Skip existing: $path"
    return
  fi

  create_with_rename "$path"
  set_common_8_fields \
    "$path" \
    "K-20260302-resource-conversations-readme" \
    "resource" \
    "active" \
    "knowledge-management" \
    "manual://phase2-conversation-mirror-root" \
    "2026-03-02" \
    "2026-03-02" \
    "#type/resource, #domain/knowledge-management, #source/manual, #status/active, #subtype/conversation"

  ob append path="$path" content="## Summary"
  ob append path="$path" content="- Mirror root for conversation notes synced from OpenClaw session logs."
  ob append path="$path" content="- Naming rule: YYYY-MM-DD HHmm - Conversation - <channel>-<slug>.md"
  ob append path="$path" content="## Relations"
  ob append path="$path" content="- supports -> [[MOC - Resources]]"
  ob append path="$path" content="- relates_to -> [[Entity Index]]"
}

bootstrap_alias_csv() {
  local path="00_Inbox/ENTITY_ALIAS_MAP.csv"
  if note_exists "$path"; then
    echo "Skip existing: $path"
    return
  fi

  create_with_rename "$path"
  ob append path="$path" content="canonical_name,entity_type,aliases,domain,status,source,updated"
  ob append path="$path" content="Star Office,organization,\"STAR OFFICE|StarOffice|Star-Office\",star-office,active,manual://seed,2026-03-02"
  ob append path="$path" content="OpenClaw,organization,\"openclaw|Open Claw\",knowledge-management,active,manual://seed,2026-03-02"
  ob append path="$path" content="Obsidian,organization,\"obsidian|Obsidian Vault\",knowledge-management,active,manual://seed,2026-03-02"
  ob append path="$path" content="Tae Hyeon Kim,person,\"Taehyeon Kim|김태현|Tae\",life-os,active,manual://seed,2026-03-02"
}

bootstrap_migration_batch_csv() {
  local path="00_Inbox/MIGRATION_MAP_BATCH_2026Q1.csv"
  if note_exists "$path"; then
    echo "Skip existing: $path"
    return
  fi

  create_with_rename "$path"
  ob append path="$path" content="src_path,src_kind,target_folder,title,uid,type,domain,status,source,tags,relations"
  ob append path="$path" content="/Users/taehyeonkim/Desktop/NEO/LIFE OS_FIG/src/AI/STAR OFFICE/docs/STAR_OFFICE_UI_OVERVIEW.md,markdown,30_Resources,Star Office UI Overview - Source Digest,K-20260302-source-star-office-ui-overview,source,star-office,active,local://STAR_OFFICE/docs/STAR_OFFICE_UI_OVERVIEW.md,\"#type/source|#domain/star-office|#source/local|#status/active\",\"supports->[[Star Office UI - Project Hub]]\""
  ob append path="$path" content="/Users/taehyeonkim/Desktop/NEO/LIFE OS_FIG/src/AI/STAR OFFICE/docs/FEATURES_NEW_2026-03-01.md,markdown,30_Resources,Star Office Features 2026-03-01 - Source Digest,K-20260302-source-star-office-features-20260301,source,star-office,active,local://STAR_OFFICE/docs/FEATURES_NEW_2026-03-01.md,\"#type/source|#domain/star-office|#source/local|#status/active\",\"supports->[[Star Office UI - Project Hub]]\""
  ob append path="$path" content="/Users/taehyeonkim/Desktop/NEO/LIFE OS_FIG/src/AI/STAR OFFICE/docs/PROJECT_SUMMARY_2026-03-01.md,markdown,30_Resources,Star Office Project Summary 2026-03-01 - Source Digest,K-20260302-source-star-office-summary-20260301,source,star-office,active,local://STAR_OFFICE/docs/PROJECT_SUMMARY_2026-03-01.md,\"#type/source|#domain/star-office|#source/local|#status/active\",\"supports->[[Star Office UI - Project Hub]]\""
  ob append path="$path" content="/Users/taehyeonkim/Desktop/NEO/LIFE OS_FIG/src/AI/STAR OFFICE/docs/OPEN_SOURCE_RELEASE_CHECKLIST.md,markdown,30_Resources,Star Office Open Source Release Checklist - Source Digest,K-20260302-source-star-office-release-checklist,source,star-office,active,local://STAR_OFFICE/docs/OPEN_SOURCE_RELEASE_CHECKLIST.md,\"#type/source|#domain/star-office|#source/local|#status/active\",\"supports->[[Star Office UI - Project Hub]]\""
  ob append path="$path" content="/Users/taehyeonkim/Desktop/NEO/LIFE OS_FIG/src/AI/STAR OFFICE/docs/TEAM_AGENT_WORKFLOW_KO.md,markdown,30_Resources,Team Agent Workflow KR - Source Digest,K-20260302-source-team-agent-workflow-kr,source,knowledge-management,active,local://STAR_OFFICE/docs/TEAM_AGENT_WORKFLOW_KO.md,\"#type/source|#domain/knowledge-management|#source/local|#status/active\",\"supports->[[Knowledge Management - Area]]\""
  ob append path="$path" content="PENDING_SOURCE_PATH,markdown,30_Resources,Three Books Notebook System - Source Digest,,source,knowledge-management,draft,manual://pending-source,\"#type/source|#domain/knowledge-management|#source/manual|#status/draft\",\"supports->[[Knowledge Management - Area]]\""
  ob append path="$path" content="PENDING_SOURCE_PATH,markdown,30_Resources,Capture Patterns - Resource,,resource,knowledge-management,draft,manual://pending-source,\"#type/resource|#domain/knowledge-management|#source/manual|#status/draft\",\"supports->[[Knowledge Management - Area]]\""
  ob append path="$path" content="PENDING_SOURCE_PATH,markdown,30_Resources,Fail Better Experiments - Resource,,resource,life-os,draft,manual://pending-source,\"#type/resource|#domain/life-os|#source/manual|#status/draft\",\"supports->[[Life OS Design - Area]]\""
  ob append path="$path" content="PENDING_SOURCE_PATH,markdown,30_Resources,GMAT Progress Dashboard Model - Resource,,resource,gmat,draft,manual://pending-source,\"#type/resource|#domain/gmat|#source/manual|#status/draft\",\"supports->[[GMAT Mastery - Area]]\""
}

init_conversation_state() {
  mkdir -p "$QMD_CONV_ROOT"
  if [[ ! -f "$STATE_FILE" ]]; then
    echo "$(( $(date +%s) * 1000 ))" > "$STATE_FILE"
    echo "Initialized state file: $STATE_FILE"
  else
    echo "State file exists: $STATE_FILE"
  fi
}

main() {
  bootstrap_entity_index
  bootstrap_conversation_readme
  bootstrap_alias_csv
  bootstrap_migration_batch_csv
  init_conversation_state
  echo "Bootstrap complete."
}

main "$@"
