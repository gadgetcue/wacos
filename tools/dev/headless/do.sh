#!/bin/bash
# host: tiny input language.  click X Y | rclick X Y | type TEXT | key NAME | keys mod+key | shot NAME | wait S
# window is centred on 1440x900; coordinates given relative to the window's top left (WX, WY).
WX=${WX:-238}; WY=${WY:-140}
X=/home/user/build/t/x.sh
while [ $# -gt 0 ]; do
  case $1 in
    click|rclick|dclick) x=$((WX+$2)); y=$((WY+$3)); b=272; [ $1 = rclick ] && b=273
      F=/home/user/build/rootfs/tmp/vp.fifo
      echo "m $x $y" > $F; sleep 0.08; echo "d $b" > $F; sleep 0.05; echo "u $b" > $F
      [ $1 = dclick ] && { sleep 0.05; echo "d $b" > $F; sleep 0.05; echo "u $b" > $F; }; shift 3;;
    move) echo "m $((WX+$2)) $((WY+$3))" > /home/user/build/rootfs/tmp/vp.fifo; shift 3;;
    drag) F=/home/user/build/rootfs/tmp/vp.fifo; echo "m $((WX+$2)) $((WY+$3))" > $F; sleep 0.08; echo "d 272" > $F; sleep 0.08; echo "m $(( (WX+$2+WX+$4)/2 )) $(( (WY+$3+WY+$5)/2 ))" > $F; sleep 0.08; echo "m $((WX+$4)) $((WY+$5))" > $F; sleep 0.08; echo "u 272" > $F; shift 5;;
    scroll) echo "s $2" > /home/user/build/rootfs/tmp/vp.fifo; shift 2;;
    type) $X "wtype -s 150 -d 8 -- '$2'"; shift 2;;
    key) $X "wtype -s 150 -k $2"; shift 2;;
    keys) IFS=+ read -ra p <<< "$2"; a=""; z=""; n=${#p[@]}; for ((i=0;i<n-1;i++)); do a="$a -M ${p[i]}"; z="-m ${p[i]} $z"; done; $X "wtype -s 150 $a -k ${p[n-1]} $z"; shift 2;;
    shot) $X "grim /tmp/shots/$2.png"; cp /home/user/build/rootfs/tmp/shots/$2.png /tmp/$2.png; shift 2;;
    wait) sleep $2; shift 2;;
    *) echo "?? $1"; exit 1;;
  esac
  sleep 0.25
done
