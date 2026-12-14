#!/usr/bin/env perl

use strict ;
use warnings ;

use Test::More ;
use FindBin ;
use File::Spec ;
use File::Temp qw/tempfile/ ;

my $bin = File::Spec->catfile($FindBin::Bin, '..', 'md-table-formatter') ;
my $dir = File::Spec->catdir($FindBin::Bin, 'golden', 'extract') ;

my @inputs = sort glob(File::Spec->catfile($dir, '*.in')) ;

ok(@inputs > 0, 'extraction fixtures found') or done_testing() and exit ;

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

	my $arg_line = slurp("$base.args") =~ s/\s+$//r ;
	my @args = split ' ', $arg_line ;

	my $input = slurp($in_path) ;

	my ($output, $status, $stderr) = run_tool(\@args, $input) ;

	is($output, slurp("$base.out"), "$name: output") ;
	is($status, 0, "$name: exit code") ;
	is($stderr, '', "$name: no stderr") ;
	$tests += 3 ;

	# The section text and the marker refs round-trip: put the text back and
	# get the table formatted without any width cap.
	my ($restored, $restored_status, $restored_stderr) = run_tool(['--reintegrate'], $output) ;
	my ($natural) = run_tool([], $input) ;

	is($restored, $natural, "$name: reintegrated") ;
	is($restored_status, 0, "$name: reintegrated exit code") ;
	is($restored_stderr, '', "$name: reintegrated no stderr") ;
	$tests += 3 ;
	}

done_testing($tests + 1) ;
