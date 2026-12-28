#!/usr/bin/env perl
# Add, remove or list players in the Bedrock allowlist (allowlist.json).
#
#   ./whitelist.pl list
#   ./whitelist.pl add <gamertag> [<gamertag> ...]
#   ./whitelist.pl remove <gamertag> [<gamertag> ...]
#
# Uses APP_NAME (default: minecraft) to find the container mc-bedrock-<APP_NAME>.
# add/remove send `allowlist add|remove <name>` to the server console through
# docker attach, so the change is live without a restart. The container needs
# stdin_open and tty (see docker-compose.yml).
use strict;
use warnings;
use IO::Handle;
use JSON::PP;
use File::Temp qw(tempdir);
use Time::HiRes qw(sleep);

my $app = defined $ENV{APP_NAME} ? $ENV{APP_NAME} : 'minecraft';
die "APP_NAME may only contain letters, digits, '_', '.' and '-'\n"
    unless $app =~ /^[A-Za-z0-9_.-]+$/;
my $container = "mc-bedrock-$app";
my $remote    = '/bedrock/config/allowlist.json';

sub usage {
    my ($code) = @_;
    my $out = $code ? \*STDERR : \*STDOUT;
    print {$out} <<'USAGE';
Usage:
  whitelist.pl list
  whitelist.pl add <gamertag> [<gamertag> ...]
  whitelist.pl remove <gamertag> [<gamertag> ...]

Uses APP_NAME (default: minecraft) to find the container mc-bedrock-<APP_NAME>.
add/remove send `allowlist add|remove <name>` to the server console through
docker attach, so the change is live without a restart. The container needs
stdin_open and tty (see docker-compose.yml).
USAGE
    exit $code;
}

sub fail_usage {
    my ($msg) = @_;
    print STDERR "$msg\n";
    usage(1);
}

# Read the allowlist from the container. Returns an array ref of entries.
sub read_entries {
    my $dir  = tempdir(CLEANUP => 1);
    my $file = "$dir/allowlist.json";

    # Container name and path are fixed or validated, so plain shell quoting is safe.
    my $copied = system("docker cp '$container:$remote' '$file' 2>/dev/null") == 0;
    return [] unless $copied && -s $file;

    open my $fh, '<', $file or die "cannot read $file: $!\n";
    my $text = do { local $/; <$fh> };
    close $fh;

    # The server writes null when the list is empty.
    my $data = decode_json($text);
    return ref $data eq 'ARRAY' ? $data : [];
}

sub print_list {
    my ($indent) = @_;
    $indent //= '';
    my @names = sort { lc($a) cmp lc($b) } map { $_->{name} } @{ read_entries() };
    if (!@names) {
        print "${indent}(allowlist is empty)\n";
        return;
    }
    print "$indent$_\n" for @names;
}

# Send one console command per name and show the server's reply lines.
sub console_cmd {
    my ($cmd, @names) = @_;

    my $open_stdin = `docker inspect -f '{{.Config.OpenStdin}}' $container 2>/dev/null`;
    chomp $open_stdin;
    die "container $container has no open stdin; add stdin_open/tty to docker-compose.yml and recreate it\n"
        unless $open_stdin eq 'true';

    my $since = time;

    # docker attach does not exit when its stdin closes (it waits for the
    # container's output), so timeout ends it after a fixed time. The attach
    # output is discarded; the replies are read back from docker logs below.
    # --sig-proxy=false: killing the client does not signal the server.
    my $secs = int(@names * 0.5) + 4;
    my $att_cmd = "exec timeout -s KILL $secs docker attach --sig-proxy=false $container >/dev/null";
    open my $att, '|-', $att_cmd or die "cannot run docker attach: $!\n";
    $att->autoflush(1);
    for my $name (@names) {
        print {$att} "allowlist $cmd $name\n";
        sleep 0.5;
    }
    sleep 2;
    close $att;

    print "server replies:\n";
    open my $logs, '-|', "docker logs --since $since $container 2>&1"
        or die "cannot run docker logs: $!\n";
    while (my $line = <$logs>) {
        next unless $line =~ /allowlist|Added|Removed|ERROR/;
        print "  $line";
    }
    close $logs;
}

my $cmd = shift @ARGV;
usage(0) unless defined $cmd;
usage(0) if $cmd =~ /^(?:-h|--help|help)$/;
fail_usage("unknown command: $cmd") unless $cmd =~ /^(?:list|add|remove)$/;

if ($cmd eq 'list') {
    system("docker inspect $container >/dev/null 2>&1") == 0
        or die "container $container is not running / does not exist\n";
    print_list();
    exit 0;
}

fail_usage("give at least one gamertag") unless @ARGV;
for my $name (@ARGV) {
    die "gamertags may not contain line breaks\n" if $name =~ /[\r\n]/;
}

system("docker inspect $container >/dev/null 2>&1") == 0
    or die "container $container is not running / does not exist\n";

console_cmd($cmd, @ARGV);

print "current allowlist:\n";
print_list('  ');
