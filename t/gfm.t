#!/usr/bin/perl

# Round-trip check: every formatted table must parse to the same GFM cells
# as its input.
#
# The table reader below is written from the GFM spec and shares no code
# with the formatter, so this checks the output instead of restating it.
# Pure Perl: no node and no `marked` package required.

use strict ;
use warnings ;

use Test::More ;
use FindBin ;
use File::Spec ;

my $dir = File::Spec->catdir($FindBin::Bin, 'golden') ;

sub slurp
{
my ($path) = @_ ;
open(my $fh, '<', $path) or die "cannot read $path: $!" ;
local $/ ;
my $text = <$fh> ;
close $fh ;
return $text ;
}

# ----------------------------------------------------------------------------
# A pipe separates cells unless an odd run of backslashes escapes it. Phrased
# as a regex so that it does not reuse split_row()'s character loop.

sub has_unescaped_pipe
{
return $_[0] =~ /(?<!\\)(?:\\\\)*\|/ ;
}

sub split_cells
{
my ($row) = @_ ;

$row =~ s/^\s+// ;
$row =~ s/\s+$// ;
$row =~ s/^\|// ;                                # optional leading pipe
$row =~ s/(?<!\\)(?:\\\\)*\K\|$// ;              # optional trailing pipe

my @cells = map { my $cell = $_ ; $cell =~ s/^\s+|\s+$//g ; $cell }
            split /(?<!\\)(?:\\\\)*\K\|/, $row, -1 ;

return \@cells ;
}

sub is_delimiter
{
my ($row) = @_ ;
my @cells = @{ split_cells($row) } ;

return 0 unless @cells ;
return 0 if grep { !/^:?-+:?$/ } @cells ;
return 1 ;
}

# The first GFM table in the text, normalised the way GFM renders it: every
# body row has exactly as many cells as the header, extras are dropped and
# gaps are empty.

sub gfm_table
{
my ($text) = @_ ;
my @lines = split /\n/, $text ;

return undef unless @lines >= 2 ;

for my $i (0 .. $#lines - 1)
	{
	next unless has_unescaped_pipe($lines[$i]) ;
	next unless is_delimiter($lines[$i + 1]) ;

	my $head  = split_cells($lines[$i]) ;
	my $delim = split_cells($lines[$i + 1]) ;
	next unless @$head && @$head == @$delim ;

	my @rows ;
	for my $j ($i + 2 .. $#lines)
		{
		last if $lines[$j] =~ /^\s*$/ ;
		last unless has_unescaped_pipe($lines[$j]) ;

		my $cells = split_cells($lines[$j]) ;
		splice(@$cells, scalar @$head) ;
		push @$cells, map { '' } 1 .. (@$head - @$cells)
			if @$cells < @$head ;
		push @rows, $cells ;
		}

	return [ $head, @rows ] ;
	}

return undef ;
}

# ----------------------------------------------------------------------------

my $checked = 0 ;

for my $in_path (sort glob(File::Spec->catfile($dir, '*.in')))
	{
	(my $base = $in_path) =~ s/\.in$// ;
	(my $name = $base) =~ s{.*/}{} ;

	# Fixtures whose rendered cells intentionally change: ragged input that
	# the formatter repairs by widening the header, and --align-all padding,
	# which adds an empty column. The golden files cover both.
	next if -e "$base.nogfm" ;

	# TSV is not Markdown on the way in.
	next if -e "$base.args" && slurp("$base.args") =~ /--from-TSV/ ;

	# Dumped or over-wide tables are passed through or deliberately cut, and
	# exit 1.
	next if -e "$base.exit" && slurp("$base.exit") =~ /[1-9]/ ;

	my $before = gfm_table(slurp($in_path)) ;
	my $after  = gfm_table(slurp("$base.out")) ;

	ok($before, "$name: input is a GFM table") or next ;
	ok($after, "$name: output is still a GFM table") or next ;
	is_deeply($after, $before, "$name: GFM cells preserved") ;
	$checked++ ;
	}

ok($checked > 0, 'at least one table was checked') ;

done_testing() ;
