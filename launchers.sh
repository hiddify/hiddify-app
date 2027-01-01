set -e
sudo apt-get -qq update; sudo apt-get -qq install -y gcc-mingw-w64-x86-64 >/dev/null
mkdir -p files; cd core; make windows-winres VERSION=v6.4.0 >/dev/null 2>&1 || make windows-winres | tail -5
echo '__declspec(dllexport) char *parseCli(int argc, char **argv) { return 0; }' > s.c; x86_64-w64-mingw32-gcc -shared -o hiddify-core.dll s.c
x86_64-w64-mingw32-gcc --version | head -1
L="cmd/launcher/main.c"; S="cmd/launcher/cli_windows_amd64.syso"; E="-L . -l:hiddify-core.dll -lshell32"; G="x86_64-w64-mingw32-gcc -Wall"; O=../files
$G -O2 -mconsole -o $O/c0-asis.exe $L $S $E
$G -O2 -mconsole -o $O/c1-nosyso.exe $L $E
$G -Os -mconsole -o $O/c2-Os.exe $L $S $E
$G -O2 -s -mconsole -o $O/c3-stripped.exe $L $S $E
sed 's/^int main(void) {/int wmain(void) {/' $L > cmd/launcher/w.c
$G -O2 -mconsole -municode -o $O/c4-wmain.exe cmd/launcher/w.c $S $E
perl -0pe 's/    fputs\(result, stdout\);\n    fputc\(.\\n., stdout\);\n    fflush\(stdout\);/    DWORD written;\n    HANDLE out = GetStdHandle(STD_OUTPUT_HANDLE);\n    WriteFile(out, result, (DWORD)strlen(result), &written, NULL);\n    WriteFile(out, "\\r\\n", 2, &written, NULL);/' $L > cmd/launcher/f.c; ! cmp -s $L cmd/launcher/f.c
$G -O2 -mconsole -o $O/c5-writefile.exe cmd/launcher/f.c $S $E
$G -O2 -mwindows -municode -DHIDDIFY_LAUNCHER_GUI -o $O/c6-gui-clisyso.exe $L $S $E
ls -la $O
