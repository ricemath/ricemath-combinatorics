package main;

use strict;
use warnings;
use Math::RiceMath::Combinatorics qw(inverse gray_encode necklace_count rank next_permutation);

my $inv = inverse( [ 2, 0, 3, 1 ], [ 0, 0, 0, 0 ] );
print 'inverse: ',        join( q{ }, @{$inv} ), "\n";
print 'gray_encode(5): ', gray_encode(5),        "\n";
my $count = necklace_count( 4, 2 );
print 'necklace_count(4, 2): ', $count->{lo}, "\n";
my $position = rank( [ 1, 0, 2 ] );
print 'rank([1, 0, 2]): ', $position->{lo}, "\n";
my @items = ( 0, 1, 2 );
next_permutation( \@items );
print 'next_permutation: ', join( q{ }, @items ), "\n";

my $ok  = eval { inverse( [ 0, 0 ], [ 0, 0 ] ); 1 };
my $err = $@;
if ( !$ok && ref $err && $err->isa('Math::RiceMath::Combinatorics::Error') ) {
    print 'error: ', $err->kind_name, "\n";
}

1;
