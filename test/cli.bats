#!/usr/bin/env bats

# shellcheck source=test/helpers.bash
source "${BATS_TEST_DIRNAME:-.}/helpers.bash"

setup() {
  harness_setup
  local name
  for name in $(compgen -v MUSIC_REVAMPED_); do
    unset "${name}"
  done
  unset KODOUGU_THEME KODOUGU_ACCENT NO_COLOR
  export HOME="${BATS_TEST_TMPDIR}/home" REVAMPED_TEST_UNAME_S=Linux
  mkdir -p "${HOME}" "${BATS_TEST_TMPDIR}/stubs"
  harness_hide nowplaying-cli playerctl cmus-remote osascript
  export REVAMPED_TEST_GUM_LOG="${BATS_TEST_TMPDIR}/gum.log"
  : >"${REVAMPED_TEST_GUM_LOG}"
}

hide() {
  local name
  for name in "$@"; do
    rm -f "${BATS_TEST_TMPDIR}/farm/${name}"
  done
}

tool() {
  local -a shell
  read -r -a shell <<<"${REVAMPED_TEST_SHELL:-sh}"
  run "${shell[@]}" "${REVAMPED_TESTS_DIR}/../bin/music-revamped" "$@"
}

tool_by_name() {
  local -a shell
  read -r -a shell <<<"${REVAMPED_TEST_SHELL:-sh}"
  run "${shell[@]}" music-revamped version
}

on_tty() {
  local shell_words
  read -r -a shell_words <<<"${REVAMPED_TEST_SHELL:-sh}"
  run python3 "${REVAMPED_TESTS_DIR}/on_tty.py" "${shell_words[@]}" "${REVAMPED_TESTS_DIR}/../bin/music-revamped"
}

answers() {
  export REVAMPED_TEST_GUM_ANSWERS="${BATS_TEST_TMPDIR}/answers"
  printf '%s\n' "$@" >"${REVAMPED_TEST_GUM_ANSWERS}"
}

@test "cli - version prints the name and version, then the tmux version" {
  # Arrange
  local tmux_version=3.8

  # Act
  REVAMPED_TEST_TMUX_VERSION="${tmux_version}" tool version

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${lines[0]}" =~ ^music-revamped\ [0-9]+\.[0-9]+\.[0-9]+$ ]]
  [[ "${lines[1]}" == "tmux: 3.8" ]]
}

@test "cli - version says tmux is missing when it cannot run" {
  # Arrange
  export REVAMPED_TEST_TMUX_FAIL=1

  # Act
  tool --version

  # Assert
  [[ "${lines[1]}" == "tmux: missing" ]]
}

@test "cli - -V is the version too" {
  # Arrange
  local flag=-V

  # Act
  tool "${flag}"

  # Assert
  [[ "${lines[0]}" == music-revamped\ * ]]
}

@test "cli - help prints the plain page" {
  # Arrange
  local command=help

  # Act
  tool "${command}"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${lines[0]}" == "music-revamped - now playing in the status bar" ]]
  [[ "${output}" == *"tmux options:"* ]]
}

@test "cli - help is drawn with gum format where gum draws" {
  # Arrange
  local gum=1

  # Act
  REVAMPED_TEST_GUM="${gum}" tool --help

  # Assert
  [[ "${status}" -eq 0 ]]
  grep -q '^format --theme pink' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - doctor lists every tool and exits 0" {
  # Arrange
  local tmux_version=3.6

  # Act
  REVAMPED_TEST_TMUX_VERSION="${tmux_version}" tool doctor

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${lines[0]}" =~ ^tmux\ +ok\ +.*,\ 3\.6$ ]]
  [[ "${output}" =~ player\ +warn\ +no\ player\ to\ read ]]
  [[ "${output}" =~ controls\ +warn\ +no\ player\ to\ control ]]
  [[ "${output}" =~ awk\ +ok ]]
}

@test "cli - doctor exits 1 when a required tool is missing" {
  # Arrange
  hide date

  # Act
  tool doctor

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" =~ date\ +missing\ +required ]]
}

@test "cli - doctor draws a table and a closing sentence where gum draws" {
  # Arrange
  local gum=1

  # Act
  REVAMPED_TEST_GUM="${gum}" tool doctor

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"Ready. Every tool music-revamped needs is here."* ]]
}

@test "cli - doctor names the missing tools where gum draws" {
  # Arrange
  local gum=1
  REVAMPED_TEST_GUM="${gum}" hide date

  # Act
  REVAMPED_TEST_GUM="${gum}" tool doctor

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == *"1 required tool(s) missing"* ]]
}

@test "cli - an unknown command is a usage error" {
  # Arrange
  local command=bogus

  # Act
  tool "${command}"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "music-revamped: unknown command 'bogus'. run 'music-revamped help' for usage." ]]
}

@test "cli - an unknown option is a usage error" {
  # Arrange
  local option=--bogus

  # Act
  tool "${option}"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "music-revamped: unknown option '--bogus'. run 'music-revamped help' for usage." ]]
}

@test "cli - --theme without a value is a usage error" {
  # Arrange
  local option=--theme

  # Act
  tool "${option}"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "music-revamped: option '--theme' needs a value. run 'music-revamped help' for usage." ]]
}

@test "cli - an unknown theme names the themes" {
  # Arrange
  local theme=solarized

  # Act
  tool --theme "${theme}" version

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "music-revamped: --theme must be one of kodougu, catppuccin-mocha, catppuccin-latte, dracula, nord, gruvbox, tokyo-night, mono, got: solarized" ]]
}

@test "cli - --theme=NAME picks the theme" {
  # Arrange
  local gum=1

  # Act
  REVAMPED_TEST_GUM="${gum}" tool --theme=nord help

  # Assert
  [[ "${status}" -eq 0 ]]
  grep -q '^format --theme dark' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - the tool's environment variable picks the theme" {
  # Arrange
  local gum=1
  export MUSIC_REVAMPED_THEME=catppuccin-latte

  # Act
  REVAMPED_TEST_GUM="${gum}" tool help

  # Assert
  grep -q '^format --theme light' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - KODOUGU_THEME picks the theme when the tool's variable is unset" {
  # Arrange
  local gum=1
  export KODOUGU_THEME=dracula

  # Act
  REVAMPED_TEST_GUM="${gum}" tool help

  # Assert
  grep -q '^format --theme dracula' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - the tmux option picks the theme when nothing else does" {
  # Arrange
  local gum=1
  REVAMPED_TEST_GUM="${gum}" tmux set-option -gq @revamped_theme tokyo-night

  # Act
  REVAMPED_TEST_GUM="${gum}" tool help

  # Assert
  grep -q '^format --theme tokyo-night' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - a bare run without a terminal is a usage error" {
  # Arrange
  local stdin=/dev/null

  # Act
  tool <"${stdin}"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "music-revamped: no command given. run 'music-revamped help' for usage." ]]
}

@test "cli - the gum menu runs doctor" {
  # Arrange
  local gum=1
  REVAMPED_TEST_GUM="${gum}" answers "Check this machine"

  # Act
  REVAMPED_TEST_GUM="${gum}" tool

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"Ready. Every tool music-revamped needs is here."* ]]
}

@test "cli - the gum menu shows help" {
  # Arrange
  local gum=1
  REVAMPED_TEST_GUM="${gum}" answers Help

  # Act
  REVAMPED_TEST_GUM="${gum}" tool

  # Assert
  [[ "${status}" -eq 0 ]]
  grep -q '^format ' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - a cancelled gum menu exits 1" {
  # Arrange
  local gum=1
  REVAMPED_TEST_GUM="${gum}" answers '<cancel>'

  # Act
  REVAMPED_TEST_GUM="${gum}" tool

  # Assert
  [[ "${status}" -eq 1 ]]
}

@test "cli - the plain menu on a terminal takes a numbered choice" {
  # Arrange
  hide gum

  # Act
  on_tty <<<"5"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"What would you like to do?"* ]]
  [[ "${output}" == *"music-revamped - now playing"* ]]
}

@test "cli - the menu's second choice lists the bindings" {
  # Arrange
  hide gum

  # Act
  on_tty <<<"2"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"bind-key -N Music menu M-m display-menu -T Music"* ]]
}

@test "cli - the menu's third choice applies the bindings and counts one key" {
  # Arrange
  hide gum

  # Act
  on_tty <<<"3"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"Applied. 1 key is bound."* ]]
}

@test "cli - the menu's third choice counts every key that is set" {
  # Arrange
  export MUSIC_REVAMPED_NEXT_KEY=F6
  export MUSIC_REVAMPED_PREV_KEY=F7
  hide gum

  # Act
  on_tty <<<"3"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"Applied. 3 keys are bound."* ]]
}

@test "cli - the menu's fourth choice checks this machine" {
  # Arrange
  local row='player +warn +no player to read'
  hide gum

  # Act
  on_tty <<<"4"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" =~ ${row} ]]
}

@test "cli - the plain menu refuses a number it does not list" {
  # Arrange
  hide gum

  # Act
  on_tty <<<"9"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == *"unknown choice '9'"* ]]
}

@test "cli - the plain menu refuses a word" {
  # Arrange
  hide gum

  # Act
  on_tty <<<"two"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == *"unknown choice 'two'"* ]]
}

@test "cli - the plain menu takes the first choice on Enter" {
  # Arrange
  hide gum

  # Act
  on_tty <<<""

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"Refreshed. Nothing is playing."* ]]
}

@test "cli - a usage error is a log line where gum draws" {
  # Arrange
  local gum=1

  # Act
  REVAMPED_TEST_GUM="${gum}" tool bogus

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "ERROR music-revamped: unknown command 'bogus'. run 'music-revamped help' for usage." ]]
  grep -q -- '--bold -- ERROR$' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - the tool runs from PATH by its bare name" {
  # Arrange
  local bin="${REVAMPED_TESTS_DIR}/../bin"
  PATH="${bin}:${PATH}"
  cd "${bin}"

  # Act
  tool_by_name

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${lines[0]}" == music-revamped\ * ]]
}

@test "cli - an inherited internal variable is ignored" {
  # Arrange
  export REVAMPED_UI_THEME=solarized
  export REVAMPED_UI_NAME=impostor

  # Act
  tool version

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${lines[0]}" == music-revamped\ * ]]
}

@test "cli - the tool's accent variable colours the header" {
  # Arrange
  local gum=1
  local music_revamped_accent="#112233"
  local kodougu_accent="#445566"
  REVAMPED_TEST_GUM="${gum}" MUSIC_REVAMPED_ACCENT="${music_revamped_accent}" KODOUGU_ACCENT="${kodougu_accent}" answers Help

  # Act
  REVAMPED_TEST_GUM="${gum}" MUSIC_REVAMPED_ACCENT="${music_revamped_accent}" KODOUGU_ACCENT="${kodougu_accent}" tool

  # Assert
  [[ "${status}" -eq 0 ]]
  grep -q -- '--foreground #112233 --bold -- music-revamped' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - KODOUGU_ACCENT colours the header when the tool's accent is unset" {
  # Arrange
  local gum=1
  local kodougu_accent="#445566"
  REVAMPED_TEST_GUM="${gum}" KODOUGU_ACCENT="${kodougu_accent}" answers Help

  # Act
  REVAMPED_TEST_GUM="${gum}" KODOUGU_ACCENT="${kodougu_accent}" tool

  # Assert
  grep -q -- '--foreground #445566 --bold -- music-revamped' "${REVAMPED_TEST_GUM_LOG}"
}

@test "cli - a malformed accent is a bad value" {
  # Arrange
  local music_revamped_accent=purple

  # Act
  MUSIC_REVAMPED_ACCENT="${music_revamped_accent}" tool version

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "music-revamped: MUSIC_REVAMPED_ACCENT must be a colour such as #CBA6F7, got: purple" ]]
}
