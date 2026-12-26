# ldh-stack

Claude Code에서 **관리자 방식**으로 일하기 위한 플러그인이다. 스킬, 규칙 문서, git 규칙 훅으로 이루어져 있다.

사용자는 방향만 짧게 말한다. 관리자 세션이 그 말을 일로 쪼개고, 지침 문서를 써서 워커 세션들에 맡기고, 올라온 PR을 위험도에 맞춰 검증해 머지하고, 결과부터 보고한다.

## 필요한 것

- [Claude Code](https://code.claude.com)
- `git`, [`gh`](https://cli.github.com) (GitHub CLI)
- `hc`: 터미널 세션을 띄우고 살려 두는 CLI. 워커 세션을 띄우는 `spawn` 스킬이 쓴다.
- `jq`: 훅이 쓴다. 없으면 훅이 아무것도 막지 않는다.

## 설치

Claude Code 세션에서 친다.

```
/plugin marketplace add ldhbenecia/ldh-stack
/plugin install ldh-stack@ldh-stack
```

새 버전을 받을 때는 `/plugin marketplace update ldh-stack` 뒤에 `/plugin`의 Installed 탭에서 업데이트하고 `/reload-plugins`를 친다.

## 스킬

| 명령 | 하는 일 |
| --- | --- |
| `/ldh-stack:setup` | 프로젝트에 작업 방식을 심는다. `CLAUDE.md`에 작업 방식 절을 더하고, 권한 거부 목록을 제안하고, 훅을 켜는 표시 파일을 만든다. 사용자가 직접 부를 때만 돈다. |
| `/ldh-stack:manager [할 일]` | 관리자 모드를 시작한다. 일을 쪼개고, 결정하고, 머지하고, 결과부터 보고한다. 금지된 일과 되돌릴 수 없는 일에서만 멈춘다. |
| `/ldh-stack:brief [차례 이름]` | 워커 세션에 줄 지침 문서를 쓴다. 공통 문서, 역할별 문서, 검증 문서의 틀이 들어 있다. |
| `/ldh-stack:spawn [역할...]` | 워크트리를 만들고 `hc`로 워커 세션을 띄운다. 끝난 세션의 정리도 다룬다. |
| `/ldh-stack:verify [PR 번호...]` | PR을 위험도 세 단계로 검증하고 머지 커밋으로 머지한다. 밀린 PR을 통합 브랜치 하나로 넣는 방법도 있다. |
| `/ldh-stack:wrap` | 차례를 마무리한다. 새 일을 멈추고, 세션과 워크트리를 정리하고, 기록하고, 최종 보고한다. |

`setup`을 뺀 스킬은 명령으로 부르지 않아도 대화의 흐름에 맞으면 Claude가 스스로 불러 쓴다(예: "마무리하자"라고 하면 `wrap`).

## 한 차례의 흐름

```
사용자의 지시
  → manager: 일을 쪼개고 계획을 알린다
  → brief:   지침 문서를 쓴다
  → spawn:   워커 세션을 띄운다
  → 워커:    현재 상태를 보고 계획을 보낸 뒤 PR을 올린다
  → verify:  위험도에 맞춰 검증하고 머지한다
  → wrap:    "마무리"라고 하면 정리하고 최종 보고한다
```

## 훅

Claude가 Bash 명령을 돌리기 직전에 git 규칙을 검사해서 위반이면 막고 이유를 알려 준다. 워커 세션에도 똑같이 걸린다.

`/ldh-stack:setup`을 돌린 저장소, 곧 `.claude/ldh-stack.json`이 있는 저장소에서만 동작한다. 그 파일이 없는 저장소에서는 아무것도 하지 않는다.

| 키 | 막는 것 |
| --- | --- |
| `history` | 강제 푸시(`--force`, `-f`, `--force-with-lease`, `+브랜치`), `git rebase`, `git pull --rebase`, `git filter-branch` |
| `merge` | `gh pr merge`의 `--squash`와 `--rebase` |
| `commits` | 푸시하려는 커밋 가운데 `Co-Authored-By` 트레일러가 여러 개인 것, 제목이 `wip`/`tmp`/"미완성"인 것, 제목에 한글이 없는 것 |

검사를 끄려면 그 저장소의 `.claude/ldh-stack.json`에서 해당 키를 `false`로 바꾼다.

```json
{
  "hooks": {
    "history": true,
    "merge": true,
    "commits": false
  }
}
```

## 규칙 문서

`rules/`에 있다. 관리자 스킬이 시작할 때 읽고, 워커 지침의 틀과 `setup`이 넣는 작업 방식 절에도 같은 내용이 들어 있다. 프로젝트의 `CLAUDE.md`가 다르게 정한 것은 프로젝트 쪽을 따른다.

| 파일 | 내용 |
| --- | --- |
| `rules/git.md` | 한국어 커밋, 논리적 커밋, `--no-track` 브랜치, 머지 커밋으로만 머지, rebase와 강제 푸시 금지, PR은 적게 크게, 버전과 릴리스 |
| `rules/code.md` | 주석은 기본 0개, 폐기된 API 금지, 외부 값은 공식 출처 확인, 새 의존성은 승인 뒤에 |
| `rules/report.md` | 시작 전에 설명, 결과부터 짧게, 잰 것과 재지 않은 것 구분 |
| `rules/permissions.md` | 승인은 그 건에 한함, 막힌 동작을 우회하지 않기, 되돌릴 수 없는 일은 묻기 |
| `rules/screen.md` | 화면이 있는 프로젝트의 화면 확인 방법 |

## 라이선스

MIT
