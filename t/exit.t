#!/usr/bin/env perl

use strict ;
use warnings ;

use Test::More ;
use FindBin ;
use File::Spec ;
use File::Temp qw/tempfile/ ;

my $bin = File::Spec->catfile($FindBin::Bin, '..', 'md-table-formatter') ;

sub run_tool
{
my ($args, $input) = @_ ;

my ($in_fh, $in_path) = tempfile() ;
binmode($in_fh, ':utf8') ;
print $in_fh $input ;
close $in_fh ;

my ($err_fh, $err_path) = tempfile() ;
close $err_fh ;

my $cmd = join(' ', map { "'$_'" } ($^X, $bin, @$args, $in_path)) . " 2>'$err_path'" ;
my $output = `$cmd` ;
my $status = $? >> 8 ;

open(my $efh, '<:utf8', $err_path) or die $! ;
local $/ ;
my $stderr = <$efh> ;
close $efh ;
unlink $in_path, $err_path ;

return ($output, $status, $stderr) ;
}

my $fits  = "| A | B |\n|---|---|\n| 1 | 2 |\n" ;
my $wide  = "| A   | B   |\n|---|---|\n| " . ('x' x 30) . " | 2 |\n" ;
my $wide_table = "| " . ('x' x 30) . " |\n|---|\n| 1 |\n" ;

my ($out, $status) = run_tool([], $fits) ;
is($status, 0, 'formatted table exits 0') ;

($out, $status) = run_tool(['-r', '4'], $wide) ;
is($status, 1, 'overflowing rows exit 1 even without --check-width') ;
like($out, qr/^@/m, 'overflowing rows are marked with @') ;

($out, $status) = run_tool(['-m', '4'], $wide) ;
is($status, 1, 'a table that does not fit --max-width exits 1') ;
is($out, $wide, 'a table that does not fit --max-width is passed through') ;

($out, $status, my $err) = run_tool(['--bogus'], $fits) ;
is($status, 2, 'unknown option exits 2') ;
like($err, qr/Usage:/, 'unknown option prints usage') ;

($out, $status) = run_tool(['--separator', 'dotted'], $fits) ;
is($status, 2, 'bad --separator value exits 2') ;

($out, $status) = run_tool(['--column-width', 'x=1'], $fits) ;
is($status, 2, 'bad --column-width value exits 2') ;

($out, $status) = run_tool(['-s', 'abc'], $fits) ;
is($status, 2, 'a non-numeric --style exits 2') ;

($out, $status) = run_tool(['-s', '7'], $fits) ;
is($status, 2, 'a --style above 6 exits 2') ;

# --min-dashes shapes the style 0 delimiter row and widens its columns.

($out, $status) = run_tool(['--min-dashes', '6'], $fits) ;
is(
	$out,
	"| A      | B      |\n| ------ | ------ |\n| 1      | 2      |\n",
	'--min-dashes 6 widens a style 0 column'
	) ;

# The framed styles fill the border and size a column to its content.

($out, $status) = run_tool(['-s', '2', '--min-dashes', '6'], $fits) ;
is(
	$out,
	"+--------+--------+\n| A      | B      |\n+--------+--------+\n| 1      | 2      |\n+--------+--------+\n",
	'--min-dashes does not widen a style 2 column'
	) ;
is($status, 0, 'style 2 with --min-dashes exits 0') ;

# Without side pipes the border must still line up with the rows.

($out, $status) = run_tool(['--no-sides'], $fits) ;
is(
	$out,
	"A   | B  \n--- | ---\n1   | 2  \n",
	'--no-sides keeps the columns aligned'
	) ;

# Style 6 draws a line under each column, as wide as the column.

($out, $status) = run_tool(['-s', '6'], $fits) ;
is(
	$out,
	" ___ ___ \n  A   B  \n ___ ___ \n  1   2  \n ___ ___ \n",
	'style 6 fills each line under its column'
	) ;

($out, $status) = run_tool(['-r', 'abc'], $fits) ;
is($status, 2, 'a non-numeric --max-row-width exits 2') ;

{
my $missing = File::Spec->catfile($FindBin::Bin, 'does-not-exist.md') ;
my $cmd = join(' ', map { "'$_'" } ($^X, $bin, $missing)) . ' 2>/dev/null' ;
my $output = `$cmd` ;
is($? >> 8, 2, 'an unreadable input file exits 2') ;
}

($out, $status) = run_tool(['-c', '-r', '4'], $wide) ;
is($status, 1, '--check-width still exits 1 on overflow') ;

my ($err_fh, $err_path) = tempfile() ;
close $err_fh ;
my ($in_fh, $in_path) = tempfile() ;
print $in_fh $wide ;
close $in_fh ;
my $cmd = join(' ', map { "'$_'" } ($^X, $bin, '-c', '-r', '4', $in_path)) . " 2>'$err_path'" ;
`$cmd` ;
open(my $efh, '<:utf8', $err_path) or die $! ;
local $/ ;
my $stderr = <$efh> ;
close $efh ;
unlink $in_path, $err_path ;

like($stderr, qr/"line": 1/, '--check-width reports the header line') ;
like($stderr, qr/"line": 3/, '--check-width reports the data line') ;
like($stderr, qr/"cells_rendered_widths"/, '--check-width reports rendered widths') ;

my $code_pipe = "| Cmd | Note |\n|---|---|\n| `a|b` | x |\n" ;
my $escaped   = "| Cmd | Note |\n|---|---|\n| `a\\|b` | x |\n" ;

($out, $status) = run_tool([], $code_pipe) ;
is($status, 1, 'a bare pipe inside a code span exits 1') ;
like($out, qr/^@/m, 'a row with a bare pipe inside a code span is marked') ;

($out, $status, $err) = run_tool(['--check-width'], $code_pipe) ;
is($status, 1, '--check-width exits 1 for a code-span pipe') ;
like($err, qr/"pipe_in_code_span": true/, '--check-width names the code-span pipe') ;
like($err, qr/"line": 3/, '--check-width reports the code-span row line') ;

($out, $status, $err) = run_tool([], $escaped) ;
is($status, 0, 'an escaped pipe inside a code span exits 0') ;
unlike($out, qr/^@/m, 'an escaped pipe inside a code span is not marked') ;

{ # the header can carry the same mistake
my $header = "| `a|b` | Note |\n|---|---|\n| x | y |\n" ;
($out, $status) = run_tool([], $header) ;
is($status, 1, 'a code-span pipe in the header exits 1') ;
like($out, qr/^@\|/m, 'the marked header line starts with @') ;
}

done_testing() ;
