# ldh-stack

Claude Code에서 **관리자 방식**으로 일하기 위한 스킬 묶음이다.

사용자는 방향만 짧게 말한다. 관리자 세션이 그 말을 일로 쪼개고, 지침 문서를 써서 워커 세션들에 맡기고, 올라온 PR을 위험도에 맞춰 검증해 머지하고, 결과부터 보고한다.

## 필요한 것

- [Claude Code](https://code.claude.com)
- `git`, [`gh`](https://cli.github.com) (GitHub CLI)
- `hc`: 터미널 세션을 띄우고 살려 두는 CLI. 워커 세션을 띄우는 `spawn` 스킬이 쓴다(`hc run`, `hc ls`, `hc read`, `hc keys`, `hc kill`).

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
| `/ldh-stack:manager [할 일]` | 관리자 모드를 시작한다. 일을 쪼개고, 결정하고, 머지하고, 결과부터 보고한다. 금지된 일과 되돌릴 수 없는 일에서만 멈춘다. |
| `/ldh-stack:brief [차례 이름]` | 워커 세션에 줄 지침 문서를 쓴다. 공통 문서, 역할별 문서, 검증 문서의 틀이 들어 있다. |
| `/ldh-stack:spawn [역할...]` | 워크트리를 만들고 `hc`로 워커 세션을 띄운다. 끝난 세션의 정리도 다룬다. |
| `/ldh-stack:verify [PR 번호...]` | PR을 위험도 세 단계로 검증하고 머지 커밋으로 머지한다. 밀린 PR을 통합 브랜치 하나로 넣는 방법도 있다. |
| `/ldh-stack:wrap` | 차례를 마무리한다. 새 일을 멈추고, 세션과 워크트리를 정리하고, 기록하고, 최종 보고한다. |

명령으로 부르지 않아도 대화의 흐름에 맞으면 Claude가 스스로 불러 쓴다(예: "마무리하자"라고 하면 `wrap`).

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

## 규칙 문서

`rules/`에 있다. 관리자 스킬이 시작할 때 읽고, 워커 지침의 틀에도 같은 내용이 들어 있다. 프로젝트의 `CLAUDE.md`가 다르게 정한 것은 프로젝트 쪽을 따른다.

| 파일 | 내용 |
| --- | --- |
| `rules/git.md` | 한국어 커밋, 논리적 커밋, 머지 커밋으로만 머지, rebase와 강제 푸시 금지, 트레일러 하나 |
| `rules/code.md` | 주석 최소, 폐기된 API 금지, 새 의존성은 승인 뒤에 |
| `rules/report.md` | 결과부터 짧게, 잰 것과 재지 않은 것 구분, 사용자의 말은 그대로 인용 |
| `rules/permissions.md` | 막힌 동작을 우회하지 않기, 되돌릴 수 없는 일은 묻기 |
| `rules/screen.md` | 화면이 있는 프로젝트의 화면 확인 방법 |

## 라이선스

MIT
