package Math::RiceMath::Combinatorics::FFI;

use strict;
use warnings;
use Config;
use File::Basename ();
use File::Spec     ();
use FFI::Platypus 2.00;
use Math::RiceMath::Combinatorics::Error;

our $VERSION = '0.0.0';

## no critic (Modules::ProhibitMultiplePackages) -- record classes need their own packages
package Math::RiceMath::Combinatorics::FFI::U128;
use FFI::Platypus::Record;
record_layout_1( uint64 => 'lo', uint64 => 'hi' );

package Math::RiceMath::Combinatorics::FFI::Detail;
use FFI::Platypus::Record;
record_layout_1( sint32 => 'kind', 'string(32)' => 'name', 'string(96)' => 'reason' );

package Math::RiceMath::Combinatorics::FFI;

my $ffi;

sub _library_paths {
    my $dir   = File::Basename::dirname( File::Spec->rel2abs(__FILE__) );
    my $root  = File::Spec->catdir( $dir, ( File::Spec->updir ) x 5 );
    my $file  = 'libricemath_combinatorics_capi.' . $Config{dlext};
    my $built = File::Spec->catfile( $root, 'target', 'release', $file );
    return ( $ENV{RICEMATH_COMBINATORICS_LIB}, $built );
}

sub library {
    my ( $env, $built ) = _library_paths();
    return $env   if defined $env && length $env && -f $env;
    return $built if -f $built;
    my $named = ( defined $env && length $env ) ? $env : 'RICEMATH_COMBINATORICS_LIB (unset)';
    return Math::RiceMath::Combinatorics::Error::LibraryNotFound->throw(
        field  => 'library',
        reason => "not found: $named; not found: $built",
    );
}

sub platypus {
    return $ffi if $ffi;
    my $lib = library();
    $ffi = FFI::Platypus->new( api => 2, lib => $lib );
    return $ffi;
}

sub function {
    my ( $cname, $types ) = @_;
    return platypus()->function( $cname => $types => 'sint32' );
}

1;

__END__

=head1 NAME

Math::RiceMath::Combinatorics::FFI - internal loader of the C library

=head1 DESCRIPTION

Internal. It finds the C library, and defines the records of the result and detail structs.
The library is the file in C<RICEMATH_COMBINATORICS_LIB>, else
C<target/release/libricemath_combinatorics_capi> under the repository root.
When neither exists, it throws C<Math::RiceMath::Combinatorics::Error::LibraryNotFound>.

=cut
