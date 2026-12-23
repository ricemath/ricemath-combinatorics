package Replay;

use strict;
use warnings;
use Carp qw(croak);
use Exporter 'import';
use Math::BigInt;
use Math::RiceMath::Combinatorics ();

our @EXPORT_OK = qw(results_path read_results replay_line function_names f64_hex f32_hex);

my $C = 'Math::RiceMath::Combinatorics';

# Bit helpers with the pack formats of the results file (Q<, d<, L<, f<). The functions of
# the fixture file have integer arguments and results, so the lines use only the integer
# helper; the float helpers keep the format of the file complete.
sub f64_hex {
    my ($x) = @_;
    return sprintf '%016x', unpack 'Q<', pack 'd<', $x;
}

sub f32_hex {
    my ($x) = @_;
    return sprintf '%08x', unpack 'L<', pack 'f<', $x;
}

sub int_field {
    my ($x) = @_;
    return 'i' . Math::BigInt->new($x)->bstr;
}

sub u128_field {
    my ($v) = @_;
    my $big = Math::BigInt->new( $v->{hi} )->blsft(64)->badd( $v->{lo} );
    return 'i' . $big->bstr;
}

sub slice_field {
    my ($list) = @_;
    return join ',', 'n' . scalar @{$list}, map { int_field($_) } @{$list};
}

sub lists_field {
    my ($lists) = @_;
    return join ',', 'n' . scalar @{$lists}, map { slice_field($_) } @{$lists};
}

sub _int {
    my ($t) = @_;
    $t =~ m{\Ai(\d+)\z}xms or croak "bad integer field: $t";
    return $1 + 0;
}

# The arguments of a line: a list of integers and array refs (slices).
sub parse_args {
    my ($text) = @_;
    my @tok    = $text eq q{-} ? () : split /,/xms, $text;
    my @out;
    while (@tok) {
        my $t = shift @tok;
        if ( $t =~ m{\An(\d+)\z}xms ) {
            my $n = $1;
            push @out, [ map { _int( shift @tok ) } 1 .. $n ];
        }
        else {
            push @out, _int($t);
        }
    }
    return \@out;
}

sub _copy_run {
    my ( $len, $call ) = @_;
    my @out   = (0) x $len;
    my $count = $call->( \@out );
    return slice_field( [ @out[ 0 .. $count - 1 ] ] );
}

sub _necklaces {
    my ( $n, $k ) = @_;
    my @items = (0) x $n;
    my @all   = ( [@items] );
    while ( $C->can('next_necklace')->( $k, \@items ) ) { push @all, [@items] }
    return lists_field( \@all );
}

sub _permutations {
    my ($start) = @_;
    my @items   = @{$start};
    my @all     = ( [@items] );
    while ( $C->can('next_permutation')->( \@items ) ) { push @all, [@items] }
    return lists_field( \@all );
}

sub _partitions {
    my ($n) = @_;
    my @parts = (0) x $n;
    $parts[0] = $n if $n;
    my $len = $n ? 1 : 0;
    my @all;
    while (1) {
        push @all, [ @parts[ 0 .. $len - 1 ] ];
        my $next = $C->can('next_integer_partition')->( \@parts, $len );
        last if !defined $next;
        $len = $next;
    }
    return lists_field( \@all );
}

sub _prufer {
    my ( $n, $edges ) = @_;
    my $out = [ (0) x ( $n > 2 ? $n - 2 : 0 ) ];
    $C->can('prufer_encode')->( $n, $edges, [ (0) x $n ], $out );
    return slice_field($out);
}

sub _compose {
    my ( $p, $q ) = @_;
    return _copy_run( scalar @{$p},
        sub { $C->can('compose')->( $p, $q, $_[0] ); return scalar @{$p} } );
}

sub _inverse {
    my ($p) = @_;
    return _copy_run( scalar @{$p},
        sub { $C->can('inverse')->( $p, $_[0] ); return scalar @{$p} } );
}

sub _cycle_type {
    my ($p) = @_;
    return _copy_run( scalar @{$p}, sub { $C->can('cycle_type')->( $p, $_[0] ) } );
}

# The table: fixture function name to a code ref over the parsed arguments. Each code ref
# calls the public sub of the dist and returns the result field.
my %TABLE = (
    bracelet_count     => sub { u128_field( $C->can('bracelet_count')->( @{ $_[0] } ) ) },
    necklace_count     => sub { u128_field( $C->can('necklace_count')->( @{ $_[0] } ) ) },
    necklaces          => sub { _necklaces( @{ $_[0] } ) },
    combination_rank   => sub { u128_field( $C->can('combination_rank')->( @{ $_[0] } ) ) },
    prufer_encode      => sub { _prufer( @{ $_[0] } ) },
    compose            => sub { _compose( @{ $_[0] } ) },
    inverse            => sub { _inverse( @{ $_[0] } ) },
    cycle_type         => sub { _cycle_type( @{ $_[0] } ) },
    gray_encode        => sub { int_field( $C->can('gray_encode')->( @{ $_[0] } ) ) },
    integer_partitions => sub { _partitions( @{ $_[0] } ) },
    inversions         => sub { int_field( $C->can('inversions')->( @{ $_[0] } ) ) },
    least_rotation     => sub { int_field( $C->can('least_rotation')->( @{ $_[0] } ) ) },
    next_permutation   => sub { _permutations( @{ $_[0] } ) },
    order              => sub { u128_field( $C->can('order')->( @{ $_[0] } ) ) },
    permutation_rank   => sub { u128_field( $C->can('rank')->( @{ $_[0] } ) ) },
    set_partition_rank => sub { u128_field( $C->can('set_partition_rank')->( @{ $_[0] } ) ) },
);

sub function_names {
    my @names = sort keys %TABLE;
    return @names;
}

sub results_path {
    my $path = $ENV{RICEMATH_COMBINATORICS_RESULTS};
    croak 'RICEMATH_COMBINATORICS_RESULTS is not set: it must name the fixture results file'
        if !defined $path || $path eq q{};
    croak "RICEMATH_COMBINATORICS_RESULTS names a missing file: $path" if !-f $path;
    return $path;
}

# Returns the R lines (array refs of fields) and the number after END (undef when absent).
sub read_results {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    my ( @rows, $end );
    while ( my $text = <$fh> ) {
        $text =~ s/[\r\n]+\z//xms;
        my @f = split /[\t ]/xms, $text, -1;
        if    ( $f[0] eq 'R' )   { push @rows, \@f }
        elsif ( $f[0] eq 'END' ) { $end = $f[1] }
    }
    close $fh or croak "$path: $!";
    return ( \@rows, $end );
}

# Replays one R line; returns the status, the results and the detail field of the dist.
sub replay_line {
    my ($row) = @_;
    my ( $label, $args ) = @{$row}[ 3, 4 ];
    my ($name) = split /:/xms, $label;
    my $code   = $TABLE{$name} or croak "no public sub for $name";
    my $result = eval { $code->( parse_args($args) ) };
    return ( 0, $result, q{-} ) if defined $result;
    my $err = $@;
    return ( 5, q{-}, q{-} ) if !ref $err || !$err->can('status');
    my $field = $err->status == 3 ? 'function' : 'name';
    return ( $err->status, q{-}, ( defined $err->field && length $err->field ) ? $field : q{-} );
}

1;

__END__

=head1 NAME

Replay - helpers of the fixture replay test 10-replay.t

=head1 DESCRIPTION

Reads the fixture results file of the Rust core and runs each R line through the public subs of Math::RiceMath::Combinatorics.

=cut
