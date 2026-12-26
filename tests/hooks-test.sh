#!/bin/bash
# hooks/pre-bash.sh 시험: 임시 저장소를 만들어 명령별 종료 코드 확인

hook="$(cd "$(dirname "$0")/.." && pwd)/hooks/pre-bash.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_AUTHOR_NAME=tester GIT_AUTHOR_EMAIL=tester@example.com
export GIT_COMMITTER_NAME=tester GIT_COMMITTER_EMAIL=tester@example.com

pass=0; fail=0
run() { # run <기대 종료 코드> <설명> <명령> [작업 폴더]
  local want=$1 name=$2 cmd=$3 dir=${4:-$work} got
  jq -n --arg c "$cmd" --arg d "$dir" '{tool_name: "Bash", tool_input: {command: $c}, cwd: $d}' | bash "$hook" >/dev/null 2>"$tmp/err"
  got=$?
  if [ "$got" = "$want" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); printf '실패: %s (기대 %s, 실제 %s)\n  명령: %s\n' "$name" "$want" "$got" "$cmd"; sed 's/^/  /' "$tmp/err"; fi
}
commit() { # commit <제목> [본문]
  echo "$RANDOM$RANDOM" >> "$work/file.txt"
  git -C "$work" add file.txt
  git -C "$work" commit -q -m "$1" ${2:+-m "$2"}
}
branch() { git -C "$work" switch -q -c "$1" --no-track origin/main; }
T='Co-Authored-By: Tester <tester@example.com>'

git init -q --bare "$tmp/remote.git"
git clone -q "$tmp/remote.git" "$tmp/work" 2>/dev/null
work="$tmp/work"
git -C "$work" switch -q -c main 2>/dev/null
mkdir -p "$work/.claude" "$work/sub"
echo '{"hooks": {"history": true, "merge": true, "commits": true}}' > "$work/.claude/ldh-stack.json"
git -C "$work" add .claude
git -C "$work" commit -q -m "chore: 초기 설정" -m "$T"
git -C "$work" push -q -u origin main

plain="$tmp/plain"
git init -q "$plain"
git -C "$plain" commit -q --allow-empty -m "init"

run 2 "강제 푸시 --force" 'git push --force'
run 2 "강제 푸시 -f" 'git push -f origin main'
run 2 "강제 푸시 묶은 짧은 옵션" 'git -C . push -uf origin main'
run 2 "강제 푸시 +refspec" 'git push origin +main'
run 2 "강제 푸시 --force-with-lease" 'git push --force-with-lease origin main'
run 2 "환경 변수 접두사 뒤의 강제 푸시" 'FOO=1 git push --force'
run 2 "cd 뒤의 강제 푸시" 'cd sub && git push -f'
run 2 "히어독 시작 줄에 이어진 강제 푸시" $'cat <<EOF && git push --force\n내용\nEOF'
run 2 "rebase" 'git rebase origin/main'
run 0 "rebase --abort" 'git rebase --abort'
run 2 "pull --rebase" 'git pull --rebase'
run 2 "filter-branch" 'git filter-branch --all'
run 0 "따옴표 안의 글자는 명령이 아님" 'git commit -m "docs: git rebase 와 git push --force 금지"'
run 0 "히어독 본문의 글자는 명령이 아님" $'git commit -F - <<\'EOF\'\ndocs: 규칙\n\ngit push --force 금지\nEOF'
run 0 "merge origin/main" 'git merge origin/main'
run 0 "git이 아닌 명령" 'echo done; ls'
run 0 "원격 브랜치 삭제는 커밋 검사 대상이 아님" 'git push origin :old-branch'

run 2 "스쿼시 머지" 'gh pr merge 3 --squash'
run 2 "스쿼시 머지 짧은 옵션" 'gh pr merge 3 -s -d'
run 2 "리베이스 머지" 'gh pr merge 3 --rebase'
run 0 "머지 커밋" 'gh pr merge 3 --merge'
run 0 "PR 조회" 'gh pr view 3 --json state'

run 0 "푸시할 커밋이 없음" 'git push'
branch good; commit "feat(api): 목록 조회 추가" "$T"
run 0 "규칙에 맞는 커밋" 'git push -u origin good'
branch manual; commit "docs: 손으로 쓴 커밋"
run 0 "트레일러 없는 한국어 커밋" 'git push -u origin manual'
branch english; commit "feat: add list endpoint" "$T"
run 2 "제목에 한글 없음" 'git push -u origin english'
run 0 "dry-run은 검사하지 않음" 'git push --dry-run -u origin english'
run 2 "브랜치 이름 없이 푸시" 'git push'
branch trailers; commit "fix(ui): 버튼 정렬 수정" "$T"$'\n'"$T"
run 2 "트레일러 두 개" 'git push -u origin trailers'
branch wip; commit "wip: 작업 중" "$T"
run 2 "임시 커밋" 'git push -u origin wip'
run 2 "HEAD가 아닌 브랜치를 지정" 'git push origin english'
git -C "$work" switch -q good
run 0 "다른 브랜치의 위반은 상관없음" 'git push origin good'

run 0 "표시 파일 없는 저장소의 강제 푸시" 'git push --force' "$plain"
run 0 "표시 파일 없는 저장소의 스쿼시 머지" 'gh pr merge 3 --squash' "$plain"
run 2 "-C 로 가리킨 저장소 기준" "git -C $work push --force" "$plain"
run 0 "-C 로 가리킨 저장소에 표시 파일 없음" "git -C $plain push --force"

echo '{"hooks": {"history": false, "merge": false, "commits": false}}' > "$work/.claude/ldh-stack.json"
run 0 "history 끔" 'git push --force-with-lease origin +good'
run 0 "merge 끔" 'gh pr merge 3 --squash'
git -C "$work" switch -q english
run 0 "commits 끔" 'git push -u origin english'
echo '{}' > "$work/.claude/ldh-stack.json"
run 2 "빈 설정은 모두 켬" 'git push -u origin english'

printf '통과 %s, 실패 %s\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
