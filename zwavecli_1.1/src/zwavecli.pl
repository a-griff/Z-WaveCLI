#!/usr/bin/perl
#
# PROJECT:     Z-Wave CLI
# PROGRAM:     zwavecli
# VERSION:     1.1
#
# DESCRIPTION:
#   Standalone command-line interface for controlling and
#   managing Z-Wave devices through a USB Z-Wave controller.
#
#   Uses OpenZWave through a custom C++ shared library.
#   Supports confirmed device inclusion and exclusion,
#   node enumeration, device information, binary switch
#   control and live device status queries.
#
#   Automatically configures legacy 8-bit node addressing
#   through the patched OpenZWave library.
#
#   Designed for command-line operation, shell scripting
#   and automation without requiring a background daemon.
#
# CONFIGURATION:
#   ./zwavecli.conf
#   /etc/zwavecli.conf
#
# DEPENDENCIES:
#   Perl
#   FFI::Platypus
#   OpenZWave (patched)
#   /usr/local/lib/libozw_bridge.so
#

use strict;
use warnings;

use FFI::Platypus;
use FFI::Platypus::Buffer qw(scalar_to_buffer);
use Getopt::Long qw(GetOptions);

$| = 1;

my $VERSION = '1.1';

sub fail {
    my ($code, $message) = @_;
    print STDERR "ERROR: $message\n";
    exit $code;
}

sub usage {
    print <<"HELP";
Z-Wave CLI - Version $VERSION

Usage:
    zwavecli [-d DEVICE] COMMAND
    zwavecli [-d DEVICE] NODE COMMAND
    zwavecli [-d DEVICE] ALIAS COMMAND

Controller commands:
    query         Display controller information
    region REGION Configure controller RF region
    region list   List recognized RF regions
    alias list    List configured device aliases
    list          List paired devices
    add           Pair a new device
    remove        Exclude a device
    version       Display program version
    help          Display this help

Device commands:
    on            Turn device ON
    off           Turn device OFF
    status        Query current device status

    info          Display device information
    query         Display device information and live status
    alias NAME    Assign an alias to a node
    remove        Remove a failed device

Options:
    -d DEVICE     Override configured serial device
    -h, --help    Display this help
    -v, --version Display program version

Examples:
    zwavecli query
    zwavecli region list
    zwavecli region US
    zwavecli region EU
    zwavecli list
    zwavecli add
    zwavecli remove

    zwavecli 2 info
    zwavecli 2 query
    zwavecli 2 alias kitchen1
    zwavecli kitchen1 on
    zwavecli kitchen1 off
    zwavecli kitchen1 status
    zwavecli kitchen1 info
    zwavecli kitchen1 query
    zwavecli kitchen1 alias remove
    zwavecli alias list
    zwavecli 2 remove
    zwavecli 2 on
    zwavecli 2 off
    zwavecli 2 status
    zwavecli -d /dev/ttyACM1 2 on

Configuration search order:
    ./zwavecli.conf
    /etc/zwavecli.conf

Exit codes:
    0   Success
    1   Controller or communication failure
    2   Invalid arguments or configuration
    3   Node not found
    4   Operation failed or could not be verified
    5   Inclusion or exclusion timed out

HELP
}

# ==========================================
# DEFAULT CONFIGURATION
# ==========================================

my %config = (
    DEVICE => '/dev/ttyACM0',
);

# ==========================================
# CONFIGURATION FILE
# ==========================================

foreach my $file (
    './zwavecli.conf',
    '/etc/zwavecli.conf'
) {
    next unless -e $file;

    open(my $fh, '<', $file)
        or fail(2, "Cannot read $file: $!");

    while (my $line = <$fh>) {
        chomp($line);

        $line =~ s/#.*$//;
        $line =~ s/^\s+|\s+$//g;

        next if $line eq '';

        if ($line =~ /^([A-Z_]+)\s*=\s*(.*?)$/) {
            my ($key, $value) = ($1, $2);

            $value =~ s/^"(.*)"$/$1/;
            $value =~ s/^'(.*)'$/$1/;

            $config{$key} = $value;
        }
        else {
            fail(2, "Invalid configuration in $file: $line");
        }
    }

    close($fh);
    last;
}

# ==========================================
# COMMAND LINE
# ==========================================

my $dev = $config{DEVICE};
my $help = 0;
my $version = 0;

Getopt::Long::Configure(
    'no_auto_abbrev',
    'no_ignore_case'
);

GetOptions(
    'd|device=s' => \$dev,
    'h|help'     => \$help,
    'v|version'  => \$version,
) or exit 2;

if ($version ||
    (@ARGV == 1 && $ARGV[0] eq 'version')) {
    print "Z-Wave CLI $VERSION\n";
    exit 0;
}

if ($help || !@ARGV ||
    (@ARGV == 1 && $ARGV[0] eq 'help')) {
    usage();
    exit 0;
}

my $node;
my $cmd;
my $alias_name;
my $alias_action;

if ($ARGV[0] =~ /^\d+$/) {
    $node = shift @ARGV;
}
elsif (@ARGV >= 2 &&
       $ARGV[1] =~ /^(on|off|status|info|query|remove|alias)$/i &&
       ZWaveAliases::valid_name($ARGV[0])) {
    $alias_name = lc(shift @ARGV);
}

$cmd = lc(shift(@ARGV) // '');

my $region;

if ($cmd eq "alias") {
    fail(2, "Specify an alias name, list or remove")
        unless @ARGV == 1;

    $alias_action = lc(shift @ARGV);

    if (defined($alias_name)) {
        fail(2, "Expected alias remove")
            unless $alias_action eq "remove";
    }
    elsif (defined($node)) {
        fail(2, "Invalid node number (1-232)")
            if $node < 1 || $node > 232;

        fail(2, "Invalid alias name")
            unless ZWaveAliases::valid_name($alias_action);
    }
    else {
        fail(2, "Expected alias list")
            unless $alias_action eq "list";
    }
}

if ($cmd eq "region") {
    fail(2, "Region command does not accept a node number")
        if defined($node);

    fail(2, "Specify an RF region or list")
        unless @ARGV == 1;

    $region = uc(shift @ARGV);
}

fail(2, "Too many arguments") if @ARGV;

if ($cmd eq "alias") {
    # Alias arguments validated above.
}
elsif ($cmd =~ /^(on|off|status|info)$/) {
    fail(2, "Node number or alias required")
        unless defined($node) || defined($alias_name);

    fail(2, "Invalid node number (1-232)")
        if defined($node) && ($node < 1 || $node > 232);
}
elsif ($cmd eq "remove") {
    fail(2, "Invalid node number (1-232)")
        if defined($node) &&
           ($node < 1 || $node > 232);
}
elsif ($cmd eq "query") {
    fail(2, "Invalid node number (1-232)")
        if defined($node) && ($node < 1 || $node > 232);
}
elsif ($cmd =~ /^(list|add|region)$/) {
    fail(2, "$cmd does not accept a node number or alias")
        if defined($node) || defined($alias_name);
}
else {
    fail(2, "Unknown command: $cmd");
}

# ==========================================
# VERIFY SERIAL DEVICE
# ==========================================

unless ($cmd eq "region" && $region eq "LIST") {
fail(1, "Serial device not found: $dev")
    unless -e $dev;

fail(1, "Not a character device: $dev")
    unless -c $dev;

fail(1, "Cannot access serial device: $dev")
    unless -r $dev && -w $dev;
}

# ==========================================
# LOAD OPENZWAVE BRIDGE
# ==========================================

my $ffi;

eval {
    $ffi = FFI::Platypus->new(api => 1);

    $ffi->lib('/usr/local/lib/libozw_bridge.so');

    $ffi->attach(
        ozw_init => ['string'] => 'int');

    $ffi->attach(
        ozw_shutdown => ['string'] => 'void');

    $ffi->attach(
        ozw_add => [] => 'int');

    $ffi->attach(
        ozw_remove => [] => 'int');
    $ffi->attach(
        ozw_remove_failed => ["uint8"] => "int");

    $ffi->attach(
        ozw_list => ['opaque','int'] => 'int');

    $ffi->attach(
        ozw_on => ['uint8'] => 'int');

    $ffi->attach(
        ozw_off => ['uint8'] => 'int');

    $ffi->attach(
        ozw_status => ['uint8'] => 'int');

    $ffi->attach(
        ozw_node_exists => ['uint8'] => 'int');

    $ffi->attach(
        ozw_info => ['uint8','opaque','int'] => 'int');

    $ffi->attach(
        ozw_query_controller => ['opaque','int'] => 'int');

    $ffi->attach(
        ozw_query_serial => ['string','opaque','int'] => 'int');

    $ffi->attach(
        ozw_region_list => [] => 'int');

    $ffi->attach(
        ozw_region_set => ['string','string'] => 'int');

    $ffi->attach(
        ozw_home_id => [] => 'uint32');
};

if ($@) {
    fail(1, "Unable to load OpenZWave bridge: $@");
}

# ==========================================
# INITIALIZE CONTROLLER
# ==========================================

if ($cmd eq "region") {
    exit ozw_region_list() if $region eq "LIST";
    exit ozw_region_set($dev, $region);
}

my $serial_info = "";

if ($cmd eq "query" && !defined($node) && !defined($alias_name)) {
    my $buf = "\0" x 8192;
    my ($ptr, $size) = scalar_to_buffer($buf);

    if (ozw_query_serial($dev, $ptr, $size) == 0) {
        $buf =~ s/\x00.*//s;
        $serial_info = $buf;
    }
    else {
        $serial_info = "Serial API Information: Unavailable\n";
    }
}

my $initialized = 0;

END {
    if ($initialized) {
        eval { ozw_shutdown($dev); };
    }
}

if ($cmd eq "add" || ($cmd eq "remove" && !defined($node))) {
    print STDERR "Activate pairing mode on the Z-Wave device now.\n";
}

$initialized = 1;

if (ozw_init($dev) != 0) {
    fail(1, "Controller initialization failed");
}

# ==========================================
# DEVICE ALIASES
# ==========================================

my $aliases;

if ($cmd eq "alias" || defined($alias_name)) {

    my $home = ozw_home_id();

    fail(1, "Unable to determine controller Home ID")
        unless $home;

    $aliases = ZWaveAliases->new($root, $home);

    if (defined($alias_name)) {

        my $resolved;

        eval {
            $resolved = $aliases->resolve($alias_name);
        };

        fail(1, "Unable to read aliases: $@") if $@;

        fail(3, "Unknown device alias: $alias_name")
            unless defined($resolved);

        $node = $resolved;
    }

    if ($cmd eq "alias") {

        if (defined($alias_name)) {

            my $removed;

            eval {
                $removed = $aliases->remove($alias_name);
            };

            fail(1, "Unable to remove alias: $@") if $@;

            fail(3, "Alias not found: $alias_name")
                unless $removed;

            print "Alias removed: $alias_name\n";
            exit 0;
        }

        if ($alias_action eq "list") {

            my $entries;

            eval {
                $entries = $aliases->entries();
            };

            fail(1, "Unable to read aliases: $@") if $@;

            printf "Home ID: 0x%08X\n", $home;

            for my $name (sort keys %{$entries}) {
                printf "  %-24s %d\n",
                    $name, $entries->{$name};
            }

            print "  No aliases configured.\n"
                unless keys %{$entries};

            exit 0;
        }

        my $exists = ozw_node_exists($node);

        fail(3, "Node $node not found") if $exists == 0;
        fail(1, "Controller communication failure")
            if $exists < 0;

        eval {
            $aliases->assign($node, $alias_action);
        };

        fail(4, "Unable to assign alias: $@") if $@;

        print "Alias assigned: $alias_action -> Node $node\n";
        exit 0;
    }

    my $exists = ozw_node_exists($node);

    fail(3, "Alias $alias_name refers to missing node $node")
        if $exists == 0;

    fail(1, "Controller communication failure")
        if $exists < 0;
}

# ==========================================
# EXECUTE COMMAND
# ==========================================


sub controller_membership {
    my $buf = "\0" x 232;
    my ($ptr, $size) = scalar_to_buffer($buf);

    my $n = ozw_list($ptr, $size);

    fail(1, "Unable to enumerate network membership")
        if $n < 0 || $n > $size;

    return map { ord(substr($buf, $_, 1)) }
        0..($n - 1);
}

sub verify_membership {
    open(my $fh, "-|", $^X, $0, "-d", $dev, "list")
        or fail(1, "Unable to verify network membership");

    my $output = do { local $/; <$fh> };

    close($fh)
        or fail(1, "Network membership verification failed");

    $output //= "";
    $output =~ s/^\s+|\s+$//g;

    return () if $output eq "none";

    fail(1, "Invalid network membership response")
        unless $output =~ /^\d+(?:,\d+)*$/;

    return split(/,/, $output);
}


sub cleanup_node_aliases {
    my ($home, @nodes) = @_;

    return unless @nodes;

    eval {
        my $store = ZWaveAliases->new($root, $home);

        for my $id (@nodes) {
            my $removed = $store->remove_node($id);

            if ($removed) {
                print STDERR "Removed $removed alias(es) for node $id\n";
            }
        }
    };

    if ($@) {
        fail(4, "Network membership changed, but alias cleanup failed: $@");
    }
}

sub query_aliases {
    my $entries = {};

    eval {
        my $store = ZWaveAliases->new($root, ozw_home_id());
        $entries = $store->entries();
    };

    if ($@) {
        print STDERR "WARNING: Unable to read aliases: $@";
        return undef;
    }

    return $entries;
}

sub execute_command {

    if (defined($node)) {
        my $exists = ozw_node_exists($node);

        fail(3, "Node $node not found")
            if $exists == 0;

        fail(1, "Unable to determine node availability")
            if $exists < 0;
    }

    if ($cmd eq "remove" && defined($node)) {

        print STDERR "Removing failed node $node...\n";

        my $result = ozw_remove_failed($node);

        if ($result == 0) {
            cleanup_node_aliases(ozw_home_id(), $node);
            print "Node $node removed\n";
        }
        elsif ($result == 1) {
            fail(1, "Controller communication failure");
        }
        elsif ($result == 2) {
            fail(2, "Cannot remove the controller");
        }
        elsif ($result == 3) {
            fail(3, "Node $node not found");
        }
        elsif ($result == 5) {
            fail(5, "Failed-node removal timed out");
        }
        else {
            fail(4, "Controller rejected removal of node $node");
        }
    }

    elsif ($cmd eq "add" || $cmd eq "remove") {

        my $adding = $cmd eq "add";
        my $operation = $adding ? "Inclusion" : "Exclusion";

        my $membership_home = ozw_home_id();

        fail(1, "Unable to determine controller Home ID")
            unless $membership_home;

        my @before = controller_membership();

        print STDERR "Preparing $operation mode...\n";

        my $result = $adding
            ? ozw_add()
            : ozw_remove();

        print STDERR "Verifying network membership...\n";

        ozw_shutdown($dev);
        $initialized = 0;

        my @after = verify_membership();

        my %before = map { $_ => 1 } @before;
        my %after = map { $_ => 1 } @after;

        my @changed = $adding
            ? grep { !$before{$_} } @after
            : grep { !$after{$_} } @before;

        my @membership_changes = (
            grep({ !$before{$_} } @after),
            grep({ !$after{$_} } @before)
        );

        cleanup_node_aliases(
            $membership_home, @membership_changes
        );

        if (@changed && $result == 0) {
            print "$operation successful: node "
                . join(",", @changed) . "\n";
        }
        elsif (@changed) {
            print STDERR "WARNING: Network membership changed "
                . "without confirmed controller completion.\n";

            print STDERR ($adding ? "Registered node: "
                                 : "Removed node: ")
                . join(",", @changed) . "\n";

            exit 4;
        }
        elsif ($result == 5) {
            fail(5, "$operation timed out");
        }
        elsif ($result == 1) {
            fail(1, "Controller communication failure");
        }
        elsif ($result == 0) {
            fail(4, "$operation completed but network "
                . "membership did not change");
        }
        else {
            fail(4, "$operation failed");
        }
    }

    elsif ($cmd eq 'query' && !defined($node)) {

        my $buf = "\0" x 32768;
        my ($ptr, $size) = scalar_to_buffer($buf);

        my $result = ozw_query_controller($ptr, $size);

        fail(1, "Controller communication failure")
            if $result == 1;

        fail(4, "Unable to retrieve controller information")
            if $result != 0;

        $buf =~ s/\x00.*//s;

        print $buf;
        print "\n", $serial_info;

        print "\nDevice Aliases:\n";

        my $entries = query_aliases();

        if (!defined($entries)) {
            print "  Unavailable\n";
        }
        elsif (!keys %{$entries}) {
            print "  No aliases configured.\n";
        }
        else {
            for my $name (sort keys %{$entries}) {
                printf "  %-24s Node %d\n",
                    $name, $entries->{$name};
            }
        }
    }

    elsif ($cmd eq 'list') {

        my $buf = "\0" x 232;
        my ($ptr, $size) = scalar_to_buffer($buf);

        my $n = ozw_list($ptr, $size);

        fail(1, "Unable to enumerate devices")
            if $n < 0 || $n > $size;

        my @nodes = sort { $a <=> $b }
            map { ord(substr($buf, $_, 1)) }
            0..($n - 1);

        print @nodes
            ? join(",", @nodes)."\n"
            : "none\n";
    }

    elsif ($cmd eq 'info' ||
           ($cmd eq 'query' && defined($node))) {

        my $buf = "\0" x 32768;
        my ($ptr, $size) = scalar_to_buffer($buf);

        my $result = ozw_info($node, $ptr, $size);

        fail(3, "Node $node not found")
            if $result == 3;

        fail(1, "Controller communication failure")
            if $result == 1;

        fail(4, "Unable to retrieve node information")
            if $result != 0;

        $buf =~ s/\x00.*//s;

        if ($cmd eq "query") {
            print "Device Information (OpenZWave data):\n";

            my $entries = query_aliases();
            my $names = "Unavailable";

            if (defined($entries)) {
                my @names = sort grep {
                    $entries->{$_} == $node
                } keys %{$entries};

                $names = @names
                    ? join(", ", @names)
                    : "None";
            }

            $buf =~ s/^(Node:[^\n]*\n)/$1Aliases:          $names\n/m;
        }

        print $buf;

        if ($cmd eq "query") {
            print "\nLive Device Status:\n";

            my $state = ozw_status($node);

            if ($state == 1) {
                print "  Switch State: ON (Verified)\n";
            }
            elsif ($state == 0) {
                print "  Switch State: OFF (Verified)\n";
            }
            else {
                print "  Switch State: Unavailable or unsupported\n";
            }
        }
    }

    elsif ($cmd eq 'on') {

        fail(4, "Node $node failed ON verification")
            if ozw_on($node) != 0;
    }

    elsif ($cmd eq 'off') {

        fail(4, "Node $node failed OFF verification")
            if ozw_off($node) != 0;
    }

    elsif ($cmd eq 'status') {

        my $state = ozw_status($node);

        if ($state == 1) {
            print "ON\n";
        }
        elsif ($state == 0) {
            print "OFF\n";
        }
        else {
            print "UNKNOWN\n";
            fail(4, "Unable to verify node $node status");
        }
    }
}

eval {
    execute_command();
};

if ($@) {
    fail(1, "Unexpected operation failure: $@");
}

exit 0;
