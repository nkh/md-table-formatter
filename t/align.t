#!/usr/bin/perl

# Cross-table alignment: --align-all pads short tables out to the widest
# table's column count, --align-widths only shares the widths and leaves every
# table at its own column count.

use strict ;
use warnings ;

use Test::More ;
use FindBin ;
use File::Spec ;
use File::Temp qw/tempfile/ ;

my $bin = File::Spec->catfile($FindBin::Bin, '..', 'md-table-formatter') ;

my $doc = <<'DOC' ;
| Name | Note |
|---|---|
| a | b |

| Item | Description | Extra |
|---|---|---|
| xy | longer text here | z |
DOC

sub run
{
my (@args) = @_ ;

my ($fh, $path) = tempfile() ;
print $fh $doc ;
close $fh ;

my $cmd = join(' ', map { "'$_'" } ($^X, $bin, @args, $path)) ;
my $out    = `$cmd` ;
my $status = $? >> 8 ;
unlink $path ;

return ($out, $status) ;
}

# The raw text between the pipes, so that padding is measured too.
sub raw_cells
{
my ($line) = @_ ;

my @parts = split /\|/, $line, -1 ;
shift @parts ;
pop @parts if @parts && $parts[-1] =~ /^\s*$/ ;

return @parts ;
}

my ($widths, $widths_status) = run('-w') ;
my @widths = split /\n/, $widths ;

is($widths_status, 0, '-w exits 0') ;
is(scalar(raw_cells($widths[0])), 2, '-w keeps the two-column table at two columns') ;
is(scalar(raw_cells($widths[1])), 2, '-w keeps its delimiter row at two columns') ;
is(scalar(raw_cells($widths[4])), 3, '-w leaves the three-column table at three columns') ;

my @short = raw_cells($widths[0]) ;
my @wide  = raw_cells($widths[4]) ;

is(length($short[0]), length($wide[0]), '-w shares the first-column width') ;
is(length($short[1]), length($wide[1]), '-w shares the second-column width') ;

my ($padded, $padded_status) = run('-a') ;
my @padded = split /\n/, $padded ;

is($padded_status, 0, '-a exits 0') ;
is(scalar(raw_cells($padded[0])), 3, '-a pads the short table to three columns') ;
is(scalar(raw_cells($padded[1])), 3, '-a pads its delimiter row as well') ;

done_testing() ;
