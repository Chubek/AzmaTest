#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
XFEATS_YAML="$SCRIPT_DIR/XFeats.yaml"
TEMPLATE_I="$SCRIPT_DIR/AzmaTest.i"

usage() {
  lang="${1:-}"
  cat <<EOF
Usage:
  $(basename "$0") <language> --name <BindingName> --output <OutputDir> [--xfeats <spec...>]
  $(basename "$0") --help

Description:
  Generates one binding at a time from bindings/AzmaTest.i.
  XFeats are loaded from bindings/XFeats.yaml and can be enabled (+id) or disabled (-id).

Options:
  --name <BindingName>   Binding package name (directory name and module tag)
  --output <OutputDir>   Parent output directory; result is <OutputDir>/<BindingName>
  --xfeats <spec...>     Feature toggles, e.g. +decorators -dynamic-typing
  --help                 Show this help

Examples:
  $(basename "$0") Python --name PyAzma --output foodir --xfeats +decorators
  $(basename "$0") Guile --name GuideAzma --output foodir --xfeats +scheme-macros +repl-driven-extension
EOF
  if [ -n "$lang" ]; then
    echo
    echo "Language: $lang"
  fi
  echo
  echo "Available languages and XFeats:"
  awk '
    BEGIN { inlang=0; lang="" }
    /^[A-Za-z][A-Za-z0-9_-]*:[[:space:]]*$/ {
      key=$0; sub(/:.*/, "", key)
      if (key ~ /^\$/) next
      inlang=1
      lang=key
      print "  " lang
      next
    }
    inlang && /^[[:space:]]*-[[:space:]]*id:[[:space:]]*/ {
      line=$0
      sub(/^[[:space:]]*-[[:space:]]*id:[[:space:]]*/, "", line)
      print "    - " line
      next
    }
    inlang && /^[^[:space:]-]/ { inlang=0 }
  ' "$XFEATS_YAML"
}

require_file() {
  if [ ! -f "$1" ]; then
    echo "error: missing required file: $1" >&2
    exit 1
  fi
}

language_exists() {
  awk -v lang="$1" '
    $0 ~ ("^" lang ":[[:space:]]*$") { found=1 }
    END { exit(found ? 0 : 1) }
  ' "$XFEATS_YAML"
}

language_feature_ids() {
  awk -v lang="$1" '
    BEGIN { inlang=0 }
    $0 ~ ("^" lang ":[[:space:]]*$") { inlang=1; next }
    inlang && /^[^[:space:]-]/ { inlang=0 }
    inlang && /^[[:space:]]*-[[:space:]]*id:[[:space:]]*/ {
      line=$0
      sub(/^[[:space:]]*-[[:space:]]*id:[[:space:]]*/, "", line)
      print line
    }
  ' "$XFEATS_YAML"
}

has_feature() {
  feature="$1"
  printf '%s\n' "$LANG_FEATURES" | awk -v f="$feature" '$0 == f { found=1 } END { exit(found ? 0 : 1) }'
}

feature_selected() {
  feature="$1"
  printf '%s\n' "$SELECTED_FEATURES" | awk -v f="$feature" '$0 == f { found=1 } END { exit(found ? 0 : 1) }'
}

add_selected_feature() {
  feature="$1"
  if ! feature_selected "$feature"; then
    if [ -n "$SELECTED_FEATURES" ]; then
      SELECTED_FEATURES="${SELECTED_FEATURES}
$feature"
    else
      SELECTED_FEATURES="$feature"
    fi
  fi
}

remove_selected_feature() {
  feature="$1"
  SELECTED_FEATURES=$(printf '%s\n' "$SELECTED_FEATURES" | awk -v f="$feature" '$0 != f')
}

emit_filtered_template() {
  out_file="$1"
  awk -v target_lang="$LANGUAGE" -v selected="$SELECTED_FEATURES" '
    function feat_on(f,   n,i,a) {
      n = split(selected, a, /\n/)
      for (i=1; i<=n; ++i) if (a[i] == f) return 1
      return 0
    }
    BEGIN {
      depth=0
      stack_type[0]="root"
      stack_emit[0]=1
      stack_lang[0]=""
      stack_feat[0]=""
    }
    {
      if ($0 ~ /^%azma\.iflang[[:space:]]+/) {
        lang=$0
        sub(/^%azma\.iflang[[:space:]]+/, "", lang)
        depth++
        stack_type[depth]="iflang"
        stack_lang[depth]=lang
        stack_feat[depth]=""
        stack_emit[depth]=(stack_emit[depth-1] && (lang == target_lang)) ? 1 : 0
        next
      }
      if ($0 ~ /^%azma\.iffeat[[:space:]]+/) {
        feat=$0
        sub(/^%azma\.iffeat[[:space:]]+/, "", feat)
        depth++
        stack_type[depth]="iffeat"
        stack_lang[depth]=""
        stack_feat[depth]=feat
        stack_emit[depth]=(stack_emit[depth-1] && feat_on(feat)) ? 1 : 0
        next
      }
      if ($0 ~ /^%azma\.end[[:space:]]*$/) {
        if (depth <= 0) {
          print "error: unmatched %azma.end in template" > "/dev/stderr"
          exit 2
        }
        depth--
        next
      }
      if (stack_emit[depth]) print $0
    }
    END {
      if (depth != 0) {
        print "error: unclosed %azma.if* block(s) in template" > "/dev/stderr"
        exit 2
      }
    }
  ' "$TEMPLATE_I" | sed "s/^%module[[:space:]]\\+AzmaTest$/%module $BINDING_NAME/" > "$out_file"
}

require_file "$XFEATS_YAML"
require_file "$TEMPLATE_I"

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ] || [ $# -eq 0 ]; then
  usage
  exit 0
fi

LANGUAGE=$1
shift

BINDING_NAME=""
OUTPUT_DIR=""
XFEAT_SPECS=""

while [ $# -gt 0 ]; do
  case "$1" in
    --name)
      [ $# -ge 2 ] || { echo "error: --name requires a value" >&2; exit 2; }
      BINDING_NAME=$2
      shift 2
      ;;
    --output)
      [ $# -ge 2 ] || { echo "error: --output requires a value" >&2; exit 2; }
      OUTPUT_DIR=$2
      shift 2
      ;;
    --xfeats)
      shift
      while [ $# -gt 0 ]; do
        case "$1" in
          --*) break ;;
        esac
        if [ -n "$XFEAT_SPECS" ]; then
          XFEAT_SPECS="${XFEAT_SPECS}
$1"
        else
          XFEAT_SPECS="$1"
        fi
        shift
      done
      ;;
    --help|-h)
      usage "$LANGUAGE"
      exit 0
      ;;
    *)
      echo "error: unknown argument: $1" >&2
      usage "$LANGUAGE" >&2
      exit 2
      ;;
  esac
done

[ -n "$BINDING_NAME" ] || { echo "error: --name is required" >&2; exit 2; }
[ -n "$OUTPUT_DIR" ] || { echo "error: --output is required" >&2; exit 2; }

if ! language_exists "$LANGUAGE"; then
  echo "error: unsupported language '$LANGUAGE'" >&2
  usage >&2
  exit 2
fi

LANG_FEATURES=$(language_feature_ids "$LANGUAGE")
SELECTED_FEATURES=""

if [ -n "$XFEAT_SPECS" ]; then
  while IFS= read -r spec; do
    [ -n "$spec" ] || continue
    sign=$(printf '%s' "$spec" | cut -c1)
    feat=$(printf '%s' "$spec" | cut -c2-)
    case "$sign" in
      +|-)
        ;;
      *)
        echo "error: invalid xfeat spec '$spec' (expected +id or -id)" >&2
        exit 2
        ;;
    esac
    if ! has_feature "$feat"; then
      echo "error: feature '$feat' is not valid for language '$LANGUAGE'" >&2
      echo "valid features:" >&2
      printf '%s\n' "$LANG_FEATURES" | sed 's/^/  - /' >&2
      exit 2
    fi
    if [ "$sign" = "+" ]; then
      add_selected_feature "$feat"
    else
      remove_selected_feature "$feat"
    fi
  done <<EOF
$XFEAT_SPECS
EOF
else
  SELECTED_FEATURES="$LANG_FEATURES"
fi

TARGET_DIR="$OUTPUT_DIR/$BINDING_NAME"
mkdir -p "$TARGET_DIR"

OUT_INTERFACE="$TARGET_DIR/$BINDING_NAME.i"
OUT_META="$TARGET_DIR/binding.meta"

emit_filtered_template "$OUT_INTERFACE"

{
  echo "language=$LANGUAGE"
  echo "name=$BINDING_NAME"
  echo "template=$TEMPLATE_I"
  echo "xfeats=$(printf '%s' "$SELECTED_FEATURES" | tr '\n' ',' | sed 's/,$//')"
} > "$OUT_META"

echo "generated: $OUT_INTERFACE"
echo "meta:      $OUT_META"
