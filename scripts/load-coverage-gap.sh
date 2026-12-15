#!/usr/bin/env bash
set -eu

usage() {
  echo "Usage: load-coverage-gap.sh <functional project> <load project> <swagger/openapi json url or file> [path filter regex]"
  echo "One line per operation: LOAD-MISSING (a functional test calls it, no load journey does) first, then ok, load-only and none."
  echo "Ends with the counts. A gap is closed by a load block or by a written reason in knowledge (see knowledge/overcell/load-coverage.md)."
  exit 2
}
[ $# -ge 3 ] || usage
func="$(cd "$1" && pwd)"
load="$(cd "$2" && pwd)"
source="$3"
filter="${4:-.}"

spec="$(mktemp)"
trap 'rm -f "$spec"' EXIT
case "$source" in
  http*) curl -sf -m 60 "$source" -o "$spec" || { echo "cannot download $source"; exit 1; } ;;
  *) cp "$source" "$spec" ;;
esac

SPEC="$spec" FUNC="$func" LOAD="$load" FILTER="$filter" perl -CSD -MJSON::PP -MFile::Find -e '
use strict;
use warnings;
sub slurp { my ($p) = @_; open(my $fh, "<:encoding(UTF-8)", $p) or return ""; local $/; my $t = <$fh>; close $fh; $t =~ s/\r\n/\n/g; return $t; }
sub props {
  my ($repo) = @_; my %v;
  for my $f (glob("$repo/env/default/*.properties")) {
    next if $f =~ /(users|database)\.properties$/;
    for (split /\n/, slurp($f)) { $v{$1} = $2 if /^\s*([\w.-]+)\s*=\s*(.*?)\s*$/; }
  }
  return \%v;
}
sub norm {
  my ($p, $v) = @_;
  $p =~ s/\{\{env:([\w.-]+)\}\}/exists $v->{$1} ? $v->{$1} : "{{env:$1}}"/ge;
  $p = $v->{$p} if $p !~ m{^/} && $p !~ /\{\{/ && exists $v->{$p};
  $p =~ s/\?.*$//;
  $p =~ s/\{\{[^}]*\}\}/{}/g; $p =~ s/\{[^}]*\}/{}/g; $p =~ s/<[^>]*>/{}/g;
  $p =~ s{/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}(?=/|$)}{/{}}g;
  $p =~ s{/\d+(?=/|$)}{/{}}g;
  $p =~ s{/+$}{};
  return lc $p;
}
sub features { my ($root, @dirs) = @_; my @f; for my $d (@dirs) { next unless -d "$root/$d"; find(sub { push @f, $File::Find::name if /\.feature$/ }, "$root/$d"); } return @f; }

my $doc = decode_json(do { open(my $fh, "<:raw", $ENV{SPEC}) or die; local $/; <$fh> });
my $filter = qr/$ENV{FILTER}/;
my ($fv, $lv) = (props($ENV{FUNC}), props($ENV{LOAD}));

my %fused;
for my $file (features($ENV{FUNC}, "features")) {
  my $path = "";
  for (split /\n/, slurp($file)) {
    $path = $1 if /Set the request path to "([^"]*)"/;
    if (/Send the "([A-Z]+)" request(?: to "([^"]*)")?/) { my $p = defined $2 ? $2 : $path; $fused{"$1 " . norm($p, $fv)} = 1; }
  }
}
my %lused;
for my $file (features($ENV{LOAD}, "features", "perf", "blocks")) {
  for (split /\n/, slurp($file)) { $lused{"$1 " . norm($2, $lv)} = 1 if /Send the "([A-Z]+)" request to "([^"]+)"/; }
}
sub hit {
  my ($used, $m, $n) = @_;
  return 1 if $used->{"$m $n"};
  (my $rx = quotemeta($n)) =~ s/\\\{\\\}/[^\/]+/g;
  for (keys %$used) { my ($um, $up) = split / /, $_, 2; return 1 if $um eq $m && $up =~ /^$rx$/; }
  return 0;
}
my (@rows, %count);
for my $p (sort keys %{ $doc->{paths} }) {
  next unless $p =~ $filter;
  for my $m (qw(get post put patch delete)) {
    next unless $doc->{paths}{$p}{$m};
    my $n = norm($p, {});
    my ($f, $l) = (hit(\%fused, uc $m, $n), hit(\%lused, uc $m, $n));
    my $s = $f && !$l ? "LOAD-MISSING" : $f && $l ? "ok" : $l ? "load-only" : "none";
    $count{$s}++;
    push @rows, [$s, uc $m, $p];
  }
}
my %order = ("LOAD-MISSING" => 0, ok => 1, "load-only" => 2, none => 3);
printf "%-13s %-6s %s\n", @$_ for sort { $order{$a->[0]} <=> $order{$b->[0]} || $a->[2] cmp $b->[2] } @rows;
printf "\nfunctional tests: %d, under load: %d, LOAD-MISSING: %d, load-only: %d, none: %d (of %d operations)\n",
  ($count{ok} // 0) + ($count{"LOAD-MISSING"} // 0), ($count{ok} // 0) + ($count{"load-only"} // 0), $count{"LOAD-MISSING"} // 0, $count{"load-only"} // 0, $count{none} // 0, scalar @rows;
'
