#! /bin/bash

export red=$'\033[0;31m'
export green=$'\033[0;32m'
export yellow=$'\033[0;33m'
export blue=$'\033[0;34m'
export magenta=$'\033[0;35m'
export cyan=$'\033[0;36m'
export clear=$'\033[0m'
export bold=$'\033[0;1m'
export dim=$'\033[0;2m'
export italic=$'\033[0;3m'
export underline=$'\033[0;4m'
export blinking=$'\033[0;5m'
export reverse=$'\033[0;7m'
export invisible=$'\033[8m'
export uparrow=$'↑'
export rightarrow=$'→'
export dash=$'-'
export x=$'✗'
export wax=$'🝊'
export oil=$'🝆'
export powder=$'🝋'
export thunder=$'☈'
export lightning=$'☇'
export meteor=$'☄'
export peace=$'☮'
export commie=$'☭'
export yang=$'☯'
export penta=$'⛧'
export warn=$'⚠'
export star=$'✯'
export staralt=$'✪'
export flower0=$'⚛'
export flower1=$'❀'
export flower2=$'☸'
export flower3=$'✾'
export flower4=$'❀'
export flower5=$'✵'
export hourglass=$'⧗'
export music=$'𝅘𝅥𝅮'
export sword=$'⚔'
export directory=$'📁'
export lambda=$'Ⲗ'
export ftri=$'🜅'
export popout=$'⎋'
export lilith=$'⚸'
export keyboard=$'⌨'
export sine=$'∿'
export infinity=$'∞'
export pad=$'  '
export linebreak=$'\n'
export line="─────────────────────────────────────────────────────"

pretty_lights() {
  local pad
  pad=$(printf '%*s' "${1:-0}" '')
  cat <<_END_ | sed "s/^/${pad}/"
      BP55555P#
    #${cyan}G55PGGGGGP${clear}?PB&
  B${cyan}55PGGGGGGGGG${clear}J${cyan}GPPG${clear}#
&${cyan}Y5PGGGGGGGGGP${clear}Y${cyan}PBBBG5${clear}P
#${cyan}JGGGGGGGGGP${clear}YY${cyan}GBBBBBBY${clear}B
B${cyan}JGGGGGGGP${clear}55${cyan}GBBBBBBBBY${clear}&
B${cyan}YGGGGGG${clear}JJ${cyan}PGBBBBBBBG5${clear}#
B${cyan}YGGGGGG${clear}JBGP${cyan}5PGGBG5G${clear}&
G${cyan}YGGGGGG${clear}JB${blue}##${clear}BBG${cyan}PY5${clear}#
G${cyan}YGGGGGP${clear}?G${blue}######${clear}BGPP
G${cyan}YGGP${clear}55PGGPPG${blue}B######${clear}5G
P${cyan}YP${clear}5P${blue}B#&&&#${clear}BGPPG${blue}B###${clear}PG
BJP${blue}B&&&&&#&&&&#${clear}BGPP${blue}B${clear}5G
  &BGGG${blue}B#&&&&#&&&#${clear}B5J#
      #BGG${blue}BB#&#${clear}BGGB#
        &#BGPGB&
_END_
}
