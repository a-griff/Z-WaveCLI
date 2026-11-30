#!/bin/bash
# ZWaveCLI 1.1 - build in place, without root or system installation.
set -euo pipefail
cd -- "$(dirname -- "$(readlink -f -- "$0")")"
umask 077
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
[[ $(uname -s) == Linux ]] || fail 'Linux is required.'
[[ $(id -u) != 0 ]] || fail 'Run as your normal user, not root.'
for tool in gcc g++ make perl ar ranlib ldd readlink install grep; do
    command -v "$tool" >/dev/null || fail "Missing prerequisite: $tool"
done
perl -MFFI::Platypus -MFFI::Platypus::Buffer -e 1 2>/dev/null || fail 'Perl FFI::Platypus is required; install it using your preferred method.'
[[ $(cat VERSION) == 1.1 ]] || fail 'This build helper is for version 1.1.'
V=vendor/open-zwave
[[ -f $V/cpp/build/Makefile && -f $V/config/Localization.xml ]] || fail 'The complete vendored OpenZWave source and configuration database are required.'
grep -q ZWAVECLI_8BIT_INIT "$V/cpp/src/Driver.cpp" || fail 'Vendored OpenZWave is missing the legacy node ID patch.'
grep -q 'Translated Bridge message' "$V/cpp/src/Driver.cpp" || fail 'Vendored OpenZWave is missing the bridge receive patch.'
[[ -f src/zwavecli.pl && -f src/ozw_bridge.cpp && -f config/zwavecli.conf ]] || fail 'Missing ZWaveCLI source or configuration.'
JOBS=${JOBS:-1}
[[ $JOBS =~ ^[1-9][0-9]*$ ]] || fail 'JOBS must be a positive integer.'
mkdir -p .build/openzwave lib config/openzwave runtime
# Never replace the user's configuration or network keys on rebuild.
cp -an "$V/config/." config/openzwave/
[[ -f zwavecli.conf ]] || cp config/zwavecli.conf zwavecli.conf
perl prepare-local.pl
printf 'Building OpenZWave for %s (log: .build/build.log)\n' "$(uname -m)"
cat > "$V/cpp/src/vers.cpp" <<EOF
#include "Defs.h"
uint16_t ozw_vers_major = 1;
uint16_t ozw_vers_minor = 6;
uint16_t ozw_vers_revision = 1965;
char ozw_version_string[] = "1.6-1965-g3fff11d2";
EOF

# Relative make paths avoid embedding the chosen installation directory.
# Build the shared library only: no upstream install target or MinOZW.
if ! make -C "$V" -f cpp/build/Makefile -j"$JOBS" \
    top_srcdir=. top_builddir=../../.build/openzwave PREFIX=. \
    USE_HID=0 USE_BI_TXML=1 VERSION_REV=1965 LIBS="-lresolv -pthread" \
    GITVERSION=1.6-1965-g3fff11d2-dirty \
    ../../.build/openzwave/libopenzwave.so.1.6 >.build/build.log 2>&1; then
    tail -15 .build/build.log >&2
    fail 'OpenZWave build failed; see .build/build.log.'
fi
cp .build/openzwave/libopenzwave.so.1.6 .build/libopenzwave.so.1.6
ln -sfn libopenzwave.so.1.6 .build/libopenzwave.so
printf 'Building ZWaveCLI bridge\n'
if ! g++ -std=c++11 -O2 -fPIC -shared -pthread \
    -I"$V/cpp/src" -I"$V/cpp/src/value_classes" -I"$V/cpp/src/platform" \
    -Isrc -I"$V/cpp/tinyxml" .build/ozw_bridge.cpp \
    -L.build -lopenzwave '-Wl,-rpath,$ORIGIN' -Wl,--disable-new-dtags \
    -o .build/libozw_bridge.so >>.build/build.log 2>&1; then
    tail -15 .build/build.log >&2
    fail 'Bridge build failed; see .build/build.log.'
fi
# Check the native bridge before replacing the installed files.
ldd .build/libozw_bridge.so >.build/ldd.log
! grep -q 'not found' .build/ldd.log || fail 'Missing shared library; see .build/ldd.log.'
perl -MFFI::Platypus -e '
    my $f = FFI::Platypus->new(api => 1);
    $f->lib("./.build/libozw_bridge.so");
    for my $s (qw(ozw_init ozw_shutdown ozw_add ozw_remove ozw_remove_failed ozw_list ozw_on ozw_off ozw_status ozw_node_exists ozw_info ozw_query_controller ozw_query_serial ozw_region_list ozw_region_set ozw_home_id)) {
        die "Missing symbol: $s\n" unless $f->find_symbol($s);
    }
'
perl -Isrc -c .build/zwavecli
cp .build/libopenzwave.so.1.6 lib/
ln -sfn libopenzwave.so.1.6 lib/libopenzwave.so
cp .build/libozw_bridge.so lib/
install -m 755 .build/zwavecli ./zwavecli
./zwavecli version
printf 'Build complete. Run ./zwavecli list (or use -d DEVICE).\n'
