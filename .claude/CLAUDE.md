# ldh-stack

관리자 방식으로 일하기 위한 Claude Code 플러그인이다. 스킬, 규칙 문서, 훅으로 이루어져 있다. 이 파일은 이 저장소를 고칠 때의 규칙이다(플러그인을 설치한 쪽에는 읽히지 않는다).

## 구조

- `.claude-plugin/plugin.json`: 플러그인 매니페스트. `.claude-plugin/marketplace.json`: 이 저장소를 마켓플레이스로 쓰기 위한 목록.
- `skills/<이름>/SKILL.md`: 스킬. `/ldh-stack:<이름>`으로 불린다. 보조 파일은 스킬 폴더 안에 두고 `${CLAUDE_SKILL_DIR}`로 가리킨다.
- `rules/*.md`: 스킬들이 함께 읽는 규칙 문서. 스킬에서는 `${CLAUDE_PLUGIN_ROOT}/rules/...`로 가리킨다.
- `hooks/hooks.json`: 훅 등록. `hooks/pre-bash.sh`가 Bash 명령마다 돌고, 명령 분석은 `hooks/command.jq`가 한다. `.claude/ldh-stack.json`이 있는 저장소에서만 검사한다.
- `tests/hooks-test.sh`: 훅 시험.

## 내용을 넣을 때

- 새 스킬, 규칙, 훅을 넣기 전에 무엇을 넣을지 목록으로 먼저 사용자에게 알린다.
- 공개 저장소다. 이메일, 회사 이름, 특정 프로젝트의 이름과 숫자, 로컬 절대 경로, 사용자의 말 원문은 넣지 않는다. 규칙의 이유는 풀어서 적는다.
- 기기나 로컬 환경에 따라 달라지는 것(메모리 크기, 부하 기준, 동시에 돌릴 명령 수)은 넣지 않는다. 프로젝트마다 다른 값은 지침 틀의 빈칸으로 남긴다.
- 문서는 한국어로, "~한다"로 끝나는 문장으로 쓴다. 규칙에는 이유를 함께 적고, 금지에는 범위를 적는다. GitHub 저장소 설명은 영어로 쓴다.
- 같은 규칙이 `rules/`, `skills/brief/templates/common.md`, `skills/setup/templates/workflow.md` 세 곳에 있다. 하나를 고치면 나머지도 맞춘다.
- 훅은 걸리면 안 되는 명령을 막지 않는 것이 먼저다. 새 검사를 넣으면 막아야 할 경우와 막으면 안 되는 경우를 둘 다 `tests/hooks-test.sh`에 넣는다.

## 고친 뒤

- `claude plugin validate . --strict`와 `bash tests/hooks-test.sh`가 통과해야 한다.
- `README.md`의 스킬 표, 훅 표, 규칙 표를 실제 파일과 맞춘다.
- 커밋과 PR은 `rules/git.md`를 따른다.
- 버전(`.claude-plugin/plugin.json`의 `version`)은 사용자가 시켰을 때, 작업 묶음당 한 번만 올린다. 버전이 같으면 설치한 쪽에 새 내용이 전달되지 않으니, 묶음이 끝나면 올릴지 사용자에게 묻는다.
