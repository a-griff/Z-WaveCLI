package ZWaveAliases;

use strict;
use warnings;
use Fcntl qw(:flock);

sub new {
    my ($class, $root, $home) = @_;

    die "Invalid Home ID\n" unless $home;

    return bless {
        file => "$root/aliases.conf",
        lock => "$root/aliases.lock",
        home => sprintf("%08X", $home),
    }, $class;
}

sub valid_name {
    my ($name) = @_;

    return defined($name)
        && $name =~ /^[A-Za-z][A-Za-z0-9_-]{0,63}$/
        && $name !~ /^(list|add|remove|query|region|alias|version|help|on|off|status|info)$/i;
}

sub _read {
    my ($self) = @_;
    my %data;

    return \%data unless -e $self->{file};

    open my $fh, '<', $self->{file}
        or die "Cannot read aliases: $!\n";

    while (my $line = <$fh>) {
        chomp $line;
        $line =~ s/#.*$//;
        next if $line =~ /^\s*$/;

        my ($home, $node, $name) =
            split(/\s+/, $line =~ s/^\s+//r);

        die "Invalid alias entry: $line\n"
            unless defined($name)
                && $home =~ /^[0-9A-Fa-f]{8}$/
                && $node =~ /^\d+$/
                && $node >= 1
                && $node <= 232
                && valid_name($name);

        $home = uc($home);
        $name = lc($name);

        die "Duplicate alias entry: $name\n"
            if exists $data{$home}{$name};

        $data{$home}{$name} = int($node);
    }

    close $fh;

    return \%data;
}

sub _write {
    my ($self, $data) = @_;

    my $tmp = "$self->{file}.tmp.$$";

    eval {
        open my $fh, '>', $tmp
            or die "Cannot write aliases: $!\n";

        chmod 0600, $tmp
            or die "Cannot protect alias file: $!\n";

        print {$fh} "# ZWaveCLI device aliases\n";
        print {$fh} "# Home ID\tNode ID\tAlias\n";

        for my $home (sort keys %{$data}) {
            for my $name (sort keys %{$data->{$home}}) {
                print {$fh} join(
                    "\t",
                    $home,
                    $data->{$home}{$name},
                    $name
                ), "\n";
            }
        }

        close $fh
            or die "Cannot close alias file: $!\n";

        rename $tmp, $self->{file}
            or die "Cannot save aliases: $!\n";
    };

    if ($@) {
        my $error = $@;
        unlink $tmp;
        die $error;
    }
}

sub _locked {
    my ($self, $operation) = @_;

    open my $lock, '>>', $self->{lock}
        or die "Cannot open alias lock: $!\n";

    flock($lock, LOCK_EX)
        or die "Cannot lock aliases: $!\n";

    my $data = $self->_read();
    my $result = $operation->($data);

    close $lock;

    return $result;
}

sub resolve {
    my ($self, $name) = @_;

    return $self->_locked(sub {
        my ($data) = @_;
        return $data->{$self->{home}}{lc($name)};
    });
}

sub entries {
    my ($self) = @_;

    return $self->_locked(sub {
        my ($data) = @_;
        return {
            %{ $data->{$self->{home}} || {} }
        };
    });
}

sub assign {
    my ($self, $node, $name) = @_;

    die "Invalid alias name\n"
        unless valid_name($name);

    die "Invalid node number\n"
        unless defined($node)
            && $node =~ /^\d+$/
            && $node >= 1
            && $node <= 232;

    $name = lc($name);

    return $self->_locked(sub {
        my ($data) = @_;

        my $network = $data->{$self->{home}} ||= {};

        if (exists $network->{$name}
            && $network->{$name} != $node) {
            die "Alias already assigned: $name\n";
        }

        $network->{$name} = int($node);

        $self->_write($data);

        return 1;
    });
}

sub remove {
    my ($self, $name) = @_;

    return $self->_locked(sub {
        my ($data) = @_;

        my $network = $data->{$self->{home}} ||= {};

        return 0 unless exists $network->{lc($name)};

        delete $network->{lc($name)};

        $self->_write($data);

        return 1;
    });
}

sub remove_node {
    my ($self, $node) = @_;

    return $self->_locked(sub {
        my ($data) = @_;

        my $network = $data->{$self->{home}} ||= {};
        my $removed = 0;

        for my $name (keys %{$network}) {
            if ($network->{$name} == $node) {
                delete $network->{$name};
                ++$removed;
            }
        }

        $self->_write($data) if $removed;

        return $removed;
    });
}

1;
