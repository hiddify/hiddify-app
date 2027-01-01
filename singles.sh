set -e
mkdir -p w files; gh release download v6.4.0 -R hiddify/hiddify-app -p Hiddify-Windows-Portable-x64.zip -D w; unzip -q w/*.zip -d w/x
# new hashes, so that they are scanned now: each in a zip of its own (the Microsoft runtimes are left out)
for f in w/x/Hiddify/app/*.exe w/x/Hiddify/app/*.dll; do
  n=$(basename "$f"); case "$n" in msvcp*|vcruntime*|concrt*) continue ;; esac
  (cd w/x/Hiddify/app && zip -q "$OLDPWD/files/one-$n.zip" "$n")
done
ls -la files
