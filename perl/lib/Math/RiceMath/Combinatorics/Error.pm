package Math::RiceMath::Combinatorics::Error;

use strict;
use warnings;
use Carp qw(croak);

our $VERSION = '0.1.0';

use overload
    q{""}    => \&message,
    q{bool}  => sub { return 1 },
    fallback => 1;

my %KIND_NAME = (
    1 => 'INVALID_INPUT',
    2 => 'LENGTH',
    3 => 'OVERFLOW',
    4 => 'NULL_POINTER',
    5 => 'INTERNAL',
);

my %KIND_CLASS = (
    1 => 'Math::RiceMath::Combinatorics::Error::InvalidInput',
    2 => 'Math::RiceMath::Combinatorics::Error::Length',
    3 => 'Math::RiceMath::Combinatorics::Error::Overflow',
    4 => 'Math::RiceMath::Combinatorics::Error::NullPointer',
    5 => 'Math::RiceMath::Combinatorics::Error::Internal',
);

sub new {
    my ( $class, %arg ) = @_;
    my $self = bless {%arg}, $class;
    if ( defined $self->{kind} && !defined $self->{kind_name} ) {
        $self->{kind_name} = $KIND_NAME{ $self->{kind} };
    }
    return $self;
}

sub throw {
    my ( $class, %arg ) = @_;
    croak $class->new(%arg);
}

sub class_for_kind {
    my ($kind) = @_;
    return $KIND_CLASS{$kind} // __PACKAGE__;
}

sub status {
    my ($self) = @_;
    return $self->{status};
}

sub kind {
    my ($self) = @_;
    return $self->{kind};
}

sub kind_name {
    my ($self) = @_;
    return $self->{kind_name};
}

sub field {    ## no critic (Subroutines::ProhibitBuiltinHomonyms) -- public accessor name of the C detail
    my ($self) = @_;
    return $self->{field};
}

sub reason {
    my ($self) = @_;
    return $self->{reason};
}

sub position {
    my ($self) = @_;
    return $self->{position};
}

sub message {
    my ($self) = @_;
    return $self->{message} if defined $self->{message};
    my $name = $self->{kind_name} // 'ERROR';
    return "$name: " . ( $self->{field} // q{} ) . ': ' . ( $self->{reason} // q{} );
}

## no critic (Modules::ProhibitMultiplePackages) -- one subclass package per C kind
package Math::RiceMath::Combinatorics::Error::InvalidInput;
use parent -norequire, 'Math::RiceMath::Combinatorics::Error';

package Math::RiceMath::Combinatorics::Error::Length;
use parent -norequire, 'Math::RiceMath::Combinatorics::Error';

package Math::RiceMath::Combinatorics::Error::Overflow;
use parent -norequire, 'Math::RiceMath::Combinatorics::Error';

package Math::RiceMath::Combinatorics::Error::NullPointer;
use parent -norequire, 'Math::RiceMath::Combinatorics::Error';

package Math::RiceMath::Combinatorics::Error::Internal;
use parent -norequire, 'Math::RiceMath::Combinatorics::Error';

package Math::RiceMath::Combinatorics::Error::LibraryNotFound;
use parent -norequire, 'Math::RiceMath::Combinatorics::Error';

1;

__END__

=head1 NAME

Math::RiceMath::Combinatorics::Error - error classes of Math::RiceMath::Combinatorics

=head1 DESCRIPTION

Each C status code has one subclass: C<InvalidInput>, C<Length>, C<Overflow>,
C<NullPointer> and C<Internal>. C<LibraryNotFound> means the C library is missing.
An object stringifies to its message.

=head1 METHODS

=over

=item throw(%fields)

Dies with a new object.

=item status, kind, kind_name, field, reason, position, message

The fields of the C detail: the status, the kind number and name, the argument
name, the reason and the position (undef when the C library gives none).

=back

=cut
