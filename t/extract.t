#!/usr/bin/env perl

# --extract-overflow: the marker, the section, and the limits.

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

sub occurrences
{
my ($text, $needle) = @_ ;
my @all = $text =~ /\Q$needle\E/g ;
return scalar @all ;
}

my $long  = 'a long description of the thing' ;
my $table = "| Name | Note |\n|---|---|\n| a | $long |\n" ;
my @cap   = ('--extract-overflow', '--column-width', '2=20') ;

# ----------------------------------------------------------------------------
# a cell that does not fit its capped column

my ($out, $status, $err) = run_tool(\@cap, $table) ;

is($status, 0, 'a shortened table exits 0') ;
is($err, '', 'a shortened table prints nothing on stderr') ;

my ($ref) = $out =~ /^### .*\[([0-9a-f]{7})\]\s*$/m ;
ok($ref, 'a section ref is printed') ;

is(occurrences($out, $long), 1, 'the full text is written exactly once') ;
like($out, qr/^\| a +\| a long \[\Q$ref\E\] +\|\s*$/m, 'the body cell ends in the marker') ;
like($out, qr/^### a long \[\Q$ref\E\]\n\n\Q$long\E$/m, 'the section holds the full text on one line') ;
unlike($out, qr/^\|.*\Q$long\E/m, 'the table row no longer holds the full text') ;

# ----------------------------------------------------------------------------
# old behaviour

my ($plain, $plain_status) = run_tool([], $table) ;

is($plain_status, 0, 'without the option the table formats as before') ;
unlike($plain, qr/^### /m, 'without the option there is no section') ;
unlike($plain, qr/\[[0-9a-f]{7}\]/, 'without the option there is no marker') ;

# a cap alone marks the wide cell, but it does not extract it

my ($capped, $capped_status) = run_tool(['--column-width', '2=10'], $table) ;

is($capped_status, 1, 'a cap alone exits 1 when a cell overflows') ;
like($capped, qr/^@/m, 'a cap alone marks the row with @') ;
unlike($capped, qr/^### /m, 'a cap alone writes no section') ;
unlike($capped, qr/\[[0-9a-f]{7}\]/, 'a cap alone writes no marker') ;

# ----------------------------------------------------------------------------
# the header is never extracted

my $header = "| A very long header cell | B |\n|---|---|\n| a | b |\n" ;

($out, $status) = run_tool(['--extract-overflow', '--column-width', '1=10'], $header) ;

is($status, 1, 'a header wider than its cap exits 1') ;
like($out, qr/^@\| A very long header cell/m, 'the header row is marked with @') ;
unlike($out, qr/^### /m, 'the header is never extracted') ;

# ----------------------------------------------------------------------------
# a column narrower than the marker

($out, $status) = run_tool(['--extract-overflow', '--column-width', '2=8'], $table) ;

is($status, 1, 'a column under 10 columns exits 1') ;
like($out, qr/^@/m, 'the row that cannot hold the marker is marked') ;
unlike($out, qr/^### /m, 'no section is written for a narrow column') ;

# ----------------------------------------------------------------------------
# a table that --max-width passes through

($out, $status) = run_tool(['--extract-overflow', '--column-width', '2=20', '--max-width', '20'], $table) ;

is($status, 1, 'a table over --max-width exits 1') ;
is($out, $table, 'a table over --max-width is passed through unchanged') ;
unlike($out, qr/^### /m, 'a passed-through table gets no section') ;

# ----------------------------------------------------------------------------
# one section per ref

my $shared = "| Name | Note |\n|---|---|\n| a | $long |\n| b | $long |\n" ;

($out, $status) = run_tool(\@cap, $shared) ;

is(occurrences($out, "\n### "), 1, 'two cells with the same text share one section') ;
is(occurrences($out, '| a long [' . $ref . ']'), 2, 'both cells carry the marker') ;
is(occurrences($out, $long), 1, 'the shared text is stored once') ;

my $twice = "| Name | Note |\n|---|---|\n| a | $long |\n| b | another long description here |\n" ;

($out) = run_tool(\@cap, $twice) ;

is(occurrences($out, "\n### "), 2, 'two different texts get two sections') ;

# ----------------------------------------------------------------------------
# an escaped pipe survives in the section

my $escaped = "| Name | Note |\n|---|---|\n| a | a \\| b and a long tail |\n" ;

($out, $status) = run_tool(\@cap, $escaped) ;

is($status, 0, 'a cell with an escaped pipe is shortened') ;
like($out, qr/\Qa \| b and a long tail\E/, 'the stored text keeps the escape') ;

# ----------------------------------------------------------------------------
# the options are exclusive

($out, $status, $err) = run_tool(['--extract-overflow', '--reintegrate'], $table) ;

is($status, 2, 'both options together exit 2') ;
is($out, '', 'both options together print nothing on stdout') ;
like($err, qr/exclusive/, 'both options together explain the error') ;

# ----------------------------------------------------------------------------
# a second run adds no section

my ($first_extract) = run_tool(\@cap, $table) ;
my ($again, $again_status) = run_tool(\@cap, $first_extract) ;

is($again_status, 0, 'a second run exits 0') ;
is(occurrences($again, "\n### "), 1, 'a second run adds no section') ;
is(occurrences($again, '| a long [' . $ref . ']'), 1, 'a second run keeps the marker') ;

done_testing() ;
