def strip:
  gsub("<<-?[ \\t]*[\"']?(?<d>[A-Za-z_][A-Za-z0-9_]*)[\"']?(?<rest>[^\\n]*)\\n(?:(?:.|\\n)*?\\n)?[ \\t]*\\k<d>(?=\\n|$)"; .rest)
  | gsub("'[^']*'"; "''")
  | gsub("\"(?:\\\\.|[^\"\\\\])*\""; "\"\"");

def prefixless:
  sub("^\\s+"; "")
  | sub("^(?:(?:command|exec|time|nohup|env|[A-Za-z_][A-Za-z0-9_]*=\\S*)\\s+)+"; "");

def gitparse:
  def go($t; $dir):
    if ($t | length) == 0 then {sub: null, rest: [], dir: $dir}
    elif $t[0] == "-C" then go($t[2:]; $t[1])
    elif ($t[0] | IN("-c", "--git-dir", "--work-tree", "--namespace", "--exec-path")) then go($t[2:]; $dir)
    elif ($t[0] | startswith("-")) then go($t[1:]; $dir)
    else {sub: $t[0], rest: $t[1:], dir: $dir} end;
  go(.; null);

def short($c): any(.[]; test("^-[A-Za-z]*" + $c + "[A-Za-z]*$"));

def positional:
  . as $r
  | [range(0; length) as $i
     | select(($r[$i] | startswith("-") | not)
         and ($i == 0 or ($r[$i - 1] | IN("-o", "--push-option", "--repo", "--receive-pack", "--exec") | not)))
     | $r[$i]];

def push_findings:
  . as $r
  | ($r | positional | .[1:]) as $specs
  | if ($r | any(. == "--force" or startswith("--force-with-lease") or . == "--force-if-includes" or . == "--mirror"))
       or ($r | short("f"))
       or ($specs | any(startswith("+")))
    then [{kind: "history", why: "force"}]
    elif ($r | any(. == "--delete" or . == "--dry-run" or . == "--tags")) or ($r | short("d")) or ($r | short("n"))
       or (($specs | length) > 0 and ($specs | all(startswith(":"))))
    then []
    else [{kind: "push",
           all: ($r | any(. == "--all" or . == "--branches")),
           srcs: ($specs | map(split(":")[0]) | map(select(length > 0)))}]
    end;

def git_findings:
  . as $g
  | (if $g.sub == "rebase" and ($g.rest | any(. == "--abort" or . == "--quit") | not) then [{kind: "history", why: "rebase"}]
     elif $g.sub == "pull" and ($g.rest | any(. == "--rebase" or . == "-r" or (startswith("--rebase=") and . != "--rebase=false"))) then [{kind: "history", why: "rebase"}]
     elif $g.sub == "filter-branch" or $g.sub == "filter-repo" then [{kind: "history", why: "rewrite"}]
     elif $g.sub == "push" then ($g.rest | push_findings)
     else [] end)
  | map(. + {dir: $g.dir});

def gh_findings:
  if .[1:3] == ["pr", "merge"]
     and ((.[3:] | any(. == "--squash" or . == "--rebase")) or (.[3:] | map(select(test("^-[A-Za-z]+$"))) | any(test("[sr]"))))
  then [{kind: "merge", why: "method", dir: null}]
  else [] end;

reduce ((.tool_input.command // "")
        | strip
        | [splits("[;|&\\n(){}`]+")]
        | map(prefixless | select(length > 0) | [scan("\\S+")])
        | .[]) as $t
  ({dir: null, out: []};
   if $t[0] == "cd" and ($t | length) > 1 then .dir = $t[1]
   elif ($t[0] | test("(^|/)git$")) then .dir as $d | .out += ($t[1:] | gitparse | git_findings | map(.dir = (.dir // $d)))
   elif ($t[0] | test("(^|/)gh$")) then .dir as $d | .out += ($t | gh_findings | map(.dir = $d))
   else . end)
| .out
