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
    ModIdea(id: "heslo", name: "Generátor hesel", detail: "heslo 20", app: "Passwords", script: #"""
n=${1//[^0-9]/}; n=${n:-16}; (( n > 64 )) && n=64
for i in 1 2 3; do
  printf '%s\tEnter zkopíruje\n' "$(LC_ALL=C tr -dc 'A-Za-z0-9!#%+=?@_-' </dev/urandom | head -c $n)"
done
"""#),
    ModIdea(id: "ip", name: "IP adresa", detail: "Adresa Macu v síti", app: "AirPort Utility", script: #"""
for i in en0 en1; do
  a=$(ipconfig getifaddr $i 2>/dev/null) && printf '%s\t%s\n' "$a" "rozhraní $i"
done
"""#),
    ModIdea(id: "disk", name: "Místo na disku", detail: "Volné místo", app: "Disk Utility", script: #"""
df -H / | awk 'NR==2 {printf "Volno %s z %s\tEnter zkopíruje\n", $4, $2}'
"""#),
    ModIdea(id: "baterie", name: "Stav baterie", detail: "Nabití a zbývající čas", app: "System Information", script: #"""
pmset -g batt | awk -F'\t' 'NR==2 {printf "%s\tEnter zkopíruje\n", $2}'
"""#),
    ModIdea(id: "uuid", name: "UUID", detail: "Náhodný identifikátor", app: "Terminal", script: #"""
printf '%s\tEnter zkopíruje\n' "$(uuidgen)"
"""#),
    ModIdea(id: "b64", name: "Base64", detail: "b64 text", app: "Script Editor", script: #"""
printf '%s\tzakódováno\n' "$(print -rn -- "$1" | base64 | tr -d '\n')"
"""#),
    ModIdea(id: "velka", name: "VELKÁ a malá písmena", detail: "velka text", app: "Font Book", script: #"""
export LC_ALL=cs_CZ.UTF-8
printf '%s\tvelká písmena\n' "${(U)1}"
printf '%s\tmalá písmena\n' "${(L)1}"
printf '%s\tZačáteční Velká\n' "${(C)1}"
"""#),
    ModIdea(id: "pocet", name: "Počet slov a znaků", detail: "pocet text", app: "TextEdit", script: #"""
export LC_ALL=cs_CZ.UTF-8
words=(${=1})
printf 'Slov: %s, znaků: %s\t\n' ${#words} ${#1}
"""#),
    ModIdea(id: "cas", name: "Unix čas", detail: "Aktuální časová značka", app: "Time Machine", script: #"""
if [[ $1 == <-> ]]; then
  printf '%s\tdatum z časové značky\n' "$(date -r $1 '+%d.%m.%Y %H:%M:%S')"
else
  printf '%s\tEnter zkopíruje\n' "$(date +%s)"
fi
"""#),
    ModIdea(id: "kostka", name: "Kostka a mince", detail: "Náhodné rozhodnutí", app: "Chess", script: #"""
printf '%s\thod kostkou\n' $(( RANDOM % 6 + 1 ))
(( RANDOM % 2 )) && printf 'Panna\thod mincí\n' || printf 'Orel\thod mincí\n'
"""#),
    ModIdea(id: "casovac", name: "Časovač", detail: "casovac 5 čaj", app: "Clock", script: #"""
a=(${=1}); m=${a[1]//[^0-9]/}
if [[ -z $m ]]; then printf 'Napiš počet minut\tnapříklad: casovac 5 čaj\n'; exit; fi
label=${a[2,-1]:-Čas vypršel}
printf 'Spustit časovač na %s min\t%s\ttimer:%s:%s\n' "$m" "$label" $(( m * 60 )) "$label"
"""#),
    ModIdea(id: "volat", name: "Zavolat", detail: "volat číslo nebo e-mail (FaceTime)", app: "FaceTime", script: #"""
who=${1// /}
[[ -z $who ]] && exit
printf 'Zavolat %s\tFaceTime audio\tfacetime-audio://%s\n' "$1" "$who"
printf 'Videohovor %s\tFaceTime\tfacetime://%s\n' "$1" "$who"
"""#),
    ModIdea(id: "uprav", name: "Úprava textu", detail: "uprav text: bez háčků, do adresy, pozpátku", app: "Preview", script: #"""
export LC_ALL=cs_CZ.UTF-8
plain=$(print -rn -- "$1" | /usr/bin/perl -CSD -MUnicode::Normalize -pe '$_=NFD($_); s/\pM//g')
printf '%s\tbez háčků a čárek\n' "$plain"
slug=${(L)plain}; slug=${slug//[^a-z0-9]##/-}
setopt extendedglob; slug=${${(L)plain}//[^a-z0-9]##/-}
printf '%s\tdo webové adresy\n' "${${slug#-}%-}"
printf '%s\tpozpátku\n' "$(print -rn -- "$1" | /usr/bin/perl -CSD -pe '$_=reverse')"
"""#),
    ModIdea(id: "barva", name: "Barva", detail: "barva ff8800", app: "Digital Color Meter", script: #"""
h=${1//[#]/}
if [[ ${#h} != 6 || $h == *[^0-9a-fA-F]* ]]; then printf 'Napiš šest znaků\tnapříklad: barva ff8800\n'; exit; fi
r=$(( 16#${h[1,2]} )); g=$(( 16#${h[3,4]} )); b=$(( 16#${h[5,6]} ))
printf 'rgb(%s, %s, %s)\tCSS\n' $r $g $b
printf '#%s\tHEX\n' "${(U)h}"
"""#),
    ModIdea(id: "hn", name: "Hacker News", detail: "hn hledaný výraz", app: "News", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Hledat „%s“ na Hacker News\thn.algolia.com\thttps://hn.algolia.com/?q=%s\n' "$1" "$q"
"""#),
    ModIdea(id: "mail", name: "Napsat e-mail", detail: "mail adresa", app: "Mail", script: #"""
[[ $1 == *@* ]] && printf 'Napsat na %s\totevře poštu\tmailto:%s\n' "$1" "${1// /}" || printf 'Napiš e-mailovou adresu\t\n'
"""#),
    ModIdea(id: "dph", name: "DPH", detail: "dph 100", app: "Calculator", script: #"""
n=${1//[^0-9.,]/}; n=${n/,/.}
if [[ -z $n ]]; then printf 'Napiš částku\tnapříklad: dph 100\n'; exit; fi
awk -v n="$n" 'BEGIN {printf "%.2f\ts DPH 21 %%\n%.2f\tbez DPH z ceny s DPH\n%.2f\tsamotná daň 21 %%\n", n*1.21, n/1.21, n*0.21}' 
"""#),
    ModIdea(id: "dni", name: "Dny do data", detail: "dni 24.12.2027", app: "Calendar", script: #"""
d=$(date -j -f '%d.%m.%Y %H:%M:%S' "$1 12:00:00" +%s 2>/dev/null) || { printf 'Napiš datum\tnapříklad: dni 24.12.2027\n'; exit }
now=$(date -j -f '%d.%m.%Y %H:%M:%S' "$(date +%d.%m.%Y) 12:00:00" +%s)
awk -v a=$d -v b=$now -v t="$1" 'BEGIN {printf "%.0f dní\tod dneška do %s\n", (a-b)/86400, t}' 
"""#),
    ModIdea(id: "vek", name: "Věk", detail: "vek 5.3.2001", app: "Contacts", script: #"""
d=$(date -j -f '%d.%m.%Y' "$1" +%Y%m%d 2>/dev/null) || { printf 'Napiš datum narození\tnapříklad: vek 5.3.2001\n'; exit }
printf '%s let\tnarozen %s\n' $(( ($(date +%Y%m%d) - d) / 10000 )) "$1"
"""#),
    ModIdea(id: "soustava", name: "Číselné soustavy", detail: "soustava 255", app: "Grapher", script: #"""
if [[ $1 != <-> ]]; then printf 'Napiš celé číslo\tnapříklad: soustava 255\n'; exit; fi
printf '%s\tdvojková\n' $(( [##2] $1 ))
printf '%s\tosmičková\n' $(( [##8] $1 ))
printf '%s\tšestnáctková\n' $(( [##16] $1 ))
"""#),
    ModIdea(id: "pocasi", name: "Počasí", detail: "pocasi Brno", app: "Weather", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Počasí: %s\tDuckDuckGo\thttps://duckduckgo.com/?q=po%%C4%%8Das%%C3%%AD+%s\n' "$1" "$q"
"""#),
    ModIdea(id: "mapa", name: "Mapa", detail: "mapa adresa", app: "Maps", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Najít na mapě: %s\tMapy.cz\thttps://mapy.cz/zakladni?q=%s\n' "$1" "$q"
"""#),
    ModIdea(id: "hudba", name: "Hudba", detail: "hudba interpret", app: "Music", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Hledat hudbu: %s\tApple Music\thttps://music.apple.com/cz/search?term=%s\n' "$1" "$q"
"""#),
    ModIdea(id: "appky", name: "Appky", detail: "appky editor", app: "App Store", script: #"""
q=$(print -rn -- "$1" | /usr/bin/perl -pe 's/([^A-Za-z0-9])/sprintf("%%%02X", ord($1))/ge')
printf 'Hledat appku: %s\tApp Store\thttps://duckduckgo.com/?q=site%%3Aapps.apple.com+%s\n' "$1" "$q"
"""#),
]

/// Apple app whose icon stands for a mod.
func modIcon(_ mod: Mod) -> NSImage { customIcon(mod.keyword) ?? AppIconImage.image(modApp(mod.folder.lastPathComponent)) }

func modApp(_ id: String) -> String {
    gallery.first { $0.id == id }?.app ?? ["yt": "TV", "youtube": "TV", "datum": "Calendar"][id] ?? "Automator"
}
