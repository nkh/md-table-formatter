#!/usr/bin/perl

# md2man.pl - convert the Markdown man-page source to roff man macros.
#
# It understands the subset used by md-table-formatter.md: a % metadata block,
# # and ## headings, paragraphs, bullet lists, definition lists (a term line
# followed by a line starting with ": "), fenced code blocks, and the inline
# forms **bold**, *italic*, `code` and [text](url).
#
# Usage: perl md2man.pl < man/md-table-formatter.md > build/md-table-formatter.1

use strict ;
use warnings ;
use utf8 ;

binmode(STDOUT, ':utf8') ;

my %meta =
	(
	title   => 'md-table-formatter',
	section => '1',
	date    => '',
	source  => 'md-table-formatter',
	manual  => 'User Commands',
	) ;

my @lines = <STDIN> ;
chomp @lines ;

while (@lines && $lines[0] =~ /^%\s*(\w+)\s*:\s*(.*?)\s*$/)
	{
	$meta{$1} = $2 ;
	shift @lines ;
	}

print '.TH ', uc($meta{title}), ' ', $meta{section}, ' "', $meta{date},
	'" "', $meta{source}, '" "', $meta{manual}, "\"\n" ;

my @tokens ;
my $suppress_pp = 0 ; # the NAME section is a single line, without .PP

my $i = 0 ;
while ($i < @lines)
	{
	my $line = $lines[$i] ;

	if ($line =~ /^\s*$/) { $i++ ; next }

	if ($line =~ /^#\s+(.+?)\s*$/)
		{
		print '.SH ', uc($1), "\n" ;
		$suppress_pp = ($1 eq 'NAME') ;
		$i++ ;
		next ;
		}

	if ($line =~ /^##\s+(.+?)\s*$/)
		{
		print '.SS ', uc($1), "\n" ;
		$i++ ;
		next ;
		}

	if ($line =~ /^```/)
		{
		$i++ ;
		print ".nf\n" ;
		while ($i < @lines && $lines[$i] !~ /^```/)
			{
			print code_line($lines[$i]), "\n" ;
			$i++ ;
			}
		$i++ if $i < @lines ;
		print ".fi\n" ;
		next ;
		}

	if ($line =~ /^-\s+(.*)$/)
		{
		while ($i < @lines && $lines[$i] =~ /^-\s+(.*)$/)
			{
			my $item = $1 ;
			$i++ ;
			while ($i < @lines && $lines[$i] =~ /^\s{2,}(\S.*)$/)
				{
				$item .= ' ' . $1 ;
				$i++ ;
				}
			print ".IP \\(bu 2\n" ;
			print inline_text($item), "\n" ;
			}
		next ;
		}

	if ($i + 1 < @lines && $lines[ $i + 1 ] =~ /^:\s+(.*)$/)
		{
		print ".TP\n" ;
		print inline_text($line), "\n" ;

		my @body = ($1) ;
		$i += 2 ;
		while ($i < @lines && $lines[$i] !~ /^\s*$/)
			{
			push @body, $lines[$i] ;
			$i++ ;
			}
		print inline_text(join(' ', @body)), "\n" ;
		next ;
		}

	my @para = ($line) ;
	$i++ ;
	while ($i < @lines && $lines[$i] !~ /^\s*$/
		&& $lines[$i] !~ /^(?:#|-|```)/)
		{
		push @para, $lines[$i] ;
		$i++ ;
		}

	my $text = join(' ', @para) ;
	$text =~ s/^([.'])/\\&$1/ ;
	print ".PP\n" unless $suppress_pp ;
	$suppress_pp = 0 ;
	print inline_text($text), "\n" ;
	}

# ----------------------------------------------------------------------------

sub escape_text
{
my ($text) = @_ ;

$text =~ s/\\/\\e/g ;
$text =~ s/-/\\-/g ;

return $text ;
}

sub code_line
{
my ($line) = @_ ;

$line =~ s/\\/\\e/g ;
$line =~ s/^([.'])/\\&$1/ ;

return $line ;
}

sub inline_text
{
my ($text) = @_ ;

@tokens = () ;
$text = escape_text($text) ;

$text =~ s{`([^`]*)`}{
	push @tokens, "\\fB$1\\fP" ;
	"\x01" . $#tokens . "\x02" ;
}ge ;

$text =~ s/\*\*([^*]+)\*\*/\\fB$1\\fP/g ;
$text =~ s/\*([^*]+)\*/\\fI$1\\fP/g ;
$text =~ s/\[([^\]]+)\]\(([^)]+)\)/$1 ($2)/g ;
$text =~ s/\x01(\d+)\x02/$tokens[$1]/g ;

return $text ;
}
