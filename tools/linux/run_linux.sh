#!/bin/bash
# Compiles the demo for Linux on the Windows PC (no Linux GameMaker needed) and runs its autotest in the Ubuntu machine's
# desktop with its `lxrun` helper. GMGrass is all GML: nothing to build for Linux first.
#     bash tools/linux/run_linux.sh [output folder]
# PC: the ssh name of a Windows machine with GameMaker. LINUX: the ssh name of the Linux machine that runs the game.
: "${PC:?set PC to the ssh name of the Windows machine}" "${LINUX:?set LINUX to the ssh name of the Linux machine}"
cd "$(dirname "$0")/../.." || exit 1
OUT="${1:-_work/linux}"; rm -rf "$OUT"; mkdir -p "$OUT"; W='C:\gmx\gmgrass\lin'
ssh "$PC" "(if exist $W rmdir /s /q $W) & mkdir $W\\src $W\\tools" >/dev/null 2>&1
tar cf - -C source --exclude=out --exclude=third_party --exclude=src --exclude=code_gen --exclude='*.zip' --exclude='*.dll' --exclude='*.dylib' GMGrass_gml \
  | ssh "$PC" "cd /d $W\\src && tar xmf -" 2>/dev/null
# the runtime's Linux runner, from this machine's runtime when the PC's has no Linux module
LR=$(ls /c/ProgramData/GameMakerStudio2/Cache/runtimes/runtime-2024.14.4.268/linux/runner.zip 2>/dev/null)
[ -n "$LR" ] && scp -q "$LR" "$PC:C:/gmx/gmgrass/linux_runner.zip" 2>/dev/null
scp -q tools/linux/compile_on_pc.sh "$PC:C:/gmx/gmgrass/lin/tools/" 2>/dev/null
ssh "$PC" '"C:\Program Files\Git\bin\bash.exe" /c/gmx/gmgrass/lin/tools/compile_on_pc.sh' 2>/dev/null
ssh "$PC" "type $W\\lx.tar" 2>/dev/null | ssh "$LINUX" 'rm -rf ~/run/gmgrass; mkdir -p ~/run/gmgrass && tar xf - -C ~/run/gmgrass && chmod +x ~/run/gmgrass/GMGrass && echo GMGrass > ~/run/gmgrass/.program' 2>/dev/null
ssh "$LINUX" 'LXRUN_TIMEOUT=600 lxrun gmgrass GMGRASS_AUTOTEST=1 </dev/null' > "$OUT/linux.txt" 2>/dev/null
# the test writes its lines to the runner's output too: lxrun keeps that in ~/run/<name>.runner.log
ssh "$LINUX" 'cat ~/run/gmgrass.runner.log' > "$OUT/runner.log" 2>/dev/null
grep -h "SUM\|HASH\|SPEED\|FAIL\|RESULT" "$OUT/runner.log" | sed 's/^\[gmgrass\] //'
ssh "$LINUX" 'rm -rf ~/run/gmgrass ~/run/gmgrass.runner.log ~/.config/GMGrass' 2>/dev/null; ssh "$PC" "rmdir /s /q $W" >/dev/null 2>&1
