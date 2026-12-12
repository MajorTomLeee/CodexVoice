#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
(my $path = $0) =~ s{/[^/]+$}{/words.tsv};
open my $rules, '<', $path or die $!;
(my $flag = $path) =~ s{words.tsv$}{keep-fillers};
my $text = do {local $/; <STDIN>} // '';

# Per-utterance voice controls. Raw bypasses all local edits.
my $sep = qr/[\s,，。！？!?、:：]*/;
if ($text =~ s/^\s*(?:保留原文|原话模式|原話模式)$sep(?=\S)//) {print $text; exit}
$text =~ s/^\s*整理模式$sep(?=\S)//;
# Only restart when a replacement follows. Keep earlier complete sentences.
my $restart = qr/这句重来|這句重來|这句重说|這句重說/;
while ($text =~ /(?:$restart)$sep(?=[\p{L}\p{N}])/g) {
    my ($left,$right)=(substr($text,0,$-[0]),substr($text,$+[0]));
    $left =~ s/[\s,，。！？!?、:：]+$//;
    $left =~ s/[^。！？!?\n]*$//;
    $text = $left.$right;
    pos($text)=length($left);
}
unless (-f $flag) {
$text =~ s/(^|[，,。！？!?、]\s*)(?:呃+|嗯+|额嗯)(?:[，,、]\s*|\s+)(?=\S)/$1/g;
$text =~ s/(^|[，,。！？!?、]\s*)(我|你|他|我们|这个|然后)(?:[，,]?\s*\2)+(?=[\p{Han}a-zA-Z])/$1$2/g;
}
$text =~ s/在\s*GitHub\s*上\s*Page\s+Actions(?![a-zA-Z])/在 GitHub 上配置 Actions/ig;
while (<$rules>) {
    chomp;
    my ($from,$to) = split /\t/, $_, 2;
    next unless length($from) && length($to);
    if ($from =~ /[a-zA-Z]/) {
        $text =~ s{(?<![a-zA-Z0-9_./@-])\Q$from\E(?![a-zA-Z0-9_/@-]|\.[a-zA-Z0-9])}{$to}ig;
    } else {
        $text =~ s/\Q$from\E/$to/g;
    }
}
print $text;
