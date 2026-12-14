#!/usr/bin/env perl

# --reintegrate: put the text back, drop the used sections.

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

my ($extracted) = run_tool(\@cap, $table) ;
my ($plain)     = run_tool([], $table) ;

my ($ref) = $extracted =~ /^### .*\[([0-9a-f]{7})\]\s*$/m ;
ok($ref, 'the extracted document has a section') ;

# ----------------------------------------------------------------------------
# round trip

my ($out, $status, $err) = run_tool(['--reintegrate'], $extracted) ;

is($status, 0, 'a restored table exits 0') ;
is($err, '', 'a restored table prints nothing on stderr') ;
unlike($out, qr/^### /m, 'the used section is removed') ;
unlike($out, qr/\[[0-9a-f]{7}\]/, 'no marker is left in the table') ;
is($out, $plain, 'the round trip gives the table back byte for byte') ;

# ----------------------------------------------------------------------------
# an edited paragraph

my $edited = $extracted ;
$edited =~ s/\Q$long\E/a short note/ ;

($out, $status) = run_tool(['--reintegrate'], $edited) ;

is($status, 0, 'an edited section restores cleanly') ;
like($out, qr/a short note/, 'the edited text goes into the cell') ;
unlike($out, qr/\[[0-9a-f]{7}\]/, 'the marker is gone') ;

# ----------------------------------------------------------------------------
# a marker with no section

my $orphan = $extracted ;
$orphan =~ s/\n### a long \[\Q$ref\E\]\n\n\Q$long\E\n// ;

($out, $status, $err) = run_tool(['--reintegrate'], $orphan) ;

is($status, 0, 'a missing section does not change the exit code') ;
like($err, qr/no section for \[\Q$ref\E\]/, 'a missing section is reported') ;
like($out, qr/\[\Q$ref\E\]/, 'the marker stays when its section is gone') ;

# ----------------------------------------------------------------------------
# fatal section problems

my $duplicate = $extracted . "### a long [$ref]\n\nsecond text\n" ;

($out, $status, $err) = run_tool(['--reintegrate'], $duplicate) ;

is($status, 1, 'two sections with one ref exit 1') ;
is($out, '', 'two sections with one ref print nothing on stdout') ;
like($err, qr/two sections/, 'two sections with one ref explain the error') ;

my $wrapped = $edited ;
$wrapped =~ s/a short note/a short note that is\nwrapped over two lines/ ;

($out, $status) = run_tool(['--reintegrate'], $wrapped) ;

is($status, 0, 'a wrapped paragraph restores cleanly') ;
like($out, qr/a short note that is wrapped over two lines/, 'a wrapped paragraph is joined with spaces') ;

my $second = $edited ;
$second =~ s/a short note/a short note\n\nsecond paragraph/ ;

($out, $status) = run_tool(['--reintegrate'], $second) ;

is($status, 0, 'a second paragraph after a blank line is not part of the body') ;
like($out, qr/a short note/, 'the first paragraph goes into the cell') ;
like($out, qr/^second paragraph$/m, 'the second paragraph stays in the document') ;

my $empty = $extracted ;
$empty =~ s/\n### a long \[\Q$ref\E\]\n\n\Q$long\E\n/\n### a long [$ref]\n/ ;

($out, $status, $err) = run_tool(['--reintegrate'], $empty) ;

is($status, 1, 'a section with no text exits 1') ;
like($err, qr/has no text/, 'a section with no text explains the error') ;

# ----------------------------------------------------------------------------
# a restored row that no longer fits

($out, $status) = run_tool(['--reintegrate', '--max-row-width', '30'], $extracted) ;

is($status, 1, 'a restored row over --max-row-width exits 1') ;
like($out, qr/^@/m, 'a restored row over --max-row-width is marked') ;
like($out, qr/\Q$long\E/, 'the text is restored even when the row is marked') ;

# ----------------------------------------------------------------------------
# one section used by two cells

my $shared = "| Name | Note |\n|---|---|\n| a | $long |\n| b | $long |\n" ;
my ($shared_extracted) = run_tool(\@cap, $shared) ;

($out, $status) = run_tool(['--reintegrate'], $shared_extracted) ;

is($status, 0, 'a shared section restores both cells') ;
is(occurrences($out, $long), 2, 'both cells get the text back') ;
is(occurrences($out, "\n### "), 0, 'the shared section is deleted once') ;

# ----------------------------------------------------------------------------
# the rest of the document is kept

my $document = "# Notes\n\ntext before\n\n" . $extracted . "\ntext after\n" ;

($out, $status) = run_tool(['--reintegrate'], $document) ;

is($status, 0, 'a document with text restores cleanly') ;
like($out, qr/^# Notes$/m, 'a heading before the table is kept') ;
like($out, qr/^text after$/m, 'text after the section is kept') ;
unlike($out, qr/^### /m, 'the section is gone from the document') ;

# ----------------------------------------------------------------------------
# a cell that holds only the marker

my $tight = "| Name | Note |\n|---|---|\n| a | supercalifragilisticexpialidocious |\n" ;
my ($tight_extracted) = run_tool(['--extract-overflow', '--column-width', '2=10'], $tight) ;
my ($tight_plain)     = run_tool([], $tight) ;

($out, $status) = run_tool(['--reintegrate'], $tight_extracted) ;

is($status, 0, 'a marker-only cell restores cleanly') ;
is($out, $tight_plain, 'the marker-only cell gets its text back') ;

done_testing() ;
