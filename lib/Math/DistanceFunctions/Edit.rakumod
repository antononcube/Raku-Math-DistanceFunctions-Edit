use v6.d;

unit module Math::DistanceFunctions::Edit;

use NativeCall;
use NativeHelpers::Array;

my constant $library = %?RESOURCES<libraries/EditDistance>;

# This is three ≈3 times faster than the has-utf8 subs defined below.
sub is_utf8(Str --> int32) is native($library) {*}

sub EditDistance(Str, Str --> int32) is native($library) {*}

sub EditDistanceArray(CArray[int32], int32, CArray[int32], int32 --> int32) is native($library) {*}

# Using this definition slows down the computations ≈3 times.
#sub has-utf8(Str $str --> Bool) { so $str ~~ /<-[\x00..\x7F]>/; }

# Using this definition slows down the computations ≈3 times.
#sub has-utf8(Str:D $s) { $s.chars != $s.encode.bytes }

#-----------------------------------------------------------
our proto sub edit-distance-nearest(@s1, $s2, UInt:D :$n = 1, :$method = Whatever --> Array:D) is export {*}

multi sub edit-distance-nearest(
        @s1, Str:D $s2,
        UInt:D :$n = 1,
        :$method = Whatever
        --> Array:D) {
    die 'The first argument is expected to be an array of CArray objects.'
    unless @s1.all ~~ CArray:D;
    my $carray2 = copy-to-carray($s2.comb».ord, int32);
    return edit-distance-nearest(@s1, $carray2, :$n, :$method);
}

multi sub edit-distance-nearest(
        @s1 where @s1.all ~~ CArray:D,
        CArray:D $s2,
        UInt:D :$n = 1,
        :$method is copy = Whatever
        --> Array:D) {
    die 'The number of nearest neighbors argument is expected to be a positive integer.'
    unless $n > 0;

    if $method.isa(Whatever) { $method = 'native-scan' }
    die 'The argument $method is expected to be one "scan", "native-scan", or Whatever'
    unless $method ~~ Str:D && $method.lc ∈ <scan native native-scan nativscan>;

    if $method.lc ∈ <native native-scan nativscan> {
        die 'Method "native-scan" is not implemented yet.'
    } else {
        my @res = do for @s1 -> $carray1 {
            EditDistanceArray($carray1, $carray1.elems, $s2, $s2.elems);
        }
        my @ord = @res.sort(:k).head($n);
        return @ord.map({ %( item => @s1[$_], distance => @res[$_], index => $_ ) }).Array
    }
}

#-----------------------------------------------------------
our sub edit-distance-fast(Str:D $s1, Str:D $s2 --> Int:D) is export {
    if is_utf8($s1) || is_utf8($s2) {
        my $carray1 = copy-to-carray($s1.comb».ord, int32);
        my $carray2 = copy-to-carray($s2.comb».ord, int32);
        return EditDistanceArray($carray1, $s1.chars, $carray2, $s2.chars);
    }
    return EditDistance($s1, $s2);
}

#-----------------------------------------------------------
our proto sub edit-distance($s1, $s2, Bool:D :i(:$ignore-case) = False --> Int:D) is export {*}

multi sub edit-distance(Str:D $s1, Str:D $s2, Bool:D :i(:$ignore-case) = False --> Int:D) {
    return do if $ignore-case {
        edit-distance-fast($s1.lc, $s2.lc)
    } else {
        edit-distance-fast($s1, $s2)
    }
}

multi sub edit-distance(@s1, @s2, Bool:D :i(:$ignore-case) = False --> Int:D) {
    return do if (@s1.all ~~ Bool:D) && (@s2.all ~~ Bool:D) {
        return edit-distance(@s1».Int, @s2».Int, :$ignore-case);
    } elsif (@s1.all ~~ Str:D) && (@s2.all ~~ Str:D) {
        my @words = [|@s1, |@s2].unique;
        if $ignore-case { @words = @words».lc.unique }
        my %reMap = @words Z=> (^@words.elems);
        return edit-distance(@s1.map({ %reMap{$_} }), @s2.map({ %reMap{$_} }), :!ignore-case);
    } elsif (@s1.all ~~ Int:D) && (@s2.all ~~ Int:D) {
        my $carray1 = copy-to-carray(@s1, int32);
        my $carray2 = copy-to-carray(@s2, int32);
        return EditDistanceArray($carray1, @s1.elems, $carray2, @s2.elems);
    } else {
        return edit-distance(@s1».raku, @s2».raku, :$ignore-case);
    }
}