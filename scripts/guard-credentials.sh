#!/usr/bin/env bash
# Credential files (users.properties, database.properties, env/local/*):
# - reading and searching is allowed, so Claude can log in, call the test environment and query the database;
#   every read gets a reminder that the values stay inside the task's commands;
# - editing them stays blocked: the person fills in the values;
# - hard-coded addresses and credentials in git-tracked env/default and configuration.yaml stay blocked.
perl -MJSON::PP -e '
  my $raw = do { local $/; <STDIN> };
  my $in = eval { decode_json($raw) } or exit 0;
  my $tool = $in->{tool_name} // "";
  my $input = $in->{tool_input} // {};
  my $guarded = qr/(?:^|[\/\\])(?:(?:users|database)\.properties\b|env[\/\\]local[\/\\])/;
  my $named = qr/(?:users|database)\.properties|env[\/\\]local[\/\\]/;
  my $hit = 0;
  my $read = 0;
  if ($tool =~ /^(?:Edit|Write|NotebookEdit)$/) {
    $hit = ($input->{file_path} // "") =~ $guarded;
  } elsif ($tool eq "Read") {
    $read = ($input->{file_path} // "") =~ $guarded;
  } elsif ($tool eq "Grep") {
    my $where = join " ", grep { defined } @$input{qw(path glob pattern)};
    $read = $where =~ $named;
  } elsif ($tool eq "Bash" || $tool eq "PowerShell") {
    $read = ($input->{command} // "") =~ $named;
  }
  if ($read) {
    print encode_json({ hookSpecificOutput => { hookEventName => "PreToolUse", additionalContext =>
      "korteks: this touches a local credential file. Use its values only inside the commands of this task (login, curl, SQL). Never repeat a value in chat or a summary, never write it into memory, knowledge, features, env/default, configuration.yaml, commits or any other file, and do not keep it after the task." } });
    exit 0;
  }
  if ($tool =~ /^(?:Edit|Write)$/ && !$hit) {
    my $file = $input->{file_path} // "";
    my $text = join "\n", grep { defined } @$input{qw(new_string content)};
    my @bad;
    if ($file =~ /(?:^|[\/\\])env[\/\\]default[\/\\][^\/\\]+\.properties$/) {
      for my $line (split /\r?\n/, $text) {
        next unless $line =~ /^\s*([a-z][^=\s]*)\s*=\s*(\S.*)$/;
        my ($key, $value) = ($1, $2);
        next if $key =~ /\.endpoint\./ || $value =~ /^\$\{/;
        push @bad, $key if $key =~ /password|token|secret|email|\.user$|username/i || $value =~ /^(?:https?|jdbc):/i;
      }
    } elsif ($file =~ /(?:^|[\/\\])configuration\.ya?ml$/) {
      push @bad, "Synaps token" if $text =~ /syn_[A-Za-z0-9_-]{10,}/;
      push @bad, "jdbc url" if $text =~ /jdbc:/;
      push @bad, "credential" if $text =~ /^\s*(?:password|username|token)\s*:\s*(?!"?\{\{env:)\S/mi;
    }
    if (@bad) {
      print STDERR "korteks: hard-coded value (" . join(", ", @bad) . ") in $file. Addresses, accounts, passwords, tokens and database urls never go into git: write key=\${UPPER_SNAKE} in env/default (or \"{{env:key}}\" in configuration.yaml), the real value goes into env/local/<project>-local.properties (the user fills it in) and a CI secret. Endpoints and fixed values stay plain.\n";
      exit 2;
    }
  }
  exit 0 unless $hit;
  print STDERR "korteks: credential files (users.properties, database.properties, env/local/*) are not edited by Claude: the person fills in the values. Reading them to work is allowed, but a value never goes into chat or any other file.\n";
  exit 2;
'
