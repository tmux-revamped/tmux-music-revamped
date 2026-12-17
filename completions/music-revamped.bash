# shellcheck shell=bash

_music_revamped_reply() {
  local words
  words=$(compgen "$@") || :
  IFS=$'\n' read -r -d '' -a COMPREPLY <<<"${words}" || :
}

_music_revamped() {
  local cur prev
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD - 1]}"

  case "${prev}" in
  --theme)
    _music_revamped_reply -W "kodougu catppuccin-mocha catppuccin-latte dracula nord gruvbox tokyo-night mono" -- "${cur}" || :
    return
    ;;
  --auto-hide)
    _music_revamped_reply -W "0 1" -- "${cur}" || :
    return
    ;;
  --render)
    _music_revamped_reply -W "jobs options" -- "${cur}" || :
    return
    ;;
  --menu-key | --playpause-key | --next-key | --prev-key | --interval | --format | --max-len | --before | --after | --playing-icon | --paused-icon | --stopped-icon | --unknown-icon | --progress-width | --progress-full | --progress-empty | --time-format | --medium | --compact)
    return
    ;;
  *) ;;
  esac

  _music_revamped_reply -W "apply list status refresh play-pause next prev daemon doctor version help --json --theme --menu-key --playpause-key --next-key --prev-key --interval --format --max-len --before --after --auto-hide --playing-icon --paused-icon --stopped-icon --unknown-icon --progress-width --progress-full --progress-empty --time-format --render --medium --compact" -- "${cur}" || :
}

complete -F _music_revamped music-revamped
