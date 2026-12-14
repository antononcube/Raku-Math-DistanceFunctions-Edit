#!/usr/bin/env raku
use v6.d;

use Math::DistanceFunctions::Edit;
use NativeCall;
use NativeHelpers::Array;
use Data::Generators;

srand(12);
my $n = 5;
my $method = 'scan';
my @words = random-word(10_000);
my @word-arrays = @words.map({  copy-to-carray($_.comb».ord, int32) });

my @res = edit-distance-nearest(@word-arrays, 'rhino', :$n, :$method);
say (@res);
say (@words[@res.map(*<index>)]);

#====================================================================================================
say '=' x 100;

my @test-words = random-word(1_000);
my @test-word-arrays = @test-words.map({  copy-to-carray($_.comb».ord, int32) });
my $tStart = now;
for @test-word-arrays -> $w {
    edit-distance-nearest(@word-arrays, $w, :$n, :$method);
}
my $tEnd = now;

say "Total time : {$tEnd - $tStart}, per call : {($tEnd - $tStart)/@test-words.elems}";

#====================================================================================================
say '=' x 100;

my $tStart2 = now;
for @test-words -> $tw {
    my @res = do for @words -> $w {
        edit-distance-fast($w, $tw);
    }
    my @ord = @res.sort(:k).head($n);
    @words[|@ord]
}
my $tEnd2 = now;

say "Total time : {$tEnd2 - $tStart2}, per call : {($tEnd2 - $tStart2)/@test-words.elems}";
