#! /bin/bash

set -e

rm -f NESJump.o
rm -f NESJump.nes
rm -f NESJump.map.txt
rm -f NESJump.labels.txt
rm -f NESJump.nes.*
rm -f NESJump.dbg

echo Compiling...
ca65 NESJump.s -g -o NESJump.o

echo Linking...
ld65 -o NESJump.nes -C NESJump.cfg NESJump.o -m NESJump.map.txt -Ln NESJump.labels.txt --dbgfile NESJump.dbg
echo Success!
