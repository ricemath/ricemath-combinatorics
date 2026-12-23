use strict;
use warnings;
use Test2::V0;
use File::Find ();
use File::Spec ();
use FindBin ();

my $root = File::Spec->catdir( $FindBin::Bin, File::Spec->updir );

my %on_disk;
File::Find::find(
    {   no_chdir => 1,
        wanted   => sub {
            return if -d $File::Find::name;
            my $rel = File::Spec->abs2rel( $File::Find::name, $root );
            $rel =~ s{\\}{/}gxms;
            $on_disk{$rel} = 1;
        },
    },
    $root,
);

open my $fh, '<', File::Spec->catfile( $root, 'MANIFEST' ) or die "MANIFEST: $!";
my @listed = grep { length } map { s/\s+\z//xms; $_ } <$fh>;
close $fh or die "close: $!";
my %listed = map { $_ => 1 } @listed;

is( [ grep { !$listed{$_} } sort keys %on_disk ], [], 'every file of perl/ is in MANIFEST' );
is( [ grep { !-f File::Spec->catfile( $root, $_ ) } @listed ], [], 'every MANIFEST line exists' );

my $cargo = File::Spec->catfile( $root, File::Spec->updir, 'Cargo.toml' );
open my $cfh, '<', $cargo or die "Cargo.toml: $!";
my $version;
while ( my $line = <$cfh> ) {
    if ( $line =~ m{\A version \s* = \s* "([^"]+)"}xms ) { $version = $1; last }
}
close $cfh or die "close: $!";

ok( lives { require Math::RiceMath::Combinatorics }, 'the module loads' );
is( $Math::RiceMath::Combinatorics::VERSION, $version, '$VERSION equals Cargo.toml' );

done_testing;
