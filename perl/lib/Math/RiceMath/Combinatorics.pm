package Math::RiceMath::Combinatorics;

use strict;
use warnings;
use Config;
use Exporter 'import';
use FFI::Platypus::Buffer ();
use Math::RiceMath::Combinatorics::Error;
use Math::RiceMath::Combinatorics::FFI;

our $VERSION   = '0.1.0';
our @EXPORT_OK = ();

my $U128   = 'Math::RiceMath::Combinatorics::FFI::U128';
my $DETAIL = 'Math::RiceMath::Combinatorics::FFI::Detail';
my $SIZE_T = $Config{sizesize} == 8 ? 'Q' : 'L';
my $SIZE_B = $Config{sizesize};

# Input kinds: the C types, and a preparer. A preparer returns the C
# arguments, an optional after-call code ref and the buffers to keep alive.
my %ARG_TYPES = (
    n       => ['size_t'],
    u64     => ['uint64'],
    rank    => ["record($U128)"],
    arr     => [ 'opaque', 'size_t' ],
    inout   => [ 'opaque', 'size_t' ],
    out     => [ 'opaque', 'size_t' ],
    arr64   => [ 'opaque', 'size_t' ],
    inout64 => [ 'opaque', 'size_t' ],
);

# Result kinds: the C type, and a function from the result cell to the Perl value.
my %RESULT_TYPES = (
    u128   => "record($U128)*",
    u64    => 'uint64*',
    bool   => 'sint32*',
    count  => 'size_t*',
    size   => 'size_t*',
    optlen => [ 'size_t*', 'sint32*' ],
);

# The table: name, C name, arguments (name:kind), result kind.
# 'none' returns the last array argument.
my @TABLE = (
    [ 'inverse',          'rm_combinatorics_inverse',          [qw(p:arr out:out)],       'none' ],
    [ 'compose',          'rm_combinatorics_compose',          [qw(p:arr q:arr out:out)], 'none' ],
    [ 'inversions',       'rm_combinatorics_inversions',       [qw(p:arr)],               'u64' ],
    [ 'is_even',          'rm_combinatorics_is_even',          [qw(p:arr)],               'bool' ],
    [ 'cycle_type',       'rm_combinatorics_cycle_type',       [qw(p:arr out:out)],       'count' ],
    [ 'order',            'rm_combinatorics_order',            [qw(p:arr)],               'u128' ],
    [ 'combination_rank', 'rm_combinatorics_combination_rank', [qw(n:n items:arr)],       'u128' ],
    [   'combination_unrank',        'rm_combinatorics_combination_unrank',
        [qw(n:n rank:rank out:out)], 'none'
    ],
    [ 'next_combination',   'rm_combinatorics_next_combination',   [qw(n:n items:inout)], 'bool' ],
    [ 'gray_encode',        'rm_combinatorics_gray_encode',        [qw(value:u64)],       'u64' ],
    [ 'gray_decode',        'rm_combinatorics_gray_decode',        [qw(code:u64)],        'u64' ],
    [ 'least_rotation',     'rm_combinatorics_least_rotation',     [qw(items:arr64)],     'size' ],
    [ 'next_necklace',      'rm_combinatorics_next_necklace',      [qw(k:n items:inout)], 'bool' ],
    [ 'necklace_count',     'rm_combinatorics_necklace_count',     [qw(n:n k:n)],         'u128' ],
    [ 'bracelet_count',     'rm_combinatorics_bracelet_count',     [qw(n:n k:n)],         'u128' ],
    [ 'set_partition_rank', 'rm_combinatorics_set_partition_rank', [qw(growth:arr)],      'u128' ],
    [   'set_partition_unrank',  'rm_combinatorics_set_partition_unrank',
        [qw(rank:rank out:out)], 'none'
    ],
    [ 'next_set_partition', 'rm_combinatorics_next_set_partition', [qw(growth:inout)], 'bool' ],
    [   'next_integer_partition', 'rm_combinatorics_next_integer_partition',
        [qw(parts:inout len:n)],  'optlen'
    ],
    [ 'rank',             'rm_combinatorics_permutation_rank',   [qw(permutation:arr)],   'u128' ],
    [ 'unrank',           'rm_combinatorics_permutation_unrank', [qw(rank:rank out:out)], 'none' ],
    [ 'next_permutation', 'rm_combinatorics_next_permutation',   [qw(items:inout64)],     'bool' ],
    [   'prufer_encode',                      'rm_combinatorics_prufer_encode',
        [qw(n:n edges:arr work:out out:out)], 'none'
    ],
    [ 'prufer_decode', 'rm_combinatorics_prufer_decode', [qw(code:arr work:out out:out)], 'none' ],
);

sub _prep_array {
    my ( $value, $kind ) = @_;
    my $count = scalar @{$value};
    my $wide  = $kind =~ m{64\z}xms;
    my $fmt   = $wide ? 'Q' : $SIZE_T;
    my $buf   = $kind eq 'out' ? "\0" x ( $count * $SIZE_B ) : pack "$fmt*", @{$value};
    my ($ptr) = FFI::Platypus::Buffer::scalar_to_buffer($buf);
    my $after;
    if ( $kind ne 'arr' && $kind ne 'arr64' ) {
        $after = sub { @{$value} = unpack "$fmt*", $buf; return };
    }
    return ( [ $ptr, $count ], $after, \$buf );
}

sub _prep_rank {
    my ($value) = @_;
    my %part    = ref $value eq 'HASH' ? %{$value} : ( lo => $value );
    my $rec     = $U128->new( lo => $part{lo} // 0, hi => $part{hi} // 0 );
    return ( [$rec], undef, $rec );
}

sub _prep_scalar {
    my ($value) = @_;
    return ( [$value], undef, undef );
}

sub _prepare {
    my ( $kind, $value ) = @_;
    return _prep_array( $value, $kind ) if $ARG_TYPES{$kind}->[0] eq 'opaque';
    return _prep_rank($value)           if $kind eq 'rank';
    return _prep_scalar($value);
}

sub _result_cell {
    my ($rkind) = @_;
    return $U128->new( lo => 0, hi => 0 ) if $rkind eq 'u128';
    my $zero = 0;
    return \$zero;
}

sub _result_cells {
    my ($rkind) = @_;
    return ( _result_cell($rkind), _result_cell($rkind) ) if $rkind eq 'optlen';
    return ( _result_cell($rkind) );
}

sub _result_value {
    my ( $rkind, $cell, $flag, $out ) = @_;
    if ( $rkind eq 'optlen' ) {
        return ${$flag} ? ${$cell} : undef;
    }
    return { lo => $cell->lo, hi => $cell->hi } if $rkind eq 'u128';
    return ${$cell} ? 1 : 0                     if $rkind eq 'bool';
    if ( $rkind eq 'count' ) {
        splice @{$out}, ${$cell};
        return ${$cell};
    }
    return ${$cell};
}

sub _throw_detail {
    my ( $status, $detail ) = @_;
    my $class = Math::RiceMath::Combinatorics::Error::class_for_kind($status);
    return $class->throw(
        status => $status,
        kind   => $detail->kind,
        field  => _trim( $detail->name ),
        reason => _trim( $detail->reason ),
    );
}

sub _trim {
    my ($text) = @_;
    $text =~ s{\0.*}{}xms;
    return $text;
}

sub _make_sub {
    my ( $cname, $argspec, $rkind ) = @_;
    my @kinds = map { ( split /:/xms )[1] } @{$argspec};
    my @types = ( ( map { @{ $ARG_TYPES{$_} } } @kinds ), "record($DETAIL)*" );
    splice @types, -1, 0,
        ( ref $RESULT_TYPES{$rkind} ? @{ $RESULT_TYPES{$rkind} } : $RESULT_TYPES{$rkind} )
        if $rkind ne 'none';
    my $function;
    return sub {
        $function //= Math::RiceMath::Combinatorics::FFI::function( $cname, \@types );
        my ( @cargs, @after, @keep, $last_array );
        for my $i ( 0 .. $#kinds ) {
            my ( $c, $after, $keep ) = _prepare( $kinds[$i], $_[$i] );
            push @cargs, @{$c};
            push @after, $after if $after;
            push @keep,  $keep;
            $last_array = $_[$i] if $ARG_TYPES{ $kinds[$i] }->[0] eq 'opaque';
        }
        my @cells = $rkind eq 'none' ? () : _result_cells($rkind);
        push @cargs, @cells;
        my $detail = $DETAIL->new( kind => 0, name => q{}, reason => q{} );
        my $status = $function->call( @cargs, $detail );
        _throw_detail( $status, $detail ) if $status != 0;
        $_->() for @after;
        return $last_array if $rkind eq 'none';
        return _result_value( $rkind, @cells[ 0, -1 ], $last_array );
    };
}

for my $row (@TABLE) {
    my ( $name, $cname, $argspec, $rkind ) = @{$row};
    no strict 'refs';    ## no critic (TestingAndDebugging::ProhibitNoStrict) -- install the subs of the table
    *{ __PACKAGE__ . "::$name" } = _make_sub( $cname, $argspec, $rkind );
    push @EXPORT_OK, $name;
}

1;

__END__

=head1 NAME

Math::RiceMath::Combinatorics - Perl binding of the RiceMath combinatorics C library

=head1 SYNOPSIS

    use Math::RiceMath::Combinatorics qw(inverse gray_encode);
    my $inv  = inverse( [ 2, 0, 3, 1 ], [ 0, 0, 0, 0 ] );    # [1, 3, 0, 2]
    my $gray = gray_encode(5);                               # 7

=head1 DESCRIPTION

This module binds the C library of this repository with L<FFI::Platypus>.
A permutation is an array ref of labels from 0. An C<out> argument is an array ref
that the function fills; its length is the output size. A 128-bit result is a
hash ref C<{ lo =E<gt> ..., hi =E<gt> ... }>. A rank input is such a hash ref or a plain number.

=head1 FUNCTIONS

=head2 inverse

C<inverse( $p, $out )> fills C<$out> with the inverse of permutation C<$p>, and returns C<$out>.

=head2 compose

C<compose( $p, $q, $out )> fills C<$out> with C<p[q[i]]>, and returns C<$out>.

=head2 inversions

C<inversions( $p )> returns the number of inversions.

=head2 is_even

C<is_even( $p )> returns 1 for an even permutation, else 0.

=head2 cycle_type

C<cycle_type( $p, $out )> fills C<$out> with the cycle lengths, largest first, and returns their count.

=head2 order

C<order( $p )> returns the order of the permutation as a 128-bit hash ref.

=head2 combination_rank

C<combination_rank( $n, $items )> returns the lexicographic rank of a subset of C<0..n-1> as a 128-bit hash ref.

=head2 combination_unrank

C<combination_unrank( $n, $rank, $out )> fills C<$out> (its length is the subset size) with the subset of that rank, and returns C<$out>.

=head2 next_combination

C<next_combination( $n, $items )> replaces C<$items> with the next subset, and returns 1, or 0 at the last subset (which resets to the first).

=head2 gray_encode

C<gray_encode( $value )> returns the binary Gray code.

=head2 gray_decode

C<gray_decode( $code )> returns the value of a binary Gray code.

=head2 least_rotation

C<least_rotation( $items )> returns the start index of the least rotation of the items.

=head2 next_necklace

C<next_necklace( $k, $items )> replaces C<$items> with the next necklace over C<k> symbols, and returns 1, or 0 at the last one.

=head2 necklace_count

C<necklace_count( $n, $k )> returns the number of necklaces as a 128-bit hash ref.

=head2 bracelet_count

C<bracelet_count( $n, $k )> returns the number of bracelets as a 128-bit hash ref.

=head2 set_partition_rank

C<set_partition_rank( $growth )> returns the rank of a restricted growth string as a 128-bit hash ref.

=head2 set_partition_unrank

C<set_partition_unrank( $rank, $out )> fills C<$out> with the growth string of that rank, and returns C<$out>.

=head2 next_set_partition

C<next_set_partition( $growth )> replaces C<$growth> with the next string, and returns 1, or 0 at the last one.

=head2 next_integer_partition

C<next_integer_partition( $parts, $len )> replaces the first C<$len> parts with the next partition, and returns the new number of parts, or undef at the last one.

=head2 rank

C<rank( $permutation )> returns the lexicographic rank of a permutation as a 128-bit hash ref.

=head2 unrank

C<unrank( $rank, $out )> fills C<$out> with the permutation of that rank, and returns C<$out>.

=head2 next_permutation

C<next_permutation( $items )> replaces C<$items> with the next permutation, and returns 1, or 0 at the last one.

=head2 prufer_encode

C<prufer_encode( $n, $edges, $work, $out )> fills C<$out> with the Pruefer code of a tree, and returns C<$out>. C<$edges> is a flat list of 2 (n - 1) labels. C<$work> has at least C<n> items.

=head2 prufer_decode

C<prufer_decode( $code, $work, $out )> fills C<$out> with the flat edge list of the tree of a Pruefer code, and returns C<$out>.

=head1 ERRORS

A non-zero C status throws an object of a subclass of
L<Math::RiceMath::Combinatorics::Error>: C<InvalidInput>, C<Length>, C<Overflow>,
C<NullPointer> or C<Internal>. It has the fields C<status>, C<kind>, C<kind_name>,
C<field> and C<reason> of the C detail. A missing C library throws C<LibraryNotFound>.

=head1 LICENSE

MIT OR Apache-2.0

=cut
