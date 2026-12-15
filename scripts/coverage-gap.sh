#!/usr/bin/env bash
set -eu

usage() {
  echo "Usage: coverage-gap.sh <project> <swagger json url or file> [path filter regex]"
  echo "Prints one line per swagger operation: covered (a 2xx status is checked) | partial (only error cases) | MISSING, method, path, env key, feature files."
  exit 2
}
[ $# -ge 2 ] || usage
project="$(cd "$1" && pwd)"
source="$2"
filter="${3:-.}"

spec="$(mktemp)"
trap 'rm -f "$spec"' EXIT
case "$source" in
  http*) curl -sf -m 60 "$source" -o "$spec" || { echo "cannot download $source"; exit 1; } ;;
  *) cp "$source" "$spec" ;;
esac

cd "$project"
SPEC="$spec" FILTER="$filter" perl -CSD -MJSON::PP -e '
  use strict;
  use warnings;
  sub slurp { my ($p) = @_; open(my $fh, "<:encoding(UTF-8)", $p) or return ""; local $/; my $t = <$fh>; close $fh; $t =~ s/\r\n/\n/g; return $t; }
  sub norm { my ($p) = @_; $p =~ s/\{[^}]+\}/{}/g; $p =~ s#/+$##; return lc $p; }

  my $doc = decode_json(do { open(my $fh, "<:raw", $ENV{SPEC}) or die; local $/; <$fh> });
  my $filter = qr/$ENV{FILTER}/;

  my (%vars, %keys);
  for my $file (glob("env/default/*.properties")) {
    next if $file =~ /(users|database)\.properties$/;
    for (split /\n/, slurp($file)) {
      next unless /^\s*([\w.-]+)\s*=\s*(.*?)\s*$/;
      $vars{$1} = $2;
    }
  }
  for my $key (keys %vars) {
    next unless $key =~ /\.endpoint\.([\w-]+)$/;
    my $name = $1;
    my $path = $vars{$key};
    1 while $path =~ s/\{\{env:([\w.-]+)\}\}/defined $vars{$1} ? $vars{$1} : ""/e;
    push @{ $keys{norm($path)} }, [$key, $name];
  }

  my @features = split /\n/, `find features -name "*.feature" 2>/dev/null`;
  my %blocks = map { my $t = slurp($_); $_ => [split /^\s*Scenario/m, $t] } @features;

  my ($total, $covered, $partial) = (0, 0, 0);
  my @rows;
  for my $path (sort keys %{ $doc->{paths} }) {
    next unless $path =~ $filter;
    for my $method (sort keys %{ $doc->{paths}{$path} }) {
      next unless $method =~ /^(get|post|put|patch|delete)$/;
      my $m = uc $method;
      $total++;
      my (@names, @files);
      my $happy = 0;
      for my $k (@{ $keys{norm($path)} || [] }) {
        my ($key, $name) = @$k;
        push @names, $name;
        for my $f (@features) {
          for my $b (@{ $blocks{$f} }[1 .. $#{ $blocks{$f} }]) {
            next unless index($b, "endpoint.$name}}") >= 0 || $b =~ /\|\s*\Q$name\E\s*\|/;
            next unless $b =~ /"\Q$m\E"|\|\s*\Q$m\E\s*\|/;
            push @files, $f;
            $happy = 1 if $b =~ /status code is "2\d\d"|\|\s*2\d\d\s*\|/;
          }
        }
      }
      my %seen;
      @files = grep { !$seen{$_}++ } @files;
      my $state = !@files ? "MISSING" : $happy ? "covered" : "partial";
      $covered++ if $state eq "covered";
      $partial++ if $state eq "partial";
      push @rows, join("\t", $state, $m, $path, (@names ? join(",", @names) : "-"), (@files ? join(",", @files) : "-"));
    }
  }
  my %rank = (MISSING => 0, partial => 1, covered => 2);
  print "$_\n" for sort { $rank{(split /\t/, $a)[0]} <=> $rank{(split /\t/, $b)[0]} || $a cmp $b } @rows;
  printf "== %d of %d operations covered (%d%%), %d partial, %d missing\n", $covered, $total, $total ? 100 * $covered / $total : 0, $partial, $total - $covered - $partial;
'
