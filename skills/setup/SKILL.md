---
name: setup
description: 프로젝트에 ldh-stack의 작업 방식을 심는다. CLAUDE.md에 작업 방식 절을 더하고, 권한 거부 목록을 제안하고, git 규칙 훅을 켜는 표시 파일을 만든다. 사용자가 직접 부를 때만 쓴다.
disable-model-invocation: true
---

# 프로젝트 설정

이 스킬은 `CLAUDE.md`와 권한 설정을 고친다. 둘 다 사용자가 정하는 파일이다. 그래서 사용자가 직접 불렀을 때만 돌고, 바꾸기 전에 바뀔 내용을 보여 주고 확인을 받는다.

## 1. 현재 상태를 본다

- `git rev-parse --show-toplevel`로 저장소 루트를 찾는다. git 저장소가 아니면 멈추고 알린다.
- 루트에서 `CLAUDE.md`, `.claude/settings.json`, `.gitignore`, `.claude/ldh-stack.json`이 있는지 본다.
- `CLAUDE.md`가 있으면 읽고 이미 정해 둔 규칙을 파악한다.

## 2. 바꿀 내용을 보여 주고 확인받는다

네 파일에 무엇이 더해지는지 정리해 보여 준다. 이미 들어 있는 것은 "변경 없음"이라고 적는다. 그다음 전부 적용할지, 일부만 할지, 그만둘지 묻는다.

| 파일 | 더하는 것 | 틀 |
| --- | --- | --- |
| `CLAUDE.md` | "작업 방식" 절 | `${CLAUDE_SKILL_DIR}/templates/workflow.md` |
| `.claude/settings.json` | 권한의 `deny`와 `ask` 항목 | `${CLAUDE_SKILL_DIR}/templates/settings.json` |
| `.gitignore` | `.claude/worktrees/`, `.claude/briefs/`, `.claude/settings.local.json` | 없음 |
| `.claude/ldh-stack.json` | git 규칙 훅을 켜는 표시 파일 | `${CLAUDE_SKILL_DIR}/templates/ldh-stack.json` |

## 3. 적용한다

**`CLAUDE.md`**

- 파일이 없으면 프로젝트 이름을 제목으로 만들고 "작업 방식" 절을 넣는다. 구조와 명령 같은 프로젝트 고유 내용은 내장 `/init`으로 채우라고 알린다.
- "작업 방식" 절이 이미 있으면 그 절에 없는 줄만 더한다.
- 프로젝트가 이미 다르게 정한 줄(예: 스쿼시 머지를 쓴다)은 바꾸지 않는다. 틀과 다른 점을 사용자에게 알린다.
- 화면이 없는 프로젝트면 화면에 관한 줄은 뺀다.

**`.claude/settings.json`**

- 파일이 없으면 틀 그대로 만든다.
- 파일이 있으면 `permissions.deny`와 `permissions.ask`에 없는 항목만 더한다. `allow`와 그 밖의 키는 건드리지 않는다.
- `ask`의 패키지 설치 항목은 이 프로젝트가 쓰는 패키지 관리자의 것만 남긴다. 틀에 없는 관리자(pip, uv, cargo 등)를 쓰면 같은 뜻의 항목으로 바꿔 넣는다.
- 이미 `allow`에 있는 항목과 부딪히는 것은 더하지 않고 알린다.
- 전역 설정(`~/.claude/settings.json`)은 고치지 않는다.

**`.gitignore`**: 세 줄 가운데 없는 줄만 더한다.

**`.claude/ldh-stack.json`**: 틀 그대로 만든다. 이미 있으면 건드리지 않는다.

## 4. 훅이 하는 일을 알린다

표시 파일이 있는 저장소에서는 Claude가 Bash 명령을 돌리기 직전에 세 가지 검사가 돈다. 워커 세션에도 똑같이 걸린다.

| 키 | 막는 것 |
| --- | --- |
| `history` | 강제 푸시, `git rebase`, `git pull --rebase`, `git filter-branch` |
| `merge` | `gh pr merge`의 `--squash`와 `--rebase` |
| `commits` | 푸시하려는 커밋 가운데 `Co-Authored-By` 트레일러가 여러 개인 것, 제목이 `wip`/`tmp`/"미완성"인 것, 제목에 한글이 없는 것 |

- 검사를 끄려면 표시 파일에서 해당 키를 `false`로 바꾼다.
- 표시 파일은 커밋해야 워크트리에서도 켜진다.
- 훅은 `jq`를 쓴다. `jq`가 없으면 아무것도 막지 않는다.

## 5. 커밋

커밋할지 사용자에게 묻는다. 한다면 `${CLAUDE_PLUGIN_ROOT}/rules/git.md`를 따른다: 작업 브랜치를 만들고, 문서 변경(`CLAUDE.md`)과 설정 변경(권한, 표시 파일, `.gitignore`)을 커밋으로 나누고, PR로 올린다. 커밋이 하나도 없는 새 저장소면 main에 바로 커밋한다.

## 하지 않는 것

- 허용 목록(`permissions.allow`)은 넣지 않는다. 프로젝트마다 다르다. 내장 `/fewer-permission-prompts`가 그 일을 한다.
- 구조 설명, 빌드 명령, CI 설정 같은 프로젝트 고유 내용은 쓰지 않는다.
