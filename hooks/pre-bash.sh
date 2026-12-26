#!/bin/bash
# PreToolUse(Bash) 훅: .claude/ldh-stack.json 이 있는 저장소에서 git 규칙 검사, 위반이면 종료 코드 2

command -v jq >/dev/null 2>&1 || exit 0
here=$(cd "$(dirname "$0")" && pwd)
input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null) || exit 0
case "$cmd" in *git*|*gh*) ;; *) exit 0 ;; esac
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)
[ -n "$cwd" ] && [ -d "$cwd" ] || cwd=$PWD

findings=$(jq -c -f "$here/command.jq" <<<"$input" 2>/dev/null) || exit 0
count=$(jq 'length' <<<"$findings" 2>/dev/null) || exit 0
[ "${count:-0}" -gt 0 ] || exit 0

resolve() {
  local d=$1
  case "$d" in ''|null|'""'|"''"|*'$'*) printf '%s' "$cwd"; return ;; esac
  case "$d" in '~') d=$HOME ;; '~/'*) d="$HOME/${d#\~/}" ;; /*) ;; *) d="$cwd/$d" ;; esac
  if [ -d "$d" ]; then printf '%s' "$d"; else printf '%s' "$cwd"; fi
}

enabled() { # jq의 // 는 false도 건너뛰므로 == false 로 비교
  [ "$(jq -r --arg k "$1" 'if (.hooks // {})[$k] == false then "off" else "on" end' "$cfg" 2>/dev/null)" != "off" ]
}

block() {
  {
    printf '[ldh-stack] 막음: %s\n' "$1"
    shift
    printf '  %s\n' "$@"
    printf '  이 검사는 이 저장소의 .claude/ldh-stack.json 에서 켜져 있다(hooks.%s). 직접 끄지 말고, 필요하면 사용자에게 알린다.\n' "$key"
  } >&2
  exit 2
}

bad_commits() {
  jq -Rrs '
    split("\u001e")
    | map(sub("^\\n+"; "") | select(length > 0) | split("\u001f"))
    | map({h: .[0], an: .[1], s: .[2], b: (.[3] // "")})
    | map(. as $c
        | [ (if ([$c.b | splits("\n")] | map(select(test("^co-authored-by:"; "i"))) | length) > 1
             then "Co-Authored-By 트레일러가 여러 개" else empty end),
            (if ($c.s | test("(^|[:(\\s])(wip|tmp)([:)!\\s]|$)"; "i")) or ($c.s | test("미완성")) or ($c.s | test("^(fixup|squash)!"))
             then "임시 커밋" else empty end),
            (if ($c.an | test("\\[bot\\]$")) or ($c.s | test("^(Revert|Merge) ")) or ($c.s | test("[가-힣]"))
             then empty else "제목에 한글 없음" end) ]
        | select(length > 0)
        | "\($c.h) \($c.s) → " + join(", "))
    | .[]'
}

i=0
while [ "$i" -lt "$count" ]; do
  f=$(jq -c ".[$i]" <<<"$findings"); i=$((i + 1))
  kind=$(jq -r '.kind' <<<"$f"); why=$(jq -r '.why // empty' <<<"$f")
  target=$(resolve "$(jq -r '.dir // empty' <<<"$f")")
  top=$(git -C "$target" rev-parse --show-toplevel 2>/dev/null) || continue
  cfg="$top/.claude/ldh-stack.json"
  [ -f "$cfg" ] || continue

  case "$kind" in
    history)
      key=history; enabled "$key" || continue
      case "$why" in
        force) block "강제 푸시는 하지 않는다" "이미 푸시된 커밋은 고치지 않고 새 커밋으로 바로잡는다." ;;
        rebase) block "rebase는 푸시 전이라도 하지 않는다" "브랜치를 최신으로 만들 때는 git merge origin/main 을 쓴다." ;;
        *) block "히스토리 재작성은 하지 않는다" "고칠 것은 새 커밋으로 바로잡는다." ;;
      esac ;;
    merge)
      key=merge; enabled "$key" || continue
      block "PR은 머지 커밋으로만 합친다" "gh pr merge <번호> --merge 를 쓴다. 스쿼시 머지와 리베이스 머지는 하지 않는다." ;;
    push)
      key=commits; enabled "$key" || continue
      revs=()
      if [ "$(jq -r '.all' <<<"$f")" = "true" ]; then
        revs=(--branches)
      else
        while IFS= read -r s; do
          [ -n "$s" ] && git -C "$top" rev-parse --verify --quiet "$s^{commit}" >/dev/null 2>&1 && revs+=("$s")
        done < <(jq -r '.srcs[]?' <<<"$f")
        if [ "${#revs[@]}" -eq 0 ]; then
          [ "$(jq -r '.srcs | length' <<<"$f")" = "0" ] || continue
          revs=(HEAD)
        fi
      fi
      bad=$(git -C "$top" log --no-merges --max-count=300 --format='%h%x1f%an%x1f%s%x1f%B%x1e' "${revs[@]}" --not --remotes 2>/dev/null | bad_commits 2>/dev/null)
      [ -n "$bad" ] || continue
      lines=()
      while IFS= read -r l; do lines+=("$l"); done <<<"$bad"
      block "푸시하려는 커밋이 커밋 규칙에 맞지 않는다" "${lines[@]}" \
        "규칙: 제목은 type(scope): 한국어 제목, 트레일러는 커밋마다 하나, wip/tmp 커밋은 푸시하지 않는다." \
        "아직 푸시하지 않은 커밋이므로 고칠 수 있다: 마지막 커밋이면 git commit --amend, 그 앞의 커밋이면 git reset --soft 로 풀어 다시 커밋한다." \
        "사용자가 직접 만든 커밋이면 고치지 말고 사용자에게 알린다." ;;
  esac
done
exit 0
