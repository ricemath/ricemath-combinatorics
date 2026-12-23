package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec ();
use FindBin    ();

my $root = File::Spec->catdir( $FindBin::Bin, File::Spec->updir );
my $doc  = File::Spec->catfile( $root, File::Spec->updir, 'docs', 'perl.md' );
my $exam = File::Spec->catfile( $root, 'examples', 'example.pl' );
my $lib  = File::Spec->catdir( $root, 'lib' );

sub slurp {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    local $/ = undef;
    my $text = <$fh>;
    close $fh or croak "close: $!";
    return $text;
}

sub block_after {
    my ( $text, $marker, $lang ) = @_;
    my $at = index $text, $marker;
    return if $at < 0;
    my $rest = substr $text, $at + length $marker;
    return $rest =~ m{\A \s* ```$lang\n (.*?) ```}xms ? $1 : undef;
}

sub run_example {
    my $pid = open my $ph, '-|', $^X, ( map {"-I$_"} @INC ), "-I$lib", $exam;
    croak "run: $!" if !$pid;
    local $/ = undef;
    my $out = <$ph>;
    close $ph or croak 'the example failed';
    return $out;
}

my $text = slurp($doc);
my $mark = '<!-- expected output of perl/examples/example.pl -->';
my $want = block_after( $text, $mark, 'text' );
ok( defined $want, 'the document has the marker and a text block' );

my @got  = split /\n/xms, run_example();
my @have = split /\n/xms, defined $want ? $want : q{};
my $end  = @got > @have ? $#got : $#have;
for my $i ( 0 .. $end ) {
    is( $have[$i], $got[$i], 'output line ' . ( $i + 1 ) . ' of the example equals the document' );
}

my $script = slurp($exam);
my $shown  = $text =~ m{```perl\n(\Qpackage main;\E.*?)```}xms ? $1 : undef;
is( $shown, $script, 'the perl block equals perl/examples/example.pl' );

require Math::RiceMath::Combinatorics;
my @names = @Math::RiceMath::Combinatorics::EXPORT_OK;
ok( scalar @names, 'the module exports names' );
for my $name (@names) {
    ok( index( $text, "### `$name`" ) >= 0, "the document names $name" );
}

done_testing;

1;
