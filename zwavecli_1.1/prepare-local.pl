#!/usr/bin/perl
# Produce relocatable build copies from the 1.1 source.
use strict;
use warnings;
sub readfile {
    my ($path) = @_;
    open my $fh, '<', $path or die "$path: $!\n";
    local $/;
    return <$fh>;
}
sub writefile {
    my ($path, $data) = @_;
    open my $fh, '>', $path or die "$path: $!\n";
    print {$fh} $data or die "$path: $!\n";
    close $fh or die "$path: $!\n";
}
my $cli = readfile('src/zwavecli.pl');
my $bridge = readfile('src/ozw_bridge.cpp');
# Find the actual executable even if invoked through PATH or a symlink.
$cli =~ s/^use warnings;$/use warnings;\nuse FindBin qw(\$RealBin \$RealScript);\nuse File::Spec;\nmy \$root = \$RealBin;\n\$0 = File::Spec->catfile(\$root, \$RealScript);/m
    or die "Cannot locate Perl imports\n";
$cli =~ s{ '\./zwavecli\.conf',\s*'/etc/zwavecli\.conf'}{ "\$root/zwavecli.conf"}
    or die "Cannot locate configuration search paths\n";
$cli =~ s{^\s*\./zwavecli\.conf\n\s*/etc/zwavecli\.conf$}{    Installation directory/zwavecli.conf}mg;
$cli =~ s{^#\s+\./zwavecli\.conf\n#\s+/etc/zwavecli\.conf$}{#   Installation directory/zwavecli.conf}m;
$cli =~ s{^#\s+/usr/local/lib/libozw_bridge\.so$}{#   Installation directory/lib/libozw_bridge.so}m;
$cli =~ s{\$ffi->lib\('/usr/local/lib/libozw_bridge\.so'\);}{\$ffi->lib("\$root/lib/libozw_bridge.so");}
    or die "Cannot locate FFI library path\n";
# Keep relative -d arguments valid after changing to the runtime directory.
# $0 is absolute so the existing membership-verification child can relaunch.
$cli =~ s{^my \$ffi;$}{umask 0077;\n\$dev = File::Spec->rel2abs(\$dev);\nfail(1, "Missing local OpenZWave configuration")\n    unless -f "\$root/config/openzwave/Localization.xml";\n\$ENV{ZWAVECLI_CONFIG_DIR} = "\$root/config/openzwave";\nfail(1, "Missing local shared libraries; run make")\n    unless -f "\$root/lib/libopenzwave.so.1.6" && -f "\$root/lib/libozw_bridge.so";\nchdir "\$root/runtime" or fail(1, "Cannot enter runtime directory: \$!");\nmy \$ffi;}m
    or die "Cannot locate bridge initialization\n";
$bridge =~ s{^#include <Manager.h>$}{#include <Manager.h>\n#include <cstdlib>}m
    or die "Cannot locate bridge includes\n";
$bridge =~ s{Options::Create\("/etc/openzwave/", "\.", ""\);}{const char* config = std::getenv("ZWAVECLI_CONFIG_DIR");\n        if (!config || !*config) return -1;\n        Options::Create(config, ".", "");}
    or die "Cannot locate bridge configuration path\n";
my $imports = <<'IMPORTS';
use File::Spec;
use lib "$RealBin/src";
use ZWaveAliases;
IMPORTS

$cli =~ s/^use File::Spec;[ \t]*\n/$imports/m
    or die "Cannot insert alias module imports\n";

writefile('.build/zwavecli', $cli);
writefile('.build/ozw_bridge.cpp', $bridge);
