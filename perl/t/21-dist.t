package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use Cwd        ();
use File::Copy ();
use File::Find ();
use File::Path ();
use File::Spec ();
use File::Temp ();
use FindBin    ();

my $make = $ENV{MAKE} || 'make';
my $have = system("$make -v >/dev/null 2>&1") == 0;
skip_all('make is not installed') if !$have;

my $root = File::Spec->rel2abs( File::Spec->catdir( $FindBin::Bin, File::Spec->updir ) );
my $tmp  = File::Temp->newdir();
my $copy = File::Spec->catdir( $tmp->dirname, 'perl' );

File::Find::find(
    {   no_chdir => 1,
        wanted   => sub {
            my $rel = File::Spec->abs2rel( $File::Find::name, $root );
            my $to  = File::Spec->catfile( $copy, $rel );
            if ( -d $File::Find::name ) { File::Path::make_path($to) }
            else { File::Copy::copy( $File::Find::name, $to ) or croak "copy: $!" }
        },
    },
    $root,
);

my $start = Cwd::getcwd();
chdir $copy or croak "chdir: $!";
is( system( $^X, 'Makefile.PL' ) >> 8, 0, 'perl Makefile.PL works' ) or diag 'Makefile.PL failed';
is( system("$make distcheck >../distcheck.log 2>&1") >> 8, 0, 'make distcheck works' );
is( system("$make dist >../dist.log 2>&1") >> 8,           0, 'make dist works' );
my @tarballs = glob 'Math-RiceMath-Combinatorics-*.tar.gz';
is( scalar @tarballs, 1, 'make dist makes one tarball' );
chdir $start or croak "chdir: $!";

done_testing;

1;
