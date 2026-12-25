package main;

use strict;
use warnings;
use Test2::V0;
use File::Spec ();
use FindBin    ();
use lib File::Spec->catdir( $FindBin::Bin, 'lib' );
use Replay qw(results_path read_results replay_line function_names);

# With the variable unset, the message names it.
{
    local %ENV = %ENV;
    delete $ENV{RICEMATH_COMBINATORICS_RESULTS};
    like(
        dies { results_path() },
        qr/RICEMATH_COMBINATORICS_RESULTS/xms,
        'unset variable is named'
    );
}

my $path = results_path();
my ( $rows, $end ) = read_results($path);

ok( defined $end, 'the file has an END line' );
is( scalar @{$rows}, $end, 'R count equals END' );

my ( %seen, @diff );
for my $row ( @{$rows} ) {
    my ( $status, $result, $detail ) = replay_line($row);
    my ($name) = split /:/xms, $row->[3];
    $seen{$name}++;
    next if $status == $row->[6] && $result eq $row->[5] && $detail eq $row->[7];
    push @diff, "$row->[3]: want $row->[6] $row->[5] $row->[7]; got $status $result $detail";
}

is( [ sort keys %seen ], [ function_names() ], 'every function has a line' );

my $upto = @diff < 10 ? $#diff : 9;
note($_) for @diff[ 0 .. $upto ];
note( 'replayed ' . scalar @{$rows} . ' lines, ' . scalar @diff . ' differences' );
is( scalar @diff, 0, 'status, bits and detail equal the Rust core' );

done_testing;

1;
