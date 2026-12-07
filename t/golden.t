#!/usr/bin/env perl

use strict ;
use warnings ;

use Test::More ;
use FindBin ;
use File::Spec ;
use File::Temp qw/tempfile/ ;

my $bin = File::Spec->catfile($FindBin::Bin, '..', 'md-table-formatter') ;
my $dir = File::Spec->catdir($FindBin::Bin, 'golden') ;

my @inputs = sort glob(File::Spec->catfile($dir, '*.in')) ;

ok(@inputs > 0, 'golden inputs found') or done_testing() and exit ;

sub slurp
{
my ($path) = @_ ;
open(my $fh, '<', $path) or die "cannot read $path: $!" ;
local $/ ;
my $text = <$fh> ;
close $fh ;
return $text ;
}

sub run_tool
{
my ($args, $input) = @_ ;

my ($in_fh, $in_path) = tempfile() ;
print $in_fh $input ;
close $in_fh ;

my ($err_fh, $err_path) = tempfile() ;
close $err_fh ;

my $cmd = join(' ', map { "'$_'" } ($^X, $bin, @$args, $in_path)) . " 2>'$err_path'" ;
my $output = `$cmd` ;
my $status = $? >> 8 ;
my $stderr = slurp($err_path) ;
unlink $in_path ;
unlink $err_path ;

return ($output, $status, $stderr) ;
}

my $tests = 0 ;

for my $in_path (@inputs)
	{
	(my $base = $in_path) =~ s/\.in$// ;
	(my $name = $base) =~ s{.*/}{} ;

	my @args ;
	if (-e "$base.args")
		{
		(my $arg_line = slurp("$base.args")) =~ s/\s+$// ;
		@args = split ' ', $arg_line if length $arg_line ;
		}

	my $expected_exit = 0 ;
	if (-e "$base.exit")
		{
		($expected_exit) = (slurp("$base.exit") =~ /(\d+)/) ;
		}

	my ($output, $status, $stderr) = run_tool(\@args, slurp($in_path)) ;

	is($output, slurp("$base.out"), "$name: output") ;
	is($status, $expected_exit, "$name: exit code") ;
	is($stderr, '', "$name: no stderr") ;
	$tests += 3 ;

	# Formatting is a fixed point: run it again and get the same bytes.
	my $conversion = grep { $_ eq '--from-TSV' } @args ;
	if ($expected_exit == 0 && !$conversion && $output !~ /^@/m)
		{
		my ($again, $again_status) = run_tool(\@args, $output) ;
		is($again, $output, "$name: idempotent") ;
		is($again_status, 0, "$name: idempotent exit code") ;
		$tests += 2 ;
		}
	}

done_testing($tests + 1) ;
