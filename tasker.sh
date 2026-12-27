#!/usr/bin/env zsh

_tasker_dir=${${(%):-%x}:A:h}

tasker() {
    emulate -L zsh
    local id=${2-}
    case ${1-} in
        ''|-h|--help)
            cat <<'HELP'
  tasker            Show help
  tasker new ID     Create a task and enter its directory
  tasker open ID    Change to the task directory
HELP
            return ;;
        new|open) ;;
        *)
            printf 'Unknown command "%s". Run tasker for help.\n' "$1" >&2
            return 2 ;;
    esac

    if [[ $# != 2 || ! $id =~ '^[a-zA-Z0-9-]+$' ]]; then
        printf 'Expected one task ID containing only English letters, digits and hyphens.\n' >&2
        return 2
    fi

    local dest="$_tasker_dir/tasks/$id"
    if [[ $1 == open ]]; then
        if [[ ! -d $dest ]]; then
            printf 'Task %s does not exist.\n' "$id" >&2
            return 1
        fi
        builtin cd -- "$dest"
        return
    fi

    if [[ -e $dest || -L $dest ]]; then
        printf 'Task %s already exists.\n' "$id" >&2
        return 1
    fi

    mkdir -p "$_tasker_dir/tasks" && mkdir "$dest" || return 1
    local file content complete=false token='{{TASK_ID}}'
    {
        cp -R "$_tasker_dir/template/." "$dest/" || return 1
        # Regular files only, including hidden files. Skip binary data containing NUL.
        for file in "$dest"/**/*(ND.); do
            [[ -r $file ]] || { print -u2 -r -- "Could not read $file"; return 1; }
            if ! IFS= read -r -d '' content < "$file" && [[ $content == *'{{TASK_ID}}'* ]]; then
                print -rn -- "${content//$token/$id}" > "$file" || return 1
            fi
        done
        complete=true
    } always {
        if [[ $complete == false ]]; then
            rm -rf -- "$dest"
        fi
    }
    printf 'Task %s created.\n' "$id"
    builtin cd -- "$dest"
}

_tasker() {
    if (( CURRENT == 2 )); then
        compadd new open
    fi
}

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then
    tasker "$@"
elif (( $+functions[compdef] )); then
    compdef _tasker tasker
fi
