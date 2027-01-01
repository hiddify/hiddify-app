set -e
mkdir -p win
app() { gh release download "$1" -R hiddify/hiddify-app -p "$2" -D dl/$1; }
core() { gh release download "$1" -R hiddify/hiddify-core -p hiddify-lib-linux-amd64.tar.gz -D core/$1; tar xzf core/$1/*.gz -C core/$1; mv core/$1/lib/hiddify-core.so files/$1-core-linux.so; }
app v6.3.0 Hiddify-Debian-x64.deb; mv dl/v6.3.0/*.deb files/v6.3.0-Debian-x64.deb
app v6.3.0 Hiddify-Android-arm64.apk; mv dl/v6.3.0/*.apk files/v6.3.0-Android-arm64.apk
app v6.4.0 Hiddify-Debian-x64.deb; mv dl/v6.4.0/*.deb files/v6.4.0-Debian-x64.deb
core v6.3.0
core v6.4.0
for v in v6.2.2.b3 v6.4.0; do
  app $v Hiddify-Windows-Portable-x64.zip; unzip -q dl/$v/*.zip -d win/$v
  cp win/$v/Hiddify/Hiddify.exe files/$v-launcher.exe
done
cp win/v6.4.0/Hiddify/app/HiddifyAdmin.exe files/v6.4.0-HiddifyAdmin.exe
cp win/v6.4.0/Hiddify/app/HiddifyCoreEngine.exe files/v6.4.0-HiddifyCoreEngine.exe
cp win/v6.4.0/Hiddify/app/hiddify-core.dll files/v6.4.0-core.dll
ls -la files
