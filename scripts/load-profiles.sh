#!/usr/bin/env bash
set -eu

usage() {
  cat <<'EOF'
Usage: load-profiles.sh <load project> [area ...]
Generates one Overcell feature per load profile and module from blocks/api/<area>/*.feature:
  features/api/<area>-api.feature            baseline on UAT: only the journeys marked uat-safe
  perf/api/<area>-stress|spike|soak|capacity.feature   performance environment: every journey
Needs blocks/api/profiles.conf (tag=, title=, login=, area.<area>=<title>) and blocks/api/setup.txt
(the lines of "How the load is given" before the profile). Every block starts with a "# load:" line:
uat-safe | perf-only: <reason> | before | perf-before | cleanup | perf-cleanup.
See knowledge/overcell/load-coverage.md.
EOF
  exit 2
}
[ $# -ge 1 ] || usage
repo="$(cd "$1" && pwd)"
shift
cd "$repo"
[ -f blocks/api/profiles.conf ] || { echo "missing blocks/api/profiles.conf"; exit 1; }
[ -f blocks/api/setup.txt ] || { echo "missing blocks/api/setup.txt"; exit 1; }

AREAS="$*" perl -CSD -e '
use strict;
use warnings;

sub slurp { my ($p) = @_; open(my $fh, "<:encoding(UTF-8)", $p) or die "$p: $!"; local $/; my $t = <$fh>; close $fh; $t =~ s/\r\n/\n/g; return $t; }
sub spew { my ($p, $t) = @_; open(my $fh, ">:encoding(UTF-8)", $p) or die "$p: $!"; print $fh $t; close $fh; }

my %conf;
for (split /\n/, slurp("blocks/api/profiles.conf")) { next if /^\s*(#|$)/; $conf{$1} = $2 if /^\s*([^=]+?)\s*=\s*(.*?)\s*$/; }
for my $k (qw(tag title login)) { die "profiles.conf: $k= is missing\n" unless $conf{$k}; }
my $setup = slurp("blocks/api/setup.txt");
$setup =~ s/\s+$//;

my $profile_lines = {
  api => [
    "    # How many users work: from 0 to 3 within 1 minute, then 3 users for 5 minutes",
    "    * The number of users working at the same time changes from 0 to 3 within 1 minute",
    "    * 3 users keep working at the same time for 5 minutes",
    "    * Stop the test after 8 minutes at the latest",
    "    * Stop new load when more than 20% of requests fail in the last 30 seconds, with at least 20 requests, for 10 seconds; give active journeys 30 seconds to finish",
    "",
    "    # When the test passes",
    "    * 95% of the requests must answer within 1 second",
    "    * No more than 1% of the requests may fail" ],
  stress => [
    "    # How many users work: 6 steps from 10 to 100, each step 2 minutes, with 20 seconds of climbing between steps",
    "    * Before measuring, 2 users warm up the system for 30 seconds",
    "    * The number of users working at the same time climbs in 6 steps from 10 to 100, each step lasting 2 minutes and climbing for 20 seconds",
    "    * Stop the test after 18 minutes at the latest",
    "    * Stop new load when more than 20% of requests fail in the last 30 seconds, with at least 30 requests, for 10 seconds; give active journeys 30 seconds to finish",
    "",
    "    # When the test passes",
    "    * 95% of the requests must answer within 2 seconds",
    "    * No more than 1% of the requests may fail" ],
  spike => [
    "    # How many users come: 1 a second for 2 minutes, 150 within 10 seconds, 1 a second for 3 minutes",
    "    * 1 new users arrive every second for 2 minutes",
    "    * 150 users arrive as a sudden peak within 10 seconds",
    "    * 1 new users arrive every second for 3 minutes",
    "    * Stop the test after 10 minutes at the latest",
    "    * Stop new load when more than 20% of requests fail in the last 30 seconds, with at least 30 requests, for 10 seconds; give active journeys 30 seconds to finish",
    "",
    "    # When the test passes",
    "    * 95% of the requests must answer within 5 seconds",
    "    * No more than 2% of the requests may fail" ],
  soak => [
    "    # How many users work: from 0 to 20 within 1 minute, then 20 users for 22 minutes",
    "    * The number of users working at the same time changes from 0 to 20 within 1 minute",
    "    * 20 users keep working at the same time for 22 minutes",
    "    * Stop the test after 26 minutes at the latest",
    "    * Stop new load when more than 20% of requests fail in the last 30 seconds, with at least 30 requests, for 10 seconds; give active journeys 30 seconds to finish",
    "",
    "    # When the test passes",
    "    * 95% of the requests must answer within 2 seconds",
    "    * No more than 1% of the requests may fail" ],
  capacity => [
    "    # Search: each level settles 20 seconds and is measured 60 seconds",
    "    * Find capacity from 10 to 150 users working at the same time in steps of 10",
    "    * At each capacity level, settle for 20 seconds and measure for 60 seconds",
    "    * Capacity passes with at least 200 requests, 95% within 2 seconds and no more than 1% failed",
    "    * Finish capacity search within 25 minutes",
    "    * Stop new load when more than 20% of requests fail in the last 30 seconds, with at least 30 requests, for 10 seconds; give active journeys 30 seconds to finish" ],
};
my %notes = (
  api => "  # Baseline per endpoint: 3 users at the same time for 5 minutes. UAT-safe: only the journeys that leave no data and notify nobody.\n  # Logins happen once in \@before. Heavy profiles of the same journeys: perf/api/<area>-*.feature.",
  stress => "  # Stress: 10, 28, 46, 64, 82 and 100 users at the same time on this module\x27s endpoints only, 2 minutes each. At which step do p95 or errors break?",
  spike => "  # Spike: a calm 2 minutes, 150 users within 10 seconds on this module\x27s endpoints, then calm again. Does it survive and recover?",
  soak => "  # Soak: 20 users on this module\x27s endpoints for 22 minutes (one login lives about 30 minutes). Do the answers get slower over time?",
  capacity => "  # Capacity: 10, 20 … 150 users at the same time on this module\x27s endpoints; the highest level that still meets the target is the capacity.\n  # Each level is its own run with its own \@before logins and clean-up; the verdict is in target/overcell/<feature>/capacity-summary.txt.",
);
my %tags = (api => "\@api-load", stress => "\@perf \@stress", spike => "\@perf \@spike", soak => "\@perf \@soak", capacity => "\@perf \@capacity");
my $heavy = "  # HEAVY: only on the performance environment (`./load --env perf perf/api/<name>.feature`), never on UAT.\n  # Agree the window with the system owners first. Includes the journeys marked perf-only (they leave data or notify people on a shared UAT).";

opendir(my $dh, "blocks/api") or die;
my @areas = sort grep { -d "blocks/api/$_" && !/^\./ } readdir $dh;
closedir $dh;
my @wanted = split /\s+/, ($ENV{AREAS} // "");
@areas = grep { my $a = $_; grep { $_ eq $a } @wanted } @areas if @wanted;

for my $area (@areas) {
  my $title = $conf{"area.$area"} // $area;
  opendir(my $bh, "blocks/api/$area") or die;
  my @files = sort grep { /\.feature$/ } readdir $bh;
  closedir $bh;
  my (@journeys, @prep, @clean);
  for my $f (@files) {
    my $t = slurp("blocks/api/$area/$f");
    my ($ft) = $t =~ /^Feature:\s*(.+?)\s*$/m;
    my ($mode) = $t =~ /^\s*#\s*load:\s*(.+?)\s*$/m;
    die "blocks/api/$area/$f: missing a \"# load:\" line\n" unless defined $mode;
    die "blocks/api/$area/$f: request names must not contain \":\" in the Feature title (Windows result folders)\n" if $ft =~ /:/;
    my $b = { file => $f, title => $ft, mode => $mode, text => $t };
    if ($mode =~ /^(before|perf-before)$/) { push @prep, $b }
    elsif ($mode =~ /^(cleanup|perf-cleanup)$/) { push @clean, $b }
    elsif ($mode =~ /^(uat-safe|perf-only)/) { push @journeys, $b }
    else { die "blocks/api/$area/$f: unknown load mode \"$mode\"\n" }
  }
  for my $key (qw(api stress spike soak capacity)) {
    my @use = $key eq "api" ? grep { $_->{mode} eq "uat-safe" } @journeys : @journeys;
    next unless @use;
    my @p = grep { $_->{mode} eq "before" || $key ne "api" } @prep;
    my @c = grep { $_->{mode} eq "cleanup" || $key ne "api" } @clean;
    my $o = "\@$conf{tag} $tags{$key} \@$area\n";
    $o .= "Feature: " . ($key eq "api" ? "$conf{title} $title API under load" : "$conf{title} $title API $key test") . "\n\n";
    $o .= "  # Generated from blocks/api/$area/ by korteks scripts/load-profiles.sh - every endpoint of the module that has a functional test, one journey each.\n";
    $o .= "$notes{$key}\n";
    $o .= "$heavy\n" if $key ne "api";
    my @left = grep { $_->{mode} ne "uat-safe" } @journeys;
    $o .= "  # Left out on UAT (perf-only, see perf/api/$area-*.feature): " . join("; ", map { $_->{title} } @left) . ".\n" if $key eq "api" && @left;
    $o .= "\n  Scenario: How the load is given\n\n$setup\n\n";
    $o .= join("\n", @{ $profile_lines->{$key} }) . "\n";
    $o .= "\n  \@before\n  Scenario: Log in once with every role\n    * Do the steps of \"$conf{login}\"\n";
    $o .= "    * Do the steps of \"blocks/api/$area/$_->{file}\"\n" for @p;
    for my $j (@use) { $o .= "\n  Scenario: $j->{title}\n    * Do the steps of \"blocks/api/$area/$j->{file}\"\n    * The user waits 1 to 3 seconds\n"; }
    my $lists = grep { $_->{text} =~ /clean-up list/ } @use;
    if (@c && (@p || $lists)) {
      $o .= "\n  \@cleanup\n  Scenario: Delete what the load left behind\n";
      $o .= "    * Do the steps of \"blocks/api/$area/$_->{file}\"\n" for @c;
    }
    my $dir = $key eq "api" ? "features/api" : "perf/api";
    system("mkdir", "-p", $dir);
    spew("$dir/$area-" . ($key eq "api" ? "api" : $key) . ".feature", $o);
  }
  printf "%s: %d journeys (%d uat-safe)%s%s\n", $area, scalar @journeys, scalar(grep { $_->{mode} eq "uat-safe" } @journeys), (@prep ? ", before" : ""), (@clean ? ", clean-up" : "");
}
'
