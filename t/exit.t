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
my $err ;

my ($out, $status) = run_tool([], $fits) ;
is($status, 0, 'formatted table exits 0') ;

($out, $status) = run_tool(['-r', '4'], $wide) ;
is($status, 1, 'overflowing rows exit 1') ;
like($out, qr/^@/m, 'overflowing rows are marked with @') ;

($out, $status) = run_tool(['-m', '4'], $wide) ;
is($status, 1, 'a table that does not fit --max-width exits 1') ;
is($out, $wide, 'a table that does not fit --max-width is passed through') ;

# A passed-through table gets no @, so --debug must explain it.
($out, $status, $err) = run_tool(['-m', '4', '--debug'], $wide) ;
is($status, 1, 'a passed-through table with --debug still exits 1') ;
is($out, $wide, 'a passed-through table with --debug is unchanged') ;
like($err, qr/line 1: table \d+ chars > limit 4 chars; unchanged/, '--debug explains a passed-through table') ;
unlike($err, qr/fix:/, '--debug gives no fix line for a passed-through table') ;

($out, $status, $err) = run_tool(['--bogus'], $fits) ;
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

my ($err_fh, $err_path) = tempfile() ;
close $err_fh ;
my ($in_fh, $in_path) = tempfile() ;
print $in_fh $wide ;
close $in_fh ;
my $cmd = join(' ', map { "'$_'" } ($^X, $bin, '--debug', '-r', '4', $in_path)) . " 2>'$err_path'" ;
`$cmd` ;
open(my $efh, '<:utf8', $err_path) or die $! ;
local $/ ;
my $stderr = <$efh> ;
close $efh ;
unlink $in_path, $err_path ;

like($stderr, qr/^line 1: row \d+ chars > limit 4 chars \(@\)$/m, '--debug reports the header line in words') ;
like($stderr, qr/^line 3: row \d+ chars > limit 4 chars \(@\)$/m, '--debug reports the data line in words') ;
like($stderr, qr/^  line \d+ col \d+: cell \d+ chars, column \d+ chars; widening gives \d+ chars$/m, '--debug reports the cell and the column widths') ;
unlike($stderr, qr/\{"line"/, '--debug prints no JSON') ;

# --debug explains a marked row: the cell widths, the column widths, and the
# line and cell that set a column width.

my $short_marked = "| Key | Note |\n|---|---|\n| h | A long note that needs the second column to be wide. |\n| PgDn | Page |\n" ;

($out, $status, $err) = run_tool(['-r', '62', '--debug'], $short_marked) ;
is($status, 1, '--debug keeps exit 1 on a marked row') ;
like($out, qr/^@\| PgDn/m, '--debug does not change the output') ;
like($err, qr/line 4: row 63 chars > limit 62 chars \(@\)/, '--debug names the marked line and the widths') ;
like($err, qr/line 4 col 1: cell 4 chars, column 3 chars; widening gives 64 chars/, '--debug names the row, the column and both widths') ;
like($err, qr/line 3 col 2: cell 52 chars and sets the width/, '--debug names the cell that filled the column') ;
unlike($err, qr/fix:/, '--debug gives no fix line') ;

($out, $status, $err) = run_tool(['-r', '100', '--debug'], $short_marked) ;
is($status, 0, '--debug exits 0 when every row fits') ;
is($err, '', '--debug prints nothing when every row fits') ;

my $capped = "| Name | Description |\n|---|---|\n| a | a long description |\n" ;
($out, $status, $err) = run_tool(['--column-width', '2=8', '--debug'], $capped) ;
like($err, qr/line 3 col 2: cell 18 chars, column 8 chars \(--column-width\)/, '--debug names the option that limits the column') ;


# --json prints a pretty object with the row cells and a message.

($out, $status, $err) = run_tool(['-r', '62', '--json'], $short_marked) ;
is($status, 1, '--json alone keeps exit 1 on a marked row') ;
is($err, '', '--json alone prints nothing') ;

($out, $status, $err) = run_tool(['-r', '62', '--debug', '--json'], $short_marked) ;
is($status, 1, '--debug --json keeps exit 1 on a marked row') ;
like($out, qr/^@\| PgDn/m, '--json does not change the output') ;
like($err, qr/^\{\n  "line": 4,\n  "cause": "max-row-width",\n  "message": "line 4: row 63 chars > limit 62 chars \(@\)",/, '--json starts with a pretty row report') ;
like($err, qr/"text": "PgDn"/, '--json gives the cell text of the row') ;
like($err, qr/"width_set_by": \{\n\s+"line": 3,/, '--json nests the cell that set a column width') ;
unlike($err, qr/^  line 4 col 1/m, '--json prints no prose') ;

($out, $status, $err) = run_tool(['--column-width', '2=8', '--debug', '--json'], $capped) ;
is($status, 1, '--json keeps exit 1 on a capped cell') ;
like($err, qr/"cause": "column-width"/, '--json names the column width cause') ;
like($err, qr/"limited_by": "--column-width"/, '--json names the option that set the column') ;
unlike($err, qr/"row_width"/, '--json leaves out row fields for a column width cause') ;

($out, $status, $err) = run_tool(['-m', '4', '--debug', '--json'], $wide) ;
is($status, 1, '--json keeps exit 1 for a passed-through table') ;
is($out, $wide, '--json does not change the passed-through table') ;
like($err, qr/"cause": "max-width"/, '--json names --max-width') ;
like($err, qr/"table_width": \d+/, '--json gives the table width') ;

my $json_pipe = "| Cmd | Note |\n|---|---|\n| `a|b` | x |\n" ;
($out, $status, $err) = run_tool(['--debug', '--json'], $json_pipe) ;
like($err, qr/"cause": "pipe-in-code-span"/, '--json names a pipe in a code span') ;

($out, $status, $err) = run_tool(['-r', '100', '--debug', '--json'], $short_marked) ;
is($status, 0, '--debug --json exits 0 when every row fits') ;
is($err, '', '--debug --json prints nothing when every row fits') ;

# --completion writes a bash script and nothing else.

($out, $status, $err) = run_tool(['--completion', 'bash'], '') ;
is($status, 0, '--completion bash exits 0') ;
like($out, qr/complete -F _md_table_formatter md-table-formatter/, '--completion prints the bash hook') ;
like($out, qr/--column-width/, '--completion lists the options') ;
is($err, '', '--completion writes nothing to stderr') ;

($out, $status, $err) = run_tool(['--completion', 'fish'], $fits) ;
is($status, 2, 'an unsupported shell exits 2') ;
like($err, qr/supports bash only/, 'an unsupported shell is named') ;

($out, $status, $err) = run_tool(['--completion'], $fits) ;
is($status, 2, '--completion without a shell exits 2') ;

($out, $status, $err) = run_tool(['--column-width', '0'], $fits) ;
is($status, 2, 'a zero --column-width exits 2') ;
like($err, qr/width of 1 or more/, 'a zero --column-width is explained') ;

($out, $status, $err) = run_tool(['--column-width', '2=0'], $fits) ;
is($status, 2, 'a zero column width exits 2') ;

my $code_pipe = "| Cmd | Note |\n|---|---|\n| `a|b` | x |\n" ;
my $escaped   = "| Cmd | Note |\n|---|---|\n| `a\\|b` | x |\n" ;

($out, $status) = run_tool([], $code_pipe) ;
is($status, 1, 'a bare pipe inside a code span exits 1') ;
like($out, qr/^@/m, 'a row with a bare pipe inside a code span is marked') ;

($out, $status, $err) = run_tool(['--debug'], $code_pipe) ;
is($status, 1, '--debug exits 1 for a code-span pipe') ;
like($err, qr/^a pipe inside a code span split the cell on line 3; write \\\| in the code span$/m, '--debug names the code-span pipe') ;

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
