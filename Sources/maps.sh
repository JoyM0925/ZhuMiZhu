{
printf "const maps=["
for f in Frames/{sit,walk,walkMask,lie,turn,turnMask,left,leftMask}.png; do
printf "'data:image/png;base64,"
base64 -i "$f" | tr -d "\n"
printf "',"
done
printf "];"
} > "$d/Resources/maps.js"
for f in Frames/sets/*.json;do
  i=${f:t:r}
  [[ "$i" == 15 || "$i" == (move|flow|day|pose)15 ]] && continue
  { printf "registerSet(%s,%s,'data:image/png;base64," "$i" "$(cat "$f")"
    base64 -i "Frames/sets/$i.png" | tr -d '\n'
    if [[ -f "Frames/sets/${i}Mask.png" ]];then
        printf "', 'data:image/png;base64,"
        base64 -i "Frames/sets/${i}Mask.png"|tr -d '\n'
    fi
    printf "');"
  } > "$d/Resources/set$i.js"
done
for f in Frames/home/pose*.json(N);do
  i=${f:t:r}
  [[ "$i" == 15 || "$i" == (move|flow|day|pose)15 ]] && continue
  { printf "registerCare(%s,%s,'data:image/png;base64," "${i#pose}" "$(cat "$f")"
    base64 -i "Frames/home/$i.png" | tr -d '\n'
    if [[ -f "Frames/home/${i}Mask.png" ]];then
        printf "', 'data:image/png;base64,"
        base64 -i "Frames/home/${i}Mask.png"|tr -d '\n'
    fi
    printf "');"
  } > "$d/Resources/$i.js"
done
for f in Frames/motion/move*.json(N);do
  i=${f:t:r}
  [[ "$i" == 15 || "$i" == (move|flow|day|pose)15 ]] && continue
  { printf "registerMotion(%s,%s,'data:image/png;base64," "${i#move}" "$(cat "$f")"
    base64 -i "Frames/motion/$i.png" | tr -d '\n'
    if [[ -f "Frames/motion/${i}Mask.png" ]];then
        printf "', 'data:image/png;base64,"
        base64 -i "Frames/motion/${i}Mask.png"|tr -d '\n'
    fi
    printf "');"
  } > "$d/Resources/$i.js"
done
for f in Frames/poses/flow*.json(N);do
  i=${f:t:r}
  [[ "$i" == 15 || "$i" == (move|flow|day|pose)15 ]] && continue
  { printf "registerFlow(%s,%s,'data:image/png;base64," "${i#flow}" "$(cat "$f")"
    base64 -i "Frames/poses/$i.png" | tr -d '\n'
    if [[ -f "Frames/poses/${i}Mask.png" ]];then
        printf "', 'data:image/png;base64,"
        base64 -i "Frames/poses/${i}Mask.png"|tr -d '\n'
    fi
    printf "');"
  } > "$d/Resources/$i.js"
done
for f in Frames/ritual/day*.json(N);do
  i=${f:t:r}
  [[ "$i" == 15 || "$i" == (move|flow|day|pose)15 ]] && continue
  { printf "registerDay(%s,%s,'data:image/png;base64," "${i#day}" "$(cat "$f")"
    base64 -i "Frames/ritual/$i.png" | tr -d '\n'
    printf "',";cat "Frames/ritual/$i.fields";printf ");"
  } > "$d/Resources/$i.js"
done
for i in {0..14} 16 17;do
  f="Frames/ledge/leap$((i/3))"
  { printf "registerEdge(%s,%s,'data:image/png;base64," "$i" "$(cat "$f.json")"
    base64 -i "$f.png"|tr -d '\n'
    printf "',";cat "Frames/ledge/edge$i.fields";printf ");"
  } > "$d/Resources/edge$i.js"
done
