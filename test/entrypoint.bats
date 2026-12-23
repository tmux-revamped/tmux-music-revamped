#!/usr/bin/env bats

# shellcheck source=test/server_helpers.bash
source "${BATS_TEST_DIRNAME:-.}/server_helpers.bash"

bats_require_minimum_version 1.5.0

everything() {
  local options
  options=$(tmux show-options -g)
  grep -vE '@music_revamped_(status|title|artist|position|duration)' <<<"${options}"
  tmux list-keys
}

@test "entrypoint - git tracks the entry point and the tool as executable" {
  # Arrange
  local modes

  # Act
  modes=$(git -C "${ROOT}" ls-files --stage -- music-revamped.tmux bin/music-revamped)

  # Assert
  run awk '$1 != "100755" { bad++ } END { print NR ":" bad + 0 }' <<<"${modes}"
  [[ "${output}" == "2:0" ]]
}

@test "entrypoint - loading binds the menu on M-m and turns each placeholder into its job" {
  # Arrange
  local keys
  tmux set-option -g @revamped_breakpoints off
  tmux set-option -g status-right '#{music_icon} #{music} | #{music_time} end'

  # Act
  load_plugin

  # Assert
  keys=$(prefix_keys)
  run grep -c -x 'M-m' <<<"${keys}"
  [[ "${output}" == "1" ]]
  run tmux show-option -gqv status-right
  [[ "${output}" == "#('${ROOT}/bin/music-revamped' status icon) #('${ROOT}/bin/music-revamped' status now) | #('${ROOT}/bin/music-revamped' status time) end" ]]
  wait_for host_shows "> So #S What - Miles Davis | 0:30/1:00 end"
}

host_walk() {
  while [[ "$#" -ge 2 ]]; do
    command tmux -S "${HOST}" resize-window -t host -x "$1"
    wait_for host_shows "$2" && printf '%s|' "$1"
    shift 2
  done
}

@test "entrypoint - a client draws the full, medium and compact forms as its width crosses the breakpoints" {
  # Arrange
  tmux set-option -g @music_revamped_progress_full '='
  tmux set-option -g @music_revamped_progress_empty '-'
  tmux set-option -g status-right '[#{music_icon}][#{music_time}][#{music_progress}]'
  load_plugin

  # Act
  run host_walk 250 '[>][0:30/1:00][=====-----]' 150 '[>][0:30][]' 90 '[>][][]'

  # Assert
  [[ "${output}" == "250|150|90|" ]]
}

@test "entrypoint - a client draws each placeholder's full, medium and compact form as its width crosses the breakpoints" {
  # Arrange
  tmux set-option -g @music_revamped_max_len 8
  tmux set-option -g @music_revamped_progress_full '='
  tmux set-option -g @music_revamped_progress_empty '-'
  tmux set-option -g @music_revamped_medium all
  tmux set-option -g @music_revamped_compact all
  tmux set-option -g status-right '[#{music}][#{music_title}][#{music_progress}][#{music_time}]'
  load_plugin

  # Act
  run host_walk 250 '[So #S Wh... - Miles Da...][So #S Wh...][=====-----][0:30/1:00]' 150 '[So #S Wh...][So #...][==---][0:30]' 90 '[So #S What - Miles Davis][So #S What][==---][0:30]'

  # Assert
  [[ "${output}" == "250|150|90|" ]]
}

@test "entrypoint - loading twice changes nothing" {
  # Arrange
  local before after
  tmux set-option -g status-right '#{music} end'
  load_plugin
  before=$(everything)

  # Act
  load_plugin

  # Assert
  after=$(everything)
  diff <(printf '%s\n' "${before}") <(printf '%s\n' "${after}")
}

@test "entrypoint - a format given in the environment reaches the status job with its percent signs whole" {
  # Arrange
  tmux set-option -g @revamped_breakpoints off
  tmux set-environment -g MUSIC_REVAMPED_FORMAT '%s, by %s'
  tmux set-option -g status-right '#{music} end'

  # Act
  load_plugin

  # Assert
  wait_for host_shows "So #S What, by Miles Davis end"
}

@test "entrypoint - a checkout whose path holds a space, a quote, a hash and a percent sign loads, shows the track and takes its key" {
  # Arrange
  local copy="${BATS_TEST_TMPDIR}/it's #1 50% plug in"
  mkdir -p "${copy}"
  cp -R "${ROOT}/bin" "${ROOT}/lib" "${ROOT}/music-revamped.tmux" "${copy}/"
  tmux set-option -g @revamped_breakpoints off
  tmux set-option -g status-right '#{music} end'
  load_plugin "${copy}"
  wait_for host_shows "So #S What - Miles Davis end"
  press C-b M-m
  wait_for host_shows "Play/Pause"

  # Act
  press n

  # Assert
  wait_for asked "-n"
  wait_for host_shows "Next Song - Miles Davis end"
}

@test "entrypoint - a default key someone else holds is left alone, and one the person names is bound" {
  # Arrange
  local table
  tmux bind-key -T prefix M-m display-message taken
  tmux bind-key -T prefix x display-message taken-too
  setting next_key x

  # Act
  load_plugin

  # Assert
  table=$(tmux list-keys -T prefix)
  run grep -c 'M-m  *display-message taken' <<<"${table}"
  [[ "${output}" == "1" ]]
  run grep -c 'music-revamped. next' <<<"${table}"
  [[ "${output}" == "1" ]]
}

@test "entrypoint - a key set to off binds nothing" {
  # Arrange
  local table
  setting menu_key off

  # Act
  load_plugin

  # Assert
  table=$(tmux list-keys -T prefix)
  run grep -c 'music-revamped' <<<"${table}"
  [[ "${output}" == "0" ]]
}

@test "entrypoint - a value of several lines in every option the loader reads keeps apply working and turns the placeholder into its published option" {
  # Arrange
  local loaded loaded_names several=$'/ 8%\n/System/Volumes/VM 3%\n/x 1%'
  loaded_names=$(sh -c '. "$1/lib/state.sh" && printf "%s\n" "${MUSIC_REVAMPED_SETTINGS}" | cut -f 1 && printf "%s\n" ${MUSIC_REVAMPED_LIVE:-}' sh "${ROOT}")
  while IFS= read -r loaded; do
    case "${loaded}" in
    '' | *key* | render) continue ;;
    *) tmux set-option -g "@music_revamped_${loaded}" "${several}" ;;
    esac
  done <<<"${loaded_names}"
  tmux set-option -g @revamped_breakpoints "${several}"
  tmux set-option -g @music_revamped_render options
  tmux set-option -g status-right '#{music} end'

  # Act
  tmux run-shell "'${ROOT}/music-revamped.tmux' >'${BATS_TEST_TMPDIR:?}/apply.out' 2>&1; echo \$? >'${BATS_TEST_TMPDIR}/apply.code'"

  # Assert
  run cat "${BATS_TEST_TMPDIR}/apply.code" "${BATS_TEST_TMPDIR}/apply.out"
  [[ "${output}" == "0" ]]
  run tmux show-option -gqv status-right
  [[ "${output}" == '#{?#{e|>=:#{client_width},200},#{E:@music_revamped_out_now},#{?#{e|>=:#{client_width},120},,}} end' ]]
}

@test "entrypoint - a status line of several lines keeps them and has its placeholder replaced" {
  # Arrange
  tmux set-option -g @revamped_breakpoints off
  tmux set-option -g @music_revamped_render options
  tmux set-option -g status-right $'a\n#{music} \\n\nb'

  # Act
  tmux run-shell "'${ROOT}/music-revamped.tmux' >'${BATS_TEST_TMPDIR}/apply.out' 2>&1; echo \$? >'${BATS_TEST_TMPDIR}/apply.code'"

  # Assert
  run cat "${BATS_TEST_TMPDIR}/apply.code" "${BATS_TEST_TMPDIR}/apply.out"
  [[ "${output}" == "0" ]]
  run tmux -u show-option -gqv status-right
  [[ "${output}" == $'a\n#{E:@music_revamped_out_now} \\n\nb' ]]
}

@test "entrypoint - a plan argument of several lines prints on one line and reaches tmux whole" {
  # Arrange
  local -a shell
  read -r -a shell <<<"${REVAMPED_TEST_SHELL:-sh}"
  local value=$'one\n"two" \\n' script="REVAMPED_LIB=\$1/lib; . \"\${REVAMPED_LIB}/music.sh\"; MUSIC_REVAMPED_PLAN=; music_revamped_emit set-option -g @several \"\$2\"; music_revamped_lines; music_revamped_json; music_revamped_send; MUSIC_REVAMPED_PLAN=; music_revamped_emit set-option -g @again \"\$2\"; music_revamped_send_each"

  # Act
  TMUX="${TMUX_SOCKET},1,0" run "${shell[@]}" -c "${script}" sh "${ROOT}" "${value}"

  # Assert
  [[ "${lines[0]}" == 'set-option -g @several one\n"two" \\n' ]]
  [[ "${lines[1]}" == '{"bindings":[["set-option","-g","@several","one\n\"two\" \\n"]]}' ]]
  run tmux -u show-option -gqv @several
  [[ "${output}" == "${value}" ]]
  run tmux -u show-option -gqv @again
  [[ "${output}" == "${value}" ]]
}
