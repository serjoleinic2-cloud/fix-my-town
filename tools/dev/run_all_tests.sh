G=/tmp/claude-0/-home-claude/b1d2b8ca-39c3-5da0-b678-8a231a52d8cf/scratchpad/godot/Godot_v4.6.3-stable_linux.x86_64
cd /tmp/cm
for t in tests/*.gd; do n=$(basename $t .gd); out=$(timeout 150 $G --headless --audio-driver Dummy --path . --script res://$t 2>&1); rc=$?; if [ $rc -ne 0 ] || echo "$out" | grep -qi "SCRIPT ERROR\|FAIL\|Parse Error"; then echo "== $n rc=$rc"; echo "$out" | grep -i "SCRIPT ERROR\|FAIL\|Parse Error\|Assert" | head -3; fi; done
echo DONE
