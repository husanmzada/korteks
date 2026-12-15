#!/usr/bin/env bash
set -eu

usage() {
  echo "Usage: step-check.sh [--overcell] <feature file or folder>..."
  echo "Checks every step line against the Neyron step docs (with --overcell: the Overcell step docs) in knowledge/, without Maven or a test environment."
  echo "Prints UNKNOWN <file>:<line> <step> for each step no doc pattern matches; exit 1 when any is unknown."
  exit 2
}
mode=neyron
if [ "${1:-}" = "--overcell" ]; then mode=overcell; shift; fi
[ $# -ge 1 ] || usage

root="$(cd "$(dirname "$0")/.." && pwd)"
files="$(mktemp)"
trap 'rm -f "$files"' EXIT
for target in "$@"; do
  if [ -d "$target" ]; then find "$target" -name '*.feature' -type f; else echo "$target"; fi
done > "$files"

if [ "$mode" = overcell ]; then docs="$root/knowledge/overcell/steps.md"; else docs="$root/knowledge/neyron/steps"; fi
MODE="$mode" DOCS="$docs" FILES="$files" perl -CSD -e '
  use strict;
  use warnings;
  my @docs;
  for my $d (split /:(?=[A-Za-z]:|\/)/, $ENV{DOCS}) {
    if (-d $d) { opendir(my $dh, $d) or next; push @docs, map { "$d/$_" } grep { /\.md$/ } readdir $dh; closedir $dh; }
    elsif (-f $d) { push @docs, $d; }
  }
  my @patterns;
  for my $doc (@docs) {
    open(my $fh, "<:encoding(UTF-8)", $doc) or next;
    my ($catalogue, $block) = (0, 0);
    my $str = q{(?:"(?:[^"\\\\]|\\\\.)*"|\x27(?:[^\x27\\\\]|\\\\.)*\x27)};
    my $num = q{-?\d+(?:\.\d+)?};
    my $time = "$num\\s*(?:ms|milliseconds?|seconds?|minutes?|hours?)";
    my %type = (
      string => $str, int => q{-?\d+}, double => $num, float => $num, word => q{\S+},
      percent => "$num%", time => $time, rate => "$num\\s+(?:new\\s+)?users?\\s+per\\s+(?:second|minute|hour)",
    );
    while (my $line = <$fh>) {
      if ($ENV{MODE} eq "overcell") {
        $catalogue = 1 if $line =~ /^## Step kataloqu/;
        next unless $catalogue;
        if ($line =~ /^```/) { $block = !$block; next; }
        next unless $block;
        $line =~ s/\r?\n$//;
        next unless $line =~ /\S/;
        my @parts = split /(\{[a-z]+\}|\([^()\s]+\)|[A-Za-z]+(?:\/[A-Za-z]+)+)/, $line;
        my $re = join "", map {
          /^\{([a-z]+)\}$/ ? ($type{$1} // q{.+?})
          : /^\(([^()\s]+)\)$/ ? "(?:" . quotemeta($1) . ")?"
          : m{^[A-Za-z]+(?:/[A-Za-z]+)+$} ? "(?:" . join("|", map { quotemeta } split m{/}) . ")"
          : quotemeta($_)
        } grep { length } @parts;
        push @patterns, qr/^$re$/;
        next;
      }
      while ($line =~ /`([A-Z][^`]*)`/g) {
        my $step = $1;
        next if $step =~ /^\{\{/;
        my @parts = split /("<[^>]*>"|"\{[a-z]+\}"|\{string\}|\{int\}|\{word\}|<[^>]+>)/, $step;
        my $re = join "", map {
          /^"<[^>]*>"$/ || /^"\{[a-z]+\}"$/ || $_ eq "{string}" ? q{(?:"(?:[^"\\\\]|\\\\.)*"|\x27(?:[^\x27\\\\]|\\\\.)*\x27)}
          : $_ eq "{int}" ? q{-?\d+}
          : $_ eq "{word}" ? q{\S+}
          : /^<[^>]+>$/ ? q{.+}
          : quotemeta($_)
        } @parts;
        push @patterns, qr/^$re$/;
      }
    }
    close $fh;
  }
  die "no step docs found\n" unless @patterns;
  my %locators;
  sub locators_of {
    my ($file) = @_;
    (my $dir = $file) =~ s{[/\\][^/\\]*$}{};
    while (length $dir && !-d "$dir/locators") { last unless $dir =~ s{[/\\][^/\\]*$}{}; }
    return undef unless -d "$dir/locators";
    return $locators{$dir} if $locators{$dir};
    my %keys;
    my @todo = ("$dir/locators");
    while (my $d = shift @todo) {
      opendir(my $dh, $d) or next;
      for my $e (grep { !/^\./ } readdir $dh) {
        if (-d "$d/$e") { push @todo, "$d/$e"; next; }
        next unless $e =~ /\.json$/;
        open(my $jh, "<:encoding(UTF-8)", "$d/$e") or next;
        my $text = do { local $/; <$jh> };
        close $jh;
        $keys{$1} = 1 while $text =~ /"([^"]+)"\s*:\s*\{/g;
      }
      closedir $dh;
    }
    return $locators{$dir} = \%keys;
  }
  open(my $list, "<", $ENV{FILES}) or die;
  my ($steps, $unknown) = (0, 0);
  while (my $file = <$list>) {
    chomp $file;
    open(my $fh, "<:encoding(UTF-8)", $file) or do { print "MISSING $file\n"; $unknown++; next; };
    my $known = locators_of($file);
    my $n = 0;
    while (my $line = <$fh>) {
      $n++;
      $line =~ s/\r?\n$//;
      next unless $line =~ /^\s*(?:\*|Given|When|Then|And|But)\s+(.+?)\s*$/;
      my $step = $1;
      $steps++;
      if ($known) {
        while ($step =~ /\belements? "([^"{}]+)"/g) {
          next if $known->{$1} || $1 =~ /<[^>]+>/;
          $unknown++;
          print "NO-LOCATOR $file:$n $1\n";
        }
      }
      next if grep { $step =~ $_ } @patterns;
      $unknown++;
      print "UNKNOWN $file:$n $step\n";
    }
    close $fh;
  }
  print "steps $steps, unknown $unknown\n";
  exit($unknown ? 1 : 0);
'
