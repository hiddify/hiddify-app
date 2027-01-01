set -e
sudo apt-get -qq update; sudo apt-get -qq install -y gcc-mingw-w64-x86-64 >/dev/null
mkdir -p files; cd core; make windows-winres VERSION=v6.4.0 >/dev/null 2>&1 || make windows-winres | tail -5
echo '__declspec(dllexport) char *parseCli(int argc, char **argv) { return 0; }' > s.c; x86_64-w64-mingw32-gcc -shared -o hiddify-core.dll s.c
x86_64-w64-mingw32-gcc --version | head -1
L="cmd/launcher/main.c"; S="cmd/launcher/cli_windows_amd64.syso"; E="-L . -l:hiddify-core.dll -lshell32"; G="x86_64-w64-mingw32-gcc -Wall"; O=../files
$G -O2 -mconsole -o a.exe $L $S $E
sed 's/^int main(void) {/int wmain(void) {/' $L > cmd/launcher/w.c
$G -O2 -mconsole -municode -o w.exe cmd/launcher/w.c $S $E
sudo apt-get -qq install -y osslsigncode >/dev/null
for k in 1 2; do
  openssl req -x509 -newkey rsa:3072 -nodes -keyout k.pem -out c.pem -days 365 -subj "/CN=Hiddify test $k" -addext extendedKeyUsage=codeSigning -addext keyUsage=digitalSignature 2>/dev/null
  osslsigncode sign -certs c.pem -key k.pem -h sha256 -n Hiddify -ts http://timestamp.digicert.com -in a.exe -out $O/asis-signed$k.exe >/dev/null
  osslsigncode sign -certs c.pem -key k.pem -h sha256 -n Hiddify -ts http://timestamp.digicert.com -in w.exe -out $O/wmain-signed$k.exe >/dev/null
done
ls -la $O
