# Takes one part out of the core of v6.4.0 (run in its folder).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
SB=hiddify-sing-box
xray() {
  [ -d ../xray ] && return 0 # a copy of the xray-core that can be changed
  go mod download github.com/xtls/xray-core
  rm -rf ../xray; cp -r "$(go list -m -f '{{.Dir}}' github.com/xtls/xray-core)" ../xray && chmod -R u+w ../xray
  go mod edit -replace github.com/xtls/xray-core=../xray
}
for part in $(echo "$1" | tr + " "); do
case "$part" in
  full) ;;
  no-webrtc)
    sed -i 's#return webrtcobfs.NewClient(conn, m.password), nil#return nil, errors.New("off")#; s#return webrtcobfs.NewServer(conn, m.password), nil#return nil, errors.New("off")#; /hiddify\/webrtcobfs"$/d' $SB/hiddify/finalmask/h_webrtc.go ;;
  old-decoy)
    git -C $SB checkout -q 58a384889 -- hiddify/decoy222 hiddify/finalmask/h_decoy222.go
    git -C $SB diff --name-only --diff-filter=A 58a384889 02d2e3291 -- hiddify/decoy222 | sed "s#^#$SB/#" | xargs -r rm -f ;;
  no-db)
    xray
    rm -rf ../xray/common/dbwire ../xray/transport/internet/xdrive/db.go ../xray/transport/internet/xdrive/db_test.go
    cat > ../xray/transport/internet/xdrive/db.go <<'G'
package xdrive

import (
	"github.com/xtls/xray-core/common/errors"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/transport/internet"
)

func newDBStorage(*internet.MemoryStreamConfig, *Config) (backend, error) { return nil, errors.New("off") }

func ValidateDBConfig(*Config) error { return errors.New("off") }

type databaseEndpoint struct {
	xnet.Destination
	namespace   string
}

func parseDB(*Config) (*databaseEndpoint, *DBConfig, error) { return nil, nil, errors.New("off") }
G
    ;;
  no-tsudoku)
    xray
    rm -rf ../xray/transport/internet/finalmask/tsudoku
    perl -0pi -e 's#\t"github.com/xtls/xray-core/transport/internet/finalmask/tsudoku"\n##; s#return &tsudoku\.Config\{.*?\n\t\}, nil#return nil, errors.New(id.String())#sg' ../xray/infra/conf/transport_finalmask.go $SB/hiddify/finalmask/xray_conf.go ;;
  no-sudoku)
    sed -i 's#return c.config(), nil#return nil, errors.New("off")#; /finalmask\/sudoku"$/d' $SB/hiddify/finalmask/h_sudoku.go
    perl -0pi -e 's#func \(c \*Sudoku\) config\(\).*?\n\}\n##s; s#import \(#import (\n\t"errors"#' $SB/hiddify/finalmask/h_sudoku.go ;;
  old-deps)
    go mod edit -replace github.com/miekg/dns=github.com/miekg/dns@v1.1.74 \
      -replace github.com/metacubex/hpke=github.com/metacubex/hpke@v0.1.0 -replace github.com/metacubex/hkdf=github.com/metacubex/hkdf@v0.1.0 \
      -replace github.com/metacubex/mlkem=github.com/metacubex/mlkem@v0.1.0 -replace github.com/metacubex/cpu=github.com/metacubex/cpu@v0.1.0 ;;
  revert-*)
    xray
    (cd ../xray && git init -q . 2>/dev/null; git apply "$HERE/reverts/${part#revert-}.patch" && go mod edit -require github.com/gorilla/websocket@v1.5.3)
    go get github.com/gorilla/websocket@v1.5.3 ;;
  plus-gorilla)
    go get github.com/gorilla/websocket@v1.5.3
    printf "package config\n\nimport \"github.com/gorilla/websocket\"\n\nvar (\n\tUpgrader = &websocket.Upgrader{}\n\tDialer   = websocket.DefaultDialer\n)\n\nfunc init() {\n\tif Upgrader.ReadBufferSize == 1 {\n\t\tUpgrader.Upgrade(nil, nil, nil)\n\t\tc, _, _ := Dialer.Dial(\"\", nil)\n\t\tc.ReadMessage()\n\t\tc.WriteMessage(1, nil)\n\t}\n}\n" > v2/config/zz_gorilla.go ;;
  ws-rename)
    xray
    mv ../xray/common/websocket ../xray/common/wsconn
    grep -rl "xray-core/common/websocket" ../xray --include=*.go | xargs sed -i "s#\"github.com/xtls/xray-core/common/websocket\"#websocket \"github.com/xtls/xray-core/common/wsconn\"#" ;;
  ws-xor)
    xray
    perl -0pi -e "s#\tm := uint64.mask.*?\n\t\}\n##s" ../xray/common/websocket/conn.go ;;
  ws-noserver)
    xray
    perl -0pi -e "s#(func Upgrade[^\n]*\n).*#\$1\treturn nil, errors.New(\"off\")\n}\n#s; s#\t\"golang.org/x/net/http/httpguts\"\n##" ../xray/common/websocket/handshake.go ;;
  ws-noclient)
    xray
    perl -0pi -e "s#(func Client[^\n]*\n).*?\n\}\n#\$1\treturn nil, errors.New(\"off\")\n}\n#s; s#\t\"(bufio|crypto/rand|net/url)\"\n##g" ../xray/common/websocket/handshake.go ;;
  ws-noflate)
    xray
    perl -0pi -e "s#c\.inflater = flate\.NewReader\(nil\)#return errors.New(\"off\")#; s#c\.inflater\.\(flate\.Resetter\)\.Reset\([^\n]*\n#_ = io.MultiReader(message{c}, strings.NewReader(messageEnd))\n#; s#\t\"compress/flate\"\n##" ../xray/common/websocket/conn.go ;;
  old-libxray)
    go mod edit -replace github.com/xtls/libxray=github.com/xtls/libxray@v1.261222.0 ;;
  *) echo "unknown variant $1"; exit 1 ;;
esac
done
go mod edit -json > /dev/null
