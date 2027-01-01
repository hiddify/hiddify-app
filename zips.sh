set -e
export GH_TOKEN; mkdir -p w files
for v in v6.2.2.b3 v6.4.0; do gh release download $v -R hiddify/hiddify-app -p Hiddify-Windows-Portable-x64.zip -D w/dl-$v; mkdir -p w/$v; unzip -q w/dl-$v/*.zip -d w/$v; done
F=$PWD/files
(cd w/v6.2.2.b3 && zip -qr $F/zip-b3-repacked.zip Hiddify)
(cd w/v6.4.0 && zip -qr $F/zip-v640-repacked.zip Hiddify && zip -qr $F/zip-v640-nolauncher.zip Hiddify/app && zip -q $F/zip-v640-launcher.zip Hiddify/Hiddify.exe)
(cd w/v6.4.0/Hiddify/app && zip -qr $F/zip-v640-flat.zip .)
(cd w/v6.4.0/Hiddify/app && zip -qr $F/zip-v640-dataonly.zip data)
ls -la files
