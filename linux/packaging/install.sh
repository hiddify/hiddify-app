#!/usr/bin/env bash
# Hiddify installer for Linux and macOS, made for one release (@TAG@):
#
#   bash <(curl -fsSL https://github.com/hiddify/hiddify-app/releases/download/@TAG@/install.sh)
#
# Downloads the build for this system from the release, checks its SHA-256 against the one
# written here when the release was made, and installs it. Steps that need root run through sudo
# (or directly, when the script runs as root).
#   macOS                           Hiddify.app from the disk image into /Applications, without the
#                                   quarantine flag, so it opens without the "downloaded from the
#                                   Internet" prompt
#   Linux, per CPU (x64 or arm64), asks which one when the system has more than one:
#     Debian/Ubuntu                 the .deb or the AppImage
#     Fedora/RHEL/openSUSE          the .rpm or the AppImage
#     any other system              the AppImage in ~/.local/bin
#   Before any Linux format, the package manager installs what the app takes from the system and a
#   bare system (a server, a container, a Linux in the browser) lacks: GTK 3, the tray library, the
#   GL libraries, fontconfig and a font, D-Bus, pkexec, CA certificates, and FUSE for the AppImage.
#   Without FUSE (no /dev/fuse) the AppImage is unpacked into ~/.local/share/hiddify-appimage and started by
#   ~/.local/bin/hiddify. Hiddify is started after installing when a desktop session is there.
# Only the formats the release has are offered; a single one is installed without asking, and
# without a terminal to ask on, the first (recommended) one is.
#
# Options (after the command: bash <(curl ...) --appimage):
#   --macos                         macOS: Hiddify.app from the disk image
#   --appimage | --deb | --rpm      Linux: install that format without asking
#   --no-start                      do not start Hiddify after installing
#   -h | --help                     a short help
#
# CI fills this file in (.github/scripts/make_installer.sh): the release tag and the SHA-256 of
# each file of that release the installer can use. Do not run the template itself.
set -euo pipefail

REPO=hiddify/hiddify-app
TAG=@TAG@
# "<sha256>  <file name>", one line per release file the installer can use
SUMS='
@SHA256SUMS@
'

say() { printf '%s\n' "$*"; }
step() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }
root() { if [ "$(id -u)" = 0 ]; then "$@"; elif has sudo; then sudo "$@"; else die "run this as root, or install sudo"; fi; }

case "$TAG" in @*) die "this is the installer template; use the install.sh of a release" ;; esac

mode=auto start=1
for arg in "$@"; do
  case "$arg" in
    --macos | --dmg) mode=--macos ;;
    --appimage | --deb | --rpm) mode=$arg ;;
    --no-start) start=0 ;;
    -h | --help)
      say "Installs Hiddify $TAG for this system, after checking the download's SHA-256."
      say "  (no option)                finds the system, and asks which format to install when it has"
      say "                             more than one (Debian/Ubuntu: .deb or AppImage, Fedora/RHEL/"
      say "                             openSUSE: .rpm or AppImage); a single one is installed directly"
      say "  --macos                    macOS: Hiddify.app from the disk image"
      say "  --appimage | --deb | --rpm Linux: that format"
      say "  --no-start                 do not start Hiddify after installing"
      exit 0 ;;
    *) die "unknown option $arg (see --help)" ;;
  esac
done

sum_of() { awk -v f="$1" '$2 == f { print $1; exit }' <<<"$SUMS"; }

# The formats this system can install, best first: "<option> <file> <description>" per line.
# Only those the release has (a SHA-256 is written here for them) are offered.
options=""
offer() { [ -z "$(sum_of "$2")" ] || options+="$1 $2 $3"$'\n'; }
case "$(uname -s)" in
  Darwin)
    # one universal app for Apple silicon and Intel
    cpu=universal
    offer --macos Hiddify-MacOS.dmg "Hiddify.app in /Applications" ;;
  Linux)
    case "$(uname -m)" in
      x86_64 | amd64) cpu=x64 ;;
      aarch64 | arm64) cpu=arm64 ;;
      *) die "Hiddify has no build for this CPU ($(uname -m)); builds exist for x64 and arm64" ;;
    esac
    # deb and rpm install the VPN service; the AppImage asks for the password at each VPN start
    if has dpkg && has apt-get; then
      offer --deb "Hiddify-Debian-$cpu.deb" "Debian package (.deb), installed for all users with its VPN service"
    fi
    if has dnf || has yum || has zypper; then
      offer --rpm "Hiddify-rpm-$cpu.rpm" "RPM package (.rpm), installed for all users with its VPN service"
    fi
    offer --appimage "Hiddify-Linux-$cpu.AppImage" "AppImage in ~/.local/bin, for this user only" ;;
  *) die "this installer is for Linux and macOS; other systems: https://github.com/$REPO/releases/tag/$TAG" ;;
esac
options=${options%$'\n'}
[ -n "$options" ] || die "release $TAG has nothing for this system; see https://github.com/$REPO/releases/tag/$TAG"

if [ "$mode" != auto ]; then
  # an option given on the command line must be one this system can install
  line=$(awk -v m="$mode" '$1 == m' <<<"$options")
  [ -n "$line" ] || die "$mode can not be installed here; this system can install: $(awk '{printf "%s ", $1}' <<<"$options")"
elif [ "$(wc -l <<<"$options")" -eq 1 ]; then
  line=$options
else
  say "Hiddify $TAG can be installed here as:"
  awk '{ n++; d = $0; sub(/^[^ ]+ [^ ]+ /, "", d); printf "  %d) %s%s\n", n, d, n == 1 ? " (recommended)" : "" }' <<<"$options"
  count=$(wc -l <<<"$options" | tr -d ' ')
  choice=1
  # the terminal, also when the script itself comes on stdin (curl ... | bash)
  if { exec 3</dev/tty; } 2>/dev/null; then
    while :; do
      printf 'Choose 1-%s [1]: ' "$count"
      read -r choice <&3 || choice=1
      choice=${choice:-1}
      case "$choice" in *[!0-9]*) ;; *) [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ] && break ;; esac
      say "    Type a number from 1 to $count."
    done
    exec 3<&-
  else
    say "No terminal to ask on; installing the recommended one (1)."
  fi
  line=$(sed -n "${choice}p" <<<"$options")
fi
mode=$(awk '{print $1}' <<<"$line")
file=$(awk '{print $2}' <<<"$line")
want=$(sum_of "$file")

# --- download and verify ---------------------------------------------------------------------
work=$(mktemp -d)
mnt=$work/mnt
# the disk image, if one is still attached, then the download
trap '[ -d "$mnt" ] && hdiutil detach -quiet -force "$mnt" 2>/dev/null; rm -rf -- "$work"' EXIT
# apt reads the .deb as its own _apt user
chmod 755 "$work"
url=https://github.com/$REPO/releases/download/$TAG/$file
step "Downloading $file ($TAG, $cpu)"
if has curl; then curl -fL --retry 3 --progress-bar -o "$work/$file" "$url"
elif has wget; then wget -q --show-progress -O "$work/$file" "$url"
else die "needs curl or wget to download"; fi

step "Checking its SHA-256"
if has sha256sum; then got=$(sha256sum "$work/$file" | awk '{print $1}')
elif has shasum; then got=$(shasum -a 256 "$work/$file" | awk '{print $1}')
elif has openssl; then got=$(openssl dgst -sha256 -r "$work/$file" | awk '{print $1}')
else die "needs sha256sum, shasum or openssl to check the download"; fi
[ "$got" = "$want" ] || die "$file does not match the release: SHA-256 is $got, expected $want. Nothing was installed."
say "    $got  OK"
chmod 644 "$work/$file"

# --- install ---------------------------------------------------------------------------------
# The first name of each "a|b" a package manager knows (Debian renamed libraries for 64-bit time).
apt_pick() {
  local alt
  for alt in ${1//|/ }; do
    apt-cache show "$alt" >/dev/null 2>&1 && { printf '%s\n' "$alt"; return; }
  done
  return 0
}

# Runs "<install command> <packages>": all at once, then one by one when that fails, so a name this
# release of the system does not have does not stop the others.
pkg_install() {
  local cmd=$1 p failed=()
  shift
  [ $# -gt 0 ] || return 0
  # shellcheck disable=SC2086 # the command is several words
  root $cmd "$@" && return
  for p; do
    # shellcheck disable=SC2086
    root $cmd "$p" >/dev/null 2>&1 || failed+=("$p")
  done
  [ ${#failed[@]} -eq 0 ] || say "    Could not install: ${failed[*]}; Hiddify may not start without them."
}

has_fuse() { [ -e /dev/fuse ] && { has fusermount3 || has fusermount; }; }

# What the app takes from the system: GTK 3 (with pango, cairo, gdk-pixbuf, harfbuzz, epoxy and
# wayland) and the tray library, which it links; the GL libraries, which libepoxy opens and
# aborts the app without (with no GL driver the app draws in software); fontconfig and a font
# for any text at all; dbus-run-session, for a session without a bus; pkexec, which asks for the
# administrator password at the VPN start; CA certificates for HTTPS. The .deb and .rpm declare
# most of them, not the GL libraries and the font, which nothing links. The AppImage also wants
# FUSE, where the kernel has it.
deps_present() {
  local libs so
  libs=$(PATH=$PATH:/sbin:/usr/sbin ldconfig -p 2>/dev/null || true)
  for so in libgtk-3.so.0 libayatana-appindicator3.so.1 libEGL.so.1 libGL.so.1 libGLESv2.so.2 libfontconfig.so.1; do
    grep -q "$so" <<<"$libs" || return 1
  done
  [ -n "$(find /usr/share/fonts /usr/local/share/fonts -type f \( -name '*.ttf' -o -name '*.otf' -o -name '*.pcf*' \) -print -quit 2>/dev/null)" ] || return 1
  has dbus-run-session && has pkexec && [ -d /etc/ssl/certs ] || return 1
  [ "$mode" != --appimage ] || [ ! -e /dev/fuse ] || has_fuse
}

linux_deps() {
  deps_present && return
  local fuse=""
  [ "$mode" != --appimage ] || [ ! -e /dev/fuse ] || fuse=1
  step "Installing what Hiddify needs from the system (GTK 3, GL, fonts, D-Bus, pkexec${fuse:+, FUSE})"
  if has apt-get; then
    root apt-get update -qq || true
    local pkgs=() p
    for p in ${fuse:+"fuse3|fuse"} "libgtk-3-0t64|libgtk-3-0" libayatana-appindicator3-1 \
      libegl1 libgl1 libgles2 libfontconfig1 fonts-dejavu-core "dbus-daemon|dbus" \
      "pkexec|policykit-1" ca-certificates; do
      p=$(apt_pick "$p"); [ -z "$p" ] || pkgs+=("$p")
    done
    pkg_install "env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends" "${pkgs[@]}"
  elif has dnf || has yum; then
    pkg_install "$(has dnf && echo dnf || echo yum) install -y" ${fuse:+fuse3} gtk3 \
      libayatana-appindicator-gtk3 libglvnd-egl libglvnd-glx libglvnd-gles fontconfig \
      dejavu-sans-fonts dbus-daemon dbus-tools polkit ca-certificates
  elif has zypper; then
    pkg_install "zypper --non-interactive install" ${fuse:+fuse3} libgtk-3-0 \
      libayatana-appindicator3-1 libglvnd fontconfig dejavu-fonts dbus-1 polkit ca-certificates
  elif has pacman; then
    pkg_install "pacman -S --needed --noconfirm" ${fuse:+fuse3} gtk3 libayatana-appindicator \
      libglvnd fontconfig ttf-dejavu dbus polkit ca-certificates
  elif has apk; then
    pkg_install "apk add" ${fuse:+fuse3} gtk+3.0 libayatana-appindicator mesa-egl mesa-gl \
      mesa-gles fontconfig font-dejavu dbus polkit ca-certificates
  elif has xbps-install; then
    pkg_install "xbps-install -Sy" ${fuse:+fuse3} gtk+3 libayatana-appindicator libglvnd \
      fontconfig dejavu-fonts-ttf dbus polkit ca-certificates
  elif has emerge; then
    pkg_install "emerge --noreplace" ${fuse:+sys-fs/fuse:3} x11-libs/gtk+:3 \
      dev-libs/libayatana-appindicator media-libs/libglvnd media-libs/fontconfig \
      media-fonts/dejavu sys-apps/dbus sys-auth/polkit app-misc/ca-certificates
  else
    say "    Unknown package manager: install GTK 3, libayatana-appindicator, the EGL/GL/GLES"
    say "    libraries (libglvnd), fontconfig, a font, D-Bus, polkit${fuse:+ and FUSE} yourself."
  fi
}

# Starts Hiddify when the user ran the installer from a desktop session (not as root: sudo drops
# the session's environment). A system without a session bus (a bare window manager, a Linux in
# the browser) gets one of its own for the app.
start_app() {
  [ "$start" = 1 ] && [ "$(id -u)" != 0 ] && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || return 0
  step "Starting Hiddify"
  if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ ! -S "${XDG_RUNTIME_DIR:-/nonexistent}/bus" ] && has dbus-run-session; then
    set -- dbus-run-session -- "$@"
  fi
  nohup "$@" >/dev/null 2>&1 </dev/null &
}

# The user the app is for: the one who ran sudo, or the one at the screen when root runs it.
target_user() {
  if [ "$(id -u)" != 0 ]; then id -un
  elif [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ]; then printf '%s\n' "$SUDO_USER"
  elif [ "$(uname -s)" = Darwin ]; then stat -f %Su /dev/console
  else id -un; fi
}
# Runs a command as that user (the app must not run as root).
as_user() { if [ "$(id -un)" = "$user" ]; then "$@"; else sudo -u "$user" "$@"; fi; }

# Before sudo asks for the password, a box says why it is needed and what runs as root, and the
# user agrees on the terminal (also when the script comes on stdin). Asked once per run.
admin_ok=
need_admin() {
  [ "$(id -u)" = 0 ] && return 0
  [ -n "$admin_ok" ] && return 0
  has sudo || die "this needs an administrator: run it from an administrator's account"
  local why=$1; shift
  local lines=("Administrator password needed" "" "Why:" "  $why" "" "What runs as administrator:")
  local l w=0 b='' r='' d='' y=''
  for l in "$@"; do lines+=("  - $l"); done
  lines+=("" "macOS asks for the password itself; it never reaches Hiddify.")
  for l in "${lines[@]}"; do [ ${#l} -gt "$w" ] && w=${#l}; done
  [ -t 1 ] && { b=$'\033[1m' r=$'\033[0m' d=$'\033[33m' y=$'\033[1;33m'; }
  local bar; bar=$(printf '%*s' $((w + 2)) '' | sed 's/ /─/g')
  printf '\n%s╭%s╮%s\n' "$d" "$bar" "$r"
  for l in "${lines[@]}"; do
    if [ "$l" = "${lines[0]}" ]; then
      printf '%s│%s %s%-*s%s %s│%s\n' "$d" "$r" "$y" "$w" "$l" "$r" "$d" "$r"
    else
      printf '%s│%s %-*s %s│%s\n' "$d" "$r" "$w" "$l" "$d" "$r"
    fi
  done
  printf '%s╰%s╯%s\n' "$d" "$bar" "$r"
  if { exec 3</dev/tty; } 2>/dev/null; then
    local answer
    printf '%sContinue and type the password? [Y/n]%s ' "$b" "$r"
    read -r answer <&3 || answer=n
    exec 3<&-
    case "$answer" in ''|[Yy]*) ;; *) die "cancelled; nothing was changed" ;; esac
  fi
  sudo -v || die "sudo did not get the password, so nothing was changed. Run it again and type the password of this Mac's administrator account."
  admin_ok=1
}

install_macos() {
  local app dest=/Applications/Hiddify.app i
  step "Opening the disk image"
  mkdir "$mnt"
  hdiutil attach -quiet -nobrowse -readonly -noautoopen -mountpoint "$mnt" "$work/$file" \
    || die "could not open $file"
  app="$mnt/Hiddify.app"
  [ -d "$app" ] || die "$file has no Hiddify.app"
  codesign --verify --deep --strict "$app" 2>/dev/null \
    || say "    Note: the app's code signature does not verify; macOS may ask before opening it."

  # /Applications belongs to the admin group: an administrator replaces an app of their own
  # there without sudo, and the app is theirs after the first install, so later installs need no
  # password. Otherwise (another user's or root's app, a standard user) sudo asks once, here.
  priv=root
  if [ "$(id -u)" != 0 ] && [ -w /Applications ] \
     && { [ ! -e "$dest" ] || [ -z "$(find "$dest" ! -user "$(id -un)" -print -quit 2>/dev/null)" ]; }; then
    priv=
  elif [ ! -w /Applications ]; then
    need_admin "This account can not write to /Applications." \
      "copy Hiddify.app into /Applications" "give the app to $user, so its own updates need no password"
  elif [ "$(id -u)" != 0 ]; then
    local owner
    owner=$(stat -f %Su "$(find "$dest" ! -user "$(id -un)" -print -quit 2>/dev/null)" 2>/dev/null) || owner="another user"
    need_admin "The installed Hiddify.app belongs to $owner, not to $(id -un)." \
      "replace $dest with Hiddify $TAG" "give the app to $user, so later updates need no password"
  fi

  # The app and its core (also named Hiddify) are replaced while they are not running: asked to
  # quit first, so the core turns off the system proxy and the VPN on its way out.
  if pgrep -x Hiddify >/dev/null 2>&1; then
    step "Quitting the running Hiddify"
    as_user osascript -e 'quit app "Hiddify"' >/dev/null 2>&1 || true
    for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x Hiddify >/dev/null 2>&1 || break; sleep 1; done
    # one left running is stopped: the user's own without sudo, root's (the VPN service) with it
    if pgrep -x Hiddify >/dev/null 2>&1; then
      pkill -x -U "$(id -u)" Hiddify 2>/dev/null || true
      sleep 1
      if pgrep -x Hiddify >/dev/null 2>&1; then
        need_admin "Hiddify's VPN service runs as root and did not quit; it is stopped before the update." \
          "stop the running Hiddify processes"
        root pkill -x Hiddify || true
      fi
    fi
  fi

  step "Installing $dest"
  $priv rm -rf "$dest.new"
  # ditto keeps the code signature, extended attributes and symlinks of the bundle
  $priv ditto "$app" "$dest.new"
  $priv rm -rf "$dest"
  $priv mv "$dest.new" "$dest"
  hdiutil detach -quiet "$mnt" || true
  # A download from a browser is quarantined, and Gatekeeper asks before its first start;
  # this one was checked against the release's SHA-256 above.
  $priv xattr -dr com.apple.quarantine "$dest" 2>/dev/null || true
  # owned like an app dragged in from the disk image, so the in-app update can replace it
  [ -z "$priv" ] || root chown -R "$user:staff" "$dest"
  # Launch Services learns the hiddify:// and other links the app opens
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
    -f "$dest" >/dev/null 2>&1 || true
  say "Done. Hiddify is in Applications."
  if [ "$start" = 1 ]; then
    step "Starting Hiddify"
    as_user open "$dest" || true
  fi
}

user=$(target_user)
case "$mode" in
  --macos) install_macos ;;
  --deb)
    linux_deps
    step "Installing the Debian package"
    root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$work/$file"
    say "Done. Start Hiddify from the app menu."
    start_app hiddify
    ;;
  --rpm)
    linux_deps
    step "Installing the RPM package"
    if has dnf; then root dnf install -y "$work/$file"
    elif has zypper; then root zypper --non-interactive install --allow-unsigned-rpm "$work/$file"
    elif has yum; then root yum install -y "$work/$file"
    else die "needs dnf, zypper or yum to install the .rpm (or use --appimage)"; fi
    say "Done. Start Hiddify from the app menu."
    start_app hiddify
    ;;
  --appimage)
    linux_deps
    # As root through sudo, the AppImage is the user's, not root's.
    home=$HOME
    [ "$user" = "$(id -un)" ] || home=$(getent passwd "$user" | cut -d: -f6)
    bin=${XDG_BIN_HOME:-$home/.local/bin}
    mkdir -p "$bin"
    if has_fuse; then
      step "Installing $bin/Hiddify.AppImage"
      # a new file renamed over the old one: a running Hiddify keeps its own copy
      cp "$work/$file" "$bin/.Hiddify.AppImage.new"
      chmod 755 "$bin/.Hiddify.AppImage.new"
      mv -f "$bin/.Hiddify.AppImage.new" "$bin/Hiddify.AppImage"
      [ "$user" = "$(id -un)" ] || chown "$user:" "$bin" "$bin/Hiddify.AppImage"
      say "Done. Start Hiddify with $bin/Hiddify.AppImage; its first start adds it to the app menu."
      run=$bin/Hiddify.AppImage
    else
      # No FUSE to mount the AppImage (a container, a kernel without it): its files unpacked once,
      # and a launcher that runs them. Hiddify runs from them like from an installed package.
      # Not ~/.local/share/hiddify: that is the app's own data folder (profiles, settings) when an
      # older version made it first (path_provider's fallback), and the steps below replace $dir.
      # An unpacked app an earlier install.sh left there is not touched either: the app may have
      # written its data into it.
      dir=${XDG_DATA_HOME:-$home/.local/share}/hiddify-appimage
      step "No FUSE here: unpacking the AppImage into $dir"
      chmod 755 "$work/$file"
      (cd "$work" && "./$file" --appimage-extract >/dev/null) || die "could not unpack $file"
      mkdir -p "$(dirname "$dir")"
      rm -rf "$dir.old"
      [ ! -e "$dir" ] || mv "$dir" "$dir.old"
      mv "$work/squashfs-root" "$dir"
      rm -rf "$dir.old"
      printf '#!/bin/sh\nexec "%s/AppRun" "$@"\n' "$dir" >"$bin/hiddify"
      chmod 755 "$bin/hiddify"
      [ "$user" = "$(id -un)" ] || chown -R "$user:" "$bin" "$bin/hiddify" "$dir"
      say "Done. Start Hiddify with $bin/hiddify."
      run=$bin/hiddify
    fi
    start_app "$run"
    ;;
esac
