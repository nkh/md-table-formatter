#!/usr/bin/env perl

# The cut rules of shorten_cell(), without the command line.

use strict ;
use warnings ;
use utf8 ;

use Test::More ;
use FindBin ;
use File::Spec ;
use Digest::SHA qw/sha1_hex/ ;

my $bin = File::Spec->catfile($FindBin::Bin, '..', 'md-table-formatter') ;

sub slurp
{
my ($path) = @_ ;
open(my $fh, '<', $path) or die "cannot read $path: $!" ;
local $/ ;
my $text = <$fh> ;
close $fh ;
return $text ;
}

my $source = slurp($bin) ;
$source =~ s/^main\(\@ARGV\)\s*;.*$//m ;
my $loaded = eval "package Shorten ; no warnings ; $source ; 1" ;
die $@ unless $loaded ;

sub cut { Shorten::shorten_cell(@_) }

# ----------------------------------------------------------------------------

{
my ($short, $ref) = cut('alpha beta gamma delta', 21) ;

is($short, "alpha beta [$ref]", 'the last space inside the budget cuts') ;
like($ref, qr/^[0-9a-f]{7}$/, 'the ref is 7 lowercase hex chars') ;
is($ref, substr(sha1_hex('alpha beta gamma delta'), 0, 7), 'the ref is the sha1 of the cell text') ;
ok(Shorten::display_width($short) <= 21, 'the short cell fits the column') ;
}

{
my ($short, $ref) = cut('A long sentence. More text here', 30) ;

is($short, "A long sentence. [$ref]", 'a punctuation mark followed by a space wins') ;
}

{
my ($short, $ref) = cut('abcdefghijklmnopqrstuvwxyz', 15) ;

is($short, "abcde [$ref]", 'with no break point the cut is hard at the budget') ;
}

{
my ($short, $ref) = cut('see `one two` and more', 20) ;

is($short, "see [$ref]", 'the cut never splits a code span') ;
}

{
my ($short, $ref) = cut('see [text](http://a.b/c) end', 20) ;

is($short, "see [$ref]", 'the cut never lands inside a link target') ;
}

{
my ($short, $ref) = cut('ab\|cd', 13) ;

is($short, "ab [$ref]", 'the cut never lands between a backslash and a pipe') ;
}

{
my ($short, $ref) = cut('ab\cd', 13) ;

is($short, "ab [$ref]", 'a dangling backslash is removed') ;
}

{
my ($short, $ref) = cut('日本語のテキスト', 20) ;

is($short, "日本語のテ [$ref]", 'wide characters are counted as two columns') ;
is(Shorten::display_width($short), 20, 'the CJK short cell fits exactly') ;
}

{
my ($short, $ref) = cut('abc    def', 20) ;

is($short, "abc [$ref]", 'trailing spaces are removed') ;
}

{
my ($short, $ref) = cut('a long description of the thing', 10) ;

is($short, " [$ref]", 'a zero budget leaves the marker alone') ;
is(Shorten::display_width($short), 10, 'the marker is 10 columns') ;
}

is(cut('a long description', 9), undef, 'a column under 10 cannot be shortened') ;
is(cut('a long description', 3), undef, 'a very narrow column cannot be shortened') ;

{
my ($short, $ref) = cut('alpha beta gamma', 20) ;
my ($other)      = cut('alpha beta delta', 20) ;

isnt($ref, $other, 'different texts get different refs') ;
}

done_testing() ;
