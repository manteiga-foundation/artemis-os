# Interactive Bash startup in Kitty only. Keep the user's regular aliases,
# completion and history. Never change the account's shell or SSH startup.
[[ $- == *i* ]] || return
if [[ -r ~/.bashrc ]]; then source ~/.bashrc; fi

_artemis_welcome() {
    local cols=${COLUMNS:-80} lines=${LINES:-24}
    local -a word=(
        ' █████╗ ██████╗ ████████╗███████╗███╗   ███╗██╗███████╗'
        '██╔══██╗██╔══██╗╚══██╔══╝██╔════╝████╗ ████║██║██╔════╝'
        '███████║██████╔╝   ██║   █████╗  ██╔████╔██║██║███████╗'
        '██╔══██║██╔══██╗   ██║   ██╔══╝  ██║╚██╔╝██║██║╚════██║'
        '██║  ██║██║  ██║   ██║   ███████╗██║ ╚═╝ ██║██║███████║'
        '╚═╝  ╚═╝╚═╝  ╚═╝   ╚═╝   ╚══════╝╚═╝     ╚═╝╚═╝╚══════╝'
    )
    # ArtemisRev2/server/terminal.ts: ANSI Shadow, each row one step darker.
    local -a faces=('243;223;162' '236;208;136' '230;194;113' '224;184;92' '214;162;67' '200;128;0')
    local blue=$'\e[38;2;91;123;224m' mint=$'\e[38;2;143;207;179m'
    local text=$'\e[38;2;204;233;219m' tag=$'\e[38;2;159;182;255m' reset=$'\e[0m'
    local i row face rule system
    if [[ -n ${NO_COLOR:-} || $TERM == dumb ]]; then
        printf '  ARTEMIS OS\n\n'
        return
    fi
    if (( cols < 59 || lines < 18 )); then
        printf '  %sA R T E M I S%s  %sOS%s\n\n' "$tag" "$reset" "$mint" "$reset"
        return
    fi
    printf '\n'
    for i in "${!word[@]}"; do
        face=$'\e[1;38;2;'${faces[i]}m
        row=${word[i]//█/"$face"█"$reset$blue"}
        printf '  %s%s%s\n' "$blue" "$row" "$reset"
    done
    printf -v rule '%55s' ''
    rule=${rule// /─}
    system=$(source /etc/os-release; printf '%s %s' "$NAME" "$VERSION_ID")
    printf '  %sARTEMIS OS  %s//  %sCYBER DEFENSE%s\n' "$mint" "$blue" "$mint" "$reset"
    printf '  %s%s%s\n' "$blue" "$rule" "$reset"
    printf '  %s%-11s%s%.42s%s\n' "$mint" Machine "$text" "$HOSTNAME  ·  $system" "$reset" \
        "$mint" Shell "$text" "Bash ${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}  ·  $(uname -m)" "$reset"
    printf '  %s%s%s\n\n' "$blue" "$rule" "$reset"
}
if [[ -t 1 ]]; then
    [[ ${ARTEMIS_WELCOME:-} == off ]] || _artemis_welcome
    if [[ -z ${NO_COLOR:-} && $TERM != dumb ]]; then
        PS1='  \[\e[38;2;159;182;255m\]◆ \u@\h  \[\e[38;2;143;207;179m\]\w  \[\e[38;2;224;184;92m\]\$\[\e[0m\] '
    fi
fi
unset -f _artemis_welcome
