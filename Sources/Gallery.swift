import SwiftUI

struct ModIdea: Identifiable {
    let id: String   // folder name and keyword
    let name: String
    let detail: String
    let app: String
    let script: String
}

/// Ready-made script mods. Every line a script prints is: title<TAB>subtitle<TAB>value.
let gallery: [ModIdea] = [
    ModIdea(id: "pass", name: "Password generator", detail: "pass 20", app: "Passwords", script: #"""
n=${1//[^0-9]/}; n=${n:-16}; (( n > 64 )) && n=64
for i in 1 2 3; do
  printf '%s\tEnter copies\n' "$(LC_ALL=C tr -dc 'A-Za-z0-9!#%+=?@_-' </dev/urandom | head -c $n)"
done
"""#),
    ModIdea(id: "ip", name: "IP address", detail: "Your Mac's network address", app: "AirPort Utility", script: #"""
for i in en0 en1; do
  a=$(ipconfig getifaddr $i 2>/dev/null) && printf '%s\t%s\n' "$a" "interface $i"
done
"""#),
    ModIdea(id: "disk", name: "Disk space", detail: "Free space", app: "Disk Utility", script: #"""
df -H / | awk 'NR==2 {printf "%s free of %s\tEnter copies\n", $4, $2}'
"""#),
    ModIdea(id: "battery", name: "Battery", detail: "Charge and time left", app: "System Information", script: #"""
pmset -g batt | awk -F'\t' 'NR==2 {printf "%s\tEnter copies\n", $2}'
"""#),
    ModIdea(id: "uuid", name: "UUID", detail: "Random identifier", app: "Terminal", script: #"""
printf '%s\tEnter copies\n' "$(uuidgen)"
"""#),
    ModIdea(id: "b64", name: "Base64", detail: "b64 text", app: "Script Editor", script: #"""
printf '%s\tencoded\n' "$(print -rn -- "$1" | base64 | tr -d '\n')"
"""#),
    ModIdea(id: "case", name: "UPPER and lower case", detail: "case text", app: "Font Book", script: #"""
export LC_ALL=en_US.UTF-8
printf '%s\tupper case\n' "${(U)1}"
printf '%s\tlower case\n' "${(L)1}"
printf '%s\tTitle Case\n' "${(C)1}"
"""#),
    ModIdea(id: "count", name: "Word and character count", detail: "count text", app: "TextEdit", script: #"""
export LC_ALL=en_US.UTF-8
words=(${=1})
printf 'Words: %s, characters: %s\t\n' ${#words} ${#1}
"""#),
    ModIdea(id: "unix", name: "Unix time", detail: "Current timestamp", app: "Time Machine", script: #"""
if [[ $1 == <-> ]]; then
  printf '%s\tdate from timestamp\n' "$(date -r $1 '+%Y-%m-%d %H:%M:%S')"
else
  printf '%s\tEnter copies\n' "$(date +%s)"
fi
"""#),
    ModIdea(id: "dice", name: "Dice and coin", detail: "Random decision", app: "Chess", script: #"""
printf '%s\tdice roll\n' $(( RANDOM % 6 + 1 ))
(( RANDOM % 2 )) && printf 'Heads\tcoin toss\n' || printf 'Tails\tcoin toss\n'
"""#),
    ModIdea(id: "timer", name: "Timer", detail: "timer 5 tea", app: "Clock", script: #"""
a=(${=1}); m=${a[1]//[^0-9]/}
if [[ -z $m ]]; then printf 'Type the number of minutes\tfor example: timer 5 tea\n'; exit; fi
label=${a[2,-1]:-Time is up}
printf 'Start a %s min timer\t%s\ttimer:%s:%s\n' "$m" "$label" $(( m * 60 )) "$label"
"""#),
    ModIdea(id: "call", name: "Call", detail: "call number or e-mail (FaceTime)", app: "FaceTime", script: #"""
who=${1// /}
[[ -z $who ]] && exit
printf 'Call %s\tFaceTime audio\tfacetime-audio://%s\n' "$1" "$who"
printf 'Video call %s\tFaceTime\tfacetime://%s\n' "$1" "$who"
"""#),
    ModIdea(id: "edit", name: "Edit text", detail: "edit text: no accents, URL slug, reversed", app: "Preview", script: #"""
export LC_ALL=en_US.UTF-8
plain=$(print -rn -- "$1" | /usr/bin/perl -CSD -MUnicode::Normalize -pe '$_=NFD($_); s/\pM//g')
printf '%s\twithout accents\n' "$plain"
setopt extendedglob; slug=${${(L)plain}//[^a-z0-9]##/-}
printf '%s\tURL slug\n' "${${slug#-}%-}"
printf '%s\treversed\n' "$(print -rn -- "$1" | /usr/bin/perl -CSD -pe '$_=reverse')"
"""#),
    ModIdea(id: "color", name: "Color", detail: "color ff8800", app: "Digital Color Meter", script: #"""
h=${1//[#]/}
if [[ ${#h} != 6 || $h == *[^0-9a-fA-F]* ]]; then printf 'Type six characters\tfor example: color ff8800\n'; exit; fi
r=$(( 16#${h[1,2]} )); g=$(( 16#${h[3,4]} )); b=$(( 16#${h[5,6]} ))
printf 'rgb(%s, %s, %s)\tCSS\n' $r $g $b
printf '#%s\tHEX\n' "${(U)h}"
"""#),
    ModIdea(id: "hn", name: "Hacker News", detail: "hn search terms", app: "News", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Search “%s” on Hacker News\thn.algolia.com\thttps://hn.algolia.com/?q=%s\n' "$1" "$q"
"""#),
    ModIdea(id: "mail", name: "Write an e-mail", detail: "mail address", app: "Mail", script: #"""
[[ $1 == *@* ]] && printf 'Write to %s\topens Mail\tmailto:%s\n' "$1" "${1// /}" || printf 'Type an e-mail address\t\n'
"""#),
    ModIdea(id: "days", name: "Days until a date", detail: "days 2027-12-24", app: "Calendar", script: #"""
d=$(date -j -f '%Y-%m-%d %H:%M:%S' "$1 12:00:00" +%s 2>/dev/null) || { printf 'Type a date\tfor example: days 2027-12-24\n'; exit }
now=$(date -j -f '%Y-%m-%d %H:%M:%S' "$(date +%Y-%m-%d) 12:00:00" +%s)
awk -v a=$d -v b=$now -v t="$1" 'BEGIN {printf "%.0f days\tfrom today to %s\n", (a-b)/86400, t}'
"""#),
    ModIdea(id: "age", name: "Age", detail: "age 2001-03-05", app: "Contacts", script: #"""
d=$(date -j -f '%Y-%m-%d' "$1" +%Y%m%d 2>/dev/null) || { printf 'Type a birth date\tfor example: age 2001-03-05\n'; exit }
printf '%s years\tborn %s\n' $(( ($(date +%Y%m%d) - d) / 10000 )) "$1"
"""#),
    ModIdea(id: "base", name: "Number bases", detail: "base 255", app: "Grapher", script: #"""
if [[ $1 != <-> ]]; then printf 'Type a whole number\tfor example: base 255\n'; exit; fi
printf '%s\tbinary\n' $(( [##2] $1 ))
printf '%s\toctal\n' $(( [##8] $1 ))
printf '%s\thexadecimal\n' $(( [##16] $1 ))
"""#),
    ModIdea(id: "weather", name: "Weather", detail: "weather London", app: "Weather", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Weather: %s\tDuckDuckGo\thttps://duckduckgo.com/?q=weather+%s\n' "$1" "$q"
"""#),
    ModIdea(id: "map", name: "Map", detail: "map address", app: "Maps", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Find on map: %s\tApple Maps\thttps://maps.apple.com/?q=%s\n' "$1" "$q"
"""#),
    ModIdea(id: "music", name: "Music", detail: "music artist", app: "Music", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Search music: %s\tApple Music\thttps://music.apple.com/search?term=%s\n' "$1" "$q"
"""#),
    ModIdea(id: "apps", name: "Apps", detail: "apps editor", app: "App Store", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Search for an app: %s\tApp Store\thttps://duckduckgo.com/?q=site%%3Aapps.apple.com+%s\n' "$1" "$q"
"""#),
]

/// Apple app whose icon stands for a mod.
func modIcon(_ mod: Mod) -> NSImage { customIcon(mod.keyword) ?? AppIconImage.image(modApp(mod.folder.lastPathComponent)) }

func modApp(_ id: String) -> String {
    gallery.first { $0.id == id }?.app ?? ["yt": "TV", "youtube": "TV", "date": "Calendar"][id] ?? "Automator"
}
