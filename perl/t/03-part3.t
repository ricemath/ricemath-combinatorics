package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec                    ();
use FindBin                       ();
use Math::RiceMath::Combinatorics qw(
    least_rotation next_necklace necklace_count bracelet_count
    set_partition_rank set_partition_unrank next_set_partition next_integer_partition
    rank unrank next_permutation prufer_encode prufer_decode
);

# The expected values are those of the Rust core, from one run of each Rust
# function (the rows of tests/fixtures/values.tsv replayed by tests/*.rs).
sub edge_set {
    my ($flat) = @_;
    my @pairs;
    for ( my $i = 0; $i < @{$flat}; $i += 2 ) {
        my ( $x, $y ) = sort { $a <=> $b } @{$flat}[ $i, $i + 1 ];
        push @pairs, "$x-$y";
    }
    return [ sort @pairs ];
}

# necklace
is( least_rotation( [ 2, 1, 0, 1 ] ), 2, 'least_rotation 1' );
is( least_rotation( [ 1, 0, 1, 0 ] ), 1, 'least_rotation 2' );
my $neck = [ 0, 0, 1 ];
is( next_necklace( 2, $neck ), 1,           'next_necklace has next' );
is( $neck,                     [ 0, 1, 1 ], 'next_necklace items' );
my $final = [ 1, 1, 1 ];
is( next_necklace( 2, $final ), 0,                      'next_necklace last' );
is( necklace_count( 4, 2 ),     { lo => 6, hi => 0 },   'necklace_count 4 2' );
is( necklace_count( 6, 3 ),     { lo => 130, hi => 0 }, 'necklace_count 6 3' );
is( bracelet_count( 4, 2 ),     { lo => 6, hi => 0 },   'bracelet_count 4 2' );
is( bracelet_count( 6, 3 ),     { lo => 92, hi => 0 },  'bracelet_count 6 3' );

# partition
is( set_partition_rank( [ 0, 1, 0 ] ),      { lo => 2, hi => 0 }, 'set_partition_rank 1' );
is( set_partition_rank( [ 0, 1, 2 ] ),      { lo => 4, hi => 0 }, 'set_partition_rank 2' );
is( set_partition_unrank( 2, [ 0, 0, 0 ] ), [ 0, 1, 0 ],          'set_partition_unrank 1' );
is( set_partition_unrank( 4, [ 0, 0, 0 ] ), [ 0, 1, 2 ],          'set_partition_unrank 2' );
my $growth = [ 0, 0, 1 ];
is( next_set_partition($growth), 1,           'next_set_partition has next' );
is( $growth,                     [ 0, 1, 0 ], 'next_set_partition items' );
my $parts = [ 3, 1 ];
is( next_integer_partition( $parts, 2 ), 2,        'next_integer_partition length' );
is( $parts,                              [ 2, 2 ], 'next_integer_partition parts' );
my $ones = [ 1, 1, 1 ];
is( next_integer_partition( $ones, 3 ), undef, 'next_integer_partition last' );

# permutation
is( rank( [ 2, 0, 1 ] ),      { lo => 4, hi => 0 }, 'rank 1' );
is( rank( [ 1, 2, 0 ] ),      { lo => 3, hi => 0 }, 'rank 2' );
is( unrank( 4, [ 0, 0, 0 ] ), [ 2, 0, 1 ],          'unrank 1' );
is( unrank( 3, [ 0, 0, 0 ] ), [ 1, 2, 0 ],          'unrank 2' );
my $perm = [ 0, 2, 1 ];
is( next_permutation($perm), 1,           'next_permutation has next' );
is( $perm,                   [ 1, 0, 2 ], 'next_permutation items' );
my $lastp = [ 2, 1, 0 ];
is( next_permutation($lastp), 0, 'next_permutation last' );

# tree
is( prufer_encode( 4, [ 0, 1, 0, 2, 0, 3 ], [ 0, 0, 0, 0 ], [ 0, 0 ] ),
    [ 0, 0 ],
    'prufer_encode 1'
);
is( prufer_encode( 4, [ 0, 1, 0, 2, 1, 3 ], [ 0, 0, 0, 0 ], [ 0, 0 ] ),
    [ 0, 1 ],
    'prufer_encode 2'
);
is( edge_set( prufer_decode( [ 0, 0 ], [ 0, 0, 0, 0 ], [ (0) x 6 ] ) ),
    edge_set( [ 0, 1, 0, 2, 0, 3 ] ),
    'prufer_decode 1'
);
is( edge_set( prufer_decode( [ 0, 1 ], [ 0, 0, 0, 0 ], [ (0) x 6 ] ) ),
    edge_set( [ 0, 1, 0, 2, 1, 3 ] ),
    'prufer_decode 2'
);

# One error case per module.
my %cases = (
    necklace    => sub { necklace_count( 3, 0 ) },
    partition   => sub { set_partition_rank( [ 1, 0 ] ) },
    permutation => sub { rank( [ 0, 0 ] ) },
    tree        => sub { prufer_decode( [9], [ 0, 0, 0 ], [ 0, 0, 0, 0 ] ) },
);
for my $module ( sort keys %cases ) {
    my $err = dies { $cases{$module}->() };
    isa_ok( $err, ['Math::RiceMath::Combinatorics::Error'], "$module error class" );
    ok( $err->status != 0,   "$module status" );
    ok( length $err->field,  "$module field set" );
    ok( length $err->reason, "$module reason set" );
}

# Every exported name has POD.
my $pm = File::Spec->catfile( $FindBin::Bin, File::Spec->updir, 'lib', 'Math', 'RiceMath',
    'Combinatorics.pm' );
open my $fh, '<', $pm or croak "pm: $!";
my $text = do { local $/ = undef; <$fh> };
close $fh or croak "close: $!";
for my $name (@Math::RiceMath::Combinatorics::EXPORT_OK) {
    like( $text, qr{^=head2\ \Q$name\E$}xms, "POD for $name" );
}
is( scalar @Math::RiceMath::Combinatorics::EXPORT_OK, 24, 'twenty-four exports' );

done_testing;

1;
