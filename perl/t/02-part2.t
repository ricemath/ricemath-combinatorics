package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec                    ();
use FindBin                       ();
use Math::RiceMath::Combinatorics qw(
    inverse compose inversions is_even cycle_type order
    combination_rank combination_unrank next_combination
    gray_encode gray_decode
);

# The expected values follow the rules of the Rust core (tests/arithmetic.rs,
# tests/combination.rs, tests/gray.rs) and docs/c-api.md.
is( inverse( [ 2, 0, 3, 1 ], [ 0, 0, 0, 0 ] ),        [ 1, 3, 0, 2 ], 'inverse 1' );
is( inverse( [ 1, 0, 2 ], [ 0, 0, 0 ] ),              [ 1, 0, 2 ],    'inverse 2' );
is( compose( [ 1, 0, 2 ], [ 2, 1, 0 ], [ 0, 0, 0 ] ), [ 2, 0, 1 ],    'compose 1' );
is( compose( [ 0, 1, 2 ], [ 1, 2, 0 ], [ 0, 0, 0 ] ), [ 1, 2, 0 ],    'compose 2' );
is( inversions( [ 2, 0, 3, 1 ] ),                     3,              'inversions 1' );
is( inversions( [ 0, 1, 2 ] ),                        0,              'inversions 2' );
is( is_even( [ 1, 2, 0 ] ),                           1,              'is_even even' );
is( is_even( [ 2, 0, 3, 1 ] ),                        0,              'is_even odd' );

my @cycles = ( 0, 0, 0, 0, 0 );
is( cycle_type( [ 1, 0, 3, 2, 4 ], \@cycles ), 3,           'cycle_type count' );
is( \@cycles,                                  [ 2, 2, 1 ], 'cycle_type lengths' );
my @cycle4 = ( 0, 0, 0, 0 );
is( cycle_type( [ 2, 0, 3, 1 ], \@cycle4 ), 1,                    'cycle_type one cycle' );
is( \@cycle4,                               [4],                  'cycle_type one length' );
is( order( [ 1, 2, 0, 4, 3 ] ),             { lo => 6, hi => 0 }, 'order 1' );
is( order( [ 2, 0, 3, 1 ] ),                { lo => 4, hi => 0 }, 'order 2' );

is( combination_rank( 4, [ 1, 3 ] ), { lo => 4, hi => 0 }, 'combination_rank 1' );
is( combination_rank( 4, [ 2, 3 ] ), { lo => 5, hi => 0 }, 'combination_rank 2' );
is( combination_unrank( 4, 4, [ 0, 0 ] ), [ 1, 3 ], 'combination_unrank 1' );
is( combination_unrank( 5, { lo => 9, hi => 0 }, [ 0, 0, 0 ] ),
    [ 2, 3, 4 ],
    'combination_unrank 2'
);
my @subset = ( 0, 3 );
is( next_combination( 4, \@subset ), 1,        'next_combination has next' );
is( \@subset,                        [ 1, 2 ], 'next_combination items' );
my @final = ( 2, 3 );
is( next_combination( 4, \@final ), 0,        'next_combination last' );
is( \@final,                        [ 0, 1 ], 'next_combination resets' );

is( gray_encode(5),   7,   'gray_encode 1' );
is( gray_encode(255), 128, 'gray_encode 2' );
is( gray_decode(7),   5,   'gray_decode 1' );
is( gray_decode(128), 255, 'gray_decode 2' );

# Error cases: one for arithmetic and one for combination. Gray has no error path.
my $err = dies { inverse( [ 2, 0, 3, 1 ], [ 0, 0 ] ) };
isa_ok( $err, ['Math::RiceMath::Combinatorics::Error::Length'], 'arithmetic error class' );
is( $err->status,    2,                      'arithmetic status' );
is( $err->kind,      2,                      'arithmetic kind' );
is( $err->kind_name, 'LENGTH',               'arithmetic kind_name' );
is( $err->field,     'out',                  'arithmetic field' );
is( $err->reason,    'length 2, expected 4', 'arithmetic reason' );
like( "$err", qr{length\ 2}xms, 'error stringifies to the message' );

my $cerr = dies { combination_rank( 4, [ 3, 1 ] ) };
isa_ok( $cerr, ['Math::RiceMath::Combinatorics::Error::InvalidInput'], 'combination error class' );
is( $cerr->kind, 1, 'combination kind' );
ok( length $cerr->field,  'combination field set' );
ok( length $cerr->reason, 'combination reason set' );

# Every exported name has POD.
my $pm = File::Spec->catfile( $FindBin::Bin, File::Spec->updir, 'lib', 'Math', 'RiceMath',
    'Combinatorics.pm' );
open my $fh, '<', $pm or croak "pm: $!";
my $text = do { local $/ = undef; <$fh> };
close $fh or croak "close: $!";
for my $name (@Math::RiceMath::Combinatorics::EXPORT_OK) {
    like( $text, qr{^=head2\ \Q$name\E$}xms, "POD for $name" );
}
ok( scalar @Math::RiceMath::Combinatorics::EXPORT_OK >= 11, 'at least eleven exports' );

done_testing;

1;
